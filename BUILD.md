# Build and maintain Lingua 2.0

## Native application

Tested on Apple silicon, macOS 15.7.9, Apple Swift 6.1.2 and the Command Line Tools. The executable built on this platform is arm64 with a macOS 15.0 deployment target. SwiftUI, AppKit, Foundation, UniformTypeIdentifiers and CryptoKit come from macOS. The speech player uses /usr/bin/say. Studying and rebuilding the checked-in course require no external package manager, network connection or full Xcode installation.

Run these commands in Terminal from inside the repository root. Quit the app first. Use a working copy if you want to retain a previous local build. The build replaces only the adjacent Lingua.app on success.

~~~sh
cd Source
zsh build.sh
codesign --verify --deep --strict --verbose=2 ../Lingua.app
../Lingua.app/Contents/MacOS/Lingua --self-test
~~~

The build stages an app in a temporary directory. It copies Info.plist, the icon and the complete Data tree, compiles the six Swift sources, applies a local ad hoc signature, verifies it and runs the built-in checks before installation. It does not contact Apple for notarization. Icon.swift is a design source for the included .icns, outside the application build. For local iteration an absolute LINGUA_BUILD_CACHE directory can be specified. Leave it unset for a clean build.

## Isolated testing

The self-test exits before choosing a user profile. It creates a disposable directory under the temporary directory. To test the live interface separately, run from Source with the application closed. The last path component must begin with LinguaQA-.

~~~sh
testroot=$(mktemp -d "${TMPDIR:-/tmp}/LinguaQA-XXXXXXXX")
open -n ../Lingua.app --args --qa-root "$testroot"
~~~

Quit and repeat the open command with the same variable to check restart. For missing-voice testing use a different disposable directory and the following command.

~~~sh
fallback=$(mktemp -d "${TMPDIR:-/tmp}/LinguaQA-XXXXXXXX")
open -n --env LINGUA_TEST_VOICE=MissingVoice ../Lingua.app --args --qa-root "$fallback"
~~~

The voice override is only recognized in QA mode. A normal run uses the personal save. Avoid running two copies against the same profile.

## Source layout

| File | Responsibility |
|---|---|
| Core.swift | Course schema, indexes, source checks, sounds, currency and resource validation |
| History.swift | Plans, scheduling, grades, practice days, migration and atomic saves |
| Main.swift | Startup, speech cancellation, navigation, backups and exports |
| Pages.swift | Today, Course, Sentence Builder, Conversations, Word Bank, Progress and Settings |
| Session.swift | Prompts, choices, tiles, reveal rules and rating controls |
| Checks.swift | Isolated regression and content assertions |
| Data | Complete runtime JSON and UTF-8 source tables |
| Author | Editable teaching materials, extraction, generation and independent checks |

## Curriculum editing

All commands below run from Source. The standard-library audit runs with Python 3.11 and needs no third-party module.

~~~sh
python3 Author/audit.py --sample
python3 Author/coursemap.py
~~~

To regenerate the teaching files in a separate working copy, use Python 3.11 with pypinyin 0.56.0 installed in an isolated environment. This is optional. Keep the pinned source tables and original deck order. The generators overwrite generated JSON. Edit the input files first.

~~~sh
python3 Author/generate.py
python3 Author/course.py
python3 Author/audit.py
python3 Author/coursemap.py
zsh build.sh
~~~

