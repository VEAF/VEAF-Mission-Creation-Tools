# 01 — Name both permissions in the no-thread message

Status: ✅ done (2026-12-07)
Type: fix (`services/support-bot/`)
Files: `veaf_support_bot/texts.py` (`ask.error.no_thread`, FR and EN), `tests/test_ask.py`, `README.md`, the `open_thread` docstring in `veaf_support_bot/discord_bot.py`

- The bot does not know which permission Discord refused, so the message no longer guesses: it names *Create Public Threads* and *Read Message History* (« Créer des fils publics » and « Lire l'historique des messages ») without claiming which one is missing.
- The service README lists *Read Message History* among the permissions to grant, with why: a thread is opened on the bot's own message, and without it Discord answers 403 *Missing Access* (code 50001).
- Test: `test_the_message_names_both_permissions_a_thread_on_a_message_needs` fails on the old text and passes on the new one.

Done when: the service suite, ruff and mypy pass, and the message names both permissions in both languages.
