Violates WF-022 (`spec/IR-SPEC.md` ch. 3.1), the member-kind arm in its first
direction: a rule version declares `"kind": "attribute"` (without any
`presentation` tag), and its target `penninggerechtigd` is a characteristic of
`Jutter`.

    WF-022 FAIL /rules/rules/0/versions/0/target: a rule version of kind
    'attribute' writes an attribute, so its target MUST name one, and
    'penninggerechtigd' is a characteristic of 'Jutter'

**Why `kind` alone decides the member kind.** `RuleVersion.kind` is a required
core field (`attribute` | `characteristic` | `initialisation`), while
`RuleVersion.presentation` is pure optional presentation metadata. Omitting
`presentation` here proves that `kind: "attribute"` itself enforces the
attribute-target obligation, independent of whether a presentation tag is
present.

**The document.** `corpus/golden/jutterswet-penningdrempel/ir.json` — one
rule, one version, a characteristic target — with `"kind": "characteristic"`
replaced by `"kind": "attribute"`.

The sister witness `wf022-attribute-target-with-characteristic-kind` pins the
other direction.
