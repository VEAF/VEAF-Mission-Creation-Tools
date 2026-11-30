# FEAT-CHERRY-PORTABLE-KIT — Cherry Studio shipped preconfigured, with its data next to the executable

Status: 🚫 wontfix

Asked by David on 2026-11-27: someone who installs the kit should receive Cherry with the two VEAF assistants (missions, linked to the MCP; chatbot, knowledge base only) already configured. The current plan (FEAT-CHERRY-AI-SETUP) leaves one manual step: restoring the starting backup inside Cherry, then `ai-setup` fixes the server path.
The Cherry study read, in the code of tag `v2.2.3`, that a portable build keeps its data in `<exe folder>\data`. If that holds, a kit that ships Cherry portable with its data folder filled needs no restore and writes into no existing installation.
One ticket, a study. Nothing is built before its verdict.

Abandoned by David on 2026-11-29: the Cherry work is done with the starting backup (the two VEAF assistants, no MCP server in it) restored first, then `ai-setup --only cherry`. The study was never started; its idea of a portable Cherry with prefilled data was not checked on a real build.
