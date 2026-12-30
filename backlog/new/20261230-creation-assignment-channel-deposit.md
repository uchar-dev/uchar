# creation-assignment-channel-deposit: bewaar §9.5-deponeringen uit toekenningen van een objectcreatie over generaties

Goal: herstel in `ref/` (`ref/lib/eval.ml`, `run_object_creation`) dat een §9.5-kanaaldeponering uit een lidtoekenning van een `ObjectCreation` (`EF-004` deling door leeg, `EF-005` deling door numeriek nul, `EF-031` wortel uit een negatief getal; `RUNTIME-SEMANTICS.md` ch. 5.5 en ch. 5.6) behouden blijft wanneer een volgende generatie dezelfde creatie op hetzelfde onderwerp opnieuw bezoekt. Nu evalueert generatie 1 de toekenningen bij het aanmaken van `oc<idx>::<subject>` en schrijft `over_subjects` de deponering via `World.close_evaluation` weg, waarna generatie 2 (die altijd draait om te toetsen of de generatielus tot rust is gekomen) op `SMap.mem label w.World.instances` de toekenningen overslaat en `World.close_evaluation` het eerdere `outcome` van `(form, subject)` overschrijft met alleen de deponeringen van `oc_condition` (zodat toekenningsdeponeringen verdwijnen, terwijl `opened_by` daar wél al expliciet hersteld wordt). `backends/clingo/` behoudt de deponering vandaag al; `backends/drools/` weigert deling en wortel in een lidtoekenning bij naam (`MEMBER_ASSIGNMENT_DIVISION`, `MEMBER_ASSIGNMENT_SQUARE_ROOT`).

Acceptance:
- Rood eerst, daarna groen: een worked example in `ref/test/test_ref.ml` met een `ObjectCreation` waarvan een lidtoekenning door nul respectievelijk door leeg deelt (en een geval met wortel uit een negatief getal), zowel in een enkelvoudige creatie als in een keten met meerdere generaties, toont dat het eindkanaal van `ref` de `EF-005`-, `EF-004`- en `EF-031`-feiten voor `(creatie, onderwerp)` bevat (en dat een deponering uit `oc_condition` niet dubbel telt).
- Een rechtenvrije Jutterswet-golden onder `corpus/golden/` (vanuit `.rgs`) oefent een `ObjectCreation` met een deling door nul en door leeg in haar lidtoekenning uit: `ref` en `clingo` spelen dezelfde eindtoestand en hetzelfde §9.5-kanaal; voor `backends/drools/` staat de golden met reden op de weigerlijst van `scripts/check-drools.sh` (voorstel voor beschermd pad), tenzij een aparte kaart die weigering opheft.
- Volledige `make gates` (17/17) en `scripts/check-self-contained.sh` groen.

May touch:
- `ref/lib/eval.ml`, `ref/lib/world.ml` (indien nodig voor het bewaren van toekenningsuitkomsten), `ref/test/test_ref.ml`
- `corpus/golden/<nieuwe-golden>/`
- `scripts/check-drools.sh` (alleen als voorstel, voor de geregistreerde `MEMBER_ASSIGNMENT_DIVISION`-weigering)
- deze kaart in `backlog/`

Out of scope:
- het opheffen van `MEMBER_ASSIGNMENT_DIVISION` / `MEMBER_ASSIGNMENT_SQUARE_ROOT` in `backends/drools/` (eigen kaart indien gewenst)
- wijzigingen aan de normatieve tekst van `spec/RUNTIME-SEMANTICS.md` (tenzij bij oppakken blijkt dat ch. 5.5/5.6 verduidelijking behoeft; dan uitsluitend als voorstel)
