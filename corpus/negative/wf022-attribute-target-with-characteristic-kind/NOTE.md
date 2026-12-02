Violates WF-022 (`spec/IR-SPEC.md` ch. 3.1), the member-kind arm in its second
direction: a rule version declares `"kind": "characteristic"`, and its target
`meldloon` is an attribute of `Vondst`.

    WF-022 FAIL /rules/rules/0/versions/0/target: a rule version of kind
    'characteristic' attributes a characteristic, so its target MUST name one,
    and 'meldloon' is an attribute of 'Vondst'

**Why `kind` decides the member kind.** `RuleVersion.kind` is a required core
field (`attribute` | `characteristic` | `initialisation`), while
`RuleVersion.presentation` is pure optional presentation metadata on
`attribute` versions only. A `characteristic` version attributes a
characteristic; its target MUST therefore name a declared characteristic of
the subject type.

**The document.** `corpus/golden/jutterswet-meldloon/ir.json` with the first
rule version's `"kind": "attribute"` and `"presentation": "calculation"`
replaced by `"kind": "characteristic"`.

The sister witness `wf022-characteristic-target-with-attribute-kind` pins the
other direction.
