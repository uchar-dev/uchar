# verifier-empty-inferences: hernoem `--empty-closures` naar `--empty-inferences`

*Aangemaakt en geclaimd op 2026-12-30. Besluit van de maintainer (2026-12-30): de inventarisatie-vlag `verifier --empty-closures` botst naamtechnisch met ε-closure (automaten) en lexical closures; hernoem de vlag, OCaml-module, getuigenmap, gate-check en documentatie naar `--empty-inferences` (`Empty_inferences`, `spec/verifier/test/empty-inferences/`), passend bij `inferFromEmpty` (`Afleiden uit leeg`). Mandaat verleend voor de beschermde paden (`spec/verifier/`, `scripts/check-verifier.sh`, `CLAUDE.md`) en fast-forward landing op lokale `main` na volledig groene `make gates`.*

Goal: hernoem de inventarisatiemodus van de IR-verifier van `--empty-closures` naar `--empty-inferences` (inclusief de OCaml-module `Empty_inferences`, de getuigenmap `spec/verifier/test/empty-inferences/`, gate 3 en de documentatie) met ongewijzigd negen-koloms TSV-uitvoerformaat (de klassen `closure`, `negation`, `absent-instance`, alle 21 soorten en alle vloeren blijven gelijk), zodat de naam direct aansluit bij `inferFromEmpty` / `Afleiden uit leeg` en geen verwarring wekt met ε-closures uit de automatentheorie.

Acceptance:
- **Verifier (`spec/verifier/`):**
  - `spec/verifier/lib/empty_closures.ml` is hernoemd naar `spec/verifier/lib/empty_inferences.ml` (`Ir_v0.Empty_inferences.report`).
  - `spec/verifier/bin/verifier.ml` accepteert `--empty-inferences <ir.json>` (en noemt deze in de usage-regel; `--empty-closures` vervalt).
  - `spec/verifier/test/empty-closures/` is verplaatst naar `spec/verifier/test/empty-inferences/` met ongewijzigde 24 getuigen (`expected.txt` byte-voor-byte identiek).
  - `spec/verifier/README.md` beschrijft `verifier --empty-inferences` en `lib/empty_inferences.ml`.
- **Gate 3 en constitutie (`scripts/check-verifier.sh`, `CLAUDE.md`):**
  - `scripts/check-verifier.sh` draait `verifier --empty-inferences` over alle golden/red-documenten en de 24 getuigen onder `spec/verifier/test/empty-inferences/`, met ongewijzigde floors (`EXPECTED_MIN_EMPTY_*`).
  - `CLAUDE.md` (gate 3) noemt `verifier --empty-inferences` en `spec/verifier/test/empty-inferences/<kind>/`.
- **Volledige gateset:**
  - `scripts/check-self-contained.sh` is groen.
  - `make gates` (alle 17 poorten + `after-run`, `red=0`) is volledig groen.

May touch:
- `spec/verifier/bin/verifier.ml`
- `spec/verifier/lib/empty_closures.ml` → `spec/verifier/lib/empty_inferences.ml`
- `spec/verifier/test/empty-closures/` → `spec/verifier/test/empty-inferences/`
- `spec/verifier/README.md`
- `scripts/check-verifier.sh`
- `CLAUDE.md`
- deze kaart (`backlog/doing/20261230-verifier-empty-inferences.md`)

Out of scope:
- Wijzigingen in het TSV-uitvoerformaat, de drie klassen (`closure`, `negation`, `absent-instance`), de 21 soorten of de analyse-logica zelf.
- Historische afgesloten kaarten onder `backlog/done/` en het oorspronkelijke voorstel `spec/proposals/STRICT-EMPTY.md`.
- Externe afnemers (`alef-demo`, `regelspraak-toolchain`): eigen vervolgstap na landing op `uchar` `main`.

Result (2026-12-30):
- **Verifier (`spec/verifier/`):** `spec/verifier/lib/empty_closures.ml` hernoemd naar `spec/verifier/lib/empty_inferences.ml` (`Ir_v0.Empty_inferences.report`), `spec/verifier/bin/verifier.ml` omgeschakeld naar `--empty-inferences <ir.json>` (oude vlag `--empty-closures` vervalt met exit 2 en de nieuwe usage-regel), alle 24 getuigen verplaatst naar `spec/verifier/test/empty-inferences/` met byte-identieke `expected.txt`, en `spec/verifier/README.md` bijgewerkt.
- **Gate 3 en constitutie (`scripts/check-verifier.sh`, `CLAUDE.md`):** check 6 omgezet naar `verifier --empty-inferences` en `spec/verifier/test/empty-inferences/` met ongewijzigde vloeren (`864` closure, floor `823`; `447` negation, floor `383`; `228` absent-instance, floor `205`; `20` kinds, floor `20`; `24` witnesses verbatim, floor `24`; `1577` pointers resolve over `531` documenten).
- **Verificatie:** `scripts/check-self-contained.sh` (`PASS`) en volledige `make gates` groen (`red=0`, 373s, alle 17 poorten + 3 builds + `after-run`, logs `out/gates/20261230-094640/`).

