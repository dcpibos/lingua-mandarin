# Lingua 2.0 · Sources and attribution

Reference snapshots were accessed on 2027-01-01. All application data is included locally. Source links are for auditing and do not run during study.

## License scope

The [MIT license](LICENSE) covers original Lingua software, documentation and teaching material. References, names and underlying third-party datasets remain subject to their respective terms. The repository omits the reference PDF, scraped pages, transcript and source recordings.

## Dengdeng rank facts

Frequency attribution follows the [Dengdeng source notes](https://dengdeng.app/dictionary/about/). The underlying corpus is Qing Cai and Marc Brysbaert (2010), [SUBTLEX-CH](https://doi.org/10.1371/journal.pone.0010729). The dataset is credited there under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The subset used here keeps the displayed dictionary positions and simplified spellings. It omits raw counts and all dictionary definitions. Dengdeng uses CC-CEDICT for matching dictionary entries. See [CC-CEDICT](https://cc-cedict.org/) and [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

The [Dengdeng top 1,000](https://dengdeng.app/dictionary/frequency/top-1000/) supplies dictionary-entry ranks derived from SUBTLEX-CH film and television subtitle frequency. The [research corpus description at Ghent University](https://www.ugent.be/pp/experimentele-psychologie/en/research/documents/subtlexch) provides context. These ranks describe the selected subtitle dictionary list. They are not a universal ranking of everyday speech. Raw corpus tokens, textbook order and official HSK numbering can differ.

All ten pages were read in source order. The links are [1](https://dengdeng.app/dictionary/frequency/top-1000/), [2](https://dengdeng.app/dictionary/frequency/top-1000/page/2/), [3](https://dengdeng.app/dictionary/frequency/top-1000/page/3/), [4](https://dengdeng.app/dictionary/frequency/top-1000/page/4/), [5](https://dengdeng.app/dictionary/frequency/top-1000/page/5/), [6](https://dengdeng.app/dictionary/frequency/top-1000/page/6/), [7](https://dengdeng.app/dictionary/frequency/top-1000/page/7/), [8](https://dengdeng.app/dictionary/frequency/top-1000/page/8/), [9](https://dengdeng.app/dictionary/frequency/top-1000/page/9/) and [10](https://dengdeng.app/dictionary/frequency/top-1000/page/10/). Author/sources.py pairs each displayed position with the simplified headword, removes the grouping comma in 1,000 and checks every consecutive position and the original first 100. Data/rank.tsv contains form and rank. No dictionary definitions, example text, site artwork or subtitle lines were imported.

## Official syllabus facts

Source: www.chinesetest.cn

See [CTI’s legal notice](https://www.chinesetest.cn/legal-notice).

The [official syllabus page](https://www.chinesetest.cn/syllabus) and the [November 2025 PDF marked for July 2026 implementation](https://download.chinesetest.cn/newhsk-site/Syllabus/H_DG_1110.pdf) are the HSK reference. PDF SHA-256 was d8b6646599bc9a0c9616a4cb06d4b37461f8792f70a3171016d00fcd8eda09ad.

Physical PDF pages 80–104 contain 40 numbered entries per page. Data/hsk.tsv contains only the simplified headword, row number and primary level. Author/readings.tsv keeps the teaching reading and English part of speech. The app never pronounces numeric sense annotations. Distinct numbered senses can share one spelling. For 谁 the course uses shéi and also accepts shuí in search.

Tasks on printed pages 2–17, topics on 56–62 and grammar on 383–391 informed the level sequence, practice and [course map](COURSE-MAP.md). The English grouping labels, lesson order and assessment design are local teaching decisions. No official lesson text, exam questions or full source PDF is packaged. The legacy filter preserves the first version’s older grouping. This independent course carries no certification or endorsement.

## Independent source checks

For each input in source order, concatenate the initial Hanzi forms with one LF after every entry, including the last. Keep the duplicate numbered HSK spellings. Hash the UTF-8 bytes with SHA-256.

| List | SHA-256 |
|---|---|
| Dengdeng ranks | 7f7bf768aa269405b31cd4a5a72a93210027f849973e1ae2176a8315aeb83446 |
| HSK numbered entries | 05f24309ecf036681f68d8ea9fd5bfe337cfdcd181419973a87f4d14883909ae |

The two checks are independent. The Swift loader verifies both on startup. The Python audit checks them again from the text tables. For an optional historical re-extraction, use a disposable copy of Source and the same snapshots in a separate directory named by the argument below. Name the PDF HSK.pdf and the HTML files 1.html through 10.html. The extractor writes two inspection PNGs in that directory and replaces only the working copy’s source tables after matching the snapshot checks. Inspect changed sources separately if future sites differ.

~~~sh
python3 Author/sources.py /path/to/snapshot-directory
~~~

The extraction environment reported Python 3.11.0, PyMuPDF 2.3 and MuPDF 1.28.7. [PyMuPDF](https://pymupdf.readthedocs.io/) was used externally to examine the PDF. It is absent from the release and not required to build from the bundled tables.

## Teaching materials and software

- Lingua grew from an earlier private SwiftUI project. This public edition includes the app, its icon source, original teaching material and a revised set of example dialogues.
- Canto to Mando’s “3 Patterns That Unlock 80% of Chinese” inspired the frame, action sequence, logic and aspect workshops. The title reflects the creator’s description. Lingua makes no percentage claim.
- The examples, glosses, explanations, checks and additional scenes were authored for this course with AI assistance. The materials exclude third-party dictionary definitions and example sentences.
- [pypinyin 0.56.0](https://pypi.org/project/pypinyin/0.56.0/) assisted offline authoring. The project contains pronunciation overrides and handles contextual 一, 不, neutral syllables and 儿化. See [the MIT notice](Pypinyin-LICENSE.txt). The Python package is not a runtime dependency.
- Speech is synthesized on demand by macOS. No voice binaries, recordings, paid service keys or cloud services are included. The app runs locally.
