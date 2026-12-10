# 029 · Tajweed table: build script and bundled data

| | |
| --- | --- |
| Status | done |
| Depends on | 026 |
| Module | `tools/tajweed-table/` (new), `NoorRecitationQuranLab` resources |
| Who | Open (design approved: `openspec/changes/show-recitation-checks/`) |

## Goal
Generate, once, the per-ayah data the feedback engine needs for madd and
shadda (and the rule ids for citations), and bundle it with the app.

## Why
`RecitationFeedbackEngine` checks lengthening and gemination only when it
gets `lengthening` and `geminate` entries. Quran Lab ships them as a dataset,
not in the SDK; the docs say to build a small table at build time and commit
it, never the 150 MB dataset.

## Read first
- `openspec/changes/show-recitation-checks/design.md` §2 (file formats: follow exactly)
- https://sdk.quranlab.ai/skills/quranlab-sdk/ref/reference.md ("The join")
- https://sdk.quranlab.ai/skills/quranlab-sdk/ref/engine.md, step 11 and "Which rule id"
- `Packages/NoorKit/Tests/NoorRecitationQuranLabTests/Fixtures/engine-vectors.json` (`cases[].input`)

## Pinned inputs (do not change without the maintainer)

| Input | Revision | sha256 |
| --- | --- | --- |
| `https://huggingface.co/datasets/Quran-Lab/quran-tajweed-phonetics/resolve/f75fc81cf7dbf944a5f9b098ccd708d84e4cacf1/quran_phonetics.jsonl` | `f75fc81c…` | `5c54b75410f099045deb733301b843be2dca4d3b407c16f6b6bc75e0dc76aeaf` |
| `…/rulings.jsonl` (same revision) | | `4ab3e464adfa3ba99eea81d11ea7ae6c89875131ee9ed6c53aa6da3069474bc1` |
| `…/rule_citations.jsonl` (same revision) | | `21970a99be5476a87ea4acea0f598a442f30505b0645ed84d8dbf501a8b8f536` |
| quran-g2p `https://github.com/Quran-Lab/quran-g2p` | `61d88584bfae933c788bd26de4494421933a6c07` | |
| `artifacts/tokenizer_tj3/tokens.txt` from that commit | | `66fe6eb81b15506270f9e3c6efb0724cda757cd54326f26ca4bcd6be4f3b2aa4` (= calibration `tokens_sha256`) |

