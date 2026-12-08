"""Tests for veaf_libs.lua_config_generator."""

import logging
import re
from pathlib import Path

import pytest
import typer
from lua_runner import run_lua
from veaf_libs.lua_config_generator import (
    MANDATORY_MODULES,
    RADIO_MENU_ACTIONS,
    _emit_action_call,
    _emit_airwave_zone,
    _emit_lua_string,
    _emit_menu_node,
    _emit_module_radio_menu,
    _emit_radio_presets,
    _emit_user_menus,
    _resolve_deps,
    collect_radio_lua_functions,
    find_undefined_lua_functions,
    generate_config_lua,
    generate_mission_yaml_template,
    resolve_module_dependencies,
)

_LONG_STRING_RE = re.compile(r"^\[=*\[")


def _is_long_string(s: str) -> bool:
    """True if *s* is a Lua long-string literal."""
    return bool(_LONG_STRING_RE.match(s))


# ---------------------------------------------------------------------------
# _emit_lua_string
# ---------------------------------------------------------------------------


def test_emit_lua_string_plain():
    assert _emit_lua_string("hello") == '"hello"'


def test_emit_lua_string_empty():
    assert _emit_lua_string("") == '""'


def test_emit_lua_string_with_newline():
    result = _emit_lua_string("line1\nline2")
    assert _is_long_string(result)
    assert "line1\nline2" in result
    # Must NOT be a plain quoted string
    assert not result.startswith('"')


def test_emit_lua_string_with_double_quote():
    result = _emit_lua_string('say "hello"')
    assert _is_long_string(result)
    assert 'say "hello"' in result
    assert not result.startswith('"')


def test_emit_lua_string_with_backslash():
    # Backslash would be misinterpreted by Lua escape processing in plain strings
    result = _emit_lua_string(r"C:\Users\foo")
    assert _is_long_string(result)
    assert r"C:\Users\foo" in result


def test_emit_lua_string_multiline_no_closing_brackets():
    value = "Tacan 64Y\nU290.50 (20)\nZone OUEST"
    result = _emit_lua_string(value)
    # Value has no ]] — expect simplest [[...]] form
    assert result == f"[[{value}]]"


def test_emit_lua_string_value_with_closing_brackets():
    # Value forces long-string (has \n) AND contains ]] — dynamic level must pick a safe delimiter
    value = "line1\nclose]]here"
    result = _emit_lua_string(value)
    assert _is_long_string(result)
    assert value in result
    # The closing bracket sequence of the chosen level must NOT appear inside the value
    m = _LONG_STRING_RE.match(result)
    assert m is not None
    level = len(m.group(0)) - 2  # number of = chars
    closing = "]" + "=" * level + "]"
    assert closing not in value


# ---------------------------------------------------------------------------
# ASSETS block — newline in information produces valid Lua long-string
# ---------------------------------------------------------------------------

_MINIMAL_YAML: dict = {
    "mission": {"name": "Test"},
    "lua_modules": {
        "ASSETS": {
            "assets": [
                {
                    "sort": 1,
                    "name": "T1-Arco-1",
                    "description": "Arco-1 (KC-135)",
                    "information": "Tacan 64Y\nU290.50 (20)\nZone OUEST",
                    "linked": "T1-Arco-1 escort",
                },
            ]
        }
    },
}


def test_assets_multiline_information_uses_long_string():
    lua = generate_config_lua(_MINIMAL_YAML)
    # The specific ASSETS information field must use a long-string
    assert "information = [[Tacan 64Y" in lua
    # Plain quoted newline must NOT appear
    assert '"Tacan 64Y\n' not in lua
    # Content present
    assert "U290.50 (20)" in lua
    assert "Zone OUEST" in lua


def test_assets_plain_information_uses_quoted_string():
    yaml_data: dict = {
        "mission": {"name": "Test"},
        "lua_modules": {
            "ASSETS": {
                "assets": [
                    {
                        "sort": 1,
                        "name": "Base Alpha",
                        "description": "Alpha base",
                        "information": "No newlines here",
                    },
                ]
            }
        },
    }
    lua = generate_config_lua(yaml_data)
    assert 'information = "No newlines here"' in lua


# ---------------------------------------------------------------------------
# SUPPORT — the AWACS and tankers held out of reach (FEAT-DYNAMIC-CAMPAIGN ticket 20)
# ---------------------------------------------------------------------------


def test_support_is_configured_then_started_after_move():
    yaml_data: dict = {
        "lua_modules": {"SUPPORT": {"enabled": True, "assets": ["AWACS Magic", "Tanker Arco"], "margin": 40000}}
    }
    lua = generate_config_lua(yaml_data)
    configure = lua.index('veafSupport.configure({assets = {"AWACS Magic", "Tanker Arco"}, margin = 40000})')
    assert lua.index("veafSupport.initialize()") > configure
    assert lua.index("veafMove.initialize()") < configure, "MOVE comes with it and starts first"


def test_support_passes_the_awacs_standoff_on():
    """FIX-CAMPAIGN-FIFTH-SERVER-FLIGHT 03: how far an AWACS holds from every threat, whatever its reach."""
    lua = generate_config_lua(
        {"lua_modules": {"SUPPORT": {"enabled": True, "assets": ["AWACS Magic"], "awacs_standoff": 120000}}}
    )
    assert 'veafSupport.configure({assets = {"AWACS Magic"}, awacs_standoff = 120000})' in lua


def test_support_refuses_an_unknown_setting():
    with pytest.raises(ValueError, match="unknown setting `orbit`"):
        generate_config_lua({"lua_modules": {"SUPPORT": {"enabled": True, "assets": ["AWACS"], "orbit": 1}}})


# ---------------------------------------------------------------------------
# External modules — CTLD
# ---------------------------------------------------------------------------


def test_ctld_emits_no_configuration_block():
    """CTLD 2 is configured by ctld-config.yaml, not from here (ADR 0016).

    Settings that used to be emitted must not reappear: the engine would ignore them,
    its configuration being a complete YAML snapshot loaded before it.
    """
    yaml_data: dict = {"external_modules": {"ctld": {"enabled": True, "hoverPickup": False, "slingLoad": True}}}
    lua = generate_config_lua(yaml_data)
    assert "ctld.hoverPickup" not in lua
    assert "ctld.slingLoad" not in lua


def test_ctld_start_up_call_is_emitted():
    """The generated file must START CTLD (FIX-CTLD-NEVER-INITIALIZED).

    ``veaf.lua`` only registers CTLD as a module, and that registration is consumed by
    ``veaf.initialize()`` alone — which this file never calls. Without the call below the
    engine stays parked on ``ctld.dontInitialize`` and the mission has no CTLD at all.
    """
    lua = generate_config_lua({})
    assert "if ctld then" in lua
    assert "veaf.ctld_initialize()" in lua


def test_ctld_start_up_call_precedes_the_modules_that_use_ctld():
    """Ordering is the point: veafGrass and veafAssets call into CTLD.

    ``registerModule`` gives CTLD order 50, ahead of veafGrass (150) and veafAssets (160).
    The generated file runs top to bottom and has no ordering of its own, so the start-up
    call has to be emitted before those modules initialize.
    """
    lua = generate_config_lua({"lua_modules": {"GRASS": {"enable": True}, "ASSETS": {"enable": True}}})
    start_up = lua.index("veaf.ctld_initialize()")
    for var_name in ("veafGrass.initialize()", "veafAssets.initialize()"):
        assert var_name in lua, f"{var_name} missing — the fixture no longer exercises the ordering"
        assert start_up < lua.index(var_name)


def test_ctld_disabled_emits_no_start_up_call():
    """A mission that opts out of the CTLD script gets no call to start it."""
    lua = generate_config_lua({"community_scripts": {"ctld": {"enabled": False}}})
    assert "veaf.ctld_initialize()" not in lua
    assert "if ctld then" not in lua


def test_ctld_airbase_logistics_settings_are_emitted_into_veaf_config():
    """The four airbase-logistics keys reach veaf.config, which VEAF Lua reads at runtime
    (FEAT-CTLD-AIRBASE-LOGISTICS ticket 05). They are the exception to "CTLD takes no settings
    here": ctld-config.yaml configures CTLD, while these configure veafTransportMission.
    """
    lua = generate_config_lua(
        {
            "community_scripts": {
                "ctld": {
                    "enabled": True,
                    "manage_airbase_logistics": False,
                    "airbase_logistics_radius": 300,
                    "airbase_occupation_radius": 2500,
                    "airbase_logistics_tick": 60,
                }
            }
        }
    )
    assert "veaf.config.manage_airbase_logistics = false" in lua
    assert "veaf.config.airbase_logistics_radius = 300" in lua
    assert "veaf.config.airbase_occupation_radius = 2500" in lua
    assert "veaf.config.airbase_logistics_tick = 60" in lua


def test_ctld_airbase_logistics_flag_is_a_lua_boolean_not_a_string():
    """`"false"` is truthy in Lua and would silently enable the feature for a maker who typed the
    word instead of the value — the generated literal must be a bare false, never a quoted one.
    """
    lua = generate_config_lua({"community_scripts": {"ctld": {"enabled": True, "manage_airbase_logistics": False}}})
    assert "veaf.config.manage_airbase_logistics = false" in lua
    assert 'veaf.config.manage_airbase_logistics = "false"' not in lua


def test_ctld_airbase_logistics_settings_absent_emit_nothing():
    """An unset key is not emitted: veafTransportMission falls back to its own default, so the
    generated file stays clean and a maker who never touches the feature sees no trace of it.
    """
    lua = generate_config_lua({"community_scripts": {"ctld": {"enabled": True}}})
    assert "veaf.config.manage_airbase_logistics" not in lua
    assert "veaf.config.airbase_logistics_radius" not in lua


def test_ctld_disabled_emits_no_airbase_logistics_settings():
    """With CTLD off there is no logistic zone to manage, so the settings must not be emitted."""
    lua = generate_config_lua({"community_scripts": {"ctld": {"enabled": False, "manage_airbase_logistics": True}}})
    assert "veaf.config.manage_airbase_logistics" not in lua


# ---------------------------------------------------------------------------
# External modules — SKYNET
# ---------------------------------------------------------------------------


def test_skynet_dynamic_spawn_reaches_the_generated_config():
    """FIX-SKYNET-DYNAMICSPAWN-SCOPE / #151.

    ``veafSkynet.DynamicSpawn`` was reachable only through the ``module_settings:`` migration
    hatch, so a mission maker had no way of turning dynamic IADS integration on — which is the
    whole of #151: the combat-zone path worked, the flag was simply off and invisible.
    """
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "dynamic_spawn": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.DynamicSpawn = true" in lua


def test_skynet_dynamic_spawn_is_not_written_when_the_field_is_absent():
    """FIX-MODULE-SETTINGS-OVERWRITTEN — the line used to be emitted from the default, and that broke
    the `module_settings:` hatch.

    It arms a birth-event handler on every spawn of the mission, so it stays opt-in — but the *default*
    now comes from `veafSkynet.lua`, which already declares `veafSkynet.DynamicSpawn = false`. Writing
    it here from a Python default meant a mission setting the same variable through `module_settings:`
    had it silently overwritten ~145 lines later, immediately before `initialize()`. That is what ran
    `verify-mission-c` with the feature off for two days while its own Skynet checks claimed to measure
    it.

    So the assertion is about **absence**: no line at all, which leaves the Lua default in place and
    lets the hatch survive.
    """
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.DynamicSpawn" not in lua
    # the block itself must still be there — this is not "Skynet stopped being configured"
    assert "veafSkynet.initialize(" in lua


