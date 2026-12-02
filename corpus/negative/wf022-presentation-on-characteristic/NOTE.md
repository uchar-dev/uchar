Violates WF-022 (`spec/IR-SPEC.md` ch. 3.1), the `presentation`-outside-`attribute`
arm on a `characteristic` rule version: the rule version carries `"kind": "characteristic"`
together with `"presentation": "equation"`.

    WF-022 FAIL /rules/rules/0/versions/0/presentation: presentation on a
    'characteristic' rule version: a presentation tag stands only on an
    'attribute' rule version

`RuleVersion.presentation` (`equation` | `calculation`) is an optional
presentation tag allowed only on an `attribute` rule version. The schema and
every executor loader refuse this combination too; the verifier loader accepts
it so WF-022 reports the exact key and pointer.

**The document.** `corpus/golden/jutterswet-penningdrempel/ir.json` with one
field added after `"kind": "characteristic"`: `"presentation": "equation"`.

The sister witness `wf022-presentation-on-initialisation` pins the
`initialisation` kind.
