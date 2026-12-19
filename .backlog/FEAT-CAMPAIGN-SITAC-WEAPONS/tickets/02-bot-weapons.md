# 02 — The bot carries the weapons in the live table and the impacts to the game master

Status: 🔄 in-progress

The live route passes the `weapons` list through to the game master, as the positions already are.
The `impacts` of the `sitac` block are kept in the `full` view only: the public and advanced whitelists leave them out.

Done when: the plugin's tests cover `weapons` in the live answer and `impacts` present in `full`, absent in `public` and `advanced`.
