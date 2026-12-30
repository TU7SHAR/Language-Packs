# Translating the app

English is built into the Photo Resizer Compressor app. Every other language is a language pack the app downloads only when someone chooses it (Settings → Language). This repository holds the packs and their sources.

| File | What it is |
| --- | --- |
| `source-en.json` | Every English message, by key. Generated from the app's `lib/l10n/app_en.arb`; don't edit it here. |
| `placeholders.json` | The placeholders each message must keep. Generated with `source-en.json`. |
| `languages.json` | The languages offered, with English and native names, and `"reviewed": true` once a fluent speaker has checked one. |
| `src/<code>.json` | One language's translations: the same keys, translated values. Edit these. |
| `packs/` | The built packs the app downloads, and `index.json`. Built by the app's maintainers; never edit by hand. |

## Rules for a translation

1. **Same keys.** `src/<code>.json` has exactly the keys of `source-en.json`, no more and no fewer. Values are the translations.
2. **Placeholders stay exactly as they are.** `{size}`, `{count}`, `{name}` and every other `{word}` must appear unchanged; you may move them within the sentence.
3. **Plurals and choices keep their structure.** In `{count, plural, =1{1 photo} other{{count} photos}}`, keep `{count, plural,` and the branch labels (`=1`, `other`), and translate only the text inside each branch. You may add the plural categories your language uses (`zero`, `one`, `two`, `few`, `many`), but `other` must always stay. `select` messages work the same way.
4. **Don't translate these:** the app name "Photo Resizer Compressor", "Pro", "Google", "Google Play", "AdMob", "GitHub", "Android", file formats (JPG, JPEG, PNG, WebP, HEIC, HEIF, AVIF, PDF), units (KB, MB, B, px, dpi, mm, in, MP), "AES-256", "EXIF", "XMP", and the names of exams, bodies and documents (NEET, JEE, CUET, GATE, CTET, UPSC, IBPS, SSC, PAN, OCI, India Post, Protean, NTA). Keep numbers and sizes as written.
5. **Plain, short, friendly.** Buttons and tabs stay short. Use the words the phone's own settings use in your language (for "Settings", "Share", "Save", "Cancel"), and the same word for the same thing everywhere. When a message names a screen or button ("Settings → Ad privacy choices"), use the same translation that screen or button has.
6. **Meaning first.** These texts tell people what size and format a government or exam form accepts. Never change a number, a limit, "at most", "at least", or a warning. If a sentence can't be translated well, translate it literally rather than leave it out.
7. **No apostrophe tricks.** Write apostrophes and quotes as normal characters; there is no escaping. Write `\n` only where the English has it.

## Checking a translation

```powershell
.\check_translation.ps1 -Code ta
```

It merges `src/<code>.part*.json` into `src/<code>.json` if parts exist, then checks that the keys match, no value is empty, braces balance, and each message keeps the placeholders in `placeholders.json`. Fix everything it reports. When the maintainers build the packs, each message is checked again with the app's own message code; a message that still fails is left out of the pack, and the app shows it in English.

## Status

All translations were made with a translation tool, including the Hindi one, and are marked as not yet reviewed; the app shows that note on the Language screen. To mark a language as reviewed, a fluent speaker reads the whole of `src/<code>.json` in the app, fixes it, and adds `"reviewed": true` to that language's entry in `languages.json`.

## Building and publishing (maintainers)

The app's repository has this one as the git submodule `language-packs/`. There:

```powershell
dart run tool/build_language_packs.dart
```

It parses every translated message with the app's message code and formats it with sample values. A message that fails, or uses other placeholders than the English one, is left out of the pack. A language with less than 90% of the messages is not offered. The tool writes `packs/<code>-<first 8 hex digits of the SHA-256>.json`, `packs/index.json`, `source-en.json` and `placeholders.json` here, and the catalogue built into the app, which pins each file's name, size and SHA-256. `--check` changes nothing and fails if anything differs from the sources; the app's CI runs it.

Publish in this order: commit and push this repository, so the new packs are online, then the app change that pins them.

The app downloads packs from `https://tu7shar.github.io/Language-Packs/packs/` (GitHub Pages of this repository), or from the address given at build time with `--dart-define=LANGUAGE_PACK_BASE=<https URL ending in />`.

Never delete or change a file in `packs/`. Each app version asks for exactly the files its own catalogue names and refuses any other bytes, so a missing file leaves that version's users in English. A changed translation gets a new file name, and the old file stays. `scripts/check_repo.py` fails any push or pull request that changes or deletes a published pack.