def test_skynet_dynamic_spawn_false_is_written_when_stated():
    """An explicit `false` is a statement, not a default, and must still beat a `module_settings:` line.

    The distinction is the whole point of the fix: silence means "I did not say", and a written `false`
    means "I said off". Collapsing the two is what made the defect invisible.
    """
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "dynamic_spawn": False}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.DynamicSpawn = false" in lua


def test_a_module_settings_key_a_module_block_overwrites_is_reported(caplog):
    """The silence was the defect, more than the wrong value.

    The setting appeared in the generated Lua, in the very file an author would open to check, 145 lines
    above the line that undid it. A build that says nothing there is a build that lets someone conclude
    the opposite of the truth.
    """
    import logging

    yaml_data: dict = {
        "module_settings": {"veafSkynet.DynamicSpawn": True},
        "external_modules": {"skynet": {"enabled": True, "dynamic_spawn": False}},
    }
    with caplog.at_level(logging.WARNING):
        lua = generate_config_lua(yaml_data)

    # the module block still wins — the warning explains, it does not change the outcome
    assert lua.rindex("veafSkynet.DynamicSpawn = false") > lua.index("veafSkynet.DynamicSpawn = true")
    assert "veafSkynet.DynamicSpawn" in caplog.text
    assert "module_settings" in caplog.text


def test_a_module_settings_key_nothing_overwrites_is_not_reported(caplog):
    """A warning that fires on correct missions gets ignored, and takes the real ones with it."""
    import logging

    yaml_data: dict = {
        "module_settings": {"veafSkynet.DelayForStartup": 5},
        "external_modules": {"skynet": {"enabled": True, "dynamic_spawn": True}},
    }
    with caplog.at_level(logging.WARNING):
        generate_config_lua(yaml_data)
    assert "DelayForStartup" not in caplog.text


def test_skynet_dynamic_spawn_is_set_before_initialize():
    """Ordering is the point: ``createNetwork`` reads the flag when it creates each network, which
    happens inside the deferred work ``initialize()`` schedules. Setting it after the call would
    still work by luck; asserting the order keeps it deliberate."""
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "dynamic_spawn": True}}}
    lua = generate_config_lua(yaml_data)
    assert lua.index("veafSkynet.DynamicSpawn = true") < lua.index("veafSkynet.initialize(")


def test_skynet_disabled_emits_no_dynamic_spawn():
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": False, "dynamic_spawn": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.DynamicSpawn" not in lua


def test_mission_yaml_template_documents_dynamic_spawn():
    """A key nobody can discover is the defect #151 reported, so the template has to name it."""
    template = generate_mission_yaml_template()
    assert "dynamic_spawn" in template


# ---------------------------------------------------------------------------
# External modules — SKYNET, the spotter network (FEAT-SPOTTER-NETWORK)
# ---------------------------------------------------------------------------


def test_spotter_network_reaches_the_generated_config():
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_network": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterNetwork = true" in lua


def test_spotter_network_is_not_written_when_the_field_is_absent():
    """Same rule as ``dynamic_spawn``, and for the same reason it was given one.

    A line written from a Python default lands ~145 lines *after* the ``module_settings:`` hatch that
    sets the same variable, and silently undoes it. That is what ran ``verify-mission-c`` with a
    feature off for two days while its own checks reported the documented default as a measurement.
    Silence here leaves ``veafSkynetIadsHelper.lua``'s own default in place, which is ``false``.
    """
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterNetwork" not in lua
    assert "veafSkynet.SpotterRadioRange" not in lua
    assert "veafSkynet.SpotterPropagationSpeed" not in lua
    # the block itself is still there — this is not "Skynet stopped being configured"
    assert "veafSkynet.initialize(" in lua


def test_spotter_network_false_is_written_when_stated():
    """Silence means "I did not say"; a written ``false`` means "I said off", and must beat a hatch."""
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_network": False}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterNetwork = false" in lua


def test_spotter_radio_range_is_converted_from_kilometres_to_metres():
    """The mission maker writes kilometres, the module stores metres, and the conversion happens here
    once rather than at every use inside the Lua.

    Pinned to the exact emitted text: an integral value must not come out as ``20000.0`` either, since
    the generated file is what somebody opens to check the settings they wrote.
    """
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_radio_range_km": 20}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterRadioRange = 20000" in lua
    assert "20000.0" not in lua


def test_spotter_propagation_speed_is_converted_from_kmh_to_metres_per_second():
    """3 600 km/h is 1 000 m/s, which with the default 20 km range gives the settled 20 s hop."""
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_propagation_speed_kmh": 3600}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterPropagationSpeed = 1000" in lua


def test_a_non_integral_conversion_keeps_its_decimals():
    """Rounding a speed to please the eye would change the hop period, so only *whole* values are
    written without a decimal point."""
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_propagation_speed_kmh": 1800}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterPropagationSpeed = 500" in lua

    yaml_data = {"external_modules": {"skynet": {"enabled": True, "spotter_radio_range_km": 12.5}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterRadioRange = 12500" in lua


def test_the_spotter_settings_are_written_before_initialize():
    """``initialize`` schedules the work that reads them, so setting them after would work by luck."""
    yaml_data: dict = {
        "external_modules": {
            "skynet": {
                "enabled": True,
                "spotter_network": True,
                "spotter_radio_range_km": 20,
                "spotter_propagation_speed_kmh": 3600,
            }
        }
    }
    lua = generate_config_lua(yaml_data)
    for setting in ("SpotterNetwork", "SpotterRadioRange", "SpotterPropagationSpeed"):
        assert lua.index(f"veafSkynet.{setting}") < lua.index("veafSkynet.initialize(")


def test_skynet_disabled_emits_no_spotter_settings():
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": False, "spotter_network": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterNetwork" not in lua


def test_an_unreadable_spotter_number_warns_and_does_not_kill_the_build(caplog):
    """Found in review. ``spotter_radio_range_km:`` with the number forgotten is one of the commonest
    YAML slips, and ``float(None)`` used to end the build on a ``TypeError`` traceback naming neither
    the file nor the key — the sort of build message ``FIX-WHAT-THE-MISSION-MAKER-CAN-ACT-ON`` exists
    to stop.
    """
    import logging

    for bad in (None, "twenty", [20]):
        yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_radio_range_km": bad}}}
        caplog.clear()
        with caplog.at_level(logging.WARNING):
            lua = generate_config_lua(yaml_data)
        assert "spotter_radio_range_km" in caplog.text, bad
        # the line is not written, so the Lua default stands and the mission still builds
        assert "veafSkynet.SpotterRadioRange" not in lua
        assert "veafSkynet.initialize(" in lua


def test_a_boolean_spotter_number_is_refused_rather_than_read_as_one(caplog):
    """YAML reads a bare ``yes`` as a boolean, and ``float(True)`` is ``1.0`` — a 1 km radio range,
    which is a network that does nothing and says nothing about why."""
    import logging

    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_radio_range_km": True}}}
    with caplog.at_level(logging.WARNING):
        lua = generate_config_lua(yaml_data)
    assert "spotter_radio_range_km" in caplog.text
    assert "veafSkynet.SpotterRadioRange" not in lua


def test_a_good_spotter_number_warns_about_nothing(caplog):
    """A warning that fires on correct missions gets ignored, and takes the real ones with it."""
    import logging

    yaml_data: dict = {
        "external_modules": {
            "skynet": {"enabled": True, "spotter_radio_range_km": 20, "spotter_propagation_speed_kmh": 3600}
        }
    }
    with caplog.at_level(logging.WARNING):
        generate_config_lua(yaml_data)
    assert "spotter_radio_range_km" not in caplog.text
    assert "spotter_propagation_speed_kmh" not in caplog.text


def test_the_three_spotter_view_modes_reach_the_generated_config():
    for written, expected in (("off", "off"), ("on", "on"), ("radio", "radio")):
        yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_view": written}}}
        lua = generate_config_lua(yaml_data)
        assert f'veafSkynet.SpotterView = "{expected}"' in lua, written


def test_yamls_bare_on_and_off_are_understood_as_the_modes_they_look_like():
    """``mission.yaml`` is read with ``yaml.safe_load``, which is YAML 1.1, and YAML 1.1 turns a bare
    ``on`` into ``True`` and a bare ``off`` into ``False``.

    Measured 2026-09-21. Refusing them would refuse the very spelling anyone would write first, so the
    booleans are mapped to the modes they plainly mean. The documentation still quotes the values,
    because ``"on"`` keeps its meaning if the loader ever moves to YAML 1.2 and a bare ``on`` would
    not.
    """
    import yaml

    for source, expected in (("spotter_view: off", "off"), ("spotter_view: on", "on")):
        value = yaml.safe_load(source)["spotter_view"]
        assert isinstance(value, bool), source  # the premise of this test, not an implementation detail
        lua = generate_config_lua({"external_modules": {"skynet": {"enabled": True, "spotter_view": value}}})
        assert f'veafSkynet.SpotterView = "{expected}"' in lua, source


def test_an_unknown_spotter_view_warns_and_leaves_the_default_standing(caplog):
    import logging

    for bad in ("sometimes", None, 3, ["on"]):
        yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_view": bad}}}
        caplog.clear()
        with caplog.at_level(logging.WARNING):
            lua = generate_config_lua(yaml_data)
        assert "spotter_view" in caplog.text, bad
        assert "veafSkynet.SpotterView" not in lua, bad
        assert "veafSkynet.initialize(" in lua, bad


def test_a_number_is_not_quietly_read_as_a_view_mode():
    """``False == 0`` and ``True == 1`` hash alike in Python, so a bare ``spotter_view: 1`` would be
    accepted as ``on`` by a plain dict lookup."""
    lua = generate_config_lua({"external_modules": {"skynet": {"enabled": True, "spotter_view": 1}}})
    assert "veafSkynet.SpotterView" not in lua


def test_the_spotter_view_is_not_written_when_the_field_is_absent():
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_network": True}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.SpotterView" not in lua


def test_the_spotter_view_is_written_before_initialize():
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "spotter_view": "radio"}}}
    lua = generate_config_lua(yaml_data)
    assert lua.index("veafSkynet.SpotterView") < lua.index("veafSkynet.initialize(")


def test_mission_yaml_template_documents_the_spotter_view():
    """It ships off, and one of the three values only exists on the F10 menu, so the template has to
    name all three — and has to say the quotes matter."""
    template = generate_mission_yaml_template()
    assert "spotter_view" in template
    assert "radio" in template


def test_mission_yaml_template_documents_the_spotter_network():
    """It ships off by default, so a key nobody can discover is the ``ewr`` option again — present,
    undocumented and dead for four years."""
    template = generate_mission_yaml_template()
    assert "spotter_network" in template
    assert "spotter_radio_range_km" in template
    assert "spotter_propagation_speed_kmh" in template


# ---------------------------------------------------------------------------
# External modules — Skynet 3.5.0's last line of defence
#
# Unlike the spotter network these ship **on**, so they change what an existing mission does: a dark
# site now keeps a short radius of its own instead of being blind between EWR hand-overs.
# ---------------------------------------------------------------------------


def test_the_last_line_of_defence_can_be_switched_off():
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "last_line_of_defence": False}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.LastLineOfDefence = false" in lua


