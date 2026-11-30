"""FEAT-MCP-EDIT-PROMPTS: nine MCP prompts that add one thing to a mission that already exists.

Like the four mission prompts (`test_prompts.py`), every test goes through the SDK client (`prompts/list`,
`prompts/get`) wired to the real server object: that is the door Cherry Studio knocks on.
"""

import asyncio
import re
from typing import Any

import pytest
from mcp import Client
from mcp.shared.exceptions import MCPError
from veaf_libs.bundled_data import read_bundled_text
from veaf_mission_mcp import server
from veaf_mission_mcp.oracle import list_countries, list_unit_types

#: What a refused `prompts/get` raises through the in-process client: the error, alone or wrapped.
REFUSED = (MCPError, ExceptionGroup)
#: The four mission prompts of phase 1, listed first.
MISSION_PROMPTS = ["mission_one_shot", "open_training", "mission_dynamique", "campagne_persistante"]
#: Each edit prompt, the arguments it must require, and the actions its message must cite.
EDIT: dict[str, tuple[set[str], set[str]]] = {
    "ajouter_qra": ({"mission", "lieu"}, {"create_qra", "list_payloads"}),
    "ajouter_zone_de_combat": ({"mission", "lieu", "contenu"}, {"create_combat_zone", "list_shortcuts"}),
    "ajouter_jtac": ({"mission", "lieu"}, {"add_group", "set_mission_module"}),
    "ajouter_groupe_au_sol": ({"mission", "lieu", "unites", "camp"}, {"add_group", "list_unit_types"}),
    "ajouter_ravitailleur_ou_awacs": ({"mission", "lieu", "role"}, {"add_air_group", "edit_route"}),
    "ajouter_farp": ({"mission", "lieu"}, {"add_farp"}),
    "ajouter_groupe_aeronaval": ({"mission", "lieu"}, {"add_carrier_group"}),
    "ajouter_cap_a_la_demande": ({"mission", "lieu"}, {"create_cap_mission", "list_payloads"}),
    "ajouter_statique": ({"mission", "lieu", "objet", "camp"}, {"add_group", "list_unit_types"}),
}
NAMES = list(EDIT)
#: The folder every filled-in call names: a placeholder, since a test value would be one mission's.
FOLDER = "<dossier>"
#: The required arguments of each prompt, as Cherry sends them: strings.
FILLED: dict[str, dict[str, str]] = {
    "ajouter_qra": {"mission": FOLDER, "lieu": "<lieu>"},
    "ajouter_zone_de_combat": {"mission": FOLDER, "lieu": "<lieu>", "contenu": "<contenu>"},
    "ajouter_jtac": {"mission": FOLDER, "lieu": "<lieu>"},
    "ajouter_groupe_au_sol": {"mission": FOLDER, "lieu": "<lieu>", "unites": "<unités>", "camp": "bleu"},
    "ajouter_ravitailleur_ou_awacs": {"mission": FOLDER, "lieu": "<lieu>", "role": "AWACS"},
    "ajouter_farp": {"mission": FOLDER, "lieu": "<lieu>"},
    "ajouter_groupe_aeronaval": {"mission": FOLDER, "lieu": "<lieu>"},
    "ajouter_cap_a_la_demande": {"mission": FOLDER, "lieu": "<lieu>"},
    "ajouter_statique": {"mission": FOLDER, "lieu": "<lieu>", "objet": "<objet>", "camp": "rouge"},
}


async def _list() -> list[Any]:
    async with Client(server.mcp) as client:
        return (await client.list_prompts()).prompts


async def _get(name: str, arguments: dict[str, str]) -> str:
    async with Client(server.mcp) as client:
        result = await client.get_prompt(name, arguments)
    assert len(result.messages) == 1
    assert result.messages[0].role == "user"
    content = result.messages[0].content
    assert content.type == "text"
    return str(content.text)


def get(name: str, arguments: dict[str, str] | None = None) -> str:
    return asyncio.run(_get(name, FILLED[name] if arguments is None else arguments))


