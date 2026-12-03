# 01 — The Lua reader accepts an uppercase exponent

Status: 🔄 in-progress
Type: fix
Files: `src/python/veaf-tools/luadata/serializer/unserialize.py`, `test/python/mission_tools/test_luadata_scientific_notation.py`

The `INT` and `FLOAT` states of `_unserialize` accept `E` as well as `e`.
Tests: `3E-05`, `3e-05`, `1.5E+10`, `2E5` read as numbers; the next key after such a value is not swallowed; the same literal as a key; a tiny float written by the serializer reads back unchanged.