def test_the_last_line_of_defence_radii_are_converted_from_km_to_metres():
    yaml_data: dict = {
        "external_modules": {
            "skynet": {
                "enabled": True,
                "last_line_of_defence_min_radius_km": 10,
                "last_line_of_defence_max_radius_km": 15,
            }
        }
    }
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.LastLineOfDefenceMinRadius = 10000" in lua
    assert "veafSkynet.LastLineOfDefenceMaxRadius = 15000" in lua
    assert "10000.0" not in lua


def test_the_persistence_and_the_coverage_sweep_are_written_in_seconds():
    """Both are seconds on either side, so there is nothing to convert — and nothing to get wrong by
    converting."""
    yaml_data: dict = {
        "external_modules": {
            "skynet": {"enabled": True, "last_line_of_defence_persistence_s": 45, "coverage_refresh_interval_s": 10}
        }
    }
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.LastLineOfDefencePersistence = 45" in lua
    assert "veafSkynet.CoverageRefreshInterval = 10" in lua


def test_a_zero_coverage_sweep_is_written_rather_than_dropped():
    """Zero switches the sweep off in Skynet, so it is a statement and not an absent key."""
    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "coverage_refresh_interval_s": 0}}}
    lua = generate_config_lua(yaml_data)
    assert "veafSkynet.CoverageRefreshInterval = 0" in lua


def test_the_last_line_of_defence_settings_are_not_written_when_absent():
    """Same rule as every other SKYNET key: an unwritten line leaves the Lua default standing and
    does not silently undo a ``module_settings:`` line."""
    lua = generate_config_lua({"external_modules": {"skynet": {"enabled": True}}})
    for setting in (
        "LastLineOfDefence",
        "LastLineOfDefenceMinRadius",
        "LastLineOfDefenceMaxRadius",
        "LastLineOfDefencePersistence",
        "CoverageRefreshInterval",
    ):
        assert f"veafSkynet.{setting}" not in lua, setting


def test_the_last_line_of_defence_settings_are_written_before_initialize():
    yaml_data: dict = {
        "external_modules": {
            "skynet": {
                "enabled": True,
                "last_line_of_defence": True,
                "last_line_of_defence_min_radius_km": 10,
                "last_line_of_defence_persistence_s": 45,
                "coverage_refresh_interval_s": 10,
            }
        }
    }
    lua = generate_config_lua(yaml_data)
    for setting in (
        "LastLineOfDefence =",
        "LastLineOfDefenceMinRadius",
        "LastLineOfDefencePersistence",
        "CoverageRefreshInterval",
    ):
        assert lua.index(f"veafSkynet.{setting}") < lua.index("veafSkynet.initialize("), setting


def test_an_unreadable_last_line_of_defence_number_warns_and_does_not_kill_the_build(caplog):
    import logging

    yaml_data: dict = {"external_modules": {"skynet": {"enabled": True, "last_line_of_defence_persistence_s": None}}}
    with caplog.at_level(logging.WARNING):
        lua = generate_config_lua(yaml_data)
    assert "last_line_of_defence_persistence_s" in caplog.text
    assert "veafSkynet.LastLineOfDefencePersistence" not in lua
    assert "veafSkynet.initialize(" in lua


def test_skynet_setup_warnings_can_be_put_back_on_screen():
    """#1296: off by default in the Lua, so the line is written only when the key is given."""
    lua_on = generate_config_lua({"external_modules": {"skynet": {"enabled": True, "setup_warnings_on_screen": True}}})
    assert "veafSkynet.SetupWarningsOnScreen = true" in lua_on
    lua_absent = generate_config_lua({"external_modules": {"skynet": {"enabled": True}}})
    assert "SetupWarningsOnScreen" not in lua_absent


def test_mission_yaml_template_documents_the_setup_warnings_key():
    assert "setup_warnings_on_screen" in generate_mission_yaml_template()


def test_mission_yaml_template_documents_the_last_line_of_defence():
    """It ships **on** and changes existing missions, so the one place a mission maker can discover
    how to switch it off has to name it."""
    template = generate_mission_yaml_template()
    for key in (
        "last_line_of_defence",
        "last_line_of_defence_min_radius_km",
        "last_line_of_defence_max_radius_km",
        "last_line_of_defence_persistence_s",
        "coverage_refresh_interval_s",
    ):
        assert key in template, key


# ---------------------------------------------------------------------------
# External modules — CSAR
# ---------------------------------------------------------------------------


def test_csar_enabled_generates_guard_and_initialize():
    yaml_data: dict = {"external_modules": {"csar": {"enabled": True, "enableAllslots": True, "useprefix": True}}}
    lua = generate_config_lua(yaml_data)
    assert "if csar then" in lua
    assert "csar.enableAllslots = true" in lua
    assert "csar.useprefix = true" in lua
    assert "csar.initialize()" in lua
    # Block structure: guard → props → initialize → end, in order
    idx_guard = lua.index("if csar then")
    idx_init = lua.index("csar.initialize()")
    idx_end = lua.index("end", idx_init)
    assert idx_guard < idx_init < idx_end
    # initialize() appears exactly once
    assert lua.count("csar.initialize()") == 1


def test_csar_disabled_emits_nothing():
    yaml_data: dict = {"external_modules": {"csar": {"enabled": False}}}
    lua = generate_config_lua(yaml_data)
    assert "csar" not in lua


def test_csar_missing_emits_nothing():
    yaml_data: dict = {"external_modules": {}}
    lua = generate_config_lua(yaml_data)
    assert "csar" not in lua


def test_csar_still_generated_when_ctld_is_enabled_too():
    """Dropping the CTLD configuration block must not touch CSAR, which still uses this channel."""
    yaml_data: dict = {
        "external_modules": {
            "ctld": {"enabled": True, "hoverPickup": True},
            "csar": {"enabled": True, "enableAllslots": False},
        }
    }
    lua = generate_config_lua(yaml_data)
    assert "if csar then" in lua
    assert "csar.enableAllslots = false" in lua
    assert "csar.initialize()" in lua
    assert "ctld.hoverPickup" not in lua


# ---------------------------------------------------------------------------
# MODUX-001 — Category headers in generated Lua
# ---------------------------------------------------------------------------


def test_category_headers_present_in_lua():
    """Category comment headers must appear in the Lua output."""
    yaml_data: dict = {
        "lua_modules": {
            "UNITS": {},
            "SPAWN": {},
            "ASSETS": {"assets": []},
        }
    }
    lua = generate_config_lua(yaml_data)
    assert "-- ── Infrastructure ──" in lua
    assert "-- ── Core ──" in lua
    assert "-- ── Features ──" in lua


def test_category_headers_present_in_yaml_template():
    """Category comment headers must appear in the YAML template."""
    template = generate_mission_yaml_template()
    assert "# ── Infrastructure (mandatory — cannot be disabled) ──" in template
    assert "# ── Core ──" in template
    assert "# ── Features ──" in template
    assert "# ── Combat ──" in template


# ---------------------------------------------------------------------------
# MODUX-002 — Mandatory module enable/disable error
# ---------------------------------------------------------------------------


def test_mandatory_module_enable_false_raises(caplog):
    """Setting enable: false on a mandatory module must raise typer.Abort."""
    yaml_data: dict = {"lua_modules": {"UNITS": {"enable": False}}}
    with caplog.at_level(logging.ERROR, logger="veaf-tools"):
        with pytest.raises(typer.Abort):
            generate_config_lua(yaml_data)
    assert any("UNITS" in msg for msg in caplog.messages)


def test_mandatory_module_enable_true_raises(caplog):
    """Setting enable: true on a mandatory module must also raise typer.Abort."""
    yaml_data: dict = {"lua_modules": {"UNITS": {"enable": True}}}
    with caplog.at_level(logging.ERROR, logger="veaf-tools"):
        with pytest.raises(typer.Abort):
            generate_config_lua(yaml_data)
    assert any("UNITS" in msg for msg in caplog.messages)


def test_mandatory_module_config_only_passes(caplog):
    """Configuring a mandatory module without enable key must not raise."""
    yaml_data: dict = {"lua_modules": {"UNITS": {"logLevel": "debug"}}}
    with caplog.at_level(logging.ERROR, logger="veaf-tools"):
        generate_config_lua(yaml_data)
    assert not any("UNITS" in msg for msg in caplog.messages)


def test_mandatory_module_no_enable_in_yaml_template():
    """generate_mission_yaml_template must emit bare 'key:' (null) for mandatory modules, never 'enable:'."""
    template = generate_mission_yaml_template(enabled_module_ids=MANDATORY_MODULES | {"RADIO"})
    lines = template.splitlines()

    for mandatory in MANDATORY_MODULES:
        uncommented = [ln for ln in lines if mandatory in ln and not ln.lstrip().startswith("#")]
        assert uncommented, f"{mandatory} must appear uncommented in the template"
        assert not any("enable:" in ln for ln in uncommented), f"{mandatory} must not have 'enable:'"
        # Mandatory modules must be emitted as bare null: "  KEY:" with nothing after the colon
        assert any(ln.strip() == f"{mandatory}:" for ln in uncommented), (
            f"{mandatory} must be emitted as bare null 'key:'"
        )

    # Non-mandatory enabled module (no extra config) must use shorthand `: true`
    assert any(ln.strip() == "RADIO: true" and not ln.startswith("#") for ln in lines), (
        "RADIO (non-mandatory) must produce a 'RADIO: true' shorthand line"
    )


def test_non_mandatory_disabled_no_error(caplog):
    """Disabling a non-mandatory module must NOT produce a mandatory error."""
    yaml_data: dict = {"lua_modules": {"ASSETS": {"enable": False}}}
    with caplog.at_level(logging.ERROR, logger="veaf-tools"):
        generate_config_lua(yaml_data)
    assert not any("always active" in msg for msg in caplog.messages)


# ---------------------------------------------------------------------------
# MODUX-003 — Dependency auto-resolution
# ---------------------------------------------------------------------------


def test_dep_auto_resolution_missing_dep(caplog):
    """SPAWN enabled without UNITS → UNITS auto-enabled + warning."""
    effective = {"SPAWN": {}}
    with caplog.at_level(logging.WARNING, logger="veaf-tools"):
        result = _resolve_deps(effective)
    assert "UNITS" in result
    assert result["UNITS"].get("enabled") is True
    assert any("UNITS" in msg for msg in caplog.messages)


def test_dep_auto_resolution_disabled_dep(caplog):
    """SPAWN enabled and UNITS explicitly disabled → UNITS auto-enabled + warning.
    Other config keys on the dep must be preserved."""
    effective = {"SPAWN": {}, "UNITS": {"enable": False, "logLevel": "debug"}}
    with caplog.at_level(logging.WARNING, logger="veaf-tools"):
        result = _resolve_deps(effective)
    assert result["UNITS"].get("enabled") is True
    # Other config must be preserved (Sourcery fix)
    assert result["UNITS"].get("logLevel") == "debug"
    assert any("UNITS" in msg for msg in caplog.messages)


def test_dep_no_warning_when_dep_present():
    """No warning when dependency is already properly configured."""
    effective = {"SPAWN": {}, "UNITS": {}}
    # Should not raise and should return same dict with no auto-enable change
    result = _resolve_deps(effective)
    assert "UNITS" in result


