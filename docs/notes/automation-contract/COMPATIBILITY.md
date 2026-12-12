# Automation Subsystem — Compatibility Policy

## Axes

This subsystem makes promises along these axes; each axis has its own compatibility tier:

| Axis | Stability tier (at 0.23) | Notes |
|---|---|---|
| Wire protocol envelope shape | Frozen | `{ok, result}` and `{ok, error: {code, details}}` shapes are stable. |
| `system.capabilities` schema | Additive-only | New fields under `supports.*` are additive; clients ignore unknown keys. |
| `supports.jobs.kinds` membership and order | Frozen | Byte-for-byte preserved from earlier freeze. Adding a kind is a major bump. |
| Per-code `error.details` shape (7 lifecycle codes) | Frozen at the 0.23 baseline | `script_blocker_lint`, `script_busy`, `script_external_declaration_not_allowed`, `script_compile_error`, `script_timeout`, `script_statement_budget_exceeded`, `script_runtime_error`. The 0.23 bump additively extends the timeout, statement-budget, and runtime-error shapes as documented below. |
| Request-validation tier error codes | Additive-only | New codes (e.g., `consent_required` in 0.9) may be introduced without major bump provided existing codes' details shapes are preserved. |
| Game-mode support | Best-effort | Verified against FO4; other modes inherit by structure but are not warranty-tested. |

## Contract Version

Historical runtime baseline: **0.23** (accepted lifecycle readback, flush, and script-safety closeout).

Current source/runtime diagnostics: **0.28 DEVELOPMENT**. `records.get` retains
`includeReadSetMeasurement:false` by default, strict opt-in options and a
measurement-only result. Existing omitted/false behavior remains unchanged.
True requires ten explicit budgets and six relative DATA paths, returns no full
rows or retention handle, and separates membership/discovery/field completeness.
The dedicated envelope/encoding budget errors and native incomplete-result/field
reasons are documented in [READSET-MEASUREMENT.md](READSET-MEASUREMENT.md).

0.26 adds `readSetMeasurementOptions.includeDiagnostics` (JSON boolean, default
false) and `diagnosticOptions`. True requires exactly three positive JSON integer
budgets: maxGroups <=64, maxSamplesPerGroup <=4, maxBytes <=9223372036854775807.
False/omitted never inspects the nested options. New keys require the live
`supports.readSetMeasurement.diagnostics` descriptor; older strict parsers need
not accept them. Diagnostic counts describe committed materialization/field
events, not unique failed records. Retention/accounting is independent of base
OwnedBytes, encoding and heap; completeness and omitted-event counts remain
explicit. Neither the original netstrings-v1 byte stream nor its hashes change.
The full response-envelope budget still covers added diagnostic JSON.

0.28 adds one daemon-visible failure mode. A response whose UTF-8 encoding exceeds the
serve limit (4 MiB pipe buffer minus 64 KiB headroom) is **never** written truncated:
the daemon answers with `error.code = "response_too_large"` and
`error.details = {bytes, limit}`, and keeps serving. Any exception during a single
exchange (including a pipe write failure) is now connection-local — the serve timer
records it and keeps polling, so one oversized or failed command can no longer disable
the listener or exit the process. Clients should key on `response_too_large` and narrow
the request (`limit`/`offset`); the previous behaviour truncated the frame or killed the
daemon. This is additive: no existing success shape, verb or error code changed.

The bundled MCP digest may expect 0.23 while the daemon reports 0.28. These are
different version surfaces; clients must inspect daemon capabilities. No new
verb, SDK GUID, save/flush contract, jobs membership or published release rN is
implied by this extension.

