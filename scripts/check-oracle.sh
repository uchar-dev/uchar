#!/bin/sh
# Gate 5: the oracle — the reference interpreter (ref/) replays every
# corpus case (PLAN section 8: "an interpreter replay of each corpus case
# must pass").
#
# Four checks:
#   1. ref/ builds (the OCaml workspace, scripts/lib/ocaml-build.sh, which
#      also builds the ir_v0 loader it links against);
#   2. ref/'s OWN test suite (ref/test/test_ref.ml) runs green with a
#      non-zero, floored example count — see below;
#   3. every corpus/golden/**/case*.json replays exactly: the runner loads
#      the sibling ir.json and the case file, evaluates to the fixpoint,
#      and compares every expectation exactly (exit 0); any mismatch or
#      load error turns the gate red with the runner's report;
#   4. goldens that have no case file yet are listed explicitly — they are
#      not replayed and must never look green. An empty case set is a
#      failure, never silently green;
#   5. preservation with complete knowledge (RUNTIME-SEMANTICS ch. 1.5, "The
#      two requirements"): every golden whose document does not carry
#      inferFromEmpty, with the property added in a copy and every input
#      member complete (`runner --closed-inputs`), plays its own cases — see
#      below;
#   6. monotonicity (the same section): per golden that check 5 carries or
#      that carries the property itself, per case and per open input member
#      the case gives, the end state without that input keeps every outcome
#      of the end state with it, without exception — see below.
#
# With explicit arguments (ir.json case.json) it replays just that pair.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 2

if [ ! -d ref ]; then
    echo 'FAIL: ref/ not found' >&2
    exit 2
fi

# Locate dune; fall back to the opam environment when it is not on PATH.
if ! command -v dune >/dev/null 2>&1; then
    if command -v opam >/dev/null 2>&1; then
        eval "$(opam env)" || exit 2
    fi
fi
if ! command -v dune >/dev/null 2>&1; then
    echo 'FAIL: need dune (OCaml). Install via opam: opam install dune yojson zarith' >&2
    exit 2
fi

# check 1: build (the OCaml workspace: ref/ plus the ir_v0 library).
. scripts/lib/ocaml-build.sh
if ! ensure_ocaml; then
    echo 'check-oracle: FAIL (build)' >&2
    exit 1
fi
BIN=_build/default/ref/bin/runner.exe

# --- monotone floors (maintainer decision 2026-09-09) --------------------------------------------
# Lower bounds, never equalities: they catch SHRINK — the suite that quietly runs half — while
# growth needs no bump, so an ordinary corpus card touches no protected script. Raised deliberately,
# at an occasion. Accepted weakness, recorded rather than hidden: a count that stays equal while its
# content shifted passes; the name-carrying lists are what cover that direction. A deliberate
# removal lowers the floor in the same commit.
EXPECTED_MIN_EXAMPLES=4800  # 2026-11-27: measured 4808 (ref/test/test_ref.ml worked examples, raised from 489 with card open-to-many-roles)
EXPECTED_MIN_CASES=427      # 2026-09-10: measured 427 (corpus/golden/**/case*.json)
EXPECTED_MIN_PRESERVED_GOLDENS=279  # 2026-11-22: measured 279 (check 5: goldens whose forms ref carries strictly, the folds over a set, the quantifier fold, the defaults group, the creations off a cycle and the IfThenElse among them; 280 before jutterswet-grens-per-jutter, whose Lets are read in the filter and the matrix of a quantifier fold, was refused as let-in-composite)
EXPECTED_MIN_PRESERVED_CASES=782    # 2026-11-22: measured 782 (check 5: their case files; 784 before that golden's two)

# check 5's own red row: a golden on which the copy with the property and WITHOUT --closed-inputs gives another
# outcome than the case expects. Measured 2026-11-21: jutterswet-leeg-deeltal case1-leeg-deeltal, an open bonus as the
# dividend, "V1.loon = leeg, expected 0". Where that copy plays the golden's every case, the leg could not tell the
# strict reading from the ordinary one, and the gate fails.
PRESERVATION_MUTANT=jutterswet-leeg-deeltal

EXPECTED_MIN_MONOTONE_RUNS=3600     # 2026-11-27: measured 3609 (check 6: runs without one input compared with the case), raised from 2652 with card open-to-many-roles: rolesClosed entries and openable unclosed non-reciprocal links across both 0..1 and 0..n roles are dropped individually; previously 2652 (2026-11-23, raised from 2226 with card one-empty, part 2)

# check 6's own red row: a run whose member left out is not open without its value, compared all the same, must lose
# an outcome. Measured 2026-11-23: jutterswet-volledig-gegeven case2 without the toeslag of V1, which is declared
# complete: without its value it is settled leeg, and the uitbetaling 55 becomes 50. Where it keeps every outcome, the
# comparison could not see a change, and the gate fails.
MONOTONE_MUTANT='jutterswet-volledig-gegeven/case2-bijslag-open.json|attribute|V1|toeslag'

# check 6: the runs whose difference is a gap of RUNTIME-SEMANTICS ch. 1.5 rather than a fault of ref, one per line,
# '<golden>/<case file>|<attribute or characteristic>|<object>|<member>|<reason>', the input "-" for a case whose run
# with every input it gives already faults. Empty: every run the leg compares keeps every outcome. Stale-failing in
# both directions: a listed run that keeps every outcome, or that is not compared, fails.
MONOTONE_GAPS=''

if [ "$#" -eq 2 ]; then
    exec "$BIN" "$1" "$2"
fi

# check 2: ref/'s own test suite. Until 2026-09-10 NO gate ran it, while it carries the worked
# examples RUNTIME-SEMANTICS.md owes each of its clauses (CLAUDE.md, Spec discipline) — spec
# artifacts whose executor was unguarded. It is run here, in the gate that already owns ref/ and
# already builds it, exactly the way gate 6 runs the clingo backend's own suite: run it, demand a
# count line, floor the count. The workspace build above already produces the exe.
# It sits BELOW the two-argument branch on purpose: that form replays one pair for a person
# debugging it, and making that pay for the whole suite is a cost with no gate value.
SUITE_BIN=_build/default/ref/test/test_ref.exe
[ -x "$SUITE_BIN" ] || { echo "FAIL: ref suite binary missing at $SUITE_BIN after the build" >&2; exit 1; }
if ! SUITE_OUT=$("$SUITE_BIN" 2>&1); then
    echo "$SUITE_OUT" >&2
    echo 'check-oracle: FAIL (ref test suite)' >&2
    exit 1
fi
SUITE_N=$(printf '%s' "$SUITE_OUT" | sed -n 's/^test_ref: all \([0-9][0-9]*\) worked examples pass$/\1/p' | tail -1)
if [ -z "$SUITE_N" ]; then
    echo "$SUITE_OUT" >&2
    echo 'FAIL: the ref suite printed no "all N worked examples pass" line — it did not run (a silent green is not green)' >&2
    exit 1
fi
if [ "$SUITE_N" -lt "$EXPECTED_MIN_EXAMPLES" ]; then
    echo "FAIL: the ref suite ran $SUITE_N worked examples, but EXPECTED_MIN_EXAMPLES pins at least $EXPECTED_MIN_EXAMPLES — the suite shrank (a deliberately dropped example lowers the floor in the same commit)" >&2
    exit 1
fi

status=0
list=$(mktemp) || exit 2
trap 'rm -f "$list"' EXIT

# check 3: every case replays exactly.
n_cases=0
find corpus/golden -name 'case*.json' 2>/dev/null | sort > "$list"
while IFS= read -r case; do
    n_cases=$((n_cases + 1))
    ir=$(dirname "$case")/ir.json
    if [ ! -f "$ir" ]; then
        echo "FAIL: $case has no sibling ir.json" >&2
        status=1
        continue
    fi
    if ! out=$("$BIN" "$ir" "$case" 2>&1); then
        printf 'FAIL: %s does not replay:\n%s\n' "$case" "$out" >&2
        status=1
    fi
