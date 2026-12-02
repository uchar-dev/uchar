Violates WF-022 (`spec/IR-SPEC.md` ch. 3.1), the `presentation`-outside-`attribute`
arm on an `initialisation` rule version: the second rule version carries
`"kind": "initialisation"` together with `"presentation": "calculation"`.

    WF-022 FAIL /rules/rules/1/versions/0/presentation: presentation on a
    'initialisation' rule version: a presentation tag stands only on an
    'attribute' rule version

`RuleVersion.presentation` (`equation` | `calculation`) is an optional
presentation tag allowed only on an `attribute` rule version. The schema and
every executor loader refuse this combination too; the verifier loader accepts
it so WF-022 reports the exact key and pointer.

**The document.** `corpus/golden/anchor/jutterswet-waardering-v0vorm/ir.json`
with one field added after `"kind": "initialisation"` on the second rule:
`"presentation": "calculation"`.

The sister witness `wf022-presentation-on-characteristic` pins the
`characteristic` kind.