0.27 adds the optional boolean `records.copy_into` argument `copyRecordBody`
(default false, so every existing request keeps its current result). True is
accepted only for `mode:"override"` with `deepCopy:true`; either other
combination is `invalid_request` before any copy. With it, a record that owns an
`IwbMainRecord.ChildGroup` gets its own member payload copied through the native
record `Assign` seam plus a second element-level member pass, and then the child
group is added into the same override, instead of only the child-group content.
The `dfNoCopyAsOverride` rule is unchanged except that the WRLD max-height payload
(`MHDT`, which upstream flags for TES5/FO76/SF1 even though it is ordinary record
payload) is copied explicitly; `Large References`/RNAM still stays out. The
response echoes `copyRecordBody` and reports `copyRecordBodyMembersCopied` plus a
`copyRecordBodyDiagnostics` object. Clients must not infer any of this from
`supports`; send it explicitly and inspect the echo.

Acceptance is bounded to the observed Starfield Win64 session and its 188-file
population, with field, resource-window and lifecycle exclusions. It is not
general all-game support, live unsaved-edit or renderer acceptance, and does not
change release rN. Live diagnostic semantics have bounded acceptance, while
mechanical live-receipt and post-documentation verification remain pending
separately. Profile-content protection failed in the observed launch chain;
no-consent and clean xEdit dirty state do not establish an unchanged surrounding
environment. MO2 may persist its own configuration, and an outer requested
profile need not force the organizer's active profile. Verify both sources;
the exact writer and remediation remain unproven.

Previous source declaration: **0.24 DEVELOPMENT**, with bounded Starfield Win64
read-only runtime acceptance on 2026-10-28. This additive opt-in extension is not
a published release or general all-game/all-platform upgrade. The stability
table above and historical sections below retain their 0.23 baseline meaning.

### 0.24 DEVELOPMENT: exact leaf payload reads

- Adds JSON boolean `includeValueDetails` to `elements.get`, default `false`,
  and the descriptor `supports.elementValueDetails`.
- Omitted/false keeps the legacy factory and parent-navigation path. True uses
  a separate metadata-only path and adds `result.valueDetails`; it intentionally
  omits optional `shortName`, `value`, `summary`, and `editValue`. Clients opting
  in must not require those display fields or interpret raw angles as degrees.
- In that true path, `includeParents:true` returns identity-only native
  containment parents, not the legacy linked-field fallback or display summaries.
- Adds four feature-specific error codes with their own details. Existing script
  lifecycle codes, jobs, and save contracts are not changed by this extension.
- Supports only qualified stable physical f32/f64 and plain variable byte-NUL
  inline strings. Dynamic definitions and localized text are not supported.
- Finite f64 text now requires the system UCRT AMD64 codec with a local C numeric
  locale and exact bit verification, with no RTL fallback. The f32 path remains
  unchanged; nonfinite f64 bit reporting bypasses the codec. Additive descriptor
  fields are `f64FiniteTextBackend` and `f64FiniteTextAvailable`. The latter
  reflects the compile platform only, not successful DLL/export discovery.
- Codec creation failures have `value_details_unsupported` reasons. Failed
  numeric conversions keep `value_details_invalid_payload` / `float_roundtrip`
  and add `details.numeric` diagnostics; candidate text does not replace exact
  payload-bit authority. See the complete reason/field catalog in VALUE-DETAILS.
- Current-payload authority does not imply original-file bytes, persistence,
  scene completeness, or atomic multi-request consistency.

See [VALUE-DETAILS.md](VALUE-DETAILS.md) for the implemented source schema and
[examples/07-value-details-development.md](examples/07-value-details-development.md)
for illustrative examples and the bounded acceptance matrix. Five standalone
groups passed on Win64; live evidence covers 12 distinct f32 leaves plus a
repeat, one model string and four old/new default-response comparisons, with
six errors retained. Finite-f64 text has Win64 standalone evidence only. Live
f64, long inline strings, unsaved edits, other games/platforms and scene
union/snapshot remain outside acceptance. Post-documentation mechanical
verification is pending. No historical capture has been relabelled as 0.24
evidence, and illustrative examples have not become captures.

### Additive history

