# Project: SSTD (Sidescroll Tower Defense)

## How to Read This File

This is the **canonical, self-contained** project knowledge file for SSTD. It is wired into
opencode by `opencode.json` in this directory (`"instructions": [".opencode/AGENTS.md"]`) —
without that config entry opencode would never read this file, because `.opencode/` is
reserved for `agents/`, `commands/`, and `plugins/`, not `AGENTS.md`.

It is deliberately self-contained: opencode loads the project config by looking in the
current directory and traversing up to the nearest **git** directory, so a session launched
inside this repo does **not** see anything at the `SSTD/` parent level. Do not move content
out to a parent file or "de-duplicate" the permanent rules below against a global rules
file — a session started here must still get the full process contract.

Workspace-level orientation (the two-repo layout, branch topology) lives one level up in
`SSTD/AGENTS.md`. Session state of record lives in `docs/SESSION-CHECKPOINT.md`.

## Prime goal until accomplished (2026-11-28)

@me set the current SSTD prime goal as `ART -> cleanup ART -> DATA (Rust) -> GDScript (game) data -> visual`. Recorded here so a cold-start session resumes against that pipeline instead of the parked slope-tool decisions.

Intended stage ownership: source and cleaned sheets live under `editor/assets/samples/`; cleanup and import tools live in `tools/`; Rust emits masks and metadata JSONC; the committed `editor/default_package/` plus tile resources are the GDScript-side data contract; the editor and game rendering layer turns that data into visuals. This is a workspace-local goal, not a global rule.

It does not close #239 (two-phase slope source-art preprocessing), #260 (auto-bounding detects 1-4 px pitches), or approve threshold `0.15` on `tileset_1-0.png` as production output; those remain held.

## Interrupted instruction 2026-11-28 - hand-edited slope tiles are Phase II cleanup references; DO NOT act inside the current task

@me said: "I've hand-edited `editor/assets/samples/fixed/tool-output/slope/out/tiles/` to erase (and make air) of what I think should be the output result; use these as the references to how Phase II of the dev-tool should do clean ups". Recorded verbatim in intent so a crash or session switch cannot lose it.

Scope: the hand-edited PNGs in that directory are the human-authored reference for what Phase II cleanup should erase to air. They are NOT part of the in-flight signed-off publish step, which uses `$HOME/Downloads/slope-clean-up/fixed-source-final/out`. Do not mix the two sources. Do not start a Phase II cleanup change inside the publish task; finish that step to a documented state first, then start a new agent for this instruction or continue it after the current step is complete.

Before using those PNGs as a reference, measure which tool produced them. The workspace already records that the generic importer crops a 127 px pitch while the two-phase converter uses the authored 126 px region, so the two outputs are not interchangeable.

Backup made 2026-11-28 before handoff: `$HOME/Downloads/slope-clean-up/hand-edited-phase2-reference-2026-11-28/` holds the 8 hand-edited PNGs plus a verified `SHA256SUMS`. Use the backup, not the working directory, when the reference must stay byte-exact.

The follow-up instruction (2026-11-28) is an iterative tuning task, recorded verbatim: "process the original again, do the phase I (preserve this to reset later) and II, and then compare the ouput of current II result to MY hand-edited, go back (reset back) to phase I and adjust the phase II fuzzy-logic until the phase II result is 'near' (no need to be exact) with my hand-edited result (repeat until it's about 80 to 90% close to my output)". Do not treat the hand-edited output PNGs as a byte-exact oracle to copy; they are the similarity target. Keep Phase I output as the reset state and tune only Phase II logic. This task supersedes the paused signed-off publish for now.

Diary requirement (@me, 2026-11-28): keep a dated, image-bearing diary of this tuning work under `assets/diary/`. @me said: "do keep diaries of it, even image in diaries will be nice (I know LLMs cannot see image, but when I'm reading it, it will be quite educational)". Write the markdown entry AND generate the comparison PNGs (target, Phase I reset, each Phase II attempt, diff overlays) into `assets/diary/`, and add each file to that directory's `README.md` table. The images are for @me to eyeball, so label them precisely and state exactly which inputs produced them; do not claim the agent inspected the pixels visually.

## Interrupted instruction 2026-11-28 - add the Phase II sheet as a TileSet in world.zip; DO NOT act inside the current task

@me said, after reviewing the diary images: "that phase2-*-128x64.png is amazing! great progress! now, can we add this a 'tileSet' to the world.zip so I can see it in the app's map-editor?". Recorded verbatim so a crash or session switch cannot lose it. This is a NEW task, not part of the in-flight Phase II fuzzy-logic tuning. Do not branch into it silently: finish the tuning task to a documented state first, then either start a new agent for this instruction or continue it after the current task is complete.

@me answered on 2026-11-28: do this AFTER the Phase II tuning is finished and documented, not in a parallel agent; and the sheet to use is `phase2-tuning-2026-11-28-phase2-no-ref-baseline-128x64.png`, the no-reference tuning baseline, NOT the signed-off reference-fed sheet. Still unresolved: which `world.zip` is meant (its path and whether it is tracked, generated, or a user-data bundle). The app's map-editor TileSet registration also has to be checked against the existing `editor/default_package/` and `.tres` conventions before changing anything. No write to a world bundle, tile resource, or `editor/default_package/` is authorised by this message alone.

## Bias `if...else...` and ternaries toward `match` (user directive 2026-11-26)

@me interrupted the in-flight slope conversion work at the `return` in
`editor/scripts/model_gateway.gd` `import_terrain_types` (line 135,
`return decoded if decoded is Dictionary else {}`): "can that be `match` instead? if so,
these kinds of pattern wherever `if...else...` exists, TRY to bias towards `match` where applicable
(remember this request)". Recorded so it survives a session switch. Apply it to code the task
writes or touches: a returned value computed by chained ternaries, a discrete-tag `if` ladder, or a
Rust `let foo = if ... else ...` binding (the global Rust rule already mandates `match` there).
An early-return guard and a single plain `if` on one boolean may stay when `match` reads worse.
This is not licence to restyle untouched files; finish the current step to a documented state
first, then apply it inside the same branch.

## Ideal block shape: opt out early plus nested `match` (user directive 2026-11-26)

@me named `editor/scripts/slope_conversion_tool.gd::_run_converter()` as a close-to-ideal pattern:
many early opt-out guards followed by nested `match`, which reads cleanly. Use that shape for new
blocks and for any block this task already has to touch; do not restyle untouched code for it.

The `Dictionary` result with `"ok": false` is acceptable there. @me's own read: GDScript is the
target, and Godot's idiomatic result is a key/value `Dictionary`, so a Rust-style `Result<T, E>` or
`Option<T>` would fight the platform even though it is less bug-prone. Do not "improve" that return
into a discriminated union without being asked; keep the early-return guards and `match` narrative.

## Whole-file audit gate on `tools/import-tiles/src/main.rs` (user directive 2026-11-26, REPEATED)

@me's escalation after a second undocumented-function defect in the same file: "if we're coding
like this, I need to have the ENTIRE .rs file audited for this kind of crap!" The gate is
unconditional: deliver a complete ledger for every function in that file (return contract stated
at the function, void side-effecting "check" names, missing intent comments on flow-chart nodes,
banned bare/short identifiers, magic numbers, if/else ladders that should be `match`) BEFORE any
further production edit to that file. A blank or partial ledger is not acceptable; review stops
at the first such defect until the ledger is delivered.

## Sentinel returns must be declared at the function (user directive 2026-11-26)

A named constant for a sentinel is NOT enough. The function that returns it must say so in its own
comment, with the value and the required caller check, so a reader of the signature/comment never
has to inspect call sites to learn that `-1` means "no value". @me scored a helper that returned
`-1` with no such comment at -25 points in review. Applies to any function this task writes or
touches; do not restyle unrelated functions for it.

## Coding-assist scope (user directive 2026-11-25)

Use the assisted `TODO(human)` path only for Rust code. Write GDScript production logic directly.
The assistant still writes every test first, runs it RED against the current code, and keeps the
test as the regression guard; only the hand-written-logic split is scoped to Rust.
Recorded 2026-11-25 during issue #161 (Rust-owned physics and terrain models); the decision and its
verification ledger are in wiki `TDD_Model-Migration-Rust` section 8 and
`docs/SESSION-CHECKPOINT.md` CURRENT STATE.

## Interruption record (2026-11-24) - SUPERSEDED, design delivered and #149 closed