done < "$list"

if [ "$n_cases" -eq 0 ]; then
    echo 'FAIL: no case files under corpus/golden — the oracle has nothing to replay' >&2
    exit 1
fi
# The floor on the green zone's case files. Gate 4 sees the same files plus the red zone's, but its
# total is the sum of two zones, so a golden case traded for a red one keeps it equal — the floor
# per zone (here, and gate 8 for corpus/red) is strictly stronger and is where they live.
if [ "$n_cases" -lt "$EXPECTED_MIN_CASES" ]; then
    echo "FAIL: $n_cases golden case(s) replayed, but EXPECTED_MIN_CASES pins at least $EXPECTED_MIN_CASES — the green corpus shrank (a deliberate removal lowers the floor in the same commit)" >&2
    exit 1
fi

# check 4: goldens without any case file are listed, never silently green.
# Every directory holding an ir.json, at any depth: the anchor goldens sit one level below the rest.
uncovered=''
for f in $(find corpus/golden -name ir.json | sort); do
    d=${f%ir.json}
    if ! ls "${d}"case*.json >/dev/null 2>&1; then
        uncovered="$uncovered ${d%/}"
    fi
done

# check 5: preservation with complete knowledge (RUNTIME-SEMANTICS ch. 1.5). Where nothing is open, the reading
# that infers nothing from an empty value is the reading of ch. 1.2-1.4: ref builds it so (one evaluator, the
# property read only where it decides which absent input is open), and this check holds it on the corpus. Per golden
# with case files whose document does not carry inferFromEmpty, a copy with `"inferFromEmpty": false` directly after
# `format` replays every case file of the golden with `runner --closed-inputs` (every input member complete), against
# the case's own expectations. A golden whose copy ref refuses (REF-014, a form whose strict reading it does not carry
# yet) is counted per form, the first the refusal names, and does not fail; every other case must play, and one that
# does not fails by name with the runner's report, and so does a golden whose cases partly play and partly refuse. A
# golden that carries the property already is not part of the check: its cases pin the strict reading, and check 3
# plays them. The red row: the copy of PRESERVATION_MUTANT without --closed-inputs must miss at least one of its cases.
# The copies and the replays run in a directory of their own, one runner per core (scripts/lib/parallel.sh), and are
# judged in corpus order.
. scripts/lib/parallel.sh
work=$(mktemp -d) || exit 2
trap 'rm -f "$list"; rm -rf "$work"' EXIT
if ! procs=$(parallel_jobs 1); then
    echo 'check-oracle: FAIL (no number of processes for the preservation replays; the parallel line above says why)' >&2
    exit 1
fi
find corpus/golden -name 'case*.json' 2>/dev/null | sort > "$list"
if ! python3 -I - "$list" "$work" "$PRESERVATION_MUTANT" <<'PYEOF'
import collections, json, os, sys

list_path, work, mutant = sys.argv[1:4]
by_golden = collections.OrderedDict()
for line in open(list_path, encoding="utf-8"):
    case = line.rstrip("\n")
    if case:
        by_golden.setdefault(os.path.dirname(case), []).append(case)
with open(os.path.join(work, "tasks.tsv"), "w", encoding="utf-8") as tasks, \
        open(os.path.join(work, "strict.txt"), "w", encoding="utf-8") as strict:
    for n, (golden, cases) in enumerate(by_golden.items(), 1):
        name = os.path.relpath(golden, "corpus/golden")
        with open(os.path.join(golden, "ir.json"), encoding="utf-8") as f:
            doc = json.load(f, object_pairs_hook=collections.OrderedDict)
        if "inferFromEmpty" in doc:
            strict.write(name + "\n")
            continue
        copy = collections.OrderedDict()
        for k, v in doc.items():
            copy[k] = v
            if k == "format":
                copy["inferFromEmpty"] = False
        if "inferFromEmpty" not in copy:
            sys.exit("check-oracle: FAIL — %s/ir.json has no format key to put inferFromEmpty after" % golden)
        os.makedirs(os.path.join(work, "docs", str(n)))
        path = os.path.join(work, "docs", str(n), "ir.json")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(copy, f, ensure_ascii=False)
        for m, case in enumerate(cases, 1):
            tasks.write("p%d.%d\tclosed\t%s\t%s\t%s\n" % (n, m, name, path, case))
            if name == mutant:
                tasks.write("m%d.%d\topen\t%s\t%s\t%s\n" % (n, m, name, path, case))
PYEOF
then
    echo 'check-oracle: FAIL (preservation: the strict copies could not be written)' >&2
    exit 1
fi
tab=$(printf '\t')
mkdir "$work/run" || exit 2
while IFS="$tab" read -r key mode _name copy case; do
    if [ "$mode" = closed ]; then
        parallel_task "$work/run" "$key" out "$BIN" --closed-inputs "$copy" "$case"
    else
        parallel_task "$work/run" "$key" out "$BIN" "$copy" "$case"
    fi
done < "$work/tasks.tsv"
if ! parallel_run "$work/run" "$procs"; then
    echo 'check-oracle: FAIL (parallel_run failed over the preservation replays; the parallel line above says why)' >&2
    exit 1
fi
if ! preserved=$(python3 -I - "$work" "$PRESERVATION_MUTANT" "$EXPECTED_MIN_PRESERVED_GOLDENS" \
        "$EXPECTED_MIN_PRESERVED_CASES" <<'PYEOF'
import collections, os, re, sys

work, mutant = sys.argv[1], sys.argv[2]
min_goldens, min_cases = int(sys.argv[3]), int(sys.argv[4])
refusal = re.compile(r"^EVALUATION FAULT: REF-014: .* for the ([a-z-]+): it is refused")
problems = []
golden_cases = collections.OrderedDict()
mutant_runs = []
for line in open(os.path.join(work, "tasks.tsv"), encoding="utf-8"):
    key, mode, name, _copy, case = line.rstrip("\n").split("\t")
    run = os.path.join(work, "run", key)
    with open(run + ".rc", encoding="utf-8") as f:
        rc = f.read().strip()
    with open(run + ".out", encoding="utf-8") as f:
        out = f.read()
    if rc == "0" and out.startswith("oracle: PASS"):
        verdict = ("equal", "")
    else:
        m = refusal.match(out)
        verdict = ("refused", m.group(1)) if rc == "1" and m else ("other", out.strip().replace("\n", " | "))
    if mode == "closed":
        golden_cases.setdefault(name, []).append((case, verdict))
    else:
        mutant_runs.append((case, verdict))
carried, cases, forms = 0, 0, collections.Counter()
for name, results in golden_cases.items():
    kinds = {v[0] for _, v in results}
    if kinds == {"refused"}:
        forms[results[0][1][1]] += 1
        continue
    if "refused" in kinds:
        problems.append("%s: the copy with the property refuses some cases and plays others — the refusal of a "
                        "document is all its cases' or none" % name)
        continue
    carried += 1
    for case, (kind, detail) in results:
        cases += 1
        if kind != "equal":
            problems.append("%s does not keep its expectation with the property and every input member complete: %s"
                            % (case, detail))
if mutant not in golden_cases or {v[0] for _, v in golden_cases[mutant]} != {"equal"}:
    problems.append("PRESERVATION_MUTANT %s is no golden the check carries — its red row reads nothing" % mutant)
elif not mutant_runs:
    problems.append("PRESERVATION_MUTANT %s ran no case without --closed-inputs" % mutant)
elif all(kind == "equal" for _, (kind, _d) in mutant_runs):
    problems.append("the red row: the copy of %s with the property and without --closed-inputs plays all %d of its "
                    "cases, so the check cannot tell the strict reading from the ordinary one" % (mutant, len(mutant_runs)))
if carried < min_goldens:
    problems.append("%d golden(s) carried, but EXPECTED_MIN_PRESERVED_GOLDENS pins at least %d" % (carried, min_goldens))
if cases < min_cases:
    problems.append("%d case(s) carried, but EXPECTED_MIN_PRESERVED_CASES pins at least %d" % (cases, min_cases))
if problems:
    sys.stderr.write("".join("check-oracle: FAIL (preservation) — %s\n" % p for p in problems))
    sys.exit(1)
strict = [l.strip() for l in open(os.path.join(work, "strict.txt"), encoding="utf-8") if l.strip()]
missed = sum(1 for _, (kind, _d) in mutant_runs if kind != "equal")
print("preservation with complete knowledge: %d goldens and %d cases play, floors %d and %d; %d goldens refused per "
      "form (%s); %d carrying the property already, played by check 3 (%s); red row: %s misses %d of %d cases without "
      "--closed-inputs" % (carried, cases, min_goldens, min_cases, sum(forms.values()),
                           ", ".join("%s %d" % f for f in sorted(forms.items(), key=lambda x: (-x[1], x[0]))),
                           len(strict), ", ".join(strict) or "none", mutant, missed, len(mutant_runs)))
PYEOF
); then
    status=1
