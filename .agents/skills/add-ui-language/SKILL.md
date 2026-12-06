---
name: add-ui-language
description: Use when adding a new interface language to Noor's iOS app, translating new UI text, or fixing a translation.
---

# Add or update an interface language

Interface text lives in NoorQuran/Localizable.xcstrings (String Catalog; Xcode extracts SwiftUI literals into it). English is the source of truth. The web app's `apps/web/src/i18n/messages/{code}.json` already has 56 languages: reuse its wording so the apps and web say the same thing.

## New text

1. Add the English string first. Never hard-code user-facing text in code.
2. Values go in placeholders (string interpolation in a `Text` literal, which becomes `%lld` / `%@` in the catalog).
3. Plurals use the platform's plural support (String Catalog "Vary by plural") with that language's CLDR categories.

## New language

1. Add the same String Catalog, one column per language with every key.
2. Layout uses leading/trailing, never left/right, so RTL works; check with the scheme's Right-to-Left pseudolanguage.
3. "Noor" stays untranslated. Use the terms speakers actually use for surah, ayah, juz and tafseer.

Translations drafted by AI need a native speaker's review; say so in the pull request.
