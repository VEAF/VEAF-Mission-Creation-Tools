"""MCP prompts a pilot fills in: one per kind of mission (FEAT-MCP-PROMPTS).

A client such as Cherry Studio lists the server's prompts, asks the user for each argument in a dialog,
then inserts the text returned here in its input box, where the user rereads and sends it. The model
receives that text.

Each prompt answers the first question of the authoring guide, *which kind of mission?*, for the user:
a one-shot mission with objectives, an Open Training, a persistent campaign (one Foothold-style mission),
a multi-mission campaign (several missions, one per evening). It **does not copy** the
mission prompt of that kind: it gathers the closed answers the prompt asks first (map, era, aircraft...)
and tells the model to load the prompt with ``describe_mission_prompt`` and follow it from its first
section. The guide and the mission prompts stay the single source. What needs a discussion, a table to
validate or a measure stays with the mission prompt: scenario, objectives, front, zones, escorts, and
the date, time and weather, which the prompt proposes (a persistent campaign fixes none at all).

The multi-mission campaign is the exception: no mission prompt holds its steps, so its message carries the
sequence itself (`campaign_init`, `campaign_validate`, `campaign_next`).

Nine more prompts edit a mission that already exists (FEAT-MCP-EDIT-PROMPTS): each adds one thing, of
one family David chose (a QRA, a combat zone, a JTAC, a ground group, a tanker or an AWACS, a FARP, a
carrier group, an on-demand CAP, a static). Their message names the actions of that family and leaves
their parameters to the guide, which the model reads first; it ends with one validation and one build.

An action is written between backticks and nothing else is: a test reads the backticks to check that
each action exists, in the catalogue both profiles serve, and that the authoring guide teaches it.
"""

import re
from typing import Annotated, Any

from pydantic import Field

#: The languages a mission prompt is written in (`describe_mission_prompt`'s `lang`).
LANGUAGES = ("fr", "en")


def _text(value: str) -> str:
    """Return a free-text argument trimmed; the empty string when the user left it blank."""
    return value.strip()


def _language(langue: str) -> str:
    """Return the language asked for, ``fr`` when blank.

    Args:
        langue: ``fr`` or ``en``, any case, or blank.

    Returns:
        The language code.

    Raises:
        ValueError: When the value is neither ``fr`` nor ``en``.
    """
    value = _text(langue).lower() or LANGUAGES[0]
    if value not in LANGUAGES:
        raise ValueError(f"langue must be one of {LANGUAGES}, got {langue!r}")
    return value


def _given(label: str, value: str, default: str | None = None) -> str:
    """Write one answer the user gave, or the default one, or nothing when there is neither.

    Args:
        label: What the answer is about, at the start of the line.
        value: What the user typed; may be blank.
        default: What the prompt applies when the user typed nothing; ``None`` for no line at all.

    Returns:
        The line, with its trailing newline, or the empty string.
    """
    text = _text(value) or default
    return f"- {label} : {text}.\n" if text else ""


def _request(title: str, kind: str, langue: str, answers: str, dossier: str, left_to_the_prompt: str) -> str:
    """Build the short message every mission prompt returns.

    Args:
        title: The kind of mission, in the user's words.
        kind: The `describe_mission_prompt` kind that holds its prompt.
        langue: The language of the mission and of that prompt.
        answers: The lines of answers the user already gave.
        dossier: The folder the user named, blank for none.
        left_to_the_prompt: What the mission prompt still asks, in a clause.

    Returns:
        The French text the client puts in the user's input box.
    """
    lang = _language(langue)
    folder = _text(dossier)
    where = f"Dossier de la mission : {folder}." if folder else "Dossier : demande-moi où le créer."
    # Built in a variable: the i18n guard reads a returned literal as English prose, and this is a French
    # prompt for the model, chosen by `lang`, not a message of the tool.
    message = (
        f"Je veux créer une {title}.\n"
        f'Charge le prompt de ce type avec `describe_mission_prompt` (kind : "{kind}", lang : "{lang}") '
        "et suis-le dès sa première section, après avoir lu le guide (`describe_authoring_guide`).\n"
        "Mes réponses aux premières questions du prompt (ne me les repose pas) :\n"
        f"{answers}"
        f"- Langue de la mission et de ses textes : {lang}.\n"
        f"{where}\n"
        f"Le reste ({left_to_the_prompt}), le prompt me le demande ou le propose : une question à la fois."
    )
    return message


