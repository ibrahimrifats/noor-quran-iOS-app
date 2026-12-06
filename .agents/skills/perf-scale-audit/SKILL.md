---
name: perf-scale-audit
description: Use when auditing or improving Noor's iOS app speed, startup, frame rate, memory, app size or offline behaviour, or before a release.
---

# Performance audit

Measure first, then fix, and report before and after numbers. Don't edit during the audit. Write the plan as an OpenSpec change and wait for approval.

## Targets

launch < 1 s on the oldest supported iPhone (Instruments: App Launch), no hitches in the reader (Instruments: Hitches, SwiftUI), app size, memory.

## Checklist

1. **Main thread.** No file, JSON, database or network work on it. Al-Baqarah (286 ayat) must scroll smoothly: lazy lists with stable keys.
2. **Startup.** Nothing heavy at launch: the AI model loads only when the reader opens recitation practice.
3. **Data.** One translation file per surah, downloaded once and cached on the device. No server call on the reading path.
4. **Size.** Shrink/strip release builds; don't bundle all 77 translations.
5. **Memory.** Release audio players and the AI model when leaving their screens.
6. **Offline.** Works in airplane mode after the first download; updates keep the reader's downloads.
