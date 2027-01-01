# Lingua · Mandarin for Mac

**In development** · SwiftUI · Apple silicon · macOS 15+ · [MIT](LICENSE)

Lingua is an offline Mandarin course for English-speaking beginners. Listen to a line, build a sentence, say your answer out loud, then compare it with a model. Start without typing Chinese. No account, microphone or API key is required.

> **Why I need Grok 5 to finish Lingua**
> I’m seeking access to Grok 5 to finish testing the conversations and reviewing the curriculum. I want to catch cases where a learner gives a valid answer that the script misses, or where a follow-up changes the time, amount or meaning. I’ll turn those cases into tests and ask Mandarin speakers to review the fixes. [See the plan](ROADMAP.md#where-i-need-grok-5). The app itself will keep working offline.

![The Sentence Builder introduces 我看书 and shows where time and place fit](docs/builder.png)

## Build and run

1. Use **Code → Download ZIP** on GitHub and unzip it, or clone this repository.
2. On an Apple silicon Mac running macOS 15 or later, open Terminal. If you need Apple's Command Line Tools, run `xcode-select --install` and finish the installation.
3. Type `cd ` with a trailing space, drag the extracted repository folder into Terminal and press Return. Then run the following commands.

~~~sh
zsh Source/build.sh
open Lingua.app
~~~

The build compiles the Swift sources, copies the included curriculum, signs the app locally and runs the self-test. The result is a local development build. Full Xcode and Python are optional for normal study. For a clean test profile, troubleshooting and course editing, see the [build guide](BUILD.md).

## Try it in five minutes

**Today → Start listening.** Echo 你好, compare the two sounds and reveal the pinyin. Use **Slow audio** if needed. The Mac’s Tingting voice provides local playback. If the voice is missing you can use the written model or install the voice in macOS Accessibility settings.

**Sentence Builder → Frame.** Start with 我看书, “I read books.” Add an evening and a place to get 我晚上在家看书. Try 晚上我在家看书 too. Number keys select chunks, Delete takes one back and Return checks the order. A model gives you an answer to compare with your own.

**Conversations → First introductions.** Listen before revealing the question. Say your name, ask theirs, then try an extra follow-up. Conversations are scripted. You decide how much you recalled.

## What’s in the course?

| Area | Current scope |
|---|---|
| Vocabulary | 1,502 written forms across 1,514 separately tracked senses |
| Learn path | 303 lessons covering beginner Mandarin, a Level 3 bridge, subtitle vocabulary and optional business practice |
| Sentence Builder | 519 exercises across sentence frames, action chains, logic and aspect |
| Conversations | 39 scenes, 130 learner turns including 13 optional follow-ups |
| Checkpoints | Nine short readings with listening and comprehension practice |
| Review | Separate reading, listening and speaking schedules, plus grammar, sound, dialogue and passage review |

Two reference lists overlap. The course maps 1,000 numbered HSK entries and 1,000 subtitle dictionary ranks to the same set of teaching cards. When a spelling has several meanings or readings, each can have a different review history. Search for 得 to see why this matters.

| The first five words | Looking up a reading |
|---|---|
| [![The opening lessons in Course](docs/course.png)](docs/course.png) | [![Word Bank results for 得 with three readings](docs/words.png)](docs/words.png) |

The course includes AI-assisted teaching material. It still needs systematic review by proficient Mandarin speakers. Some subtitle entries cover mature themes. This is an independent learning project with no official exam affiliation.

## Where does my progress go?

The public build stores progress under `~/Library/Application Support/LinguaMandarin/`. Settings offers JSON backups, restore and vocabulary export. The app has no analytics or cloud dependency. If you used an earlier personal build, its data stays in a separate folder.

## Help improve Lingua

The most useful contributions right now are corrections to natural phrasing, reports of confusing first lessons and reproducible speech issues. See [how to contribute](CONTRIBUTING.md) and the [roadmap](ROADMAP.md).

- [Learner guide](START-HERE.txt) · [Syllabus and conversation map](COURSE-MAP.md) · [Word-by-word index](COVERAGE.tsv)
- [Build and architecture](BUILD.md) · [Tests and limitations](VERIFICATION.md)
- [License](LICENSE) · [Source attribution and third-party notices](SOURCES.md)

The MIT license covers original project code, documentation and teaching material. Third-party sources retain their own terms.
