# Language packs for Photo Resizer Compressor

English is built into the Photo Resizer Compressor Android app. Each of the other 78 languages is a pack in this repository: the app downloads a pack only when someone chooses that language, and then uses it offline. A pack is 26–68 KB of text.

## Download address

The app downloads `https://tu7shar.github.io/Language-Packs/packs/<file>`, where `<file>` is a name such as `ta-838a7097.json`. The 8 hexadecimal digits are the start of the file's SHA-256. The app has each file's exact size and full SHA-256 built in, and keeps a download only when both match, so the host only has to serve the files unchanged. Nothing is sent with a download: no account, identifier or setting.

## Rules

- A file in `packs/` never changes and is never deleted. Each app version downloads exactly the files its own catalogue names, so a missing or changed file would leave that version's users in English. A changed translation gets a new file name, and the old file stays.
- `packs/index.json` lists every language's current pack and every pack ever published.
- `scripts/check_repo.py` runs on every push and pull request. It checks every pack's name against its SHA-256, the index, the translation sources, and that no published pack changed or disappeared.

## Files

| Path | What it is |
| --- | --- |
| `packs/` | The published packs, and `index.json` |
| `src/<code>.json` | One language's translations, which translators edit |
| `source-en.json` | Every English message, by key. Generated from the app; don't edit |
| `placeholders.json` | The placeholders each message must keep. Generated from the app |
| `languages.json` | The languages, with English and native names |
| `TRANSLATING.md` | Rules for translators and reviewers, and how packs are built |
| `check_translation.ps1` | Checks one translation (Windows PowerShell 5.1) |

## Status

All 78 translations were made with a translation tool and haven't been read by fluent speakers yet; the app says so on its Language screen. How a reviewer checks and corrects a language is in `TRANSLATING.md`.

The app's maintainers build the packs with the app's own build tool, which checks every translated message with the same code the app formats it with. The app's source code is not in this repository.
