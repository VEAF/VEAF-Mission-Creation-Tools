# 01 — A renamed root menu keeps its rank

Status: ✅ done

`addRootMenu` takes the module's own key as `rankKey`, beside the title, which a mission may have replaced. Every module whose name can be changed passes it; the wiring test checks that each one does.

## Done when

- A menu renamed "Zones de combat" renders before the weather menu and the unlisted ones (test on the rendered order, failing before the change).