- **0.26 DEVELOPMENT** — opt-in owned rejection summaries, explicit diagnostic retention budgets and completeness, unchanged base encoding/default behavior.
- **0.25 DEVELOPMENT** — bounded SF1 CELL readset measurement and owned samples.
- 0.6: Phase 6A jobs/file-hygiene
- 0.7-0.9: Phase 6B/6C/6D + 6E freeze
- 0.10: Phase 12 (Starfield .esp write enablement)
- **0.11: Phase 13** — 9 new `elements.*` verbs + 2 backward-compatible extensions
- 0.12: Phase 14 — `supports.stringDecoding` UTF-8 inline decode disclosure
- **0.13: Phase 15A** — `supports.childGroupNavigation` and `\Child Group` read-side navigation
- **0.14: Phase 15B** — `supports.applyFilterExtensions`, `parentFormId`, and `*Regex` filter fields
- **0.15: Phase 15C** — `supports.referencesRecursive`, `supports.conflictStatusChildGroup`, `records.references.recursive`, and additive `records.conflict_status.result.childGroup`
- **0.16: Phase 15D** — `supports.createParentSpec` and optional `records.create.parent` for CELL/DIAL/QUST ChildGroup authoring
- **0.17: Phase 15H** — `supports.elementsChildrenPagination` and optional `elements.children.limit` / `offset` pagination with additive response metadata
- **0.18: Phase 15E** — extends `supports.createParentSpec` and optional `records.create.parent` for WRLD persistent/exterior CELL authoring
- **0.19: Phase 15F** — `supports.reverseNavigation` and optional `includeParents:true` on read verbs to emit `relations.parents`
- **0.20: Phase 15G** — `supports.applyFilterExtensions.multiPattern` and scalar-or-array OR semantics for `records.apply_filter` identifier pattern/regex fields
- **0.21: Phase 16** — `records.apply_filter` offset pagination, `limit>100` rejection, and Starfield small/localized header-flag capability updates
- **0.22: bounded daemon-surface fixes** — locator `path` omission defaults to `""`, and `records.copy_into` reports native Reflection / Unmapped FormID nil-copy reasons when diagnosed
- **0.23: automation contract closeout** — pending-save readback, `session.flush`, script policy preflight and partial-mutation reporting, `RecordByFormIDStrict`, `IntToStr64` / `IntToHex`, and sortable-container notices

## 0.23 (2026-08-11) — lifecycle readback, flush, and script-safety closeout

This is an additive contract bump. No 0.22 field or command was removed, renamed,
or semantically narrowed. Behavior note: the new script policy preflight can
refuse entry scripts that 0.22 executed — a symbol outside the policy ledger,
host-global, declared-routine, and keyword/type allowlists now fails with
`policyPreflight:true` before `Initialize` (non-mutating) instead of being denied
at runtime mid-run. Consumers upgrading should treat this as an
acceptance-surface change and re-validate scripts that call ledger-unadmitted
symbols (e.g. unregistered stock builtins such as `Format`/`Length`).

- Added to `session.get_dirty_state` and `session.save.result.dirtyState`:
  `pendingShutdownFiles` and `pendingShutdownCount`. Each pending entry contains
  the queued `tempFile` plus the loaded `file` summary. Pending rename state is
  independent of dirty state, so `dirty:false` can coexist with pending entries.
- Added command `session.flush`, capability `supports.sessionFlush`, and
  capability `supports.pendingSaveReadback`. `session.flush` is consent-gated,
  drains pending renames with per-file results, and cleanly exits only after its
  response has been written and flushed. It refuses dirty sessions without
  `force:true`; failed renames remain queued and visible for process-exit retry.
- Added `scripts.run` policy-preflight details: `policyPreflight`,
  `deniedIdentifier`, `preflightLine`, and `preflightColumn`. A denied entry-script
  call fails before `Initialize`, so it cannot mutate plugin state.
- Added `scripts.run` failure mutation details on runtime/exception, timeout, and
  statement-budget failures: `mutationsAppliedBeforeFailure`, conditional
  `modifiedFilesBeforeFailure`, and `preExistingDirtyFiles`.