def _edit_prompts() -> list[Any]:
    return [p for p in asyncio.run(_list()) if p.name in EDIT]


def _cited_actions(text: str) -> set[str]:
    """The names between backticks: prompts write only actions that way."""
    return set(re.findall(r"`([a-z][a-z0-9_]*)`", text))


def test_the_server_lists_the_nine_edit_prompts_after_the_mission_prompts() -> None:
    prompts = asyncio.run(_list())

    assert [p.name for p in prompts] == [*MISSION_PROMPTS, *NAMES]
    assert all(p.title and p.title.startswith("Ajouter") and p.description for p in prompts[4:])


def test_required_arguments_are_flagged_and_the_others_are_optional() -> None:
    for prompt in _edit_prompts():
        required = {a.name for a in prompt.arguments or [] if a.required}
        assert required == EDIT[prompt.name][0], prompt.name


def test_every_argument_has_a_french_description_a_pilot_can_read() -> None:
    for prompt in _edit_prompts():
        for argument in prompt.arguments or []:
            assert argument.description, f"{prompt.name}.{argument.name}"
            assert not re.search(
                r"\b(the|of|name|path|folder|default|blank|empty)\b", argument.description, re.IGNORECASE
            ), f"{prompt.name}.{argument.name}: {argument.description!r}"
            if not argument.required:  # what happens when the pilot leaves it empty
                assert "Vide" in argument.description, f"{prompt.name}.{argument.name}"


def test_every_prompt_names_the_mission_folder_and_a_place() -> None:
    for prompt in _edit_prompts():
        arguments = {a.name: a.description for a in prompt.arguments or []}
        assert "mission.yaml" in arguments["mission"], prompt.name
        # The place is a name or the mission table's x/y, which the pilot is told the meaning of.
        assert "nord" in arguments["lieu"] and "est" in arguments["lieu"], prompt.name


@pytest.mark.parametrize("name", NAMES)
def test_a_missing_required_argument_is_refused(name: str) -> None:
    for missing in EDIT[name][0]:
        arguments = {key: value for key, value in FILLED[name].items() if key != missing}
        with pytest.raises(REFUSED):
            get(name, arguments)


@pytest.mark.parametrize("name", NAMES)
def test_the_message_edits_the_named_folder_and_builds_once_at_the_end(name: str) -> None:
    text = get(name)

    assert f"dossier {FOLDER}" in text
    assert "Ne change rien d'autre" in text
    assert "`describe_authoring_guide`" in text
    assert "ne me les repose pas" in text
    assert "`geocode`" in text  # a place given by its name
    assert "x (vers le nord) et y (vers l'est)" in text  # a place given in numbers: the mission table's meaning
    assert "N'invente aucune valeur" in text
    # Validate then build, once, at the end: the last two actions the message names, in that order.
    tail = text[text.index("`validate_mission`") :]
    assert "une seule fois" in text[text.index("À la fin") :]
    assert tail.index("`validate_mission`") < tail.index("`build_mission`")
    assert text.count("`build_mission`") == 1
    assert len(text) < 1_600


@pytest.mark.parametrize("name", NAMES)
def test_the_message_cites_the_actions_of_its_family(name: str) -> None:
    assert EDIT[name][1] <= _cited_actions(get(name))


#: Actions an edit prompt cites that the guide does not name: their catalogue descriptions say what they do.
NOT_IN_THE_GUIDE = {"describe_mission_config"}


@pytest.mark.parametrize("name", NAMES)
def test_every_cited_action_exists_and_the_guide_names_it(name: str) -> None:
    cited = _cited_actions(get(name))
    catalogue = {spec.name for spec in server.CATALOG.list_catalog()}
    guide = read_bundled_text("veaf_mission_mcp", "data", "authoring-guide.md")

    assert cited <= catalogue, cited - catalogue
    taught = {a for a in cited if f"`{a}`" in guide or a == "describe_authoring_guide" or a in NOT_IN_THE_GUIDE}
    assert cited <= taught, cited - taught


