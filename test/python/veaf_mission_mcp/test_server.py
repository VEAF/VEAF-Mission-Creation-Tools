import asyncio
import json
from pathlib import Path

import pytest
from mcp.server.mcpserver.exceptions import ToolError
from veaf_mission_mcp import server
from veaf_mission_mcp.catalog import ActionCatalog, ActionNotFoundError
from veaf_mission_mcp.models import ActionSpec
from veaf_mission_mcp.response_budget import MAX_RESPONSE_CHARS, MAX_SCHEMA_CHARS, to_text

# The tests below call the module functions directly, which proves the *catalog* works but says
# nothing about the server: every one of them would still pass while the MCP client connected and
# saw no tools at all — the failure `main()`'s comment warns about. The two that follow go through
# `mcp` itself, so a decorator that silently stopped registering (or an argument shape that stopped
# being accepted) fails here instead of in DCS. `asyncio.run` rather than pytest-asyncio: the
# listing API is a coroutine, and this needs no new dependency for two calls.


def test_capabilities_reports_server_name_and_a_version() -> None:
    result = server.capabilities()

    assert result["name"] == "veaf-mission-mcp"
    assert result["version"]


def test_list_catalog_includes_the_default_actions() -> None:
    names = {spec["name"] for spec in server.list_catalog()}

    assert "describe_mission" in names


