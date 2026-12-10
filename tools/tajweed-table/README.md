# TajweedTable build script

Builds the bundled per-ayah lengthening, gemination, and qalqalah tables plus rule citations for `NoorRecitationQuranLab`.

## Setup

Requires Python 3.10+. Install the pinned `quran-g2p` into a local virtual environment:

```sh
cd tools/tajweed-table
python3 -m venv .venv
.venv/bin/pip install "git+https://github.com/Quran-Lab/quran-g2p@61d88584bfae933c788bd26de4494421933a6c07"
```

## Run

```sh
.venv/bin/python build.py --vectors ../../Packages/NoorKit/Tests/NoorRecitationQuranLabTests/Fixtures/engine-vectors.json
```

The script downloads the pinned inputs into `.cache/` (git-ignored), verifies every SHA-256 digest, writes compact JSON into `Packages/NoorKit/Sources/NoorRecitationQuranLab/Resources/TajweedTable/`, runs the 338-place and `engine-vectors.json` self-checks, and verifies the folder stays under 3 MB.

## What it writes

- `manifest.json` — revisions, file SHA-256 map, `tokens_sha256`, `ayat` count (`6236`)
- `001.json` … `114.json` — per-ayah `l` (lengthening), `g` (geminate), `q` (qalqalah)
- `rules.json` — `name_ar`, `name_en`, and first valid citation `row` for each referenced rule id
- `tokens.json` — the 38 model vocabulary tokens (index = id)
- `NOTICE.md` — dataset and licence attribution

## Pinned inputs

| Input | Revision | SHA-256 |
| --- | --- | --- |
| `Quran-Lab/quran-tajweed-phonetics/quran_phonetics.jsonl` | `f75fc81cf7dbf944a5f9b098ccd708d84e4cacf1` | `5c54b75410f099045deb733301b843be2dca4d3b407c16f6b6bc75e0dc76aeaf` |
| `Quran-Lab/quran-tajweed-phonetics/rulings.jsonl` | `f75fc81cf7dbf944a5f9b098ccd708d84e4cacf1` | `4ab3e464adfa3ba99eea81d11ea7ae6c89875131ee9ed6c53aa6da3069474bc1` |
| `Quran-Lab/quran-tajweed-phonetics/rule_citations.jsonl` | `f75fc81cf7dbf944a5f9b098ccd708d84e4cacf1` | `21970a99be5476a87ea4acea0f598a442f30505b0645ed84d8dbf501a8b8f536` |
| `Quran-Lab/quran-g2p` | `61d88584bfae933c788bd26de4494421933a6c07` | — |
| `artifacts/tokenizer_tj3/tokens.txt` | `61d88584bfae933c788bd26de4494421933a6c07` | `66fe6eb81b15506270f9e3c6efb0724cda757cd54326f26ca4bcd6be4f3b2aa4` |
