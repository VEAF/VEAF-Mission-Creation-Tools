# FEAT-SITAC-ATC-OWN-SIDE — the controller's view shows the selected side's airfields and airspaces only

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

David, 2026-12-14: « la vue contrôle (ATC) ne doit montrer les aéroports et zones de contrôle (CTR, etc.) que pour le camp sélectionné (bleu, dans mon cas) ».

The SITAC's « Aérodromes » layer (FEAT-SITAC-AIRFIELD-DIAGRAMS) and « Espaces aériens » layer (FEAT-SITAC-AIRSPACES) draw every airfield and every airspace of the theatre, whoever holds them.
A controller works for one side: the enemy's fields and their control zones are noise on his scope.

One ticket: [01](tickets/01-own-side-filter.md).
