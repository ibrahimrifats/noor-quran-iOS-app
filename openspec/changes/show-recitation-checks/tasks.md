## Tasks

Each is a file in `docs/tasks/`; do them in order. `make check` after each.

- [ ] 029 Tajweed table: build script and bundled data (`tools/tajweed-table/`, Resources)
- [ ] 030 TajweedTable loader and calibration status reader (NoorRecitationQuranLab)
- [ ] 031 Recitation checks in the port (NoorRecitation)
- [ ] 032 Adapter sends checks (NoorRecitationQuranLab)
- [ ] 033 Setting and strings (NoorModel, FeatureProfile, web en.json, NoorI18n)
- [ ] 034 Reader: focus ayah, checks sheet, word marks (FeatureReader)

## After the tasks (maintainer)

- [ ] Measure `.checking` → `.checks` on an A12 device for a 75-unit ayah (goal < 1.5 s) and the app size delta (goal < 3 MB)
- [ ] Update the Quran Lab declaration: `feedback_source: calibration`, `checks_shown: vowels, length, letters, madd, qalqalah, shadda`
- [ ] Archive with `openspec-archive-change`