def mission_one_shot(
    carte: Annotated[
        str, Field(description="Carte DCS de la mission : Caucase, Syrie, Golfe Persique, Allemagne guerre froide…")
    ],
    appareils: Annotated[
        str,
        Field(description="Appareils joués et nombre de pilotes (ex. 4 F/A-18C et 2 AH-64D). Vide : le modèle demande"),
    ] = "",
    duree: Annotated[str, Field(description="Durée de vol de la séance, briefing exclu (ex. 2 h). Vide : 2 h")] = "",
    genre: Annotated[
        str,
        Field(
            description="Genre de mission : frappe en profondeur, appui feu, SEAD, escorte… Vide : le modèle propose"
        ),
    ] = "",
    opposition: Annotated[
        str,
        Field(
            description="Niveau de l'opposition : Average, Good, High, Excellent ou Random. Vide : le modèle propose"
        ),
    ] = "",
    langue: Annotated[str, Field(description="Langue de la mission et de son briefing : fr ou en. Vide : fr")] = "",
    dossier: Annotated[
        str,
        Field(description="Dossier vide où créer la mission (ex. C:\\VEAF-Missions\\Golan). Vide : le modèle demande"),
    ] = "",
) -> str:
    """Return the request that starts a one-shot mission with objectives (prompt kind ``objective``).

    Args:
        carte: The DCS map (question 1 of the mission prompt).
        appareils: The aircraft played and how many pilots (question 2); blank leaves it to the prompt.
        duree: The flight time of the session (question 3); blank means 2 h.
        genre: The kind of mission (question 4); blank lets the prompt propose.
        opposition: The opposition's skill level (question 5); blank lets the prompt propose.
        langue: ``fr`` or ``en``; blank means ``fr``.
        dossier: The empty folder to build in; blank makes the model ask.

    Returns:
        The French text the client puts in the user's input box.
    """
    answers = (
        _given("Carte", carte)
        + _given("Appareils joués et nombre de pilotes", appareils)
        + _given("Durée de la séance", duree, "2 h")
        + _given("Genre de mission", genre)
        + _given("Niveau de l'opposition", opposition)
    )
    return _request(
        "mission à objectifs, à jouer en une séance",
        "objective",
        langue,
        answers,
        dossier,
        "le mode de slots, le scénario, les objectifs, la menace, la date, l'heure et la météo",
    )


def open_training(
    carte: Annotated[
        str, Field(description="Carte DCS de l'Open Training : Caucase, Syrie, Mariannes, Allemagne guerre froide…")
    ],
    epoque: Annotated[
        str, Field(description="Époque : moderne, Guerre froide (avec l'année) ou WW2. Vide : moderne")
    ] = "",
    gabarit: Annotated[str, Field(description="Gabarit de départ : minimal, standard ou full. Vide : standard")] = "",
    langue: Annotated[str, Field(description="Langue de la mission et de ses textes : fr ou en. Vide : fr")] = "",
    dossier: Annotated[
        str,
        Field(
            description="Dossier vide où créer la mission (ex. C:\\VEAF-Missions\\OT-Syrie). Vide : le modèle demande"
        ),
    ] = "",
) -> str:
    """Return the request that starts a VEAF Open Training on a whole map (prompt kind ``open-training``).

    Args:
        carte: The DCS map (question 1 of the mission prompt).
        epoque: The era (question 2); blank means modern.
        gabarit: The scaffold template (question 3); blank means ``standard``.
        langue: ``fr`` or ``en``; blank means ``fr``.
        dossier: The empty folder to build in; blank makes the model ask.

    Returns:
        The French text the client puts in the user's input box.
    """
    answers = (
        _given("Carte", carte)
        + _given("Époque", epoque, "moderne")
        + _given("Gabarit de départ de la mission", gabarit, "standard")
    )
    return _request(
        "mission Open Training sur une carte entière",
        "open-training",
        langue,
        answers,
        dossier,
        "une mission existante dont s'inspirer, les escortes, la sécurité, les zones et la date de mission selon l'époque",
    )


def mission_dynamique(
    carte: Annotated[str, Field(description="Carte DCS de la campagne persistante : Caucase, Syrie, Golfe Persique…")],
    nom: Annotated[str, Field(description="Nom de la mission, sans espace (ex. Bouclier-de-l-Oronte)")],
    epoque: Annotated[
        str, Field(description="Époque : moderne, Guerre froide (avec l'année) ou WW2. Vide : moderne")
    ] = "",
    camp: Annotated[str, Field(description="Camp des joueurs : bleu ou rouge. Vide : bleu")] = "",
    fichier: Annotated[
        str,
        Field(
            description="Nom de fichier fixe de la mission sur le serveur (ex. Campagne_Oronte). Vide : le modèle propose"
        ),
    ] = "",
    langue: Annotated[str, Field(description="Langue de la mission et de ses textes : fr ou en. Vide : fr")] = "",
    dossier: Annotated[
        str, Field(description="Dossier de la mission (ex. C:\\VEAF-Missions\\Oronte). Vide : le modèle demande")
    ] = "",
) -> str:
    """Return the request that starts a persistent campaign: one mission on one map, run like Foothold.

    Its name stays ``mission_dynamique``, its title before FIX-MCP-PROMPT-NAMES: a client that kept the
    name still gets this prompt.

    The campaign engine in its persistent mode (prompt kind ``persistent-campaign``): zones that change
    hands, a front that moves by itself, a save that resumes where the server stopped. One mission, not a
    series of evenings' missions (that is :func:`campagne_persistante`).

    Args:
        carte: The DCS theatre (question 1 of the mission prompt).
        nom: The mission's name (question 2).
        epoque: The era (question 1); blank means modern.
        camp: The players' side (question 2); blank means blue.
        fichier: The mission's fixed file name (question 2); blank lets the prompt propose it.
        langue: ``fr`` or ``en``; blank means ``fr``.
        dossier: The mission's folder; blank makes the model ask.

    Returns:
        The French text the client puts in the user's input box.
    """
    answers = (
        _given("Théâtre", carte)
        + _given("Époque", epoque, "moderne")
        + _given("Nom de la mission", nom)
        + _given("Camp des joueurs", camp, "bleu")
        + _given("Nom de fichier fixe de la mission", fichier)
    )
    return _request(
        "campagne persistante, à la Foothold : une seule mission sur une carte, des zones qui changent de camp et un front qui avance tout seul",
        "persistent-campaign",
        langue,
        answers,
        dossier,
        "le front et ses zones (un tableau à valider), les usines et dépôts, les SAM longue portée, l'IA ennemie ; "
        "aucune date ni météo, le serveur les fixe à chaque chargement",
    )


