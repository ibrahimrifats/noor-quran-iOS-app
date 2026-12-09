# Quran Fonts

Drop OFL-licensed `.ttf` / `.otf` Quran font files here (e.g., `AmiriQuran-Regular.ttf`,
`IndoPakNastaleeq.ttf`) alongside their OFL license files. `QuranTypography` registers
every `.ttf` and `.otf` file in this directory automatically at first use via
`CTFontManagerRegisterFontsForURL`, and falls back to iOS's built-in Arabic serif (`GeezaPro`)
when a font file is absent.
