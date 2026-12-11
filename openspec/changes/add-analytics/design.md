## Context

- No analytics in the app before this change. The only logging is `NoorLog`
  (`os.Logger`, no personal data).
- Ports are wired in `AppContainer`; features get them through initializers;
  `make graph` keeps features off NoorNetwork/NoorStorage.
- Navigation lives in `RootView`, so every "open the reader" already passes
  through it. That is where `surah_open` learns its source.

## Decisions

### 1. A typed event, not `log(name:params:)`
`AnalyticsEvent` is an enum, one case per catalog row, and `name` and
`parameters` are computed in one file. A call site cannot misspell an event,
invent one, or attach a string the catalog does not list. The cost is one enum
case and one test sample per new event, which is the review we want anyway.

### 2. The port is synchronous and never fails
`log(_:)` returns at once. Analytics must never slow or break reading, and a
lost event is acceptable. Being synchronous keeps call sites one line long in
`@MainActor` models with no `Task {}`. The Firebase calls are thread-safe.

### 3. Start after the first frame, buffer before
`FirebaseApp.configure` costs tens of milliseconds, so it runs from the app's
first `.task`. Events logged earlier (the first `screen_view`) wait in a
50-entry buffer, under an `NSLock`. `start()` sets `started`, applies the
saved switch to Firebase and takes the buffer all under the lock, so a
concurrent "off" can never be lost.

### 4. Settings diffs are logged where the change is made
`ReaderViewModel.updateSettings` reads the settings before and after, and
logs what changed. Observing the settings stream instead would log one change
once per live reader model (the reader, Verse Flow, Profile's reading-text
sheet).

### 5. A take ends once
`PracticeController` keeps the open take (surah, mode, start time).
`.ended` or `.failed` close it; `reset()` while open closes it as
`cancelled`; a closed take is never reported again.

## Complexity

Every event is O(number of parameters) (at most 6) to build, plus one lock.
The buffer is bounded (50). Nothing scales with surah length or history.