def campagne_persistante(
    carte: Annotated[str, Field(description="Théâtre DCS de la campagne : Caucase, Syrie, Golfe Persique…")],
    nom: Annotated[str, Field(description="Nom de la campagne, sans espace (ex. Kolkhida)")],
    epoque: Annotated[
        str, Field(description="Époque : moderne, Guerre froide (avec l'année) ou WW2. Vide : moderne")
    ] = "",
    camp: Annotated[str, Field(description="Camp des joueurs : bleu ou rouge. Vide : bleu")] = "",
    histoire: Annotated[
        str,
        Field(description="Le fil de la campagne en quelques phrases : qui s'affronte, où. Vide : le modèle propose"),
    ] = "",
    langue: Annotated[str, Field(description="Langue de la campagne et de ses textes : fr ou en. Vide : fr")] = "",
    dossier: Annotated[
        str, Field(description="Dossier de la campagne (ex. C:\\VEAF-Campagnes\\Kolkhida). Vide : le modèle demande")
    ] = "",
) -> str:
    """Return the request that starts a multi-mission campaign: several missions, one step per evening.

    Its name stays ``campagne_persistante``, its title before FIX-MCP-PROMPT-NAMES: a client that kept the
    name still gets this prompt, not the persistent campaign that now carries that title.

    A campaign in the sense of ``campaign_next``: each mission is a step, played evening after evening, and
    the state of the zones passes from one to the next. No mission prompt holds its steps, so the message
    carries the sequence the ``campaign_init`` description gives; it is the only prompt that does.

    Args:
        carte: The DCS theatre.
        nom: The campaign's name.
        epoque: The era; blank means modern.
        camp: The players' side; blank means blue.
        histoire: The campaign's storyline; blank lets the model propose it.
        langue: ``fr`` or ``en``; blank means ``fr``.
        dossier: The campaign's folder; blank makes the model ask.

    Returns:
        The French text the client puts in the user's input box.
    """
    lang = _language(langue)
    folder = _text(dossier)
    where = f"Dossier de la campagne : {folder}." if folder else "Dossier : demande-moi où le créer."
    answers = (
        _given("Théâtre", carte)
        + _given("Époque", epoque, "moderne")
        + _given("Nom de la campagne", nom)
        + _given("Camp des joueurs", camp, "bleu")
        + _given("Fil de la campagne", histoire)
    )
    message = (
        "Je veux créer une campagne multi-missions : plusieurs missions jouées soir après soir, "
        "chacune une étape dont l'état passe à la suivante.\n"
        "Commence par lire le guide (`describe_authoring_guide`), dont les règles « campagne » valent pour chaque mission.\n"
        "Mes réponses (ne me les repose pas) :\n"
        f"{answers}"
        f"- Langue de la campagne et de ses textes : {lang}.\n"
        f"{where}\n"
        'Déroulé : `campaign_init` avec l\'exemple "multi-mission", puis réécris campaign.yaml pour cette campagne, '
        "pose le gabarit (`scaffold_mission`) et lance `campaign_validate` jusqu'à zéro erreur ; "
        "`campaign_init` encore pour tirer l'état de départ ; `campaign_next` pour poser la première mission, "
        "que tu conçois et construis ensuite avec le guide. Une mission à la fois : pas de mission 2 avant que j'aie joué la 1.\n"
        "Le reste (le front, les zones, le scénario de chaque mission), propose-le-moi : une question à la fois."
    )
    return message


#: The prompts the server registers, in the order a client lists them: the function, the title and the
#: description a client shows.
PROMPTS: tuple[tuple[Any, str, str], ...] = (
    (
        mission_one_shot,
        "Mission one-shot",
        "Une mission à objectifs, à jouer en une séance : carte, appareils, durée, genre, opposition.",
    ),
    (open_training, "Open Training", "Une mission d'entraînement VEAF sur une carte entière : carte, époque, gabarit."),
    (
        mission_dynamique,
        "Campagne persistante",
        "Une seule mission sur une carte, à la Foothold : zones qui changent de camp, front qui avance.",
    ),
    (
        campagne_persistante,
        "Campagne multi-missions",
        "Une vraie campagne de plusieurs missions, jouées soir après soir, une étape après l'autre.",
    ),
)


