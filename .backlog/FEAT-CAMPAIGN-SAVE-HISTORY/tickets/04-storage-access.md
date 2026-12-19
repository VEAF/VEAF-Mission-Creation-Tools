# 04 — Storage Box access, outside git

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. Create `cdn/campaign-saves/` on the Storage Box share, outside `cdn/public`; check it is not served by `cdn.veaf.org` nor `mods.veaf.org`.
2. On `dcs.veaf.org`: give the bot write access to that folder over SMB, with a credential kept out of every repository (Windows credential store or the bot's untracked config).
3. On docker2: a read-only volume on the same subpath for the website backend.
4. Write in VEAF-Servers where the credential lives and how to rotate it (not the credential itself).

## Done when

- The bot user writes and deletes a test file there; the website container reads it; `https://cdn.veaf.org/campaign-saves/` and the file URL answer 404.