fi

# check 6: monotonicity (RUNTIME-SEMANTICS ch. 1.5, "The two requirements"): giving an open input member a value —
# stating that it has no value (`attributesEmpty`), does not hold (`characteristicsAbsent`), has no link on a
# non-reciprocal to-one role (`rolesEmpty`), or is closed on a non-reciprocal to-many role (`rolesClosed`), or
# supplying a link on a non-reciprocal fact type both of whose directed role positions on the linked instances are
# openable and unclosed input roles — adds outcomes and changes none, without exception. A link where at least one
# end is declared `complete: true`, written by a creation on its instance's type, or (for a `many: true` end) closed in
# `rolesClosed` on its instance is not left out: dropping a link while `rolesClosed` or `complete: true` holds the
# `to-many` end shrinks a closed collection, whereas when both ends are openable and unclosed leaving the link out
# leaves both directed role positions open. Per golden that check 5 carries (every case of its strict copy plays) and per golden
# that carries the property itself, per case file and per input the case gives, the case without that input
# runs beside the case as it is, both with `runner --end-state`: the end state of ch. 5.12a with its open members and
# open relations.
cat > "$work/mono_lib.py" <<'PYLIB'
def norm(s):
    return " ".join(s.split()).lower()


def quote(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def chain(doc, otype):
    types = {norm(o["name"]): o for o in doc["model"]["objectTypes"]}
    out, t = [], norm(otype)
    while t is not None:
        if t not in types or types[t] in out:
            raise ValueError("no object type %r, or a cycle of supertypes through it" % t)
        out.append(types[t])
        t = norm(types[t]["supertype"]) if "supertype" in types[t] else None
    return out


def subtype_of(doc, sub, sup):
    return bool(sub and sup) and norm(sup) in {norm(o["name"]) for o in chain(doc, sub)}


def role_matches(r, key):
    names = {norm(r["name"])}
    if "plural" in r and r["plural"]:
        names.add(norm(r["plural"]))
    return norm(key) in names


def resolve_role_ft(doc, otype, key):
    hits = []
    for ft in doc["model"].get("factTypes", []):
        roles = ft["roles"]
        if len(roles) == 2 and not ft.get("reciprocal"):
            r0, r1 = roles
            if subtype_of(doc, otype, r0["objectType"]) and role_matches(r1, key):
                hits.append((ft, 1, r1, r0))
            if subtype_of(doc, otype, r1["objectType"]) and role_matches(r0, key):
                hits.append((ft, 0, r0, r1))
        elif len(roles) == 1 and ft.get("reciprocal"):
            r = roles[0]
            if subtype_of(doc, otype, r["objectType"]) and role_matches(r, key):
                hits.append((ft, 0, r, r))
    if len(hits) != 1:
        raise ValueError("role key %r from %s resolved to %d roles" % (key, otype, len(hits)))
    return hits[0]


def written_role_on(doc, otype, ft, far):
    ft_n, far_n = norm(ft["name"]), norm(far["name"])
    for oc in doc["rules"].get("objectCreations", []):
        for v in oc["versions"]:
            subj, created = v.get("subject"), v.get("createdType")
            if not subtype_of(doc, otype, subj):
                continue
            if "connectingRole" in v:
                rb = v["connectingRole"]
                if norm(rb["factType"]) == ft_n and norm(rb["role"]) == far_n:
                    return True
            elif subj and created:
                blocked, cands = False, []
                for ft_c in doc["model"].get("factTypes", []):
                    rs = ft_c["roles"]
                    if len(rs) == 2 and not ft_c.get("reciprocal"):
                        a, b = rs
                        if norm(subj) == norm(created):
                            if subtype_of(doc, subj, a["objectType"]) and subtype_of(doc, subj, b["objectType"]):
                                blocked = True
                        elif subtype_of(doc, subj, a["objectType"]) and subtype_of(doc, created, b["objectType"]):
                            cands.append((ft_c, b))
                        elif subtype_of(doc, subj, b["objectType"]) and subtype_of(doc, created, a["objectType"]):
                            cands.append((ft_c, a))
                    elif len(rs) == 1 and ft_c.get("reciprocal") and norm(subj) == norm(created):
                        if subtype_of(doc, subj, rs[0]["objectType"]):
                            cands.append((ft_c, rs[0]))
                if not blocked and len(cands) == 1:
                    ft_c, bound = cands[0]
                    if norm(ft_c["name"]) == ft_n and norm(bound["name"]) == far_n:
                        return True
    for fc in doc["rules"].get("factCreations", []):
        for v in fc["versions"]:
            if norm(v["factType"]) != ft_n:
                continue
            if role_matches(far, v["targetRole"]) and subtype_of(doc, otype, v.get("anchor")):
                return True
            t_roles = [r for r in ft["roles"] if norm(r["name"]) == norm(v["targetRole"])]
            if len(t_roles) == 1 and role_matches(far, v["anchorRole"]) and subtype_of(doc, otype, t_roles[0]["objectType"]):
                return True
    return False


def role_standing(doc, otype, ft, far):
    if ft.get("reciprocal"):
        return "closed"
    if written_role_on(doc, otype, ft, far):
        return "derived"
    if far.get("complete") is True:
        return "complete"
    return "input"


def open_link_line(ft_name, r0, r1, pos, label):
    if pos == 1:
        return "link %s %s %s %s open" % (quote(ft_name), quote(r0), quote(label), quote(r1))
    return "link %s %s open %s %s" % (quote(ft_name), quote(r0), quote(r1), quote(label))
PYLIB
if ! python3 -I - "$list" "$work" <<'PYEOF'
import collections, copy, json, os, sys

list_path, work = sys.argv[1:3]
sys.path.insert(0, work)
from mono_lib import norm, resolve_role_ft, role_standing

by_golden = collections.OrderedDict()
for line in open(list_path, encoding="utf-8"):
    case = line.rstrip("\n")
    if case:
        by_golden.setdefault(os.path.dirname(case), []).append(case)
# the goldens check 5 carries: every case of the strict copy plays
closed = collections.OrderedDict()
for line in open(os.path.join(work, "tasks.tsv"), encoding="utf-8"):
    key, mode, name, copy_path, case = line.rstrip("\n").split("\t")
    if mode != "closed":
        continue
    run = os.path.join(work, "run", key)
    ok = open(run + ".rc").read().strip() == "0" and open(run + ".out").read().startswith("oracle: PASS")
    entry = closed.setdefault(name, [copy_path, True])
    entry[1] = entry[1] and ok
strict = [l.strip() for l in open(os.path.join(work, "strict.txt"), encoding="utf-8") if l.strip()]


def drop_list_member(c, i, field, target):
    inst = c["input"]["instances"][i]
    inst[field] = [x for x in inst[field] if norm(x) != target]


def role_slot(doc, otype, r):
    ft, pos, _, _ = resolve_role_ft(doc, otype, r)
    return (norm(ft["name"]), pos)


def drop_role_field(doc, c, i, otype, field, slot):
    inst = c["input"]["instances"][i]
    inst[field] = [x for x in inst[field] if role_slot(doc, otype, x) != slot]


def drop_link(doc, c, ft_n, ai, ao, al, bi, bo, bl):
    for idx, otype, want_pos, target in ((ai, ao, 1, bl), (bi, bo, 0, al)):
        roles = c["input"]["instances"][idx].get("roles") or {}
        for k in list(roles):
            ft, pos, _, _ = resolve_role_ft(doc, otype, k)
            if norm(ft["name"]) == ft_n and pos == want_pos:
                rest = [x for x in roles[k] if x != target]
                if rest:
                    roles[k] = rest
                else:
                    roles.pop(k)


def drop_inputs(doc, case):
    out = []
    by_label = {inst["label"]: (idx, inst["objectType"]) for idx, inst in enumerate(case["input"]["instances"])}
    closed_slots = {
        inst["label"]: {role_slot(doc, inst["objectType"], r) for r in (inst.get("rolesClosed") or [])}
        for inst in case["input"]["instances"]
    }
    for i, inst in enumerate(case["input"]["instances"]):
        label, otype = inst["label"], inst["objectType"]
        for a in (inst.get("attributes") or {}):
            out.append(("attribute", label, a,
                        lambda c, i=i, a=a: c["input"]["instances"][i]["attributes"].pop(a)))
        seen_empty = set()
        for a in (inst.get("attributesEmpty") or []):
            na = norm(a)
            if na in seen_empty:
                continue
            seen_empty.add(na)
            out.append(("attribute", label, a,
                        lambda c, i=i, na=na: drop_list_member(c, i, "attributesEmpty", na)))
        for field, kind in (("rolesEmpty", "roleEmpty"), ("rolesClosed", "roleClosed")):
            seen_roles = set()
            for r in (inst.get(field) or []):
                slot = role_slot(doc, otype, r)
                if slot in seen_roles:
                    continue
                seen_roles.add(slot)
                out.append((kind, label, r,
                            lambda c, doc=doc, i=i, otype=otype, field=field, slot=slot:
                            drop_role_field(doc, c, i, otype, field, slot)))
        for field in ("characteristics", "characteristicsAbsent"):
            seen = set()
            for k in (inst.get(field) or []):
                nk = norm(k)
                if nk in seen:
                    continue
                seen.add(nk)
                out.append(("characteristic", label, k,
                            lambda c, i=i, field=field, nk=nk: drop_list_member(c, i, field, nk)))
    seen_links = set()
    for inst in case["input"]["instances"]:
        label, otype = inst["label"], inst["objectType"]
        for rkey, targets in (inst.get("roles") or {}).items():
            ft, pos, _, _ = resolve_role_ft(doc, otype, rkey)
            if ft.get("reciprocal") or len(ft["roles"]) != 2:
                continue
            r0, r1 = ft["roles"]
            ft_n = norm(ft["name"])
            for t in targets:
                a_label, b_label = (label, t) if pos == 1 else (t, label)
                ai, ao = by_label[a_label]
                bi, bo = by_label[b_label]
                canon = (ft_n, a_label, b_label)
                if canon in seen_links:
                    continue
                seen_links.add(canon)
                a_open = role_standing(doc, ao, ft, r1) == "input" and not (r1["many"] and (ft_n, 1) in closed_slots[a_label])
                b_open = role_standing(doc, bo, ft, r0) == "input" and not (r0["many"] and (ft_n, 0) in closed_slots[b_label])
                if a_open and b_open:
                    out.append(("link", a_label, json.dumps([ft["name"], b_label]),
                                lambda c, doc=doc, ft_n=ft_n, ai=ai, ao=ao, al=a_label, bi=bi, bo=bo, bl=b_label:
                                drop_link(doc, c, ft_n, ai, ao, al, bi, bo, bl)))
    return out


sample_doc = {
    "model": {
        "objectTypes": [{"name": "Vondst", "attributes": [], "characteristics": []},
                        {"name": "Jutter", "attributes": [], "characteristics": []},
                        {"name": "Rapport", "attributes": [], "characteristics": []},
                        {"name": "Dossier", "attributes": [], "characteristics": []}],
        "factTypes": [
            {"name": "vangst", "reciprocal": False,
             "roles": [{"name": "vinder", "plural": "vinders", "objectType": "Jutter", "many": False},
                       {"name": "vondst", "plural": "vondsten", "objectType": "Vondst", "many": True}]},
            {"name": "rapportage", "reciprocal": False,
             "roles": [{"name": "vondst", "objectType": "Vondst", "many": False},
                       {"name": "rapport", "objectType": "Rapport", "many": False}]},
            {"name": "dossiervoering", "reciprocal": False,
             "roles": [{"name": "houder", "objectType": "Jutter", "many": False},
                       {"name": "dossier", "objectType": "Dossier", "many": False, "complete": True}]}]},
    "rules": {}}
sample_case = {"input": {"instances": [
    {"label": "V1", "objectType": "Vondst",
     "attributes": {"gewicht": {"number": "10"}},
     "attributesEmpty": ["ophaalwens", "Ophaalwens"],
     "roles": {"rapport": ["R1"]},
     "rolesEmpty": ["vinder", "Vinder", "vinders"],
     "characteristics": ["gemeld"],
     "characteristicsAbsent": ["drijfhout", "Drijfhout"]},
    {"label": "J1", "objectType": "Jutter",
     "attributes": {}, "roles": {"vondsten": ["V2"], "dossier": ["D1"]}, "characteristics": []},
    {"label": "J2", "objectType": "Jutter",
     "attributes": {}, "roles": {"vondsten": ["V3"]}, "rolesClosed": ["vondst", "vondsten"], "characteristics": []},
    {"label": "V2", "objectType": "Vondst", "attributes": {}, "roles": {}, "characteristics": []},
    {"label": "V3", "objectType": "Vondst", "attributes": {}, "roles": {}, "characteristics": []},
    {"label": "R1", "objectType": "Rapport", "attributes": {}, "roles": {"vondst": ["V1"]}, "characteristics": []},
    {"label": "D1", "objectType": "Dossier", "attributes": {}, "roles": {}, "characteristics": []}]}}
got_drops = []
for kind, label, member, drop in drop_inputs(sample_doc, sample_case):
    sample_copy = copy.deepcopy(sample_case)
    drop(sample_copy)
    inst0 = sample_copy["input"]["instances"][0]
    inst1 = sample_copy["input"]["instances"][1]
    inst2 = sample_copy["input"]["instances"][2]
    inst5 = sample_copy["input"]["instances"][5]
    got_drops.append((kind, label, member, list(inst0["attributes"]), list(inst0["attributesEmpty"]),
                      dict(inst0["roles"]), list(inst0["rolesEmpty"]), dict(inst1["roles"]),
                      dict(inst2["roles"]), list(inst2["rolesClosed"]), dict(inst5["roles"]),
                      list(inst0["characteristics"]), list(inst0["characteristicsAbsent"])))
want_drops = [
    ("attribute", "V1", "gewicht", [], ["ophaalwens", "Ophaalwens"], {"rapport": ["R1"]}, ["vinder", "Vinder", "vinders"], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {"vondst": ["V1"]}, ["gemeld"], ["drijfhout", "Drijfhout"]),
    ("attribute", "V1", "ophaalwens", ["gewicht"], [], {"rapport": ["R1"]}, ["vinder", "Vinder", "vinders"], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {"vondst": ["V1"]}, ["gemeld"], ["drijfhout", "Drijfhout"]),
    ("roleEmpty", "V1", "vinder", ["gewicht"], ["ophaalwens", "Ophaalwens"], {"rapport": ["R1"]}, [], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {"vondst": ["V1"]}, ["gemeld"], ["drijfhout", "Drijfhout"]),
    ("characteristic", "V1", "gemeld", ["gewicht"], ["ophaalwens", "Ophaalwens"], {"rapport": ["R1"]}, ["vinder", "Vinder", "vinders"], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {"vondst": ["V1"]}, [], ["drijfhout", "Drijfhout"]),
    ("characteristic", "V1", "drijfhout", ["gewicht"], ["ophaalwens", "Ophaalwens"], {"rapport": ["R1"]}, ["vinder", "Vinder", "vinders"], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {"vondst": ["V1"]}, ["gemeld"], []),
    ("roleClosed", "J2", "vondst", ["gewicht"], ["ophaalwens", "Ophaalwens"], {"rapport": ["R1"]}, ["vinder", "Vinder", "vinders"], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, [], {"vondst": ["V1"]}, ["gemeld"], ["drijfhout", "Drijfhout"]),
    ("link", "V1", json.dumps(["rapportage", "R1"]), ["gewicht"], ["ophaalwens", "Ophaalwens"], {}, ["vinder", "Vinder", "vinders"], {"vondsten": ["V2"], "dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {}, ["gemeld"], ["drijfhout", "Drijfhout"]),
    ("link", "J1", json.dumps(["vangst", "V2"]), ["gewicht"], ["ophaalwens", "Ophaalwens"], {"rapport": ["R1"]}, ["vinder", "Vinder", "vinders"], {"dossier": ["D1"]}, {"vondsten": ["V3"]}, ["vondst", "vondsten"], {"vondst": ["V1"]}, ["gemeld"], ["drijfhout", "Drijfhout"]),
]
if got_drops != want_drops:
    sys.stderr.write("check-oracle: FAIL (monotonicity) — drop_inputs self-test got %r, want %r\n"
                     % (got_drops, want_drops))
    sys.exit(1)

os.makedirs(os.path.join(work, "mono", "cases"))
with open(os.path.join(work, "mono", "tasks.tsv"), "w", encoding="utf-8") as tasks:
    for n, (golden, cases) in enumerate(by_golden.items(), 1):
        name = os.path.relpath(golden, "corpus/golden")
        if name in strict:
            doc = os.path.join(golden, "ir.json")
        elif name in closed and closed[name][1]:
            doc = closed[name][0]
        else:
            continue
        with open(doc, encoding="utf-8") as f:
            ir_doc = json.load(f)
        for m, case_path in enumerate(cases, 1):
            case_file = os.path.basename(case_path)
            tasks.write("f%d.%d\t%s\t%s\t-\t%s\t%s\n" % (n, m, name, case_file, doc, case_path))
            with open(case_path, encoding="utf-8") as f:
                case = json.load(f, object_pairs_hook=collections.OrderedDict)
            for j, (kind, label, member, drop) in enumerate(drop_inputs(ir_doc, case), 1):
                reduced = copy.deepcopy(case)
                drop(reduced)
                path = os.path.join(work, "mono", "cases", "%d.%d.%d.json" % (n, m, j))
                with open(path, "w", encoding="utf-8") as f:
                    json.dump(reduced, f, ensure_ascii=False)
                tasks.write("v%d.%d.%d\t%s\t%s\t%s|%s|%s\t%s\t%s\n"
                            % (n, m, j, name, case_file, kind, label, member, doc, path))
PYEOF
then
    echo 'check-oracle: FAIL (monotonicity: the cases without one input could not be written)' >&2
    exit 1
fi
mkdir "$work/mono/run" || exit 2
while IFS="$tab" read -r key _name _case _what doc file; do
    parallel_task "$work/mono/run" "$key" out "$BIN" --end-state "$doc" "$file"
done < "$work/mono/tasks.tsv"
if ! parallel_run "$work/mono/run" "$procs"; then
    echo 'check-oracle: FAIL (parallel_run failed over the monotonicity runs; the parallel line above says why)' >&2
    exit 1
fi
if ! monotone=$(python3 -I - "$work" "$MONOTONE_MUTANT" "$MONOTONE_GAPS" "$EXPECTED_MIN_MONOTONE_RUNS" <<'PYEOF'
import collections, json, os, re, sys

work, mutant, gaps_text = sys.argv[1], sys.argv[2], sys.argv[3]
sys.path.insert(0, work)
from mono_lib import chain, norm, open_link_line, quote, resolve_role_ft, role_standing
min_runs = int(sys.argv[4])
problems = []

# --- the end state, read back (RUNTIME-SEMANTICS ch. 5.12a) ---
QUOTED = r'"(?:[^"\\]|\\.)*"'
NAME = r'(?:%s|«%s»\((?:[^()]|\([^()]*\))*\)#\d+)' % (QUOTED, QUOTED)
MEMBER = re.compile(r'^(attribute|characteristic) (%s) (%s)(?: (\[[^\]]*\]))?' % (NAME, QUOTED))
LINK = re.compile(r'^link (%s) (%s) (%s|open) (%s) (%s|open)$' % (QUOTED, QUOTED, NAME, QUOTED, NAME))
OBJECT = re.compile(r'^object (%s) ' % NAME)
MADE = re.compile(r'^«%s»\((.*)\)#\d+$' % QUOTED)


def member_key(line):
    # (kind, object, member, cell) of an attribute or characteristic line, else None
    m = MEMBER.match(line)
    return (m.group(1), m.group(2), m.group(3), m.group(4)) if m else None


def is_open(line):
    m = LINK.match(line)
    return (m is not None and "open" in (m.group(3), m.group(5))) or (line.endswith(" open") and member_key(line) is not None)


def open_on(reduced_set, m):
    # whether the end state [reduced_set] has the relation of the concrete link [m] open in both of its two role slots
    ft, r0, a, r1, b = m.group(1), m.group(2), m.group(3), m.group(4), m.group(5)
    return ("link %s %s %s %s open" % (ft, r0, a, r1) in reduced_set
            and "link %s %s open %s %s" % (ft, r0, r1, b) in reduced_set)


def lost(reduced, full):
    # the outcomes of the end state [reduced] that [full] does not keep
    out = []
    full_set = set(full)
    reduced_set = set(reduced)
    reduced_keys = {member_key(l): l for l in reduced if member_key(l)}
    objects = {OBJECT.match(l).group(1) for l in reduced if OBJECT.match(l)}

    def made_on_open(name):
        # a made object the reduced run lacks: made for an object of it on a relation open there, or for such a
        # made object in turn
        made = MADE.match(name)
        if not made:
            return False
        subject = made.group(1)
        if subject in objects:
            return any(
                m is not None and "open" in (m.group(3), m.group(5)) and subject in (m.group(3), m.group(5))
                for m in (LINK.match(l) for l in reduced)
            )
        return made_on_open(subject)

    for line in reduced:
        if not is_open(line) and line not in full_set:
            out.append("lost: " + line)
    for line in full:
        key = member_key(line)
        if key is not None and key[1] in objects:
            before = reduced_keys.get(key)
            if before is None:
                out.append("settled without the input, now: " + line)
            elif before != line and not is_open(before):
                out.append("changed: %s -> %s" % (before, line))
        m = LINK.match(line)
        if m and not is_open(line) and line not in reduced_set and not open_on(reduced_set, m) \
                and not any(o not in objects and made_on_open(o) for o in (m.group(3), m.group(5))):
            out.append("a link on no open relation: " + line)
        o = OBJECT.match(line)
        if o and o.group(1) not in objects and not made_on_open(o.group(1)):
            out.append("an object on no open relation: " + line)
    return out


# --- the comparison's own rows ---
V = 'attribute "V1" '
rows = [
    ("equal states keep everything", ['object "V1" "Vondst"', V + '"vindloon" 10'], ['object "V1" "Vondst"', V + '"vindloon" 10'], True),
    ("an open member may become a value", ['object "V1" "Vondst"', V + '"vindloon" open'], ['object "V1" "Vondst"', V + '"vindloon" 10'], True),
    ("an open member may become settled leeg", ['object "V1" "Vondst"', V + '"vindloon" open'], ['object "V1" "Vondst"'], True),
    ("settled leeg, then open", ['object "V1" "Vondst"'], ['object "V1" "Vondst"', V + '"vindloon" open'], False),
    ("a value lost", ['object "V1" "Vondst"', V + '"vindloon" 10'], ['object "V1" "Vondst"', V + '"vindloon" open'], False),
    ("a value changed", ['object "V1" "Vondst"', V + '"vindloon" 10'], ['object "V1" "Vondst"', V + '"vindloon" 5'], False),
    ("settled leeg, then a value", ['object "V1" "Vondst"'], ['object "V1" "Vondst"', V + '"vindloon" 10'], False),
    ("stands not to hold, then holds", ['object "V1" "Vondst"'], ['object "V1" "Vondst"', 'characteristic "V1" "kostbaar"'], False),
    ("an open characteristic may hold", ['object "V1" "Vondst"', 'characteristic "V1" "kostbaar" open'],
     ['object "V1" "Vondst"', 'characteristic "V1" "kostbaar"'], True),
    ("an open characteristic may stand not to hold", ['object "V1" "Vondst"', 'characteristic "V1" "kostbaar" open'],
     ['object "V1" "Vondst"'], True),
    ("a fact lost", ['channel "r" "V1" EF-005'], [], False),
    ("a fact added", [], ['channel "r" "V1" EF-005'], True),
    ("a link on an open relation (both role positions open)",
     ['object "J1" "Jutter"', 'object "V1" "Vondst"',
      'link "vangst" "jutter" "J1" "vondst" open', 'link "vangst" "jutter" open "vondst" "V1"'],
     ['object "J1" "Jutter"', 'object "V1" "Vondst"',
      'link "vangst" "jutter" "J1" "vondst" open', 'link "vangst" "jutter" "J1" "vondst" "V1"'], True),
    ("a link where only one role position was open",
     ['object "J1" "Jutter"', 'object "V1" "Vondst"', 'link "vangst" "jutter" "J1" "vondst" open'],
     ['object "J1" "Jutter"', 'object "V1" "Vondst"',
      'link "vangst" "jutter" "J1" "vondst" open', 'link "vangst" "jutter" "J1" "vondst" "V1"'], False),
    ("a 1:1 link resolving both open ends",
     ['object "V1" "Vondst"', 'object "R1" "Rapport"',
      'link "rapportage" "vondst" "V1" "rapport" open', 'link "rapportage" "vondst" open "rapport" "R1"'],
     ['object "V1" "Vondst"', 'object "R1" "Rapport"', 'link "rapportage" "vondst" "V1" "rapport" "R1"'], True),
    ("a self-relation link on the closed direction (slot mismatch)",
     ['object "V1" "Vergunning"', 'object "V2" "Vergunning"',
      'link "opvolging" "vorige" open "volgende" "V1"'],
     ['object "V1" "Vergunning"', 'object "V2" "Vergunning"',
      'link "opvolging" "vorige" open "volgende" "V1"',
      'link "opvolging" "vorige" "V1" "volgende" "V2"'], False),
    ("a link on no open relation", ['object "J1" "Jutter"'], ['object "J1" "Jutter"', 'link "vangst" "jutter" "J1" "vondst" "V1"'], False),
    ("a made object on an open relation",
     ['object "J1" "Jutter"', 'link "proefvangst" "jutter" "J1" "proefvondst" open'],
     ['object "J1" "Jutter"', 'link "proefvangst" "jutter" "J1" "proefvondst" open', 'object «"maak"»("J1")#1 "Vondst"',
      'attribute «"maak"»("J1")#1 "gewicht" 3'], True),
    ("a made object on no open relation", ['object "J1" "Jutter"'], ['object "J1" "Jutter"', 'object «"maak"»("J1")#1 "Vondst"'], False),
    ("a made object whose subject is a prefix of another object on an open relation",
     ['object "V1" "Jutter"', 'object "V10" "Jutter"', 'link "proefvangst" "jutter" "V10" "proefvondst" open'],
     ['object "V1" "Jutter"', 'object "V10" "Jutter"', 'link "proefvangst" "jutter" "V10" "proefvondst" open',
      'object «"maak"»("V1")#1 "Vondst"'], False),
    ("a made object made for a made object on an open relation",
     ['object "J1" "Jutter"', 'link "proefvangst" "jutter" "J1" "proefvondst" open'],
     ['object "J1" "Jutter"', 'object «"maak"»("J1")#1 "Vondst"', 'object «"meld"»(«"maak"»("J1")#1)#1 "Melding"',
      'link "melding" "vondst" «"maak"»("J1")#1 "melding" «"meld"»(«"maak"»("J1")#1)#1'], True),
]
for name, reduced, full, keeps in rows:
    if (not lost(reduced, full)) != keeps:
        problems.append('the comparison fails its row "%s": it says %s' % (name, "keeps" if not keeps else "loses"))


# --- whether a member or role left out is an open input, read off the document (RUNTIME-SEMANTICS ch. 1.5) ---
def writers(doc):
    # (subject type, kind, member, derives) of every writer: a rule version (whose kind is "attribute",
    # "characteristic" or "initialisation", WF-022) and a defaults group. Every writer derives the member
    # but an initialisation: a rule version of kind "initialisation", or a defaults group whose defaults
    # are its initialisation default alone, without an exception group (an exception group decides above the input)
    for rule in doc["rules"]["rules"]:
        for v in rule["versions"]:
            t = v["target"]["attribute"] if v["target"]["node"] == "DimensionCellRead" else v["target"]
            kind = v["kind"]
            yield (t["subjectType"], "characteristic" if kind == "characteristic" else "attribute", t["attribute"],
                   kind != "initialisation")
    for group in doc["rules"].get("prioritizedDefaults", []):
        kind = "characteristic" if "characteristic" in group else "attribute"
        yield (group["subject"], kind, group[kind],
               any(d.get("initialisation") is not True or "exceptions" in d for d in group["defaults"]))


def standing(doc, otype, kind, member):
    # what the member or role [member] of an object of [otype] is without a value or link — "derived"; "input";
    # "complete", declared complete with no writer, settled leeg / settled absent; or "initialised", declared complete
    # with an initialisation as its one writer, settled leeg below the initialisation, which then gives its value — and
    # the declared name (or expected open-link line(s) for a role or 1:1 link)
    if kind in ("roleEmpty", "roleClosed"):
        ft, pos, far, _ = resolve_role_ft(doc, otype, member)
        return role_standing(doc, otype, ft, far), (ft["name"], ft["roles"][0]["name"], ft["roles"][1]["name"], pos)
    if kind == "link":
        ft_name, b_label = json.loads(member)
        ft = next(f for f in doc["model"]["factTypes"] if norm(f["name"]) == norm(ft_name))
        return "input", (ft["name"], ft["roles"][0]["name"], ft["roles"][1]["name"], b_label)
    declared = [m for o in chain(doc, otype) for m in o["attributes" if kind == "attribute" else "characteristics"]
                if norm(m["name"]) == norm(member)]
    if not declared:
        raise ValueError("%s has no %s %r" % (otype, kind, member))
    names = {norm(o["name"]) for o in chain(doc, otype)}
    on = [derives for t, k, m, derives in writers(doc) if k == kind and norm(m) == norm(member) and norm(t) in names]
    if any(on):
        return "derived", declared[0]["name"]
    if declared[0].get("complete") is not True:
        return "input", declared[0]["name"]
    return ("initialised" if on else "complete"), declared[0]["name"]


def number(n):
    return {"node": "Literal", "value": {"number": n}}


def ot(name, attributes, characteristics=(), supertype=None):
    o = {"name": name, "attributes": attributes, "characteristics": [{"name": c} for c in characteristics]}
    if supertype:
        o["supertype"] = supertype
    return o


def target(subject, member):
    return {"node": "AttributeReference", "attribute": member, "subjectType": subject}


row_doc = {
    "model": {"objectTypes": [
        ot("Vondst", [{"name": "taxatie"}, {"name": "toeslag", "complete": True}, {"name": "strandloon"},
                      {"name": "meldloon"}, {"name": "vindloon"}, {"name": "bergloon"},
                      {"name": "premie", "complete": True}, {"name": "keurloon"}], ["kostbaar", "gemeld", "Gekeurd"]),
        ot("Strandvondst", [], [], "Vondst"),
        ot("Jutter", [], [])],
     "factTypes": [
         {"name": "vangst", "reciprocal": False,
          "roles": [{"name": "vinder", "objectType": "Jutter", "many": False},
                    {"name": "vondst", "plural": "vondsten", "objectType": "Vondst", "many": True}]},
         {"name": "toezicht", "reciprocal": False,
          "roles": [{"name": "toezichthouder", "objectType": "Jutter", "many": False, "complete": True},
                    {"name": "bewaakte vondst", "objectType": "Vondst", "many": True, "complete": True}]},
         {"name": "hulp", "reciprocal": False,
          "roles": [{"name": "helper", "objectType": "Jutter", "many": False},
                    {"name": "hulpvondst", "objectType": "Vondst", "many": True}]}]},
    "rules": {
        "factCreations": [
            {"versions": [{"factType": "hulp", "anchorRole": "helper", "targetRole": "hulpvondst", "anchor": "Jutter"}]}],
        "rules": [
            {"versions": [{"target": target("Vondst", "strandloon"), "kind": "initialisation"}]},
            {"versions": [{"target": target("Vondst", "vindloon"), "kind": "attribute", "presentation": "calculation"}]},
            {"versions": [{"target": target("Vondst", "kostbaar"), "kind": "characteristic"}]},
            {"versions": [{"target": target("Strandvondst", "bergloon"), "kind": "attribute"}]},
            {"versions": [{"target": target("Vondst", "premie"), "kind": "initialisation"}]}],
        "prioritizedDefaults": [
            {"subject": "Vondst", "attribute": "meldloon", "defaults": [{"consequence": number("3"), "initialisation": True}]},
            {"subject": "Vondst", "attribute": "taxatie", "defaults": [{"consequence": number("5")},
                                                                      {"consequence": number("3"), "initialisation": True}]},
            {"subject": "Vondst", "attribute": "keurloon",
             "defaults": [{"consequence": number("3"), "initialisation": True,
                           "exceptions": {"unordered": True, "members": [{"defaults": [{"consequence": number("8")}]}]}}]}]}}
standing_rows = [
    ("an input member", "Strandvondst", "characteristic", "gemeld", "input", "gemeld"),
    ("an input member the case spells otherwise", "Vondst", "characteristic", " GEMELD", "input", "gemeld"),
    ("a declaration with capitals, the case spelling it otherwise", "Vondst", "characteristic", "gekeurd", "input",
     "Gekeurd"),
    ("a member declared complete, on a subtype", "Strandvondst", "attribute", "toeslag", "complete", "toeslag"),
    ("a member declared complete that only an initialisation writes", "Vondst", "attribute", "premie", "initialised",
     "premie"),
    ("a member that only an initialisation rule writes", "Vondst", "attribute", "strandloon", "input", "strandloon"),
    ("a member that only the initialisation default of a stack writes", "Vondst", "attribute", "meldloon", "input",
     "meldloon"),
    ("a member a stack with another default writes", "Vondst", "attribute", "taxatie", "derived", "taxatie"),
    ("a member a stack writes whose initialisation default carries an exception group", "Vondst", "attribute",
     "keurloon", "derived", "keurloon"),
    ("a member a calculation writes", "Strandvondst", "attribute", "vindloon", "derived", "vindloon"),
    ("a characteristic an attribution writes", "Vondst", "characteristic", "kostbaar", "derived", "kostbaar"),
    ("a member a rule on a subtype writes, on the supertype", "Vondst", "attribute", "bergloon", "input", "bergloon"),
    ("a member a rule on a subtype writes, on the subtype", "Strandvondst", "attribute", "bergloon", "derived",
     "bergloon"),
    ("a to-one input role, on a subtype", "Strandvondst", "roleEmpty", "vinder", "input",
     ("vangst", "vinder", "vondst", 0)),
    ("a to-one role declared complete", "Vondst", "roleEmpty", "toezichthouder", "complete",
     ("toezicht", "toezichthouder", "bewaakte vondst", 0)),
    ("a to-one role a fact creation writes", "Vondst", "roleEmpty", "helper", "derived",
     ("hulp", "helper", "hulpvondst", 0)),
    ("a to-many input role", "Jutter", "roleClosed", "vondsten", "input",
     ("vangst", "vinder", "vondst", 1)),
    ("a to-many role declared complete", "Jutter", "roleClosed", "bewaakte vondst", "complete",
     ("toezicht", "toezichthouder", "bewaakte vondst", 1)),
    ("a to-many role a fact creation writes", "Jutter", "roleClosed", "hulpvondst", "derived",
     ("hulp", "helper", "hulpvondst", 1)),
]
for name, otype, kind, member, want, want_declared in standing_rows:
    got, declared = standing(row_doc, otype, kind, member)
    if got != want or declared != want_declared:
        problems.append('the reading of the document fails its row "%s": it says %s, declared as %r' % (name, got, declared))


def judge(standing_of, state, kind, label, member):
    # what a run without the input does in the comparison: "compare"; "apart" (a member or role that is not open without
    # its value or link); or a failure, "closed" (an open input member, role or non-reciprocal link ref does not name open)
    # or "opened" (a member or role declared complete that no writer writes, which ref names open)
    if kind in ("roleEmpty", "roleClosed"):
        ft_name, r0, r1, pos = member
        named_open = open_link_line(ft_name, r0, r1, pos, label) in state
    elif kind == "link":
        ft_name, r0, r1, b_label = member
        named_open = (open_link_line(ft_name, r0, r1, 1, label) in state
                      and open_link_line(ft_name, r0, r1, 0, b_label) in state)
    else:
        named_open = "%s %s %s open" % (kind, quote(label), quote(member)) in state
    if standing_of == "input":
        return "compare" if named_open else "closed"
    if standing_of == "complete":
        return "opened" if named_open else "apart"
    return "compare" if named_open else "apart"


judge_rows = [
    ("an open input member ref names open", "input", "attribute", "V1", "strandloon", ['attribute "V1" "strandloon" open'], "compare"),
    ("an open input member ref closes (red)", "input", "attribute", "V1", "strandloon", ['attribute "V1" "strandloon" 5'], "closed"),
    ("a member declared complete", "complete", "attribute", "V1", "strandloon", [], "apart"),
    ("a member declared complete ref names open (red)", "complete", "attribute", "V1", "strandloon", ['attribute "V1" "strandloon" open'], "opened"),
    ("a complete member below an initialisation ref names open", "initialised", "attribute", "V1", "strandloon", ['attribute "V1" "strandloon" open'],
     "compare"),
    ("a complete member below an initialisation ref does not name open", "initialised", "attribute", "V1", "strandloon",
     ['attribute "V1" "strandloon" 5'], "apart"),
    ("a derived member ref names open", "derived", "attribute", "V1", "strandloon", ['attribute "V1" "strandloon" open'], "compare"),
    ("a derived member ref does not name open", "derived", "attribute", "V1", "strandloon", ['attribute "V1" "strandloon" 5'], "apart"),
    ("an open to-one role ref names open", "input", "roleEmpty", "V1", ("vangst", "vinder", "vondst", 0),
     ['link "vangst" "vinder" open "vondst" "V1"'], "compare"),
    ("an open to-one role ref closes (red)", "input", "roleEmpty", "V1", ("vangst", "vinder", "vondst", 0), [], "closed"),
    ("a complete to-one role ref names open (red)", "complete", "roleEmpty", "V1", ("toezicht", "toezichthouder", "bewaakte vondst", 0),
     ['link "toezicht" "toezichthouder" open "bewaakte vondst" "V1"'], "opened"),
    ("an open to-many role ref names open alongside a concrete link", "input", "roleClosed", "J1", ("vangst", "vinder", "vondst", 1),
     ['link "vangst" "vinder" "J1" "vondst" "V1"', 'link "vangst" "vinder" "J1" "vondst" open'], "compare"),
    ("an open to-many role ref closes (red)", "input", "roleClosed", "J1", ("vangst", "vinder", "vondst", 1),
     ['link "vangst" "vinder" "J1" "vondst" "V1"'], "closed"),
    ("a complete to-many role ref names open (red)", "complete", "roleClosed", "J1", ("toezicht", "toezichthouder", "bewaakte vondst", 1),
     ['link "toezicht" "toezichthouder" "J1" "bewaakte vondst" open'], "opened"),
    ("an openable 1:1 link ref names open on both ends", "input", "link", "V1", ("rapportage", "vondst", "rapport", "R1"),
     ['link "rapportage" "vondst" "V1" "rapport" open', 'link "rapportage" "vondst" open "rapport" "R1"'], "compare"),
    ("an openable 1:n link ref names open on both ends", "input", "link", "J1", ("vangst", "vinder", "vondst", "V1"),
     ['link "vangst" "vinder" "J1" "vondst" "V2"', 'link "vangst" "vinder" "J1" "vondst" open',
      'link "vangst" "vinder" open "vondst" "V1"'], "compare"),
    ("an openable link ref names open on one end only (red)", "input", "link", "V1", ("rapportage", "vondst", "rapport", "R1"),
     ['link "rapportage" "vondst" "V1" "rapport" open'], "closed"),
]
for name, standing_of, kind, label, member, state, want in judge_rows:
    got = judge(standing_of, state, kind, label, member)
    if got != want:
        problems.append('the judgement of a run fails its row "%s": it says %s' % (name, got))

gaps = {}
for line in gaps_text.splitlines():
    if not line.strip():
        continue
    parts = line.split("|")
    if len(parts) != 5 or not parts[4].strip():
        problems.append("malformed MONOTONE_GAPS entry %r: '<golden>/<case file>|<kind>|<object>|<member>|<reason>'" % line)
        continue
    gaps["|".join(parts[:4])] = parts[4]
seen_gaps = set()


def read_run(key):
    run = os.path.join(work, "mono", "run", key)
    with open(run + ".rc", encoding="utf-8") as f:
        rc = f.read().strip()
    with open(run + ".out", encoding="utf-8") as f:
        out = f.read().splitlines()
    state = [l[len("state "):] for l in out if l.startswith("state ")]
    return rc, state


mutant_case, mutant_what = mutant.split("|", 1)
full = {}
counts = collections.Counter()
mutant_lost = None
documents = {}
for line in open(os.path.join(work, "mono", "tasks.tsv"), encoding="utf-8"):
    key, name, case_file, what, doc_path, file = line.rstrip("\n").split("\t")
    case = name + "/" + case_file
    rc, state = read_run(key)
    if what == "-":
        gap = case + "|-|-|-"
        if rc == "0":
            full[case] = state
            counts["cases"] += 1
            if gap in gaps:
                problems.append("stale MONOTONE_GAPS entry: %s runs now — remove it" % gap)
                seen_gaps.add(gap)
        elif gap in gaps:
            seen_gaps.add(gap)
        else:
            problems.append("%s does not run with the inputs it gives (exit %s)" % (case, rc))
        continue
    if case not in full:
        continue
    gap = case + "|" + what
    kind, label, member = what.split("|", 2)
    if rc == "0":
        if case == mutant_case and what == mutant_what:
            mutant_lost = lost(state, full[case])
        if doc_path not in documents:
            with open(doc_path, encoding="utf-8") as f:
                documents[doc_path] = json.load(f)
        with open(file, encoding="utf-8") as f:
            otype = next(i["objectType"] for i in json.load(f)["input"]["instances"] if i["label"] == label)
        standing_of, declared = standing(documents[doc_path], otype, kind, member)
        verdict = judge(standing_of, state, kind, label, declared)
        if verdict == "apart":
            counts["derived"] += 1
            continue
        found = {"closed": ["ref does not name the open input member open"],
                 "opened": ["ref names the member open, which is declared complete and has no writer"]}.get(verdict) or lost(state, full[case])
    else:
        found = ["the run without the input faults (exit %s)" % rc]
    counts["runs"] += 1
    if found and gap in gaps:
        seen_gaps.add(gap)
    elif found:
        problems.append("%s without the %s %s of %s: %s" % (case, kind, member, label, "; ".join(found[:4])))
    elif gap in gaps:
        problems.append("stale MONOTONE_GAPS entry: %s keeps every outcome now — remove it" % gap)
        seen_gaps.add(gap)
for gap in gaps:
    if gap not in seen_gaps:
        problems.append("stale MONOTONE_GAPS entry: %s is not compared — remove it" % gap)
if mutant_lost is None:
    problems.append("MONOTONE_MUTANT %s is no run the leg reads" % mutant)
elif not mutant_lost:
    problems.append("the red row: the run of MONOTONE_MUTANT %s keeps every outcome, so the comparison cannot see a change" % mutant)
if counts["runs"] < min_runs:
    problems.append("%d run(s) compared, but EXPECTED_MIN_MONOTONE_RUNS pins at least %d" % (counts["runs"], min_runs))
if problems:
    sys.stderr.write("".join("check-oracle: FAIL (monotonicity) — %s\n" % p for p in problems))
    sys.exit(1)
print("monotonicity: %d cases, %d runs without one input compared, floor %d, %d of a member not open without its "
      "value; %d listed gap(s) of ch. 1.5; %d comparison rows, %d rows of the reading of the document and %d of the "
      "judgement of a run; red row: %s loses %d outcome(s)"
      % (counts["cases"], counts["runs"], min_runs, counts["derived"], len(gaps), len(rows), len(standing_rows),
         len(judge_rows), mutant, len(mutant_lost)))
PYEOF
); then
    status=1
fi

if [ "$status" -eq 0 ]; then
    printf 'check-oracle: PASS (ref suite %s worked examples, floor %s; %s cases replayed exactly, floor %s' \
        "$SUITE_N" "$EXPECTED_MIN_EXAMPLES" "$n_cases" "$EXPECTED_MIN_CASES"
    if [ -n "$uncovered" ]; then
        printf '; NOT replayed, no case file yet:%s' "$uncovered"
    fi
    printf '; %s; %s)\n' "$preserved" "$monotone"
fi
exit "$status"