# --- Prompts that add one thing to an existing mission (FEAT-MCP-EDIT-PROMPTS) ---------------------------

#: The sides a pilot may type, in French or English, and how the message writes them.
_SIDES = {"rouge": "rouge", "red": "rouge", "bleu": "bleu", "blue": "bleu"}
#: The yes/no answers a pilot may type.
_YES_NO = {"oui": True, "yes": True, "non": False, "no": False}
#: The modulations a radio frequency takes.
_MODULATIONS = ("AM", "FM")
#: The support roles a pilot may type: the words that name each one, and how the message writes it.
_ROLES: tuple[tuple[tuple[str, ...], str], ...] = (
    (("awacs",), "un AWACS"),
    (("perche", "boom"), "un ravitailleur à perche"),
    (("panier", "basket", "drogue"), "un ravitailleur à panier"),
)
#: What the mission argument of every edit prompt says.
_MISSION = "Dossier de la mission à modifier : celui qui contient mission.yaml"


def _place(what: str) -> str:
    """Describe a place argument: a place of the map, or the mission table's x/y.

    Args:
        what: What the place is, at the start of the description.

    Returns:
        The description a client shows next to the field.
    """
    # Built in a variable: the i18n guard reads a returned literal as English prose.
    description = (
        f"{what} : un lieu de la carte (aérodrome, ville, « 10 km au nord de <ville> ») "
        "ou x/y DCS en mètres, x vers le nord, y vers l'est"
    )
    return description


def _side(camp: str, default: str) -> str:
    """Return the side the pilot typed, in French.

    Args:
        camp: ``rouge``, ``bleu``, ``red`` or ``blue``, any case, or blank.
        default: The side a blank value means; the empty string when the argument is required.

    Returns:
        ``rouge`` or ``bleu``.

    Raises:
        ValueError: When the value is none of those.
    """
    value = _text(camp).lower() or default
    if value not in _SIDES:
        raise ValueError(f"camp must be rouge or bleu, got {camp!r}")
    return _SIDES[value]


def _yes_no(value: str, default: bool) -> str:
    """Return ``oui`` or ``non`` for a yes/no answer.

    Args:
        value: ``oui``, ``non``, ``yes`` or ``no``, any case, or blank.
        default: The answer a blank value means.

    Returns:
        ``oui`` or ``non``.

    Raises:
        ValueError: When the value is none of those.
    """
    text = _text(value).lower()
    if text and text not in _YES_NO:
        raise ValueError(f"expected oui or non, got {value!r}")
    return "oui" if _YES_NO.get(text, default) else "non"


def _with_unit(value: str, unit: str) -> str:
    """Return a measure with its unit: a bare number gets ``unit``, anything else stays as typed.

    Args:
        value: What the pilot typed (``40``, ``40 km``, ``15 min``), or blank.
        unit: The unit the argument's description asks for.

    Returns:
        The measure, or the empty string when blank.
    """
    text = _text(value)
    return f"{text} {unit}" if re.fullmatch(r"\d+(?:[.,]\d+)?", text) else text


def _role(role: str) -> str:
    """Return what a support aircraft is, from the role the pilot typed.

    Args:
        role: A boom tanker, a basket tanker or an AWACS, in French or English.

    Returns:
        The phrase the message writes after *ajoute*.

    Raises:
        ValueError: When the role is none of the three.
    """
    value = _text(role).lower()
    for words, phrase in _ROLES:
        if any(word in value for word in words):
            return phrase
    raise ValueError(f"role must be a boom tanker (perche), a basket tanker (panier) or an AWACS, got {role!r}")


def _edit_request(what: str, mission: str, answers: str, actions: str, lookups: str = "") -> str:
    """Build the short message every edit prompt returns.

    Args:
        what: What to add, after *ajoute* (``une QRA``).
        mission: The mission folder the pilot named.
        answers: The lines of answers the pilot gave, or their defaults.
        actions: The actions of the family, in a clause.
        lookups: Where the model finds a value the pilot cannot know, in a clause; blank for none.

    Returns:
        The French text the client puts in the user's input box.
    """
    where_to_look = f"cherche-la ({lookups}), sinon demande-la-moi" if lookups else "demande-moi celle qui manque"
    # Built in a variable: the i18n guard reads a returned literal as English prose.
    message = (
        f"Dans la mission du dossier {_text(mission)}, ajoute {what}. Ne change rien d'autre.\n"
        "Si tu ne l'as pas encore lu, lis d'abord le guide (`describe_authoring_guide`) : "
        "il donne l'appel de chaque action.\n"
        "Mes réponses (ne me les repose pas) :\n"
        f"{answers}"
        f"Appelle {actions}.\n"
        "Un lieu donné par son nom : `geocode`, avec le dossier de la mission, donne son x et son y. "
        "Un lieu donné en nombres : x (vers le nord) et y (vers l'est) du tableau de mission, en mètres, "
        "à garder tels quels.\n"
        "Le pays d'un camp, si je ne l'ai pas donné : celui que la mission emploie déjà pour ce camp, "
        "et son numéro avec `list_countries`.\n"
        f"N'invente aucune valeur : {where_to_look}.\n"
        "À la fin, une seule fois : `validate_mission` jusqu'à zéro erreur, puis `build_mission`. "
        "Dis-moi ensuite en quelques lignes ce que tu as ajouté."
    )
    return message


