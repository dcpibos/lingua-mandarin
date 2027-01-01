# Contributing to Lingua

A single corrected tone is a useful contribution. If you find one, open a **Mandarin correction** issue. Include the full sentence, where it appears and why your proposed reading fits. For speech problems say whether the displayed pinyin is right. The written course and the macOS voice can disagree.

## Work on the Mac app

1. Fork the project, clone your fork and create a branch with `git switch -c fix/short-description`.
2. From the repository root run `zsh Source/build.sh`. It builds a local app and runs the native tests.
3. Run the app under a disposable profile as described in [BUILD.md](BUILD.md#isolated-testing). Avoid testing with personal progress.
4. Include the smallest useful regression test in `Source/Checks.swift`. For UI work describe what you tried and the window size. Remove identifying details from screenshots.
5. Open a pull request describing the learner-facing change, how you verified it and anything that still needs review.

## Work on the course

Find the sense or exercise ID in [COVERAGE.tsv](COVERAGE.tsv). For example, search for 得 and compare the entries for de, dé and děi. Keep that distinction intact when changing a sentence. Check both the Mandarin and the English prompt. A natural alternative answer is worth recording.

The app builds directly from the tracked JSON. Editing the course inputs requires a separate Python authoring step. The tested authoring environment uses Python 3.11 and pypinyin 0.56.0. From the repository root, run the following commands in an isolated environment.

~~~sh
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install 'pypinyin==0.56.0'
cd Source
python3 Author/generate.py
python3 Author/course.py
python3 Author/audit.py
python3 Author/coursemap.py
zsh build.sh
git diff --stat
~~~

Read the [file guide](BUILD.md#curriculum-editing) before editing. Keep the generated data and indexes in sync with your sources. Review the diff for unrelated changes. If editing an existing response, preserve its stored ID or provide a migration. Report the scope of any language review, including which items a proficient speaker checked.

Only contribute material you have the right to share. Write your own examples. Include source details for factual corrections. Please leave third-party PDFs, scraped pages, private recordings, keys, study files and application bundles out of commits. Contributions to original project material follow the [MIT license](LICENSE). See [SOURCES.md](SOURCES.md) for separate notices.
