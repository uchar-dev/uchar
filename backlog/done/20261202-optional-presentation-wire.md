# optional-presentation-wire: presentatievelden optioneel op de wire

*Aangemaakt en geclaimd op 2026-12-02. Besluiten van de maintainer (2026-12-02): (1) formaatnaam blijft `"uchar-ir-v1"` met gecontroleerde migratie van corpus, frontends en afnemers; (2) `ObjectType.animate` wordt een optionele één-waarde-vlag `animate: true`, `Characteristic.kind` wordt optioneel, en `RuleVersion` krijgt het verplichte kernveld `kind` (`"attribute"` | `"characteristic"` | `"initialisation"`) ter vervanging van `initialisation: boolean`, met `RuleVersion.presentation` (`"equation"` | `"calculation"`) als zuiver optioneel presentatieveld; (3) mandaat verleend voor de beschermde paden (`spec/`, `scripts/`), fast-forward landing op `main` en push na volledig groene `make gates`, gevolgd door het doortrekken van de pin in `regelspraak-toolchain`.*

Goal: maak alle zuivere presentatievelden op de wire optioneel (`ObjectType.animate`, `Characteristic.kind`, `RuleVersion.presentation`), trek de regelsoort op `RuleVersion` los in een eigen kernveld `kind` (kandidaat uit `spec/PLAN.md` §9 beslissing 4), en voltooi `spec/IR-SPEC.md` ch. 10 en gate 13 voor alle presentatievelden van de modellaag (`ObjectType.animate`, `ObjectType.plural`, `Attribute.plural`, `Dimension.plural`), zodat frontends voor andere brontalen geen RegelSpraak-grammatica hoeven te verzinnen en de kern-IR tussen brontalen direct vergelijkbaar wordt.

Acceptance:
- **Spec en schema (`spec/IR-SPEC.md`, `spec/schema/uchar-ir-v1.schema.json`, `spec/proposals/v1-naamtabel.json`):**
  - Formaatnaam blijft `"uchar-ir-v1"`.
  - `ObjectType.animate` is optioneel met enige toegelaten waarde `true` (`"const": true`, weggelaten bij onbezielde types en bij brontalen zonder bezieldheid, naar analogie van `complete: true`, `EmbeddedExpression.unit: true`, `inferFromEmpty: false` en `Number.presentation: "percentage"`). Een expliciete `animate: false` of `null` is een laadfout in elke lader en ongeldig volgens het schema.
  - `Characteristic.kind` (`"adjectival"` | `"possessive"` | `"nominal"`) is optioneel; brontalen zonder dit onderscheid laten het veld weg.
  - `RuleVersion` vervangt `initialisation: boolean` op dezelfde sleutelpositie door het verplichte kernveld `kind` (`"attribute"` | `"characteristic"` | `"initialisation"`). `RuleVersion.presentation` (`"equation"` | `"calculation"`) is een zuiver optioneel presentatieveld, alleen toegestaan bij `kind: "attribute"` (op `characteristic` of `initialisation` geweigerd door schema/lader en/of WF-022).
  - `spec/IR-SPEC.md` ch. 2 (inleiding en ch. 2.2, 2.7), ch. 3.1, ch. 9 (`WF-022`) en ch. 10 markeren `ObjectType.animate`, `ObjectType.plural`, `Attribute.plural`, `Dimension.plural`, `Characteristic.kind` en `RuleVersion.presentation` als `layer: presentation` met toets **strip** (niet langer **exchange**). `Role.plural` en `DayKind.plural` blijven uitdrukkelijk **core** (gelezen door uitvoerders en `WF-012` / `WF-017`).
- **Frontends (`frontends/regelspraak/`, `frontends/catala/`, `frontends/flogic/`):**
  - RegelSpraak schrijft `animate: true` alleen bij `(bezield)`, behoudt `Characteristic.kind` en schrijft `RuleVersion.kind` plus `RuleVersion.presentation` (`equation` / `calculation`) op `attribute`-versies.
  - Catala en F-logic laten `animate`, `Characteristic.kind` en `RuleVersion.presentation` weg en schrijven `RuleVersion.kind` (`attribute` / `characteristic` / `initialisation`). In Catala verdwijnen de vastgeprikte `animate = true` en `Adjectival`; in F-logic werkt kenmerkdeclaratie zonder verplicht `bijvoeglijk`/`bezittelijk`/`zelfstandig` (bestaande optionele spelling mag blijven werken of meebewegen volgens de eigen suite, maar de wire laat `kind` weg waar de brontaal het niet vraagt).
  - Op een gedeelde regel (zoals het meldplicht-voorbeeld over RegelSpraak, Catala en F-logic) zijn de kern-IR-documenten na het strippen van presentatievelden structureel gelijk.