def ajouter_qra(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Centre de la zone protégée"))],
    rayon_km: Annotated[str, Field(description="Rayon de la zone protégée, en km. Vide : 40")] = "",
    appareils: Annotated[
        str, Field(description="Type et nombre d'intercepteurs par groupe (ex. 2 MiG-29A). Vide : le modèle propose")
    ] = "",
    base: Annotated[
        str, Field(description="Aérodrome d'où ils décollent. Vide : celui du camp le plus proche de la zone")
    ] = "",
    renfort: Annotated[
        str, Field(description="Nombre d'intrus à partir duquel un second groupe décolle. Vide : un seul groupe")
    ] = "",
    delai_s: Annotated[
        str,
        Field(
            description="Secondes entre la première intrusion dans la zone et le décollage "
            "(pas depuis le début de la mission). Vide : décollage immédiat"
        ),
    ] = "",
    camp: Annotated[str, Field(description="Camp qui défend la zone : rouge ou bleu. Vide : rouge")] = "",
) -> str:
    """Return the request that adds a QRA: interceptors that take off when intruders enter a zone.

    Args:
        mission: The mission folder.
        lieu: The centre of the protected zone, a place name or x/y.
        rayon_km: The zone's radius in km; blank means 40 km.
        appareils: The interceptors of a group; blank lets the model propose.
        base: The airfield they take off from; blank leaves the tool's choice, the side's nearest one.
        renfort: The intruder count from which a second group takes off; blank means one group.
        delai_s: The seconds from the **first intrusion** to the take-off, not from the mission's start.
        camp: The defending side; blank means red.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side is neither red nor blue.
    """
    reinforcement = _text(renfort)
    delay = _with_unit(delai_s, "s")
    answers = (
        _given("Centre de la zone protégée", lieu)
        + _given("Rayon de la zone protégée", _with_unit(rayon_km, "km"), "40 km")
        + _given("Appareils par groupe", appareils, "à me proposer (deux par groupe)")
        + _given("Aérodrome de départ", base)
        + (f"- Un second groupe décolle à partir de {reinforcement} intrus.\n" if reinforcement else "")
        + (
            f"- Délai : décollage {delay} après la première intrusion dans la zone, pas après le début de la mission.\n"
            if delay
            else "- Délai : décollage dès la première intrusion.\n"
        )
        + _given("Camp qui défend la zone", _side(camp, "rouge"))
    )
    return _edit_request(
        "une QRA",
        mission,
        answers,
        "`create_qra`",
        "le type exact d'un appareil, `list_unit_types` ; son emport, `list_payloads`",
    )


def ajouter_zone_de_combat(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Centre de la zone"))],
    contenu: Annotated[str, Field(description="Ce que la zone contient, en mots : chars, DCA, SAM, infanterie…")],
    nom: Annotated[str, Field(description="Nom de la zone. Vide : le modèle le tire du lieu")] = "",
    rayon_km: Annotated[str, Field(description="Rayon de la zone, en km. Vide : 6")] = "",
    camp: Annotated[str, Field(description="Camp des unités de la zone : rouge ou bleu. Vide : rouge")] = "",
    active: Annotated[
        str,
        Field(description="Zone active dès le début de la mission : oui ou non. Vide : non, on l'active au menu F10"),
    ] = "",
) -> str:
    """Return the request that adds a VEAF combat zone, its groups written as VEAF aliases.

    Args:
        mission: The mission folder.
        lieu: The zone's centre, a place name or x/y.
        contenu: What the zone holds, in the pilot's words.
        nom: The zone's name; blank lets the model derive it from the place.
        rayon_km: The zone's radius in km; blank means 6 km.
        camp: The side of the zone's units; blank means red.
        active: Whether the zone is active at the mission's start; blank means no.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side or the yes/no answer is not one the prompt reads.
    """
    answers = (
        _given("Centre de la zone", lieu)
        + _given("Contenu", contenu)
        + _given("Nom de la zone", nom)
        + _given("Rayon", _with_unit(rayon_km, "km"), "6 km")
        + _given("Camp des unités de la zone", _side(camp, "rouge"))
        + _given("Active au début de la mission", _yes_no(active, False))
    )
    return _edit_request(
        "une zone de combat",
        mission,
        answers,
        "`create_combat_zone`, chaque groupe écrit en alias VEAF",
        "un alias VEAF, `list_shortcuts`",
    )


