# Public development build · verification

**Tested locally on Apple silicon with macOS 15.7.9 and Apple Swift 6.1.2.** The source build runs 9,077 assertions in the native self-test. Many are record-level checks. This number counts assertions, not independent test cases or language judgments.

## Repeat the checks

Run from the repository root. The native tests use a disposable profile. The independent curriculum audit uses only Python’s standard library.

~~~sh
zsh Source/build.sh
codesign --verify --deep --strict --verbose=2 Lingua.app
diff -rq Source/Data Lingua.app/Contents/Resources/Data
Lingua.app/Contents/MacOS/Lingua --self-test
python3 Source/Author/audit.py --sample
~~~

The [GitHub Actions workflow](.github/workflows/test.yml) is configured to test on macOS. Local results are recorded here. Check the repository’s Actions tab for any hosted runs.

## What the checks cover

- **Source integrity.** The two [ordered fingerprints](SOURCES.md) match independently. The 1,000 syllabus rows contain 988 distinct spellings. The subtitle list contains 1,000 unique ranked forms. The sources overlap at 525 forms. The course includes 39 additional spellings, for 1,502 in total.
- **Navigation.** All 1,514 senses occur once in the teaching path. The checks follow every lesson to its end, test all word-mode links, reach the last checkpoint and verify continued review. The course contains 60, 40 and 100 lessons in its three HSK groups followed by 95 subtitle and eight business sets.
- **Teaching records.** Checks cover example presence and uniqueness, pronunciation fields, grammar alternatives, deliberately invalid repair fixtures, nine checkpoints and every dialogue with and without its optional branch. All 73 grammar groups link to working exercises. Nine of the 39 dialogues are business scenarios.
- **Progress.** Fixtures cover independent modes, repeated grading, midnight, a seven-day gap, delayed recall, misses, paused study, disk round trips, backup and restore, broken saves and retry after interrupted migration.
- **Finance.** Integer fixtures include 2,500万 = 25,000,000 and 2.5亿 = 250,000,000. Examples use fictional figures.

## What remains open

The public version has a separate application identifier, a new data folder and revised examples. The README images were rendered from its SwiftUI views with a disposable profile. Earlier interactive Mac testing covered the sound lesson, keyboard assembly, a business branch, a late checkpoint, reopening a saved plan and a simulated missing voice. Those checks were selective. A full interactive regression run of the public build and wider accessibility testing are still needed.

Automated checks cannot certify contextual pronunciation, translations, register or every valid alternative. AI-assisted materials have not received comprehensive human review. Native speech synthesis can choose the wrong pronunciation. Learners self-rate spoken answers. See [the roadmap](ROADMAP.md) for how to help.