@pytest.mark.usefixtures("compact")
@pytest.mark.parametrize("name", NAMES)
def test_compact_profile_serves_the_same_prompts_and_hides_no_cited_action(name: str) -> None:
    assert set(NAMES) <= {p.name for p in asyncio.run(_list())}
    assert _cited_actions(get(name)) <= set(server.list_catalog())


@pytest.mark.parametrize("name", NAMES)
def test_blank_optional_arguments_count_as_absent(name: str) -> None:
    """Cherry may send an empty string for a field the user left empty."""
    prompt = next(p for p in _edit_prompts() if p.name == name)
    blanks = {a.name: " " for a in prompt.arguments or [] if not a.required}

    assert blanks, name
    assert get(name, {**FILLED[name], **blanks}) == get(name)


@pytest.mark.parametrize("name", NAMES)
def test_special_characters_pass_through_unchanged(name: str) -> None:
    nasty = "Ké\"ro'sène `x` {nom} \\ %s ça"
    text = get(name, {**FILLED[name], "lieu": nasty})

    assert nasty in text


@pytest.mark.parametrize("name", ["ajouter_groupe_au_sol", "ajouter_statique", "ajouter_qra", "ajouter_farp"])
def test_a_side_other_than_red_or_blue_is_refused_and_either_language_is_read(name: str) -> None:
    with pytest.raises(REFUSED):
        get(name, {**FILLED[name], "camp": "vert"})
    assert re.search(r"Camp[^:\n]* : rouge\.", get(name, {**FILLED[name], "camp": " RED "}))
    assert re.search(r"Camp[^:\n]* : bleu\.", get(name, {**FILLED[name], "camp": "Bleu"}))


def test_qra_delay_counts_from_the_first_intrusion() -> None:
    bare = get("ajouter_qra")
    assert "Camp qui défend la zone : rouge" in bare  # enemy interceptors by default
    assert "Rayon de la zone protégée : 40 km" in bare
    assert "décollage dès la première intrusion" in bare
    assert "Aérodrome de départ" not in bare  # the tool takes the side's airfield nearest the zone

    full = get(
        "ajouter_qra",
        {
            **FILLED["ajouter_qra"],
            "base": "<aérodrome>",
            "rayon_km": "60",
            "appareils": "<appareils>",
            "renfort": "4",
            "delai_s": "900",
            "camp": "bleu",
        },
    )
    assert "Aérodrome de départ : <aérodrome>" in full
    assert "Rayon de la zone protégée : 60 km" in full
    assert "Appareils par groupe : <appareils>" in full
    assert "Un second groupe décolle à partir de 4 intrus" in full
    assert "900 s après la première intrusion dans la zone, pas après le début de la mission" in full
    assert "Camp qui défend la zone : bleu" in full


def test_combat_zone_is_inactive_by_default_and_uses_veaf_aliases() -> None:
    bare = get("ajouter_zone_de_combat")
    assert "Contenu : <contenu>" in bare
    assert "Rayon : 6 km" in bare
    assert "Active au début de la mission : non" in bare
    assert "alias VEAF" in bare
    assert "Camp des unités de la zone : rouge" in bare

    active = get("ajouter_zone_de_combat", {**FILLED["ajouter_zone_de_combat"], "active": "OUI", "nom": "<nom>"})
    assert "Active au début de la mission : oui" in active
    assert "Nom de la zone : <nom>" in active
    with pytest.raises(REFUSED):
        get("ajouter_zone_de_combat", {**FILLED["ajouter_zone_de_combat"], "active": "peut-être"})


def test_jtac_code_and_frequency_go_together() -> None:
    bare = get("ajouter_jtac")
    assert "Code laser : 1511" in bare
    assert "Fréquence : 35.55 FM" in bare
    assert "`describe_mission_config`" in bare  # the ASSETS block is replaced whole: keep what it lists

    both = get(
        "ajouter_jtac", {**FILLED["ajouter_jtac"], "code_laser": "1688", "frequence": "31.5", "modulation": "am"}
    )
    assert "Code laser : 1688" in both
    assert "Fréquence : 31.5 AM" in both
    assert "demande-moi" not in both

    for one in ({"code_laser": "1688"}, {"frequence": "31.5"}):
        text = get("ajouter_jtac", {**FILLED["ajouter_jtac"], **one})
        assert "demande-moi celui qui manque" in text
        assert "1511" not in text and "35.55" not in text  # no default half-pair


