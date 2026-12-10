---
name: ios-swiftui-coding
description: Use before writing or changing any Swift or SwiftUI code in Noor's iOS app (screens, view models, components, services). Coding rules every agent follows: SwiftUI, MVVM + unidirectional data flow, ports, concurrency, navigation, theming, previews.
---

# iOS coding rules (Swift + SwiftUI)

Read this before you write Swift. It applies on top of `AGENTS.md`,
`INVARIANTS.md` and `docs/architecture.md`; where they are stricter, they win.

## UI

- **SwiftUI only.** UIKit only through `UIViewRepresentable` /
  `UIViewControllerRepresentable`, and only when SwiftUI has no API for it.
- **Sizes in points** (`CGFloat`). Text uses Dynamic Type styles (`.body`,
  `.headline`…) or the scaled fonts in `NoorDesign/QuranTypography.swift`;
  never a fixed font size that ignores Dynamic Type.
- **Spacing** through `VStack`/`HStack(spacing:)` and shared constants in
  `NoorDesign`, not per-screen magic numbers. If a constant you need is
  missing, add it to `NoorDesign` rather than inlining it.
- **Adaptive layout** with `horizontalSizeClass` / `verticalSizeClass`
  (iPhone, iPad, landscape). Leading/trailing, never left/right (RTL).
- **Small views.** Extract reusable `View` structs; keep `body` readable.
  Files stay at 200–600 lines.
- **`#Preview`** for every screen and component, fed with in-memory fakes,
  never live ports.

## Architecture: MVVM + unidirectional data flow + ports

- Views render state and send user intents; they hold no business logic.
- View models are `@MainActor @Observable final class`, expose one immutable
  `State` struct (or a few read-only properties), and change it only inside
  their own intent methods. Data flows down, events flow up.
- **Repository = port.** View models depend on protocols from
  `NoorData/Ports`, injected through the initializer and wired in
  `NoorQuran/App/AppContainer.swift`. Screens never touch `URLSession`,
  files or SwiftData directly (`AGENTS.md` Rule 1).
- Inside SwiftUI use `@State` for view-local state, `@Binding` to share it
  down, `@Environment` for app-wide values. No `ObservableObject` in new code.

## Data, networking, storage

- Networking: `URLSession` + `Codable`, only inside `NoorNetwork` / `NoorData`
  adapters, only for what `mobile-contract.md` lists.
- Persistence: SwiftData models in `NoorStorage` behind a port, with versioned,
  append-only schemas (`INVARIANTS.md` rule 11). Files go through `FileStore`.
- Lightweight preferences: `@AppStorage` / `UserDefaults`. Never secrets
  (Keychain for those).

## Lists

`List`, or `ScrollView` with `LazyVStack` / `LazyHStack` / `LazyVGrid` for
long or custom content. List models conform to `Identifiable` with a stable
id (never the array index).

## Concurrency (Swift 6 strict)

- `async`/`await`; start screen work in the `.task` modifier so it cancels
  with the view. Avoid bare `Task {}` in views.
- UI-updating types are `@MainActor`; values crossing actors are `Sendable`.
- No `DispatchQueue` in new code unless an Apple API requires it.

## Navigation

`NavigationStack` with `NavigationPath` and a `Hashable` route enum per
feature, `.navigationDestination(for:)` for each route. No
`NavigationView`, no string routes.

## Theming, assets, text

- Colors: tokens from `NoorDesign/NoorTheme.swift` only. Never a hex value or
  `Color(red:…)` in feature code; a new color is a new token there.
- Icons: SF Symbols.
- Text: `NoorQuran/Localizable.xcstrings` (String Catalog), see the
  `add-ui-language` skill. No hard-coded user-facing strings.

## Code quality

- Never force-unwrap (`!`), `try!` or `as!`. Use `guard let`, `if let`,
  `try?` with a fallback, or a thrown error the caller handles.
- Clear names; comments only for *why*.
- Tests with Swift Testing in `Packages/NoorKit/Tests/<Module>Tests`, against
  in-memory fakes of the ports.

## Checklist before you finish

1. No business logic in views, no direct I/O in `Feature*` modules.
2. No `!`, `try!`, hex colors or raw user-facing strings added.
3. `#Preview` present for new screens/components.
4. `make check` passes.
