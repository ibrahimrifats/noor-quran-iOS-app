# 0003: Modules as targets of one local Swift package, with manual dependency injection

- Status: accepted
- Date: 2026-12-08

## Context
Every web feature will come to this app over the years, and many
contributors (and AI agents) will touch it. One app target lets any file use
any other, so boundaries erode. A hand-edited Xcode project with many
targets also produces painful merge conflicts.

## Decision
- **Code lives in `Packages/NoorKit`**, a local Swift package:
  - core targets (`NoorModel`, `NoorNetwork`, `NoorStorage`, `NoorData`,
    `NoorAudio`, `NoorRecitation`, `NoorI18n`, `NoorDesign`)
  - one `Feature<Name>` target per screen or flow
  - `Package.swift` is the dependency map
- **The app target** is a thin shell: `AppContainer`, `RootView` and
  configuration.
- **The project file** uses synchronized folders.
- **Enforced direction:** `scripts/check-module-graph.sh` (`make graph`)
  allows features → ports only.
- **Dependency injection** is manual, through `AppContainer`, with no
  framework.

## Consequences
- The compiler enforces boundaries, because a target can only import what
  it declares.
- Package tests run without the app.
- A new module is a few lines of `Package.swift`, not a project-file edit.
- "Where does this come from?" is answered by one readable file.
- Cost: a little wiring by hand per feature.

## Alternatives considered
- **One app target:** simplest today, but the boundaries can't be enforced.
- **XcodeGen or Tuist:** solves project merge conflicts, but synchronized
  folders already do that for the one app target, without another tool.
- **A DI framework:** less wiring, but more magic and harder debugging for
  new contributors.