def test_ground_group_may_hold_fire() -> None:
    bare = get("ajouter_groupe_au_sol")
    assert "Unités : <unités>" in bare
    assert "Peut tirer : oui" in bare
    assert "`list_countries`" in bare
    held = get("ajouter_groupe_au_sol", {**FILLED["ajouter_groupe_au_sol"], "tir": "non", "pays": "<pays>"})
    assert "Peut tirer : non" in held
    assert "Pays : <pays>" in held


@pytest.mark.parametrize(
    ("role", "what"),
    [
        ("AWACS", "un AWACS"),
        ("ravitailleur à perche", "un ravitailleur à perche"),
        ("Panier", "un ravitailleur à panier"),
    ],
)
def test_tanker_or_awacs_reads_the_role(role: str, what: str) -> None:
    text = get("ajouter_ravitailleur_ou_awacs", {**FILLED["ajouter_ravitailleur_ou_awacs"], "role": role})

    assert f"ajoute {what}" in text
    assert "plan radio VEAF" in text


def test_tanker_or_awacs_refuses_an_unknown_role() -> None:
    with pytest.raises(REFUSED):
        get("ajouter_ravitailleur_ou_awacs", {**FILLED["ajouter_ravitailleur_ou_awacs"], "role": "bombardier"})


def test_farp_carrier_cap_and_static_carry_their_defaults() -> None:
    farp = get("ajouter_farp")
    assert "Type : FARP" in farp
    assert "Fréquence : 127.5 AM" in farp  # the tool's own default
    carrier = get("ajouter_groupe_aeronaval")
    assert "Porte-avions : Stennis" in carrier
    assert "TACAN : 74X" in carrier
    assert "en mer" in carrier
    cap = get("ajouter_cap_a_la_demande", {**FILLED["ajouter_cap_a_la_demande"], "menu": "<menu>"})
    assert "Nom dans le menu F10 : <menu>" in cap
    assert "Camp : bleu" in cap
    static = get("ajouter_statique")
    assert "Objet : <objet>" in static


def _all_texts() -> str:
    """Everything a pilot or the model reads from the edit prompts: titles, descriptions, messages."""
    parts: list[str] = []
    for prompt in _edit_prompts():
        parts += [prompt.title or "", prompt.description or ""]
        parts += [a.description or "" for a in prompt.arguments or []]
        parts.append(get(prompt.name))
    return "\n".join(parts)


#: The DCS default sides' countries: valid on any map (the guide's own rule, `test_oracle.py`).
COUNTRIES_ANYWHERE = {"USA", "Russia"}
#: Unit types a prompt may name because they are valid on any map: the guide's interceptor example, the
#: JTAC family's own name, and the choices the carrier and FARP actions offer (a menu, not one mission's).
TYPES_ANYWHERE = {
    "MiG-29A",
    "JTAC",
    *server.CATALOG.describe_action("add_carrier_group").parameters_schema["properties"]["carrier_type"]["enum"],
    *server.CATALOG.describe_action("add_farp").parameters_schema["properties"]["farp_type"]["enum"],
}


def test_no_prompt_keeps_a_value_of_one_mission() -> None:
    """A replay copied Israel and a Merkava into a mission that had nothing to do with them."""
    texts = _all_texts()

    countries = {c["name"] for c in list_countries()["countries"]} - COUNTRIES_ANYWHERE
    found = {name for name in countries if re.search(rf"(?<![\w-]){re.escape(name)}(?![\w-])", texts)}
    assert not found, f"a country of one mission: {found}"

    types = {u["type"] for u in list_unit_types()["units"] if len(u["type"]) > 3} - TYPES_ANYWHERE
    found = {t for t in types if re.search(rf"(?<![\w-]){re.escape(t)}(?![\w-])", texts)}
    assert not found, f"a unit type of one mission: {found}"
