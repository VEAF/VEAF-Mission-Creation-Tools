# 02 — The AWACS callsign matches its name in the radio plan

Status: ⬜ ready

In the Oronte campaign (`D:\dev\_VEAF\tmp\dynamic-syria`, template and deployed mission) the AWACS is « Magic » in the radio plan but its DCS callsign is `Overlord11`: it answers as « Overlord 1-1 ». The Israel session fixed its own copy by hand on 2026-12-21.
- Find where the mismatch comes from: the template only, or a VMCT default or generator (`src/defaults`, the support assets of `campaign_manager`). If VMCT writes or copies it, fix it there, with a test; if only the template, fix the Oronte template.
- Better still if cheap: `campaign validate` warns when a support aircraft's callsign does not match its radio plan name.
- Oronte is deployed on the Campagne server: changing its template changes nothing live until the next deployment; say so, do not redeploy.