def test_transitive_dep_resolution(caplog):
    """Transitive chain A→B→C: enabling A auto-enables B and C."""
    # CASMISSION → SPAWN (→ UNITS) and GROUNDAI (→ COMMANDS → MARKERS)
    effective = {"CASMISSION": {}}
    with caplog.at_level(logging.WARNING, logger="veaf-tools"):
        result = _resolve_deps(effective)
    # Direct deps of CASMISSION
    assert "SPAWN" in result
    assert "GROUNDAI" in result
    # Transitive: SPAWN → UNITS
    assert "UNITS" in result
    # Transitive: GROUNDAI → COMMANDS → MARKERS
    assert "COMMANDS" in result
    assert "MARKERS" in result


def _build_from_modules(modules: dict) -> str:
    """Generate veaf-config.lua from a ``modules:`` block, through the build's own split of it."""
    from mission_builder.mission_builder_worker import _normalize_mission_yaml

    return generate_config_lua(_normalize_mission_yaml({"modules": modules}))


def test_skynet_monitor_keeps_the_declared_skynet(caplog):
    """#1273: SKYNET lives in the community block, not among the VEAF modules the dependency check
    read, so SKYNET_MONITOR saw it missing and added a second SKYNET with default settings, initialised
    before the declared one."""
    modules = {"SKYNET": {"enabled": True, "include_red_in_radio": True}, "SKYNET_MONITOR": True}
    with caplog.at_level(logging.WARNING, logger="veaf-tools"):
        out = _build_from_modules(modules)
    assert out.count("veafSkynet.initialize(") == 1
    assert "veafSkynet.initialize(true, false, false, false)" in out
    assert not any("SKYNET_MONITOR" in msg for msg in caplog.messages)


def test_skynet_monitor_honours_skynet_initialized_by_mission():
    """#1273: the SKYNET the dependency check added ignored `initialized_by_mission`, so the mission's
    own call came second."""
    modules = {"SKYNET": {"enabled": True, "initialized_by_mission": True}, "SKYNET_MONITOR": True}
    out = _build_from_modules(modules)
    assert "veafSkynet.initialize(" not in out


def test_skynet_monitor_still_adds_a_missing_skynet(caplog):
    """A SKYNET the mission never declares is still added, once, with its defaults, and said so."""
    with caplog.at_level(logging.WARNING, logger="veaf-tools"):
        out = _build_from_modules({"SKYNET_MONITOR": True})
    assert out.count("veafSkynet.initialize(") == 1
    assert "veafSkynet.initialize(true" not in out
    assert any("SKYNET_MONITOR" in msg and "SKYNET" in msg for msg in caplog.messages)


def test_skynet_monitor_turns_a_disabled_skynet_back_on(caplog):
    """A disabled SKYNET is turned back on under the rule every dependency follows, keeping its
    settings — known limitation: `SKYNET: false` still leaves its script out of the mission."""
    external = {"skynet": {"enabled": False, "debug_red": True}}
    with caplog.at_level(logging.WARNING, logger="veaf-tools"):
        _resolve_deps({"SKYNET_MONITOR": {}}, external)
    assert external["skynet"] == {"enabled": True, "debug_red": True}
    assert any("disabled" in msg and "SKYNET" in msg for msg in caplog.messages)


@pytest.mark.parametrize("security", [None, False])
def test_radio_always_initialises_security(security):
    """FIX-SECURITY-GROUP-LEVEL ticket 02: a secured `+` command is checked whether or not SECURITY is
    listed, and its refusal tells the pilot to type `/secu elevate`. That verb only exists once
    `veafSecurity.initialize()` has run, so a mission with RADIO initialises it, absent or `false`."""
    modules: dict = {"RADIO": True}
    if security is not None:
        modules["SECURITY"] = security
    out = generate_config_lua({"lua_modules": modules})
    assert "veafSecurity.initialize()" in out


def test_explicitly_disabled_module_skips_dep_check():
    """If module itself is enable: false, its dependencies are not checked."""
    effective = {"SPAWN": {"enable": False}}
    result = _resolve_deps(effective)
    # UNITS should NOT be auto-added since SPAWN is disabled
    assert "UNITS" not in result


# ---------------------------------------------------------------------------
# resolve_module_dependencies() — pure transitive dependency resolution
# ---------------------------------------------------------------------------


def test_resolve_module_dependencies_transitive():
    """CASMISSION must pull in its full transitive dependency closure."""
    added = resolve_module_dependencies({"CASMISSION"})
    # CASMISSION -> SPAWN, GROUNDAI; SPAWN -> UNITS; GROUNDAI -> COMMANDS; COMMANDS -> MARKERS
    for dep in ("SPAWN", "GROUNDAI", "COMMANDS", "MARKERS", "UNITS"):
        assert dep in added, f"{dep} should be auto-resolved"
    assert "CASMISSION" not in added  # never returns the input itself


def test_resolve_module_dependencies_skips_already_enabled():
    """Dependencies already in the enabled set are not returned again."""
    added = resolve_module_dependencies({"CASMISSION", "GROUNDAI", "SPAWN"})
    assert "GROUNDAI" not in added
    assert "SPAWN" not in added
    assert "COMMANDS" in added  # transitive deps still pulled in


def test_resolve_module_dependencies_leaf_and_empty():
    """A module with no dependencies (or an empty set) resolves to nothing."""
    assert resolve_module_dependencies({"MARKERS"}) == []
    assert resolve_module_dependencies(set()) == []


def test_tum_initialize_emitted_when_enabled():
    """TUM.initialize() is emitted when the tum community script is enabled (TUM-INIT)."""
    lua = generate_config_lua({"modules": {"RADIO": True}, "community_scripts": {"tum": True}})
    assert "TUM.initialize()" in lua
    assert "if TUM then" in lua


def test_tum_initialize_absent_when_disabled():
    """No TUM.initialize() when tum is disabled."""
    lua = generate_config_lua({"community_scripts": {"tum": False}})
    assert "TUM.initialize()" not in lua


def test_tum_initialize_absent_by_default():
    """TUM is opt-in: omitting it (vanilla / convert-v5 default) must NOT emit TUM.initialize() (TUM-AUTOINIT)."""
    # community_scripts present but TUM not listed → still disabled
    lua = generate_config_lua({"community_scripts": {"ctld": True}})
    assert "TUM.initialize()" not in lua
    # no community_scripts section at all → still disabled
    assert "TUM.initialize()" not in generate_config_lua({"modules": {"RADIO": True}})


def test_optout_script_still_enabled_by_default():
    """Opt-out scripts (e.g. ctld) stay enabled when absent — the opt-in change must not regress them."""
    from mission_builder.mission_builder_worker import _normalize_mission_yaml
    from veaf_libs.lua_config_generator import _community_enabled

    normalized = _normalize_mission_yaml({"modules": {"RADIO": True}})
    assert _community_enabled(normalized, "ctld") is True
    assert _community_enabled(normalized, "tum") is False


# ---------------------------------------------------------------------------
# _emit_airwave_zone — every emitted AirWaveZone method must exist in the Lua
# (regression guard for FIX-AIRWAVES-GENERATOR: emitting a non-existent setter
# crashed the mission at start with "attempt to call method '…' (a nil value)").
# ---------------------------------------------------------------------------

_VEAF_AIRWAVES_LUA = Path(__file__).resolve().parents[3] / "src" / "scripts" / "veaf" / "veafAirWaves.lua"


def _airwavezone_methods() -> set[str]:
    """Real ``AirWaveZone`` method names, parsed from the Lua source."""
    assert _VEAF_AIRWAVES_LUA.is_file(), f"veafAirWaves.lua not found at expected path: {_VEAF_AIRWAVES_LUA}"
    text = _VEAF_AIRWAVES_LUA.read_text(encoding="utf-8")
    return set(re.findall(r"function AirWaveZone:([A-Za-z_]\w*)\s*\(", text))


def _fully_populated_airwave_zone() -> dict:
    """An airwave-zone dict exercising every key ``_emit_airwave_zone`` reads."""
    return {
        "name": "Defense",
        "description": "Intercept zone",
        "player_coalitions": ["BLUE"],
        "zone_center_coordinates": "N42 E42",
        "trigger_zone_name": "ZONE-DEF",
        "zone_radius": 5000,
        "draw_zone": True,
        "respawn_default_offset": [0.1, 0.2],
        "respawn_radius": 300,
        "delay_before_activation": 30,
        "delay_between_waves": 120,
        "min_seconds_between_waves": 60,
        "max_seconds_between_waves": 180,
        "max_altitude_ft": 30000,
        "min_altitude_ft": 1000,
        "max_seconds_outside_ia": 45,
        "message_start": "Start",
        "message_wait_for_humans": "Wait",
        "message_wave_deployed": "Wave inbound",
        "message_end_zone": "Zone cleared",
        "message_end_all": "All cleared",
        "waves": [{"groups": "Wave1", "delay": 10, "number": "2", "bias": 1}],
        "minimum_life_percent": 50,
        "reset_when_dying": True,
        "follow_unit": "CVN-74",
        "links": ["Maykop"],
        "closed_once_active": True,
        "max_seconds_outside_players": 40,
        "start": True,
    }


def _emitted_methods(lines: list[str]) -> list[str]:
    """Every ``:method(`` call in an emitted builder chain."""
    return re.findall(r":([A-Za-z_]\w*)\s*\(", "\n".join(lines))


def test_emit_airwave_zone_only_real_methods():
    """Every method the generator emits must exist on ``AirWaveZone`` — otherwise
    the generated ``veaf-config.lua`` crashes the mission at start."""
    real = _airwavezone_methods()
    # sanity: the parser actually found the class methods
    assert {"setName", "setTriggerZone", "start"} <= real
    emitted = _emitted_methods(_emit_airwave_zone(_fully_populated_airwave_zone()))
    unknown = sorted(m for m in set(emitted) if m not in real)
    assert unknown == [], f"generator emits non-existent AirWaveZone methods: {unknown}"


def test_emit_airwave_zone_message_mapping():
    """The wave-deployed / end-zone messages map to the real setters, and the
    previously-fabricated names never reappear."""
    text = "\n".join(_emit_airwave_zone(_fully_populated_airwave_zone()))
    assert ":setMessageDeploy(" in text
    assert ":setMessageWon(" in text
    for bad in (
        "setMessageWaveDeployed",
        "setMessageEndZone",
        "setMessageEndAll",
        "setMinimumSecondsBetweenWaves",
        "setMaximumSecondsBetweenWaves",
    ):
        assert bad not in text


def test_emit_airwave_zone_delay_collapses_range_to_min():
    """A min/max range collapses to a single ``setDelayBetweenWaves(min)`` (the
    runtime has no random range); the fixed delay is the fallback."""
    text = "\n".join(_emit_airwave_zone(_fully_populated_airwave_zone()))
    assert ":setDelayBetweenWaves(60)" in text  # min wins over delay_between_waves=120
    assert text.count(":setDelayBetweenWaves(") == 1
    # fixed delay used when no range is configured
    assert ":setDelayBetweenWaves(90)" in "\n".join(_emit_airwave_zone({"name": "Z", "delay_between_waves": 90}))
    # an explicit zero delay is honoured (not skipped as falsy), for both keys
    assert ":setDelayBetweenWaves(0)" in "\n".join(_emit_airwave_zone({"name": "Z", "delay_between_waves": 0}))
    assert ":setDelayBetweenWaves(0)" in "\n".join(_emit_airwave_zone({"name": "Z", "min_seconds_between_waves": 0}))


# ---------------------------------------------------------------------------
# Community-script enable flags (FIX-VEAF-MODULE-GATING)
# ---------------------------------------------------------------------------