## Files
- `tools/tajweed-table/build.py` (Python ≥ 3.10, standard library + quran-g2p only)
- `tools/tajweed-table/README.md` (how to run, what it writes, the pins above)
- `tools/tajweed-table/.gitignore` (`.cache/`, `.venv/`)
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/Resources/TajweedTable/` (generated: `manifest.json`, `001.json`…`114.json`, `rules.json`, `tokens.json`, `NOTICE.md`)
- `Packages/NoorKit/Package.swift`: add `resources: [.copy("Resources/TajweedTable")]` to `NoorRecitationQuranLab`

## What the script does
1. Download the 3 dataset files and `tokens.txt` into `.cache/` (skip if present); verify each sha256 against the table above; exit non-zero on mismatch. Never run or import anything downloaded except the pinned quran-g2p, installed with `pip install "git+https://github.com/Quran-Lab/quran-g2p@61d88584bfae933c788bd26de4494421933a6c07"` into `.venv/`.
2. `tokens.txt` → `tokens.json`: a JSON array of the 38 token strings, index = id.
3. For each row of `quran_phonetics.jsonl` (6,236 rows):
   - `units, first = quran_g2p.tokenlayer_tj3.phones_to_tj3_units([[p] for p in row["phones"]])`. Map `units` to ids with `tokens.txt` (if they are already ints, keep them); assert every id is in 0…37.
   - Build `nobar[i]`: the index of unit `i` counted without word bars (id 1); bars get none.
   - Phones of unit `i`: every phone `k` with `first[k] == i`. Unit rules: the union of its phones' `rules`, without `EMIT`.
   - **Lengthening** (`l`): for each unit with id 34, 35 or 36 that has a phone with `kind == "madd"` and a `length`: class = `lazim` if a rule starts with `R187`, `R188` or `R011_MUQATTAAT`; else `muttasil` if one starts with `R185_MUTTASIL`; else `free` if one starts with `R186_MUNFASIL`, `R189_AARED` or `R184_SILAH_KUBRA`; else `fixed2`. counts = `length["scoring"]`. `citeRule`: lazim → the id with the lazim prefix; muttasil → the `R185_MUTTASIL…` id; free → the id with the free prefix; fixed2 → `R181_BADAL`, `R121_MADD_EWAD` or `R180_PAUSAL_GLIDE` if carried, else `R180_TABEEI`; never `R134_LAM_JALALA_ALIF`. `aaredRule` = `"R189_AARED"` if carried else null. Write `[nobar[i], class, counts, citeRule, aaredRule]`.
   - **Geminate** (`g`): each unit with a phone `geminated == true`: `citeRule` = the first carried of `R141_IDGHAM_GHUNNA`, `R141_IDGHAM_GHUNNA_NAQIS`, `R142_IDGHAM_BILA_GHUNNA`, `R160_MUTAMATHILAYN`, `R170_GHUNNA_MUSHADDADAH`, `R133_R160_IDGHAM_KAMIL`, else null. Then set it to null when it is `R133_R160_IDGHAM_KAMIL`, the unit is ra (id 11) or lam (id 24), and it is the first unit of its word. **Assert that this happened exactly 338 times**; if not, stop and report the number to the maintainer. Write `[nobar[i], citeRule]`.
   - **Qalqalah** (`q`): each unit whose rules contain `R200_QALQALAH_SUGHRA`, `R201_QALQALAH_KUBRA` or `R202_QALQALAH_AKBAR`: `[nobar[i], that id]`.
   - Omit an ayah with all three lists empty.
4. `rules.json`: for every rule id used as a `citeRule`, `aaredRule` or in `q`: `name_ar`, `name_en` from `rulings.jsonl`, and `row` = the first row of `rule_citations.jsonl` for that id, in order of `n`, whose `status` is `quoted`, `bayt`, `on_cited_page` or `located`, keeping only `work`, `work_ar`, `author`, `edition`, `volume`, `page`, `bayt`, `excerpt`, `url`, `status`, `remark` (absent → omit), else `null`.
5. Write JSON compact (`separators=(",", ":")`, `ensure_ascii=False`, `sort_keys=True`), one file per surah named `%03d.json`; `manifest.json` per design §2.
6. **Self-check against the vectors** (path to `engine-vectors.json` is an argument): for every case with `kind == "clean"`, for its `ayah`: the derived ids without bars equal `input.units` without bars; `[[u, class, counts]]` from `l` equals `input.lengthening` (`unit`, `class`, `scoring`); `g` units equal `input.geminate`. Exit non-zero with the first difference.
7. Print the total size of the folder; exit non-zero if over 3 MB.
8. `NOTICE.md`: the data is derived from Quran-Lab/quran-tajweed-phonetics (Quran-Lab No-Profit License 1.2) and quran-g2p (1.3), with the revisions above.

Never write `row["text"]`, phones or any Quran text into the output.

## Acceptance criteria
- [ ] `python build.py --vectors <fixture path>` runs clean from an empty `.cache/` and is deterministic (run twice: no git diff).
- [ ] The vectors self-check passes; the 338 assertion passes; the folder is < 3 MB.
- [ ] `git status` shows no `.cache/` or `.venv/`.

## Tests to add
None in Swift here (task 030 adds them). The script's self-check is the test.

## Done when
- [ ] `make check` passes (the resource folder builds into the package).
- [ ] This file's Status is `done` and the index row is ticked.

## Do not
- Commit the dataset, `.cache/` or `.venv/`.
- Hand-edit generated files. Change the script and re-run.
- Use any other source for rules, pages or Arabic text.
- Add AI attribution anywhere.
