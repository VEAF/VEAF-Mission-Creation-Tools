# 02 — The AWACS callsign matches its name in the radio plan

Status: ✅ done

In the Oronte campaign (`D:\dev\_VEAF\tmp\dynamic-syria`, template and deployed mission) the AWACS is « Magic » in the radio plan but its DCS callsign is `Overlord11`: it answers as « Overlord 1-1 ». The Israel session fixed its own copy by hand on 2026-12-21.
- Find where the mismatch comes from: the template only, or a VMCT default or generator (`src/defaults`, the support assets of `campaign_manager`). If VMCT writes or copies it, fix it there, with a test; if only the template, fix the Oronte template.
- Better still if cheap: `campaign validate` warns when a support aircraft's callsign does not match its radio plan name.
- Oronte is deployed on the Campagne server: changing its template changes nothing live until the next deployment; say so, do not redeploy.

Done: VMCT wrote it. The Oronte AWACS was placed by the MCP action `add_air_group`, whose `assign_identities` read the callsign family from the group name's first word only: « AWACS Magic » took the first free AWACS family, Overlord. It now reads the first word of the name that is a family of the task. `campaign validate` warns when a support group's callsign is not the family its name says; on the Oronte campaign it names « AWACS Magic » / `Overlord11`, on the hand-fixed Israel campaign nothing. The Oronte template itself is not changed: it is live, David decides when.