def test_disabled_community_scripts_emit_enable_false():
    """A disabled community script gets `veaf.setConfig("<id>", "enable", false)` so the
    framework's runtime gates (`if ctld and veaf.isEnabled("ctld")`) leave it alone."""
    lua = generate_config_lua({"community_scripts": {"ctld": False, "stts": False}})
    assert 'veaf.setConfig("ctld", "enable", false)' in lua
    assert 'veaf.setConfig("stts", "enable", false)' in lua


def test_enabled_community_scripts_emit_no_enable_flag():
    """Enabled (or default) community scripts emit no enable=false gate flag."""
    lua = generate_config_lua({"community_scripts": {"ctld": True}})
    assert 'veaf.setConfig("ctld", "enable", false)' not in lua


def test_mandatory_mist_never_emitted_as_disabled():
    """MiST is a mandatory dependency — never scaffolded as disabled even if listed false."""
    lua = generate_config_lua({"community_scripts": {"mist": False}})
    assert 'veaf.setConfig("mist", "enable", false)' not in lua


# ---------------------------------------------------------------------------
# COMBATZONE — activate zones at mission start (FEAT-COMBATZONE-ACTIVATE)
# ---------------------------------------------------------------------------


def test_combatzone_active_at_start_emits_activatezone_after_initialize():
    """A combat zone flagged ``active_at_start`` is activated after ``initialize()``."""
    yaml_data: dict = {
        "mission": {"name": "Test"},
        "lua_modules": {
            "COMBATZONE": {
                "combat_zones": [
                    {"zone_name": "OUTPOST_1", "active_at_start": True},
                    {"zone_name": "OUTPOST_2"},
                ]
            }
        },
    }
    lua = generate_config_lua(yaml_data)
    # Flagged zone is activated (silent), non-flagged zone is not.
    assert 'veafCombatZone.ActivateZone("OUTPOST_1", true)' in lua
    assert 'veafCombatZone.ActivateZone("OUTPOST_2"' not in lua
    # Activation must come AFTER initialize() (zones must be registered first).
    assert lua.index("veafCombatZone.initialize()") < lua.index('veafCombatZone.ActivateZone("OUTPOST_1", true)')


def test_combatzone_operation_active_at_start_is_activated_too():
    """An operation flagged ``active_at_start`` is activated like a zone (FEAT-OBJECTIVE-MISSION-PROMPT).

    An objective mission groups its objectives in an operation to get the "operation over" message,
    and has nobody to open the F10 menu before take-off: the key used to be silently ignored on one.
    """
    yaml_data: dict = {
        "mission": {"name": "Test"},
        "lua_modules": {
            "COMBATZONE": {
                "combat_zones": [
                    {"zone_name": "OBJ_1"},
                    {
                        "type": "operation",
                        "zone_name": "OP_STRIKE",
                        "active_at_start": True,
                        "tasking_orders": [{"zone_name": "OBJ_1"}],
                    },
                ]
            }
        },
    }
    lua = generate_config_lua(yaml_data)
    activation = 'veafCombatZone.ActivateZone("OP_STRIKE", true)'
    assert activation in lua
    assert lua.index("veafCombatZone.initialize()") < lua.index(activation)


def test_combatzone_scenery_targets_emit_one_setter_each_before_initialize():
    """``scenery_targets`` adds each map object id to the zone, before ``:initialize()``."""
    lua = generate_config_lua(_combatzone_yaml({"zone_name": "CZ-Bridge", "scenery_targets": [123456, 789]}))
    chain = lua[lua.index('setMissionEditorZoneName("CZ-Bridge")') :]
    assert ":addSceneryTarget(123456)" in chain
    assert ":addSceneryTarget(789)" in chain
    assert chain.index(":addSceneryTarget(789)") < chain.index(":initialize()")


@pytest.mark.parametrize("bad", ["123456", 12.5, True, -1, 0])
def test_combatzone_scenery_targets_refuse_what_is_not_an_object_id(bad: object) -> None:
    """A scenery id is a positive integer; anything else would be a target that can never die."""
    with pytest.raises(ValueError, match="scenery_targets"):
        generate_config_lua(_combatzone_yaml({"zone_name": "CZ-Bridge", "scenery_targets": [bad]}))


def test_combatzone_scenery_targets_on_an_operation_are_refused() -> None:
    """An operation completes on its tasks: map objects listed on it would be read by nothing."""
    with pytest.raises(ValueError, match="scenery_targets belongs on a zone"):
        generate_config_lua(_combatzone_yaml({"type": "operation", "zone_name": "OP", "scenery_targets": [1]}))


def test_combatzone_radio_group_and_prefix_emitted():
    """``radio_group_name`` / ``radio_menu_prefix`` map to the runtime setters."""
    yaml_data: dict = {
        "mission": {"name": "Test"},
        "lua_modules": {
            "COMBATZONE": {
                "combat_zones": [
                    {
                        "zone_name": "CZ-Alpha",
                        "friendly_name": "Alpha",
                        "radio_group_name": "North",
                        "radio_menu_prefix": "BLUE",
                    },
                    {"zone_name": "CZ-Bravo"},
                ]
            }
        },
    }
    lua = generate_config_lua(yaml_data)
    # The flagged zone gets both setters; the bare zone gets neither.
    assert ':setRadioGroupName("North")' in lua
    assert ':setRadioMenuPrefix("BLUE")' in lua
    assert lua.count(":setRadioGroupName(") == 1
    assert lua.count(":setRadioMenuPrefix(") == 1


# ---------------------------------------------------------------------------
# YAML-declared radio menus (FEAT-RADIO-YAML-MENUS, ADR 0011)
# ---------------------------------------------------------------------------


def test_action_flag_on_off_set():
    assert 'veafSpawn.missionMasterSetFlag("alpha", 1)' in _emit_action_call({"action": "flag.on", "flag": "alpha"})
    assert 'veafSpawn.missionMasterSetFlag("alpha", 0)' in _emit_action_call({"action": "flag.off", "flag": "alpha"})
    assert 'veafSpawn.missionMasterSetFlag("alpha", 5)' in _emit_action_call(
        {"action": "flag.set", "flag": "alpha", "value": 5}
    )


def test_action_flag_increment_decrement():
    assert 'veafSpawn.missionMasterAddValueToFlag("score", 1)' in _emit_action_call(
        {"action": "flag.increment", "flag": "score"}
    )
    assert 'veafSpawn.missionMasterAddValueToFlag("score", -1)' in _emit_action_call(
        {"action": "flag.decrement", "flag": "score"}
    )


def test_action_flag_numeric_name_stays_number():
    # A numeric flag id must not be quoted.
    assert "veafSpawn.missionMasterSetFlag(10, 1)" in _emit_action_call({"action": "flag.on", "flag": 10})


def test_action_message_uses_outtext():
    call = _emit_action_call({"action": "message", "text": "Go!"})
    assert "trigger.action.outText(" in call
    assert "Go!" in call


def test_action_qra_start_stop_guarded():
    start = _emit_action_call({"action": "qra.start", "qra": "QRA-Nord"})
    assert 'veafQraManager.get("QRA-Nord")' in start
    assert "if o then o:start() end" in start
    stop = _emit_action_call({"action": "qra.stop", "qra": "QRA-Nord"})
    assert "o:stop()" in stop


def test_action_airwave_verbs_guarded():
    for verb in ("start", "stop", "reset"):
        call = _emit_action_call({"action": f"airwave.{verb}", "airwave": "Wave-Est"})
        assert 'veafAirWaves.get("Wave-Est")' in call
        assert f"o:{verb}()" in call


def test_action_lua_resolves_the_function_at_click_time():
    # A closure, not a bare reference: `veaf-config.lua` loads before `mission-script.lua`, where
    # the documentation tells the maker to define the function (FIX-DEMO-MISSION-FINDINGS 01).
    call = _emit_action_call({"action": "lua", "function": "maMission.doStuff"})
    assert call == "function(...) return maMission.doStuff(...) end"


def test_action_lua_args_follow_the_closure():
    call = _emit_action_call({"action": "lua", "function": "maMission.doStuff", "args": [1, "x"]})
    assert call == 'function(...) return maMission.doStuff(...) end, {1, "x"}'


_RADIO_STUBS = """
veafRadio = {}
function veafRadio.command(name, fn, parameters) return { "command", name, fn, parameters } end
function veafRadio.securedCommand(name, fn, parameters) return { "securedcommand", name, fn, parameters } end
function veafRadio.mainmenu(...) return { ... } end
function veafRadio.menu(name, ...) return { "menu", name, { ... } } end
function veafRadio.createUserMenu(configuration) captured = configuration end
"""


@pytest.mark.parametrize(
    ("item", "expected"),
    [
        ({"command": "Run", "action": "lua", "function": "demo.spawnCsar"}, "nil"),
        ({"command": "Run", "action": "lua", "function": "demo.spawnCsar", "args": [1, "x"]}, "1/x"),
    ],
)
def test_lua_action_survives_a_function_defined_after_the_config(item: dict, expected: str) -> None:
    """The demo mission's whole config stopped at this line: `attempt to index global 'demo'`."""
    menu = "\n".join(_emit_user_menus({"tree": [item]}))
    # What veafRadio does at click time: call the function with the command's parameters.
    source = (
        _RADIO_STUBS
        + menu
        + "\n-- mission-script.lua, loaded after veaf-config.lua\n"
        + "demo = {}\n"
        + "function demo.spawnCsar(p) called = p and (p[1] .. '/' .. p[2]) or 'nil' end\n"
        + "local command = captured[1]\n"
        + "command[3](command[4])\n"
        + "print(called)\n"
    )
    result = run_lua(source)
    assert result.returncode == 0, result.stderr
    assert result.stdout.strip() == expected


def test_action_unknown_raises():
    with pytest.raises(ValueError):
        _emit_action_call({"action": "does.not.exist"})


def test_action_missing_target_raises():
    with pytest.raises(ValueError):
        _emit_action_call({"action": "flag.set", "flag": "a"})  # missing value
    with pytest.raises(ValueError):
        _emit_action_call({"action": "qra.start"})  # missing qra


def test_vocabulary_is_closed():
    # Guardrail: the documented v1 vocabulary, nothing more.
    assert set(RADIO_MENU_ACTIONS) == {
        "qra.start",
        "qra.stop",
        "airwave.start",
        "airwave.stop",
        "airwave.reset",
        "flag.on",
        "flag.off",
        "flag.set",
        "flag.increment",
        "flag.decrement",
        "message",
        "lua",
    }


def test_user_menus_basic_structure():
    user_menus = {
        "tree": [
            {
                "menu": "Drapeaux",
                "items": [{"command": "Activer ALPHA", "action": "flag.on", "flag": "alpha"}],
            }
        ]
    }
    lua = "\n".join(_emit_user_menus(user_menus))
    assert "veafRadio.createUserMenu(" in lua
    assert "veafRadio.mainmenu(" in lua
    assert 'veafRadio.menu("Drapeaux",' in lua
    assert 'veafRadio.command("Activer ALPHA",' in lua


def test_user_menus_restrict_to_group_passes_name():
    user_menus = {
        "restrict_to_group": "MM Ctrl",
        "tree": [{"command": "Ping", "action": "message", "text": "hi"}],
    }
    lua = "\n".join(_emit_user_menus(user_menus))
    # The group name is passed as createUserMenu's second argument.
    assert '"MM Ctrl"' in lua
    assert lua.rstrip().endswith(")")