- Added script-side `RecordByFormIDStrict`, `IntToStr64`, and the two-argument
  Int64-semantic `IntToHex`. Legacy `RecordByFormID` is unchanged.
- Added `supports.sortableContainerNotice` and the advisory `sortInvalidated` /
  `notice` fields on successful writes beneath sorted containers. The notice is
  non-blocking and absent when no sort invalidation occurred.

## 0.22 (2026-07-08) — locator default + copy_into nil-copy diagnostics

- Changed: locator `path` is no longer field-presence-required. Omitted `path`
  defaults to the record root and resolves identically to `path:""`.
- Preserved: `file` remains required, `formId` remains optional unless a command
  explicitly requires record identity, and resolver semantics are otherwise
  unchanged.
- Changed: when `records.copy_into` receives nil from native `wbCopyElementToFile`,
  it still returns `mutation_not_allowed` but now forwards the diagnosed native
  Starfield Reflection refusal or Unmapped FormID / missing-game-master refusal
  instead of collapsing both to the generic copied-record identification message.
- Preserved: unrecognized nil-copy failures keep the pre-0.22 generic message.

## 0.21 (2026-07-06) — Phase 16 apply_filter pagination + Starfield flag capabilities

- Added: `records.apply_filter.limit` defaults to 100 and is capped at 100 hits
  per page. `limit > 100` is rejected as `invalid_request` instead of silently
  clamping.
- Added: `records.apply_filter.offset` counts matched records, not raw record
  indices. Responses include `offset`, `limit`, `truncated`, and `nextOffset`
  when another page is available.
- Added: `supports.applyFilterExtensions.pagination` documents the cursor field,
  max/default limit, over-cap rejection, and matched-record offset semantics.
- Added: `supports.filesCreate.flags` and `supports.fileHygiene.headerFlags`
  advertise `small` and `localized`; `small` is an alias of `esl` for the
  Starfield light slot, and summaries/header readbacks expose localized state.

## 0.20 (2026-06-15) — Phase 15G apply_filter multi-pattern OR

Design: `docs/plans/2026-06-15-xedit-phase15g-apply-filter-multi-pattern-design.md`.

- Added: the five existing glob fields and five existing regex fields under
  `records.apply_filter` now accept either a scalar string or an array of strings.
  Scalar strings preserve the pre-0.20 behavior as a length-1 internal array.
- Added: within one `*Pattern` or `*Regex` array, matching uses OR semantics.
  Predicates across different fields remain AND-composed.
- Added: request-boundary `invalid_request` with
  `error.details.invalidField` for empty arrays, arrays longer than 32 entries,
  or non-string array elements.
- Added: `supports.applyFilterExtensions.multiPattern` capability block declaring
  scalar/array support, `maxArrayLength:32`, `semantics:"OR"`, and the ten
  fields to which it applies.
- Preserved: same-identifier `*Pattern` + `*Regex` conflicts are still rejected,
  regex timeout and slot-saturation accounting remains per regex evaluation, and
  all scalar Phase 15B `apply_filter` behavior remains backward-compatible.

## 0.19 (2026-06-15) — Phase 15F reverse navigation parent relation

Design: `docs/plans/2026-06-15-xedit-phase15f-reverse-navigation-design.md`.

- Added: optional `includeParents` boolean arg, default `false`, on
  `records.get`, `records.find_by_form_id`, `records.find_by_editor_id`,
  `records.master_or_self`, `records.winning_override`, `elements.get`, and
  `elements.children`.
- Added: when `includeParents:true`, each affected record/entry gets
  `relations.parents`, an array of standard shallow record summaries with
  locators. The order is nearest-first and the depth is capped at 16.
- Added: top-level records return `relations.parents: []` when explicitly
  requested. When omitted or false, `relations.parents` is absent to preserve
  pre-0.19 response shape.
- Added: `supports.reverseNavigation` capability block documenting the opt-in
  arg, applies-to verb list, relation key, max depth, and ordering.

