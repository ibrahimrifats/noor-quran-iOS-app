## ADDED Requirements

### Requirement: Share ayah sheet opens from the Verse Flow
The Verse Flow's share button SHALL open a Share ayah sheet for the ayah on
screen, with a live preview, an Image / Reel switch, a size choice (1:1, 4:5,
9:16), a look picker, an Arabic / Arabic + translation choice, a Share button
and a Share text action.

#### Scenario: Open from the action rail
- **WHEN** the reader taps share on ayah 94:5 in the Verse Flow
- **THEN** the Share ayah sheet opens with 94:5 previewed in Image mode at the last-used size and look

#### Scenario: Quick text share is kept
- **WHEN** the reader taps Share text in the sheet
- **THEN** the system share sheet opens with the Arabic, the translation, the reference and the translation credit, as before

### Requirement: Sharing uses the system share sheet only
The app SHALL hand the exported file to the iOS system share sheet and SHALL
NOT integrate per-app SDKs or URL schemes.

#### Scenario: Share an image
- **WHEN** the reader taps Share in Image mode
- **THEN** a PNG named `noor-<surah>-<ayah>-<look>.png` is offered in the system share sheet

#### Scenario: Share a reel
- **WHEN** the reader taps Share in Reel mode and the export finishes
- **THEN** an MP4 named `noor-<surah>-<first>-<last>-<look>.mp4` is offered in the system share sheet

### Requirement: Exact Quran text and credits
Cards and reels SHALL draw the Arabic and translation strings exactly as the
reader shows them, and SHALL include the reference, the translation credit
and, on reels, the reciter's name.

#### Scenario: Credits on the card
- **WHEN** an image is exported with a translation
- **THEN** the image shows the surah name, the `surah:ayah` reference and the translation credit

#### Scenario: Arabic only
- **WHEN** the reader chooses Arabic only
- **THEN** no translation and no translation credit are drawn

### Requirement: Reels carry the recitation and need internet for it
A reel SHALL include the recitation audio of every ayah in it. When the audio
cannot be obtained, the app SHALL NOT export a silent reel; it SHALL explain
that a reel needs internet and offer a retry. Image sharing SHALL keep working.

#### Scenario: Offline without cached audio
- **WHEN** the reader taps Share in Reel mode with no network and no cached audio
- **THEN** the sheet shows the needs-internet message with a retry and does not export

#### Scenario: Reveal follows the recitation
- **WHEN** audio is loaded for a scene
- **THEN** the scene lasts the audio's length plus the fade-out, and words appear in reading order in step with it

### Requirement: Export is fast, cancellable and off the main thread
Image and reel export SHALL run off the main thread, report progress for
reels, and stop at once when the reader cancels or closes the sheet.

#### Scenario: Cancel a reel
- **WHEN** the reader closes the sheet during a reel export
- **THEN** encoding stops, the partial file is deleted and no share sheet opens

#### Scenario: Performance budget
- **WHEN** a 10 s 9:16 reel is exported on an iPhone 12-class phone with its audio cached
- **THEN** encoding takes at most 4 s and peak extra memory is at most 120 MB

### Requirement: Timing matches the web
The reel timeline SHALL use the web's `animated-timing.ts` rules: scene length
`clamp((1400 + letters·120 + words·170) · pace, 2600, 9000)` ms rounded to
100 ms without audio, the audio-driven length with audio, a 450 ms scene
fade-out, word-by-word reveal and the translation fade-in, at most 10 scenes.

#### Scenario: Same numbers as the web
- **WHEN** the Swift timeline is built from the web's test inputs
- **THEN** every scene start, length and Arabic end equals the web's output