def test_module_radio_menu_shortcut_qra():
    lua = "\n".join(_emit_module_radio_menu("QRA-Nord", "qra", ["start", "stop"], None))
    assert 'veafRadio.menu("QRA-Nord",' in lua
    assert 'veafQraManager.get("QRA-Nord")' in lua
    assert "o:start()" in lua
    assert "o:stop()" in lua


# FIX-SCRATCH-MISSION-FINDINGS ticket 22: the generated Start / Stop commands were plain
# `veafRadio.command`, open to every player. `radio_menu_secured: true` emits them secured, which the
# runtime can only enforce per group (`veafRadio._proxyMethod` refuses a command posted without one),
# so it requires `radio_menu_restrict_to_group` — checked at build rather than discovered in flight.


def test_module_radio_menu_secured_emits_secured_commands():
    lua = "\n".join(_emit_module_radio_menu("QRA-Nord", "qra", ["start", "stop"], "MM Ctrl", secured=True))
    assert lua.count("veafRadio.securedCommand(") == 2
    assert "veafRadio.command(" not in lua
    assert '"MM Ctrl"' in lua


def test_module_radio_menu_is_open_unless_asked():
    lua = "\n".join(_emit_module_radio_menu("QRA-Nord", "qra", ["start", "stop"], "MM Ctrl"))
    assert "securedCommand" not in lua


def test_module_radio_menu_secured_without_a_group_is_a_build_error():
    with pytest.raises(ValueError, match="QRA-Nord.*radio_menu_restrict_to_group"):
        _emit_module_radio_menu("QRA-Nord", "qra", ["start", "stop"], None, secured=True)


def test_generate_qra_radio_menu_secured():
    yaml_data: dict = {
        "lua_modules": {"QRA": {}},
        "qra": {
            "definitions": [
                {
                    "name": "QRA-Nord",
                    "coalition": "RED",
                    "radio_menu": True,
                    "radio_menu_secured": True,
                    "radio_menu_restrict_to_group": "MM Ctrl",
                }
            ]
        },
    }
    lua = generate_config_lua(yaml_data)
    assert "veafRadio.securedCommand(" in lua


def test_generate_airwave_radio_menu_secured():
    yaml_data: dict = {
        "lua_modules": {
            "AIRWAVES": {
                "airwave_zones": [
                    {
                        "name": "Zone BVR",
                        "radio_menu": True,
                        "radio_menu_secured": True,
                        "radio_menu_restrict_to_group": "MM Ctrl",
                    }
                ]
            }
        },
    }
    assert "veafRadio.securedCommand(" in generate_config_lua(yaml_data)


def test_user_menus_secured_command():
    user_menus = {
        "restrict_to_group": "MM Ctrl",
        "tree": [{"command": "Arrêter", "action": "qra.stop", "qra": "QRA-Nord", "secured": True}],
    }
    lua = "\n".join(_emit_user_menus(user_menus))
    assert 'veafRadio.securedCommand("Arrêter",' in lua


def test_user_menus_secured_command_without_a_group_is_a_build_error():
    user_menus = {
        "tree": [{"menu": "M", "items": [{"command": "X", "action": "message", "text": "t", "secured": True}]}]
    }
    with pytest.raises(ValueError, match="restrict_to_group"):
        _emit_user_menus(user_menus)


def test_generate_qra_radio_menu_shortcut():
    yaml_data: dict = {
        "lua_modules": {"QRA": {}},
        "qra": {"definitions": [{"name": "QRA-Nord", "coalition": "RED", "radio_menu": True}]},
    }
    lua = generate_config_lua(yaml_data)
    assert "veafRadio.createUserMenu(" in lua
    assert 'veafQraManager.get("QRA-Nord")' in lua


def test_generate_qra_without_radio_menu_emits_no_usermenu():
    yaml_data: dict = {
        "lua_modules": {"QRA": {}},
        "qra": {"definitions": [{"name": "QRA-Nord", "coalition": "RED"}]},
    }
    lua = generate_config_lua(yaml_data)
    assert "veafRadio.createUserMenu(" not in lua


def test_generate_radio_user_menus():
    yaml_data: dict = {
        "lua_modules": {
            "RADIO": {"user_menus": {"tree": [{"command": "Activer ALPHA", "action": "flag.on", "flag": "alpha"}]}}
        },
    }
    lua = generate_config_lua(yaml_data)
    assert "veafRadio.createUserMenu(" in lua
    assert 'veafSpawn.missionMasterSetFlag("alpha", 1)' in lua


# ---------------------------------------------------------------------------
# lua action: build-time function verification (ticket 03)
# ---------------------------------------------------------------------------

_YAML_WITH_LUA_REF: dict = {
    "modules": {
        "RADIO": {
            "user_menus": {
                "tree": [
                    {
                        "menu": "Custom",
                        "items": [
                            {"command": "Run", "action": "lua", "function": "maMission.doStuff"},
                            {"command": "Flag", "action": "flag.on", "flag": "a"},
                        ],
                    }
                ]
            }
        }
    }
}


def test_collect_radio_lua_functions():
    assert collect_radio_lua_functions(_YAML_WITH_LUA_REF) == ["maMission.doStuff"]


def test_collect_radio_lua_functions_none():
    assert collect_radio_lua_functions({"modules": {"RADIO": {}}}) == []


def test_find_undefined_lua_functions_reports_missing():
    assert find_undefined_lua_functions(_YAML_WITH_LUA_REF, "-- empty corpus") == ["maMission.doStuff"]


def test_find_undefined_lua_functions_ok_when_defined_dotted():
    corpus = "function maMission.doStuff()\n  return 1\nend"
    assert find_undefined_lua_functions(_YAML_WITH_LUA_REF, corpus) == []


def test_find_undefined_lua_functions_ok_when_assigned():
    corpus = "maMission.doStuff = function() end"
    assert find_undefined_lua_functions(_YAML_WITH_LUA_REF, corpus) == []


def test_find_undefined_lua_functions_deduplicates():
    yaml_data = {
        "modules": {
            "RADIO": {
                "user_menus": {
                    "tree": [
                        {"command": "A", "action": "lua", "function": "m.f"},
                        {"command": "B", "action": "lua", "function": "m.f"},
                    ]
                }
            }
        }
    }
    assert find_undefined_lua_functions(yaml_data, "-- none") == ["m.f"]


# ---------------------------------------------------------------------------
# Sourcery follow-ups: args type-check + label escaping
# ---------------------------------------------------------------------------


def test_action_lua_args_must_be_a_list():
    with pytest.raises(ValueError):
        _emit_action_call({"action": "lua", "function": "m.f", "args": "oops"})


def test_menu_and_command_labels_are_escaped():
    node = {"menu": 'Say "hi"', "items": [{"command": 'quote " here', "action": "flag.on", "flag": "a"}]}
    lua = "\n".join(_emit_menu_node(node, ""))
    # A double quote in a label must go through a Lua long-string, not a broken "..." literal
    assert 'veafRadio.menu("Say "hi""' not in lua
    assert '[[Say "hi"]]' in lua
    assert '[[quote " here]]' in lua


def test_combatzone_completable_false_emits_setter():
    """``completable: false`` keeps a zone alive (a zone that must never auto-complete)."""
    yaml_data: dict = {
        "mission": {"name": "Test"},
        "lua_modules": {"COMBATZONE": {"combat_zones": [{"zone_name": "BLUE_DEFENCE", "completable": False}]}},
    }
    assert ":setCompletable(false)" in generate_config_lua(yaml_data)


def test_combatzone_completable_default_emits_nothing():
    """Absent or true, nothing is emitted (the runtime already defaults to completable)."""
    for zone in ({"zone_name": "CZ"}, {"zone_name": "CZ", "completable": True}):
        yaml_data: dict = {
            "mission": {"name": "Test"},
            "lua_modules": {"COMBATZONE": {"combat_zones": [zone]}},
        }
        assert "setCompletable" not in generate_config_lua(yaml_data)


def test_combatzone_rename_units_sequentially_false_emits_setter():
    """``rename_units_sequentially: false`` keeps a respawned group's original unit names (#289)."""
    yaml_data: dict = {
        "mission": {"name": "Test"},
        "lua_modules": {"COMBATZONE": {"combat_zones": [{"zone_name": "CZ", "rename_units_sequentially": False}]}},
    }
    assert ":setRenameUnitsSequentially(false)" in generate_config_lua(yaml_data)


def test_combatzone_rename_units_sequentially_default_emits_nothing():
    """Absent or true, nothing is emitted, so an existing mission's generated Lua does not move."""
    for zone in ({"zone_name": "CZ"}, {"zone_name": "CZ", "rename_units_sequentially": True}):
        yaml_data: dict = {
            "mission": {"name": "Test"},
            "lua_modules": {"COMBATZONE": {"combat_zones": [zone]}},
        }
        assert "setRenameUnitsSequentially" not in generate_config_lua(yaml_data)


def _combatzone_yaml(zone: dict) -> dict:
    """Build a minimal mission carrying a single combat *zone*."""
    return {
        "mission": {"name": "Test"},
        "lua_modules": {"COMBATZONE": {"combat_zones": [zone]}},
    }


def test_combatzone_enemy_coalition_blue_emits_setter():
    """FEAT-COMBATZONE-RED-SIDE — a red-side zone completes on its blue units, not red ones."""
    lua = generate_config_lua(_combatzone_yaml({"zone_name": "CZ-Red", "enemy_coalition": "BLUE"}))
    assert ":setEnemyCoalition(coalition.side.BLUE)" in lua


def test_combatzone_enemy_coalition_is_case_insensitive():
    lua = generate_config_lua(_combatzone_yaml({"zone_name": "CZ-Red", "enemy_coalition": "blue"}))
    assert ":setEnemyCoalition(coalition.side.BLUE)" in lua


def test_combatzone_enemy_coalition_red_or_absent_emits_nothing():
    """RED is the runtime default, so existing generated configs stay byte-identical."""
    for zone in ({"zone_name": "CZ"}, {"zone_name": "CZ", "enemy_coalition": "RED"}):
        assert "setEnemyCoalition" not in generate_config_lua(_combatzone_yaml(zone))


def test_combatzone_enemy_coalition_rejects_unknown_value():
    """A typo must fail loudly: silently falling back to RED would give a zone that
    completes on its first check, which is the very bug this feature fixes."""
    with pytest.raises(ValueError, match="enemy_coalition"):
        generate_config_lua(_combatzone_yaml({"zone_name": "CZ", "enemy_coalition": "NEUTRAL"}))


def test_combatzone_enemy_coalition_rejects_blank_value():
    """A blank value is an authoring mistake, not a request for the default — a truthiness
    check would skip validation and silently produce a RED zone."""
    for blank in ("", "   "):
        with pytest.raises(ValueError, match="enemy_coalition"):
            generate_config_lua(_combatzone_yaml({"zone_name": "CZ", "enemy_coalition": blank}))


def test_combatzone_enemy_coalition_tolerates_surrounding_whitespace():
    lua = generate_config_lua(_combatzone_yaml({"zone_name": "CZ", "enemy_coalition": " blue "}))
    assert ":setEnemyCoalition(coalition.side.BLUE)" in lua


def test_combatzone_radio_menu_coalition_emits_the_side():
    """FEAT-COMBATZONE-MENU-COALITION — override who sees the zone's F10 menu."""
    lua = generate_config_lua(_combatzone_yaml({"zone_name": "CZ", "radio_menu_coalition": "RED"}))
    assert ":setRadioMenuCoalition(coalition.side.RED)" in lua


