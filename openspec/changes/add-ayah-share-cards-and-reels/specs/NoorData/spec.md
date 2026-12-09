## ADDED Requirements

### Requirement: 10 bundled looks, the rest from the web
`CardLookCatalog` SHALL return the 10 looks bundled in the app (Noor 01–10)
first, followed by every other look published by the web in
`cards/looks.json`, read through `QuranDataFiles` (downloads, fresh cache,
data hosts with ETag, stale cache). It SHALL return only the bundled 10 when
no server copy can be read or decoded, and SHALL never throw to the caller.

#### Scenario: Remote looks
- **WHEN** `looks.json` is reachable, valid and lists 70 looks
- **THEN** the catalog returns the 10 bundled looks, then the 60 others in the file's order, with no duplicate id

#### Scenario: Broken or missing file
- **WHEN** `looks.json` is missing everywhere or fails to decode
- **THEN** the catalog returns the 10 bundled looks

#### Scenario: Bundled look never needs the network
- **WHEN** the phone has never been online and the reader picks a bundled look
- **THEN** the look renders with its bundled background image

#### Scenario: One bad look
- **WHEN** one look in the file has an invalid colour
- **THEN** that look is dropped and the others are returned

### Requirement: Look background images are cached data
A look's background image SHALL be fetched by its data path through
`QuranDataFiles` and cached on the device, so it is fetched once.

#### Scenario: Second use is offline
- **WHEN** a look's background was fetched once and the phone goes offline
- **THEN** the same look still renders with its background

### Requirement: Ayah audio files for export
`AyahAudioFiles` SHALL return a local file URL with the MP3 of an ayah, trying
`app-config.json` `audio.sources` in order (`AyahAudioURLs`), and caching the
file in the cache area. It SHALL throw `DataUnavailable` when no source works
and no cached copy exists.

#### Scenario: Failover
- **WHEN** the first source fails for 2:255
- **THEN** the second source's `002255.mp3` is downloaded, cached and returned

#### Scenario: Cached
- **WHEN** 2:255 was downloaded before
- **THEN** the cached file is returned without a network request
