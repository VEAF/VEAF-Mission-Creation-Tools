# 01 — Choose the families, then build the first wave

Status: 🔄 in-progress
Type: feature
Files: `src/python/veaf-tools/veaf_mission_mcp/prompts.py`, `test/python/veaf_mission_mcp/`, `doc/developer/mission-editing-mcp.md` and `.en.md`, the page `AI_ASSISTANT_INSTALL` if it lists the prompts

Read `EDIT-FAMILIES.md` and settle with David which families to build first (the recommendation is QRA, combat zone, JTAC, ground group, tanker) and whether "move a group" is in or out. Then add one prompt per chosen family on the model of the four mission-type prompts: typed arguments with French descriptions, a short message that tells the model which actions to call, nothing copied from the guide.
Keep every action a prompt names in the action catalogue of both profiles (the existing test does it); the QRA delay counts from the first intrusion. Mind the compact budget: prompts are not part of the reference chain, but the guide and catalogue answers must stay under their caps.
Tests: `prompts/list` and `prompts/get` with arguments absent and present, through the SDK client, like the phase 1 tests.