def test_combatzone_radio_menu_coalition_all_is_a_string():
    """ALL is not a `coalition.side` constant — it is the runtime's "show to everyone" sentinel."""
    lua = generate_config_lua(_combatzone_yaml({"zone_name": "CZ", "radio_menu_coalition": "all"}))
    assert ':setRadioMenuCoalition("all")' in lua
    assert "coalition.side.ALL" not in lua


def test_combatzone_radio_menu_coalition_absent_emits_nothing():
    """Absent, the runtime derives it from enemy_coalition."""
    assert "setRadioMenuCoalition" not in generate_config_lua(_combatzone_yaml({"zone_name": "CZ"}))


def test_combatzone_radio_menu_coalition_rejects_unknown_value():
    for bad in ("NEUTRAL", "", "  "):
        with pytest.raises(ValueError, match="radio_menu_coalition"):
            generate_config_lua(_combatzone_yaml({"zone_name": "CZ", "radio_menu_coalition": bad}))


def _qra_yaml(*definitions: dict) -> dict:
    """Build a minimal mission carrying QRA *definitions* (internal `qra:` repr)."""
    return {
        "mission": {"name": "Test"},
        "lua_modules": {"QRA": {}},
        "qra": {"definitions": list(definitions)},
    }


def test_qra_started_by_default():
    """Without ``active_at_start``, a QRA is armed at mission start (unchanged behaviour)."""
    lua = generate_config_lua(_qra_yaml({"name": "QRA-Nord", "coalition": "RED"}))
    assert 'setName("QRA-Nord")' in lua
    assert ":start()" in lua


def test_qra_active_at_start_false_omits_start():
    """``active_at_start: false`` leaves the QRA declared but not armed."""
    lua = generate_config_lua(_qra_yaml({"name": "QRA-Dormant", "coalition": "RED", "active_at_start": False}))
    # Still declared and named, so `qra.start` (or a script) can arm it later.
    assert 'setName("QRA-Dormant")' in lua
    assert ":start()" not in lua


def test_qra_active_at_start_true_emits_start():
    """An explicit ``active_at_start: true`` behaves like the default."""
    lua = generate_config_lua(_qra_yaml({"name": "QRA-Nord", "coalition": "RED", "active_at_start": True}))
    assert ":start()" in lua


def test_qra_mixed_active_at_start_only_skips_the_flagged_one():
    """Only the flagged QRA is left unarmed; the others still start."""
    lua = generate_config_lua(
        _qra_yaml(
            {"name": "QRA-Armed", "coalition": "RED"},
            {"name": "QRA-Dormant", "coalition": "RED", "active_at_start": False},
        )
    )
    assert lua.count(":start()") == 1
    # The single :start() belongs to the armed QRA's chain, before the dormant one begins.
    assert lua.index('setName("QRA-Armed")') < lua.index(":start()") < lua.index('setName("QRA-Dormant")')


# --------------------------------------------------------------------------------------------
# SECREV-2 / VMR-058 — respawn_default_offset was indexed as value[0] / value[1] with no check.
# These offsets come from a hand-written mission.yaml, so a typo produced an IndexError or a
# TypeError naming nothing, and a *string* was worse than that: "12"[0] is "1", so it emitted
# silently wrong Lua instead of failing.
# --------------------------------------------------------------------------------------------


@pytest.mark.parametrize(
    "bad",
    [
        5,  # a scalar where a pair was meant
        [1],  # one element
        [1, 2, 3],  # three
        "12",  # a string, which used to index character-wise
        {"x": 1, "y": 2},  # a mapping
        [True, 2],  # bool is an int in Python, but not a coordinate
        [None, 2],
    ],
)
def test_a_malformed_respawn_offset_is_refused_with_the_setting_name(bad: object) -> None:
    with pytest.raises(ValueError) as caught:
        _emit_airwave_zone({"name": "Z", "respawn_default_offset": bad})

    assert "respawn_default_offset" in str(caught.value), str(caught.value)


def test_a_well_formed_respawn_offset_still_emits_the_call() -> None:
    lua = "\n".join(_emit_airwave_zone({"name": "Z", "respawn_default_offset": [10, -20]}))

    assert ":setRespawnDefaultOffset(10, -20)" in lua


# --------------------------------------------------------------------------------------------
# SECREV-2 / VMR-059 — `qra_section.get("silence_all", False)` meant the `is not None` guard was
# true whatever the mission said, so every QRA mission emitted ToggleAllSilence(false) even when
# silence was never mentioned. Harmless at runtime (veafQraManager.AllSilence is already false)
# but the guard read as "only when configured".
# --------------------------------------------------------------------------------------------


def test_silence_is_not_mentioned_when_the_mission_does_not_ask_for_it() -> None:
    lua = generate_config_lua(_qra_yaml({"name": "QRA-Nord", "coalition": "RED"}))

    assert "ToggleAllSilence" not in lua


def test_silence_all_true_still_emits_the_call() -> None:
    mission = _qra_yaml({"name": "QRA-Nord", "coalition": "RED"})
    mission["qra"]["silence_all"] = True

    assert "VeafQRA.ToggleAllSilence(true)" in generate_config_lua(mission)


def test_silence_all_false_is_still_honoured_when_written_explicitly() -> None:
    # An explicit `false` is a statement of intent and must survive the round trip from a v5 mission.
    mission = _qra_yaml({"name": "QRA-Nord", "coalition": "RED"})
    mission["qra"]["silence_all"] = False

    assert "VeafQRA.ToggleAllSilence(false)" in generate_config_lua(mission)


# --------------------------------------------------------------------------------------------
# SECREV-2 / VMR-060 — named-point coordinates were interpolated *quoted*, so coord.LLtoLO got
# strings and worked only through Lua coercion; and neither they nor the point's name (which the
# finding does not mention) were escaped, so a quote produced Lua that does not parse.
# --------------------------------------------------------------------------------------------


def _named_points(*points: dict) -> dict:
    return {
        "mission": {"name": "Test"},
        "lua_modules": {"NAMEDPOINTS": {"custom_points": list(points)}},
    }


def test_named_point_coordinates_are_emitted_as_numbers() -> None:
    lua = generate_config_lua(_named_points({"name": "Alpha", "lat": 41.5, "lon": 42.25}))

    assert "coord.LLtoLO(41.5, 42.25)" in lua
    assert 'coord.LLtoLO("41.5"' not in lua, "quoted coordinates relied on Lua coercing them"


def test_a_numeric_string_coordinate_is_still_accepted() -> None:
    # mission.yaml is hand-written and YAML happily yields a string here; that must keep working.
    lua = generate_config_lua(_named_points({"name": "Alpha", "lat": "41.5", "lon": "42.25"}))

    assert "coord.LLtoLO(41.5, 42.25)" in lua


def test_a_non_numeric_coordinate_is_refused_naming_the_point() -> None:
    with pytest.raises(ValueError) as caught:
        generate_config_lua(_named_points({"name": "Bravo", "lat": "north", "lon": 42.0}))

    message = str(caught.value)
    assert "Bravo" in message and "lat" in message, message


def test_a_quote_in_a_point_name_does_not_break_the_generated_lua() -> None:
    lua = generate_config_lua(_named_points({"name": 'Point "Zulu"', "lat": 1.0, "lon": 2.0}))

    # `_emit_lua_string` wraps it in a long bracket, which needs no escaping at all. What must not
    # appear is the old raw interpolation, `name = "Point "Zulu""`, which does not parse as Lua.
    assert '[[Point "Zulu"]]' in lua, lua
    assert 'name = "Point "Zulu""' not in lua


# --------------------------------------------------------------------------------------------
# SECREV-2 / VMR-040 — veafSecurity.lua ships two password hashes common to every mission, in a
# public repository. Declaring your own used to *widen* the accepted set instead of closing it, so
# the well-known password still opened the mission. password_MM was always replaced rather than
# extended; there was no reason for the asymmetry.
# --------------------------------------------------------------------------------------------


def _security_yaml(**security: object) -> dict:
    return {"mission": {"name": "Test"}, "lua_modules": {}, "security": security}


def test_declaring_your_own_hashes_clears_the_shipped_ones() -> None:
    lua = generate_config_lua(_security_yaml(disabled=False, password_hashes=["deadbeef"]))

    assert "veafSecurity.password_L1 = {}" in lua
    assert 'veafSecurity.password_L1["deadbeef"] = true' in lua
    # Order matters: clearing after adding would throw the mission's own hash away.
    assert lua.index("veafSecurity.password_L1 = {}") < lua.index('veafSecurity.password_L1["deadbeef"]')


def test_the_admin_table_is_cleared_too() -> None:
    # checkPassword_L1 accepts L1 *or L0*, so leaving the shipped L0 hash in place would keep opening
    # every L1 gate and make the whole change decorative.
    lua = generate_config_lua(_security_yaml(disabled=False, password_hashes=["deadbeef"]))

    assert "veafSecurity.password_L0 = {}" in lua
    assert "veafSecurity.password_L9 = {}" in lua


def test_a_mission_that_declares_nothing_keeps_the_shipped_defaults() -> None:
    # No silent behaviour change for the missions that never configured a password.
    lua = generate_config_lua(_security_yaml(disabled=False))

    assert "veafSecurity.password_L0 = {}" not in lua
    assert "veafSecurity.password_L1 = {}" not in lua


def test_mission_master_hashes_are_still_replaced() -> None:
    lua = generate_config_lua(_security_yaml(disabled=False, password_mm_hashes=["cafe"]))

    assert "veafSecurity.password_MM = {}" in lua
    assert 'veafSecurity.password_MM["cafe"] = true' in lua


def test_hide_names_is_not_written_when_the_field_is_absent():
    """Silence leaves `veaf.lua`'s own default, and lets a `module_settings:` line survive.

    Same rule as `SecurityDisabled` and `DynamicSpawn`: writing a Python default here would overwrite a
    migration-hatch line ~145 lines earlier without a word, which is the defect
    FIX-MODULE-SETTINGS-OVERWRITTEN was about.
    """
    lua = generate_config_lua({"mission": {"name": "X"}})
    assert "HideNamesFromSpawnedGroups" not in lua


def test_hide_names_false_reaches_the_generated_config():
    """The case a mission maker actually wants: see the real names while building.

    The default is `true` — a spawned group is named `[r]-<invented>#<id>` so a player cannot read a
    zone's contents off the F10 map — so `false` is the deliberate choice and must be emitted.
    """
    lua = generate_config_lua({"mission": {"name": "X", "hide_names_from_spawned_groups": False}})
    assert "veaf.HideNamesFromSpawnedGroups = false" in lua


def test_hide_names_true_is_written_when_stated():
    """An explicit `true` is a statement, not a default, so it must be emitted rather than assumed.

    The claim that it *beats a `module_settings:` line* used to be in this docstring with nothing
    testing it — and it was false: the hatch is emitted after the mission block, so in Lua it won.
    That claim now lives in `test_a_documented_mission_field_beats_a_module_settings_leftover`, with a
    case that actually contains both forms. Asserting the emitted constant while the docstring
    described the applied behaviour is the same trap as `test_defaultSpawnRadii`.
    """
    lua = generate_config_lua({"mission": {"name": "X", "hide_names_from_spawned_groups": True}})
    assert "veaf.HideNamesFromSpawnedGroups = true" in lua


