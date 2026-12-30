# frontend-names-and-surface-forms: hoofdletters en functiewoorden in lidnamen en veelvoorkomende RegelSpraak-oppervlaktevormen

Goal: verruim `frontends/regelspraak/` zodat modellen uit een projectionele RegelSpraak-editor zonder tijdelijke koppeltekens of tekstherschrijvingen door de frontend worden gelezen, met behoud van byte-identieke emissie op alle bestaande bronnen en luide diagnostiek bij echte meerduidigheid. Voortbouwend op `namen-in-declaratiekoppen` (`grammar/DIVERGENCES.md`, waar `lowerNaam` voor attributen, kenmerken en rollen nog beperkt bleef tot `lowercase-led, no capitalised word, no en`), pakt deze kaart drie samenhangende frictiepunten in de grammatica en resolver aan (naar keuze in één kaart of bij oppakken opgesplitst in deelkaarten A/B/C):

1. **Deel A — Hoofdletters en afkortingen in attribuut-, kenmerk- en rolnamen (`lowerNaam` en regeltekst):**
   - Namen als `het havengebied NL Tekst;`, `de code VK Tekst;`, `het EU-kenmerk Tekst;` of `is Vaste maat kenmerk (bijvoeglijk);` falen nu in declaraties omdat een woord met een hoofdletter (`UPPER_ID`) direct als het begin van het domein of objecttype wordt gelezen.
   - Laat in lid- en roldeclaraties hoofdletterwoorden binnen de naam toe door het einde van de naam te bepalen vanuit het gedeclareerde type/domein of `kenmerk`-sleutelwoord aan het rechteruiteinde van de regel (respectievelijk tegen de in het document gedeclareerde `Objecttype`- en `Domein`-namen), en herken dezelfde namen hoofdletterongevoelig terug in regeltekst en scenario's.

2. **Deel B — Gereserveerde woorden en functie-openers binnen gedeclareerde meerwoordige lidnamen (symbooltabel-gestuurd):**
   - Een projectionele editor staat namen toe waarin woorden voorkomen die onze lexer nu onvoorwaardelijk als sleutelwoord of functie-opener reserveert, zoals `het aantal dagen dat heffing loopt Numeriek (geheel getal) met eenheid dg;`, `is rechtmatig bij aanvang kenmerk;` of `het bedrag vanaf peildatum Numeriek (getal met 2 decimalen);` (woorden als `aantal`, `som`, `totaal`, `eerste`, `laatste`, `dat`, `die`, `uit`, `en`, `vanaf`, `als`, `een`, `hele`).
   - Onderzoek en implementeer een twee-fasen- of symbooltabel-gestuurde herkenning (eerst declaratiekoppen inlezen, daarna naamverwijzingen in regels en scenario's langs de gedeclareerde leden en rollen oplossen) en weiger luid wanneer twee declaraties in hetzelfde bereik een echt meerduidige zinsontleding opleveren (bijvoorbeeld wanneer een model tegelijk `bedrag`, `korting` én `bedrag min korting` declareert).

3. **Deel C — Gangbare RegelSpraak-oppervlaktevarianten in regeltekst:**
   - Ondersteun zonder voorbewerking:
     - herhaling van het regelonderwerp bij een eigen lid (`"de vervaldatum van de afdracht"` naast `"zijn vervaldatum"` in een regel over `een Afdracht`);
     - `"het maximum van …"` en `"het minimum van …"` als synoniem van `"de maximale waarde van …"` en `"de minimale waarde van …"`;
     - `"afgerond op een geheel getal"` als synoniem van `"afgerond op 0 decimalen"`;
     - tijdstipliterals met één cijfer voor het uur en kortere secondenfractie (`dd. 01-03-2026 8:30:00.0` naast `08:30:00.000`), en `de datum en tijd met jaar: …, maand: …, dag: … en uur: …` (met ontbrekende minuut/seconde/milliseconde op `0`);
     - (optioneel, of eigen vervolgkaart) een rolnaam als regelonderwerp (`"Een invaller is …"`), verlaagd naar een regel op het vullende objecttype met het rollidmaatschap (`"hij is een invaller"`) als eerste voorwaarde wanneer de rol eenduidig naar één feittype wijst.

Acceptance:
- **Inertheid (gemeten, niet aangenomen):** alle bestaande `.rgs`-bronnen in `corpus/golden/`, `toka/` en de distributie her-emitteren byte-identiek dezelfde IR, diagnostiek en exitcode (gates 10, 11 en 16 groen).
- Elk geland onderdeel krijgt zijn sectie in `frontends/regelspraak/grammar/DIVERGENCES.md` (oppervlaktesyntaxis, inertheidsmeting, verlaging, luide weigeringen bij meerduidigheid en semantische tokens).
- Unit-tests in `frontends/regelspraak/` voor zowel de nieuwe positieve vormen als de meerduidigheidsweigeringen, plus ten minste één rechtenvrije Jutterswet-golden onder `corpus/golden/` die de vrijgespeelde naam- en zinsvormen door `ref/`, `backends/clingo/` en beide takken van `backends/drools/` laat spelen.
- Volledige `make gates` (17/17) en `scripts/check-self-contained.sh` groen.

May touch:
- `frontends/regelspraak/` (`grammar/*.g4`, `grammar/DIVERGENCES.md`, `resolver/`, `lexer/` en tests)
- `corpus/golden/<nieuwe-golden>/`
- `scripts/check-drools.sh` (uitsluitend als voorstel indien `EXPECTED_PLAYED` meebeweegt met een nieuwe golden)
- deze kaart (of haar deelkaarten) in `backlog/`

Out of scope:
- wijzigingen aan `spec/IR-SPEC.md`, `spec/RUNTIME-SEMANTICS.md` of het wire-schema (alle vormen verlagen naar bestaande `uchar-ir-v1`-knopen)
- ondubbelzinnig maken van vrije expressies waarin twee overlappende lidnamen zonder afbakening met een rekenoperator botsen (moet luid weigeren, nooit gokken)
