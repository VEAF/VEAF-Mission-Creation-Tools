# 04 — The Tacview retention is not written in the page

Status: ✅ done — website-2026#346 and VMCT#1542, deployed 2026-12-20
Type: fix
Repository: `VEAF/website-2026`

- The 14 days of Tacview retention are hard-coded in the site (`ReplaysView.vue:129`) while they are a bot setting. Read it from the setting, or drop the figure.
