# Difficulty

One central definition (`DifficultyL10n`, `GameArgs.difficulty`) drives every game.

| Level | Jigsaw preset |
|---|---|
| Beginner | 6 |
| Easy | 9 |
| Medium | 16 |
| Advanced | 25 |
| Expert | 40 |

Supported piece counts: 4, 6, 9, 12, 16, 20, 25, 30, 36, 40, 48 (setup drawer, games with `hasPieceCounts`).

Other games map difficulty to item counts, snap tolerance, outline alpha (Build the Animal), guide levels (Tangram), and distractors. Hints are limited to 3 at Expert. Tests: `test/core/difficulty_test.dart`.