def test_list_catalog_is_compact_by_default() -> None:
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 14: 67 388 characters, saved to a file instead of shown."""
    import json

    compact = server.list_catalog()
    assert isinstance(compact, list)
    assert set(compact[0]) == {"name", "summary"}
    assert all(len(entry["summary"]) <= 200 for entry in compact)
    assert len(json.dumps(compact)) < 20000
    full = server.list_catalog(full=True)
    assert isinstance(full, list), "the standard profile gives every spec at once, as before"
    assert [entry["name"] for entry in compact] == [entry["name"] for entry in full]


#: What a compact answer keeps under the response ceiling, so a test fails before an answer is cut: about three
#: actions of the catalogue (FIX-MCP-LIST-CATALOG-COMPACT-CAP).
COMPACT_MARGIN_CHARS = 300


@pytest.mark.usefixtures("compact")
def test_the_compact_catalogue_lists_every_action_under_the_ceiling_with_a_margin() -> None:
    """FIX-MCP-LIST-CATALOG-COMPACT-CAP 01: 77 actions were 7 921 characters, and the 78th would have cut the list.

    When this fails, the catalogue has grown: shorten what each entry says, never cut the list.
    """
    compact = server.list_catalog()
    assert isinstance(compact, dict), "the compact catalogue is one object {name: summary}"
    assert list(compact) == [spec.name for spec in server.CATALOG.list_catalog()]
    # 60 characters, but the few actions whose compact summary steers a small model (describe_mission_prompt).
    assert all(len(text) <= 60 or server.CATALOG.compact_summary(name) for name, text in compact.items())
    blocks, _ = _tool_blocks("list_catalog", {})
    assert json.loads(blocks[0]) == compact, "the answer the model reads is the whole catalogue, not a cut one"
    assert len(blocks[0]) <= MAX_RESPONSE_CHARS - COMPACT_MARGIN_CHARS


@pytest.mark.usefixtures("compact")
def test_list_catalog_full_pages_every_spec_under_the_ceiling() -> None:
    """MCP-CONTEXT-BUDGET: every full spec at once was 158 037 characters; one page fits a response."""
    compact = server.list_catalog()
    assert isinstance(compact, dict)
    names: list[str] = []
    offset: int | None = 0
    while offset is not None:
        page = server.list_catalog(full=True, offset=offset)
        assert isinstance(page, dict)
        assert len(to_text(page)) <= MAX_SCHEMA_CHARS
        assert page["total"] == len(compact)
        assert "parameters_schema" in page["actions"][0]
        names += [entry["name"] for entry in page["actions"]]
        offset = page["next_offset"]
    assert names == list(compact)


def _tool_blocks(tool: str, arguments: dict[str, object]) -> tuple[list[str], object]:
    """Call a tool through the MCP server; return its text blocks and its structured copy."""
    result = asyncio.run(server.mcp.call_tool(tool, arguments))
    assert not result.is_error
    return [block.text for block in result.content], result.structured_content


def test_every_discovery_tool_answers_one_compact_block_without_a_structured_copy() -> None:
    """MCP-CONTEXT-BUDGET: `list_catalog` came as 75 blocks plus a copy, objects indented by two."""
    for tool, arguments in (
        ("list_catalog", {}),
        ("describe_action", {"name": "describe_map"}),
        ("run_action", {"name": "describe_known_limitations", "params": {}}),
    ):
        blocks, structured = _tool_blocks(tool, arguments)
        assert len(blocks) == 1, tool
        assert structured is None, tool
        assert "\n" not in blocks[0], tool
        json.loads(blocks[0])


@pytest.mark.usefixtures("compact")
def test_a_response_over_the_ceiling_is_cut_with_the_action_s_own_way_to_read_on(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server, "CATALOG", ActionCatalog())
    server.CATALOG.register(
        ActionSpec(name="_test_big", description="Big.", parameters_schema={"type": "object", "properties": {}}),
        lambda _p: {"text": "é" * 40_000},
        oversize_hint="Read it by slices.",
    )
    blocks, _ = _tool_blocks("run_action", {"name": "_test_big", "params": {}})
    assert len(blocks[0]) <= MAX_RESPONSE_CHARS
    cut = json.loads(blocks[0])
    assert cut["truncated"] is True
    assert cut["total_chars"] > MAX_RESPONSE_CHARS
    assert cut["how_to_read_the_rest"] == "Read it by slices."
    assert cut["head"].startswith('{"text":"éé')


@pytest.mark.usefixtures("compact")
def test_a_call_asking_for_everything_is_not_cut(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(server, "CATALOG", ActionCatalog())
    server.CATALOG.register(
        ActionSpec(
            name="_test_all",
            description="All.",
            parameters_schema={"type": "object", "properties": {"all": {"type": "boolean"}}},
        ),
        lambda _p: "x" * 40_000,
        uncapped_when=lambda p: bool(p.get("all")),
    )
    blocks, _ = _tool_blocks("run_action", {"name": "_test_all", "params": {"all": True}})
    assert blocks[0] == "x" * 40_000
    blocks, _ = _tool_blocks("run_action", {"name": "_test_all", "params": {}})
    assert json.loads(blocks[0])["truncated"] is True


def test_describe_action_returns_the_describe_mission_spec() -> None:
    spec = server.describe_action("describe_mission")

    assert spec["name"] == "describe_mission"
    assert "mission_path" in spec["parameters_schema"]["properties"]


def test_describe_action_raises_a_clear_error_for_an_unknown_name() -> None:
    with pytest.raises(ActionNotFoundError):
        server.describe_action("does_not_exist")


def _call_error(name: str, params: dict[str, object]) -> str:
    """Run an action through the MCP server and return the error text the client reads.

    In process, `call_tool` raises the `ToolError` whose message the client would receive.
    """
    with pytest.raises(ToolError) as caught:
        asyncio.run(server.mcp.call_tool("run_action", {"name": name, "params": params}))
    return str(caught.value)


def test_run_action_raises_a_clear_error_for_an_unknown_name() -> None:
    assert "does_not_exist" in _call_error("does_not_exist", {})


# FIX-SCRATCH-MISSION-FINDINGS ticket 19, point 7. `mcp` 2.x hands the client nothing but
# "Error executing tool run_action" for any exception other than its own `ToolError` — so a misnamed
# parameter, and every refusal an action words with care, reached the agent as that one line.


def test_a_misnamed_parameter_is_named_to_the_client(tmp_path: Path) -> None:
    message = _call_error("describe_map", {"mision_path": str(tmp_path)})
    assert "mission_path" in message
    assert "mision_path" in message


def test_a_missing_parameter_is_named_to_the_client() -> None:
    assert "mission_path" in _call_error("describe_map", {})


def test_an_action_refusal_reaches_the_client_with_its_message(tmp_path: Path) -> None:
    missing = tmp_path / "nowhere.miz"
    assert "nowhere.miz" in _call_error("describe_map", {"mission_path": str(missing)})


def test_run_action_dispatches_describe_mission_end_to_end(sample_miz: Path) -> None:
    result = server.run_action("describe_mission", {"miz_path": str(sample_miz)})

    assert {g["name"] for g in result["groups"]} == {"Blue Recon Flight", "Red Armor Section"}
    assert result["zones"][0]["name"] == "combatZone_Test"


def test_the_server_registers_the_four_discovery_tools() -> None:
    # Exact equality on purpose, not a subset: the module docstring commits to a **fixed** discovery
    # surface rather than one MCP tool per mission-editing action, so a fifth tool appearing is a
    # design change this test exists to surface. Relaxing this to a subset would let it through.
    names = {tool.name for tool in asyncio.run(server.mcp.list_tools())}

    assert names == {"capabilities", "list_catalog", "describe_action", "run_action"}


def test_the_server_tells_any_client_to_read_the_authoring_guide_first() -> None:
    """FEAT-AI-ASSISTANT-ANY-CLIENT, FEAT-AI-ZERO-SETUP: every client is pointed at the guide.

    The instructions stay short on purpose: a client puts them in every session's prompt, so they
    point at the guide instead of carrying it.
    """
    instructions = server.mcp.instructions or ""

    assert "describe_authoring_guide" in instructions
    assert "describe_known_limitations" in instructions
    assert "skill" not in instructions
    assert len(instructions) < 1000


def test_calling_a_tool_through_the_server_returns_its_value() -> None:
    result = asyncio.run(server.mcp.call_tool("capabilities", {}))

    assert not result.is_error
    assert result.structured_content == {"name": "veaf-mission-mcp", "version": server.VERSION}


def test_self_update_stays_out_of_a_development_run(monkeypatch: pytest.MonkeyPatch) -> None:
    """From `poetry run`, sys.executable is python.exe: there is no installed veaf-tools to update."""
    monkeypatch.delattr("sys.frozen", raising=False)
    monkeypatch.setattr(server, "start_update_if_due", lambda *_a, **_k: pytest.fail("must not check"))

    assert server.self_update() == "not_frozen"


def test_self_update_respects_check_updates_off(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr("sys.frozen", True, raising=False)
    monkeypatch.setattr("veaf_libs.user_config.get_check_updates", lambda: False)
    monkeypatch.setattr(server, "start_update_if_due", lambda *_a, **_k: pytest.fail("must not check"))

    assert server.self_update() == "disabled"


def test_self_update_checks_the_running_executable(monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    exe = tmp_path / "veaf-tools.exe"
    monkeypatch.setattr("sys.frozen", True, raising=False)
    monkeypatch.setattr("sys.executable", str(exe))
    monkeypatch.setattr("veaf_libs.user_config.get_check_updates", lambda: True)
    monkeypatch.setenv("VEAF_HOME", str(tmp_path / "home"))
    seen: list = []
    monkeypatch.setattr(server, "start_update_if_due", lambda *a, **_k: seen.append(a) or "started")

    assert server.self_update() == "started"
    assert seen == [(server.VERSION, exe.resolve(), tmp_path / "home")]


def test_self_update_never_raises(monkeypatch: pytest.MonkeyPatch) -> None:
    """An update is not worth a server that does not start."""
    monkeypatch.setattr("sys.frozen", True, raising=False)
    monkeypatch.setattr("veaf_libs.user_config.get_check_updates", lambda: True)

    def boom(*_a: object, **_k: object) -> str:
        raise RuntimeError("disk on fire")

    monkeypatch.setattr(server, "start_update_if_due", boom)

    assert server.self_update() == "failed"


def test_self_update_leaves_a_pinned_pre_release_alone(monkeypatch: pytest.MonkeyPatch) -> None:
    """Testing a pre-release: the server must stay on the version the scaffolded missions get."""
    monkeypatch.setattr("sys.frozen", True, raising=False)
    monkeypatch.setenv("VEAF_MCP_UPDATER_TAG", "published-v6.31.0-rc1")
    monkeypatch.setattr(server, "start_update_if_due", lambda *_a, **_k: pytest.fail("must not check"))

    assert server.self_update() == "pinned"


def test_the_standard_profile_cuts_nothing(monkeypatch: pytest.MonkeyPatch) -> None:
    """MCP-CONTEXT-BUDGET: Claude and the large-context clients get every answer whole, as before the lot."""
    monkeypatch.setattr(server, "CATALOG", ActionCatalog())
    server.CATALOG.register(
        ActionSpec(name="_test_big", description="Big.", parameters_schema={"type": "object", "properties": {}}),
        lambda _p: "x" * 40_000,
    )
    blocks, _ = _tool_blocks("run_action", {"name": "_test_big", "params": {}})
    assert blocks[0] == "x" * 40_000


def test_describe_units_says_how_to_filter_a_cut_answer() -> None:
    hint = server.CATALOG.oversize_hint("describe_units") or ""
    assert "group_name" in hint and "include_route" in hint


@pytest.mark.usefixtures("compact")
def test_the_compact_catalogue_steers_a_simple_mission_away_from_the_mission_prompts() -> None:
    """Run 7: the catalogue's summary of describe_mission_prompt sent a local model to a 50 000-character prompt."""
    summaries = server.list_catalog()
    assert isinstance(summaries, dict)
    assert "recipe" in summaries["describe_mission_prompt"]
    assert "FIRST" in summaries["describe_authoring_guide"]


