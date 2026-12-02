Violates WF-022 (`spec/IR-SPEC.md` ch. 3.1), the arm on an ambiguous target
name: the subject type `Jutter` declares `toelage` twice, once as an attribute
(a whole `Number`) and once as a characteristic, and a rule version writes
`toelage`.

    WF-022 FAIL /rules/rules/0/versions/0/target: target 'toelage'
    names both an attribute and a characteristic of 'Jutter': a rule target
    MUST resolve unambiguously to one member

Even with `RuleVersion.kind` explicit (`attribute` | `characteristic` |
`initialisation`), a rule target whose name is both an attribute and a
characteristic of the subject type (or its supertype chain; WF-002 admits the
pair across the two namespaces) is refused rather than silently disambiguated.

**The document.** `corpus/golden/anchor/jutterswet-toelagegronden/ir.json`,
the one document in the four zones that declares such a name, and carries no
rule writing it. The witness keeps its model, adds one rule
`toelage van een jutter` (`kind: "attribute"`, `presentation: "equation"`,
value `10`) and drops the six defaults groups: a rule on a defaults target is
WF-050's single-writer lift as well, so without them the report is the one
line above. The anchor is the arm's golden.