- **Laders, emitter, verifier en uitvoerders (`spec/verifier/`, `ref/`, `backends/clingo/`, `backends/drools/`):**
  - `ast.ml`, `loader.ml`, `emit.ml`, `checks.ml` en `IrLoader.java` (en de bijbehorende Drools-klassen en tests) dragen de nieuwe wire-vorm en canonieke sleutelvolgorde.
  - `WF-022` en de afhankelijkheidsgraaf lezen `RuleVersion.kind` (attribuutdoel voor `attribute` en `initialisation`, kenmerkdoel voor `characteristic`; geen `presentation` buiten `attribute`); bijbehorende negatieve getuigen onder `corpus/negative/wf022-*` zijn meegewerkt en kloppen.
- **Gates (`scripts/check-ir-schema.sh`, `scripts/check-reftype-derivation.sh`):**
  - Gate 2 krijgt vorm- en sleutelvolgordezelftests voor `ObjectType.animate` (`true` verplicht, `false`/`null` geweigerd), optionele `Characteristic.kind`, en `RuleVersion.kind` + optionele `presentation` (geweigerd op niet-`attribute` of via WF-022, conform het gekozen ontwerp).
  - Gate 13 schakelt `Characteristic.kind` en `RuleVersion.presentation` om van **exchange** naar **strip**, en voegt strip-toetsen toe voor `ObjectType.animate`, `ObjectType.plural`, `Attribute.plural` en `Dimension.plural`. Elke nieuwe of gewijzigde strip-leg wordt rood aangetoond op een mutant die het veld leest en is groen op de landing.
- **Corpus en volledige gateset:**
  - Alle IR-documenten onder `corpus/golden/`, `corpus/red/`, `corpus/negative/` en `toka/` zijn gemigreerd naar de nieuwe canonieke wire-vorm en round-trippen byte-identiek in gate 2.
  - `scripts/check-self-contained.sh` en `make gates` (alle 17 gates inclusief `after-run`) zijn volledig groen.

May touch:
- `spec/IR-SPEC.md`, `spec/RUNTIME-SEMANTICS.md`, `spec/ASP-TRANSLATION.md`, `spec/schema/`, `spec/verifier/`, `spec/proposals/v1-naamtabel.json`
- `ref/`, `backends/clingo/`, `backends/drools/`
- `frontends/regelspraak/`, `frontends/catala/`, `frontends/flogic/`
- `corpus/golden/`, `corpus/red/`, `corpus/negative/`, `toka/`
- `scripts/check-ir-schema.sh`, `scripts/check-reftype-derivation.sh` (en eventuele gate-scripts die `RuleVersion`/`animate`/`Characteristic.kind` direct lezen)
- deze kaart (`backlog/doing/20261202-optional-presentation-wire.md`)
- `spec/PLAN.md` en `spec/CONSTRUCTS.md` worden bij landing door de hoofdsessie bijgewerkt op basis van de voorgestelde tekst in `Result:` (`CLAUDE.md`, Protected paths)

Out of scope:
- Verhuizen van taalkundige presentatievelden naar een losse `surface`-zijtabel of naar `vocabularies`/`designations`.
- `Role.plural` en `DayKind.plural` (semantische kern: casus-rolsleutels, eindtoestand/lezingen en dagsoort-eenheidopzoeking).
- Externe afnemers (`regelspraak-toolchain`, `alef-bridge`): aparte vervolgstap direct na landing van deze kaart op `uchar` `main`.

