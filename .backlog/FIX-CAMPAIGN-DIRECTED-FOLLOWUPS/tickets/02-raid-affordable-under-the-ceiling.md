# 02 — A red raid can leave when its price plus the reserve reaches the air ceiling

Status: ⬜ ready

In the Israel campaign the raid's price plus the air reserve (280 points) equals the air stock ceiling, so the raid almost never leaves: the stock must sit exactly at the ceiling. Find whether the check is strict where it should not be, or whether the ceiling must leave room for the costliest sortie above the reserve (and say so in `campaign validate` as a warning). Measure with the simulator before and after.
Test: a side whose ceiling equals price + reserve can launch the raid when full.