## 0.18 (2026-06-15) — Phase 15E records.create WRLD parent-spec

Design: `docs/plans/2026-06-15-xedit-phase15e-wrld-parent-spec-design.md`.

- Added: `WRLD` to `supports.createParentSpec.supportedParents`.
- Added: `records.create.parent` WRLD shapes for CELL authoring:
  `subGroup:"Persistent"` returns or creates the persistent worldspace CELL, and
  `coords:[x,y]` creates or returns the exterior CELL at signed int16 grid coords
  through xEdit's native `CELL[x,y]` path.
- Added: `supports.createParentSpec.subGroupVocabulary.WRLD:["Persistent"]`,
  `wrldCoords:true`, and `wrldRequiresCellSignature:true`.
- Evolved: the Phase 15D WRLD deferral fields remain present for additive
  `system.capabilities` clients. In 0.18+, `unsupportedParents` is the empty
  array `[]`, and `wrldDeferralReason` is retained as the sentinel
  `"superseded-by-0.18"` because WRLD is no longer deferred.
- Unchanged: non-CELL signatures under WRLD parents fail with `invalid_request`;
  create signature validity otherwise remains native xEdit behavior with no
  CLI-side signature allowlist.

## 0.17 (2026-06-15) — Phase 15H elements.children pagination

Design: `docs/plans/2026-06-15-xedit-phase15h-elements-children-pagination-design.md`.

- Added: optional `elements.children.limit` integer, default `200`, valid range
  `1..1000` inclusive. Values outside that range return `invalid_request`.
- Added: optional `elements.children.offset` integer, default `0`, valid range
  `>= 0`. Negative values return `invalid_request`.
- Added: response fields `count`, `total`, `offset`, and `truncated` beside the
  existing `children` array. `total` is the native immediate-child count and does
  not include synthetic ChildGroup stubs.
- Preserved: the Phase 15A `object.kind:"child_group"` navigation stub remains
  additive, but now appears only on the first page (`offset:0`) and counts as a
  returned entry, not as part of `total`.
- Added: `supports.elementsChildrenPagination` capability block documenting the
  default limit, maximum limit, and response metadata fields.

## 0.16 (2026-06-15) — Phase 15D records.create parent-spec

Design: `docs/plans/2026-06-15-xedit-phase15d-records-create-parent-spec-design.md`.

- Added: optional `records.create.parent = {file, formId, subGroup?}`. When
  supplied, `records.create` authors into the addressed parent record's ChildGroup
  instead of a top-level file group.
- Supported parents: `CELL`, `DIAL`, and `QUST`. `CELL` accepts
  `subGroup: "Persistent" | "Temporary" | "Visible when Distant"`; omitted
  `subGroup` defaults `REFR`/`ACHR`/`PGRD`/`LAND`/`NAVM` to `Temporary` and other
  signatures to `Persistent`.
- Deferred: `WRLD` parent-spec returns `invalid_request` with
  `error.details.unsupportedParent: "WRLD"` because Block/Sub-Block parent
  resolution is a later-phase problem.
- Added: `supports.createParentSpec` capability block documenting supported
  parents, CELL subgroup vocabulary, defaults, and WRLD deferral.
- Unchanged: callers omitting `parent` keep the pre-0.16 top-level
  `records.create` behavior. Signature support remains native xEdit behavior; no
  CLI-side signature allowlist was added.

## 0.15 (2026-06-15) — Phase 15C references + conflict ChildGroup descent

Design: `docs/plans/2026-06-15-xedit-phase15c-references-conflict-childgroup-descent-design.md`.

- Added: optional `records.references.recursive` boolean argument. Default remains
  `false`; when true on a populated ChildGroup-owning record, the response unions
  outgoing references from ChildGroup-owned child records and applies dedup/limit
  semantics to the aggregate result.