Resolved 2026-11-24: the design-only deliverable shipped on wiki `master` as `TDD_Model-Migration-Rust` (issue #149 CLOSED), and `docs/SESSION-CHECKPOINT.md` CURRENT STATE is terminal ("nothing in flight"). The implementation ledger is section 8 of that TDD; open a new ticket before any migration code.

@me interrupted the #126 close-out with a NEW design direction. Recorded here verbatim in intent so it survives a crash or session switch. Do NOT act on it inside the #126 session; finish #126 first (its closing comment still awaits @me's own wording), then start a fresh task/agent for this.

> "can we now place the key logics that aren't 'View' (on C.M.V.) on rust side? I imagine model will be on rust side, but transformed to GDScript to-from on GDScript (perhaps create a GDScript DAO'ish classes to transform?) and control via gRPC (or at least, via API); key is abstractions; go ahead and design TDD, in an attempt to move Physics and Terrain characteristics (models) towards rust-side. If this means we'll need a separate GDScript Tool that will preprocess ART -> DATA -> rust-model, so be it"

Scope of the requested follow-up (not yet designed, not yet ticketed):
- Objective: move Model responsibilities (Physics, Terrain characteristics) to the Rust side of C.M.V.; leave View in GDScript.
- Control: gRPC preferred, or at minimum an API surface. Abstractions are the point.
- Data bridge: GDScript <-> Rust transformation, possibly GDScript DAO-ish wrapper classes.
- Possibly a separate GDScript tool: ART -> DATA -> Rust model preprocessing.
- Deliverable asked for: a TDD design (wiki repo), BEFORE any code. Ticket first per the Ticket-First Rule.

Relevant lesson supplied with the interruption (shared DB id `01M78GC563G13ZCHP5VXAHGHSW`): Godot `JSON.stringify` writes float Variants as `15.0` and serde `u8`/`i32` rejects them. Any GDScript-to-Rust transform must coerce integer fields to `int` before stringify, keep a `deserialize_with` reader tolerant of integral floats, and re-save artifacts already polluted. Treat this as a design constraint on the proposed DAO layer, not as a fix to apply here.

Authorisation update (same day, after @me confirmed the C.M.V. separation is already documented): "OK, as long as we have the separation documented, all's well, proceed to next plannings and documentations to migrate gdscript logic to rust". This green-lights the planning and wiki TDD work for the migration, NOT code changes. Still gated on the in-flight #126 close-out (closing comment wording + checkpoint refresh); do not branch into the design mid-close. When starting it: Ticket-First Rule applies (create/identify the GitHub issue and document design, approach and scope in its body before any TDD or code), the TDD belongs in the wiki `TechnicalDesign/` repo, and `Home.md` plus wiki `TODO.md` must gain entries in the same commit.

Documentation-format requirement from @me (same interruption, recorded verbatim in intent): "so the documentation should include mini-steps and checkpoints (remember: checkpoints defined as persisted list of checklists that gets constantly updated upon completions of each checkpoints so that if model taking over on next (or current) checkpoint resumes 3 weeks later, it can continue|resume transparently)". So the migration plan must be broken into mini-steps, each with an explicit persisted checklist, and the checkpoint must be updated after EACH completed mini-step (not only at milestones). Follow the existing step-ledger and checkpoint-pointer rules in `~/scripts/LLM/global/planning.md`, and keep `docs/SESSION-CHECKPOINT.md` CURRENT STATE as the pointer of record. The checklist is not a one-off progress table: a cold-start session 3 weeks later must be able to resume transparently from the exact next unchecked item without this conversation.

## Session Progress Checkpoint (permanent)

The user may switch sessions mid-task at any time, and may also **abandon a
session (e.g. change of model) and start a brand-new session with zero memory
of this conversation**. For multi-step work (`#51` prune optimization and any
long task), **keep `docs/SESSION-CHECKPOINT.md` continuously updated as work
proceeds** so a fresh session can resume cold:

`docs/SESSION-CHECKPOINT.md` is the **single checkpoint of record** for SSTD. Its
`## CURRENT STATE / NEXT MOVE` block is the authoritative resume point and supersedes every
other heading further down that file. Do not keep a second progress table in this file, in a
wiki page, or in `.opencode/sessions/` — a stale duplicate is what the
Always-Update-All-Documents rule exists to prevent. Per-task handoff notes in
`.opencode/sessions/` are working scratch, not the record.

- Record what shipped/committed, the exact current active step, and the next
  move after each meaningful milestone — not only at the end.
- Record any measured numbers, decisions, and commands so the successor does
  not re-derive them.
- Commit the checkpoint update together with (or immediately after) the code
  change it describes. (Rule recorded 2026-08-16.)
- **Write the checkpoint as if the next reader is a different model on a
  brand-new session that never saw this conversation**: it must be fully
  self-contained — state the objective, the committed history, the exact
  in-flight step, the next move in runnable order, and every command/finding
  needed to resume, without relying on prior chat context. A checkpoint that
  assumes the reader "knows the project" from memory is not sufficient; if a
  crash/abandonment means the in-flight step is lost, the checkpoint must be
  enough to restart that step from scratch. (Rule recorded 2026-08-17.)

## Wiki Maintenance Rule (permanent)

Whenever a **new wiki page** is added (GDD or TDD), **update the wiki Home page** (`sidescroll-towerdefense.wiki/Home.md`) in the same commit — add a row in the relevant section (Game Design / Technical Design) linking the new page. Do the same in `TODO.md` (tracked-work session table). A newly shipped wiki page with no Home.md/TODO.md entry is an oversight. (Rule recorded 2026-08-09, see #40.)

Self-check — run this from the wiki repo root; every hit is an unindexed page. `-F` is
required: the page names contain `.`, which `grep` would otherwise read as a regex wildcard.

```bash
cd ../sidescroll-towerdefense.wiki
for f in GameDesign/*.md TechnicalDesign/*.md; do
  b=$(basename "$f" .md); [ "$b" = "README" ] && continue
  grep -qF "$b" Home.md || echo "NOT in Home.md: $b"
done
```

19 pages were found unindexed on 2026-09-26 (11 TechnicalDesign + 8 `GDD_Gameplay.*`
sub-pages) and fixed in the same pass that added this check; the loop is how a future
session confirms it stayed fixed.

## TDD/GDD Documentation Location (permanent, user directive 2026-08-26)

ALL TDD and GDD documents live in the **wiki repo** (`sidescroll-towerdefense.wiki/TechnicalDesign/`), NEVER in the main repo's `docs/` directory. The main repo's `docs/` is for session-local artifacts only (PLAN-*, SESSION-CHECKPOINT.md, temporary design docs). If a TDD or GDD file is found in `docs/`, migrate it to the wiki and delete it from the main repo. (Rule recorded 2026-08-26, after migrating 9 misplaced TDD files.)

## Ticket-First Rule (permanent)

Do NOT wire up / implement anything (code changes, wiring, edits) until the
corresponding GitHub issue is created AND documented/planned in the issue body
(design, approach, scope). Feature requests and bugs alike: create the ticket,
document the plan in it, then implement — and reference the issue number in the
commit that implements it. (User directive 2026-08-17, enforced twice on the
#55 config-defaults work.)

## Always-Update-All-Documents Rule (permanent, user directive 2026-09-05)

Upon completing ANY small task (commit, fix, feature, refactor), you MUST
immediately update ALL relevant documents in the same pass — GitHub issues
(close/comment), wiki TODO tables, AGENTS.md, SESSION-CHECKPOINT, and any
other tracking docs. Do NOT defer document updates to "later" — deferred
updates are forgotten, causing stale issue states (e.g. bugs marked open
that are already closed), duplicate work, and broken traceability. The
document update IS part of the task, not a follow-up. (User directive
2026-09-05, after discovering bug #61 was closed but TODO.md still listed
it as tracked.)

## Idle-time Checkpointing (permanent, user directive 2026-09-13)

Always checkpoint and update documents — and the IDEAL time to do it is
when idling (no task in flight, waiting on the user, or between tasks).
Any pause is an opportunity to persist state: write/refresh the
SESSION-CHECKPOINT current-state block, mark wiki TODO rows, inline
findings, and push any pending doc commits. Do not sit idle when docs are
dirty or the checkpoint lags the true state — that is precisely the moment
the next crash/interrupt would erase progress.

## Issue-State Hygiene (permanent, user directive 2026-08-19)

GitHub issue states are part of the persisted status progression and MUST be
kept in sync with commits, alongside the checkpoint/wiki/AGENTS updates. This
applies to ALL issue types — features, bugs, and chores alike.

- **Close** an issue the moment its work is addressed and committed (a "DONE
  (committed ...)" comment alone is NOT enough — the issue stays open).
  - For FEATURES: the closing comment must also confirm the feature is
    implemented as stated on the wiki, citing the wiki page(s) that document
    it (e.g. `TDD_World-Editor`, `TDD_Tile-Deduplication`).
  - For BUGS: reference the commit that fixes it AND the wiki page(s)
    describing the intended/correct behavior.
  - For CHORES/DOCS: reference the commit (and wiki page if applicable).
  - Traceability invariant: every path — commit, closing comment, wiki TODO
    table — must lead (directly or indirectly) to a wiki page. Commit ->
    issue -> wiki; the closing comment is the issue->wiki link, so cite the
    wiki page in it.

## Documentation Reference Architecture (permanent, user directive 2026-08-19)

Rule of thumb for where commit hashes vs. wiki belong:

- **Commit ref-hashes live ONLY in GitHub Issues.** Any document that needs an
  association to a git ref-hash (commit hash) must anchor that association on a
  GitHub issue (issue body/comment), never embed the hash itself in the wiki.
  Example: a closing comment references the commit; the wiki never does.
- **Everything else is Wiki-based.** Documents that do not need a commit-hash
  association are grounded on wiki pages (TDD/GDD). Wiki pages cite ISSUE
  numbers, not commit hashes.
- **Wiki never contains git ref-hashes.** A commit hash in a wiki page breaks
  if the wiki moves off GitHub (no link to maintain) or history is rewritten.
  An issue number is a stable, movable, resolvable anchor; a raw hash is not.
- **"Document"** = any persisted history of text: commit messages, PR
  descriptions/comments, GitHub issues (feature/bug/chore), README, wiki pages.
- **Invariant**: scanning these documents across the GitHub repos must yield a
  complete record of WHY and WHAT for any change — wiki for design, issues for
  commit associations, and the issue link between them.
- **Reopen** it if a follow-up proves the fix incomplete (with the new
  repro/evidence in the body).
- **Keep open** when the issue is deliberately deferred in-body (e.g. #54 M2)
  or is a filed-but-unfixed bug (#61).
- Do this in the SAME pass as the code commit and doc updates, not as a
  separate "later" step. (Rule recorded 2026-08-19, after #55/#52/#53/#59/#60/
  #62 shipped but were left open.)

## Feature Request: OpenRouter gateway (issue #69, OPEN)

Recorded 2026-09-07; ticketed and designed the same day.

- **Integrate OpenRouter** so that TEXT can instruct the game's **LLM agents** to use
  text-to-image and other relevant OpenRouter models.
- Intended uses: agents generate **maps**, generate **new tilesets**, etc.
- Integration surface: user chose via the question flow (2026-09-07): gRPC is the
  single authoritative surface (**strictly gRPC**). Investigation resolved that MCP
  cannot attach *directly* to Godot 4 GDScript (no native MCP support; an MCP server
  would ride the same Rust GDExtension bridge as tonic anyway = adapter, not a new
  integration). User also directed: data analysis/geometry/validation must happen in
  pure Rust on CPU ("almost all the work done in CPU without LLM host") to be
  **token-thrifty** — the LLM never computes, it only instructs/proposes. Key model:
  **mixed** — SSTD-side HTTP client for image generation, agents keep their own text
  channel. Artifacts: **tilesets first, then maps**.
- Status: **TICKETED + DESIGNED (2026-09-07).** GitHub issue #69
  (`feat(f7): OpenRouter gateway — agent-driven content generation (tilesets then
  maps) via gRPC`), OPEN — implementation pending. Design authored BEFORE any code:
  wiki `TDD_OpenRouter-Gateway.md` (AuthoringService gRPC service on the 8-service
  agent-action model; `sstd-openrouter` HTTP client for `POST /v1/images`; pure-Rust
  validation contracts for the tile pipeline + screen/world pipeline; `openrouter.*`
  config domain population 007; `generation_log` journal; human approval gate;
  budgets as credit-strings; testing plan) + `GDD_AI-Content-Workflows.md`
  (Slice A/B designer workflows, editorial guardrails). This entry stays as the
  durable handoff lever for that implementation.

## Feature Request: depth-layered parallax background (issue #68, OPEN)

Recorded 2026-09-06; ticketed and designed the same day.

- **Parallaxing on 2D background scroll, BOTH axes (vertical + horizontal).**
- User's requirement reasoning: use **depth-based (layered) parallaxing** (multiple
  layers per depth/parallax factor), NOT the old **scanline-based** technique —
  scanline cannot handle "holes" in the BG. If a BG "hole" is needed, current-gen
  layered parallax is preferred; the scanline-era workaround (adding sprites on
  either side of a scanline to fake a hole) is explicitly the OLD technique and
  not the target. Even non-consumer GPUs handle depth-layered parallax fine today.
- Status: **TICKETED + DESIGNED (2026-09-06); RESTACKED (2026-09-30).** GitHub issue
  #68 (`feat(f6): depth-layered parallax background`), OPEN — implementation pending.
  Design authored BEFORE any code: wiki `TDD_Parallax-Background.md` + the
  `GDD_Art-Direction` Parallax Background section. This entry stays as the durable
  handoff lever for that implementation.
- **RESTACK (2026-09-30, still OPEN, code phase started).** The node contract now comes from
  the official [2D Parallax tutorial](https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html)
  (TDD §3.1). Findings that drove it:
  - **The tutorial ships NO downloadable assets** — verified four ways (page + raw
    `2d_parallax.rst` reference only screenshots and one `.webm`; the `tutorials/2d/img/`
    listing holds only those images; the original pull request #9587 names no asset
    source; `godot-demo-projects/2d/` has no parallax demo). **Do not re-search for
    tutorial assets.** It is the mechanism contract only.
  - **Art is self-generated**, not from an external/CC0 pack (@me's decision:
    SSTD is a deliberate LLM-co-developer exercise, so external art dependencies and
    licence review stay out unless asked). New crate `tools/gen-backdrop`, wrapping
    value-noise lattice for seamlessness; first pass is a neutral, palette-agnostic
    placeholder whose job is to prove the mechanism.
  - **Model 3 -> 5 layers + foreground:** `Sky (0.10,0.08)` / `HighClouds (0.20,0.17)`
    / `LowClouds (0.30,0.25)` / `Hills (0.50,0.42)` / `Forest (0.70,0.60)`, x factors
    the tutorial's own published values, y ~0.85x for both-axis motion, plus a
    `Foreground (1.30,1.15)` plane drawn IN FRONT of the tile layer. Six of the
    7-layer cap. The foreground is excluded from `biome_backdrop_layers` because its
    factor exceeds that schema's `[0,1]` CHECK by design.
  - **Screen geometry is derived:** 60x33 tiles @ 32px = a 1920x1056 screen
    (`project.godot` viewport 1920x1080), so layers author 1:1 at 1920 wide and nothing
    scales. Vertical coverage is overscan + a 240px camera-y clamp, NOT a vertical
    `repeat_size` (which leaves empty blocks above/below a horizontal-only stack).
- **Two defects a GREEN probe could not see** (both still unfixed, code phase pending):
  (1) `main.tscn` sets `BackdropStrip` to `visible = false`, so the parallax has never
  rendered in the app, while `probe_parallax_scroll.gd` exits 0 because it reads static
  properties and never instantiates the scene — the concrete cause behind the old
  "runtime rendering unverified" note; (2) `backdrop_preview.tscn` centers every
  `Sprite2D` on the `(0,0)` crossing with no `repeat_size`, which is exactly the
  positioning/sizing mistake the tutorial documents.
- **Retiring:** the 10 tracked sliced PNGs (12 MB on disk, plus 3 `.import`) in
  `assets/backdrop_layers/` (root
  copy is read by NO code) and `editor/assets/backdrop_layers/`, including the
  `*_strip_x5.png` collision strips. `tools/slice-layers` is KEPT as a documented
  one-off (its MP4 inputs are gitignored/local-only, so a clean clone can never re-run
  it — that is why it is not the normal path).
- **Plan + evidence:** `docs/PLAN-2026-09-30-parallax-tutorial-stack.md` (code repo),
  `docs/SESSION-CHECKPOINT.md` CURRENT STATE, `tools/slice-layers/README.md`, wiki
  `TODO.md` TS71, GDScript test `test_parallax_backdrop.gd` to replace the probe.
- **Phase 1 COMPLETE (2026-10-02):** `tools/gen-backdrop` on `feat/gen-backdrop-crate`
  (LOCAL, UNPUSHED — 14 commits). **All 9 `TODO(human)` blocks over 10 functions are
  FILLED by @me**, so the crate has **0 markers, 0 SAMPLE headers, 0 E0308 holes, 0
  `todo!()`**, and `cargo test -p gen-backdrop` compiles the `#[cfg(test)]` module for the
  first time — until this, every build stopped at a deliberate hole, which is why the whole
  verification cycle ran against the uncommented copy in `/tmp` rather than the repo.
  `cargo run -p gen-backdrop` emits 6 PNGs + `manifest.json` at 1920 wide with
  `repeat_size_y == 0` on all six. **No scene or runtime change yet** — nothing in the
  game consumes the output. Phase 2 (`git rm` the 13 old PNGs) is the next step and is the
  first one that deletes committed files.
  **Test count is 29** (9 pre-existing from the original scaffold + 20 written since, of
  which 2 are direct `lattice_hash` tests and 18 cover blocks 3-9). **These counts were
  WRONG in two places until 2026-10-02** — an earlier version of this file and of the
  checkpoint said "11 pre-existing + 2 + 16", which was asserted rather than counted. The
  numbers above now come from `cargo test -- --list` diffed against commit `9f4deda`. If a
  test count is ever restated, re-derive it that way.
  Coverage is complete for all 10 functions: `lattice_hash` 2, `value_noise` 5, `fbm` 2,
  `lerp_rgb` 3, `smoothstep` 3, `make_sky` 3, `make_clouds` 2, `make_silhouette` 3,
  `validate_factors` 2, `build_manifest` 2, plus `deterministic` and `seam_is_invisible`
  which are cross-cutting. Note the layer tests are named after the ART (`sky_*`, `cloud_*`,
  `silhouette_*`, `manifest_*`), not after the function, so grepping for `fn make_sky` finds
  no test and looks like a coverage gap that is not there.
  All 18 of the later ones were written RED-FIRST against empty bodies, then
  mutation-verified by a **24-mutant battery in which all 24 are confirmed, 0 void and 0
  refuted**; **16 of the 24 mutants turn EXACTLY ONE test red**, which is the evidence none is
  redundant with another. The 2 `lattice_hash` tests are the exception and CANNOT be red-first —
  @me filled block 1 before they existed, so they rest on after-the-fact mutation verification
  alone. Do not restate them as red-first. (They are verified now: `LATTICE-DIV` turns
  `lattice_hash_is_in_unit_range` red, `LATTICE-YDROP` turns `lattice_hash_decorrelates_adjacent_cells`
  red — the latter is a copy-paste-class defect that drops the `cell_y` term, so the hash varies
  on x only, which is precisely what the vertical assertion exists to catch.)
  **Block state as of 2026-10-02: ALL 10 functions FILLED by @me, 0 markers / 0 SAMPLEs /
  0 notes / 0 E0308.** The note count went 4 -> 0 because the two `// // ` notes lived
  in blocks 7 and 8, and a filled block's notes are live prose rather than sample lines.
  **`sample-check.sh` is now obsolete for shape-checking** (it asserts marker counts and
  expects open blocks) and its `EXPECT_*` are 0-pairs / 0-SAMPLE / 0-E0308; the repo's own
  `cargo test -p gen-backdrop` supersedes it. Keep `uncomment.pl`/`sweep.sh` only if a new
  block is ever opened.
  **When @me fills a block, `sample-check.sh` FAILS on marker counts until they are
  updated.** That is the harness working, not a regression — it is what stopped a silent
  skew when block 3/9 landed. Update every `EXPECT_*` from measurement, never from the
  previous run's value.
  Six things a successor session must not get wrong:
  - **ALWAYS `cargo check -p gen-backdrop --tests`, never without `--tests`.** The whole
    `#[cfg(test)]` module is behind a cfg, so a plain `cargo check` does not compile it at
    all and reports a clean hole count while the test module holds unresolved names. This
    gap hid a broken rename for a full round. It is now expecting **0 E0308 and 0
    non-hole errors**, which is a weaker but still useful tripwire: any hole means a block
    was reopened. It is also how the two `image` 0.25 `ImageBuffer::columns()` compile
    errors were caught — a test that does not compile is a **void experiment**, not a
    passing one.
  - **Uncommenting must be RANGE-SCOPED to the marker ranges.** Once a block is filled its
    comments are LIVE prose, and a blanket `s{^    // (?!/)}` over the file turns that prose
    into bare Rust tokens. `uncomment.pl` derives ranges from the markers, so a filled block
    has no range and is never touched.
  - **A sample NOTE is written `// // note` and must uncomment to `//note` with NO space.**
    Emitting `// note` makes it indistinguishable from an unprocessed statement line, the
    second uncomment pass strips it again, and every note becomes a bare prose token. This
    is the trap in the verification harness; see the checkpoint section for the full story.
  - **Sample correctness is proven, not assumed:** strip markers, uncomment every sample
    line, and require compiles-clean + 29/29 tests. Do that on a throwaway copy in
    `/tmp/user/1000/opencode/`; the repo tree is never written to. A build error is a **void
    experiment**, not a green result.
  - **New unit tests are mutation-verified** with `sweep.sh <label> <perl_expr> [expected_fail]`
    (substitution-based, because `mutate.sh` takes a whole replacement body and is only
    practical for small functions). It asserts the substitution FIRED and the mutant PARSES
    before consulting the result — a non-firing or unparseable mutation reads as "the guard
    is vacuous" when the experiment never ran. Two mutants have already been caught and
    discarded that way: one used `height` where only `width` was in scope, and one renamed
    only half of a two-site closure body. For `lattice_hash`, the `sine` mutant (in range,
    seed-sensitive, seamless, valid sky/clouds — locally smooth) fails ONLY the
    decorrelation test, which is what shows that test is not redundant.
  - **Numeric thresholds in test doc comments are MEASURED, never predicted.** Two of my
    predictions were falsified before shipping. The `1/3` independent-uniform-draw figure
    does **not** transfer to `value_noise(y)` vs `value_noise(y + period)`: both are
    bilinearly interpolated, so they are CORRELATED and the mean gap is smaller — measured
    0.205-0.265, not ~0.333, leaving only 0.055 of margin over the 0.15 floor at the
    tightest seed. And the value-noise edge/mid-cell slope ratio is 0.0010, not the ~0.01
    predicted. Full measured table in the checkpoint. **When a threshold is chosen, measure
    it and put the number in the comment.**
  - **Naming, both user directives recorded 2026-09-30 in `~/scripts/LLM/rules/default.md`:**
    no bare `x`/`y` (name the coordinate space — `cell_x`/`col`/`scale_x`), and no
    meaningless short locals (`s1`, `p`, `c`, `n`, `h`, `v`, `a`, `b`, `t` are all banned;
    `xorshift_1`, `sky_rgb`, `density`, `blend` are the replacements). The second directive
    covers **closure params and locally-introduced function names too**, not just
    parameters, so `|s|`, `|e|` and `|p|` had to go as well. `lhs`/`left_hand_side` was
    explicitly REJECTED: it names an equation role, and these are two lattice coordinates,
    so it carries less information than `x`/`y`. Full table: plan doc §5.2. Block 1's own
    `s1/m1/s2/m2/s3` were renamed to `xorshift_1/multiply_1/...` to match the comment
    sitting directly above them. **A commented-out SAMPLE is code one uncomment away, so it
    is held to the same naming as the real function it replaces** — a sample naming `|s|`
    where the live code names `spec` would silently regress the rename the moment @me
    uncomments it.
  - **Never reference code by an opaque label, in a comment or in prose (user directive
    2026-10-02).** `block 2/9`, `the 2/9 caller contract`, `same as 6/9` are banned. A reader
    landing on the line cannot resolve `2/9` to anything without counting back through the
    file, and the notation reads as a fraction or a date. Name the function instead: "the same
    column-to-lattice mapping `make_sky` uses", "the Hermite curve `value_noise` applies to the
    noise lattice", "the fBm octave ladder". The `N/9` notation is a **harness label** — it is
    what `sample-check.sh` and the `EXPECT_*` counts key on — and it survives only in the
    `TODO(human): begin/end block N/9` markers and the `// N/9 - name` section headers, where
    the function name already sits beside it.
  - **ALWAYS state the unit-test count for a function when handing @me a block (user directive
    2026-10-02).** @me got tired of asking "does this have unit-tests?" for every block. Every
    block handoff MUST lead with the number and the test names, e.g. "block 9/9 `validate_factors`
    — 2 tests: `factors_in_unit_range`, `validate_factors_rejects_bad_specs`". Say **0 tests**
    just as loudly, because that is the case @me needs to know about. Derive the count by
    measurement (`awk` over the `#[cfg(test)]` module, mapping call sites to their owning `fn`),
    never from the coverage table in this file — that table went stale the moment a fill landed.
    Also state the **falsifiability** count separately: N tests exist, but only M have a confirmed
    mutant in `mutations.sh` that turns them red. N and M being different is the interesting fact.

## gRPC Integration

**Surface inventory (2026-09-07):** implemented = 1 proto file (`crates/sstd-grpc/proto/editor.proto`), 1 service (`EditorService`: SwitchTab + CaptureScreenshot), 4 messages; designed = 12 services / ~113 RPC pairs across the wiki TDDs (~109 net unique). **Single schema source + single generated lib (enforced, #72):** `crates/sstd-grpc/proto/` is the ONLY schema dir; `sstd-grpc/build.rs` compiles every `*.proto` there via glob (new proto auto-builds, `rerun-if-changed` covers edits); every new proto ships 4 pieces in ONE commit — the `.proto`, its `include_proto!` in `sstd-grpc/src/lib.rs`, a row in `proto/README.md`, and the `TDD_gRPC-Service-Index` purpose text. Consumers MUST depend on `sstd-grpc` for proto/gRPC types — never hand-roll wire structs or re-generate `.rs` elsewhere (the JSON GDExtension `#[func]` bridge is a separate non-protobuf contract, not a second schema). gRPC != protobuf: the Service Contract is the deepest layer and already runs over a non-protobuf transport (`#[func]` bridge + `EditorCommand` mpsc). Services are built only when a consumer needs them (gRPC is an AI accommodation cost), not the full designed surface.

Three gRPC service contexts are designed, each on a separate port (localhost-only by
default, no auth). Only the Editor context has shipped — see the per-context status.

### 1. Editor gRPC — port 50051 (SHIPPED)

Bridges external editors (custom tile editors, Aseprite→SSTD pipelines, CI scripts) to the editor backend. All operations go through the shared `EditorState` — same validation, same CCMV (Config-Control-Model-View) constraints as the Godot editor UI.

- Import/validate terrain types, entity defs, screen files
- Query grid config, dimension compatibility
- List / export current editor state
- Follows the same bridge API shape as `SstdBridge` (terrain → import_terrain_types, etc.)

### 2. Simulator gRPC — port *TBD* (e.g. 50052) — DESIGNED, NOT BUILT

Controls the deterministic simulator for batch evaluation, AI training, headless testing.

- Step simulation N ticks
- Inject entity at tile position
- Query entity state, world state, combat log
- No display/rendering — pure data in/out

### 3. Game gRPC — port *TBD* (e.g. 50053) — DESIGNED, NOT BUILT

Runtime game interaction — multiplayer coordination, external AI opponents, spectator clients.

- Query game state
- Submit action (place entity, trigger ability, etc.)
- Stream game events

### Shared architecture

- The Editor server runs on a background tokio thread inside the Godot editor process
  (`editor/scripts/main.gd` holds `const GRPC_PORT := 50051`).
- Each context has its own proto service definition, combined in a shared `sstd-grpc` crate.
- Editor gRPC shares `Arc<RwLock<EditorState>>` with the Godot bridge.
- Simulator/game gRPC have their own state (world state, sim state).
- No auth/API keys — localhost-only by default; expose to network only via explicit config.
- **There is no `sstd-headless` binary.** Earlier notes in this file claimed one existed and
  could start all three servers without the Godot UI; it was never built and is not a
  workspace member (see `Cargo.toml` `members`). A headless server for CI / batch sim /
  AI training remains unbuilt design — tracked by the wiki `TDD_Simulator-Service-Contract`
  PLACEHOLDER page. Do not write code or docs assuming it exists.

### CCMV Constraint

All gRPC services must honor the **Config-Control-Model-View** (CCMV) architecture: every operation is validated against `sstd_config.sqlite3` config constants first, then processed through the Rust data model, and finally returned as structured data (never as raw display state). External tools bypassing CCMV (e.g., writing config values directly without going through the population system) must be rejected at the gRPC layer.

## Over-Engineering Audit Rule (2026-09-10)

The whole-repo over-engineering audit lives in the wiki
`TechnicalDesign/Engineering-Audit.md` (issue #73). It is a **ledger, not a
one-shot**: future sessions must run the page's 4 Delta-check greps and append a
delta row instead of re-auditing the whole tree. Baseline findings are ranked
there (biggest cut first); nothing was deleted. Any accepted/rejected cut is
recorded inline on that page.

## LUCK Stat

SSTD is strategic / no-RNG, so LUCK is a **deterministic, bounded modifier** — never a dice roll.

- **Deterministic, not random** (Decision, 2026-08-07): LuckBot companions apply a predictable,
  capped boost; no 2D20, no flat random, no bell-curve rolls for luck. Rolls stay out of the
  placement-strategy loop.
- **Behavior** (implemented @ `crates/sstd-core/src/luckbot.rs`):
  - `final_damage × (1 + %LUCK)` — additive-on-base, capped at `luck.bonus_cap` (default +25%)
  - Crit is a fixed cadence (`crit_interval`: every N-th hit), max luck → crit every hit
  - Drops use a guaranteed `rarity_floor` (luck raises the minimum tier), not weighted rolls
  - Neutral luck `0` → no effect (`×1.0`), so investing in a LuckBot is always a deliberate choice
  - All constants config-driven (`luck.*` keys via `populate_003`)
- Supersedes the earlier "Phase 2 Consideration" ±LUCK% to damage note; the deterministic stance is kept, now implemented as a bounded modifier with explicit crit cadence + rarity floor.

### Replay & seeded rolls

- **Persist the SEED, not rolls.** One `u64` seeds `sstd-core`'s dependency-free splitmix64
  (`seeded_roll(seed, counter)`); everything else (tiers, crits, damage) is derived data.
- `RollLog` (luckbot.rs) folds every `roll()` into a rotating `checksum()`; **same seed + same
  roll count ⇒ identical checksum** is the replay/CI invariant. Any call-order change, missing
  roll, PRNG swap, or config change breaks it.
- Rule: never persist a rolled tier directly as a replay source of truth; recompute it from
  the seed on replay.

## Aura & Movement Geometry

- AURA / radius and patrol/follow movement are core geometry (`within_aura`); actual
  ally-selection and target-following remain the engine's job.

## Pathfinding

- **No A*** — SSTD is a side-scroller; corridors are linear with occasional 2-3 way forks
- At fork joints, AI picks by priority rule (nearest enemy, weakest enemy, waypoint-route priority)
- Linear corridor segments: entities just walk forward, no pathfinding needed
- Waypoint-route system: entities follow waypoint chains; at junctions, fork-priority AI decides which branch to take

## Naming Conventions

### Coordinate & Unit — explicit suffixes required everywhere

- `world_tile_x/y` — tile grid positions
- `world_pixel_x/y` — continuous pixel positions (used for entity positions, physics)
- `world_pixel_offset_x/y` — sub-tile pixel offset (0..63)
- `local_tile_x/y` — screen-local tile coordinates (0..max-1)
- `screen_id` / `screen_id_y` — screen index within a corridor
- `*_pps` — velocity in pixels per second (e.g. `speed_pps: 640`)
- `*_px` — distance/size in pixels (e.g. `offset_px`, `width_px`)
- `*_tiles` — measurement in tile units (e.g. `radius_tiles`, `width_tiles`, `height_tiles`)

Schema exception: self-contained context (e.g. `tiles.x`, `tiles.y` in the `tiles` table)
needs no suffix.

Physics & timing:

- All velocity/timing values are authored **per-second** (pps, seconds) and converted to
  per-tick once at load via the `time_scale` multiplier.
- `time_scale` (GM Config, default `1.0`) scales all systems uniformly — movement,
  animations, cooldowns, DOTs stay in sync.
- Conversion: `speed_per_tick = speed_pps * time_scale / tick_rate`

Range/radius stays in tiles: `radius_tiles` is a grid query (spatial index AABB over tile
cells), not physics, so it needs no conversion to pixels. See `TDD_Tiles` for rationale.

### SQL column names

All SQL column names follow `snake_case` (code-enforced). Fixed `descriptionID` → `description_id` across wiki 2026-08-01 (TDD_Localization-System, TDD_Skill-Dependency-Graph, TDD_Skill-Designer-Templating).

### Config keys

All config keys follow `domain.snake_case` format (code-enforced). The wiki's `TDD_GM-Config.md` had bare `camelCase` keys in presets/cheatsheet (e.g. `baseDamage`, `mineSpawnRate`). Fixed 2026-08-01:
- Preset tables: `difficultyMultiplier` → `difficulty.multiplier`, `enemyHpMultiplier` → `difficulty.enemy_hp_multiplier`, etc.
- SQL examples: per-domain tables (`inventory_config`) → single `config` table per code
- Cheatsheet: all keys prefixed with domain + snake_cased
- Attribute keys in `TDD_Entity-Instance-System` (e.g. `attackRange`, `elementAffinity`) remain camelCase — those are entity attribute keys, not config keys.

## Status Badges

As of 2026-08-01 audit, most TDD/GDD pages describe planned systems with no code implementation (~80% design target). Recommended badge format for page headers: `**Status:** ✅ Implemented` / `⬜ Design Target` / `🔧 In Progress`. Not yet applied.

## Element Enums

Code has 6 (`Physical`/`Fire`/`Ice`/`Lightning`/`Holy`/`Dark`). Wiki documents 14 elements total (6 implemented ✅ + 8 planned ⬜) with 2 extra combo-only elements (Wind, Oil). Wiki header clarified 2026-08-01: dropped "12-element" claim, added explicit "8 planned" count.

## Rule of Thumb: Config-Based Constants

All tunable gameplay constants must live in `sstd_config.sqlite3` via the population system (`config.rs` POPULATIONS / `populate_NNN`). Code structs expose a `Default` ONLY as a fallback for an unseeded store — never as the runtime source of truth. The game always loads from `ConfigStore`. New systems: write the population script + keys + a `ConfigStore::<x>_config()` loader + loader test alongside the logic.

## Config Population Versioning

- Schema version bumps happen **only** when the editor has a "save configs" feature that can persist changes.
- Until then, default values can be changed in-place in `populate_001` (or a subsequent script) without bumping the version. Fresh databases get the latest defaults; existing databases retain whatever was seeded.
- Once the editor can save config overrides, any new population script must bump the version and old scripts must not be modified retroactively.

## TileSet (Multi-Tile Grouping) System

- `TileSetGrouping` (`scripts/resources/tile_set_grouping.gd`) is the primary authoring format — a `.tres` Resource with `key`, `display_name`, `width_tiles`, `height_tiles`, `tiles: Array`, `tags`, `source_image`.
- Each entry in `tiles` is a Dictionary with `local_x`, `local_y`, `terrain_key`, `elevation_tiles`, `z_depth`, `sub_tile_mask`, `source_col`, `source_row`.
- `terrain_key` doubles as the individual tile PNG filename: `{terrain_key}_32x32.png` in `editor/assets/tiles/`.
  - **The `_32x32.png` suffix is a deliberate literal, not a named constant** (@me, 2026-11-18). It is repeated across the Rust tool, the Rust bridge and the editor GDScript (7 Rust + 6 GDScript sites), and Rust and GDScript cannot share one constant, so naming it would mean two constants and the "respelling is one edit" goal would not be met anyway. A rename of the tile-file convention must therefore touch every site; grep `_32x32` before changing the suffix.
- `source_image` is the original spritesheet path; `source_col`/`source_row` are the grid position within it. Currently unused at render time (PNG extraction is done offline), but stored for provenance.
- `.tres` files in `editor/assets/tilesets/` are auto-discovered on Placement tab switch.
- The `validate()` method checks for duplicate positions, empty keys, and bounds.
- `resolve(base_x, base_y)` expands the group into flat terrain tiles with metadata.

### tileset_2-2.png (30° Grass Slope)
- Located at `editor/assets/samples/tileset_2-2.png`.
- Parameters (from Godot TileSet auto-detect): margins=(104,65), texture_region_size=(126,126), separation=(1,1). Pitch = 127px.
- Grid: 4 columns × 2 rows = 8 tiles, all with content.
- Each tile is 126×126 px in source, extracted and scaled to 32×32.
- Extraction tool was at `tools/extract-tiles/` (deleted after use). The Rust code used `image::imageops::resize(..., 32, 32, Nearest)`.
- Naming convention: `slope_30deg_{col}_{row}_32x32.png`.

## Tile Art Workflow

- Tile/entity pixel art is stored as **PNG files** on disk (`assets/tiles/{key}_{W}x{H}.png`, `assets/entities/{key}_{W}x{H}.png`), not in JSON/Dict.
- The native editor includes a built-in **PixelCanvas** for quick paint/touch-up and a **3×3 tiled preview** for seam checking.
- **Hybrid workflow**: PNGs can be created in external tools (Godot IDE, Aseprite, Photoshop) and imported via the "Import PNG" button. The two-way PNG roundtrip means no lock-in.
- PNG resolution matches the config tile size (default 32×32). External images are resampled with nearest-neighbor on import.
- **Parallax backdrop layers** (issue #68): **retired 2026-09-30.** The old path was `tools/slice-layers` (issue #74), which recovered 3 RGBA layer PNGs from a rendered parallax video by measuring horizontal displacement ("flow, not ML"). Its input MP4s are gitignored and local-only, so a clean clone can never re-run it. The tool is kept with `tools/slice-layers/README.md` documenting that caveat, but it is **not** the path to layers: the replacement is a planned `tools/gen-backdrop` crate that generates the 5-layer stack in-repo with a wrapping value-noise lattice (seamless under `repeat_size`). No external/CC0 art pack is used. See the #68 restack entry above and `docs/PLAN-2026-09-30-parallax-tutorial-stack.md`.
- **Preview MP4s are local-only** (user directive 2026-09-13): source renders `assets/samples/preview-with-parallax*.mp4` and the 1 fps frame dir are `git rm --cached`'d + gitignored — they will NOT go to the repo even with LFS. The derived `assets/backdrop_layers/*.png` are the committed artifact; regeneration needs the local files (replay command on TDD_Parallax-Background §4.1).

## Editor Tooling & Validation Commands

- Godot binary: `$HOME/bin/godot4` — **4.7.2.stable.mono** as of 2026-09-29 09:24
  (the symlink was repointed that day). `$HOME/bin/godot4.4` is still installed
  (4.4.1.stable) if a 4.4 comparison is needed. **Every baseline number recorded before
  2026-09-29 was measured on 4.4.1**, so they are stale for the canonical command — say
  which runtime a number came from, or re-measure.
- **Editor GDScript regression tests** (must pass after any editor change):
  ```bash
  $HOME/bin/godot4 --headless --path editor --script res://tests/test_screen_store.gd
  ```
  Expect `=== done, failures=0 ===`. Clean up any `editor/world.json` the tests write (gitignored).
- **Syntax check** a single script:
  ```bash
  $HOME/bin/godot4 --headless --path editor --check-only --script res://scripts/<file>.gd
  ```
- **Headless app boot** (surfaces node/scene errors): `$HOME/bin/godot4 --headless --path editor --quit-after 120`.
- After adding a new `class_name` global (e.g. `ScreenStore`, `ScreenMinimap`), run `godot4 --headless --path editor --import` once so other scripts resolve the type.
- `main.tscn` embeds the map/placement editors **inline** — the standalone `map_editor.tscn`/`placement_editor.tscn` are not what runs at runtime; edit `main.tscn` too.

## Editor Persistence Paths (#54 M1, 2026-08-18)

All runtime writes go under `user://data` (never `res://`, which is read-only in a packaged build):

| Path | Value | SQLite-configurable? |
|---|---|---|
| ConfigStore DB | `user://data/config/sstd_config.sqlite3` | No |
| Boot world pointer | `defaults.world_json_path` = `user://data/world.json` | Yes |
| Save-dialog file name | `defaults.world_file_name` = `world.zip` | Yes |
| Save/load dialog start dir | `defaults.file_dialog_dir` = `""` | Yes |
| Tile/stamp cache | `user://data/tiles` | No |

- `main.gd`: `USER_DATA_DIR := "user://data"`, `DEFAULT_WORLD_PATH := "user://data/world.json"`, `user_data_dir()` (globalized + mkdir). `_init_config_db` writes the config DB under `user://data/config/`.
- `map_editor.gd`: `_tiles_write_dir()` = `user://data/tiles`; `get_tile_image`/`_load_stamp_catalog` read user dir first then built-in `res://` fallback; `_register_tile_image` persists PNGs to the user dir.
- Data base dir override: deferred, issue #57 (CLI-arg-only, future).
- Test hygiene: world-restore tests persist the user:// PNG, so cleanups MUST wipe both `user://data/tiles` and `res://assets/tiles` copies (helper `_wipe_tile_artifact(key)` in `tests/test_screen_store.gd`).

## Dirty-State Save Prompt (#60, 2026-08-18)

- `main.gd` owns `is_dirty`. `mark_dirty()`/`clear_dirty()`; `_confirm_save_dirty()`
  returns 2=Save / 1=Discard / 0=Cancel (awaited modal; non-dirty skips -> 1);
  `_confirm_dirty_or_save()` is the guard for interactive loads.
- **Godot gotcha**: an `await`ed handler in `_notification(NOTIFICATION_WM_CLOSE_REQUEST)`
  does NOT block the engine — `SceneTree.auto_accept_quit` defaults to `true`, so the
  app quits right after the notification fires, even while the dialog awaits. Must set
  `get_tree().auto_accept_quit = false` in `_ready()` and call `get_tree().quit()`
  explicitly from the handler (dirty: after the prompt; clean: immediately).
- **Godot gotcha #2**: you CANNOT `await` inside a `_notification()` handler at all —
  Godot calls the handler and discards the returned coroutine, so code after the
  `await` never runs (the quit prompt "returned" but quit never fired). Use
  callback-driven dialogs there (connect button signals), not `await`.
- **World formats**: `.zip` = whole world package (primary, since #43). `.json` in the
  load/save dialogs = a single legacy screen. `user://data/world.json` = boot pointer
  file recording the active `.zip` path — never picked in a dialog. Dialog filter
  default follows the current world format via `_apply_world_default_filter` (#62):
  `.zip` when `world_package_path` is set, `.json` in legacy manifest mode.
- Dirty is set by map paint (`_paint_tile`), placement entity place/remove/clear,
  and cleared by `_save_world()` in either editor. Guards: quit
  (NOTIFICATION_WM_CLOSE_REQUEST), import dialogs (via `_on_import_file_guarded`),
  `new_project`/`open_project`.
- Test seam: tests call load/import methods directly (bypass the guarded dialog
  path) and never reach the modal; `_test_dirty_prompt` covers the flag mechanics.

## Prune Scan Hot Loops (#51/#53/#59)

Native bridge (`sstd-editor-bridge`) owns the scan hot loops; GDScript is the
oracle. Current front-end: `scan_signatures`+`scan_projections` (f64),
`scan_gate_pairs`, `build_variants`, `scan_exact_matches`, `a3_neighbor_hashes`,
`flip_of_bytes`, and `scan_canonical_coarse` (N*256, #59). `_a3_discover` slices
per-rep canon from `_canonical_flat` when the bridge produced it. Real catalog
(3346 tiles): full `_build_prune_plan` 5030 ms, dup_keys=1328.

## Screen Registry (ScreenStore)

- `editor/scripts/screen_store.gd` is the on-disk registry (`world.json`): maps `screen_id → (x, y) → file`, assigns `next_id`, and provides a per-screen cache.
- An **unregistered screen id is represented by position `(-1, -1)`** (sentinel) — never fall back to `Vector2i.ZERO`, which collides with the legitimate screen at `(0,0)` and caused test regressions.
- Guard screen ops with `_is_current_placed()` (`_screen_pos.x >= 0 and _store.is_occupied(...)`); cache/restore only for placed screens.
- On save/import of an unplaced screen, assign `_store.next_free_position()` before registering.
- Map editor writes `placed_entities: []`; `_merge_placed_entities()` re-attaches the cached entity array on save/clone so entity work isn't wiped.
- World coordinates: `world_x = screen_pos.x * grid_w + local_x` (wiki [TDD_Map-World § World Coordinates](https://github.com/HidekiAI/sidescroll-towerdefense/wiki/TechnicalDesign/TDD_Map-World)).

## Godot Scene Layout — a Control under a Control needs ANCHORS (2026-10-06, #101 B1)

Found when B1 added `BackdropView` to `editor/scenes/main.tscn`: the Simulator tab came up
**blank**. Reproduced and measured, then mutation-verified.

- **Anchors are what size a nested `Control`.** Full-rect fill is `anchor_right = 1.0` +
  `anchor_bottom = 1.0` with `grow_horizontal = 2` / `grow_vertical = 2`. With no anchors the
  rect is `0x0`, and a `SubViewportContainer` then drives its `SubViewport` to `2x2` — nothing
  draws and nothing errors.
- **`layout_mode` is an editor hint only; it sizes nothing at runtime.** Proven by mutation:
  flipping `layout_mode` back to `2` with the anchors kept still laid out correctly. Do not
  read a fix into it. (`layout_mode = 2` is the *right* value for a child of a `Container`
  such as `TabContainer`, but that is an editor-semantics question, not a sizing one.)
- **A `TabContainer` does not lay out an unselected child.** Reading sizes while the tab is
  hidden always returns `0x0`. That is a false measurement, not a defect: select the tab, then
  `await process_frame` twice.
- **A probe that assigns the value it then asserts on proves nothing.** The first B1 probe set
  `backdrop_view.size` by hand before checking `Viewport.size`, so it passed while the real app
  was blank. Assert on what layout produced, never on what you wrote.
- **Measure on a real window** (`DISPLAY=:0.0`, no `--headless`): the headless renderer is
  `RendererDummy`, so it cannot answer "does it actually draw".

## Tech Stack

- **Game/Editor Engine**: Godot 4 with Rust GDExtension (gdext)
- **Rust handles**: data persistence (SQLite3 editor data files), deterministic physics
  simulation (kinematic engine), entity validation
- **GDScript handles**: UI layout, input, node management, visual rendering in the editor
- **Data format for editor**: JSON files initially (prototyping speed), SQLite3 for production
- **Editor is a standalone tool** — not embedded in the game binary. Game and editor share
  Rust crates (physics, entity defs, terrain types) via a common `sstd-core` library.

## Build & Test Commands

There is **no CI and no `rustfmt.toml` / `clippy.toml`** in this repo — lint and format
checks are whatever you invoke by hand. Nothing gates a push.

```bash
# Rust (workspace)
cargo build -p sstd-core                                   # pure Rust, no Godot dep
cargo test  -p sstd-core                                   # the Rust gate
cargo build                                                 # whole workspace
scripts/build-bridge.sh                                    # GDExtension bridge -> editor/rust/

# GDScript regression suites (all four must pass after any editor change)
$HOME/bin/godot4 --headless --path editor --script res://tests/test_screen_store.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_image_to_map.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_terrain_brush.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_override_merge.gd
```

Gate on the **exit code**, not the printed `failures=0` line — see
[Test Harness Conventions](#test-harness-conventions).

## Alive-in-Field Canon (MEMO, #39)

- **Nothing organic in the field** is absolute: village NPCs (incl. ゲママ) never walk the
  dungeon/corridor. The only organic field presence is the hero/魔王 and the **冒険者
  exception** — and 冒険者 fight surrounded by their own bot retinue that takes the
  sacrificial hits; the organic hero only risks life in rare moments.
- **Gemama = enchant-drone proxy.** She programs an **enchant drone** at her forge; the
  drone patrols the corridor and emits the stacking-weapon-buff aura. No more
  "Walk-By Enchantment" with her on the field.
- **"Apprentice" is banned prose** (and as an identifier). Support units = **support
  bots / drones** (animated 魔石 objects, no life, HP = structural integrity). Code
  identifiers: `repairBotCount` / `repair_bot_count`. Config keys stay `repair.<domain>.*`.
- **Training Center = programming/training line for bots**, NOT an organic-staff academy.
  It derives bot role levels from supporting-sponsor characters (university model, parallel
  disciplines).
- The old `GDD_Apprentice-Repair` page was renamed -> **GDD_Repair-Bots** (both wiki and
  code-repo doc mirrors must stay in sync).
- Mirror files live in the wiki repo (`sidescroll-towerdefense.wiki`, branch `master`) and
  the code repo (`sidescroll-towerdefense`, branch `trunk`, `docs/`).

## Entity Scale & Height — Change Checklist (MEMO)

When **entity `width_tiles` / `height_tiles` values change**, all of the following must be
updated in sync — they drift independently and are easy to miss:

1. `editor/scripts/placement_editor.gd` — `_load_defaults()` fallback palette (`arrow_tower`,
   `ballista`, `catapult`, `stone_golem`, etc.).
2. `editor/scripts/entity_editor.gd` — `_add_defaults()` full-def palette (contains more
   stats: `max_hp`, `attack_power`, etc.).
3. `GDD_Gameplay.Bots-Drones.md` (in `sidescroll-towerdefense.wiki` repo, `GameDesign/`) —
   `## Scale & Height Reference` table + `> **Rationale**` note.
4. Re-render the height chart asset: the wiki embeds the PNG
   (`GameDesign/assets/scale_height_chart.png`) not the SVG (SVG renders unreliably on the
   GitHub wiki). Regenerate via:
   `rsvg-convert -x 2 -y 2 GameDesign/assets/scale_height_chart.svg -o GameDesign/assets/scale_height_chart.png`
   and commit PNG + SVG together.
5. Grid pixel size / screen tile-count changes (NOT entity heights) require updating the
   `SQLite3` config DB `editor/config/sstd_config.sqlite3` `config` table keys:
   `grid.tile_width_in_pixels`, `grid.tile_height_in_pixels`,
   `grid.max_tiles_per_screen_x`, `grid.max_tiles_per_screen_y`. Entity heights are **not**
   stored in SQLite.

Verify: `cargo test -p sstd-core storage` (entity_defs JSON round-trip) and headless export
via `scripts/build.sh`.

## Image-Stamp Importer (MEMO)

### What it does

`editor/scripts/map_editor.gd` **Stamp Image...** button: imports any-size PNG, the user
drags on the grid to pick the origin cell (defines slicing alignment), commit slices it into
32x32 cells, dedups, and paints each cell as `_tiles[x,y] = tileID`.

### Storage model (do NOT change lightly)

- **Screen JSON stays a flat sparse list**: `ScreenFile.tiles: Vec<ScreenTileEntry>` each
  carrying its own `{x, y, terrain}` (`crates/sstd-core/src/storage.rs`). It is NOT
  `tiles[x][y] = tileID`. Local position is stored; world position is computed at runtime
  (`world = screen_pos * grid + local`). The validator rejects duplicate `(x,y)`.
- **tileID->location heritage** = new optional `ScreenFile.stamp_maps: Vec<StampMap>`
  (Rust-validated via `StampMap::validate`): each `StampMap` has `stamp_key`,
  `grid_cols/rows`, `cell_size_px`, and
  `cells: [{tile_id, local_x, local_y, src_col, src_row, flip_h, flip_v}]`. A missing key
  defaults to an empty vec — old saves still parse.
- **Dedup catalog is GLOBAL + PERSISTED**: `_stamp_catalog` is seeded at `_ready()` from
  `assets/tiles/stamp_*_32x32.png`; NOT cleared per import (cross-stamp dedup). `_stamp_seq`
  resumes from the highest existing `stamp_N`.
- Each unique tile = one cropped PNG at `assets/tiles/stamp_N_32x32.png`, registered in the
  terrain palette; flipped duplicates collapse to the same PNG with per-cell `flip_h`/`flip_v`
  in `tile_data`.
- The composition brush is a runtime-only `TileSetGrouping` appended to
  `_tile_set_groupings` (local_x/local_y + terrain + flips); NOT persisted as `.tres`.

### Shared tileID concept (user requirement)

The concept: **position (x,y) has the value of the tile ID; the ID is shared across
placements; each placement may be X- and/or Y-flipped.** `tile_data.flip_h`/`flip_v` (both
supported; 180 deg = both) carry the per-cell flip flags; the same `stamp_N` key appears at
many cells.

### Verification

- Rust: `cargo test -p sstd-core` (110 tests, incl. `test_screen_file_json_roundtrip` with a
  `stamp_maps` entry).
- GDScript: `$HOME/bin/godot4 --headless --check-only --script scripts/map_editor.gd --quit`.

## World Files & Override Deltas (MEMO, #79)

### Which world file the editor actually loads

- Boot uses **`user://data/world.json`**, set by `DEFAULT_WORLD_PATH` in
  `editor/scripts/main.gd`. It does **not** read `res://world.json`.
- `user://` resolves to `~/.local/share/godot/app_userdata/SSTD World Editor/`. On this
  host that file is an **empty legacy manifest**, `{"screens": {}, "version": "0.2.0"}` —
  zero screens, no `.world` key. So the Terrain Editor loads at framework defaults, which is
  normal, not a fault.
- `editor/world.json` is gitignored and points at a dead `/tmp` path. **Ignore it** —
  nothing reads it.
- `editor/world.zip` is gitignored and untracked. It is local state, gets replaced
  wholesale, and must never be treated as a source of truth or a test fixture.

### A missing `terrain_overrides.json` is NOT data loss

`world_archive.gd:117` writes `terrain_overrides.json` **only when the delta is non-empty**,
and the read at `:181-184` is symmetric. That is correct delta semantics: a world matching
the framework exactly has nothing to record. A world with no overrides file is the **normal**
representation of a world at framework defaults.

This was misread as a data-loss bug and filed as #79. The overrides had belonged to a
1.26 MB / ~90-tile world that had been replaced by a different 3.8 KB / 2-tile world — two
different worlds, not one damaged world. Before claiming loss, check whether the world
actually diverged from `default_package/` in the first place.

- The pre-#76 world backup sits under `/tmp` and does **not** survive a reboot. The user
  decided on 2026-09-25 to **skip** it: do not restore it, do not chase it, and do not
  raise it again unless asked.

### `entity_overrides` is a dead channel

`world_archive.gd:18` defines `ENTITY_OVERRIDE_DIR`; `:113-116` writes a loop over an
always-empty dict; `:176-178` populates a load-result field **nothing reads**; the only
producer is a stub returning `{}` at `placement_editor.gd:598`. `world_entity_defs` is the
channel that is actually live. Removing a `save_world` positional parameter is a **breaking
contract change**, so it needs its own ticket — do not bundle it with a neighbouring fix.

## Test Harness Conventions (MEMO, #79/#80)

- Gate on the **exit code**, not the printed `failures=0` line. All four suites gate on exit
  code; verified 2026-09-26 at `test_screen_store.gd:51`, `test_image_to_map.gd:63`,
  `test_terrain_brush.gd:70`, `test_override_merge.gd:243` (the counter is spelled
  `_failures` in two of them and `failures` in the other two — the shape is what matters:
  `quit(0 if <counter> == 0 else 1)`). The exit code is authoritative — see #80, where an
  inverted ternary made a *passing* suite exit 1 and survived review because failing runs
  also exit non-zero.
- Write temp files to **`user://`**, not a hardcoded `/tmp` path. `OS.get_temp_dir()` is
  `/tmp`; a hardcoded deeper path is machine-specific and will not port.
- **Indentation is mixed across these files**: `editor/scripts/entity_editor.gd` uses
  **spaces**, `editor/scripts/terrain_editor.gd` uses **tabs**. Inserting a line with the
  wrong style is a **parse error**, not a behavioural mutation — this invalidated a whole
  experiment during #79. Grep the file's real indentation before injecting anything.
- `test_screen_store.gd` (86 `await` sites) has **no** completion tracking, so it is
  exposed to the silent-truncation failure mode. Tracked as #81, unproven — do not "fix"
  it blind.
- **KNOWN RED on 4.7.2 (issue #85), green on 4.4.1:** `test_screen_store.gd:947`
  `world-shared tile stored exactly once` fails because it counts every zip entry matching
  `begins_with("tiles/")`, and 4.7's `ZIPPacker` now emits a `tiles/` **directory entry**
  beside the two PNGs — count 3, not 2. `screens/` gained one too. The behaviour under
  test is correct on both runtimes (4 references across 2 screens -> exactly 2 stored PNGs;
  `load_world` returns both), so this is a **test bug surfaced by the toolchain change**,
  not a product regression. Do not read this red as a regression from whatever you just
  changed, and do not "fix" it by loosening an assertion that is not the one at fault.
- Assertions that count **zip entries** are coupled to `ZIPPacker`'s directory-entry
  behaviour, which changed between 4.4 and 4.7. Prefer counting file entries (skip names
  ending in `/`), and mutation-verify any such count: the current form cannot distinguish
  "2 PNGs" from "2 PNGs + 1 directory entry".
- Gate: `cargo test -p sstd-core` (110) plus `test_screen_store`, `test_image_to_map`,
  `test_terrain_brush`, `test_override_merge`, all under
  `$HOME/bin/godot4 --headless --path editor --script res://tests/<name>.gd`.

## Debug: Terrain Not Showing After Modifications (MEMO, #122)

If you edit hill/ground terrain in the simulator and it does **not** appear:

1. **Delete or rename** `editor/world.zip` (it's a local boot artifact).
   - The boot world loads this zip on start. If it already contains screens
     `(1,0)` and `(2,0)` with plain `dirt` tiles, `inject_simulator_hills()`
     early-returns and never injects `hill_up`/`hill_down`.
   - Renaming to `world.zip.disabled` lets the empty manifest load, then
     `inject_simulator_hills` adds the hills as walkable green terrain.

2. After deleting/renaming, restart the editor (or press **Reload Scripts**).
   - The ScreenStore will be rebuilt from the empty manifest.
   - `refresh_ground()` will re-query the ScreenStore and draw the hill tiles.

3. Walk the avatar **right (D key)** from the start (screen 0, x≈16).
   - Hills are injected on screens 1 (left‑edge 30° up‑slope) and 2 (jump hill).
   - The avatar starts on screen 0; they are not visible until you move right.

4. Verify with the periodic logging (`AVATAR_POS … RIGHT_EDGE_TERRAIN`) or
   by checking that `_ground_layer` draws green `hill_up`/`hill_down` rects.

---
## Known debt: `crates/sstd-core/src/physics.rs` (flagged 2026-11-11)

- **@me's complaint (2026-11-11):** `physics.rs` is illegible. It violates the naming rules
  (`t`, `e`, `mx`, `wx`, `first`, `Some(b)`, test `out`) and reads like a first draft.
- **History:** created 2026-10-25 in `9c4d897` (ground walk physics + bridge + world view
  groundwork, #122), touched 2026-11-08 (`5093982`) and 2026-11-09 (`a4085da`).
- **Live path:** the editor walker uses the GDScript `step_walker`; the bridge `walk_step`
  response is ignored. The Rust model is not the live movement path.
- **Legibility pass done (2026-11-11, #125, merged to `trunk` and closed):** short
  bindings renamed, the dead `ground_profile_px` (returned `Vec::new()`) deleted, helpers
  `world_bounds_px` / `world_tile_col_at` / `fall_damage_points` extracted, magic numbers named
  (`DEFAULT_FRAME_SECONDS`, `FALL_DAMAGE_THRESHOLD_PX`, `FALL_DAMAGE_POINTS`), and the module
  header now states the GDScript walker is the live path. Behaviour unchanged; public type and
  field names kept because they are the `walk_step` wire contract. Five tests added (fall damage
  past the safe drop, no damage within it, a flat-floor walk, a step up onto higher ground, and an
  airborne step up onto a ledge), plus a seven-mutant battery: M1-M5 and M7 each turn exactly one
  physics test red, and M6 (step up disabled) turns both step-up tests red.
- **Still open (not in #125):** `ground_y_for_column` rescans every tile per call, and
  `step_walker` still has no within-column slope interpolation, so it diverges from the live
  GDScript walker. Sync it to the ground profile before anyone treats the Rust model as
  authoritative.
- **Scope:** the cleanup had its own issue (#125, now closed); do not reopen that scope. The two
  remaining items above are the follow-ups, and each needs its own ticket.

## Slope: #124 accepted "for now", #126 is the real fix (recorded 2026-11-12)

- **@me's decision (2026-11-12): "accept (for now)".** #124 stays CLOSED. The merged fix is an
  interpolation between two per-column plateau Y values, which cut the largest single-frame rise
  from 32 px to 3.33 px, but the climb still stalls and the collision surface still misses the
  drawn 4:7 ramp by 9 to 37 px at column centres. Accepting it means the hop is tolerated, NOT
  that the slope is fixed; do not cite #124 as proof the slope works.
- **The next piece of work is #126** (`feat(sim): continuous ground_y(pos_x) so the collision
  surface matches the drawn slope`): a run-based ground profile, so a contiguous slope run is one
  line instead of seven plateaus, read by BOTH steppers (`editor/scripts/world_view.gd::step_walker`
  is the live path; `crates/sstd-core/src/physics.rs` has no within-column interpolation at all).
  Its acceptance line is #124's unmet criterion 3: feet Y equals the drawn surface at every column,
  to within 1 px. That is a representation change, so plan it before coding.
- **Do not fold in** the collision-bounds directive or the graduated fall-damage directive below;
  each needs its own ticket.
- **@me's side note (2026-11-23, NOT in scope for #126):** when deriving collision from art,
  consider documenting **Marching Squares** (contour extraction from the mask's scalar field) and
  **Ramer-Douglas-Peucker** (RDP, polyline simplification of that contour to few line segments) as
  candidate algorithms. The current #126 design already samples the per-pixel `solid_mask` directly
  and does not need either; this is a future-option note, not a change to the live mask sampler.
  Recorded here so it survives the session; discuss/plan separately before adding any code.
- **MEASURED 2026-11-17 (do not re-measure; these are the mask detector's real inputs).** The 7
  committed `editor/assets/tiles/slope_up_{0..6}_32x32.png` each carry EXACTLY TWO greys once
  alpha is off: air `0` and ground `155`, with ground on the bottom row. Pixel counts
  (air / ground, of 1024): `slope_up_0` 0 / 1024 (single grey, all solid), `slope_up_1` 154 / 870,
  `slope_up_2` 572 / 452, `slope_up_3` 66 / 958, `slope_up_4` 425 / 599, `slope_up_5` 15 / 1009,
  `slope_up_6` 279 / 745. Command:
  `magick slope_up_N_32x32.png -alpha off -colorspace Gray -depth 8 -format "%c" histogram:info:-`.
  So the bottom-row anchor alone resolves all 7 (`slope_up_0` is all-solid); no fuzzy guess is
  needed for them, and the flag must NOT fire on this family. This is a workspace-specific
  measurement, so it lives here and NOT in the lessons DB.
- **Step 1 scaffold + verification (2026-11-18, branch `feat/ground-profile-tool`).** The tool's
  8 `TODO(human)` blocks (`to_greyscale`, `uniform_patch_grey`, `remove_floating_specks`,
  `derive_solid_mask`, `flag_unresolved`, `terrain_entry_from_image`, `scan_tile_directory`, and
  the tile-scan branch in `main()`), its 8 in-source tests and 4 test helpers are in
  `tools/import-tiles/src/main.rs`. MEASURED after block 1 landed: `cargo check -p import-tiles
  --tests` = **11 E0308** (13 while all 8 blocks were still holes), which is exactly the remaining
  block holes plus their typed fns' "implicitly returns ()" -- **0 of any other error kind**;
  `cargo test -p import-tiles` was RED first (14 x E0425 `cannot find
  function`). The samples are PROVEN, not assumed: uncommenting all 8 blocks in a throwaway crate
  copy gives **8/8 green**, and the plan's T1-T6 mutants then each FIRE, PARSE and redden their
  named test (T1 reddens two). Two defects that proof caught and fixed: block 5's sample needed
  `use image::Rgba` (only `RgbaImage` was imported), and the Rec.601 luma weights sum to just
  under 1.0 in f64, so the sample ROUNDS -- without it a pure grey 155 reads as 154. The
  throwaway copy is `/tmp/user/1000/opencode/import-tiles-sample` (scratch, not the
  repo tree); do not re-derive either fix, the sample carries its reason on the line.

## Feature Request: collision bounds, not the avatar's art (recorded 2026-11-12, no issue yet)

- **@me's directive (2026-11-12):** the collision check must be based on a variable that names the
  BOTTOM of a bounding box (or sphere, or capsule), as a single contact point (hotpoint) or a contact
  line, and never on the avatar's pixel art. Reason: vehicles have no "feet", so a `feet_*` name
  cannot describe every walker.
- **Phase 1 (what @me wants first):** separate the stickman avatar's render node from its collision
  shape, so physics is driven by the collision bounds and the art only draws. The art may then be
  moved, scaled, swapped or replaced without moving the physics.
- **Why it matters today:** the module header said `pos_y` is "the feet" (it now says the
  ground-contact line, since #125) and the locals are still named `feet_was_y` / `feet_now_y`, but
  the live path writes `pos_y` to `_avatar.position`, the `Node2D`
  origin, which sits **mid-torso**: in `editor/scripts/avatar_stickman.gd` the head top is 9 px above
  the origin, the art's centre 2 px above it, and the drawn feet 5 px below it. Three different
  points, and only one of them has a name.
- **Naming to adopt:** `bounds_bottom_y` (or `contact_y`) for the collision coordinate, never `feet`,
  which is art-specific. A vehicle gets a contact LINE (two or more points) or a capsule, not a point.
- **A collision body is struck from the sides too, not only from the bottom** (@me, 2026-11-12, noted
  beside `feet_was_y` in `physics.rs`): the bottom point or line answers ground-walking; a
  rect/capsule/sphere also answers walls and ceilings. So the bottom hotpoint is the GROUND contact,
  not the whole collision model.
- **Contract risk:** `pos_y` is the `walk_step` wire field mirrored by `_walker_state` in
  `world_view.gd`, so renaming it is a two-sided change in one commit, like any other field rename.
- **Not started.** Do not fold it into #125 (legibility) or the slope decision (#124).

## Feature Request: fall damage from impact energy, not a flat hit point (recorded 2026-11-12)

- **@me's directive (2026-11-12):** fall damage must come from Newtonian physics and be determined by
  the fall HEIGHT, on a graduated scale. A drop of about 30 cm is a minor ankle sprain; a bone-breaking
  fall is a much longer drop. One flat hit point past one threshold is not the model.
- **The physics, which the module already carries:** `GRAVITY_PPS2 = 980.0` is 9.8 m/s^2 expressed in
  pixels, so the world is 100 px per metre. Impact speed is `v = sqrt(2 * g * h)` and impact energy is
  `1/2 * m * v^2`, which is linear in `h`, so damage can be derived from the drop height alone once a
  mass is chosen.
- **What that implies for the constants:** `FALL_DAMAGE_THRESHOLD_PX` (32 px = 0.32 m, impact 2.5 m/s)
  is already near @me's "30 cm, minor sprain" line, but `FALL_DAMAGE_POINTS` (a flat 1.0) has to become
  a band table or a curve: sprain at the low end, fracture at the high end, and a lethal band above it.
- **Not started.** The current behaviour is a flat 1 hit point past 32 px and is pinned by
  `landing_past_the_safe_drop_costs_one_hit_point`; changing it needs its own ticket and its own plan.
- **The wiki already specifies the graduated model:** `TDD_Physics` lists `fall_damage_per_tile`
  (10 HP per tile of free fall) and `fall_damage_min_tiles` (3 tiles before any damage). So the
  code's flat 1 HP past 1 tile (32 px) is a divergence from the documented design, not an idea that
  has only just appeared; the code is what needs to move.

## Repo hygiene: `editor/addons/` is 516 MB of vendored addon — gitignored in `trunk`

Verified 2026-10-01 by measurement, not assumption: **795 files / 516 MB**, of which
**235 are binary (510 MB)** — 223 Chromium `.pak` data packs (same binary family as
`.zip`), `libcef.so`, `libvulkan.so.1`, the `ziva_agent` shared object, and the
`zivacode` / `rg` / `ffmpeg` executables. Only 560 files are text. It is a third-party
addon (`ziva_agent`, `godot_ai`) dropped in by external tooling, not authored here.

- **`editor/addons/` is gitignored in `trunk`**, rule `editor/addons/*` (since #103's
  bridge_autobuild exception; the pre-exception `editor/addons/` rule dates from `f9d9047`).
  Verified by `git check-ignore -v editor/addons/`, which resolves to `.gitignore:47`. The
  branch that first carried this rule, `chore/godot-4-7-upgrade`, was a patch-id-identical
  duplicate and was **deleted 2026-10-04**; its content is in `trunk`, not pending anywhere.
  One exception is authored in-repo: `editor/addons/bridge_autobuild/` is re-included via
  `!editor/addons/bridge_autobuild/` (local pre-Run bridge rebuild plugin, #103). `git
  status` is therefore clean with respect to the 795 vendored addon files, and a
  `git add -An editor/` dry run stages only bridge_autobuild — none of the vendored blobs.
- **NEVER `git add -A` / `git add .`** in this repo. A blanket add would put half a gigabyte
  of vendored third-party blobs into git history permanently. `.gitignore` is a safety net
  for an accident, not permission for one; the explicit-path habit is the real guard.
- **`editor/project.godot` is committed** and pinned to the 4.7 feature level
  (`config/features=PackedStringArray("4.7")`, verified in `trunk`). The diff from 4.4 was
  Godot 4.7.2 rewriting the project file on open — the feature level plus new `[animation]`
  and `[dotnet]` sections. Same toolchain bump as known-red #85. It matches the installed
  runtime (`$HOME/bin/godot4 --version` = `4.7.2.stable.mono`), at the cost of a 4.4.1 open
  now warning or downgrading the file. **It drifts again on every `--import`**, so
  `git checkout -- editor/project.godot` after a Godot run that opens the project.
- Both were a **pre-existing condition, not a regression from any #68 work**, and neither
  belongs on the #68 feature branch. Do not read a dirty `git status` as leftover work of
  yours, and do not "fix" either inside #68.

**A counting method that lied, worth not repeating.** The first attempt to classify these
files used `grep -q $'\x00'`, which reported `LICENSE.md` and `README.md` as binary. Bash
strips the NUL out of the pattern, leaving an empty pattern that matches every line, so the
test was vacuous — and vacuous is exactly what reads as a confident answer. The replacement
counts NUL bytes per file. Its first binary control was 64 bytes, small enough that zero
NULs came out likely by chance (about 78%), so that control was redone at 65536. Only then
did the count cross-check exactly against `file --mime-encoding`: 235 binary, 560 text.
**A control that can pass by luck is not a control.**

## Provider Switching

The user switches between OpenCode and OpenRouter providers for LLM assistance. These
providers differ significantly in how input gets processed, and the user gets blocked at
times. **Always persist local data changes to disk immediately** — do not rely solely on
in-memory state or uncommitted git history. Write edits to files as you go. Commit is
separate from persistence; local file writes are the source of truth across provider
switches.

## Python is banned on this machine

Never use Python for any purpose — not scripts, one-liners, data inspection, or JSON
parsing. Use Rust, `jq`, or GDScript instead.

## Side note recorded mid-#161 (2026-11-24) - DO NOT act on it inside the current task

@me interjected a new direction while S1 (physics config population `006`) of issue #161 was
in flight. Recorded here verbatim in intent so it survives a crash or session switch; it is
NOT part of #161 and must be handled in a separate task/agent after the current step is
brought to a documented state:

> "take 'slope_grass_30deg_4x2.tres' to (firstly) convert to grids and tiles (whatever pixel
> dimension defined in config), then (secondly) silouette (i.e. to greyscale, etc) to generate
> collision based tiles, lastly overlay the collision alpha to the newly converted
> slope_gress_30deg_4x2.tres for our usage, and save it world.zip (or whatever we now do to
> bundle and make it persisted as default terrain for distributions)"

Intent: a three-stage pipeline over the grass slope TileSetGrouping resource - (1) expand the
group into grid cells and tile PNGs at the config-defined tile size, (2) derive greyscale /
silhouette masks into collision tiles, (3) overlay the collision alpha onto the regenerated
`.tres` for use, then persist the result as the default terrain in the current world bundle
(`world.zip` or the mechanism that now replaces it). Known context to carry into that task:
`TileSetGrouping` (`scripts/resources/tile_set_grouping.gd`) owns `key`, `width_tiles` /
`height_tiles`, `tiles[]` and `resolve()`; tile size comes from `grid.tile_width_in_pixels` /
`grid.tile_height_in_pixels` in the config DB; collision derivation already has a proven
bottom-row-anchor path in `tools/import-tiles` (`derive_solid_mask` / `flag_unresolved`) and
the 7 committed `slope_up_{0..6}_32x32.png` greys are MEASURED in the slope section above;
world bundling is currently the `.zip` path described in "World Files & Override Deltas".
Ticketed as issue #178 on 2026-11-25; document the approach before code and confirm whether
"default terrain for distributions" means the committed `default_package/` or the user-data
world bundle before choosing where to save.

### Planning scope for issue #178 (2026-11-25)

This ticket is a planning task only: document the implementation of the conversion tool, its
data storage, its data retrieval, and both transformation directions (Rust -> Godot 4 and
Godot 4 -> Rust). Do not add implementation code while planning. No implementation starts until
the plan is complete and passes the user-set 95/100 bar in the independent plan-to-ticket gate.

The destination question in the ticket was answered by @me during planning on 2026-11-25:
"default terrain for distributions" means the committed `editor/default_package/` (with the
committed tile catalog and authoring resources), NOT the user-data world bundle. That is the
decision of record. The ticket's COMMENTS block is empty, so the answer is persisted here and
in `docs/PLAN-2026-11-25-slope-conversion-tool.md` instead of being re-derived by a cold-start
reader.

Godot 4 GDScript timing uses `Time.get_ticks_msec()`; `OS.get_ticks_msec()` was removed from
the script API after Godot 3.

## Side note recorded 2026-11-26 - tile-art cleanup tool and TDD update; DO NOT act inside the current task

@me redirected the still-open preview scope question with a new feature direction. Recorded
verbatim in intent so a crash or session switch cannot lose it. The preview scope question
(Inspector only vs Inspector plus FileSystem thumbnail) is still unanswered and parked; no
tracking issue was found for it.

> Tool spec: first "clean up" these PNG files to remove excess junk such as text, and crop to
> the outer rectangle enclosing the whole grid (in `tileset_2-2.png` the full 4x2 grid, not
> each cell). Then whiteout/blackout the grid lines so those pixels become air (alpha = 0x00).
> Rescale the cropped, edge-cleaned image to multiples of the tile size from config (at 32x32
> a 4x2 grid becomes 128x64). Then "air color" the pixels that look like air by guessing /
> fuzzy logic, generating a collision mask with the same dimensions as the alpha channel,
> either greyscale 0x00..0xff or discrete 0x00 air / 0x80 water / 0xFF solid. Save the result
> as a "cleaned" PNG whose dimensions are divisible by the tile size, so a human can inspect
> and fix what the fuzzy guess missed. In phase II, once the human is satisfied, emit a
> metadata JSONC file describing each tile's position, dimensions, etc. for Rust to read:
> ART -> tool-cleaned data plus metadata -> Rust tech.

Clarification recorded 2026-11-26 after review: the quoted "crop to the outer rectangle" is the
cleaning region only. The 128x64 result at 32x32 requires slicing the eight cells at pitch 127
and resizing each cell to configured W x H, then assembling them 4 columns by 2 rows. A
whole-grid resize gives 512x256 and is not the contract.

Commit-marker directive (@me, 2026-11-26): when work is in flight, commit the current state early so a cold-start session has a commit to resume from; do not wait for the whole review cycle to finish.

Confirmed by @me on 2026-11-26: `editor/assets/samples/tileset_2-2.png` is the slope source;
`editor/assets/auto_sets/*.png` is not. Tile size comes from `grid.tile_width_in_pixels` and
`grid.tile_height_in_pixels` in the config DB. Existing collision derivation to build on is
`tools/import-tiles` (`derive_solid_mask`, `flag_unresolved`). Decode source PNGs with raw
`Image.new().load(path)`, never `(load(path) as CompressedTexture2D).get_image()` - the imported
texture keeps RGB under transparent pixels (shared lesson `01M85D7FS36ZSVZB20AMH53PCX`).

@me then said "update the TDD": the design of record for this tool belongs in the wiki
`TechnicalDesign/` repo, not in code-repo `docs/` (TDD/GDD location rule). Ticket-First is
satisfied by issue #178 (grass slope conversion tool), whose body was expanded on 2026-11-26
with this two-phase scope and the three preprocessing acceptance criteria. The separate
implementation ticket #239 (two-phase preprocessing implementation) opened on 2026-11-26 with the
same scope and all ten acceptance criteria; an implementation branch is still required before any
code, as the implementation gate in the plan says. Do not start it inside the parked preview
question; start a new agent for it, or finish that question first.

## Stateless-agent mini-checkpoint ledger (2026-11-25)

@me directive: every multi-step task in this repo must persist a LIVE-UPDATED mini-checklist.
A fresh, stateless agent picks up the FIRST unchecked box. An agent that hung mid-step is
resumed by re-running that box's recorded command from the persisted state. No agent may rely
on chat memory or on a previous agent's intention.

- The authoritative ledger is `docs/SESSION-CHECKPOINT.md` CURRENT STATE / NEXT MOVE. The
  task in flight also carries a `## Mini-checkpoints` section in its plan document.
- Every box carries the work name first, then the label in parentheses, a resume command, the
  expected exit code or evidence, and a partial-state recovery line.
- A box is checked ONLY when its evidence is persisted in the same commit that makes the
  change. A checked box with no evidence is stale and must be reopened.
- On a hang, the next agent re-runs the first unchecked box's command. If the tree is dirty
  in a way that box does not name, STOP and record the finding as its own issue. Do not guess
  which half of a step completed.

## Mini-step labels must never stand alone (2026-11-24)

When briefing @me, never use a bare `S1`, `S2`, and so on as the name of the work. Name the work
itself first, then put the label in parentheses as a cross-reference only, for example
"expose a public ground-profile snapshot from `physics.rs` (aka S2)". @me cannot scroll back to
the ledger to resolve a bare label. This restates the global "never cite plan or ticket shorthand
labels" rule after a slip on 2026-11-24.

## Interrupted instruction 2026-11-26: clippy and prettier wiring

@me interrupted the assisted Rust scaffold handoff with "I'm not sure clippy and|or prettier is
working?" Recorded here so it survives a session switch. Neither tool was changed before this
note, and the conversion scaffold was not branched into a lint/format investigation. Resolve it
in a new agent, or after the scaffold handoff and its documentation are complete.

## Interrupted instruction 2026-11-26: block legibility is not a follow-up

@me, on seeing the filled Rust conversion blocks: "yes, bump the counter on having block of logic
that are illegible because of 1) it's long wall of text; 2) each sub-blocks are uncommented on its
intention (these two rules should already exist)". Recorded verbatim so it survives a session
switch. Both rules are already global (the PRIME DIRECTIVE on intent comments and the
oversized-function review check); the slip was deferring them to a later review instead of doing
them in the fill. Lesson `01M8CXM1DBRVTJRDS4752F1QQQ` added to `shared.db` and its bypass counter
bumped; the scaffold-comment lesson `01M790F2SJ62FH48NNXRN4ZXSF` was bumped too. Apply the split
and the intent comments inside the in-flight fill, not as a separate task.

@me then pointed at two more illegible loops in the same file, still inside `main()` (the original
import path, before the two-phase conversion core): the tile-extraction double loop at line 1513
(about 80 lines, only one interior comment) and the `tile_sets.json` emission loop at line 1609
(about 70 lines, no interior comments). Request: "it should (ideally) be refactored to lambda
functions, or some way to make it a bit more legible". This is the same legibility pass as the
conversion-core split, not a new task; the next agent must apply intent comments to every
flow-chart node in both loops and extract named helpers, using the same rules as the rest of the
in-flight fill.

@me then stopped all forward motion on the file: "not moving forward until this entire file is
audited for illegible code!" Recorded verbatim. The gate is now: audit the WHOLE of
`tools/import-tiles/src/main.rs` (all ~2560 lines, not just the conversion core and the two loops
already named) for illegible blocks, missing intent comments on flow-chart nodes, banned bare/short
identifiers, magic numbers, and if/else ladders that should be `match`. Report the complete ledger
before making any further code change in that file. Do not resume the walkthrough or the refactor
until that audit is delivered.

@me then accepted the early-return `if` at line 1343 for now and narrowed the ask: "in that case,
at least comment each sub-blocks". Scope of that one change: a WHY comment above the mode dispatch
and a gist comment above every sub-block (request path, output dir, sign-off flag, run/failure,
early return), with no restructuring of `main()` and no `match` conversion. RESOLVED 2026-11-26:
the whole-file audit ledger was delivered and all findings were applied in one coherent pass, with
the converter fix and its mutation-verified guard in place and every gate green. No audit work
remains; this paragraph is retained as history.

@me rejected the block-by-block walkthrough on 2026-11-26: "just audit the whole g'dmaned file ...
rather than having me look at each blocks of illegible code blocks!" Recorded verbatim. Work rule:
finish the WHOLE-file ledger (every oversized or uncommented flow-chart block, banned identifier,
magic number, if/else ladder), then apply ALL fixes in one coherent pass and gate once. Do not
present one loop at a time and ask for "next"; the walkthrough is for the single final diff.

2026-11-28 side note, recorded verbatim before any further work: "The problem with .tres is that
I'd need Godot engine, what if I switch to custom rust-specific view framework?" This is a
project-level architecture question, not a settled decision, and it puts the in-flight world.zip
TileSet support on hold. No map-editor or archive code may be added until @me either answers the
question in a new agent or lets the current TileSet task finish and be documented first. The
question is whether a Rust-specific view framework could replace Godot and `.tres` for the editor;
no choice has been made. @me resolved the pause on 2026-11-28 with "I just want to see the damend
TileSet in the map and terrain editor", recorded verbatim: continue the existing full world.zip
TileSet support under #261 in this session. @me then clarified: "it's nto a question of research on
what to do if I swtich from GDScript, it's a hypotethical question of 'this is why I don't want
.tres!'" Recorded verbatim. There is no architecture-switch task and no framework research to do;
the side note is only the rationale for keeping TileSets in world.zip instead of `.tres`.

2026-11-28 format decision for #261, recorded verbatim: "how about per png file, have its
accomodated tileset json file, i.e. foo-32x32-4x2.png is a 4x2 tileset, then we need a
foo-32x32-4x2.tileset.json". The world archive therefore carries one `.tileset.json` beside each
atlas PNG under `tiles/`; there is no single central `tile_sets.json`. The filename states the cell
size and grid for a human, while the JSON is the machine contract for key, display name, dimensions
and entries. This supersedes the central-manifest wording in the first version of
`docs/PLAN-2026-11-28-world-zip-tilesets.md`.

2026-11-28 addition to the #261 format decision, recorded verbatim: "I'm also fine with a main
meta-index tile_sets.json that has index|list of all tileSets for that world.zip". So the archive
carries BOTH: one authoritative `.tileset.json` companion per atlas PNG, and a root `tile_sets.json`
listing the set names for external consumers. Loading stays driven by the per-PNG companions, so a
stale or missing index can never hide a set; saving regenerates the index from the sets written.