- Author/readings.tsv contains one simplified form, teaching reading and English part of speech per syllabus entry. Author/order.py orders numbered HSK entries, additional ranked spellings and remaining original spellings. Author/rows has one gloss, Mandarin example and translation per sense in that order. Non-HSK rows begin with the part-of-speech code mapped in generate.py. That generator also contains context pronunciations, counters and usage notes.
- Author/units and tips contain the first two levels. Author/topics defines the Level 3 sets. Author/bridges contains the matching Level 3, subtitle and business exercises in lesson order. Its generator checks target participation. Author/rules, workshops and extra hold the independent drills. The first field of rules and workshops is a family number. The first field of extra is a teaching level.
- Original dialogue material is in talks.txt. Author/scenes extends it. Branches are in course.py. Author/stories gives each checkpoint a unique text and puts the correct choice first in the file. The app shuffles choices at presentation.
- Data/syllabus.tsv uses pipes between printed page, level, English topic and space-separated drill IDs. Author/taskmap maps task numbers in order to scene titles. Regenerate COURSE-MAP.md when either changes.
- Do not change a released identifier to make a copy edit. The generator derives identifiers from row numbers, forms, titles, response text and lesson opening items. If renaming a source label, preserve its old generated ID explicitly or add a migration. Keep the original ten scene positions and turn order for 1.0 imports.
- Source extraction is separate and optional. See [SOURCES.md](SOURCES.md). No generator or source download runs at launch.

## Review rules

The record key consists of activity, sense or activity ID, and an optional dialogue-turn ID. Each scheduled presentation gets a new attempt UUID. The current step must match that UUID to grade. Double clicks are also throttled. A reveal records exposure only. A word’s first rated mode uses one new-word slot for the local day, shared across the other modes and batches.

| Rating | Next review |
|---|---|
| Missed | Stage 0, due after 60 seconds |
| With help | Drop one stage with a minimum of 1, due in one calendar day |
| Recalled | Advance one stage up to 8 |
| Easy | Advance two stages up to 8 |

Stages 1–8 use 1, 3, 7, 14, 30, 60, 120 and 240 calendar days from the current attempt. A repeated unaided success on the same local day while still ahead of schedule does not advance the stage again. A miss always reschedules. Due items are ordered by time and then by key. Short plans include up to ten due prompts and one new group. Long plans include up to 36 due prompts and two new groups. Both can add a sound lesson, transformations, listening, speaking and dialogue. Plan length is a workload estimate. A missed item becomes eligible on the next review check after its due time.

- **Introduced** counts distinct word senses revealed or rated in practice. Dictionary browsing earns no credit.
- **Tried** counts distinct graded prompts per activity. A word set is complete when every sense has been tried in at least one mode. An attempted word may still need extensive review.
- **Prompted** counts With help ratings. **Unaided** counts Recalled or Easy. **Delayed** is the subset of unaided attempts on due prompts at least 24 hours after the preceding attempt.
- **Due** means the scheduled timestamp has arrived. **Retained** requires stage 3 or above, a delayed success and a latest unaided grade in at least one word mode. **Difficult** means a latest miss or at least two misses in a word mode.
- **Completed conversation** means each main turn has a positive rating when completion is recorded. The extra turn is optional. A passed checkpoint requires a complete run with every grade at Recalled or Easy. Completion and pass marks remain as a record of achievement.
- A multiple-choice reading hint or viewing a model before attempting can restrict the grade to With help. An incorrect closed choice allows Missed. For open answers and unrecognized orders, the learner compares models and chooses the grade. No automatic pronunciation or free-form language judgment is made.

## Local storage and recovery

A normal run uses ~/Library/Application Support/LinguaMandarin/. Study.json is the original. On first migration the app writes Backups/Legacy-<SHA256>.json and checks the bytes before decoding. Foundation's default Codable Date representation counts seconds since 2001-01-01 UTC. Numeric deck, mode, scene and turn selections use the original order. The first ten scene titles map to stable IDs. The old file did not store an in-flight word queue. Lingua reconstructs the former selection with up to 15 due and five unseen items. The saved dialogue turn is restored separately.

A mode-Hanzi record maps to one original reading. Ambiguous and unknown keys are also retained in pending. Unknown titles are in unplaced. No new delayed successes are inferred. On a failed migration the original remains. Retrying reuses the same verified backup. Once Study-v2.json exists it takes precedence.

Changes are encoded to an atomic replacement. The active prompt, suspended plans and review records persist. Unsubmitted tiles and the one-step undo snapshot are in memory. Invalid saves block new writes. Settings → Restore validates incoming JSON and copies the existing v2 file into Backups before replacement. Save a portable JSON outside the application folder for moving Macs. CSV is a vocabulary export and cannot restore progress.