Result (2026-12-02):
- **Spec, schema en naamtabel:** `spec/schema/uchar-ir-v1.schema.json`, `spec/IR-SPEC.md` (ch. 2, 2.2, 2.7, 3, 3.1, WF-022, WF-079, ch. 10 en WF-index), `spec/proposals/v1-naamtabel.json`, `spec/ASP-TRANSLATION.md`, `spec/PLAN.md` en `spec/CONSTRUCTS.md` bijgewerkt:
  - Formaatnaam blijft `"uchar-ir-v1"`.
  - `ObjectType.animate` is een optionele één-waarde-vlag `"const": true` (afwezig = onbezield; `false` of `null` geweigerd door schema en elke lader met één gedeelde weigeringszin).
  - `Characteristic.kind` (`adjectival` | `possessive` | `nominal`) is optioneel; `null` en onbekende waarden blijven geweigerd.
  - `RuleVersion` vervangt `initialisation: boolean` op dezelfde sleutelpositie door verplicht kernveld `kind` (`attribute` | `characteristic` | `initialisation`); `RuleVersion.presentation` (`equation` | `calculation`) is een zuiver optioneel presentatieveld, uitsluitend toegestaan op `kind: "attribute"` (buiten `attribute` geweigerd door schema, uitvoerderladers én `WF-022.presentation-not-attribute`).
  - `IR-SPEC.md` ch. 10 markeert `ObjectType.animate`, `ObjectType.plural`, `Attribute.plural`, `Dimension.plural`, `Characteristic.kind` en `RuleVersion.presentation` als `layer: presentation` met toets **strip**; `Role.plural` en `DayKind.plural` blijven uitdrukkelijk **core**.
- **OCaml-kern, Drools-backend en drie frontends:**
  - `spec/verifier/lib/{ast,spelling,loader,emit,checks,desugar,empty_closures}.ml`, `ref/`, `backends/clingo/` (incl. uitfaseren van onbereikbare `CLINGO-025` in `codes.tsv`) en `backends/drools/` (`IrLoader.java` + tests) omgezet naar `RuleVersion.kind` en optionele presentatievelden.
  - `frontends/regelspraak/`: schrijft `animate: true` alleen bij bezielde types, behoudt `Characteristic.kind`, schrijft `RuleVersion.kind` + optionele `presentation` op `attribute`-versies (`Spelling.RULE_KIND`, `IrEmitter.java`, `Dependencies.java`, `RGS-110`-catalogi).
  - `frontends/catala/`: laat `animate`, `Characteristic.kind` en `RuleVersion.presentation` weg en schrijft `RuleVersion.kind`.
  - `frontends/flogic/`: ondersteunt kaal `kenmerk` naast optioneel `kenmerk(soort)`, laat `animate`, `Characteristic.kind` (bij kaal `kenmerk`) en `RuleVersion.presentation` weg en schrijft `RuleVersion.kind`.
  - Gedeeld meldplicht-voorbeeld (`jutterswet-meldplicht`, `-catala`, `-flogic`): na strippen van presentatievelden zijn de kern-IR-documenten van RegelSpraak en F-logic structureel identiek (op lege `prioritizedDefaults: []` na), en wijkt Catala alleen af op `sign: "unspecified"`, regelnaam en `prioritizedDefaults: []`.
- **Corpus, `toka/` en negatieven:** alle 1109 getroffen IR-bestanden onder `corpus/` en `toka/` deterministisch gemigreerd in canonieke sleutelvolgorde; alle 13 Catala-, 3 F-logic- en 241 RegelSpraak-goldens (plus 67 scenario-goldens en `toka/casus/ir.json`) byte-identiek; `wf022-attribute-target-without-presentation` en `wf022-characteristic-target-with-presentation` hernoemd en herschreven naar `RuleVersion.kind` plus twee nieuwe getuigen `wf022-presentation-on-characteristic` en `wf022-presentation-on-initialisation`; `corpus/negative/README.md`, `toka/README.md` en meldplicht-`NOTE.md` bijgewerkt.
- **Gates en mutantbewijs:**
  - Gate 2 uitgebreid met vorm- en sleutelvolgordezelftests (604 vormrijen).
  - Gate 5 (`writers()` + zelftest) omgezet naar `RuleVersion.kind`.
  - Gate 13 (`check-reftype-derivation.sh`): `kind` en `rule-presentation` omgeschakeld naar **strip** en vier nieuwe strip-legs toegevoegd (`animate`, `object-plural`, `attribute-plural`, `dimension-plural`) met gemeten floors (227/517, 347/871, 238/248, 434/696, 27/30, 9/12). Mutantproef (2026-12-02) met zes disjuncte veldlees-mutanten over `ref`, `clingo` en `IrLoader.java` (Drools + DRL-tekst) bewees alle zes strip-legs rood (`rc=1`) met individuele veldnamen.
- **Verificatie:** `make gates` volledig groen (`red=0`, alle 17 gates + `after-run`, logs `out/gates/20261202-174116/`).
