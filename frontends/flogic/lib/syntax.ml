(* The parsed shape of the F-logic slice, and its refusal channel.

   The slice is a syntactic SUBSET of Flora-2 2.2: every form below parses
   in that reasoner. Where Flora-2 has a spelling, the slice uses it —
   [c::d], [o:c], the barred class-level frame [c[|...|]], the cardinality
   braces [{0..*}], the rule id [@!{...}], path expressions [?X.a.b], the
   aggregates [sum{?V | ?V = Path}] and [count{...}]. Where Flora-2 has no
   spelling for something uchar's wire format carries — a datatype with a
   declared decimal scale and sign, a characteristic, a fact type — the
   slice uses uchar's own (Dutch) metamodel vocabulary as an ordinary
   term. Everything outside refuses, loudly and by name. *)

let mandate = "spec/proposals/SUBTYPING.md"

(* Fail fast with file/line context. Every refusal names the mandate
   document that fixed the slice, so a reader of the message can find the
   list the refusal belongs to. *)
exception Refusal of string

let refuse ?line fmt =
  Printf.ksprintf
    (fun m ->
      let where = match line with None -> "" | Some l -> Printf.sprintf " (line %d)" l in
      raise (Refusal (Printf.sprintf "%s%s — outside the F-logic slice fixed by %s" m where mandate)))
    fmt

(* A refusal that is not about the slice's edges but about a rule of the
   target language; it still names the mandate, because the mandate is
   where the refusal list lives. *)
let refuse_rule ?line ~rule fmt =
  Printf.ksprintf
    (fun m ->
      let where = match line with None -> "" | Some l -> Printf.sprintf " (line %d)" l in
      raise (Refusal (Printf.sprintf "%s%s — %s (%s)" m where rule mandate)))
    fmt

type card = { c_min : int; c_max : int option (* None = the Flora-2 star *) }

(* A signature's right-hand side. [Ty_term] is a compound term
   ([numeriek(niet_negatief, 2)], optional [kenmerk(bijvoeglijk)]);
   [Ty_prim] a Flora-2 primitive type ([\integer]); [Ty_name] a bare atom,
   which is either [kenmerk] (an untagged characteristic) or, in a fact
   type, the role's filler object type. *)
type ty =
  | Ty_term of string * string list
  | Ty_prim of string
  | Ty_name of string

type expr =
  | E_num of string
  | E_var of string
  | E_path of string * string list (* ?K . 'rol' . attr *)
  | E_bin of string * expr * expr
  (* [count{?V | ?V = <path>, G, …}] — kind, the collected variable, the
     path operand, and the goals that narrow the comprehension. Flora-2's
     aggregate body is a comma-separated conjunction; the slice reads the
     first conjunct as the hop and the rest as the quantification. *)
  | E_agg of string * string * expr * goal list

and goal =
  | G_member of string * string * int (* ?V : C *)
  | G_bind of string * expr * int (* ?V = Expr *)
  | G_cmp of string * expr * expr * int

type sigitem =
  | Si_decl of string * card option * ty * int (* name {card} => ty *)
  | Si_val of string * expr * int (* name -> expr : the inheritable default *)

let sigitem_line = function Si_decl (_, _, _, l) | Si_val (_, _, l) -> l

(* What a rule defines. [H_attr] is the frame head [?S[a -> Expr]];
   [H_characteristic] the isa head [?S : k], which Flora-2 writes with the same
   colon the slice already reads as a characteristic CHECK in a body. A
   characteristic has one value it can be given, so the head carries none. *)
type head = H_attr of string * expr | H_characteristic of string

type rule = {
  r_id : string option;
  r_subj : string; (* the head variable, without the '?' *)
  r_head : head;
  r_body : goal list;
  r_line : int;
}

type stmt =
  | S_sub of string * string * int (* c :: d *)
  | S_member of string * string * int (* t : c *)
  (* [@!{name}] c[| ... |] — the id is carried here because Flora-2 has no
     per-item place for one, and a barred VALUE is a definition that puts a
     name on the wire exactly as a Horn rule does *)
  | S_sig of string * string option * sigitem list * int
  | S_unbarred of string * int (* c[ ... ] — the class object's own frame *)
  | S_rule of rule

(* --- rendering back to the source spelling ------------------------------
   Every [source] snippet the emitter writes is produced here, so the wire
   carries the F-logic reading of the node and never a RegelSpraak phrase
   borrowed from the twin golden. *)

let is_bare (s : string) =
  s <> ""
  &&
  let ok = ref true in
  String.iteri
    (fun i c ->
      let head = i = 0 in
      let alpha = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_' in
      let digit = c >= '0' && c <= '9' in
      if not (alpha || ((not head) && digit)) then ok := false)
    s;
  !ok

let atom (s : string) = if is_bare s then s else "'" ^ s ^ "'"

(* The aggregate's own variable reaches the wire as [?V] whatever letter the
   author chose, so one comprehension has one spelling. Its goals speak of
   that variable, so they are renamed with it rather than quoted verbatim. *)
let rec rename_expr v = function
  | E_num _ as e -> e
  | E_var x -> E_var (if x = v then "V" else x)
  | E_path (x, steps) -> E_path ((if x = v then "V" else x), steps)
  | E_bin (op, l, r) -> E_bin (op, rename_expr v l, rename_expr v r)
  | E_agg (k, av, operand, goals) ->
      (* an inner aggregate binds its own variable; the outer rename stops
         at that shadow *)
      if av = v then E_agg (k, av, rename_expr v operand, goals)
      else E_agg (k, av, rename_expr v operand, List.map (rename_goal v) goals)

and rename_goal v = function
  | G_member (x, c, l) -> G_member ((if x = v then "V" else x), c, l)
  | G_bind (x, e, l) -> G_bind ((if x = v then "V" else x), rename_expr v e, l)
  | G_cmp (op, l, r, ln) -> G_cmp (op, rename_expr v l, rename_expr v r, ln)

let rec show_expr = function
  | E_num n -> n
  | E_var v -> "?" ^ v
  | E_path (v, steps) -> String.concat "." (("?" ^ v) :: List.map atom steps)
  | E_bin (op, l, r) -> Printf.sprintf "%s %s %s" (show_expr l) op (show_expr r)
  | E_agg (k, av, operand, goals) ->
      Printf.sprintf "%s{?V | ?V = %s%s}" k (show_expr operand)
        (String.concat ""
           (List.map (fun g -> ", " ^ show_goal (rename_goal av g)) goals))

and show_goal = function
  | G_member (v, c, _) -> Printf.sprintf "?%s : %s" v (atom c)
  | G_bind (v, e, _) -> Printf.sprintf "?%s = %s" v (show_expr e)
  | G_cmp (op, l, r, _) -> Printf.sprintf "%s %s %s" (show_expr l) op (show_expr r)

(* A comprehension in a DIAGNOSTIC, in the letters the author wrote. The
   wire rendering above normalises the member to [?V] so one comprehension
   has one spelling there; a refusal is read against the source, so it must
   quote the source. Equality between two comprehensions is still decided on
   the normalised form — that is alpha-equivalence, and it is the right
   test. *)
let show_agg_source kind var operand goals =
  Printf.sprintf "%s{?%s | ?%s = %s%s}" kind var var (show_expr operand)
    (String.concat "" (List.map (fun g -> ", " ^ show_goal g) goals))

let show_head ~var = function
  | H_attr (attr, _) -> Printf.sprintf "?%s.%s" var (atom attr)
  | H_characteristic k -> Printf.sprintf "?%s : %s" var (atom k)
