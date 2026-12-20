# 05 — The live map's lease interval

Status: ✅ done — website-2026#346 and VMCT#1542, deployed 2026-12-20
Type: fix
Repository: `VEAF/website-2026`

- The doc says the site renews the live lease every 20 s, the comment of `veafLive.lua:702` says 30 s. David, 2026-12-20: « je crois que c'est 30s ». Measure what the site sends to confirm, then align the wrong one (most likely the doc in VMCT).