def test_the_standard_catalogue_keeps_the_descriptions_first_sentence() -> None:
    summaries = {entry["name"]: entry["summary"] for entry in server.list_catalog()}
    assert summaries["describe_mission_prompt"].startswith("When a user asks for a new mission")


def test_the_parameter_names_a_model_invents_are_read_as_the_published_ones() -> None:
    """Run 7 lost five calls to `type_contains` and `which`."""
    by_alias = server.run_action("list_unit_types", {"type_contains": "MiG-29"})
    assert by_alias == server.run_action("list_unit_types", {"name_contains": "MiG-29"})


def test_actions_sent_together_run_one_at_a_time(monkeypatch: pytest.MonkeyPatch) -> None:
    """Local run 12: two set_airbase_coalition sent at once both loaded the folder; the second save erased the first."""
    import threading
    import time

    monkeypatch.setattr(server, "CATALOG", ActionCatalog())
    running = {"now": 0, "most": 0}
    guard = threading.Lock()

    def slow(_params: dict[str, object]) -> str:
        with guard:
            running["now"] += 1
            running["most"] = max(running["most"], running["now"])
        time.sleep(0.05)
        with guard:
            running["now"] -= 1
        return "ok"

    server.CATALOG.register(
        ActionSpec(name="_test_slow", description="Slow.", parameters_schema={"type": "object", "properties": {}}), slow
    )

    async def together() -> None:
        await asyncio.gather(
            *(server.mcp.call_tool("run_action", {"name": "_test_slow", "params": {}}) for _ in range(4))
        )

    asyncio.run(together())
    assert running["most"] == 1