- Added: `records.conflict_status.result.childGroup`, omitted when the target has
  no populated ChildGroup. The sub-block reports aggregate child count,
  per-signature totals/conflicting counts, `hasConflict`, and a capped
  `conflictingHits` summary list.
- Added: `supports.referencesRecursive` and `supports.conflictStatusChildGroup`
  capability blocks describing the opt-in recursion flag and childGroup conflict
  result block.
- Unchanged: existing `records.references` shallow behavior when `recursive` is
  omitted/false, and existing main-record `records.conflict_status` fields.

## 0.14 (2026-06-15) — Phase 15B apply_filter parent + regex

Design: `docs/plans/2026-06-15-xedit-phase15b-apply-filter-parent-and-regex-design.md`.

- Added: `records.apply_filter.parentFormId`, a read-only predicate that matches
  records whose xEdit container/ChildGroup ownership chain contains the supplied
  load-order MainRecord FormID.
- Added: five regex alternatives to existing glob fields: `editorIdRegex`,
  `displayNameRegex`, `fullNameRegex`, `baseEditorIdRegex`, and
  `baseDisplayNameRegex`.
- Added: `supports.applyFilterExtensions` capability block describing the parent
  predicate, regex engine (`System.RegularExpressions.TRegEx`), fields,
  case-insensitive partial-match behavior, pattern/regex conflict rule, and
  `result.regexTimeouts` metadata field.
- Added: request-boundary `invalid_request` details with `invalidField` for
  invalid regex syntax and same-field pattern/regex conflicts.
- Unchanged: existing glob fields and non-regex `records.apply_filter` response
  envelope. The optional `regexTimeouts` field is omitted when zero.

### Phase 13 additive surface (0.11)

New commands:
- `elements.set_native_value`
- `elements.set_to_default`
- `elements.clear`
- `elements.move_up`, `elements.move_down`
- `elements.next_member`, `elements.previous_member`
- `elements.edit_capabilities`
- `elements.assign_templates`

Extended (backward-compatible) commands:
- `elements.add_child` — optional `targetIndex`, `templateIndex`, `templateName`
- `elements.copy_child_to` — optional `targetIndex`, `addRequiredMasters` (default `false`)

New capability block: `supports.elementsMutation` (see `contract-reference.md`).

Frozen Phase 6E `supports.jobs.kinds` membership and order unchanged.

### Phase 15A additive surface (0.13)

- Added: `supports.childGroupNavigation` capability block advertising the
  `\Child Group` locator prefix, the four parent signatures (CELL / WRLD /
  DIAL / QUST), the sub-label vocabulary, the GroupType integer mapping,
  and the `recordLocatorReentry: true` flag.
- Extended: `elements.children` appends a trailing `object.kind:"child_group"`
  navigation stub when the target record has a non-empty `IwbMainRecord.ChildGroup`.
- Extended: locator-path resolver accepts the `\Child Group` prefix on the read
  side (`xeAutomationRequireElement`); the prefix is rejected on the write side
  (`xeAutomationRequireOwnedElement`) — synthetic ChildGroup paths are
  navigation-only. Mutate child records via their flat FormID locator.
- Unchanged: all existing verbs, signatures, and response envelopes for paths
  that do NOT start with `\Child Group`. Backward compatibility verified by
  CG-BWC-001 on the MO2-backed FO4 harness.

Note: clients should not assume new `object.kind` enum values are exhaustive.
Forward compatibility requires that unknown `kind` values are ignored.

## What `0.23` promises

The `0.23` public wrapper-facing contract surface comprises:

