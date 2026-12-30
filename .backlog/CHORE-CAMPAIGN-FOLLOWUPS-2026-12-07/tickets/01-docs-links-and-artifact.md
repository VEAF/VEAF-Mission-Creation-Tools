# 01 — After the release: documentation links and the public artifact

Status: ✅ done — VEAF/VEAF-Servers#63 merged 2026-12-13; the published pages were not looked at ([untested-in-production](../../../docs/agents/untested-in-production.md))

- `VEAF-Servers`, `docs/site/campagne.md`: switch the links from `/documentation/dev/` to `/documentation/latest/` (the comment in the file says so), then republish the pages: from `D:\dev\_VEAF\VEAF-Servers\tools`, `python -m veafservers publish-pages [--what-if]`.
- The public artifact « Campagne dynamique VEAF »: it still says that a zone cut off from every factory stays damaged, and that destroying the factory that feeds it leaves it so. The code says the network no longer repairs it, but the AI helicopter, paid from the side's shared stock, still can (PR #1421). Correct the text with `edit_version`, and add the intelligence announce the other side hears when a factory building is rebuilt.

Done when: the site links resolve under `/latest/`, and the artifact says what the documentation says.

## Where it stands (2026-12-13)

- **Links: done in a pull request, not deployed.** VMCT 6.43.0 is `latest` on the documentation site and carries the campaign pages.
  The five links of `campagne.md` now point to `/documentation/latest/`, all five answer 200, and the reminder comment is gone: [VEAF/VEAF-Servers#63](https://github.com/VEAF/VEAF-Servers/pull/63).
  Left to David: merge it, then `python -m veafservers publish-pages` from `VEAF-Servers\tools` (a deployment, not done by the session).
- **Artifact: published on 2026-12-13, on David's go** (version `1797193558-e1fa`).
  Two edits, both copied from `doc/mission-maker/persistent-campaign/supply.md`:
  1. In « Les convois de ravitaillement », the line on a zone no factory reaches ends with « elle reste abîmée tant que personne ne la ravitaille ».
     It becomes: aucun convoi ne part pour elle; the AI resupply helicopter can still repair it, paid from the side's shared stock while that stock covers its price; destroying the factory is not enough, the helicopter must be shot down too, or the stock emptied.
  2. After the note « Pour les joueurs : détruire un bâtiment d'usine… », a paragraph on the intelligence announce: « Al-Safira : un bâtiment d'usine est reconstruit (2 sur 3 debout). », heard by the other side when the helicopter lands; a garrison put back in shape does not trigger it.
