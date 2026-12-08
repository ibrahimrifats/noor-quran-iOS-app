# 0004: Server settings come from a static app-config.json

- Status: accepted
- Date: 2026-12-08

## Context
Audio hosts, data hosts, a forced update and feature switches can change
after a release. Waiting for store review to change a URL is too slow, and
a config server would be one more thing to run.

## Decision
- **The file:** the web serves `quran/app-config.json`
  (`learn-quran-with-ai/data/schemas/app-config.schema.json`).
- **Which copy the app uses:**
  - the bundled copy at the first launch
  - otherwise the last good download, refreshed at every start
  - an invalid or unknown-version file is logged and ignored
- **Feature switches:** a switch missing from the file means "on".

## Consequences
- The server can move the audio backup, ask for an update or turn a feature
  off with a one-file deploy.
- The app never depends on the file being reachable.
- Changes take up to a day to reach readers, because of the CDN cache.

## Alternatives considered
- **Firebase Remote Config:** a third-party SDK and tracking in a privacy-
  first app.
- **Hard-coded URLs:** every change needs a release.