- **Wire envelope shapes**: `{ok: true, result: <value>}` for success; `{ok: false, error: {code: <string>, details: <object>}}` for failure. Both shapes are stable across `0.x` versions.
- **`system.capabilities` schema**: top-level `contractVersion` (string), `supports.transport.*`, `supports.jobs.kinds` (frozen membership and order — see below), `supports.jobs.options`, `supports.scripts.execution.*` including `overlapPolicy = "single-process-single-runner"`, `busyHolders`, `failureMessagesOnError`, the new-in-0.9 `iKnowWhatImDoing` boolean reflecting daemon launch state, and the additive `supports.elementsMutation`, `supports.stringDecoding`, `supports.childGroupNavigation`, `supports.applyFilterExtensions`, `supports.referencesRecursive`, `supports.conflictStatusChildGroup`, `supports.createParentSpec`, `supports.elementsChildrenPagination`, `supports.reverseNavigation`, `supports.pendingSaveReadback`, `supports.sessionFlush`, and `supports.sortableContainerNotice` surfaces introduced through 0.23.
- **`supports.jobs.kinds` membership and order**: byte-for-byte preserved from the earlier freeze. The exact list is enumerated in `contract-reference.md`. Adding, removing, or reordering any kind is a major bump.
- **Per-code `error.details` shape for the 7 lifecycle codes**: `script_blocker_lint`, `script_busy`, `script_external_declaration_not_allowed`, `script_compile_error`, `script_timeout`, `script_statement_budget_exceeded`, `script_runtime_error`. The full 0.23 baseline is documented in `contract-reference.md`; future changes require another contract bump.
- **New request-validation tier error code `consent_required`**: `error.details = {deniedReason: string, commandName: string, mutationCategory: string}`. Returned at the request boundary when a mutating command is issued against a daemon launched without `-IKnowWhatImDoing`. Does NOT carry script-lifecycle fields (`messages`, `messagesTruncated`, `ranInitialize`, etc.) because no script execution has begun.
- **Locator semantics**: file-by-name and master-by-id resolution rules from `0.8` are preserved. As of 0.22, omitted `path` defaults to `""`.
- **Durability semantics**: `session.save` saved-files vs pending-shutdown distinction from `0.8` is preserved and now has explicit pending-queue readback plus the `session.flush` drain-and-exit path.

The full schema reference, per-field types, and per-command envelope examples live in `contract-reference.md`.

## What counts as breaking

- Renaming any field present in `0.23`.
- Removing any field present in `0.23`.
- Semantically narrowing the meaning of any field present in `0.23`.
- Adding a member to or reordering `supports.jobs.kinds`.
- Adding a field to or modifying any frozen 7-code lifecycle `error.details` shape.

## 0.29 — `terrain.land_layers`

Additive: one new read-only command that returns per-cell LAND landscape data (DATA flags, the
BTXT/ATXT layer table with quadrant and LTEX reference, VTXT alpha payloads, optional VHGT) for an
inclusive worldspace cell grid. Requests are bounded by `maxCells` (1..64); responses stay inside
the 0.28 reply limit. No existing command, field or default changed, so 0.28 clients keep working.

## 0.30 — `cell.references`

Additive: one read-only command that returns every REFR/ACHR of a cell (persistent and temporary
groups, or an exterior cell addressed by WRLD + grid) with base-object resolution, Data-relative and
logical model paths, raw DATA transforms, XSCL, disabled/deleted flags and paging. No existing
command, field or default changed, so 0.29 clients keep working.

## 0.31 — decoded VHGT rows, strict arguments

Additive/behavioural: `terrain.land_layers` now returns the decoded 33x33 VHGT vertex grid plus
offset and `hasHeights` (accepting `includeHeight`, `includeHeights` and `heights`), and both
`terrain.land_layers` and `cell.references` reject unknown arguments with `invalid_request`
instead of silently ignoring them. Replies that were valid under 0.30 stay valid; only the
height block and typo handling changed.

## 0.32 — grid mode covers every CELL of a grid

Behavioural fix: WRLD+grid mode of `cell.references` now merges all CELL records whose `XCLC` matches
the requested grid (Starfield splits one grid across records) and reports `grid.cellCount` /
`grid.cells[].referenceCount`; `total` is the merged count. Single-cell worldspaces (TES5, FO4) return
the same numbers as 0.31.

## 0.32 — documentation correction: rotation is degrees

