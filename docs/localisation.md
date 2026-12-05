# Localisation

| Item | Detail |
|---|---|
| Languages | Gujarati (`gu`, default), English (`en`) |
| Mechanism | `gen-l10n` with ARB files in `lib/l10n/`; generated code in `lib/l10n/gen/` (excluded from analysis) |
| Generator | `/home/claude/tools/gen_arb.py` produced the initial ARBs |
| Switching | Settings sheet; `localeProvider` persisted in `SharedPreferences` |
| Cupertino | `_CupertinoFallback` returns default Cupertino strings because no `gu` Cupertino localisation exists |

Gujarati copy was machine-drafted and has not been reviewed by a native speaker. Treat all Gujarati strings and facts as needing proofreading.
