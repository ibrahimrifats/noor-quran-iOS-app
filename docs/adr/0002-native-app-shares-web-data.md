# 0002: The native app reads the web app's static Quran JSON

- Status: accepted
- Date: 2026-12-06

## Context
The web app serves Quran text and 77 translations as per-surah static JSON
from a CDN. A second data pipeline for mobile would drift and double the work.

## Decision
The app reads the same JSON (bundled for first launch, then downloaded from
the CDN and kept on the device). Format changes happen in the web repo first.

## Consequences
One source of truth and verified attribution. The app depends on the web
data format, so adapters must tolerate missing optional fields.

## Alternatives considered
- A mobile-only API: server cost and a second copy of the data.
- Bundling everything: a large install for readers who need one translation.
