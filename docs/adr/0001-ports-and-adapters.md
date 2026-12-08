# 0001: Ports and adapters for all app data

- Status: accepted (amended by 0003: the code moved into modules, and the wiring point is now `AppContainer`)
- Date: 2026-12-06

## Context
The web app already separates screens from data sources with ports, adapters
and one composition root. The native app will get its data from bundled files
first, then the CDN, a local database and the Quran Lab SDK.

## Decision
Screens and view models depend only on small ports in `Data/Ports/`; adapters
in `Data/Adapters/` implement them; `Data/Services` wires them. Same port
names and contracts as the web app.

## Consequences
Sources can change without touching UI. Tests and previews use fakes. One more
indirection per feature, and `Services` must stay the only wiring point.

## Alternatives considered
- Repositories per screen: duplicated logic, harder to share contracts with web.
- A DI framework (Hilt / a Swift DI library) now: more setup than the app needs
  today; can back `Services` later without changing ports.