def ajouter_jtac(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Position du JTAC"))],
    code_laser: Annotated[str, Field(description="Code laser du JTAC. Vide : 1511, avec la fréquence 35.55 FM")] = "",
    frequence: Annotated[
        str, Field(description="Fréquence radio du JTAC, en MHz, qui va avec son code. Vide : 35.55, avec le code 1511")
    ] = "",
    modulation: Annotated[str, Field(description="Modulation de cette fréquence : AM ou FM. Vide : FM")] = "",
    nom: Annotated[str, Field(description="Nom du JTAC. Vide : le modèle choisit")] = "",
    camp: Annotated[str, Field(description="Camp du JTAC : rouge ou bleu. Vide : bleu")] = "",
) -> str:
    """Return the request that adds a JTAC: a vehicle that lases, declared in the ASSETS module.

    The laser code and the frequency go together: the default is the pair, and one without the other
    makes the model ask for the missing one rather than keep half of the default.

    Args:
        mission: The mission folder.
        lieu: The JTAC's position, a place name or x/y.
        code_laser: The laser code; blank with a blank frequency means 1511.
        frequence: The radio frequency in MHz; blank with a blank code means 35.55.
        modulation: ``AM`` or ``FM``; blank means FM.
        nom: The JTAC's name; blank lets the model choose.
        camp: The JTAC's side; blank means blue.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side or the modulation is not one the prompt reads.
    """
    code = _text(code_laser)
    frequency = _text(frequence)
    mod = _text(modulation).upper() or "FM"
    if mod not in _MODULATIONS:
        raise ValueError(f"modulation must be one of {_MODULATIONS}, got {modulation!r}")
    if not code and not frequency:
        code, frequency, mod = "1511", "35.55", "FM"
    pair = (
        _given("Code laser", code)
        + (_given("Fréquence", f"{frequency} {mod}") if frequency else "")
        + ("" if code and frequency else "- Code laser et fréquence vont ensemble : demande-moi celui qui manque.\n")
    )
    answers = _given("Position du JTAC", lieu) + pair + _given("Nom du JTAC", nom) + _given("Camp", _side(camp, "bleu"))
    return _edit_request(
        "un JTAC",
        mission,
        answers,
        "`add_group` pour son véhicule, puis `set_mission_module` pour le module ASSETS : "
        "ce bloc est remplacé en entier, donc garde ce qu'il liste déjà (`describe_mission_config`)",
        "le type exact d'un véhicule, `list_unit_types`",
    )


def ajouter_groupe_au_sol(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Position du groupe"))],
    unites: Annotated[str, Field(description="Ce que contient le groupe, en mots : 4 chars, une batterie de DCA…")],
    camp: Annotated[str, Field(description="Camp du groupe : rouge ou bleu")],
    pays: Annotated[str, Field(description="Pays du groupe. Vide : celui que la mission donne déjà à ce camp")] = "",
    nom: Annotated[str, Field(description="Nom du groupe. Vide : le modèle choisit")] = "",
    tir: Annotated[str, Field(description="Le groupe peut-il tirer : oui ou non. Vide : oui")] = "",
) -> str:
    """Return the request that adds a ground group at a given position.

    Args:
        mission: The mission folder.
        lieu: The group's position, a place name or x/y.
        unites: What the group holds, in the pilot's words.
        camp: The group's side.
        pays: The group's country; blank keeps the one the mission gives that side.
        nom: The group's name; blank lets the model choose.
        tir: Whether the group may fire; blank means yes.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side or the yes/no answer is not one the prompt reads.
    """
    answers = (
        _given("Position du groupe", lieu)
        + _given("Unités", unites)
        + _given("Camp", _side(camp, ""))
        + _given("Pays", pays)
        + _given("Nom du groupe", nom)
        + _given("Peut tirer", _yes_no(tir, True))
    )
    return _edit_request(
        "un groupe au sol",
        mission,
        answers,
        "`add_group`",
        "le type exact d'une unité, `list_unit_types`",
    )