def test_a_documented_mission_field_beats_a_module_settings_leftover():
    """Both forms in one mission.yaml: the documented field wins and the hatch entry is dropped.

    Raised by Sourcery on #795, and measured before believing it: the mission block is emitted first
    and `module_settings:` after, so Lua took the hatch's value and the field the reference documents
    did nothing. Which one *should* win is settled by the reference itself, where `module_settings:` is
    described as a migration path rather than a permanent override.
    """
    lua = generate_config_lua(
        {
            "mission": {"name": "X", "hide_names_from_spawned_groups": True},
            "module_settings": {"veaf.HideNamesFromSpawnedGroups": False},
        }
    )
    assignments = [line for line in lua.splitlines() if "HideNamesFromSpawnedGroups" in line]
    assert len(assignments) == 1, f"one assignment, not two: {assignments}"
    assert "= true" in assignments[0], "the mission field's value, not the hatch's"


def test_dropping_the_leftover_is_said_out_loud(caplog):
    """Silently ignoring a line someone wrote is the defect this whole area is about.

    `FIX-MODULE-SETTINGS-OVERWRITTEN` was not about a wrong value but about a setting that *looks*
    applied. Removing the hatch entry without a word would be the same failure from the other side.
    """
    with caplog.at_level(logging.WARNING):
        generate_config_lua(
            {
                "mission": {"name": "X", "hide_names_from_spawned_groups": False},
                "module_settings": {"veaf.HideNamesFromSpawnedGroups": True},
            }
        )
    warnings = [record.message for record in caplog.records if record.levelno >= logging.WARNING]
    assert any("HideNamesFromSpawnedGroups" in message for message in warnings), warnings
    assert any("hide_names_from_spawned_groups" in message for message in warnings), (
        "the warning must name the field that won, or the reader cannot act on it"
    )


def test_the_hatch_still_works_on_its_own():
    """The migration path must keep working for a mission that has not adopted the new field.

    The whole point of dropping the entry is that the mission field asked for something else. With no
    mission field there is nothing to defer to, and removing the line would be a regression for every
    mission converted from v5.
    """
    lua = generate_config_lua(
        {
            "mission": {"name": "X"},
            "module_settings": {"veaf.HideNamesFromSpawnedGroups": False},
        }
    )
    assert "veaf.HideNamesFromSpawnedGroups = false" in lua


def test_unrelated_module_settings_are_untouched():
    """Only the superseded key yields; the hatch is generic and must stay generic."""
    lua = generate_config_lua(
        {
            "mission": {"name": "X", "hide_names_from_spawned_groups": True},
            "module_settings": {
                "veaf.HideNamesFromSpawnedGroups": False,
                "veafSkynet.DelayForStartup": 150,
            },
        }
    )
    assert "veafSkynet.DelayForStartup = 150" in lua
    assert "veaf.HideNamesFromSpawnedGroups = true" in lua
    assert "veaf.HideNamesFromSpawnedGroups = false" not in lua


def test_hide_names_appears_in_the_yaml_template():
    """A field nobody can find is a field nobody uses: this one was reachable only through the API
    reference, which is not where a mission maker looks."""
    template = generate_mission_yaml_template()
    assert "hide_names_from_spawned_groups" in template


# ---------------------------------------------------------------------------
# COMBATZONE — `includes:`, difficulty levels on the same targets (FIX-SCRATCH-MISSION-FINDINGS 10)
# ---------------------------------------------------------------------------


def _combatzones_yaml(*zones: dict) -> dict:
    """Build a minimal mission carrying the given combat zones, in that order."""
    return {"mission": {"name": "Test"}, "lua_modules": {"COMBATZONE": {"combat_zones": list(zones)}}}


def test_combatzone_includes_emits_the_transitive_closure_after_every_zone_exists():
    """HARD includes MEDIUM which includes EASY: HARD borrows both, whatever the definition order."""
    lua = generate_config_lua(
        _combatzones_yaml(
            {"zone_name": "HARD", "includes": ["MEDIUM"]},
            {"zone_name": "MEDIUM", "includes": ["EASY"]},
            {"zone_name": "EASY"},
        )
    )
    hard_medium = 'veafCombatZone.GetZone("HARD"):addZoneElementsFromZoneNamed("MEDIUM")'
    hard_easy = 'veafCombatZone.GetZone("HARD"):addZoneElementsFromZoneNamed("EASY")'
    medium_easy = 'veafCombatZone.GetZone("MEDIUM"):addZoneElementsFromZoneNamed("EASY")'
    for call in (hard_medium, hard_easy, medium_easy):
        assert call in lua
    assert 'GetZone("EASY"):addZoneElementsFromZoneNamed' not in lua
    # after the last zone is built, before the module initializes
    last_zone = lua.index('setMissionEditorZoneName("EASY")')
    for call in (hard_medium, hard_easy, medium_easy):
        assert last_zone < lua.index(call) < lua.index("veafCombatZone.initialize()")


def test_combatzone_includes_matches_names_like_the_runtime_does():
    """The runtime looks zones up case-insensitively; so does the check."""
    lua = generate_config_lua(_combatzones_yaml({"zone_name": "Hard", "includes": ["easy"]}, {"zone_name": "EASY"}))
    assert 'veafCombatZone.GetZone("Hard"):addZoneElementsFromZoneNamed("easy")' in lua


def test_combatzone_without_includes_emits_no_borrowing():
    lua = generate_config_lua(_combatzones_yaml({"zone_name": "A"}, {"zone_name": "B"}))
    assert "addZoneElementsFromZoneNamed" not in lua


def test_combatzone_includes_rejects_an_unknown_zone():
    """At runtime an unknown name is a line in dcs.log and a level missing its lower levels."""
    with pytest.raises(ValueError, match="includes.*NOPE"):
        generate_config_lua(_combatzones_yaml({"zone_name": "HARD", "includes": ["NOPE"]}))


def test_combatzone_includes_rejects_an_operation():
    with pytest.raises(ValueError, match="includes.*OP"):
        generate_config_lua(
            _combatzones_yaml({"zone_name": "HARD", "includes": ["OP"]}, {"type": "operation", "zone_name": "OP"})
        )


def test_combatzone_includes_rejects_a_cycle():
    with pytest.raises(ValueError, match="cycle"):
        generate_config_lua(
            _combatzones_yaml({"zone_name": "A", "includes": ["B"]}, {"zone_name": "B", "includes": ["A"]})
        )


def test_combatzone_includes_rejects_itself():
    with pytest.raises(ValueError, match="cycle"):
        generate_config_lua(_combatzones_yaml({"zone_name": "A", "includes": ["A"]}))


def test_combatzone_includes_must_be_a_list():
    """A bare string would otherwise be read one letter at a time."""
    with pytest.raises(ValueError, match="includes.*list"):
        generate_config_lua(_combatzones_yaml({"zone_name": "A", "includes": "B"}, {"zone_name": "B"}))


# ---------------------------------------------------------------------------
# The mission's airfield channels, for the ATIS and the welcome brief (FEAT-AIRFIELD-FREQS-IN-ATIS 03)
# ---------------------------------------------------------------------------


def test_mission_channels_are_written_for_the_scripts():
    lua = generate_config_lua(
        {},
        mission_channels={
            22: {"alias": "Base-Batumi", "title": 'Batumi "16X"', "freqs": {"uhf": 270.3, "vhf": 130.3}},
        },
    )
    assert "veafAirbases.MissionChannels = {" in lua
    assert '[22] = { alias = "Base-Batumi", title = "Batumi \\"16X\\"", uhf = 270.3, vhf = 130.3 },' in lua


def test_no_mission_channel_no_block():
    assert "MissionChannels" not in generate_config_lua({})
    assert "MissionChannels" not in generate_config_lua({}, mission_channels={})


# ---------------------------------------------------------------------------
# The named channels of the radio plan, for DCSServerBot and the website's live radio
# ---------------------------------------------------------------------------

_MAGIC = {"side": "blue", "kind": "support", "name": "Magic", "title": 'Magic "AWACS"', "freq": 282.2, "mod": "AM"}


def test_radio_presets_are_written_and_the_module_started():
    lua = generate_config_lua({}, radio_presets=[_MAGIC])
    assert "if veafRadioPresets then" in lua
    assert (
        '{ side = "blue", kind = "support", name = "Magic", title = "Magic \\"AWACS\\"", freq = 282.2, mod = "AM" },'
        in lua
    )
    assert "    veafRadioPresets.initialize()" in lua


def test_no_radio_preset_no_block():
    assert "veafRadioPresets" not in generate_config_lua({})
    assert "veafRadioPresets" not in generate_config_lua({}, radio_presets=[])


def test_radio_presets_block_runs_as_lua():
    # GIVEN the block, after a stand-in of the module that records its start
    block = "\n".join(_emit_radio_presets([_MAGIC, {**_MAGIC, "name": "Archer", "freq": 40.5, "mod": "FM"}]))
    source = (
        "veafRadioPresets = { initialize = function() STARTED = true end }\n"
        + block
        + """
assert(STARTED, "initialize() not called")
assert(#veafRadioPresets.Plan == 2)
assert(veafRadioPresets.Plan[1].title == 'Magic "AWACS"')
assert(veafRadioPresets.Plan[2].freq == 40.5 and veafRadioPresets.Plan[2].mod == "FM")
print("ok")
"""
    )
    # WHEN
    result = run_lua(source)
    # THEN
    assert result.returncode == 0, result.stderr
    assert result.stdout.strip() == "ok"


# ---------------------------------------------------------------------------
# One module's init error does not stop the others (FIX-DEMO-MISSION-FINDINGS 02)
# ---------------------------------------------------------------------------

# Any global the generated file touches and the test does not care about answers with a table that
# accepts every call and index, so the file runs end to end on nothing but these lines.
_AUTO_STUBS = """
local function auto()
    return setmetatable({}, { __index = function() return auto() end, __call = function() return auto() end })
end
setmetatable(_G, { __index = function() return auto() end })
initialized = {}
local function module(name, fails)
    return { initialize = function()
        if fails then error(name .. " exploded") end
        initialized[#initialized + 1] = name
    end }
end
veaf = setmetatable({ Id = "VEAF", config = {}, setConfig = function() end, loggers = {
    get = function() return { error = function(_, text, ...) print("ERROR " .. string.format(text, ...)) end } end,
} }, { __index = function() return auto() end })
veafRadio = module("RADIO")
veafNamedPoints = module("NAMEDPOINTS", true)
veafSpawn = module("SPAWN")
veafCommands = module("COMMANDS")
"""


def test_a_module_that_raises_does_not_stop_the_ones_after_it() -> None:
    """On the demo mission a CTLD init error left no combat zone, QRA, asset or IADS."""
    config = generate_config_lua({"lua_modules": {"NAMEDPOINTS": {}, "SPAWN": {}, "RADIO": {}}})
    result = run_lua(_AUTO_STUBS + config + "\nprint('INITIALIZED ' .. table.concat(initialized, ','))\n")

    assert result.returncode == 0, result.stderr
    assert "INITIALIZED RADIO,SPAWN,COMMANDS" in result.stdout
    error_lines = [line for line in result.stdout.splitlines() if line.startswith("ERROR")]
    assert len(error_lines) == 1
    assert error_lines[0].startswith("ERROR NAMEDPOINTS init failed:")
    assert "NAMEDPOINTS exploded" in error_lines[0]