`cell.references` has always reported `rotation` in degrees (xEdit's angle type exposes degrees), but
the 0.30 section of the contract reference claimed radians. The text is corrected; no behaviour change
and no version bump.

## 0.33 — rotation unit is declared

`cell.references` replies now carry `rotationUnit: "degrees"` at the top level and `unit: "degrees"`
inside each rotation vector. Values are unchanged; the field only removes the ambiguity that made one
consumer convert twice and another not at all. No other command emits an angle.

## 0.34 — lazy reverse references

Behavioural: automation serve starts without the reverse-reference table (much faster cold start) and
`records.referenced_by` fails with `references_not_built` until the session is relaunched with
`buildRefs:true` / `-buildrefs`. Every other command behaves as before; `system.capabilities` gains
`referencesBuilt`, `referencesRequested` and `supports.buildRefsOption`.

## 0.35 — light radius + on-demand reference build

Both additive: `cell.references` accepts `includeLightRadius` and then adds `lightRadius` to `LIGH`
rows only (byte-identical reply without it), and `system.build_references` lets a lazy session build the
reverse-reference table in place instead of restarting (blocking for the duration, idempotent).

## 0.36 — Starfield light blocks + override diffs

`includeLightRadius` now also reports Starfield's `lightData`/`areaLight`/`baseLight` and labels the
XRDS unit as `native` (it is not a world-unit radius there); TES5/FO4 replies are unchanged. New
`records.diff_against_master` returns the element-level diff between an override and its master.

## 0.37 — resolved cell lighting and TES5/FO4 light prototypes

`includeLightRadius:true` additionally returns `baseLight` on TES5/FO4 `LIGH` rows and a `cellLighting`
block (local XCLL, its LGTM template, and the inheritance-resolved `effective` values) for interior
cells. The reply without the flag is unchanged.

## 0.38 — FO4 fields for the light list

`includeLightRadius` now also emits `baseLight.fadeValue` (FNAM), the FO4 light scalars
(`constant`/`scalar`/`exponent`/`godRaysNearClip`) and FO4's height-fog cell-lighting fields. TES5
replies gain only `fadeValue`; both changes are additive and gated on the flag.

## 0.39 — winning cell references

`cell.references` now defaults to the effective load order for CELL and WRLD+grid
requests. An override supplies row values without changing its originating locator;
`sourceFile` distinguishes the two. New references in plugin child groups are
included. Set `winning:false` to reproduce the addressed-file enumeration and row
shape from 0.38. As before, the command does not persist edits.

## 0.40 — water metadata on demand

`includeWater:true` adds water metadata to TES5/SSE and FO4 `cell.references`
and `terrain.land_layers`. For the latter, only the opt-in shape includes
resolved CELLs without LAND in `cells[]`; test `landPresent` before reading
LAND payload. Omission and `false` preserve the 0.39 response.

## 0.41 — terrain grass metadata on demand

`terrain.land_layers {includeGrass:true}` adds canonical texture keys and
shared LTEX and GRAS tables on TES5/SSE and FO4. Omission and `false` preserve
the 0.40 result bytes. No new sampling behavior is implied.

## 0.42 — Starfield water and WRLD large references

`includeWater:true` is now supported on Starfield. The common CELL water
shape is accompanied by the sparse authored WRLD data in
`worldspace.water.starfield`; omission or `false` retains the 0.41 result.
`world.large_references` is a new paged read command and does not change
existing commands.

## What stays additive

- New fields under `supports.*` subtrees.
- New request-validation tier error codes with their own `error.details` shapes.
- New examples in the `examples/` directory.

## Major-bump triggers

A `1.0` or later `0.x` bump is triggered by any breaking change as defined above. The capability descriptor `contractVersion` documents the current major/minor contract version.

## Forward path notes

A future async `scripts.run` or worker-thread script execution requires moving daemon execution off the GUI thread. That is a `1.x` change with explicit migration documentation, not a `0.x` additive evolution. Clients that depend on synchronous semantics today are safe.