def ajouter_ravitailleur_ou_awacs(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Début de l'hippodrome"))],
    role: Annotated[str, Field(description="Rôle : ravitailleur à perche, ravitailleur à panier ou AWACS")],
    fin: Annotated[str, Field(description=_place("Fin de l'hippodrome") + ". Vide : le modèle propose")] = "",
    altitude_ft: Annotated[str, Field(description="Altitude de l'hippodrome, en pieds. Vide : le modèle propose")] = "",
    indicatif: Annotated[
        str,
        Field(
            description="Indicatif : Texaco, Arco, Shell, Magic… Vide : celui du plan radio VEAF qui va avec le rôle"
        ),
    ] = "",
    frequence: Annotated[
        str, Field(description="Fréquence radio, en MHz. Vide : celle du plan radio VEAF pour cet indicatif")
    ] = "",
    tacan: Annotated[
        str, Field(description="Canal TACAN (ex. 60Y). Vide : celui du plan radio VEAF, aucun pour un AWACS")
    ] = "",
    camp: Annotated[str, Field(description="Camp de l'appareil : rouge ou bleu. Vide : bleu")] = "",
) -> str:
    """Return the request that adds a tanker or an AWACS flying a race-track.

    Args:
        mission: The mission folder.
        lieu: The start of the race-track, a place name or x/y.
        role: A boom tanker, a basket tanker or an AWACS.
        fin: The end of the race-track; blank lets the model propose.
        altitude_ft: The race-track's altitude in feet; blank lets the model propose.
        indicatif: The callsign; blank takes the VEAF radio plan's for the role.
        frequence: The radio frequency; blank takes the VEAF radio plan's.
        tacan: The TACAN channel; blank takes the VEAF radio plan's, none for an AWACS.
        camp: The aircraft's side; blank means blue.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the role or the side is not one the prompt reads.
    """
    answers = (
        _given("Début de l'hippodrome", lieu)
        + _given("Fin de l'hippodrome", fin, "à me proposer")
        + _given("Altitude", _with_unit(altitude_ft, "ft"))
        + _given("Indicatif", indicatif, "celui du plan radio VEAF qui va avec le rôle")
        + _given("Fréquence", frequence, "celle du plan radio VEAF pour cet indicatif")
        + _given("TACAN", tacan, "celui du plan radio VEAF, aucun pour un AWACS")
        + _given("Camp", _side(camp, "bleu"))
    )
    return _edit_request(
        _role(role),
        mission,
        answers,
        "`add_air_group`, puis `edit_route` pour la fin de l'hippodrome et ses tâches, dans l'ordre du guide",
        "le type exact d'un appareil, `list_unit_types`",
    )


def ajouter_farp(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Emplacement du FARP"))],
    nom: Annotated[str, Field(description="Nom du FARP. Vide : le modèle le tire du lieu")] = "",
    type: Annotated[  # noqa: A002 -- the argument's name is what the pilot reads in the dialog
        str, Field(description="Type : FARP, FARP invisible ou plateforme simple. Vide : FARP")
    ] = "",
    frequence: Annotated[
        str, Field(description="Fréquence radio du FARP, en MHz, avec AM ou FM. Vide : 127.5 AM")
    ] = "",
    camp: Annotated[str, Field(description="Camp du FARP : rouge ou bleu. Vide : bleu")] = "",
) -> str:
    """Return the request that adds a complete FARP: pad, radio, warehouse and ammunition dump.

    Args:
        mission: The mission folder.
        lieu: The FARP's position, a place name or x/y.
        nom: The FARP's name; blank lets the model derive it from the place.
        type: The kind of pad; blank means a FARP.
        frequence: The FARP's frequency; blank means the tool's 127.5 AM.
        camp: The FARP's side; blank means blue.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side is neither red nor blue.
    """
    answers = (
        _given("Emplacement du FARP", lieu)
        + _given("Nom du FARP", nom)
        + _given("Type", type, "FARP")
        + _given("Fréquence", frequence, "127.5 AM")
        + _given("Camp", _side(camp, "bleu"))
    )
    return _edit_request("un FARP", mission, answers, "`add_farp`")


def ajouter_groupe_aeronaval(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Position du groupe, en mer"))],
    porte_avions: Annotated[
        str,
        Field(description="Porte-avions : Stennis, Roosevelt, Truman, Forrestal, Tarawa, Kuznetsov… Vide : Stennis"),
    ] = "",
    cap_deg: Annotated[str, Field(description="Cap du groupe, en degrés vrais. Vide : 0, plein nord")] = "",
    tacan: Annotated[str, Field(description="Canal TACAN du porte-avions. Vide : 74X")] = "",
    icls: Annotated[str, Field(description="Canal ICLS. Vide : 1")] = "",
    tour: Annotated[str, Field(description="Fréquence de la tour, en MHz AM. Vide : 127.5")] = "",
    nom: Annotated[str, Field(description="Nom du groupe. Vide : le modèle choisit")] = "",
    camp: Annotated[str, Field(description="Camp du groupe : rouge ou bleu. Vide : bleu")] = "",
) -> str:
    """Return the request that adds a carrier group ready for flight operations.

    Args:
        mission: The mission folder.
        lieu: The group's position at sea, a place name or x/y.
        porte_avions: The carrier; blank means the Stennis, the tool's default.
        cap_deg: The group's course; blank means the tool's 0, due north.
        tacan: The carrier's TACAN channel; blank means 74X.
        icls: The ICLS channel; blank means 1.
        tour: The tower frequency in MHz AM; blank means 127.5.
        nom: The group's name; blank lets the model choose.
        camp: The group's side; blank means blue.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side is neither red nor blue.
    """
    answers = (
        _given("Position du groupe, en mer", lieu)
        + _given("Porte-avions", porte_avions, "Stennis")
        + _given("Cap", _with_unit(cap_deg, "°"), "0°, plein nord")
        + _given("TACAN", tacan, "74X")
        + _given("ICLS", icls, "1")
        + _given("Tour", _with_unit(tour, "MHz AM"), "127.5 MHz AM")
        + _given("Nom du groupe", nom)
        + _given("Camp", _side(camp, "bleu"))
    )
    return _edit_request("un groupe aéronaval", mission, answers, "`add_carrier_group`")


