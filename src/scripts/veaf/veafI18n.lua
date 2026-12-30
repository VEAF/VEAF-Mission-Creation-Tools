------------------------------------------------------------------
-- VEAF in-game message localization catalog for DCS World
--
-- Features:
-- ---------
-- * Holds the translation catalog (veaf.i18nCatalog) consumed by veaf.t().
-- * The lookup function veaf.t(key, ...) lives in veaf.lua (always available);
--   this module only provides the catalog entries (FR default + EN).
-- * Add a message: add a `["my.key"] = { fr = "...", en = "..." }` entry here,
--   then call `veaf.t("my.key", ...)` at the message site. Migration is
--   incremental — modules are moved over to veaf.t() one at a time.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------

veafI18n = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global settings. Stores the module constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafI18n.Id = "I18N"

-- trace level, specific to this module
--veafI18n.LogLevel = "trace"

veaf.loggers.new(veafI18n.Id, veafI18n.LogLevel)

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Translation catalog: key -> { fr = "...", en = "..." }
-- FR is the default language; a missing language falls back to FR, then to the key.
-- Use %s/%d placeholders for values interpolated by veaf.t(key, ...).
-------------------------------------------------------------------------------------------------------------------------------------------------------------

veaf.i18nCatalog = {
  -- Pilot feedback for marker commands (UXPILOT-FEEDBACK).
  ["marker.command_failed"] = {
    fr = "VEAF : votre commande de marqueur a échoué (voir le log DCS pour les détails).",
    en = "VEAF: your marker command failed (see the DCS log for details).",
  },
  -- Renamed from `spawn.*` when the report left veafSpawnCore: every marker module reports this way
  -- now, so the module name is a parameter rather than baked into the sentence.
  ["marker.unknown_parameters"] = {
    fr = "VEAF %s : paramètre(s) inconnu(s), commande abandonnée : %s",
    en = "VEAF %s: unknown parameter(s), command aborted: %s",
  },
  ["marker.unreadable_values"] = {
    fr = "Valeur illisible, commande abandonnée : %s",
    en = "Unreadable value, command aborted: %s",
  },
  ["marker.did_you_mean"] = {
    fr = " (vouliez-vous dire « %s » ?)",
    en = " (did you mean '%s'?)",
  },

  -- veafRadio
  ["radio.no_group"] = {
    fr = "Commande « + » refusée : elle a été posée sans groupe, et la mission ne peut pas savoir qui la demande. C'est une erreur de la mission.",
    en = "'+' command refused: it was posted without a group, so the mission cannot tell who is asking. This is a mission error.",
  },
  -- The `+` marks a command that asks for a level; it does not say whether the group has it, and cannot:
  -- the title is fixed when the menu is built. So the refusal says both numbers.
  ["radio.level_required"] = {
    fr = "Cette commande « + » demande le niveau %d ; votre groupe agit au niveau %d (le plus bas de ses pilotes). Un pilote de niveau suffisant peut taper /secu elevate.",
    en = "This '+' command needs level %d; your group acts at level %d (its lowest pilot). A pilot with enough level can type /secu elevate.",
  },
  ["radio.playing_format"] = {
    fr = "%s (%s) : diffusion de %s",
    en = "%s (%s) : playing %s",
  },
  ["radio.next_page"] = {
    fr = "Page suivante",
    en = "Next page",
  },

  -- veafRemote
  ["remote.bad_password"] = {
    fr = "Mot de passe incorrect ou manquant",
    en = "Bad or missing password",
  },
  ["remote.unknown_module"] = {
    fr = "Commande inconnue : %s. Commandes disponibles : %s",
    en = "Unknown command: %s. Available commands: %s",
  },
  ["remote.unknown_module_suggest"] = {
    fr = "Commande inconnue : %s. Vouliez-vous dire « %s » ? Commandes disponibles : %s",
    en = "Unknown command: %s. Did you mean '%s'? Available commands: %s",
  },

  -- veafSkynetIadsHelper
  ["skynet.no_sam_in_range"] = {
    fr = "Aucun site SAM à portée pour y ajouter des défenses rapprochées",
    en = "Could not find SAM site within range to add point defenses to",
  },

  -- veafSecurity
  ["security.use_password"] = {
    fr = "Veuillez utiliser l'option « , password <mot de passe %s> »",
    en = "Please use the ', password <%s password>' option",
  },
  ["security.group_elevated"] = {
    fr = "Votre groupe dispose de vos droits pendant %d secondes",
    en = "Your group has your privileges for %d seconds",
  },
  ["security.login_retired"] = {
    fr = "Il n'y a plus de connexion globale : votre niveau du fichier des pilotes s'applique directement au menu radio. Si votre groupe compte un pilote de niveau inférieur, tapez /secu elevate.",
    en = "There is no global login any more: your level from the pilots file applies to the radio menu directly. If your group holds a pilot with a lower level, type /secu elevate.",
  },

  -- veafShortcuts
  ["shortcuts.combatmission_name_mandatory"] = {
    fr = "VeafAliasForCombatMission : le nom de la mission est obligatoire",
    en = "VeafAliasForCombatMission: mission name is mandatory",
  },
  ["shortcuts.combatmission_not_found"] = {
    fr = "VeafAliasForCombatMission : la mission %s n'existe pas",
    en = "VeafAliasForCombatMission: mission %s does not exist",
  },
  ["shortcuts.combatzone_name_mandatory"] = {
    fr = "VeafAliasForCombatZone : le nom de la zone est obligatoire",
    en = "VeafAliasForCombatZone: zone name is mandatory",
  },
  ["shortcuts.combatzone_not_found"] = {
    fr = "VeafAliasForCombatZone : la zone %s n'existe pas",
    en = "VeafAliasForCombatZone: zone %s does not exist",
  },
  ["shortcuts.alias_not_found"] = {
    fr = "VeafAlias [%s] introuvable !",
    en = "VeafAlias [%s] was not found !",
  },
  ["shortcuts.running_batch_alias"] = {
    fr = "exécution de l'alias batch [%s] : %s",
    en = "running batch alias [%s] : %s",
  },
  ["shortcuts.running_batch_list"] = {
    fr = "exécution de la liste batch [%s]",
    en = "running batch list [%s]",
  },
  ["shortcuts.cannot_decode_coords"] = {
    fr = "impossible de décoder les coordonnées [%s]",
    en = "unable to decode coordinates [%s]",
  },
  ["shortcuts.refused_keyword"] = {
    fr = "Marqueur refusé : pas de mot-clé de commande après %s.",
    en = "Marker refused: no command keyword after %s.",
  },
  ["shortcuts.refused_name_comma"] = {
    fr = "Marqueur refusé : %s attend un nom sans virgule.",
    en = "Marker refused: %s expects a name without a comma.",
  },
  ["shortcuts.refused_no_option"] = {
    fr = "Marqueur refusé : %s s'utilise sans option.",
    en = "Marker refused: %s takes no option.",
  },
  ["shortcuts.refused_options"] = {
    fr = "Marqueur refusé : %s accepte seulement %s.",
    en = "Marker refused: %s only accepts %s.",
  },

  -- veafCarrierOperations
  ["carrier.remote_not_found"] = {
    fr = "Aucun porte-avions ne correspond à « %s ». Tapez /carrier list pour les voir.",
    en = "No carrier matches '%s'. Type /carrier list to see them.",
  },
  ["carrier.not_found"] = {
    fr = "Groupe porte-avions introuvable : %s",
    en = "Cannot find the carrier group %s",
  },
  ["carrier.stopped"] = {
    fr = "Le groupe porte-avions %s a cessé ses opérations aériennes ; il retourne à sa position initiale",
    en = "The carrier group %s has stopped air operations ; it's moving back to its initial position",
  },
  ["carrier.help"] = {
    fr = "Utilisez les menus radio pour démarrer et arrêter les opérations du porte-avions\n"
      .. "START : le porte-avions détermine le vent et fait route à vitesse optimale pour obtenir un vent debout de 25 kn\n"
      .. "        le menu radio affichera le cap de récupération et les informations TACAN\n"
      .. "END   : le porte-avions retourne à son point de départ (là où il était au lancement de la commande START)\n"
      .. "RESET : le porte-avions retourne à sa position au début de la mission",
    en = "Use the radio menus to start and end carrier operations\n"
      .. "START: carrier will find out the wind and set sail at optimum speed to achieve a 25kn headwind\n"
      .. "       the radio menu will show the recovery course and TACAN information\n"
      .. "END  : carrier will go back to its starting point (where it was when the START command was issued)\n"
      .. "RESET: carrier will go back to where it was when the mission started",
  },

  -- veafSanctuary (enforcement status shown to the protected coalition)
  ["sanctuary.unit_in_zone"] = {
    fr = "L'unité %s est dans la zone %s depuis %d secondes",
    en = "Unit %s is in the %s zone since %d seconds",
  },
  ["sanctuary.instant_kill"] = {
    fr = "Destruction immédiate de l'unité %s, dans la zone %s depuis %d secondes",
    en = "Instantly killing unit %s, in zone %s since %d seconds",
  },
  ["sanctuary.spawning_defenses"] = {
    fr = "Déploiement de défenses pour repousser l'unité %s, dans la zone %s depuis %d secondes",
    en = "Spawning defense systems to fend off unit %s, in zone %s since %d seconds",
  },

  -- veafNamedPoints
  ["namedpoints.no_remote"] = {
    fr = "aucune commande à distance pour veafNamedPoints ; pour l'atc et la météo, essayez -weather",
    en = "no remote command for veafNamedPoints; for atc and weather try -weather",
  },

  -- veafSpawn (aircraft / core / effects / ground)
  ["spawn.cannot_find_unit"] = {
    fr = "impossible de trouver l'unité %s",
    en = "cannot find unit %s",
  },
  ["spawn.cannot_find_group"] = {
    fr = "impossible de trouver le groupe %s",
    en = "cannot find group %s",
  },
  ["spawn.destroy_needs_target"] = {
    fr = "Rien n'a été détruit : ajoutez « , radius 100 » (en mètres) ou « , unitname [nom] »",
    en = 'Nothing was destroyed: add ", radius 100" (in metres) or ", unitname [name]"',
  },
  ["spawn.unknown_skill"] = {
    fr = "Niveau « %s » inconnu (average, good, high, excellent, random) : l'unité prend « random »",
    en = 'Unknown skill "%s" (average, good, high, excellent, random): the unit takes "random"',
  },
  ["spawn.unit_spacing_ignored"] = {
    fr = "« spacing » n'a pas d'effet sur « _spawn unit » : il espace les unités d'un groupe",
    en = '"spacing" does nothing on "_spawn unit": it spaces the units of a group',
  },
  ["spawn.air_wip"] = {
    fr = "Les avions ne peuvent pas être créés par un marqueur pour le moment (les hélicoptères, si)",
    en = "Airplanes cannot be spawned from a marker at the moment (helicopters can)",
  },
  ["spawn.helicopter_unknown_task"] = {
    fr = "Tâche d'hélicoptère inconnue : %s (possibles : %s)",
    en = "Unknown helicopter task: %s (possible: %s)",
  },
  ["spawn.helicopter_needs_weapons"] = {
    fr = "La tâche %s demande un hélicoptère armé (mi24, ka50, ah64, gazelle…)",
    en = "The task %s needs an armed helicopter (mi24, ka50, ah64, gazelle…)",
  },
  ["spawn.helicopter_escort_no_group"] = {
    fr = "Aucun groupe nommé %s à escorter",
    en = "No group named %s to escort",
  },
  ["spawn.helicopter_needs_dest"] = {
    fr = "La tâche %s d'un hélicoptère demande une destination (dest)",
    en = "The helicopter task %s needs a destination (dest)",
  },
  ["spawn.no_cap"] = {
    fr = "Aucune CAP disponible au spawn",
    en = "No CAP available for spawn",
  },
  ["spawn.afac_limit"] = {
    fr = "La limite d'AFAC est atteinte, il faut en détruire un",
    en = "The limit for AFACs was reached, one needs to be destroyed",
  },
  ["spawn.no_position_unit"] = {
    fr = "impossible de trouver une position adéquate pour faire apparaître l'unité %s",
    en = "cannot find a suitable position for spawning unit %s",
  },
  ["spawn.no_position_group"] = {
    fr = "impossible de trouver une position adéquate pour faire apparaître le groupe",
    en = "cannot find a suitable position for spawning the group",
  },
  ["spawn.farp_escort_unplaceable"] = {
    fr = "FARP %s refusé : aucun terrain dégagé pour son escorte autour de ce point. Placez le marqueur ailleurs.",
    en = "FARP %s refused: no clear ground for its escort around this spot. Place the marker somewhere else.",
  },
  ["spawn.no_position_cargo"] = {
    fr = "impossible de trouver une position adéquate pour faire apparaître la cargaison %s",
    en = "cannot find a suitable position for spawning cargo %s",
  },
  ["spawn.no_position_static"] = {
    fr = "impossible de trouver une position adéquate pour faire apparaître l'objet statique %s",
    en = "cannot find a suitable position for spawning static %s",
  },
  ["spawn.cargo_type_not_found"] = {
    fr = "type de cargaison introuvable : %s",
    en = "could not find cargo type named %s",
  },
  ["spawn.group_spawned"] = {
    fr = "Un %s(%s) est apparu",
    en = "A %s(%s) has been spawned",
  },
  ["spawn.unit_spawned"] = {
    fr = "Un %s (%s) est apparu",
    en = "A %s (%s) has been spawned",
  },
  -- A TACAN reports its channel and band for the same reason a JTAC reports its code and frequency:
  -- a beacon whose channel the pilot is never told cannot be tuned, so it is working data and not a
  -- notification. `-tacan` said nothing at all until FIX-SPAWN-BYPASSSECURITY-AS-SILENT.
  ["spawn.tacan_spawned"] = {
    fr = "TACAN créé, canal %s%s, indicatif %s",
    en = "TACAN created, channel %s%s, ident %s",
  },
  ["spawn.jtac_spawned"] = {
    fr = "JTAC créé, désignation sur %s, disponible sur %s %s",
    en = "JTAC spawned, lasing on %s, available on %s %s",
  },
  ["spawn.teleported"] = {
    fr = "Groupe téléporté %s",
    en = "Teleported group %s",
  },
  ["spawn.cannot_teleport"] = {
    fr = "Impossible de téléporter le groupe : %s",
    en = "Cannot teleport group : %s",
  },
  ["spawn.cannot_teleport_player"] = {
    fr = "Impossible de téléporter le groupe %s : un joueur est à bord",
    en = "Cannot teleport group %s: a player is in it",
  },
  ["spawn.spawned_infantry"] = {
    fr = "Groupe d'infanterie dynamique créé %s",
    en = "Spawned dynamic infantry group %s",
  },
  ["spawn.spawned_armored"] = {
    fr = "Peloton blindé dynamique créé %s",
    en = "Spawned dynamic armored platoon %s",
  },
  ["spawn.spawned_airdef"] = {
    fr = "Batterie de défense aérienne dynamique créée %s",
    en = "Spawned dynamic air defense battery %s",
  },
  ["spawn.spawned_transport"] = {
    fr = "Compagnie de transport dynamique créée %s",
    en = "Spawned dynamic transport company %s",
  },
  ["spawn.spawned_combat"] = {
    fr = "Groupe de combat complet créé %s",
    en = "Spawned full combat group %s",
  },
  ["spawn.spawned_convoy"] = {
    fr = "Convoi créé %s",
    en = "Spawned convoy %s",
  },
  ["spawn.no_destination"] = {
    fr = "Aucune destination saisie !",
    en = "No destination entered!",
  },
  ["spawn.point_not_found"] = {
    fr = "Le point nommé %s est introuvable, et ce ne sont pas des coordonnées valides !",
    en = "A point named %s cannot be found, and these are not valid coordinates !",
  },
  ["spawn.no_convoy"] = {
    fr = "Aucun convoi trouvé",
    en = "No convoy found",
  },
  ["spawn.convoy_smoke_switch"] = {
    fr = "%s passe de la fumée verte à la fumée rouge",
    en = "%s is going from green to red smoke",
  },
  ["spawn.convoy_white_smoke"] = {
    fr = "%s marqué avec de la fumée blanche",
    en = "%s marked with white smoke",
  },
  ["spawn.convoys_cleaned"] = {
    fr = "Tous les convois ont été nettoyés",
    en = "All convoys cleaned up",
  },
  ["spawn.mine_removed"] = {
    fr = "Retiré : %s",
    en = "Removed: %s",
  },
  ["spawn.mine_gone"] = {
    fr = "Déjà détruit : %s",
    en = "Already destroyed: %s",
  },
  ["spawn.mine_not_yours"] = {
    fr = "Seul %s peut retirer ses spawns, et il n'est plus dans ce groupe",
    en = "Only %s can remove his spawns, and he is no longer in this group",
  },
  ["spawn.iads_group_added"] = {
    fr = "Groupe ajouté à l'IADS nommé « %s »",
    en = 'Group added to the IADS named "%s"',
  },
  ["spawn.iads_network_not_found"] = {
    fr = "Impossible d'ajouter le groupe à l'IADS nommé « %s » : ce réseau n'existe pas pour ce camp",
    en = 'Could not add group to the IADS named "%s": this network does not exist for its side',
  },
  ["spawn.iads_group_not_supported"] = {
    fr = "Groupe non ajouté à l'IADS nommé « %s » : il n'a ni radar ni défense sol-air que Skynet sache gérer",
    en = 'Group not added to the IADS named "%s": it has no radar or air defence Skynet can handle',
  },

  -- Generic entity activation state (veafCombatZone / veafCombatMission / veafMissileGuardian).
  -- The "%s" is the already-composed "<Label> <name>" (e.g. "VeafCombatZone Alpha").
  ["entity.activated"] = {
    fr = "%s a été activé.",
    en = "%s has been activated.",
  },
  ["entity.already_active"] = {
    fr = "%s était déjà actif.",
    en = "%s was already active.",
  },
  ["entity.deactivated"] = {
    fr = "%s a été désactivé.",
    en = "%s has been deactivated.",
  },
  ["entity.already_inactive"] = {
    fr = "%s était déjà inactif.",
    en = "%s was already inactive.",
  },
  ["entity.is_already_active"] = {
    fr = "%s est déjà actif.",
    en = "%s is already active.",
  },
  ["entity.is_not_active"] = {
    fr = "%s n'est pas actif.",
    en = "%s is not active.",
  },

  -- veafCasMission
  ["cas.target_exists"] = {
    fr = "Un groupe cible CAS existe déjà !",
    en = "A CAS target group already exists !",
  },
  ["cas.spawn_failed"] = {
    fr = "Le groupe cible CAS n'a pas pu être créé ; la mission CAS n'a pas démarré.",
    en = "The CAS target group could not be created ; the CAS mission did not start.",
  },
  ["cas.smoke_requested"] = {
    fr = "Bien reçu, fumée demandée : fumée ROUGE sur la cible !",
    en = "Copy smoke requested, RED smoke on the deck!",
  },
  ["cas.smoke_available"] = {
    fr = "Marquage fumigène disponible",
    en = "Smoke marker available",
  },
  ["cas.illum_requested"] = {
    fr = "Bien reçu, fusée éclairante demandée : fusée éclairante au-dessus de la zone cible !",
    en = "Copy illumination flare requested, illumination flare over target area!",
  },
  ["cas.illum_available"] = {
    fr = "Éclairage de la cible disponible",
    en = "Target illumination available",
  },
  ["cas.no_mission"] = {
    fr = "Pas de mission CAS : posez un marqueur -cas sur la carte F10",
    en = "No CAS mission: place a -cas marker on the F10 map",
  },
  ["cas.smoke_already_requested"] = {
    fr = "Fumée déjà demandée : le marquage fumigène sera de nouveau disponible sous peu",
    en = "Smoke already requested: the smoke marker will be available again shortly",
  },
  ["cas.illum_already_requested"] = {
    fr = "Fusée éclairante déjà demandée : l'éclairage sera de nouveau disponible sous peu",
    en = "Illumination flare already requested: illumination will be available again shortly",
  },
  ["cas.objective_destroyed"] = {
    fr = "Groupe objectif CAS détruit !",
    en = "CAS objective group destroyed!",
  },
  ["cas.objective_cleaned"] = {
    fr = "Groupe objectif CAS nettoyé.",
    en = "CAS objective group cleaned up.",
  },
  ["cas.spawn_confirmation"] = {
    fr = "CIBLE : groupe de %d véhicules et %d fantassins. Voir le menu radio F10 pour les détails\n",
    en = "TARGET: Group of %d vehicles and %d soldiers. See F10 radio menu for details\n",
  },
  ["cas.report_target"] = {
    fr = "CIBLE : groupe de %d véhicules et %d fantassins.\n",
    en = "TARGET: Group of %d vehicles and %d soldiers.\n",
  },
  ["cas.report_afac"] = {
    fr = "AFAC en station : %s\n",
    en = "AFAC on station: %s\n",
  },
  ["cas.report_latlon_decimal"] = {
    fr = "LAT LON (décimal): %s.\n",
    en = "LAT LON (decimal): %s.\n",
  },
  ["cas.report_latlon_dms"] = {
    fr = "LAT LON (DMS)    : %s.\n",
    en = "LAT LON (DMS)    : %s.\n",
  },
  ["cas.report_mgrs"] = {
    fr = "MGRS/UTM         : %s.\n",
    en = "MGRS/UTM         : %s.\n",
  },
  ["cas.report_bullseye"] = {
    fr = "DEPUIS BULLSEYE  : %s.\n",
    en = "FROM BULLSEYE    : %s.\n",
  },
  ["cas.report_bullseye_value"] = {
    fr = "%03d pour %d km /%d nm",
    en = "%03d for %dkm /%dnm",
  },
  ["cas.report_weather_header"] = {
    fr = "\n\nMÉTÉO :\n",
    en = "\n\nWEATHER:\n",
  },
  ["cas.help"] = {
    fr = "Créez un marqueur et tapez « _cas » dans le texte\n"
      .. "Cela crée un groupe cible CAS par défaut\n"
      .. "Vous pouvez ajouter des options (séparées par des virgules) :\n"
      .. "   « defense 0 » désactive complètement les défenses aériennes\n"
      .. "   « defense [1-5] » règle la couverture de défense aérienne (1 = légère, 5 = lourde)\n"
      .. "   « size [1-5] » change la taille du groupe (1 = petit, 5 = énorme)\n"
      .. "   « armor [1-5] » règle la présence de blindés (1 = légère, 5 = lourde)\n"
      .. "   « spacing [1-5] » change l'espacement des groupes (1 = dense, 3 = défaut, 5 = épars)",
    en = 'Create a marker and type "_cas" in the text\n'
      .. "This will create a default CAS target group\n"
      .. "You can add options (comma separated) :\n"
      .. '   "defense 0" completely disables air defenses\n'
      .. '   "defense [1-5]" specifies air defense cover (1 = light, 5 = heavy)\n'
      .. '   "size [1-5]" changes the group size (1 = small, 5 = huge)\n'
      .. '   "armor [1-5]" specifies armor presence (1 = light, 5 = heavy)\n'
      .. '   "spacing [1-5]" changes the groups spacing (1 = dense, 3 = default, 5 = sparse)',
  },

  -- veafWeather (report / ATIS). Standardized aeronautical abbreviations
  -- (CAVOK, QNH, QFE, kts, m/s, NM, SM, ft, Hpa, inHg, mmHg, °M/°T, AGL/ASL,
  -- FL, LASTE) stay identical in both languages; only descriptive words and
  -- line labels are translated. Label padding aligns the values visually.
  ["weather.wind_calm"] = {
    fr = "calme",
    en = "calm",
  },
  ["weather.vis_fog"] = {
    fr = " - brouillard",
    en = " - fog",
  },
  ["weather.vis_haze"] = {
    fr = " - brume sèche",
    en = " - haze",
  },
  ["weather.vis_mist"] = {
    fr = " - brume",
    en = " - mist",
  },
  ["weather.vis_dust"] = {
    fr = " - poussière",
    en = " - dust",
  },
  ["weather.vis_precipitations"] = {
    fr = " - précipitations",
    en = " - precipitations",
  },
  ["weather.clouds_none"] = {
    fr = "Pas de nuages",
    en = "No clouds",
  },
  ["weather.clouds_scattered"] = {
    fr = "Nuages épars",
    en = "Scattered clouds",
  },
  ["weather.clouds_broken"] = {
    fr = "Nuages fragmentés",
    en = "Broken clouds",
  },
  ["weather.clouds_overcast"] = {
    fr = "Ciel couvert",
    en = "Overcast clouds",
  },
  ["weather.clouds_few"] = {
    fr = "Quelques nuages",
    en = "Few clouds",
  },
  ["weather.line_wind"] = {
    fr = "Vent :         %s",
    en = "Wind:          %s",
  },
  ["weather.line_visibility"] = {
    fr = "\nVisibilité :   %s",
    en = "\nVisibility:    %s",
  },
  ["weather.line_clouds"] = {
    fr = "\nNuages :       %s",
    en = "\nClouds:        %s",
  },
  ["weather.line_temp_dew"] = {
    fr = "\nTempérature :   %s - Point de rosée : %s",
    en = "\nTemperature:   %s - Dew point: %s",
  },
  ["weather.line_qnh"] = {
    fr = "\nQNH :          %s",
    en = "\nQNH:           %s",
  },
  ["weather.line_qfe"] = {
    fr = "\nQFE :          %s",
    en = "\nQFE:           %s",
  },
  ["weather.line_sunrise"] = {
    fr = "\nLever :        %s",
    en = "\nSunrise:       %s",
  },
  ["weather.line_sunset"] = {
    fr = "\nCoucher :      %s",
    en = "\nSunset:       %s",
  },
  ["weather.line_time"] = {
    fr = "Heure :        %s",
    en = "Time:          %s",
  },
  ["weather.line_location"] = {
    fr = "\nPosition :     %s",
    en = "\nLocation:      %s",
  },
  ["weather.line_altitude"] = {
    fr = "\nAltitude :     %s",
    en = "\nAltitude:      %s",
  },
  ["weather.atis_wind"] = {
    fr = "Vent %s",
    en = "Wind %s",
  },
  -- The gust, the METAR way, after the wind (veafWeather.announceGusts, off by default).
  ["weather.atis_gust"] = {
    fr = " rafales %s",
    en = " gusting %s",
  },
  -- The strongest wind from the surface to %d ft above the airfield, and the height it blows at: what a
  -- helicopter meets that the surface wind does not say (FEAT-MISSION-WIND-CHECK).
  ["weather.atis_max_wind"] = {
    fr = "\nVent max 0-%d ft : %s à %s sol",
    en = "\nMax wind 0-%d ft: %s at %s AGL",
  },
  -- Said to a pilot when the airbase's DCS object is gone (a sunk carrier, a despawned base, a
  -- persistence reload), so there is no weather to report. Before this key the code passed a nil down
  -- to trigger.action.outTextForUnit, which raises — the display-side twin of issue #302.
  ["weather.atis_unavailable"] = {
    fr = "Pas d'ATIS disponible pour %s",
    en = "No ATIS available for %s",
  },
  ["weather.atis_cavok"] = {
    fr = "\nCAVOK (aucun nuage sous 5000 ft, visibilité 10 km ou plus)",
    en = "\nCAVOK (no cloud below 5000 ft, visibility 10 km or more)",
  },
  ["weather.atis_visibility"] = {
    fr = "\nVisibilité %s, %s",
    en = "\nVisibility %s, %s",
  },
  ["weather.atis_temp_dew"] = {
    fr = "\nTempérature %s, point de rosée %s",
    en = "\nTemperature %s, dew point %s",
  },
  ["weather.atis_qnh"] = {
    fr = "\nQNH %s",
    en = "\nQNH %s",
  },
  ["weather.atis_sunrise"] = {
    fr = "\nLever %s",
    en = "\nSunrise %s",
  },
  ["weather.atis_sunset"] = {
    fr = "\nCoucher %s",
    en = "\nSunset %s",
  },
  -- The airfield's tower, in the ATIS and the welcome brief (FEAT-AIRFIELD-FREQS-IN-ATIS). %s is the
  -- frequency list, "260.000 UHF / 131.000 VHF / 40.400 FM": the band names are the radio's, untranslated.
  ["weather.atc_tower"] = {
    fr = "Tour %s",
    en = "Tower %s",
  },
  ["weather.atc_tacan"] = {
    fr = " — TACAN %s",
    en = " — TACAN %s",
  },
  -- The mission's own channel for the field, when its radio plan gives one that differs from the DCS
  -- tower; named by its title, what the pilot's presets show.
  ["weather.atc_mission_channel"] = {
    fr = "Canal de la mission %s : %s",
    en = "Mission channel %s: %s",
  },

  -- veafMove
  ["move.tanker_set_no_orbit"] = {
    fr = "Impossible de régler le ravitailleur %s : aucune tâche ORBIT définie",
    en = "Cannot set tanker %s parameters because it has no ORBIT task defined",
  },
  ["move.tanker_set_params"] = {
    fr = "Ravitailleur %s réglé à %d kn (sol) à %d ft",
    en = "Set tanker %s to %d kn (ground) at %d ft",
  },
  ["move.tanker_move_no_orbit"] = {
    fr = "Impossible de déplacer le ravitailleur %s : aucune tâche ORBIT définie",
    en = "Cannot move tanker %s because it has no ORBIT task defined",
  },
  ["move.tanker_move_no_leg"] = {
    fr = "Impossible de déduire la branche de ravitaillement du ravitailleur %s : précisez « distance » et « hdg »",
    en = "Cannot work out tanker %s's refuelling leg: give « distance » and « hdg »",
  },
  ["move.help"] = {
    fr = "Créez un marqueur et tapez « _move <group|tanker|afac>, name <groupname> » dans le texte\n"
      .. "Cela envoie un ordre de déplacement au groupe spécifié dans DCS\n"
      .. "Tapez « _move group, name [groupname] » pour déplacer le groupe vers le point du marqueur\n"
      .. "     ajoutez « , speed [speed] » pour déplacer le groupe à la vitesse indiquée (en m/s ; 10 m/s = 19 nœuds, 20 par défaut)\n"
      .. "     ajoutez « , alt [altitude] » pour un aéronef (en mètres au-dessus de la mer) ; sans cela, il garde la sienne\n"
      .. "Tapez « _move tanker, name [groupname] » pour créer un nouveau plan de vol ravitailleur et déplacer le ravitailleur.\n"
      .. "     ajoutez « , speed [speed] » pour déplacer le ravitailleur et exécuter sa mission de ravitaillement à la vitesse indiquée (en nœuds)\n"
      .. "     ajoutez « , alt [altitude] » pour préciser l'altitude de la branche de ravitaillement (en pieds)\n"
      .. "Tapez « _move afac, name [groupname] » pour créer un nouveau plan de vol JTAC et déplacer le drone AFAC.\n"
      .. "     ajoutez « , speed [speed] » pour déplacer le drone et exécuter sa mission à la vitesse indiquée (en nœuds)\n"
      .. "     ajoutez « , alt [altitude] » pour préciser l'altitude à laquelle le drone tournera (en pieds)",
    en = 'Create a marker and type "_move <group|tanker|afac>, name <groupname> " in the text\n'
      .. "This will issue a move command to the specified group in the DCS world\n"
      .. 'Type "_move group, name [groupname]" to move the specified group to the marker point\n'
      .. '     add ", speed [speed]" to make the group move at the specified speed (in m/s; 10 m/s = 19 knots, 20 by default)\n'
      .. '     add ", alt [altitude]" for an aircraft (in metres above the sea); without it, it keeps its own\n'
      .. 'Type "_move tanker, name [groupname]" to create a new tanker flight plan and move the specified tanker.\n'
      .. '     add ", speed [speed]" to make the tanker move and execute its refuel mission at the specified speed (in knots)\n'
      .. '     add ", alt [altitude]" to specify the refuel leg altitude (in feet)\n'
      .. 'Type "_move afac, name [groupname]" to create a new JTAC flight plan and move the specified afac drone.\n'
      .. '     add ", speed [speed]" to make the tanker move and execute its mission at the specified speed (in knots)\n'
      .. '     add ", alt [altitude]" to specify the altitude at which the drone will circle (in feet)',
  },

  -- veafNamedPoints
  ["namedpoints.added"] = {
    fr = "VEAF - Point nommé %s ajouté pour sa propre coalition.",
    en = "VEAF - Point named %s added for own coalition.",
  },
  ["namedpoints.label"] = {
    fr = "VEAF - Point nommé %s",
    en = "VEAF - Point named %s",
  },

  -- veafSpawn (effects / ground / aircraft feedback)
  ["spawn.logistic_spawned"] = {
    fr = "Unité logistique %s apparue et ajoutée à CTLD.",
    en = "Logistic unit %s has been spawned and was added to CTLD.",
  },
  ["spawn.logistic_failed"] = {
    fr = "L'unité logistique n'a pas pu être créée",
    en = "Logistic unit could not be spawned",
  },
  ["spawn.cargo_spawned"] = {
    fr = "Cargo %s pesant %s kg apparu",
    en = "Cargo %s weighing %s kg has been spawned",
  },
  ["spawn.marked_smoke_flares"] = {
    fr = ". Il est marqué par une fumée verte et des fusées rouges",
    en = ". It's marked with green smoke and red flares",
  },
  ["spawn.static_spawned"] = {
    fr = "Statique %s apparu",
    en = "Static %s has been spawned",
  },
  ["spawn.drawing_not_found"] = {
    fr = "Impossible de trouver un dessin nommé %s",
    en = "Could not find a drawing named %s",
  },
  -- FEAT-RADIO-BEACONS. This message *is* the feature: CTLD draws the three frequencies from its own
  -- pools and no caller can request one, so a beacon whose frequencies nobody was told is not usable.
  -- `-tacan` was the model for the command's plumbing and is deliberately not the model here — it emits
  -- nothing at all, and none of its keys carry a frequency.
  --
  -- Same units and same order as the FOB beacon reports in, so a pilot who has seen one does not have to
  -- work out whether this one means kHz or MHz.
  ["spawn.beacon_spawned"] = {
    fr = "Balise radio en place — ADF %.2f kHz · UHF %.2f MHz · FM %.2f MHz",
    en = "Radio beacon up — ADF %.2f kHz · UHF %.2f MHz · FM %.2f MHz",
  },
  ["spawn.beacon_needs_ctld"] = {
    fr = "Impossible de poser une balise : CTLD n'est pas démarré dans cette mission.",
    en = "Cannot place a beacon: CTLD is not running in this mission.",
  },
  ["spawn.beacon_failed"] = {
    fr = "La balise n'a pas pu être créée — voir le journal DCS.",
    en = "The beacon could not be created — see the DCS log.",
  },
  ["spawn.signal_no_such_colour"] = {
    fr = "Pas de fusée %s dans DCS : red, green, white ou yellow.",
    en = "DCS has no %s signal flare: red, green, white or yellow.",
  },
  ["spawn.fob_built"] = {
    fr = "FOB %s terminée ! Caisses et troupes peuvent maintenant être récupérées.",
    en = "Finished building FOB %s! Crates and Troops can now be picked up.",
  },
  ["spawn.convoy_info"] = {
    fr = " - %s, %d véhicules : %s",
    en = " - %s, %d vehicles : %s",
  },
  ["spawn.convoy_stopped"] = {
    fr = ", à l'arrêt",
    en = ", stopped",
  },
  ["spawn.convoy_destroyed"] = {
    fr = " - %s a été détruit",
    en = " - %s has been destroyed",
  },
  -- FEAT-CONVOY-WAYPOINTS. The wording carries the distinction the feature is about: "hold" says
  -- *where* the convoy will park and that it is still rolling, "stop" says it has halted on the spot.
  -- Two entries that read alike would make the useful one unusable, which is the whole point.
  -- FIX-CSAR-SPAWNS-ON-WATER (#245). David's arbitration: beyond 500 m from dry ground the pilot counts
  -- as dead, so no CSAR is created at all. Saying so matters — a MAYDAY that never arrives would leave a
  -- flight waiting for a rescue mission that does not exist.
  ["csar.pilot_lost_at_sea"] = {
    fr = "Un %s est tombé en mer, trop loin de toute côte : le pilote est perdu.",
    en = "A %s went down at sea, too far from any shore: the pilot is lost.",
  },
  ["spawn.convoy_advancing_to"] = {
    fr = "%s repart vers %s",
    en = "%s is setting off for %s",
  },
  ["spawn.convoy_will_hold_at"] = {
    fr = "%s terminera son trajet et attendra les ordres à %s",
    en = "%s will finish its leg and await orders at %s",
  },
  ["spawn.convoy_holding_at"] = {
    fr = "%s est arrivé à %s et attend les ordres",
    en = "%s has reached %s and is awaiting orders",
  },
  ["spawn.convoy_cannot_hold"] = {
    fr = "%s est sur la dernière étape de son trajet : il n'y a pas de point suivant où l'arrêter",
    en = "%s is on the last leg of its itinerary: there is no next point to hold it at",
  },
  ["spawn.convoy_itinerary_finished"] = {
    fr = "%s a parcouru tout son trajet",
    en = "%s has walked its whole itinerary",
  },
  ["spawn.convoy_halted_here"] = {
    fr = "%s s'arrête sur place",
    en = "%s is halting where it stands",
  },
  ["spawn.convoy_resumed"] = {
    fr = "%s reprend sa route",
    en = "%s is on its way again",
  },
  ["spawn.convoy_already_halted"] = {
    fr = "%s est déjà à l'arrêt",
    en = "%s has already halted",
  },
  ["spawn.convoy_already_rolling"] = {
    fr = "%s roule déjà",
    en = "%s is already rolling",
  },
  ["spawn.afac_template_not_found"] = {
    fr = "Le modèle d'avion AFAC est introuvable pour « %s »",
    en = 'The AFAC aircraft template could not be found for "%s"',
  },
  ["spawn.afac_report"] = {
    fr = "AFAC %s/%s - %s (%s) - sur %sAM (DCS AFAC) ou %s%s (SRS)",
    en = "AFAC %s/%s - %s (%s) - on %sAM (DCS AFAC) or %s%s (SRS)",
  },
  ["spawn.afac_namepoint"] = {
    fr = "AFAC - %s - %sAM (DCS) ou %s%s (SRS)",
    en = "AFAC - %s - %sAM (DCS) or %s%s (SRS)",
  },
  ["spawn.cap_template_not_found"] = {
    fr = "Le modèle d'avion CAP est introuvable pour « %s »",
    en = 'The CAP aircraft template could not be found for "%s"',
  },
  ["spawn.cap_spawned"] = {
    fr = "Une CAP de %s (%s) est apparue",
    en = "A CAP of %s (%s) has been spawned",
  },
  ["spawn.awacs_unknown_type"] = {
    fr = "%s n'est pas un AWACS ; types connus : %s",
    en = "%s is not an AWACS; known types: %s",
  },
  ["spawn.awacs_spawned"] = {
    fr = "Un AWACS %s est apparu, sur %s MHz AM",
    en = "An AWACS %s has been spawned, on %s MHz AM",
  },
  ["spawn.escort_spawned"] = {
    fr = "Une escorte %s part couvrir %s",
    en = "An escort %s is on its way to cover %s",
  },
  ["spawn.escort_no_aircraft"] = {
    fr = "Aucun avion ami ou neutre à moins de %s NM du marqueur : rien à escorter",
    en = "No friendly or neutral airplane within %s NM of the marker: nothing to escort",
  },
  ["spawn.escort_not_an_airplane"] = {
    fr = "Seul un avion peut être escorté",
    en = "Only an airplane can be escorted",
  },
  ["spawn.escort_no_template"] = {
    fr = "Aucun modèle d'escorte « %s » pour votre camp : pas d'escorte",
    en = "No escort template matches '%s' for your side: no escort",
  },
  ["spawn.escort_spawn_failed"] = {
    fr = "L'escorte %s n'a pas pu apparaître pour couvrir %s",
    en = "The escort %s could not be spawned to cover %s",
  },

  -- veafQraManager (default status messages; %s = QRA description)
  ["qra.msg_start"] = {
    fr = "%s est en ligne",
    en = "%s is online",
  },
  ["qra.msg_deploy"] = {
    fr = "%s se déploie",
    en = "%s is deploying",
  },
  ["qra.msg_destroyed"] = {
    fr = "%s a été détruit",
    en = "%s has been destroyed",
  },
  ["qra.msg_ready"] = {
    fr = "%s est prêt",
    en = "%s is ready",
  },
  ["qra.msg_out"] = {
    fr = "%s n'a plus d'avions",
    en = "%s is out of aircrafts",
  },
  ["qra.msg_resupplied"] = {
    fr = "%s a été réapprovisionné",
    en = "%s has been resupplied",
  },
  ["qra.msg_airbase_down"] = {
    fr = "%s a perdu sa base aérienne",
    en = "%s lost it's airbase",
  },
  ["qra.msg_airbase_up"] = {
    fr = "%s dispose maintenant d'une base aérienne",
    en = "%s now has an airbase",
  },
  ["qra.msg_stop"] = {
    fr = "%s est hors ligne",
    en = "%s is offline",
  },

  -- veafAirWaves (default messages)
  ["airwaves.msg_start"] = {
    fr = "%s - en ligne",
    en = "%s - online",
  },
  ["airwaves.msg_wait_for_humans"] = {
    fr = "%s - attente de %s secondes pour plus de joueurs",
    en = "%s - waiting %s seconds for more players",
  },
  ["airwaves.msg_wait_to_deploy"] = {
    fr = "%s - attente de %s secondes avant la prochaine vague",
    en = "%s - waiting %s seconds before next wave",
  },
  ["airwaves.msg_deploy"] = {
    fr = "%s - déploiement de la vague %s",
    en = "%s - deploying wave %s",
  },
  ["airwaves.msg_deploy_players"] = {
    fr = "Vague %s en déploiement, %s",
    en = "Wave %s deploying, %s",
  },
  ["airwaves.msg_outside_of_zone"] = {
    fr = "%s - vous êtes hors de la zone depuis %s secondes ; revenez à l'intérieur, ou vous serez détruit après %s secondes.",
    en = "%s - you've been outside of the zone for %s seconds; go back inside, or you'll be destroyed after %s seconds.",
  },
  ["airwaves.msg_destroyed"] = {
    fr = "%s - la vague %s a été détruite",
    en = "%s - wave %s has been destroyed",
  },
  ["airwaves.msg_won"] = {
    fr = "%s - gagné (plus de vagues)",
    en = "%s - won (no more waves)",
  },
  ["airwaves.msg_lost"] = {
    fr = "%s - perdu (plus de joueurs)",
    en = "%s - lost (no more players)",
  },
  ["airwaves.msg_stop"] = {
    fr = "%s - hors ligne",
    en = "%s - offline",
  },
  ["airwaves.msg_paused"] = {
    fr = "%s - en pause : %s est perdu",
    en = "%s - paused: %s is lost",
  },
  ["airwaves.msg_closed"] = {
    fr = "%s - la zone est fermée : quittez-la, ou vous serez détruit après %s secondes.",
    en = "%s - the zone is closed: leave it, or you'll be destroyed after %s seconds.",
  },
  ["airwaves.msg_lost_friendlies"] = {
    fr = "%s - perdu (plus d'alliés à défendre)",
    en = "%s - lost (no more friendlies to defend)",
  },

  -- veafSanctuary (default messages)
  ["sanctuary.msg_warning"] = {
    fr = "Attention, %s : vous êtes entré dans une zone sanctuaire et serez abattu dans %d secondes si vous ne partez pas IMMÉDIATEMENT",
    en = "Warning, %s : you've entered a sanctuary zone and will be shot in %d seconds if you don't leave IMMEDIATELY",
  },
  ["sanctuary.msg_spawn"] = {
    fr = "Vous avez été prévenu : déploiement des systèmes de défense",
    en = "You've been warned : deploying defense systems",
  },
  ["sanctuary.msg_shot_target"] = {
    fr = "Attention, %s : vous avez été attaqué par %s ; nous avons détruit le missile en vol !",
    en = "Warning, %s : you've been attacked by %s ; we destroyed the missile in the air !",
  },
  ["sanctuary.msg_shot_launcher"] = {
    fr = "Attention, %s : vous avez attaqué %s ; nous avons détruit le missile en vol. Ne recommencez pas ou nous vous détruirons !",
    en = "Warning, %s : you've attacked %s ; we destroyed the missile in the air. Don't do that again or we'll destroy you !",
  },
  ["sanctuary.critical_prefix"] = {
    fr = "CRITIQUE : %s - %s",
    en = "CRITICAL: %s - %s",
  },

  -- veafGroundAI (default messages)
  ["groundai.msg_stop"] = {
    fr = "L'unité terrestre %s a cessé d'exécuter et attend des ordres.",
    en = "Ground unit %s has stopped executing and awaiting orders.",
  },
  ["groundai.msg_start"] = {
    fr = "L'unité terrestre %s exécute ou attend des ordres.",
    en = "Ground unit %s is executing or awaiting orders.",
  },

  -- veafMissileGuardian
  ["mg.warning"] = {
    fr = "Attention, %s : vous avez été attaqué par %s et un missile est en vol",
    en = "Warning, %s : you've been attacked by %s and a missile is in the air",
  },

  -- Shared report fragments (combat zone/mission, transport). Coordinate labels
  -- keep their aeronautical form; only the descriptive words are translated.
  ["report.briefing_label"] = {
    fr = "BRIEFING : \n",
    en = "BRIEFING: \n",
  },
  ["report.count_ships"] = {
    fr = "%d navire(s)",
    en = "%d ship(s)",
  },
  ["report.count_structures"] = {
    fr = "%d structure(s)",
    en = "%d structure(s)",
  },
  ["report.count_vehicles"] = {
    fr = "%d véhicule(s)",
    en = "%d vehicle(s)",
  },
  ["report.count_soldiers"] = {
    fr = "%d soldat(s)",
    en = "%d soldier(s)",
  },
  ["report.latlon_decimal"] = {
    fr = "LAT LON (décimal): %s.\n",
    en = "LAT LON (decimal): %s.\n",
  },
  ["report.latlon_dms"] = {
    fr = "LAT LON (DMS)    : %s.\n",
    en = "LAT LON (DMS)    : %s.\n",
  },
  ["report.mgrs"] = {
    fr = "MGRS/UTM         : %s.\n",
    en = "MGRS/UTM         : %s.\n",
  },
  ["report.from_bullseye"] = {
    fr = "DEPUIS BULLSEYE  : %s.\n",
    en = "FROM BULLSEYE    : %s.\n",
  },
  ["report.elevation"] = {
    fr = "ÉLÉVATION        : %d ft / %d m.\n",
    en = "ELEVATION        : %d ft / %d m.\n",
  },
  ["report.bullseye_value"] = {
    fr = "%03d pour %d km /%d nm",
    en = "%03d for %dkm /%dnm",
  },
  ["report.weather_header"] = {
    fr = "\n\nMÉTÉO :\n",
    en = "\n\nWEATHER:\n",
  },

  -- veafCombatZone
  ["combatzone.complete"] = {
    fr = "\n    Bien joué ! Tous les ennemis de la zone %s ont été détruits ou mis en déroute."
      .. "\n    La zone va maintenant être désactivée."
      .. "\n    Vous pouvez rejouer en l'activant à nouveau, dans le menu radio.",
    en = "\n    Well done ! All enemies in zone %s have been destroyed or routed."
      .. "\n    The zone will now be desactivated."
      .. "\n    You can replay by activating it again, in the radio menu.",
  },
  ["combatzone.smoke_requested"] = {
    fr = "Bien reçu, fumée ROUGE demandée sur %s !",
    en = "Copy RED smoke requested on %s !",
  },
  ["combatzone.flare_requested"] = {
    fr = "Bien reçu, fusée éclairante demandée sur %s !",
    en = "Copy illumination flare requested on %s !",
  },
  ["combatzone.operation_complete"] = {
    fr = "L'opération %s est terminée. Félicitations !",
    en = "Operation %s is over. Congratulations !",
  },
  ["combatzone.zone_not_in_mission"] = {
    fr = "La zone trigger [%s] n'existe pas dans la mission !",
    en = "Trigger zone [%s] does not exist in the mission !",
  },
  -- FIX-COMBATZONE-SILENT-EXCLUSION: written to the DCS log, not to a player. A zone only takes the
  -- groups whose name starts with its own, and until now it dropped the others without a word — the
  -- symptom being a zone that activates and spawns nothing, with an empty log. One line per zone,
  -- naming the *groups* (what the mission maker has to rename) and saying what the rule is.
  -- Args: zone name, how many groups, the group names, zone name again (the required prefix).
  ["combatzone.groups_excluded_by_name"] = {
    fr = "Zone de combat [%s] : %s groupe(s) présents dans la zone ont été ignorés : %s. "
      .. "Pour faire partie de la zone, le nom d'un groupe doit commencer par le nom de la zone [%s].",
    en = "Combat zone [%s]: %s group(s) found inside the zone were ignored: %s. "
      .. "To belong to the zone, a group name must start with the zone name [%s].",
  },
  -- FIX-COMBATZONE-SILENT-EXCLUSION: two elements of one #spawngroup stating different #spawncount
  -- values. The highest wins — see mergeSpawnCountInto — and the choice is stated rather than taken
  -- in silence. Args: zone name, spawn group name, first count, other count, the one kept.
  ["combatzone.spawncount_conflict"] = {
    fr = "Zone de combat [%s] : le groupe d'apparition [%s] déclare deux #spawncount différents (%s et %s) ; "
      .. "le plus élevé est retenu, %s.",
    en = "Combat zone [%s]: spawn group [%s] states two different #spawncount values (%s and %s); " .. "keeping the highest, %s.",
  },
  ["combatzone.header"] = {
    fr = "ZONE DE COMBAT %s \n\n",
    en = "COMBAT ZONE %s \n\n",
  },
  ["combatzone.friends"] = {
    fr = "AMIS : %s restants.\n",
    en = "FRIENDS: %s remaining.\n",
  },
  ["combatzone.enemies"] = {
    fr = "ENNEMIS : %s restants.\n",
    en = "ENEMIES: %s remaining.\n",
  },
  -- FEAT-GROUP-COMBAT-INEFFECTIVE (#177): a group still standing that can no longer fight — a SAM site
  -- whose tracking radar is gone still has launchers and crew. Worded as "no longer able to fight"
  -- rather than "destroyed", which is a different thing and already covered by the tallies above.
  ["combatzone.scenery_targets_left"] = {
    fr = "OBJETS DE LA CARTE À DÉTRUIRE : %d restant(s).\n",
    en = "MAP OBJECTS TO DESTROY: %d remaining.\n",
  },
  ["combatzone.out_of_action"] = {
    fr = "HORS DE COMBAT (ne peuvent plus tirer) : %s\n",
    en = "OUT OF ACTION (can no longer fight): %s\n",
  },
  ["combatzone.not_active"] = {
    fr = "la zone n'est pas encore active.",
    en = "zone is not yet active.",
  },
  ["combatzone.help"] = {
    fr = "Les zones de combat sont définies par le créateur de mission\n"
      .. "Vous pouvez les activer et les désactiver à volonté,\n"
      .. "ainsi que demander des informations, un laser JTAC et de la fumée. \n\n"
      .. "Les opérations de combat sont définies par le créateur de mission\n"
      .. "Une opération de combat est une série de zones de combat à terminer,\n"
      .. "Vous pouvez demander des informations pour le briefing et le renseignement des ordres en cours.",
    en = "Combat zones are defined by the mission maker\n"
      .. "You can activate and desactivate them at will,\n"
      .. "as well as ask for information, JTAC laser and smoke. \n\n"
      .. "Combat operations are defined by the mission maker\n"
      .. "A combat operation is a series of combat zones to complete,\n"
      .. "You can ask information to get briefing and intel for current tasking orders.",
  },

  -- veafCombatMission
  ["combatmission.enemies_count"] = {
    fr = "%d en vie (%d endommagés), %d morts",
    en = "%d alive (%d damaged), %d dead",
  },
  ["combatmission.header"] = {
    fr = "MISSION DE COMBAT %s \n\n",
    en = "COMBAT MISSION %s \n\n",
  },
  ["combatmission.objectives_label"] = {
    fr = "OBJECTIFS : \n",
    en = "OBJECTIVES: \n",
  },
  ["combatmission.enemies_label"] = {
    fr = "ENNEMIS : %s\n",
    en = "ENEMIES : %s\n",
  },
  ["combatmission.not_active"] = {
    fr = "la mission n'est pas encore active.",
    en = "mission is not yet active.",
  },
  ["combatmission.objective_failed"] = {
    fr = "\nObjectif non atteint : %s\nLa mission %s va maintenant se terminer.\nVous pouvez rejouer en la relançant, dans le menu radio.",
    en = "\nObjective not met : %s\nThe mission %s will now end.\nYou can replay by starting it again, in the radio menu.",
  },
  ["combatmission.mission_success"] = {
    fr = "\nTous les objectifs ont été atteints !\nLa mission %s est un succès ! Elle va maintenant se terminer.\nVous pouvez rejouer en la relançant, dans le menu radio.",
    en = "\nAll objectives were met !\nThe mission %s is a success ! It will now end.\nYou can replay by starting it again, in the radio menu.",
  },
  ["combatmission.mission_not_found"] = {
    fr = "VeafCombatMission [%s] introuvable !",
    en = "VeafCombatMission [%s] was not found !",
  },
  ["combatmission.help"] = {
    fr = "Les missions de combat sont définies par le créateur de mission, et listées ici\n"
      .. "Vous pouvez les démarrer et les arrêter à volonté,\n"
      .. "ainsi que demander des informations sur leur état.",
    en = "Combat missions are defined by the mission maker, and listed here\n"
      .. "You can start and stop them at will,\n"
      .. "as well as ask for information about their status.",
  },
  ["combatmission.list_available"] = {
    fr = "Liste de toutes les missions de combat disponibles :\n",
    en = "List of all available combat missions:\n",
  },
  ["combatmission.no_active"] = {
    fr = "Aucune mission de combat active !",
    en = "No active combat mission !",
  },
  ["combatmission.list_active"] = {
    fr = "Liste des missions de combat actives :\n",
    en = "List of active combat missions:\n",
  },
  ["combatmission.obj_kill_all_desc"] = {
    fr = "vous devez tuer tous les ennemis",
    en = "you must kill all of the ennemies",
  },
  ["combatmission.obj_kill_all_msg"] = {
    fr = "%d ennemis détruits !",
    en = "%d ennemies destroyed !",
  },

  -- veafCarrierOperations (ATC report; aeronautical codes kept verbatim)
  ["carrier.alignment_delay"] = {
    fr = "\n\nObtenir un bon alignement peut prendre jusqu'à 5 minutes",
    en = "\n\nGetting a good alignment may require up to 5 minutes",
  },
  ["carrier.obstruction"] = {
    fr = "Obstruction détectée au cap %s, déroutement de %s vers le cap %s",
    en = "Obstruction found at heading %s, derouting %s to heading %s",
  },
  ["carrier.atc_conducting"] = {
    fr = "Le groupe porte-avions %s mène des opérations aériennes :\n",
    en = "The carrier group %s is conducting air operations :\n",
  },
  ["carrier.atc_acls_available"] = {
    fr = "ACLS est disponible",
    en = "ACLS is available",
  },
  ["carrier.atc_brc"] = {
    fr = "\n  - BRC : %s (vrai) à %s kn\n  - Temps restant : %s minutes\n",
    en = "\n  - BRC : %s (true) at %s kn\n  - Remaining time : %s minutes\n",
  },
  ["carrier.atc_tanker"] = {
    fr = "\n  - Ravitailleur %s : TACAN %s%s, COMM %s\n",
    en = "\n  - Tanker %s : TACAN %s%s, COMM %s\n",
  },
  ["carrier.atc_not_conducting"] = {
    fr = "Le groupe porte-avions %s ne mène pas d'opérations aériennes\n",
    en = "The carrier group %s is not conducting carrier air operations\n",
  },
  ["carrier.atc_navigation"] = {
    fr = "\nParamètres de navigation actuels :\n  - Cap actuel (vrai) %s\n  - Vitesse actuelle %s kn\n",
    en = "\nCurrent navigation parameters :\n  - Current heading (true) %s\n  - Current speed %s kn\n",
  },
  ["carrier.atc_weather_header"] = {
    fr = "\nMÉTÉO :\n",
    en = "\nWEATHER:\n",
  },
  ["carrier.available_list"] = {
    fr = "Porte-avions disponibles :\n",
    en = "Available carriers :\n",
  },

  -- veafTransportMission
  ["transport.see_f10"] = {
    fr = "Voir le menu radio F10 pour les détails\n",
    en = "See F10 radio menu for details\n",
  },
  ["transport.dropzone_too_close"] = {
    fr = "Cette zone de largage est trop proche ; placez-la à au moins %s km du point %s !",
    en = "This drop zone is too close ; you have to place it at least %s km away from point %s !",
  },
  ["transport.report_dropzone"] = {
    fr = "ZONE DE LARGAGE : ravitailler un groupe de %d véhicules et %d soldats.\n",
    en = "DROP ZONE : ressuply a group of %d vehicles and %d soldiers.\n",
  },
  ["transport.report_navigation"] = {
    fr = "NAVIGATION : ils émettront sur 550 kHz toutes les %s secondes.\n",
    en = "NAVIGATION: They will transmit on 550 kHz every %s seconds.\n",
  },
  ["transport.report_alt"] = {
    fr = "ALT ZONE LARGAGE    : %s mètres.\n",
    en = "DROP ZONE ALT       : %s meters.\n",
  },
  ["transport.wind_none"] = {
    fr = "pas de vent.\n",
    en = "no wind.\n",
  },
  ["transport.wind_from"] = {
    fr = "de %s à %s m/s.\n",
    en = "from %s at %s m/s.\n",
  },
  ["transport.report_wind"] = {
    fr = "VENT SUR ZONE LARGAGE : %s",
    en = "WIND OVER DROP ZONE : %s",
  },

  -- veaf (core)
  ["mission.ending"] = {
    fr = "Fin de la mission !",
    en = "Ending mission !",
  },

  -- veafMove
  ["move.group_not_found"] = {
    fr = "%s introuvable pour la commande move group",
    en = "%s not found for move group command",
  },
  ["move.tanker_not_found"] = {
    fr = "%s introuvable pour la commande move tanker",
    en = "%s not found for move tanker command",
  },
  ["move.afac_not_found"] = {
    fr = "%s introuvable pour la commande move afac",
    en = "%s not found for move afac command",
  },
  ["move.no_tanker"] = {
    fr = "Impossible de trouver un ravitailleur autour du marqueur",
    en = "Cannot find tanker unit around marker",
  },
  ["move.invalid_fac"] = {
    fr = "%s a une configuration FAC/Orbite invalide",
    en = "%s has an invalid FAC/Orbit configuration",
  },
  ["move.tanker_moving"] = {
    fr = "%s - En route vers votre position immédiatement !",
    en = "%s - Moving to your position right away !",
  },

  -- veafTransportMission
  ["transport.no_mission"] = {
    fr = "Pas de mission de transport : posez un marqueur _transport sur la carte F10",
    en = "No transport mission: place a _transport marker on the F10 map",
  },
  ["transport.smoke_already_requested"] = {
    fr = "Fumée déjà demandée : le marquage fumigène sera de nouveau disponible sous peu",
    en = "Smoke already requested: the smoke marker will be available again shortly",
  },
  ["transport.illum_already_requested"] = {
    fr = "Fusée éclairante déjà demandée : l'éclairage sera de nouveau disponible sous peu",
    en = "Illumination flare already requested: illumination will be available again shortly",
  },
  ["transport.exists"] = {
    fr = "Une mission de transport existe déjà !",
    en = "A transport mission already exists !",
  },
  ["transport.from_mandatory"] = {
    fr = "Le mot-clé « from » est obligatoire !",
    en = 'The "from" keyword is mandatory !',
  },
  ["transport.point_not_found"] = {
    fr = "Le point nommé %s est introuvable !",
    en = "A point named %s cannot be found !",
  },
  ["transport.airbase_logistics_gained"] = {
    fr = "Logistique disponible à %s : vous pouvez désormais vous y réapprovisionner.",
    en = "Logistics available at %s: you can now resupply there.",
  },
  ["transport.airbase_logistics_lost"] = {
    fr = "Logistique perdue à %s : vous ne pouvez plus vous y réapprovisionner.",
    en = "Logistics lost at %s: you can no longer resupply there.",
  },
  ["transport.failure"] = {
    fr = "Le groupe ami a été détruit ! La mission est un échec !",
    en = "Friendly group has been destroyed! The mission is a failure!",
  },
  ["transport.smoke_requested"] = {
    fr = "Bien reçu, fumée demandée : la fumée VERTE marque la zone de largage !",
    en = "Copy smoke requested, GREEN smoke marks the drop zone!",
  },
  ["transport.smoke_available"] = {
    fr = "Marquage fumigène sur la zone de largage disponible",
    en = "Smoke marker over drop zone available",
  },
  ["transport.illum_requested"] = {
    fr = "Bien reçu, fusée éclairante demandée : fusée éclairante au-dessus de la zone cible !",
    en = "Copy illumination flare requested, illumination flare over target area!",
  },
  ["transport.illum_available"] = {
    fr = "Fusée éclairante sur la zone de largage disponible",
    en = "Illumination flare over drop zone available",
  },
  ["transport.cleaned"] = {
    fr = "Mission de transport nettoyée.",
    en = "Transport mission cleaned up.",
  },
  ["transport.cargo_delivered"] = {
    fr = "Félicitations pour ce travail bien fait ! La cargaison %s a été livrée en toute sécurité",
    en = "Congratulations on a job well done ! Cargo %s has been delivered safely",
  },
  ["transport.help"] = {
    fr = 'Créez un marqueur et tapez "_transport" dans le texte\n'
      .. "Cela créera un groupe ami par défaut attendant une cargaison à transporter\n"
      .. "Vous pouvez ajouter des options (séparées par des virgules) :\n"
      .. '   "defense [0-5]" pour préciser la couverture de défense aérienne en route (1 = légère, 5 = lourde)\n'
      .. "        defense = 1 : 3-7 soldats, transport GAZ-3308\n"
      .. "        defense = 2 : 3-7 soldats, APC BTR-80\n"
      .. "        defense = 3 : 3-7 soldats, possibilité d'IFV BMP-1, possibilité de manpad Igla\n"
      .. "        defense = 4 : 3-7 soldats, forte chance d'IFV BMP-1, forte chance de manpad Igla-S, possibilité de ZU-23 sur camion\n"
      .. "        defense = 5 : 3-7 soldats, IFV BMP-1, forte chance de manpad Igla-S, possibilité de ZSU-23-4 Shilka\n"
      .. '   "size [1-5]" pour changer le nombre de cargaisons à transporter (1 par hélico participant, en général)\n'
      .. '   "blocade [0-5]" pour préciser le blocus ennemi autour de la zone de largage (1 = léger, 5 = lourd)',
    en = 'Create a marker and type "_transport" in the text\n'
      .. "This will create a default friendly group awaiting cargo that you need to transport\n"
      .. "You can add options (comma separated) :\n"
      .. '   "defense [0-5]" to specify air defense cover on the way (1 = light, 5 = heavy)\n'
      .. "        defense = 1 : 3-7 soldiers, GAZ-3308 transport\n"
      .. "        defense = 2 : 3-7 soldiers, BTR-80 APC\n"
      .. "        defense = 3 : 3-7 soldiers, chance of BMP-1 IFV, chance of Igla manpad\n"
      .. "        defense = 4 : 3-7 soldiers, big chance of BMP-1 IFV, big chance of Igla-S manpad, chance of ZU-23 on a truck\n"
      .. "        defense = 5 : 3-7 soldiers, BMP-1 IFV, big chance of Igla-S manpad, chance of ZSU-23-4 Shilka\n"
      .. '   "size [1-5]" to change the number of cargo items to be transported (1 per participating helo, usually)\n'
      .. '   "blocade [0-5]" to specify enemy blocade around the drop zone (1 = light, 5 = heavy)',
  },

  -- veafGroundAI
  ["groundai.handler_info"] = {
    fr = "Gestionnaire IA %s : %s",
    en = "AI handler %s: %s",
  },
  -- veafGroundAI — the fire-adjustment loop (FEAT-ARTILLERY-CONTROL, #198). All three are told to
  -- the player and not only logged: he typed a correction and is waiting for shells, so a silent
  -- refusal reads as a battery that ignored him.
  -- Six `_ground` verbs used to do nothing and say nothing when the name was unknown, so a pilot could
  -- not tell "the autopilot is gone" from "my coordinates are wrong" from "the module is broken". The
  -- message names the autopilot AND the command that creates one: "unknown" on its own sends him back
  -- to the documentation in mid-flight.
  -- `_ground set` and `_ground unset` without a `groupname` take the nearest allied group within 250 m.
  -- Finding none used to abort the whole command in silence, which is what a marker dropped a little too
  -- far from the battery looks like: nothing at all.
  ["groundai.no_group_nearby"] = {
    fr = "Aucun groupe allié à moins de 250 m du marqueur. Posez-le sur le groupe, ou nommez-le avec : groupname <nom du groupe>",
    en = "No allied group within 250 m of the marker. Drop it on the group, or name it with: groupname <the group's name>",
  },
  -- Un `groupname` qui ne designe pas UN groupe. Refuse a voix haute, et surtout pas remplace par le
  -- groupe le plus proche du marqueur : le pilote a nomme le groupe qu'il voulait, lui en substituer un
  -- autre mettrait le pilote automatique sur une unite que personne n'a designee.
  ["groundai.ambiguous_group_name"] = {
    fr = 'Le nom "%s" correspond à plusieurs groupes : %s. Précisez lequel.',
    en = 'The name "%s" matches several groups: %s. Say which one.',
  },
  ["groundai.no_such_group"] = {
    fr = 'Aucun groupe ne correspond à "%s". Posez le marqueur sur le groupe, ou vérifiez son nom.',
    en = 'No group matches "%s". Drop the marker on the group, or check its name.',
  },
  -- La commande donnée est la forme documentée, `_gc`. Elle enseignait `_ground set, name %s`, retirée de la
  -- documentation le jour où `_gc` a été livré : c'est le seul endroit du produit où une commande est
  -- apprise au pilote, et le pire endroit pour en apprendre une périmée — il lit ce message précisément
  -- parce qu'il ne sait pas quoi taper.
  ["groundai.no_such_handler"] = {
    fr = 'Aucun pilote automatique nommé "%s". Créez-le en posant un marqueur sur le groupe avec : _gc %s, set',
    en = 'No autopilot named "%s". Create one by dropping a marker on the group with: _gc %s, set',
  },
  -- An order text nothing could be made of. The typo case is already handled by reportUnknownParameters;
  -- this is for total garbage, which used to be dropped in silence.
  ["groundai.unreadable_order"] = {
    fr = "%s : ordre illisible [%s]. Ordres possibles : aim, fire, correct.",
    en = "%s: unreadable order [%s]. Valid orders: aim, fire, correct.",
  },
  ["groundai.correction_applied"] = {
    fr = "%s : correction %03d / %d m appliquée, tir en cours",
    en = "%s: correction %03d / %d m applied, firing",
  },
  -- Deliberately explicit about the form, because the failure is almost always a mistyped one.
  ["groundai.correction_unreadable"] = {
    fr = "%s : correction illisible. Forme attendue : trois chiffres de cap puis la distance en mètres, par exemple 09050 pour 50 m à l'est.",
    en = "%s: correction unreadable. Expected three digits of bearing then the distance in metres, for instance 09050 for 50 m east.",
  },
  -- Refused rather than fired: correcting from nothing would put shells wherever the battery
  -- happens to stand.
  ["groundai.correction_no_mission"] = {
    fr = "%s : aucun tir en cours à corriger. Donnez d'abord un objectif.",
    en = "%s: no fire mission to correct. Give it a target first.",
  },
  ["groundai.cannot_aim"] = {
    fr = "%s ne peut pas viser, aucune coordonnée de cible fournie",
    en = "%s cannot aim, no target coordinates provided",
  },
  ["groundai.cannot_fire_effect"] = {
    fr = "%s ne peut pas tirer pour effet, aucune coordonnée de cible fournie et aucune cible précédente",
    en = "%s cannot fire for effect, no target coordinates provided and no previous target exists",
  },
  ["groundai.firing"] = {
    fr = "%s tire %d obus sur %s avec une dispersion de %s m",
    en = "%s is firing %d shells at %s with a %s m dispersion",
  },
  -- veafGroundAI — the convoy watch (FEAT-CONVOY-UNDER-FIRE). The call for help follows JP 3-09.3's
  -- troops-in-contact call and immediate request; "troops in contact" stays in English in French, the
  -- way pilots say it.
  ["groundai.convoy_tic"] = {
    fr = "%s à tout appui aérien : TROOPS IN CONTACT, demande d'appui immédiat, priorité 1. Notre position : %s. Ennemis : %d (%s), au %03d pour %d m. Fumigène rouge sur l'ennemi, vert sur nous.",
    en = "%s to any CAS: TROOPS IN CONTACT, immediate CAS request, priority 1. Our position: %s. Enemy: %d (%s), bearing %03d, %d m. Red smoke on the enemy, green smoke on us.",
  },
  ["groundai.convoy_tic_voice"] = {
    fr = "%s, troops in contact, %d %s, au %03d, %d mètres. Fumigène rouge sur l'ennemi, vert sur nous.",
    en = "%s, troops in contact, %d %s, bearing %03d, %d meters. Red smoke on the enemy, green smoke on us.",
  },
  -- The convoy speaks like a crew on the radio, opening with its callsign (David, 2026-10-08:
  -- "Eglantine, contact avant, on engage le combat").
  ["groundai.convoy_fighting"] = {
    fr = "%s, contact %s, %d %s à %d m au %03d, on engage le combat.",
    en = "%s, contact %s, %d %s at %d m bearing %03d, engaging.",
  },
  -- "1 ennemis" in the first in-game run (2026-10-08): the count chooses the word
  ["groundai.enemy_one"] = { fr = "ennemi", en = "enemy" },
  ["groundai.enemy_many"] = { fr = "ennemis", en = "enemies" },
  ["groundai.convoy_falling_back"] = {
    fr = "%s, contact %s, trop fort pour nous, on décroche à couvert.",
    en = "%s, contact %s, too strong for us, breaking contact behind cover.",
  },
  ["groundai.convoy_unarmed_falling_back"] = {
    fr = "%s, les véhicules non armés se replient.",
    en = "%s, the unarmed vehicles are falling back.",
  },
  ["groundai.convoy_holding"] = {
    fr = "%s, plus de contact, on tient la position. Pour repartir : _gc %s, resume",
    en = "%s, no more contact, holding position. To drive on: _gc %s, resume",
  },
  ["groundai.convoy_retreating"] = {
    fr = "%s, bien reçu, on se replie.",
    en = "%s, copy, falling back.",
  },
  ["groundai.convoy_resuming"] = {
    fr = "%s, on reprend la route.",
    en = "%s, back on the road.",
  },
  ["groundai.convoy_nowhere_to_go"] = {
    fr = "%s, aucun lieu ami connu où se replier. Donnez un point : _gc %s, retreat <point>",
    en = "%s, no friendly place known to fall back to. Give a point: _gc %s, retreat <point>",
  },
  ["groundai.convoy_danger_mark"] = {
    fr = "%s — convoi au contact",
    en = "%s — convoy in contact",
  },
  ["groundai.direction_ahead"] = { fr = "avant", en = "ahead" },
  ["groundai.direction_right"] = { fr = "droite", en = "right" },
  ["groundai.direction_behind"] = { fr = "arrière", en = "behind" },
  ["groundai.direction_left"] = { fr = "gauche", en = "left" },
  ["groundai.convoy_watched"] = {
    fr = "%s est surveillé comme un convoi, sous cet indicatif.",
    en = "%s is now watched as a convoy, under that callsign.",
  },
  ["groundai.not_a_convoy"] = {
    fr = "%s n'est pas un convoi. Pour le surveiller comme tel : _gc %s, convoy",
    en = "%s is not a convoy. To watch it as one: _gc %s, convoy",
  },

  -- veafWeather
  ["weather.fog_set"] = {
    fr = "Brouillard réglé sur %s",
    en = "Fog set to %s",
  },

  -- veafAssets
  ["assets.inactive"] = {
    fr = "%s n'est ni actif ni en vie",
    en = "%s is not active nor alive",
  },
  ["assets.active_one"] = {
    fr = "%s est actif ; une unité en vie\n",
    en = "%s is active ; one unit is alive\n",
  },
  ["assets.active"] = {
    fr = "%s est actif ; %d unités en vie\n",
    en = "%s is active ; %d units are alive\n",
  },
  ["assets.disposed"] = {
    fr = "J'ai éliminé %s",
    en = "I've disposed of %s",
  },
  ["assets.respawned"] = {
    fr = "J'ai fait réapparaître %s",
    en = "I've respawned %s",
  },
  ["assets.lasing"] = {
    fr = " désignation laser au code %s",
    en = " lasing with code %s",
  },
  ["assets.help"] = {
    fr = "Le menu radio liste tous les actifs, amis ou ennemis\nUtilisez ces menus pour faire réapparaître les actifs au besoin\n",
    en = "The radio menu lists all the assets, friendly or enemy\nUse these menus to respawn the assets when needed\n",
  },

  -- veafAssist — guided checklists. Short event texts; the persistent checklist
  -- itself is the generated picture, not a message.
  ["assist.started"] = {
    fr = "Assistance : %s",
    en = "Assistance: %s",
  },
  ["assist.step_validated"] = {
    fr = "Fait : %s",
    en = "Done: %s",
  },
  ["assist.step_skipped"] = {
    fr = "Étape passée : %s",
    en = "Step skipped: %s",
  },
  ["assist.completed"] = {
    fr = "Terminé : %s",
    en = "Complete: %s",
  },
  -- Text mode only (a mission built with `display: text`): the picture is what normally
  -- carries the checklist, so without one the current instruction has to be said.
  ["assist.step_current"] = {
    fr = "Étape %d/%d : %s",
    en = "Step %d/%d: %s",
  },
  -- The development hatch, said out loud on purpose: %d steps of this checklist tick
  -- themselves without the cockpit being in the required state. Keeping the technical word
  -- `devCondition` is deliberate — it is what a pilot can quote back to whoever built the
  -- mission, and what an author greps for.
  ["assist.dev_condition"] = {
    fr = "⚠ %d étape(s) se valident d'office (devCondition) — checklist de mise au point",
    en = "⚠ %d step(s) tick themselves (devCondition) — this is a checklist under development",
  },

  -- veafAssist — radio menu. "assist.menu.<slot>" labels a checklist's `menu` slot; an
  -- unknown slot resolves to itself, so a mission maker's own checklist still reads.
  ["assist.menu.root"] = {
    fr = "Assistance",
    en = "Assistance",
  },
  ["assist.menu.cold-start"] = {
    fr = "Démarrage à froid",
    en = "Cold start",
  },
  -- These two sit at the top level of the radio menu, among unrelated entries, so they
  -- name the module rather than relying on a parent menu for context.
  ["assist.menu.confirm"] = {
    fr = "Assistance : valider l'étape",
    en = "Assistance: confirm the step",
  },
  ["assist.menu.skip"] = {
    fr = "Assistance : passer l'étape",
    en = "Assistance: skip the step",
  },
  ["assist.menu.toggle_picture"] = {
    fr = "Masquer / afficher la checklist",
    en = "Hide / show the checklist",
  },
  ["assist.menu.stop"] = {
    fr = "Arrêter l'assistance",
    en = "Stop the assistance",
  },

  -- veafAssist — guided checklists.
  -- The F-16C wording follows ED's own autostart sequence (Macro_sequencies.lua); the
  -- cockpit labels stay in English because that is what is written in the cockpit.
  ["assist.f16c.coldstart.title"] = {
    fr = "F-16C — démarrage moteur",
    en = "F-16C — engine start",
  },
  ["assist.f16c.main_pwr_batt"] = {
    fr = "MAIN PWR sur BATT",
    en = "MAIN PWR switch to BATT",
  },
  ["assist.f16c.main_pwr_on"] = {
    fr = "MAIN PWR sur MAIN PWR",
    en = "MAIN PWR switch to MAIN PWR",
  },
  ["assist.f16c.jfs_start2"] = {
    fr = "JFS sur START 2",
    en = "JFS switch to START 2",
  },
  ["assist.f16c.jfs_run_light"] = {
    fr = "Voyant JFS RUN allumé — vérifier",
    en = "JFS RUN light on — check",
  },
  ["assist.f16c.throttle_idle"] = {
    fr = "Manette sur IDLE (20 % RPM minimum)",
    en = "Throttle to IDLE (20% RPM minimum)",
  },
  ["assist.f16c.engine_idle"] = {
    fr = "Moteur au ralenti — vérifier",
    en = "Engine at idle — check",
  },

  -- Radio-menu root names (FIX-RADIO-MENU-I18N ticket 01). `RadioMenuName` holds the KEY, not the
  -- label: `veaf.config.language` is set after the module files load, so resolving at declaration
  -- would always yield French, silently. The call site resolves it at menu-build time.
  ["menu.radio.root"] = {
    fr = "VEAF",
    en = "VEAF",
  },
  ["menu.spawn.root"] = {
    fr = "APPARITION",
    en = "SPAWN",
  },
  -- veaf.lua — the CTLD submenu and its sling-loading toggle (FEAT-CTLD-SLINGLOAD-TOGGLE, #60).
  ["weather.fog_level_required"] = {
    fr = "Changer le brouillard demande le niveau %d ; vous agissez au niveau %d. Un pilote de niveau suffisant peut taper /secu elevate.",
    en = "Changing the fog needs level %d; you act at level %d. A pilot with enough level can type /secu elevate.",
  },
  -- veafWeather — the welcome brief a pilot gets on taking a slot (FEAT-SLOT-WELCOME-BRIEF, #301).
  -- Deliberately shorter than the ATIS: the full report is a radio command away, and a greeting that
  -- fills the screen at every slot change stops being read.
  ["weather.welcome_brief"] = {
    fr = "Bienvenue à %s — piste en service %s\n%s",
    en = "Welcome to %s — runway in service %s\n%s",
  },
  -- A ship or a helipad has no runway to be in service, and a carrier slot is a normal case rather
  -- than a degraded one, so it gets its own wording instead of an empty gap.
  -- A carrier keeps no runway: it turns into the wind, so its heading is what a pilot on the deck
  -- needs. The wording is the carrier group's own — `carrier.atc_navigation` says "Cap actuel
  -- (vrai)" / "Current heading (true)" — rather than a second vocabulary for the same number.
  -- "(vrai)" is accurate and not decoration: the heading comes from `veaf.getHeading(unit)`, corrected
  -- to true north, as in the carrier group's report.
  -- %03d because a heading is read as three digits; "cap 9" is not a heading.
  ["weather.welcome_brief_ship"] = {
    fr = "Bienvenue à bord du %s — cap actuel (vrai) %03d\n%s",
    en = "Welcome aboard %s — current heading (true) %03d\n%s",
  },
  ["weather.welcome_brief_no_runway"] = {
    fr = "Bienvenue à %s\n%s",
    en = "Welcome to %s\n%s",
  },
  ["menu.ctld.root"] = {
    fr = "CTLD",
    en = "CTLD",
  },
  ["menu.ctld.slingload_enable"] = {
    fr = "Activer l'élingage CTLD",
    en = "Enable CTLD sling loading",
  },
  ["menu.ctld.slingload_disable"] = {
    fr = "Désactiver l'élingage CTLD",
    en = "Disable CTLD sling loading",
  },
  -- Both messages end on DCS's own winch, and that is the point of them rather than politeness.
  -- CTLD checks native DCS cargo before it looks at this setting, and all three crate models are
  -- `canCargo: true`, so a crate stays hookable with the game's own sling whatever the toggle says.
  -- Left unsaid, the first crew to hook a crate after switching off reports the command as broken.
  ["ctld.slingload_enabled"] = {
    fr = "Élingage CTLD ACTIVÉ : la prise en vol stationnaire fonctionne à nouveau.",
    en = "CTLD sling loading is ON: hover pickup works again.",
  },
  ["ctld.slingload_disabled"] = {
    fr = "Élingage CTLD DÉSACTIVÉ : plus de prise en vol stationnaire. "
      .. "Le treuil de DCS lui-même reste utilisable — ce réglage ne concerne que l'élingage géré par CTLD.",
    en = "CTLD sling loading is OFF: no more hover pickup. "
      .. "DCS's own winch still works — this setting only governs the sling loading CTLD manages.",
  },
  ["menu.combatzone.root"] = {
    fr = "ZONES DE COMBAT",
    en = "COMBAT ZONES",
  },
  ["menu.combatmission.root"] = {
    fr = "MISSIONS",
    en = "MISSIONS",
  },
  ["menu.casmission.root"] = {
    fr = "MISSION CAS",
    en = "CAS MISSION",
  },
  ["menu.transportmission.root"] = {
    fr = "MISSION DE TRANSPORT",
    en = "TRANSPORT MISSION",
  },
  ["menu.assets.root"] = {
    fr = "MOYENS",
    en = "ASSETS",
  },
  ["menu.carrier.root"] = {
    fr = "OPS PORTE-AVIONS",
    en = "CARRIER OPS",
  },
  ["menu.carrier.root_blue"] = {
    fr = "OPS PORTE-AVIONS - BLEU",
    en = "CARRIER OPS - BLUE",
  },
  ["menu.carrier.root_red"] = {
    fr = "OPS PORTE-AVIONS - ROUGE",
    en = "CARRIER OPS - RED",
  },
  ["menu.weather.root"] = {
    fr = "MÉTÉO ET ATC",
    en = "WEATHER AND ATC",
  },
  ["menu.namedpoints.root"] = {
    fr = "POINTS NOMMÉS",
    en = "NAMED POINTS",
  },
  ["menu.move.root"] = {
    fr = "DÉPLACER",
    en = "MOVE",
  },
  ["menu.missileguardian.root"] = {
    fr = "GUARDIAN",
    en = "GUARDIAN",
  },
  ["menu.skynet.root"] = {
    fr = "RÉSEAU DE GUETTEURS",
    en = "SPOTTER NETWORK",
  },
  ["menu.skynet.spotterview.show"] = {
    fr = "Afficher la vue des guetteurs",
    en = "Show the spotter view",
  },
  ["menu.skynet.spotterview.hide"] = {
    fr = "Masquer la vue des guetteurs",
    en = "Hide the spotter view",
  },
  -- The scope switch. Named by what the next use *does*, like the show/hide pair above, because a
  -- DCS radio command's title is fixed once created and the menu is rebuilt to change it.
  ["menu.skynet.spotterview.scope.all"] = {
    fr = "Afficher tout le réseau",
    en = "Show the whole network",
  },
  ["menu.skynet.spotterview.scope.active"] = {
    fr = "N'afficher que les poches actives",
    en = "Show only the active pockets",
  },

  -- Radio-menu entries (FIX-RADIO-MENU-I18N ticket 02). Resolved at menu-build time.
  ["menu.assets.dispose"] = {
    fr = "Retirer %s",
    en = "Dispose of %s",
  },
  ["menu.assets.info"] = {
    fr = "Infos sur %s",
    en = "Get info on %s",
  },
  ["menu.assets.respawn"] = {
    fr = "Réapparition de %s",
    en = "Respawn %s",
  },
  ["menu.casmission.markers"] = {
    fr = "Marquage de l'objectif",
    en = "Target markers",
  },
  ["menu.casmission.request_smoke"] = {
    fr = "Demander de la fumée sur l'objectif",
    en = "Request smoke on target area",
  },
  ["menu.casmission.skip"] = {
    fr = "Passer l'objectif en cours",
    en = "Skip current objective",
  },
  ["menu.combatzone.activate"] = {
    fr = "Activer la zone",
    en = "Activate zone",
  },
  ["menu.combatzone.deactivate"] = {
    fr = "Désactiver la zone",
    en = "Deactivate zone",
  },
  ["menu.combatzone.flare_unavailable"] = {
    fr = "Fusée indisponible",
    en = "Flare not available",
  },
  ["menu.combatzone.request_flare"] = {
    fr = "Demander une fusée éclairante sur l'objectif",
    en = "Request illumination flare on target",
  },
  ["menu.combatzone.request_smoke"] = {
    fr = "Demander de la fumée ROUGE sur l'objectif",
    en = "Request RED smoke on target",
  },
  ["menu.combatzone.smoke_unavailable"] = {
    fr = "Fumée indisponible",
    en = "Smoke not available",
  },
  ["menu.common.help"] = {
    fr = "AIDE",
    en = "HELP",
  },
  ["menu.namedpoints.list"] = {
    fr = "Lister tous les points",
    en = "List all points",
  },
  ["menu.spawn.available_aircraft"] = {
    fr = "Appareils disponibles",
    en = "Available Aircraft spawns",
  },
  ["menu.spawn.escort_me"] = {
    fr = "Escorte-moi (%s)",
    en = "Escort me (%s)",
  },
  ["menu.spawn.convoy_cleanup"] = {
    fr = "Retirer tous les convois",
    en = "Cleanup all convoys",
  },
  ["menu.spawn.mine"] = {
    fr = "Mes spawns",
    en = "My spawns",
  },
  ["menu.spawn.mine_remove_all"] = {
    fr = "Tout retirer",
    en = "Remove all",
  },
  ["menu.spawn.convoy_info_all"] = {
    fr = "Infos sur tous les convois",
    en = "Info on all convoys",
  },
  ["menu.spawn.convoy_mark"] = {
    fr = "Marquer le convoi le plus proche",
    en = "Mark closest convoy",
  },
  ["menu.spawn.convoy_mark_route"] = {
    fr = "Marquer la route du convoi le plus proche",
    en = "Mark closest convoy route",
  },
  ["menu.spawn.convoy_advance"] = {
    fr = "Envoyer le convoi le plus proche au point suivant",
    en = "Send closest convoy to its next point",
  },
  ["menu.spawn.convoy_hold"] = {
    fr = "Faire attendre les ordres au convoi le plus proche (au point suivant)",
    en = "Hold closest convoy at its next point",
  },
  ["menu.spawn.convoy_move"] = {
    fr = "Faire repartir le convoi le plus proche (après un arrêt)",
    en = "Resume closest convoy after a halt",
  },
  ["menu.spawn.convoy_stop"] = {
    fr = "Arrêter le convoi le plus proche sur place",
    en = "Halt closest convoy where it stands",
  },
  ["menu.transportmission.info"] = {
    fr = "Infos sur la zone de largage",
    en = "Drop zone information",
  },
  ["menu.transportmission.markers"] = {
    fr = "Marquage de la zone de largage",
    en = "Drop zone markers",
  },
  ["menu.transportmission.request_flare"] = {
    fr = "Demander une fusée éclairante sur la zone de largage",
    en = "Request illumination flare over drop zone",
  },
  ["menu.transportmission.request_smoke"] = {
    fr = "Demander de la fumée sur la zone de largage",
    en = "Request smoke on drop zone",
  },
  ["menu.transportmission.skip"] = {
    fr = "Passer l'objectif en cours",
    en = "Skip current objective",
  },
  ["menu.weather.atc_and_weather"] = {
    fr = "ATC et météo d'un coup",
    en = "ATC and weather in one go",
  },
  ["menu.weather.closest_atc"] = {
    fr = "ATC de la base la plus proche",
    en = "ATC on closest airbase",
  },
  ["menu.weather.closest_point"] = {
    fr = "Météo sur le point le plus proche",
    en = "Weather on closest point",
  },
  ["menu.weather.fog_animated"] = {
    fr = "Brouillard animé",
    en = "Animated fog",
  },
  ["menu.weather.fog_dynamic"] = {
    fr = "Brouillard dynamique",
    en = "Dynamic fog",
  },
  ["menu.weather.fog_settings"] = {
    fr = "Réglages du brouillard",
    en = "Fog settings",
  },
  ["menu.weather.fog_static"] = {
    fr = "Brouillard statique",
    en = "Static fog",
  },
  ["menu.carrier.atc_info"] = {
    fr = "ATC — Demander les informations",
    en = "ATC - Request informations",
  },
  ["menu.carrier.end_ops"] = {
    fr = "Fin des opérations aériennes",
    en = "End air operations",
  },
  ["menu.carrier.start_ops"] = {
    fr = "Démarrer les opérations aériennes pour %d minutes",
    en = "Start carrier air operations for %d minutes",
  },
  ["menu.casmission.info"] = {
    fr = "Infos sur l'objectif",
    en = "Target information",
  },
  ["menu.casmission.request_flare"] = {
    fr = "Demander une fusée éclairante sur l'objectif",
    en = "Request illumination flare over target area",
  },
  ["menu.combatmission.activate"] = {
    fr = "Activer la mission",
    en = "Activate mission",
  },
  ["menu.combatmission.deactivate"] = {
    fr = "Désactiver la mission",
    en = "Deactivate mission",
  },
  ["menu.combatmission.get_info"] = {
    fr = "Infos",
    en = "Get info",
  },
  ["menu.combatmission.list_active"] = {
    fr = "Lister les missions en cours",
    en = "List active",
  },
  ["menu.combatmission.list_available"] = {
    fr = "Lister les missions disponibles",
    en = "List available",
  },
  ["menu.combatzone.briefing"] = {
    fr = "Briefing %s",
    en = "Briefing %s",
  },
  ["menu.combatzone.get_info"] = {
    fr = "Infos",
    en = "Get info",
  },
  ["menu.weather.fog_animated_over"] = {
    fr = "Brouillard animé sur %s",
    en = "Animated fog over %s",
  },
  -- the fog commands: a density (weather.fog_density.*) and, when animated, a duration
  ["menu.weather.fog_dynamic_level"] = {
    fr = "Brouillard dynamique %s",
    en = "Dynamic %s fog",
  },
  ["menu.weather.fog_static_level"] = {
    fr = "Brouillard statique %s",
    en = "Static %s fog",
  },
  ["menu.weather.fog_animated_level"] = {
    fr = "Brouillard animé %s sur %s",
    en = "Animated %s fog over %s",
  },
  ["weather.fog_minutes"] = {
    fr = "%d minutes",
    en = "%d minutes",
  },
  ["weather.fog_one_minute"] = {
    fr = "1 minute",
    en = "1 minute",
  },
  ["weather.fog_density.heavy"] = {
    fr = "ÉPAIS",
    en = "HEAVY",
  },
  ["weather.fog_density.medium"] = {
    fr = "MOYEN",
    en = "MEDIUM",
  },
  ["weather.fog_density.medium_low"] = {
    fr = "MOYEN BAS",
    en = "MEDIUM LOW",
  },
  ["weather.fog_density.sparse"] = {
    fr = "LÉGER",
    en = "SPARSE",
  },
  ["weather.fog_density.sparse_low"] = {
    fr = "LÉGER BAS",
    en = "SPARSE LOW",
  },
  ["weather.fog_density.no"] = {
    fr = "AUCUN",
    en = "NO",
  },
  -- veafCampaign
  ["campaign.zone_neutral"] = {
    fr = "%s a perdu toute sa garnison, la zone est neutre et peut être prise.",
    en = "%s has lost its whole garrison; the zone is neutral and can be captured.",
  },
  ["campaign.zone_captured"] = {
    fr = "%s a été prise par le camp %s.",
    en = "%s has been captured by %s.",
  },
  ["campaign.speaker.blue"] = { fr = "Commandement bleu : ", en = "Blue command: " },
  ["campaign.speaker.red"] = { fr = "Commandement rouge : ", en = "Red command: " },
  ["campaign.speaker.intel"] = { fr = "Renseignement : ", en = "Intelligence: " },
  ["campaign.zone_with_waypoint"] = { fr = "%s (WP %d)", en = "%s (WP %d)" },
  ["campaign.side.blue"] = { fr = "bleu", en = "blue" },
  ["campaign.side.red"] = { fr = "rouge", en = "red" },
  ["campaign.side.neutral"] = { fr = "neutre", en = "neutral" },
  ["campaign.map_label"] = { fr = "%s — %d %%", en = "%s — %d%%" },
  ["campaign.map_label_neutral"] = { fr = "%s — neutre", en = "%s — neutral" },
  ["campaign.map_label_capture"] = {
    fr = "%s — capture %s en cours, prise dans %s",
    en = "%s — %s capture in progress, taken in %s",
  },
  ["campaign.situation.header"] = {
    fr = "Campagne %s — mission %d sur %d",
    en = "Campaign %s — mission %d of %d",
  },
  ["campaign.situation.zone"] = { fr = "- %s : %s, garnison %d %%", en = "- %s: %s, garrison %d%%" },
  ["campaign.situation.capture"] = {
    fr = ", capture %s en cours, prise dans %s",
    en = ", %s capture in progress, taken in %s",
  },
  ["campaign.situation.rebuild_depot"] = { fr = ", dépôt reconstruit dans %s", en = ", depot rebuilt in %s" },
  ["campaign.situation.rebuild_factory"] = {
    fr = ", un bâtiment de l'usine reconstructible dans %s",
    en = ", a factory building can be rebuilt in %s",
  },
  ["campaign.situation.assault"] = {
    fr = ", colonne d'assaut du camp %s au départ de %s dans %s",
    en = ", %s assault convoy leaves %s in %s",
  },
  ["campaign.situation.objectives"] = { fr = "Objectifs :", en = "Objectives:" },
  ["campaign.objective.capture"] = { fr = "- prendre %s", en = "- capture %s" },
  ["campaign.objective.capture_held"] = { fr = "prendre %s et le tenir %d min", en = "capture %s and hold it %d min" },
  ["campaign.objective.destroy"] = { fr = "- détruire %s", en = "- destroy %s" },
  ["campaign.objective.intercept_convoys"] = { fr = "intercepter %d convoi(s) ennemi(s)", en = "intercept %d enemy convoy(s)" },
  ["campaign.objective.intercept_raids"] = { fr = "abattre %d raid(s) de bombardiers", en = "shoot down %d bomber raid(s)" },
  ["campaign.objective.destroy_battery"] = {
    fr = "détruire la batterie longue portée de %s",
    en = "destroy the long-range battery of %s",
  },
  ["campaign.objective.spare"] = { fr = "épargner %s (aucune perte à y causer)", en = "spare %s (cause no loss there)" },
  ["campaign.objective.progress"] = { fr = " (%d sur %d)", en = " (%d of %d)" },
  ["campaign.objective.destroy_group"] = { fr = "détruire %s", en = "destroy %s" },
  ["campaign.objective.defend_site"] = { fr = "défendre %s %d min", en = "defend %s for %d min" },
  ["campaign.objective.deny_area"] = { fr = "interdire %s à l'ennemi %d min", en = "keep the enemy out of %s for %d min" },
  ["campaign.objective.area_entries"] = { fr = " (%d entrée(s) ennemie(s), %d au plus)", en = " (%d enemy entry(ies), %d at most)" },
  ["campaign.area.entry"] = { fr = "Ennemi entré dans %s (%s) : MGRS %s", en = "Enemy entered %s (%s): MGRS %s" },
  ["campaign.area.ground"] = { fr = "au sol", en = "ground" },
  ["campaign.area.air"] = { fr = "en vol", en = "air" },
  ["campaign.objective.escort_convoy"] = { fr = "escorter le convoi %s", en = "escort the convoy %s" },
  ["campaign.humanitarian.left"] = {
    fr = "Le convoi humanitaire %s part de %s pour %s.",
    en = "The humanitarian convoy %s leaves %s for %s.",
  },
  ["campaign.humanitarian.arrived"] = {
    fr = "Le convoi humanitaire %s est arrivé : %d véhicule(s) sur %d.",
    en = "The humanitarian convoy %s arrived: %d vehicle(s) of %d.",
  },
  ["campaign.humanitarian.lost"] = { fr = "Le convoi humanitaire %s est détruit.", en = "The humanitarian convoy %s is destroyed." },
  ["campaign.objective.site_losses"] = { fr = " (%d bâtiment(s) perdu(s), %d au plus)", en = " (%d building(s) lost, %d at most)" },
  ["campaign.objective.held"] = { fr = " (tenu %d min sur %d)", en = " (held %d min of %d)" },
  ["campaign.objective.met"] = { fr = "Objectif atteint : %s", en = "Objective met: %s" },
  ["campaign.objective.failed"] = { fr = "Objectif manqué : %s", en = "Objective failed: %s" },
  ["campaign.counters"] = {
    fr = "Campagne : %d battements, %d zones visitées, %d dessins, %d unités apparues, %d pertes traitées, %d écritures d'état",
    en = "Campaign: %d beats, %d zones visited, %d drawings, %d units spawned, %d losses handled, %d state writes",
  },
  ["campaign.state_unwritable"] = {
    fr = "Campagne : io/lfs indisponibles sur ce serveur, l'état de la campagne ne peut pas être enregistré.",
    en = "Campaign: io/lfs are not available on this server; the campaign state cannot be recorded.",
  },
  ["menu.campaign.root"] = { fr = "Campagne", en = "Campaign" },
  ["menu.campaign.situation"] = { fr = "Situation", en = "Situation" },
  ["menu.campaign.counters"] = { fr = "Compteurs (admin)", en = "Counters (admin)" },
  ["menu.campaign.assault"] = { fr = "Assauts", en = "Assaults" },
  ["menu.campaign.assault_entry"] = { fr = "%s vers %s", en = "%s to %s" },
  ["campaign.convoy_sent_own"] = {
    fr = "Un convoi d'assaut quitte %s pour prendre %s.",
    en = "An assault convoy leaves %s to take %s.",
  },
  ["campaign.convoy_sent_enemy"] = {
    fr = "Une colonne ennemie quitte %s en direction de %s.",
    en = "An enemy column is leaving %s towards %s.",
  },
  ["campaign.convoys_on_road"] = {
    fr = "colonnes ennemies signalées en route.",
    en = "enemy columns reported on the road.",
  },
  ["campaign.convoy_on_road"] = {
    fr = "\n- %s, de %s vers %s",
    en = "\n- %s, from %s to %s",
  },
  -- the friendly assaults and the events (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 04 and 05)
  ["campaign.convoys_to_cover"] = { fr = "nos convois à couvrir.", en = "our convoys to cover." },
  ["campaign.convoy_close_in_own"] = {
    fr = "Notre convoi d'assaut est à %d km de %s : couvrez-le.",
    en = "Our assault convoy is %d km from %s: cover it.",
  },
  ["campaign.event.convoy_support"] = {
    fr = "Notre convoi parti de %s vers %s est sous le feu et demande du soutien. Sa perte coûtera %d crédits.",
    en = "Our convoy from %s to %s is under fire and calls for support. Losing it will cost %d credits.",
  },
  ["campaign.event.jtac"] = {
    fr = "Un drone JTAC soutient l'attaque de %s : laser %d, pendant %d min.",
    en = "A JTAC drone supports the attack on %s: laser %d, for %d min.",
  },
  ["campaign.event.jtac_leaves"] = { fr = "Le drone JTAC quitte %s.", en = "The JTAC drone leaves %s." },
  ["campaign.convoy_kind.assault"] = { fr = "assaut", en = "assault" },
  ["campaign.convoy_kind.supply"] = { fr = "ravitaillement", en = "supply" },
  ["campaign.convoy_distance_left"] = { fr = ", à %d km", en = ", %d km out" },
  ["campaign.convoy_position"] = { fr = "\n  position : %s", en = "\n  position: %s" },
  ["campaign.convoy_bullseye"] = { fr = "%03d pour %d km /%d nm du bullseye, ", en = "%03d for %dkm /%dnm from the bullseye, " },
  ["campaign.convoy_time_left"] = {
    fr = "\n  repérée par survol, encore %d min",
    en = "\n  spotted by overflight, %d more min",
  },
  ["campaign.convoy_close_in"] = {
    fr = "Une colonne ennemie est à %d km de %s.",
    en = "An enemy column is %d km from %s.",
  },
  ["campaign.supply_sent_own"] = {
    fr = "Un convoi de ravitaillement quitte %s pour %s.",
    en = "A supply convoy leaves %s for %s.",
  },
  ["campaign.supply_sent_enemy"] = {
    fr = "Une colonne de ravitaillement ennemie quitte %s en direction de %s : arrêtez-la !",
    en = "An enemy supply column is leaving %s towards %s. Stop it!",
  },
  ["campaign.assault_refused"] = {
    fr = "Assaut de %s vers %s impossible : la zone de départ n'est plus à nous, la cible l'est déjà, ou un convoi y va déjà.",
    en = "No assault from %s to %s: the start zone is no longer ours, the target already is, or a convoy is already on its way.",
  },
  ["campaign.assault_no_reserve"] = {
    fr = "Assaut impossible : plus rien en réserve.",
    en = "No assault: nothing left in reserve.",
  },

  -- veafCampaign, persistent mode (FEAT-DYNAMIC-CAMPAIGN)
  ["campaign.zone_reinforced"] = {
    fr = "%s a été ravitaillée, un groupe de sa garnison est de nouveau au complet.",
    en = "%s has been resupplied; one group of its garrison is back to full strength.",
  },
  ["campaign.factory_rebuilt_enemy"] = {
    fr = "%s : un bâtiment d'usine est reconstruit (%d sur %d debout).",
    en = "%s: a factory building has been rebuilt (%d of %d standing).",
  },
  ["campaign.outcome.victory"] = {
    fr = "Campagne : l'ennemi ne tient plus aucune zone. Victoire ! La campagne recommencera au prochain chargement de la mission.",
    en = "Campaign: the enemy holds no zone any more. Victory! The campaign starts again at the next load of the mission.",
  },
  ["campaign.outcome.defeat"] = {
    fr = "Campagne : nous ne tenons plus aucune zone. Défaite. La campagne recommencera au prochain chargement de la mission.",
    en = "Campaign: we hold no zone any more. Defeat. The campaign starts again at the next load of the mission.",
  },
  ["campaign.outcome.reset"] = {
    fr = "Campagne remise à zéro par un administrateur : elle recommencera au prochain chargement de la mission.",
    en = "Campaign reset by an administrator: it starts again at the next load of the mission.",
  },
  ["campaign.counters_dormancy"] = {
    fr = "Zones éveillées : %d ; réveils : %d ; mises en sommeil : %d ; renforts : %d",
    en = "Awake zones: %d; wakes: %d; sleeps: %d; reinforcements: %d",
  },
  ["menu.campaign.reset"] = { fr = "Remettre la campagne à zéro (admin)", en = "Reset the campaign (admin)" },

  ["menu.campaign.self_check"] = { fr = "Auto-contrôle (admin)", en = "Self-check (admin)" },
  ["campaign.check.title"] = {
    fr = "Campagne — auto-contrôle (mission à %d s, %d battement(s) ; rien n'est jugé avant le premier, à 10 s)",
    en = "Campaign — self-check (mission at %d s, %d beat(s); nothing is judged before the first, at 10 s)",
  },
  ["campaign.check.ok"] = { fr = "OK  %s", en = "OK  %s" },
  ["campaign.check.ko"] = { fr = "KO  %s", en = "KO  %s" },
  ["campaign.check.zones"] = { fr = "zones placées : %d sur %d %s", en = "zones placed: %d of %d %s" },
  ["campaign.check.load"] = {
    fr = "chargement : %s (loaded = sauvegarde reprise, fresh = campagne neuve)",
    en = "load: %s (loaded = save resumed, fresh = new campaign)",
  },
  ["campaign.check.save"] = {
    fr = "sauvegarde : %d écriture(s), dernière réussie : %s",
    en = "save: %d write(s), last one succeeded: %s",
  },
  ["campaign.check.outcome"] = { fr = "issue : %s", en = "outcome: %s" },
  ["campaign.check.dormancy"] = {
    fr = "dormance : %d zone(s) éveillée(s) sur %d au plus, %d réveil(s), %d mise(s) en sommeil",
    en = "dormancy: %d zone(s) awake of %d at most, %d wake(s), %d sleep(s)",
  },
  ["campaign.check.capture"] = { fr = "zones neutres : %s ; captures en cours : %s", en = "neutral zones: %s; captures running: %s" },
  ["campaign.check.losses"] = { fr = "pertes enregistrées : %d ; renforts : %d", en = "losses recorded: %d; reinforcements: %d" },
  ["campaign.check.failed"] = { fr = "un contrôle a échoué : %s", en = "a check failed: %s" },

  ["campaign.helicopter_sent"] = {
    fr = "Un hélicoptère de ravitaillement quitte %s pour %s.",
    en = "A supply helicopter leaves %s for %s.",
  },
  ["campaign.helicopter_sent_enemy.capture"] = {
    fr = "Un hélicoptère ennemi quitte %s pour prendre %s en s'y posant. Interceptez-le !",
    en = "An enemy helicopter leaves %s to take %s by landing there. Intercept it!",
  },
  ["campaign.helicopter_sent_enemy.resupply"] = {
    fr = "Un hélicoptère ennemi quitte %s pour ravitailler %s.",
    en = "An enemy helicopter leaves %s to resupply %s.",
  },
  ["campaign.hunter"] = {
    fr = "Attention %s : deux chasseurs ennemis viennent de décoller de %s pour vous intercepter.",
    en = "Watch your six, %s: two enemy fighters just took off from %s to intercept you.",
  },
  ["campaign.check.helicopters"] = {
    fr = "hélicoptères de ravitaillement : %d envoyé(s), %d posé(s) dans leur zone, %d échec(s)",
    en = "supply helicopters: %d sent, %d landed in their zone, %d failed",
  },
  ["campaign.check.air"] = {
    fr = "aviation ennemie : %d vol(s) lancé(s), %d CAP en l'air sur %d voulue(s), %d Hunter",
    en = "enemy air: %d flight(s) launched, %d CAP up of %d wanted, %d Hunter",
  },

  ["campaign.map_label_hidden"] = { fr = "%s — force inconnue", en = "%s — strength unknown" },
  ["campaign.situation.zone_hidden"] = { fr = "- %s : %s, garnison inconnue", en = "- %s: %s, garrison unknown" },
  ["campaign.credits.earned"] = { fr = "Crédits : +%d (%s), solde %d", en = "Credits: +%d (%s), balance %d" },
  ["campaign.credits.lost"] = { fr = "Crédits : -%d (%s), solde %d", en = "Credits: -%d (%s), balance %d" },
  ["campaign.credits.kill"] = { fr = "victoire de %s", en = "kill by %s" },
  ["campaign.credits.kill_held"] = {
    fr = "victoire de %s ; %d de plus à son atterrissage sur une base amie",
    en = "kill by %s; %d more when the pilot lands at a friendly base",
  },
  ["campaign.credits.landed"] = { fr = "%s s'est posé, son bonus est acquis", en = "%s has landed, the bonus is banked" },
  ["campaign.credits.held_lost"] = {
    fr = "%s ne rentre pas : les %d crédits de bonus sont perdus.",
    en = "%s is not coming back: the %d bonus credits are lost.",
  },
  ["campaign.credits.capture"] = { fr = "prise de %s", en = "%s captured" },
  ["campaign.credits.delivery"] = { fr = "ravitaillement de %s", en = "%s resupplied" },
  ["campaign.credits.task_failed"] = { fr = "tâche échouée : %s", en = "task failed: %s" },
  ["campaign.credits.task"] = { fr = "tâche accomplie : %s", en = "task done: %s" },
  ["campaign.credits.rescue"] = { fr = "%s a ramené %d pilote(s) au MASH", en = "%s brought %d pilot(s) back to the MASH" },
  ["campaign.credits.balance"] = { fr = "Crédits de la coalition : %d", en = "Coalition credits: %d" },
  ["campaign.earnings.header"] = { fr = "Mes gains - %s", en = "My earnings - %s" },
  ["campaign.earnings.nothing"] = { fr = "Mes gains - %s : rien encore cette session.", en = "My earnings - %s: nothing yet this session." },
  ["campaign.earnings.session"] = {
    fr = "Cette session (depuis que plus personne n'était en slot) : %d cr.",
    en = "This session (since nobody was left in a slot): %d cr.",
  },
  ["campaign.earnings.reason_line"] = { fr = "- %s : %d cr.", en = "- %s: %d cr." },
  ["campaign.earnings.reason.kill"] = { fr = "victoires", en = "kills" },
  ["campaign.earnings.reason.landed"] = { fr = "bonus encaissé à l'atterrissage", en = "bonus banked at landing" },
  ["campaign.earnings.reason.rescue"] = { fr = "sauvetages", en = "rescues" },
  ["campaign.earnings.reason.warehouse"] = { fr = "livraisons d'armement", en = "weapon deliveries" },
  ["campaign.earnings.reason.other"] = { fr = "autres", en = "other" },
  ["campaign.earnings.held"] = {
    fr = "À bord : %d cr., à encaisser à l'atterrissage sur un terrain, un FARP ou un porte-avions ami",
    en = "Held in your aircraft: %d cr., banked when you land at a friendly airfield, FARP or carrier",
  },
  ["campaign.earnings.held_none"] = { fr = "À bord : rien", en = "Held in your aircraft: nothing" },
  ["campaign.earnings.campaign"] = { fr = "Campagne : %d cr., rang %d sur %d", en = "Campaign: %d cr., rank %d of %d" },
  ["campaign.earnings.score"] = { fr = "Tableau de chasse : %s", en = "Score: %s" },
  ["campaign.earnings.stat.air"] = { fr = "avions", en = "aircraft" },
  ["campaign.earnings.stat.helo"] = { fr = "hélicoptères", en = "helicopters" },
  ["campaign.earnings.stat.sam"] = { fr = "défense sol-air", en = "air defence" },
  ["campaign.earnings.stat.ground"] = { fr = "véhicules", en = "ground units" },
  ["campaign.earnings.stat.infantry"] = { fr = "infanterie", en = "infantry" },
  ["campaign.earnings.stat.structure"] = { fr = "bâtiments", en = "buildings" },
  ["campaign.earnings.stat.warehouse"] = { fr = "livraisons d'armement", en = "weapon deliveries" },
  ["campaign.earnings.stat.deaths"] = { fr = "morts", en = "deaths" },
  ["campaign.earnings.team"] = {
    fr = "Les prises, tâches et ravitaillements du réseau vont à toute l'équipe : %d cr. cette session",
    en = "Captures, tasks and network deliveries go to the whole team: %d cr. this session",
  },
  ["campaign.intel.revealed"] = {
    fr = "Renseignement : la garnison de %s est connue (%s). Détail : Campagne > Renseignement.",
    en = "Intelligence: %s's garrison is known (%s). Details: Campaign > Intel.",
  },
  ["campaign.intel.detected"] = {
    fr = "Renseignement : les unités de %s sont repérées (%s), chacune à sa position sur la carte du site.",
    en = "Intelligence: %s's units are spotted (%s), each where it stands on the website map.",
  },
  ["campaign.intel.convoy_detected"] = {
    fr = "Renseignement : colonne ennemie de %s vers %s : ses véhicules sont repérés (%s), chacun à sa position sur la carte du site.",
    en = "Intelligence: enemy column from %s to %s: its vehicles are spotted (%s), each where it stands on the website map.",
  },
  ["campaign.intel.by_overflight"] = { fr = "survol", en = "overflight" },
  ["campaign.intel.by_jtac"] = { fr = "drone JTAC", en = "JTAC drone" },
  ["campaign.intel.by_pod"] = { fr = "nacelle de désignation", en = "targeting pod" },
  ["campaign.intel.by_purchase"] = { fr = "renseignement acheté", en = "intel bought" },
  ["campaign.intel.by_spy"] = { fr = "équipe espion", en = "spy team" },
  ["campaign.intel.report"] = { fr = "%s — garnison à %d %% :", en = "%s — garrison at %d%%:" },
  ["campaign.intel.none"] = {
    fr = "Aucune zone ennemie n'est renseignée en ce moment : survolez-la bas, envoyez un drone JTAC ou une équipe espion, ou achetez du renseignement.",
    en = "No enemy zone is known right now: overfly one low, send a JTAC drone or a spy team, or buy intel.",
  },
  ["campaign.intel.spy_sent"] = { fr = "L'équipe espion part vers %s.", en = "The spy team heads for %s." },
  ["campaign.intel.spy_no_zone"] = {
    fr = "Équipe espion : aucune zone ennemie à moins de %d km, elle reste sur place.",
    en = "Spy team: no enemy zone within %d km; it stays where it is.",
  },
  ["campaign.shop.item.jtac"] = { fr = "Drone JTAC", en = "JTAC drone" },
  ["campaign.shop.item.illumination"] = { fr = "Éclairage", en = "Illumination" },
  ["campaign.shop.item.smoke"] = { fr = "Fumigènes sur cibles", en = "Smoke on targets" },
  ["campaign.shop.item.intel"] = { fr = "Renseignement", en = "Intel" },
  ["campaign.shop.item.cap"] = { fr = "CAP amie", en = "Friendly CAP" },
  ["campaign.shop.item.barcap"] = { fr = "BARCAP", en = "BARCAP" },
  ["campaign.shop.barcap"] = {
    fr = "BARCAP : en station à %d km de %s, hors de portée de ses défenses (%d km mesurés), au départ de %s.",
    en = "BARCAP: on station %d km from %s, out of its air defence's reach (%d km measured), from %s.",
  },
  ["campaign.friendly_cap"] = {
    fr = "CAP amie en l'air : %d %s décollent de %s pour couvrir %s dans un rayon de %d km.",
    en = "Friendly CAP up: %d %s take off from %s to cover %s within %d km.",
  },
  ["campaign.shop.barcap_assumed"] = {
    fr = "BARCAP : en station à %d km de %s, hors de portée supposée de ses défenses (%d km estimés, zone non observée), au départ de %s.",
    en = "BARCAP: on station %d km from %s, out of its air defence's assumed reach (%d km estimated, zone not observed), from %s.",
  },
  ["campaign.shop.item.capture"] = { fr = "Hélico de capture", en = "Capture helicopter" },
  ["campaign.shop.item.resupply"] = { fr = "Hélico de ravitaillement", en = "Resupply helicopter" },
  ["campaign.shop.item.tanker"] = { fr = "Ravitailleur", en = "Tanker" },
  ["campaign.shop.item.escort"] = { fr = "Escorte de mon groupe", en = "Escort for my group" },
  ["campaign.shop.escort"] = {
    fr = "Escorte achetée pour %s : deux chasseurs partent de %s. %d crédits, solde %d",
    en = "Escort bought for %s: two fighters leave from %s. %d credits, balance %d",
  },
  ["campaign.shop.bought"] = { fr = "Acheté : %s (%s) pour %d crédits, solde %d", en = "Bought: %s (%s) for %d credits, balance %d" },
  ["campaign.shop.refund_grounded"] = {
    fr = "%s n'a pas pu décoller de %s : retiré, %d crédits rendus, solde %d",
    en = "%s could not take off from %s: taken away, %d credits back, balance %d",
  },
  ["campaign.shop.refund_lost_at_start"] = {
    fr = "%s perdu près de %s, avant de s'en éloigner : %d crédits rendus, solde %d",
    en = "%s lost near %s before it got away: %d credits back, balance %d",
  },
  ["campaign.shop.too_expensive"] = {
    fr = "%s coûte %d crédits, la coalition n'en a que %d.",
    en = "%s costs %d credits; the coalition has %d.",
  },
  ["campaign.shop.refused"] = { fr = "%s impossible : %s. Rien n'est débité.", en = "%s refused: %s. Nothing was charged." },
  ["campaign.shop.refused_zone"] = { fr = "la zone ne s'y prête plus", en = "the zone no longer suits it" },
  ["campaign.shop.refused_nothing"] = { fr = "rien à faire là", en = "nothing to do there" },
  ["campaign.shop.refused_no_airfield"] = { fr = "aucun terrain à nous d'où partir", en = "no airfield of ours to leave from" },
  ["campaign.shop.refused_no_tanker"] = { fr = "la campagne n'a pas de ravitailleur", en = "the campaign has no tanker" },
  ["campaign.shop.refused_jtac"] = { fr = "le drone n'a pas pu être lancé", en = "the drone could not be launched" },
  ["campaign.shop.refused_spawn"] = { fr = "l'appareil n'a pas pu être lancé", en = "the aircraft could not be launched" },
  ["campaign.task.header"] = { fr = "Tâches :", en = "Tasks:" },
  ["campaign.task.attack"] = { fr = "Attaquer %s (%d cr.)", en = "Attack %s (%d cr.)" },
  ["campaign.task.capture"] = { fr = "Prendre %s (%d cr.)", en = "Capture %s (%d cr.)" },
  ["campaign.task.resupply"] = { fr = "Ravitailler %s (%d cr.)", en = "Resupply %s (%d cr.)" },
  ["campaign.task.air"] = { fr = "Supériorité aérienne%.0s (%d cr.)", en = "Air superiority%.0s (%d cr.)" },
  ["campaign.task.posted"] = { fr = "Nouvelle tâche : %s", en = "New task: %s" },
  ["campaign.task.withdrawn"] = { fr = "Tâche retirée : %s", en = "Task withdrawn: %s" },
  ["campaign.task.escort"] = { fr = "Escorter le convoi d'assaut vers %s (%d cr.)", en = "Escort the assault convoy to %s (%d cr.)" },
  ["campaign.task.support"] = {
    fr = "Soutenir le convoi attaqué en route vers %s (%d cr.)",
    en = "Support the convoy under attack on its way to %s (%d cr.)",
  },
  -- the game master's tasks (FEAT-CAMPAIGN-SITAC-GAME-MASTER 01 to 03)
  ["campaign.task.defend"] = { fr = "Défendre %s (%d cr.)", en = "Defend %s (%d cr.)" },
  ["campaign.task.free"] = { fr = "%s (%d cr.)", en = "%s (%d cr.)" },
  ["campaign.task.cancelled"] = { fr = "Tâche annulée : %s", en = "Task cancelled: %s" },
  ["campaign.gm_task.posted"] = { fr = "Tâche n°%d postée : %s", en = "Task #%d posted: %s" },
  ["campaign.gm_task.closed_paid"] = { fr = "Tâche n°%d close, récompense versée", en = "Task #%d closed, reward paid" },
  ["campaign.gm_task.closed_cancelled"] = { fr = "Tâche n°%d annulée", en = "Task #%d cancelled" },
  ["campaign.gm_task.no_task"] = { fr = "Aucune tâche ouverte n°%d", en = "No open task #%d" },
  ["campaign.gm_task.no_zone"] = { fr = "Zone inconnue : %s", en = "Unknown zone: %s" },
  ["campaign.gm_task.zone_refused"] = {
    fr = "Une tâche %s ne va pas sur %s (attack : zone ennemie, capture : neutre, resupply et defend : amie)",
    en = "A %s task does not suit %s (attack: an enemy zone, capture: a neutral one, resupply and defend: ours)",
  },
  ["campaign.gm_task.no_group"] = { fr = "Aucun groupe trouvé : %s", en = "No group found: %s" },
  ["campaign.gm_task.no_text"] = {
    fr = "Une tâche libre a besoin de son texte, en dernier : _task free, text <votre texte>",
    en = "A free task needs its text, last: _task free, text <your text>",
  },
  ["campaign.gm_task.no_raid"] = { fr = "Aucun raid ennemi en cours à intercepter", en = "No enemy raid under way to intercept" },
  ["campaign.gm_task.bad_value"] = { fr = "Valeur incorrecte pour %s : %s", en = "Wrong value for %s: %s" },
  ["campaign.gm_task.over"] = { fr = "La campagne est terminée", en = "The campaign is over" },
  -- the website's actions (FEAT-CAMPAIGN-SITAC-GAME-MASTER 06)
  ["campaign.website.action"] = { fr = "%s : %s", en = "%s: %s" },
  ["campaign.website.refused_level"] = {
    fr = "Votre rôle sur le site ne donne pas accès à cette commande",
    en = "Your role on the website does not give this command",
  },
  ["campaign.website.refused_policy"] = {
    fr = "Cette commande est réservée ou coupée dans cette mission",
    en = "This command is reserved or turned off in this mission",
  },
  ["campaign.website.refused_unknown"] = { fr = "Commande inconnue", en = "Unknown command" },
  ["campaign.website.refused_not_run"] = {
    fr = "La commande n'a rien fait (paramètres ?)",
    en = "The command did nothing (its parameters?)",
  },
  ["live.note.attack"] = { fr = "Attaque", en = "Attack" },
  ["live.note.capture"] = { fr = "Capture", en = "Capture" },
  ["live.note.resupply"] = { fr = "Ravitaillement", en = "Resupply" },
  ["live.note.defend"] = { fr = "Défense", en = "Defend" },
  ["live.note.free"] = { fr = "Note", en = "Note" },
  ["campaign.website.refused_error"] = {
    fr = "La commande a échoué dans la mission",
    en = "The command failed in the mission",
  },
  ["campaign.gm_task.help"] = {
    fr = "_task <kind>[, zone <nom>][, reward <crédits>][, minutes <durée>] : attack, capture, resupply, defend, air, intercept\n"
      .. "_task free[, group <nom> | , nearest][, reward <crédits>], text <votre texte>\n"
      .. "_task list\n"
      .. "_task close, id <n>, paid | cancel",
    en = "_task <kind>[, zone <name>][, reward <credits>][, minutes <duration>]: attack, capture, resupply, defend, air, intercept\n"
      .. "_task free[, group <name> | , nearest][, reward <credits>], text <your text>\n"
      .. "_task list\n"
      .. "_task close, id <n>, paid | cancel",
  },
  ["menu.campaign.credits"] = { fr = "Crédits", en = "Credits" },
  ["menu.campaign.earnings"] = { fr = "Mes gains", en = "My earnings" },
  ["menu.campaign.earnings_show"] = { fr = "Afficher", en = "Show" },
  ["menu.campaign.tasks"] = { fr = "Tâches", en = "Tasks" },
  ["menu.campaign.intel"] = { fr = "Renseignement", en = "Intel" },
  ["menu.campaign.shop"] = { fr = "Boutique", en = "Shop" },
  ["menu.campaign.shop_item"] = { fr = "%s (%d cr.)", en = "%s (%d cr.)" },
  ["tanker.kind.boom"] = { fr = "boom", en = "boom" },
  ["tanker.kind.basket"] = { fr = "panier", en = "basket" },
  ["tanker.kind.both"] = { fr = "boom et panier", en = "boom and basket" },
  ["campaign.check.credits"] = { fr = "crédits : %d ; achats : %d", en = "credits: %d; purchases: %d" },
  ["campaign.check.tasks"] = {
    fr = "tâches : %d affichée(s), %d postée(s), %d accomplie(s)",
    en = "tasks: %d on the board, %d posted, %d done",
  },
  ["campaign.check.intel"] = {
    fr = "renseignement : %d zone(s) révélée(s), %d par équipe espion",
    en = "intel: %d zone(s) revealed, %d by spy team",
  },

  -- FEAT-DYNAMIC-CAMPAIGN V1.5
  ["command.disabled_here"] = {
    fr = "%s : cette commande est désactivée dans cette mission.",
    en = "%s: this command is turned off in this mission.",
  },
  ["command.reserved_here"] = {
    fr = "%s : dans cette mission, cette commande est réservée au niveau %s.",
    en = "%s: in this mission, this command is reserved to the %s level.",
  },
  ["campaign.map_factory"] = { fr = " · usine %d/%d", en = " · factory %d/%d" },
  ["campaign.map_factory_feeds"] = { fr = " · alimente %s", en = " · feeds %s" },
  ["campaign.map_depot"] = { fr = " · dépôt %d/%d", en = " · depot %d/%d" },
  ["campaign.map_civilian"] = { fr = " · site civil %d/%d", en = " · civilian site %d/%d" },
  ["campaign.depot_destroyed"] = {
    fr = "Les bâtiments du dépôt de %s sont détruits : il ne ravitaille plus rien en attendant d'être reconstruit.",
    en = "The buildings of the depot of %s are destroyed: it supplies nothing until rebuilt.",
  },
  ["campaign.shop.item.assault"] = { fr = "Assaut", en = "Assault" },
  ["campaign.shop.item.bomber"] = { fr = "Raid de bombardiers escorté", en = "Escorted bomber raid" },
  ["campaign.shop.item.bomber_alone"] = { fr = "Raid de bombardiers sans escorte", en = "Unescorted bomber raid" },
  ["campaign.shop.refused_no_bomber"] = {
    fr = "pas de bombardier, ou aucun terrain à nous assez loin de la cible",
    en = "no bomber, or no airfield of ours far enough from the target",
  },
  -- FEAT-CAMPAIGN-SHOP-UPGRADES
  ["campaign.shop.item.cas"] = { fr = "Vol CAS", en = "CAS flight" },
  ["campaign.shop.item.sead"] = { fr = "Vol SEAD", en = "SEAD flight" },
  ["campaign.shop.strike"] = { fr = "%s : départ de %s vers %s.", en = "%s: leaving %s for %s." },
  ["campaign.shop.refused_flight_up"] = {
    fr = "un vol de ce type est déjà en l'air",
    en = "a flight of that kind is already in the air",
  },
  ["menu.campaign.upgrades"] = { fr = "Renforcer une zone", en = "Zone upgrades" },
  ["campaign.shop.upgrade.hawk"] = { fr = "Batterie Hawk", en = "Hawk battery" },
  ["campaign.shop.upgrade.nasams"] = { fr = "Batterie NASAMS", en = "NASAMS battery" },
  ["campaign.shop.upgrade.iristslm"] = { fr = "Batterie IRIS-T SLM", en = "IRIS-T SLM battery" },
  ["campaign.shop.upgrade.rapier"] = { fr = "Batterie Rapier", en = "Rapier battery" },
  ["campaign.shop.upgrade.patriot"] = { fr = "Batterie Patriot", en = "Patriot battery" },
  ["campaign.shop.upgrade.avenger"] = { fr = "Section Avenger", en = "Avenger section" },
  ["campaign.shop.upgrade.gepard"] = { fr = "Section Gepard", en = "Gepard section" },
  ["campaign.shop.upgrade.infantry"] = { fr = "Section d'infanterie", en = "Infantry section" },
  ["campaign.shop.upgrade.armor"] = { fr = "Peloton blindé", en = "Armour platoon" },
  ["campaign.shop.refused_upgrades_full"] = {
    fr = "la zone a déjà ses %d renforts achetés",
    en = "the zone already holds its %d bought upgrades",
  },
  ["campaign.shop.refused_upgrade_once"] = {
    fr = "une seule par zone, et celle-ci en a déjà une",
    en = "one per zone, and this zone has one already",
  },
  ["campaign.shop.refused_placed"] = {
    fr = "aucune place pour l'installer dans la zone",
    en = "no room for it in the zone",
  },
  ["campaign.task.intercept"] = {
    fr = "Intercepter les bombardiers vers %s (%d cr.)",
    en = "Intercept the bombers heading for %s (%d cr.)",
  },
  ["campaign.raid.inbound"] = {
    fr = "des bombardiers ennemis font route vers %s, partis de %s. Interceptez-les !",
    en = "enemy bombers are heading for %s, from %s. Intercept them!",
  },
  ["campaign.raid.sent"] = { fr = "Raid de bombardiers : départ de %s vers %s.", en = "Bomber raid: leaving %s for %s." },
  ["campaign.network.header"] = {
    fr = "Ressources sol : %d points, production %d par heure. Ressources air : %d points, production %d par heure. Réseau d'approvisionnement :",
    en = "Ground resources: %d points, making %d an hour. Air resources: %d points, making %d an hour. Supply network:",
  },
  ["campaign.network.zone"] = { fr = "- %s : %d min depuis %s", en = "- %s: %d min from %s" },
  ["campaign.network.cut"] = { fr = "- %s : coupée du réseau", en = "- %s: cut off" },
  ["campaign.network.zone_factory"] = { fr = "- %s : %d min depuis l'usine de %s", en = "- %s: %d min from the %s factory" },
  ["campaign.network.factory"] = { fr = "- %s : usine, alimente %s", en = "- %s: factory, feeds %s" },
  ["campaign.network.factory_alone"] = { fr = "- %s : usine, n'alimente aucune autre zone", en = "- %s: factory, feeds no other zone" },
  ["campaign.network.factory_down"] = { fr = "- %s : usine hors service", en = "- %s: factory down" },
  ["campaign.network.stays"] = {
    fr = ", reste abîmée tant qu'une usine ne l'atteint pas",
    en = ", stays damaged until a factory reaches it",
  },
  ["campaign.network.underway"] = { fr = " (livraison en route)", en = " (a delivery on its way)" },
  -- veafSupport
  ["support.retreat"] = {
    fr = "%s se replie sur une nouvelle orbite, au %03d à %d nautiques du bullseye, hors de portée d'une défense ennemie. Fréquence inchangée.",
    en = "%s falls back to a new orbit, %03d for %d nm from the bullseye, out of an enemy air defence's reach. Same frequency.",
  },
  ["support.advance"] = {
    fr = "%s se rapproche, nouvelle orbite au %03d à %d nautiques du bullseye : la voie est libre depuis un moment. Fréquence inchangée.",
    en = "%s moves closer, new orbit %03d for %d nm from the bullseye: the way has been clear for a while. Same frequency.",
  },
  ["campaign.network.staged"] = {
    fr = "Ravitaillement de %s dans %d min : convoi repéré.",
    en = "Supply of %s in %d minutes, convoy spotted.",
  },
  ["campaign.network.arrived"] = {
    fr = "%s est renforcée par le réseau d'approvisionnement.",
    en = "%s is reinforced by the supply network.",
  },
  ["campaign.spawn.refused_credits"] = {
    fr = "%s refusé : la coalition (%s) a %d crédits ; plus de spawn tant que le solde n'est pas positif. Rien n'est débité.",
    en = "%s refused: the coalition (%s) has %d credits; no spawn until the balance is above zero. Nothing was charged.",
  },
  ["campaign.spawn.refused_resources"] = {
    fr = "%s refusé : %s a %d points de ressources ; plus de spawn tant qu'il n'est pas repassé au-dessus de zéro. Rien n'est débité.",
    en = "%s refused: %s has %d resource points; no spawn until it is above zero again. Nothing was charged.",
  },
  ["campaign.spawn.in_debt_credits"] = {
    fr = "La coalition (%s) est dans le rouge : %d crédits. Plus de spawn tant que le solde n'est pas positif.",
    en = "The coalition (%s) is in debt: %d credits. No spawn until the balance is above zero.",
  },
  ["campaign.spawn.in_debt_resources"] = {
    fr = "%s est dans le rouge : %d points de ressources. Ni spawn ni sortie tant qu'il n'est pas repassé au-dessus de zéro.",
    en = "%s is in debt: %d resource points. No spawn nor sortie until it is above zero again.",
  },
  ["campaign.spawn.paid_credits"] = {
    fr = "%s : %d unité(s), %d crédits débités, solde %d",
    en = "%s: %d unit(s), %d credits charged, balance %d",
  },
  ["campaign.demolition.no_target"] = {
    fr = "Sapeurs : aucune usine ennemie à moins de %d km, ils restent sur place.",
    en = "Sappers: no enemy factory within %d km; they stay where they are.",
  },
  ["campaign.demolition.sent"] = { fr = "Les sapeurs partent vers l'usine de %s.", en = "The sappers head for the factory at %s." },
  ["campaign.demolition.planted"] = {
    fr = "Sapeurs : charges posées à %s sur %d bâtiment(s), explosion dans %d s. Ils se replient.",
    en = "Sappers: charges planted at %s on %d building(s), blowing in %d s. They are pulling back.",
  },
  ["campaign.credits.demolition"] = { fr = "bâtiment détruit à %s", en = "building destroyed at %s" },
  ["campaign.credits.warehouse"] = { fr = "armement livré à %s", en = "weapons delivered to %s" },
  ["campaign.warehouse.not_transport"] = {
    fr = "Seul un hélicoptère ou un avion de transport emporte de l'armement.",
    en = "Only a helicopter or a transport aircraft carries weapons.",
  },
  ["campaign.warehouse.not_here"] = {
    fr = "Posez-vous sur un terrain de la coalition pour charger.",
    en = "Land at an airfield of the coalition to load.",
  },
  ["campaign.warehouse.already_loaded"] = {
    fr = "Vous avez déjà de l'armement à bord : déchargez-le d'abord.",
    en = "You already carry weapons: unload them first.",
  },
  ["campaign.warehouse.empty"] = {
    fr = "L'entrepôt de %s n'a rien à céder (vide, ou illimité).",
    en = "The warehouse at %s has nothing to give (empty, or unlimited).",
  },
  ["campaign.warehouse.loaded"] = {
    fr = "%d armes chargées à %s. Déchargez-les sur un autre terrain de la coalition.",
    en = "%d weapons loaded at %s. Unload them at another airfield of the coalition.",
  },
  ["campaign.warehouse.nothing_aboard"] = { fr = "Aucun armement à bord.", en = "No weapons aboard." },
  ["campaign.warehouse.not_there"] = {
    fr = "Posez-vous sur un autre terrain de la coalition pour décharger.",
    en = "Land at another airfield of the coalition to unload.",
  },
  ["campaign.warehouse.unloaded"] = { fr = "%d armes déchargées à %s.", en = "%d weapons unloaded at %s." },
  ["campaign.warehouse.cargo"] = { fr = "À bord : %d armes, chargées à %s.", en = "Aboard: %d weapons, loaded at %s." },
  ["menu.campaign.network"] = { fr = "Réseau d'approvisionnement", en = "Supply network" },
  ["menu.campaign.warehouse"] = { fr = "Entrepôt", en = "Warehouse" },
  ["menu.campaign.warehouse_load"] = { fr = "Charger de l'armement", en = "Load weapons" },
  ["menu.campaign.warehouse_unload"] = { fr = "Décharger l'armement", en = "Unload weapons" },
  ["menu.campaign.warehouse_cargo"] = { fr = "Armement à bord", en = "Cargo" },
  ["campaign.check.resources"] = {
    fr = "ressources : bleu sol %d (+%d/h), air %d (+%d/h), rouge sol %d (+%d/h), air %d (+%d/h) ; dépensé bleu %d, rouge %d",
    en = "resources: blue ground %d (+%d/h), air %d (+%d/h), red ground %d (+%d/h), air %d (+%d/h); spent blue %d, red %d",
  },
  ["campaign.check.resources_off"] = {
    fr = "ressources : non comptées (resources.enabled: false)",
    en = "resources: not counted (resources.enabled: false)",
  },
  ["campaign.check.network"] = {
    fr = "réseau : %d livraison(s) en route, %d commandée(s), %d arrivée(s), %d perdue(s) ; zones coupées : %s",
    en = "network: %d delivery(ies) on the way, %d ordered, %d arrived, %d lost; zones cut off: %s",
  },
  ["campaign.check.spawns"] = { fr = "spawns payants : %d débité(s), %d refusé(s)", en = "paid spawns: %d charged, %d refused" },
  ["campaign.check.demolition"] = {
    fr = "sapeurs : %d équipe(s), %d charge(s) explosée(s), %d bâtiment(s) détruit(s)",
    en = "sappers: %d team(s), %d charge(s) blown, %d building(s) destroyed",
  },
  ["campaign.check.warehouse"] = {
    fr = "entrepôts : %d restauré(s), %d chargement(s), %d déchargement(s)",
    en = "warehouses: %d restored, %d load(s), %d unload(s)",
  },
  ["campaign.check.raids"] = {
    fr = "bombardiers : %d raid(s), %d abattu(s) ; %d sortie(s) IA non payée(s)",
    en = "bombers: %d raid(s), %d shot down; %d AI sortie(s) not paid",
  },
  ["campaign.check.factories"] = {
    fr = "usines : %d, bâtiments debout %d sur %d, %d détruit(s)",
    en = "factories: %d, buildings standing %d of %d, %d destroyed",
  },
  ["campaign.check.territory"] = {
    fr = "territoire : dessiné %d fois, %d marque(s)",
    en = "territory: drawn %d time(s), %d mark(s)",
  },

  -- veafOpposition
  ["opposition.level"] = {
    fr = "Opposition aérienne dimensionnée pour %d avion(s) (%s)",
    en = "Air opposition sized for %d aircraft (%s)",
  },
  ["opposition.no_level"] = {
    fr = "Opposition aérienne : aucun niveau, chaque QRA répond aux avions dans sa zone",
    en = "Air opposition: no level, each QRA answers the aircraft in its zone",
  },
  ["opposition.no_aircraft"] = {
    fr = "Opposition aérienne : aucune chasse adverse (fixe)",
    en = "Air opposition: no enemy fighters (fixed)",
  },
  ["combatmission.no_aircraft"] = {
    fr = "Opposition aérienne fixée à 0 avion : aucune mission lancée en taille auto",
    en = "Air opposition fixed at 0 aircraft: no mission started at auto scale",
  },
  ["opposition.follow.players"] = { fr = "suit les joueurs connectés", en = "follows the players connected" },
  ["opposition.follow.airborne"] = { fr = "suit les joueurs en vol", en = "follows the players airborne" },
  ["opposition.follow.air_to_air"] = {
    fr = "suit les joueurs en vol armés air-air",
    en = "follows the players airborne armed for air-to-air",
  },
  ["opposition.follow.off"] = { fr = "fixe", en = "fixed" },
  ["opposition.usage"] = {
    fr = "_opposition <nombre> | air_to_air | players | airborne | off",
    en = "_opposition <number> | air_to_air | players | airborne | off",
  },
  ["menu.opposition.root"] = { fr = "Opposition", en = "Opposition" },
  ["menu.opposition.show"] = { fr = "Niveau actuel", en = "Current level" },
  ["menu.opposition.level"] = { fr = "Niveau", en = "Level" },
  ["menu.opposition.level_zero"] = { fr = "0 avion", en = "0 aircraft" },
  ["menu.opposition.level_entry"] = { fr = "%d joueur(s) en CAP", en = "%d player(s) on CAP" },
  ["menu.opposition.mode"] = { fr = "Mode", en = "Mode" },
  ["menu.combatmission.scale_auto"] = {
    fr = "Taille auto (niveau d'opposition)",
    en = "Auto scale (opposition level)",
  },
}

veaf.loggers.get(veafI18n.Id):info(veaf.loggers.get(veafI18n.Id):getVersionInfo())
