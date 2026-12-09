## ADDED Requirements

### Requirement: The app's languages
The app SHALL offer exactly English, Arabic, Turkish, Spanish, Japanese,
Indonesian and Chinese (Simplified), each named in its own language, in
onboarding and in Profile. With no saved choice it SHALL use the first of the
device's preferred languages that is one of them, otherwise English. Tapping
a language in onboarding SHALL re-render the flow in that language at once.

#### Scenario: Device in Arabic
- **WHEN** the device language is Arabic and onboarding starts
- **THEN** Arabic is preselected and every onboarding screen is shown right to left in Arabic

#### Scenario: Device in an unsupported language
- **WHEN** the device language is German
- **THEN** English is preselected

### Requirement: Nothing applied until the end
Answers SHALL be kept in memory and written to the stores only when the reader
leaves "You're all set". The language choice and a completed sign-in are the
only exceptions. Onboarding SHALL be marked complete only after every answer
is saved.

#### Scenario: App killed at step 8
- **WHEN** the reader quits the app on the daily goal step
- **THEN** no daily goal, reminder or profile was saved and onboarding shows again

### Requirement: Arabic level sets reading defaults
Choosing "I'm just starting" or "I read slowly" SHALL turn word-by-word
meanings and transliteration on in the reading-style step. The other two
levels SHALL turn them off. A switch the reader flipped SHALL not be changed
by a later level choice.

#### Scenario: Beginner
- **WHEN** the reader picks "I'm just starting" and finishes without changing step 7
- **THEN** the reader opens with word-by-word meanings and transliteration shown

### Requirement: Permissions follow the feature
The notification permission SHALL be requested only from the Notifications
step after the reader taps Allow, and that step SHALL appear only when the
daily reminder or the Verse of the Day is on and iOS has not been asked yet.
"Not now", or a denied prompt, SHALL turn both off. The microphone permission
SHALL NOT be requested in onboarding; it stays at the first take.

#### Scenario: No notifications chosen
- **WHEN** both the reminder and the Verse of the Day are off on step 8
- **THEN** the Notifications step is skipped and no permission prompt appears

### Requirement: Quran text from the data
The reading-style preview SHALL use the ayah text read from the data files.
Notifications SHALL name an ayah (surah name and reference) and SHALL NOT
contain Quran text.

#### Scenario: Offline first launch
- **WHEN** the phone has never been online
- **THEN** the 1:1 preview shows the bundled Uthmani text and translation

### Requirement: The AI model downloads only when the reader practises
Onboarding SHALL NOT download the AI model, and the app SHALL NOT download it
at launch. The first take SHALL download it, with the water-fill bar and a
percentage that never moves backwards and reaches 100 only when the download
is complete.

#### Scenario: First practice
- **WHEN** the reader starts their first take and the model is not on the device
- **THEN** blue water fills the mic dock while the download runs, then listening begins

### Requirement: Every optional step can be skipped
About you, Notifications and Sync SHALL each offer a way forward that needs no
data, no permission and no account.

#### Scenario: Minimal path
- **WHEN** the reader taps only Continue, Skip, Not now and Continue without an account
- **THEN** onboarding finishes offline with no prompt, no download and no sign-in