def ajouter_cap_a_la_demande(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Début de l'orbite"))],
    fin: Annotated[str, Field(description=_place("Fin de l'orbite") + ". Vide : le modèle propose")] = "",
    appareils: Annotated[
        str, Field(description="Type et nombre d'avions (ex. 2 MiG-29A). Vide : le modèle propose")
    ] = "",
    nom: Annotated[str, Field(description="Nom de la CAP. Vide : le modèle choisit")] = "",
    menu: Annotated[str, Field(description="Nom de la CAP dans le menu radio F10. Vide : son nom")] = "",
    altitude_ft: Annotated[str, Field(description="Altitude de l'orbite, en pieds. Vide : 20000")] = "",
    camp: Annotated[str, Field(description="Camp de la CAP : rouge ou bleu. Vide : bleu")] = "",
) -> str:
    """Return the request that adds a CAP the players call from the F10 menu.

    Args:
        mission: The mission folder.
        lieu: The start of the orbit, a place name or x/y.
        fin: The end of the orbit; blank lets the model propose (without one the CAP orbits nowhere).
        appareils: The aircraft; blank lets the model propose.
        nom: The CAP's name; blank lets the model choose.
        menu: The F10 menu's name for it; blank means its name.
        altitude_ft: The orbit's altitude in feet; blank means the tool's 20000.
        camp: The CAP's side; blank means blue.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side is neither red nor blue.
    """
    answers = (
        _given("Début de l'orbite", lieu)
        + _given("Fin de l'orbite", fin, "à me proposer")
        + _given("Appareils", appareils, "à me proposer")
        + _given("Nom de la CAP", nom)
        + _given("Nom dans le menu F10", menu)
        + _given("Altitude", _with_unit(altitude_ft, "ft"), "20000 ft")
        + _given("Camp", _side(camp, "bleu"))
    )
    return _edit_request(
        "une CAP à la demande",
        mission,
        answers,
        "`create_cap_mission`",
        "le type exact d'un appareil, `list_unit_types` ; son emport, `list_payloads`",
    )


def ajouter_statique(
    mission: Annotated[str, Field(description=_MISSION)],
    lieu: Annotated[str, Field(description=_place("Emplacement"))],
    objet: Annotated[
        str, Field(description="Ce qu'on pose, en mots : poste de commandement, dépôt de munitions, hangar…")
    ],
    camp: Annotated[str, Field(description="Camp de l'objet : rouge ou bleu")],
    nom: Annotated[str, Field(description="Nom de l'objet. Vide : le modèle choisit")] = "",
) -> str:
    """Return the request that adds a static object, a command post or a depot.

    Args:
        mission: The mission folder.
        lieu: The object's position, a place name or x/y.
        objet: What to place, in the pilot's words.
        camp: The object's side.
        nom: The object's name; blank lets the model choose.

    Returns:
        The French text the client puts in the user's input box.

    Raises:
        ValueError: When the side is neither red nor blue.
    """
    answers = (
        _given("Emplacement", lieu) + _given("Objet", objet) + _given("Camp", _side(camp, "")) + _given("Nom", nom)
    )
    return _edit_request(
        "un objet statique",
        mission,
        answers,
        "`add_group` en catégorie static, une seule unité",
        "le type exact de l'objet, `list_unit_types`",
    )


#: The edit prompts, listed after the mission prompts, in the same shape as :data:`PROMPTS`.
EDIT_PROMPTS: tuple[tuple[Any, str, str], ...] = (
    (ajouter_qra, "Ajouter une QRA", "Des intercepteurs qui décollent quand des intrus entrent dans une zone."),
    (ajouter_zone_de_combat, "Ajouter une zone de combat", "Une zone VEAF d'unités ennemies, activable au menu F10."),
    (ajouter_jtac, "Ajouter un JTAC", "Un JTAC qui désigne au laser, avec son code et sa fréquence."),
    (ajouter_groupe_au_sol, "Ajouter un groupe au sol", "Des véhicules ou de l'infanterie à une position donnée."),
    (
        ajouter_ravitailleur_ou_awacs,
        "Ajouter un ravitailleur ou un AWACS",
        "Un ravitailleur (perche ou panier) ou un AWACS sur un hippodrome.",
    ),
    (ajouter_farp, "Ajouter un FARP", "Un FARP complet, où les hélicoptères se ravitaillent et se réarment."),
    (ajouter_groupe_aeronaval, "Ajouter un groupe aéronaval", "Un porte-avions et son escorte, prêts à opérer."),
    (ajouter_cap_a_la_demande, "Ajouter une CAP à la demande", "Une patrouille que les joueurs appellent au menu F10."),
    (ajouter_statique, "Ajouter un objet statique", "Un poste de commandement, un dépôt ou un autre objet fixe."),
)
