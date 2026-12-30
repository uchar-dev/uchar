# one-to-one-fact-creation: symbolische feitcreatie over 1-op-1-relaties in de RegelSpraak-frontend

Goal: laat `frontends/regelspraak/` (`RuleChecker.factCreation` en `RuleChecker.pathStep`) een symbolische `FactCreation` (WF-028, `IR-SPEC.md` ch. 3.4) emitteren wanneer een feitcreatieregel loopt over en/of schrijft naar 1-op-1-relaties waarvan de feittypen en rollen eenduidig uit de declaraties afleidbaar zijn. Nu weigert de frontend zulke regels nog met `RGS-190.many-side` respectievelijk `RGS-190.step-field`, omdat onder het oude v0-bonenmodel geen van beide kanten van een kale 1-op-1-relatie eigenaar van een veel-kant-referentieveld was; sinds `zetVeld`, `joinVeld` en `Tussenstap` van de wire zijn verwijderd (L2/L4) draagt de wire uitsluitend symbolische `RoleBinding`-knopen en lezen `ref/`, `backends/clingo/` en beide takken van `backends/drools/` (`RelationLink` voor gemaakte relaties en tweezijdige referentievelden op 1-op-1-relaties) die rechtstreeks.

Acceptance:
- **Besluit vóór of bij start van de bouw over de kardinaliteitsgrens van `RGS-190.many-side`:** leg expliciet vast of `RuleChecker.factCreation` bij een volledig symbolisch oplosbare creatie (a) naast de huidige veel-kant uitsluitend 1-op-1-relaties toelaat, of (b) alle kardinaliteiten (ook 1-op-veel in omgekeerde richting en veel-op-veel) toelaat zolang elke stap en zowel de gemaakte relatie als de laatste join-stap eenduidig een `RoleBinding` opleveren en niet dezelfde relatie lezen en schrijven (`RGS-190.same-relation` en `RGS-190.ambiguous` blijven in beide opties staan).
- Alle bestaande goldens en TOKA-fixtures her-emitteren byte-identiek (gates 10 en 11 groen).
- Unit-tests in `frontends/regelspraak/` dekken zowel de toegestane 1-op-1-feitcreatie (en tussenstappen over een kale 1-op-1-relatie) als het behoud van `RGS-190` bij dezelfde relatie aan beide kanten en bij dubbelzinnige rolbindingen.
- Een rechtenvrije Jutterswet-golden onder `corpus/golden/` oefent een 1-op-1-feitcreatie (inclusief een 1-op-1-padstap en een voorwaarde) uit en speelt met gelijke uitkomsten en lezingen in `ref/`, `backends/clingo/` en beide takken van `backends/drools/` (gates 5, 6, 12 en 17 groen; `EXPECTED_PLAYED` in `scripts/check-drools.sh` als voorstel mee-ophogen).
- Een rode casus onder `corpus/red/` (of uitbreiding/controle tegen bestaande `EF-017`-getuigen) bevestigt dat een 1-op-1-feitcreatie die voor een enkelvoudige rol een tweede verschillende vuller legt in alle drie de uitvoerders luid faalt met `EF-017` (`RUNTIME-SEMANTICS.md` ch. 5.7b, gate 8 groen).
- Volledige `make gates` (17/17) en `scripts/check-self-contained.sh` groen.

May touch:
- `frontends/regelspraak/` (`RuleChecker.java` en tests)
- `corpus/golden/<nieuwe-golden>/`, `corpus/red/<nieuwe-red>/` (indien nog geen 1-op-1-feitcreatie-getuige voor `EF-017` bestaat)
- `scripts/check-drools.sh`, `scripts/check-red.sh` (uitsluitend als voorstel voor de pinnen indien een nieuwe golden/red meeloopt)
- deze kaart in `backlog/`

Out of scope:
- regels met een rolnaam als regelonderwerp (`"Een maat is …"` / `"De maat van een jutter met maat is …"`) — aparte taal-/frontendvraag buiten `FactCreation`
- wijzigingen aan `spec/IR-SPEC.md` of `spec/RUNTIME-SEMANTICS.md` (de v1-wire en ch. 5.5/5.7b dekken de vorm al)
