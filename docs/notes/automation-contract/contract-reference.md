# Automation CLI Contract Reference

This reference distinguishes the accepted wrapper-facing contract from explicitly
marked development additions. Historical JSON examples retain their capture
links in `examples/`. Source-derived development examples are not runtime captures
and must not be counted as acceptance evidence.

## Versioning

- Historical runtime baseline: `contractVersion: "0.23"`, accepted on the FO4 MO2-backed harness.
- Current source declares `contractVersion: "0.28"`. 0.28 adds the bounded-reply contract:
  a response over the serve limit is refused with `response_too_large` instead of being
  truncated, and a single failed exchange never retires the daemon (see
  [`Oversized responses (0.28)`](#oversized-responses-028)).
- 0.27 adds the optional
  `records.copy_into` argument `copyRecordBody` (see
  [`records.copy_into` record-body copy (0.27)](#recordscopy_into-record-body-copy-027));
  the 0.26 read-set diagnostics extension below is unchanged.
- Current source and bounded Starfield Win64 live diagnostics declare
  `contractVersion: "0.26"`. The 0.25 `records.get.includeReadSetMeasurement`
  surface is extended with optional owned rejection summaries. Measurement and
  diagnostics have separate budgets and completeness; the original netstrings
  encoding/hashes remain unchanged. See [READSET-MEASUREMENT.md](READSET-MEASUREMENT.md).
  This is not a release, full-field/unsaved-edit/renderer acceptance, or proof that
  the entire startup environment remained unchanged. Mechanical live-receipt
  verification is pending separately from bounded semantic acceptance.
- The preceding `contractVersion: "0.24"` added the
  `elements.get.includeValueDetails` extension. **DEVELOPMENT: bounded Starfield
  Win64 runtime acceptance on 2026-10-28, not a published release or general
  all-platform acceptance.** See [Value details](VALUE-DETAILS.md) for the source
  contract and [development examples](examples/07-value-details-development.md).
- Client rule: ignore unknown keys on objects and arrays unless a later contract version explicitly says otherwise.
- `supports.jobs.kinds` is frozen byte-for-byte across the `0.7` to `0.8` delta. The script-execution descriptors are adjacent to the job-kind list; script execution is not added to `jobs.*`.

## Capability discovery

For measurement, discover `result.supports.readSetMeasurement` and require the
returned `readSetMeasurement.resultMarker`. Omitted/false keeps legacy
`records.get`; true does not return legacy record summaries or full row data.

For 0.26 diagnostics, also discover `supports.readSetMeasurement.diagnostics` and
its `owned-rejection-summary-v1` profile. Within measurement options,
`includeDiagnostics` is a JSON boolean defaulting to false. True requires a
non-null `diagnosticOptions` object with strict positive integer budgets:
`maxGroups<=64`, `maxSamplesPerGroup<=4`, `maxBytes<=9223372036854775807`.
False/omitted does not inspect that nested object. Read event populations,
retention omissions and independent accounting from the dedicated contract;
diagnostic events are not distinct failed records.

The bundled MCP digest's expected 0.23 baseline is separate from the live daemon
contract. Discover capabilities rather than inferring 0.26 support from the
wrapper digest. Read-only daemon consent/dirty state also does not certify MO2
profile persistence or force the organizer's active profile; startup provenance
and profile-file changes require their own evidence.

Call `system.capabilities` before assuming wrapper behavior. Script-execution
fields to key on under `result.supports.scripts.execution` are:

- `synchronous: true`
- `cancelable: false`
- `overlapPolicy: "single-process-single-runner"`
- `busyHolders: ["daemon", "gui"]`
- `failureMessagesOnError: true`
- `iKnowWhatImDoing: false|true` reflecting daemon launch state

The 0.23 command-level capability flags are top-level members of
`result.supports`:

- `pendingSaveReadback: true`
- `sessionFlush: true`
- `sortableContainerNotice: true`

## Transport and framing

- Transport is a Windows named pipe.
- Pipe naming convention for a spawned daemon is `\\.\pipe\xedit-<pid>` where `<pid>` is the xEdit process ID written by the launcher state file.
- Requests and responses are UTF-8 JSON.
- One connection carries one request and one response; the client connects, writes a single JSON request object, reads one full JSON response message, and disconnects.
- Requests use the shape `{ "command": "<name>", "args": { ... } }`. An empty arg object is still an object (`{}`), not an array.

The frozen `supports.jobs.kinds` list remains:

1. `files.hygiene.batch`
2. `plugin.esl.analyze`
3. `plugin.esl.apply`
4. `plugin.formids.compact_for_esl`
5. `validation.check_for_errors`
6. `validation.check_for_itm`
7. `validation.check_for_deleted_refs`
8. `cleaning.quick_clean`
9. `cleaning.quick_auto_clean`
10. `cleaning.sort_and_clean_masters`

See `examples/01-capabilities.md` for the source-linked response.

## `elements.get` value details (0.24 DEVELOPMENT)

Optional `includeValueDetails` is a JSON boolean, default `false`. Omitted/false
uses the existing element response factory unchanged. True adds `valueDetails`
but deliberately uses a metadata-only object: optional `shortName`, `value`,
`summary`, and `editValue` are omitted, not populated with raw storage values.
Stored angle radians must not be confused with the legacy degree display.

The supported subset is stable physical f32/f64 or plain variable byte-NUL
inline-string leaves. Read the [complete request, result, error, budget and
capability contract](VALUE-DETAILS.md) before using this opt-in. Its authority is
the current element payload, not original file bytes or a consistent scene
snapshot. Discover it through `result.supports.elementValueDetails`; a successful
request alone does not prove that an older daemon recognized the new argument.

## Locator semantics (0.22)

- Locator objects require `file`.
- `formId` is optional unless the addressed command requires a record identity.
- `path` is optional. Missing `path` defaults to the record root and resolves the
  same way as `path:""`.

## `records.copy_into` nil-copy diagnostics (0.22)

When native `wbCopyElementToFile` returns nil, `records.copy_into` still returns
`mutation_not_allowed`. In 0.22 it forwards the native gate reason when it can
identify one:

- `Source contains Reflection and can not be copied`
- `Source contains Unmapped FormID and can not be copied into a module which does not have the game master as its first master`

Other nil-copy failures keep the existing generic message:
`Automation records.copy_into could not identify the copied main record`.

## `records.copy_into` record-body copy (0.27)

Optional boolean `copyRecordBody`, default `false`. Existing requests are
unchanged. Accepted only with `mode:"override"` and `deepCopy:true`; `mode:"new"`
or `deepCopy:false` with `true` is `invalid_request` before any mutation:

- `Automation records.copy_into copyRecordBody requires deepCopy`
- `Automation records.copy_into copyRecordBody is only supported for override mode`

With `true`, the record's own member payload is copied through the native record
`Assign` seam and the child group is then added into the same override, instead of
copying only ChildGroup-owned content. Three properties are load-bearing:

1. The body copy runs **before** the child-group copy. A main-record `Assign`
   releases the target's elements, so a child-group copy that ran first would be
   dropped again.
2. `dfNoCopyAsOverride` members keep their existing rule and stay out of the
   override (for TES5 WRLD that is `Large References` / RNAM, matching CK).
3. After that native pass, a second element-level pass re-copies the source
   record's members by member index, resolving each source member by its
   signature. This exists because a record-level `Assign` cannot materialize
   every member shape; it is what actually carries TES5 WRLD
   `MHDT - Max Height Data`. Upstream also flags MHDT with
   `dfNoCopyAsOverride` for TES5/FO76/SF1, but it is ordinary record payload
   (the terrain height grid), so `copyRecordBody` copies MHDT explicitly while
   every other flagged member stays out. Already-copied members are assigned
   again from the same source, so the result is still a faithful copy, and
   `editorIdPrefix`/`editorIdSuffix` are re-applied to EDID afterwards.

Response adds `copyRecordBody` next to `deepCopy`, plus `copyRecordBodyMembersCopied`
and a `copyRecordBodyDiagnostics` object (`definitionMembers`,
`definitionMembersResolved`, `definitionMembersSkipped`, `memberCopyFailures`,
and, when non-empty, `memberFailureDetail`, `resolvedSignatures`,
`unresolvedSignatures`). The copy result otherwise keeps its shape (`mode`,
`overwrite`, `overwroteExisting`, `source`, `target`, `locator`, `masters`,
`record`). `records.copy_into` copy sources are still exactly the `file`+`formId`
given by the caller, never an implicit winner lookup.

Bounded game-level acceptance (2026-12-10, Classic SSE stock read, unsaved state,
x64 LiteDebug binary): copying `WRLD 0000003C` (winner `Dragonborn.esm`) matches
the winner member for member except `Large References` (RNAM, by design) — the
copy carries 16 members to the winner's 17, and `MHDT - Max Height Data` compares
equal including its `Dimensions` and `Cell Heights` payload. Re-copying over an
**existing** shell (`overwrite:true`) is where the pre-existing path was
demonstrably wrong: it produced a 10-member record with default payload
(`FULL`/`EDID` null, `DefaultClimate`, `Land: -2048`) while `copyRecordBody:true`
produced the faithful 16-member body plus the child group.

## Oversized responses (0.28)

The daemon talks over a message-mode named pipe whose buffer is 4 MiB. A message larger
than the buffer cannot be written, and before 0.28 the failing write raised inside the
50 ms serve timer, which disabled the listener and shut the process down — one oversized
read killed the whole session for every later command.

0.28 makes the boundary explicit and non-fatal:

- A response whose UTF-8 encoding is larger than the serve limit (**4 MiB minus 64 KiB**)
  is replaced by this envelope and nothing is truncated onto the wire:

  ```json
  {"ok":false,"command":"elements.children","error":{
    "code":"response_too_large",
    "message":"Automation response is 4804 bytes, over the 1024 byte serve limit; narrow the request (limit/offset) or split it",
    "details":{"bytes":4804,"limit":1024}}}
  ```

  `details.bytes` is the size the response would have had; `details.limit` is the limit of
  that build. Clients should narrow the request (`limit`/`offset`) instead of retrying.
- Any exception during one exchange — request execution, encoding, or the pipe write — is
  connection-local: the pipe is reset, the timer logs
  `Automation serve poll error: …` and keeps polling. Only `session.flush` (an explicit
  exit request) retires the daemon; a failed command never does.
- The limit is a property of the pipe, not per-command: a future command that can return
  more than that must page (`limit`/`offset`) or report its own truncation flag.

Verification: a throwaway build defining `XE_AUTOMATION_SMALL_SERVE_LIMIT` (limit 1024,
never shipped) answers `response_too_large` for a 4,804-byte reply, stays alive, and the
next `system.ping` and `records.get` succeed before a clean `session.flush` exit.

## Element Mutation Verbs (0.11)

See `docs/plans/2026-06-07-xedit-phase13-elements-mutation-surface-design.md` §4 for canonical request/response shapes.

### `elements.set_native_value`

Typed `NativeValue` write. Optional `kind` enum: `int`, `float`, `string`, `bool`, `formId`, `formIdArray`. Without `kind`, JSON type drives marshaling.

### `elements.set_to_default`, `elements.clear`

Mutation verbs deferring to native `IsEditable`/`IsClearable` predicates. Response includes `before` and `after` element envelopes.

### `elements.move_up`, `elements.move_down`, `elements.next_member`, `elements.previous_member`

Locator-drift family. Response includes `before.locator`, `after.locator`, top-level `locator` (post-mutation, authoritative), and `pathChanged: bool`. Caller MUST continue from `after.locator` after a successful operation.

### `elements.edit_capabilities`, `elements.assign_templates`

Read-only discovery. No consent gate. `edit_capabilities` returns `predicates`/`operations`/`assign` blocks; `assign_templates` returns a narrow template list.

### `elements.add_child` (extended)

Optional args:

- `targetIndex` (default `wbAssignAdd`)
- `templateIndex` / `templateName` — must agree if both provided
- Ambiguous multi-template targets without selector return `mutation_not_allowed` with `details.availableTemplates`. (Note: this refusal-with-details branch is implemented but unverified end-to-end against FO4 fixtures in 0.11 — no probed vanilla FO4 container exposed `assign_templates count >= 2`. Clients should prefer the two-call `assign_templates` + `add_child{templateName}` pattern.)

### `elements.copy_child_to` (extended)

Optional args:

- `targetIndex` (default `wbAssignAdd`)
- `addRequiredMasters` (default `false`)

Response includes `masters.added`/`alreadyPresent`/`skipped` and `placement.sortOrderApplied` (internal GUI-equivalent fixup).

### Error taxonomy

No new error codes. Reuse `invalid_request` / `invalid_target` / `read_only_target` / `mutation_not_allowed` / `consent_required` / `file_not_found` / `record_not_found` / `element_not_found`.

## Sortable containers and index stability

Some xEdit containers, including LVLI-style arrays, maintain their children in a
native sorted order. A successful child write invalidates that order; xEdit
applies the re-sort lazily on the next read that needs sorted children. Element
interfaces already captured by a script remain attached to the same elements,
but `ElementByIndex` and other index-based locators can resolve to different
children after the write.

Scripts must call `IsSorted` when they need to detect this hazard and capture all
`ElementByIndex` or `ElementByName` references before the first write. Mutate
through those captured interfaces. Do not re-resolve the remaining targets by
index after calling `SetEditValue`, `SetNativeValue`, or another child mutation.

On a successful `elements.set_value` or `elements.set_native_value` write beneath
a sorted container, the daemon adds these advisory result fields:

```json
{
  "sortInvalidated": true,
  "notice": "container is sorted; index-based locators may have moved after this write"
}
```

The notice never blocks or denies the write. The fields are absent when no
sorted-container invalidation occurred. Clients can discover this additive
surface through `supports.sortableContainerNotice: true`.

## `scripts.run` success envelope

Successful `scripts.run` stays synchronous. A success response has `ok: true`, `command: "scripts.run"`, and `result` fields including:

- `id`
- `compile.ok`
- `lintBypassed`
- `lintWarnings`
- `ranInitialize`
- `ranFinalize`
- `processed`
- `terminatedEarly`
- `terminationCode`
- `timedOut`
- `statementBudgetExceeded`
- `messages`
- `messagesTruncated`
- `dirtyFiles`

The success example in `examples/02-scripts-run-success.md` is a preserved real capture of the same success envelope shape; the docs-only contract pass did not change product code or rerun a new success fixture.

## `scripts.run` failure envelope

Failed `scripts.run` responses have `ok: false`, `command: "scripts.run"`, and `error` with stable `code`, human-readable `message`, and per-code `details`. Clients must branch on `error.code`, not on `error.message` text.

For lifecycle-bearing script failures, the contract includes:

- `error.details.messages`: ordered JSON array of captured script messages, present even when empty.
- `error.details.messagesTruncated`: boolean; `true` means one or more emitted messages were dropped or clipped before response emission.

See `examples/03-scripts-run-failure.md` for a runtime failure carrying `messages` and `messagesTruncated`.

## Per-code `error.details` catalog

Unknown future keys may appear. Clients should consume the documented keys below and ignore extra keys.

### `script_blocker_lint`

- `lintWarnings`
- `lintScope`

### `script_busy`

- `holder`

### `script_external_declaration_not_allowed`

- `sourceUnit`
- `line`
- `ranInitialize`
- `ranFinalize`
- `processed`
- `messages`
- `messagesTruncated`

### `script_compile_error`

- `errorLocation` when available
- `ranInitialize`
- `ranFinalize`
- `processed`
- `messages`
- `messagesTruncated`

### `script_timeout`

- `timeoutMs`
- `elapsedMs`
- `ranInitialize`
- `ranFinalize`
- `processed`
- `messages`
- `messagesTruncated`
- `preExistingDirtyFiles`
- `mutationsAppliedBeforeFailure`
- `modifiedFilesBeforeFailure` when `mutationsAppliedBeforeFailure` is true

### `script_statement_budget_exceeded`

- `maxStatements`
- `ranInitialize`
- `ranFinalize`
- `processed`
- `messages`
- `messagesTruncated`
- `preExistingDirtyFiles`
- `mutationsAppliedBeforeFailure`
- `modifiedFilesBeforeFailure` when `mutationsAppliedBeforeFailure` is true

### `script_runtime_error`

- `policyPreflight`
- `runtimeDenied`
- `deniedIdentifier` when denial was detected
- `preflightLine` and `preflightColumn` when `policyPreflight` is true
- `targetIndex` when Process-phase failure indexing is meaningful
- `ranInitialize`
- `ranFinalize`
- `processed`
- `messages`
- `messagesTruncated`
- `preExistingDirtyFiles`
- `mutationsAppliedBeforeFailure`
- `modifiedFilesBeforeFailure` when `mutationsAppliedBeforeFailure` is true

Runtime policy denials continue to normalize as `script_runtime_error` with `runtimeDenied: true`; this contract does not introduce `script_policy_denied`.

### Policy preflight scope

After compilation and before `Initialize`, the headless host scans the entry
script for call-shaped identifiers. Bare calls are checked against the JvI policy
ledger, host-resolved globals, routines declared in the entry script, and the
minimal Pascal keyword/type allowlist valid in call position. Dotted calls are
conservatively allowed because they may be instance methods on local variables,
and remain guarded by the runtime hook. A refusal keeps the existing
`script_runtime_error` envelope and adds `policyPreflight: true`,
`deniedIdentifier`, `preflightLine`, and `preflightColumn`. Its standard
`Access denied to '<identifier>: ...'` message also keeps `runtimeDenied: true`.
Because this refusal occurs before `Initialize`, no script mutation can occur.

This preflight deliberately covers entry-script call-shaped identifiers only.
Helper-unit symbols and instance-method calls on local object variables remain
the responsibility of the installed runtime hook, which stays authoritative for
argument-sensitive checks and every call preflight cannot classify. False-positive
control has priority over recall: an uncertain call is left to the runtime hook
rather than rejecting a working script before execution.

### Partial-mutation reporting

Runtime/exception, timeout, and statement-budget failures report the dirty-file
state observed around the failed run:

- `preExistingDirtyFiles` lists files that were already dirty before the run.
- `mutationsAppliedBeforeFailure` is true when the post-failure dirty-file set
  differs from the pre-run set.
- `modifiedFilesBeforeFailure`, emitted when that boolean is true, lists files
  newly dirtied by the failed run.

Dirty state is a per-file boolean, not a mutation generation counter. A file that
was dirty both before and after the run may or may not have been touched by the
run. Thus `mutationsAppliedBeforeFailure:false` means no newly dirty file was
observed; it is not proof that the script performed no write to a pre-dirty file.

## Script-side additions (0.23)

- `RecordByFormIDStrict(file, formId, allowInjected)` interprets `formId` in
  load-order space and resolves it through the owning file. It returns nil when
  that owner is neither `file` itself nor a member of its master chain, and never
  raises for an ownership mismatch. Legacy `RecordByFormID` is unchanged.
- `IntToStr64(value)` is registered in the script-visible `SysUtils` surface.
- `IntToHex(value, digits)` is the plain two-argument formatter with Int64
  semantics, so values at or above `$80000000` format correctly. `IntToHex64`
  remains available.

## Busy / overlap semantics

The contract advertises one process-wide script execution token shared by daemon script runs and GUI Apply Script. `supports.scripts.execution.overlapPolicy` is `single-process-single-runner`, and the possible holders are `daemon` and `gui`.

If the token is already held, clients should expect a failed `scripts.run` response with `error.code: "script_busy"` and `error.details.holder` naming the active holder. The GUI-held overlap is proven by manual GUI evidence: a daemon `scripts.run` was attempted while GUI Apply Script held the token, and the response returned `script_busy` with `error.details.holder: "gui"`.

The daemon-held mirror case remains **Not Covered** for an architectural reason, not because the response shape is undefined: daemon `scripts.run` executes synchronously on the GUI thread, freezing the GUI message pump while the daemon holds the guard. A user click queued during that freeze cannot reach the GUI Apply Script guard-acquire boundary until after the daemon releases the token, so the normal operator path cannot witness a GUI-side `script_busy` refusal for holder `daemon`. This is covered by the architectural rationale in `ARCHITECTURE.md`, which also cites the shared guard call sites.

## Locator/path lookup rules

Record and element locators use the stable `{file, formId, path}` shape. The locator audit captured `root-locator.json` with `file: "Fallout4.esm"`, `formId: "0000003C"`, and `path: ""`, and `nested-path.json` with a nested `locator.path` of `"[0]"` echoed as `object.path: "[0]"`.

Load-order FormID lookup remains the primary identity rule; file-local lookup is a compatibility carve-out, not a second addressing model. The audit artifact `load-order-lookup.json` found six hits for FormID `0000003C`, including the `Fallout4.esm` hit, and included both `masterOrSelf` and `winningOverride` readback fields.

## ChildGroup navigation (0.13)

Phase 15A adds a read-side navigation layer for xEdit ChildGroup-owned content without adding new verbs. Clients keep using `elements.children`, `elements.get`, and record locators; the only new locator vocabulary is the synthetic `\Child Group` prefix.

### Prefix grammar

Locator paths starting with `\Child Group` engage ChildGroup-aware resolution. The full grammar:

- `\Child Group` — the owning record's ChildGroup (a sibling `IwbGroupRecord`).
- `\Child Group\<sub-label>` — a named sub-group or named child inside the ChildGroup.
- `\Child Group\<sub-label>\...` — further descent (WRLD only, for Block / Sub-Block).

Prefix detection is tight: only the exact `\Child Group` path or a path beginning `\Child Group\` enters the ChildGroup resolver. Other paths preserve the existing locator behavior.

### Parent record signatures and sub-label vocabulary

| Parent | GroupType | Sub-labels |
|---|---:|---|
| CELL | 6 | `Persistent`, `Temporary`, `Visible when Distant` |
| WRLD | 1 | `Persistent` (returns persistent worldspace CELL record), `Block <X>, <Y>`, `Block <X>, <Y>\Sub-Block <X>, <Y>` |
| DIAL | 7 | (none — contents are INFOs surfaced directly) |
| QUST | 10 | (none — contents are DLBR/SCEN/DIAL surfaced directly; only present when `wbVWDAsQuestChildren=True`) |

### Round-trip example

The WRLD walk uses ordinary `elements.children` breadcrumbs for every step:

1. `records.get { file:"Fallout4.esm", formId:"0000003C", path:"" }` returns the Commonwealth `WRLD` record.
2. `elements.children` on that WRLD root appends a trailing child with `object.kind:"child_group"` and `locator.path:"\\Child Group"`.
3. `elements.children` on `path:"\\Child Group"` returns the persistent worldspace CELL as a flat record locator plus `child_group` stubs such as `path:"\\Child Group\\Block 0, 0"`.
4. `elements.children` on a Block stub returns Sub-Block stubs such as `path:"\\Child Group\\Block 0, 0\\Sub-Block 0, 0"`.
5. `elements.children` on a Sub-Block stub returns exterior CELL records with flat FormID locators; a returned CELL record's own `elements.children` can then expose its `Temporary` ChildGroup and REFR/ACHR/etc. child records, again as flat record locators.

### Asymmetries

- READ-only: synthetic `\Child Group` paths resolve through `elements.get`, `elements.children`, and other read-side element lookup surfaces.
- Mutation verbs (`elements.set_value`, `elements.set_native_value`, `elements.add_child`, `elements.remove_child`, `elements.copy_child_to`, movement verbs, etc.) reject synthetic ChildGroup paths with `error.code:"invalid_target"`. To mutate a child record, use its flat FormID locator, which is what the breadcrumb emitted by `elements.children` always uses for records.

### Empty group suppression

ChildGroups with zero immediate children are suppressed; no stub appears. This is content-aware behavior, not a defect. Clients should treat the absence of a stub as "no ChildGroup content".

### Block / Sub-Block coordinate format

Block and Sub-Block labels use signed decimal coordinates matching xEdit GUI `ShortName` output, including the space after the comma: `Block 0, 0`, `Block -3, 2`, `Sub-Block 0, 1`.

## apply_filter extensions (0.14, extended in 0.20)

Phase 15B extends the existing `records.apply_filter` discovery verb. Phase 15G
keeps the same verb and generalizes the identifier `*Pattern` / `*Regex` fields
to accept either a scalar string or an array of strings. Existing scalar glob
fields and response fields keep their previous meaning.

### New argument families

- `parentFormId`: load-order FormID string. A candidate record matches when its
  xEdit container/ChildGroup ownership chain contains that MainRecord. This is an
  AND predicate with all other filters.
- Regex alternatives to existing glob fields:
  - `editorIdRegex`
  - `displayNameRegex`
  - `fullNameRegex`
  - `baseEditorIdRegex`
  - `baseDisplayNameRegex`

As of contract `0.20`, each of these ten identifier fields accepts either a
single string or an array of strings:

- `editorIdPattern`, `editorIdRegex`
- `displayNamePattern`, `displayNameRegex`
- `fullNamePattern`, `fullNameRegex`
- `baseEditorIdPattern`, `baseEditorIdRegex`
- `baseDisplayNamePattern`, `baseDisplayNameRegex`

A scalar string is interpreted exactly as before. An array is evaluated with OR
semantics inside that field; predicates across different fields remain ANDed.
Arrays must contain 1..32 strings. Empty arrays, arrays longer than 32, and
non-string entries return `invalid_request` with `error.details.invalidField`
naming the malformed field.

Regex fields use `System.RegularExpressions.TRegEx` with `roIgnoreCase` and
`roCompiled`. Matching is partial by default; callers should add `^` / `$` when
they want anchoring.

### Timeout behavior

Each regex evaluation is bounded by a 100ms `TTask.Wait` wall-time check on the
daemon's main filter loop. The underlying `TRegEx.IsMatch` call is not
interruptible in this RTL, so a timed-out worker may finish later in the
background; the wait bounds daemon responsiveness, not worker lifetime. The daemon
treats that per-record wait expiry as a non-match and increments optional
`result.regexTimeouts`.

The regex worker pool is capped at four in-flight tasks. If all four slots are
already occupied by still-running workers, the candidate record is skipped without
starting another worker and optional `result.regexSlotsExhausted` is incremented
instead of `result.regexTimeouts`. Both fields are omitted when zero. Clients
should debug `regexTimeouts` as slow per-record evaluation and
`regexSlotsExhausted` as saturation under load or repeated slow patterns. Clients
should also avoid catastrophic-backtracking patterns; a future Phase 16+ Tier 2
slice is expected to move regex evaluation behind subprocess isolation for real
wall-time worker termination.

### Conflict and invalid-regex errors

Do not provide both glob and regex for the same identifier family. For example,
`editorIdPattern` plus `editorIdRegex` returns `invalid_request` with
`error.details.invalidField: "editorIdRegex"`.

Invalid regex syntax also returns `invalid_request` with `invalidField` naming the
bad regex argument.

This conflict rule applies regardless of scalar or array shape. For example,
`editorIdPattern:["*Steel*"]` plus `editorIdRegex:"Steel"` is rejected the
same way as two scalar fields.

### Example

```json
{
  "command": "records.apply_filter",
  "args": {
    "files": ["Fallout4.esm"],
    "signatures": ["REFR"],
    "parentFormId": "00000025",
    "displayNameRegex": ["picket fence", "chair"],
    "limit": 25
  }
}
```

Expected success shape is unchanged except for optional regex observability
metadata:

```json
{
  "ok": true,
  "command": "records.apply_filter",
  "result": {
    "truncated": false,
    "hits": [],
    "count": 0,
    "regexTimeouts": 1,
    "regexSlotsExhausted": 1
  }
}
```

## references recursive descent (0.15)

Phase 15C extends `records.references` with one optional argument:

- `recursive` (boolean, default `false`): when omitted or false, the command keeps
  the pre-0.15 shallow behavior and scans only the addressed record's own element
  tree. When true and the addressed record has a populated ChildGroup, xEdit walks
  ChildGroup-owned records with `wbGetSiblingRecords`, collects each child
  record's outgoing references, and unions them with the parent record's own hits.

The `supports.referencesRecursive` block advertises:

- `defaultRecursive: false`
- `appliesTo: ["CELL", "WRLD", "DIAL", "QUST"]`
- `dedupBy: "loadOrderFormId"`
- `limitSemantics: "post-union-post-dedup"`

Limit semantics are aggregate: deduplication happens across the parent and all
descended child-record hits, then the existing `limit` cap is applied to the final
`hits` array. Supplying `recursive:true` for a record with no populated ChildGroup
is a silent no-op and returns the same shape as `recursive:false`.

Example:

```json
{
  "command": "records.references",
  "args": {
    "file": "Fallout4.esm",
    "formId": "00000025",
    "path": "",
    "recursive": true,
    "limit": 100
  }
}
```

The success envelope remains `{ "truncated": bool, "hits": [...], "count": n }`.

## conflict_status ChildGroup (0.15)

Phase 15C adds an optional `result.childGroup` sub-block to
`records.conflict_status`. It is omitted entirely when the addressed record has no
ChildGroup or when the ChildGroup is empty.

When present, the block contains:

- `count`: number of ChildGroup-owned child main records included in the scan.
- `hasConflict`: true when any scanned child record reports a non-peaceful xEdit
  conflict state.
- `signatures`: object keyed by child record signature. Each value has `total`
  and `conflicting` counts.
- `conflictingHits`: capped array of shallow record stubs for conflicting child
  records. Entries reuse the normal record summary/locator shape and include a
  shallow `conflict` object.
- `conflictingHitsTruncated`: true when more than 20 conflicting child records
  were found.

The `supports.conflictStatusChildGroup` block advertises the sub-block key, field
names, omission rule, and `conflictingHitsMax: 20`. Existing main-record
`record`, `conflict`, and `children` fields are unchanged; clients that ignore the
new key keep pre-0.15 behavior.

## records.create parent-spec (0.16, extended in 0.18)

Phase 15D extends `records.create` with an optional `parent` object for authoring
new records into ChildGroup-owning parents without introducing a new verb.

### Request shape

Existing top-level creation remains valid:

```json
{
  "command": "records.create",
  "args": {
    "targetFile": "patch.esp",
    "signature": "KYWD"
  }
}
```

Parent-spec creation adds:

```json
{
  "command": "records.create",
  "args": {
    "targetFile": "patch.esp",
    "signature": "REFR",
    "parent": {
      "file": "patch.esp",
      "formId": "00000025",
      "subGroup": "Temporary"
    }
  }
}
```

`parent.file` and `parent.formId` address the parent main record. For writable
patch authoring, use a parent record owned by `targetFile` (for example, copy the
CELL/DIAL/QUST override first), then create the child record under that parent.

### Supported parents

| Parent | Child target | `subGroup` |
|---|---|---|
| `CELL` | Cell ChildGroup sub-GRUP | Optional: `Persistent`, `Temporary`, `Visible when Distant` |
| `DIAL` | DIAL ChildGroup | Not allowed |
| `QUST` | QUST ChildGroup | Not allowed |
| `WRLD` | WRLD ChildGroup world CELL | `Persistent` or `coords:[x,y]` |

When `CELL.subGroup` is omitted, default selection is:

- `REFR`, `ACHR`, `PGRD`, `LAND`, `NAVM` -> `Temporary`
- all other signatures -> `Persistent`

For `WRLD` parents, `signature` must be `CELL`. Two mutually exclusive shapes are
supported: `parent.subGroup:"Persistent"` returns or creates the persistent
worldspace CELL, and `parent.coords:[x,y]` returns or creates the exterior CELL at
signed int16 grid coords through xEdit's native `CELL[x,y]` path. Supplying both
or neither shape returns `invalid_request`.

### Capability block

`supports.createParentSpec` advertises:

- `supportedParents: ["CELL", "DIAL", "QUST", "WRLD"]`
- `subGroupVocabulary.CELL: ["Persistent", "Temporary", "Visible when Distant"]`
- `subGroupVocabulary.WRLD: ["Persistent"]`
- `defaultSubGroup.CELL` for the default signature heuristic
- `unsupportedParents: []` in 0.18+ (retained for 0.16-era clients; no parent
  signatures are currently deferred)
- `wrldDeferralReason: "superseded-by-0.18"` in 0.18+ (sentinel retained so the
  former deferral field evolves additively instead of disappearing)
- `wrldCoords: true`
- `wrldRequiresCellSignature: true`

Signature validity is still native xEdit behavior. The CLI does not add a
protocol-side allowlist for which signatures can be created under a parent.

## elements.children pagination (0.17)

Phase 15H extends the existing `elements.children` progressive-disclosure verb
with offset pagination so dense ChildGroups stay below the named-pipe response
ceiling without adding a streaming protocol or a new verb.

### Arguments

- `limit` (integer, optional): default `200`; valid range `1..1000` inclusive.
  `0`, negative values, values above `1000`, and non-integers return
  `invalid_request`.
- `offset` (integer, optional): default `0`; valid range `>= 0`. Negative values
  and non-integers return `invalid_request`.

### Response shape

The existing `children` array remains. Four additive fields appear beside it:

```json
{
  "children": [
    { "locator": { "file": "Fallout4.esm", "formId": "00013A9D", "path": "" }, "object": { "kind": "record", "signature": "REFR" } }
  ],
  "count": 1,
  "total": 742,
  "offset": 0,
  "truncated": true
}
```

- `count`: number of entries returned in this response page. The Phase 15A
  synthetic ChildGroup stub counts as a returned entry when present.
- `total`: native immediate-child count for the addressed container. It does not
  include synthetic ChildGroup stubs.
- `offset`: the requested offset echoed back.
- `truncated`: true when more native children exist after the returned page.

### ChildGroup stub interaction

For a main record with a non-empty `IwbMainRecord.ChildGroup`, the
`object.kind:"child_group"` navigation stub is appended only on the first page
(`offset:0`). Later pages do not repeat it. The stub is appended after the native
children in that page, counts toward `count`, and never counts toward `total`.

### Examples

Single page:

```json
{
  "command": "elements.children",
  "args": { "file": "Fallout4.esm", "formId": "000001F4", "path": "" }
}
```

Returns `count == total`, `offset == 0`, and `truncated == false`.

Multiple pages:

```json
{
  "command": "elements.children",
  "args": {
    "file": "Fallout4.esm",
    "formId": "00000025",
    "path": "\\Child Group\\Temporary",
    "limit": 200,
    "offset": 200
  }
}
```

For the accepted FO4 fixture this returns `count:200`, `total:742`,
`offset:200`, and `truncated:true`.

Beyond total:

```json
{
  "command": "elements.children",
  "args": {
    "file": "Fallout4.esm",
    "formId": "00000025",
    "path": "\\Child Group\\Temporary",
    "offset": 10000
  }
}
```

Returns `children:[]`, `count:0`, `total:742`, `offset:10000`, and
`truncated:false`.

### Capability block

`supports.elementsChildrenPagination` advertises:

- `defaultLimit: 200`
- `maxLimit: 1000`
- `responseFields: ["count", "total", "offset", "truncated"]`

## reverse navigation parent relation (0.19)

Phase 15F extends existing read verbs with an optional `includeParents` boolean.
The default is `false`; omitting it preserves the pre-0.19 response shape.

### Arguments

`includeParents:true` is accepted by:

- `records.get`
- `records.find_by_form_id`
- `records.find_by_editor_id`
- `records.master_or_self`
- `records.winning_override`
- `elements.get`
- `elements.children`

### Response shape

When requested, the addressed record or returned entry includes
`relations.parents`. Entries reuse the standard shallow record summary shape:

The following describes the existing default read path. The development
`elements.get` path with `includeValueDetails:true` instead emits identity-only
parents from the resolved owner's native containment chain, without the linked
CELL Worldspace fallback. Its exact scope and bounds are documented in
[Value details](VALUE-DETAILS.md#includeparents-in-the-opt-in-path).

```json
{
  "relations": {
    "parents": [
      {
        "locator": { "file": "Fallout4.esm", "formId": "00000025", "path": "" },
        "object": { "kind": "record", "signature": "CELL", "formId": "00000025" }
      }
    ]
  }
}
```

Parent order is nearest-first (for example, `REFR -> CELL -> WRLD`). Top-level
records return an explicitly empty `parents: []` when requested. If
`includeParents` is omitted or false, `relations.parents` is absent.

### Capability block

`supports.reverseNavigation` advertises:

- `optInArg: "includeParents"`
- `appliesTo`: the seven verbs listed above
- `maxAncestorDepth: 16`
- `ordering: "nearest-first"`
- `relationKey: "parents"`

## 0.50 — Export an indexed world terrain snapshot

`world.export_terrain {worldspace, out, grid?, includeGrass?}` accepts a
load-order WRLD FormID string, e.g. `"0000003C"`. Alternatively use the same
`{file, formId, out, grid?, includeGrass?}` locator as `world.export_placements`.
The locator forms are mutually exclusive. Omit `grid` for the whole world;
`[minX,minY,maxX,maxY]` is inclusive and signed 16-bit. `includeGrass` is a
boolean, default false. `supports.worldExportTerrain` covers TES5/SSE and
Fallout 4. Starfield BTD is not LAND and returns `unsupported_game_mode`.

This is a read-only snapshot of the current in-memory winners. CELL and LAND
resolve independently, including inherited landscapes and unsaved overrides.
Nothing is saved to a plugin. The 0.48 export-root and lifetime rules apply:
create a unique existing `out` directory under the explicitly configured
`BGS_XEDIT_EXPORT_ROOT`, outside Data. The producer picks a fresh
`terrain-<UUID>.bin`, rejects reparse/traversal paths, and publishes only on
success. The caller removes its own export when finished. The pipe receipt is
`{schema,path,bytes,sha256,indexOffset,cells,lands,heights,layers,alphaLayers,elapsedMs}`;
`sha256` covers the entire file including the last LF. `heights` and
`alphaLayers` count matrices, not scalar values. Do not pass the file through a
text decoder or load the binary arrays through the control pipe.

**On disk: `xedit-world-terrain/v1`.** Offsets are absolute zero-based byte
positions; lengths are bytes. JSON lines use UTF-8, no BOM, LF termination.

1. The first line is `type:"header"`: schema, file, worldspace, editorId,
   optional grid, cellSize, includeGrass, encoding (`float32-le`), units (`BU`
   for heights), order, heightSide (33) and alphaSide (17). Both matrices
   are row-major, south to north, west to east within each row. Binary
   segments follow immediately, with no separator or alignment padding.
2. Seek to receipt `indexOffset`. Read one JSON line (`type:"index"`), then
   the final `type:"end"` line with indexOffset and the five counts. Without
   the receipt, the final LF-terminated line names the index. Do not scan
   through the binary looking for newline characters. The index may be many
   megabytes. Validate that every segment ends at or before `indexOffset`.
3. `index.cells[]` contains one row per live, gridded CELL, deduplicated by
   load-order FormID. `grid:[x,y]` alone is **not** unique; keep multiple CELLs
   at the same coordinates. No synthetic cells are created for empty space.
   `cell` and `water` have the same meaning as `terrain.land_layers` with
   `includeWater:true`, including the WRLD default and LOD height and sentinel
   state. A CELL without LAND has `landPresent:false`, `reason:"land_not_found"`,
   `hasHeights:false`, empty `layers`, and `byteLength:0`. Missing height
   data on an existing LAND is separately represented by `hasHeights:false`.
4. For LAND rows, `locator` identifies the winning LAND file and FormID.
   `flags` and ordered `layers[]` match `terrain.land_layers`. Read the
   contiguous payload using `byteOffset,byteLength`. `payloadSHA256` covers
   these binary bytes only; include layer and water metadata when comparing
   cells for incremental updates. If `hasHeights`, the first 4,356 bytes at
   `heightOffset` are 1,089 **decoded world heights**. Do not integrate them
   again. The VHGT anchor starts at `8 * offset`; add the first signed-byte
   delta of each row (times eight) to the preceding row's start, then integrate
   the remaining 32 deltas along that row.
5. `kind:"base"` (BTXT) has no opacity bytes. Every `kind:"alpha"` (ATXT)
   stores exactly 1,156 bytes at `alphaOffset`: 289 float32 samples from its
   quadrant, indexed `y*17+x`. Sparse VTXT positions not present are zero;
   `hasVtxt:false` distinguishes an absent subrecord. Values match unpacking
   the default `terrain.land_layers` VTXT hex projection in that same session.
   Each cell's length is therefore `4356*hasHeights + 1156*alphaLayerCount`.
   Use `quadrant`, `layer`, `layerIndex`, `texture.canonicalFormId` and
   `texture.sourceFile`; never interpret a file-local `texture.formId` prefix
   as a load-order identity. With `includeGrass:true`, look up the canonical
   texture ID in `index.grass.ltex` and its referenced IDs in `index.grass.gras`.
   These deduplicated author data are references, not generated grass placements.

## 0.49 — Edit TES5/SSE and Fallout 4 LAND in memory

`supports.terrainOwnedEdit` is true only on a consented `stock-owned-edit`
session started by a matching launcher with the private Stock marker. `file`
is an already-created, unsaved **output patch**, not the master. Both commands
resolve winning landscape data, create a deep LAND override if necessary and
never save. Specify `worldspace` as a load-order WRLD ID and `cell` as grid
`[x,y]`; e.g. `file:'Preview.esp',worldspace:'0000003C',cell:[4,-12]`.
An ordinary MO2 edit session or a Stock read-only session is insufficient.
Starfield's BTD terrain is not a LAND; the writes return `unsupported_game_mode`.

* `terrain.set_heights {file,worldspace,cell,heights,alignEdges?}` takes
  33 south-to-north rows of 33 west-to-east world heights in BU. The first
  point selects an exactly representable f32 anchor and signed-byte offset.
  Other points are signed-byte deltas in steps of eight from the preceding
  point, or from the preceding row's starting height at column zero. Moving
  the anchor cannot make a nonintegral or out-of-range interior delta fit;
  those inputs fail before copying. A changed shared edge must match the
  neighbour; all conflicts are listed under `details.conflicts`. Pre-existing
  mismatches on untouched points remain unchanged and are listed in `warnings`.
  `alignEdges:true` instead adjusts this cell to the neighbour and lists the
  adjustments in `aligned`; conflicting neighbours at a corner still fail.
  Neighbouring LANDs are never modified. Read `terrain.land_layers` with
  `includeHeight:true` and integrate `height.rows` with `height.offset` as
  above. On all routes the offset now retains its stored f32 precision.
* `terrain.paint_layer {file,worldspace,cell,quadrant,ltex,alpha}` accepts a
  quadrant number 0..3, a load-order LTEX ID and a 17-by-17 matrix of exact
  float32 opacities from 0 to 1. The LTEX defining file must be present in
  the patch's masters. A unique matching ATXT is repainted; otherwise a new
  ATXT uses a free layer number in 0..7. Full or ambiguous quadrants fail
  explicitly. A zero matrix clears coverage but retains the layer. Read with
  `alpha:'decoded'` and match `layerIndex` to `alpha[].entries`, whose
  positions are `row * 17 + column`. `layer.texture.canonicalFormId` is the
  LTEX identity, not a plugin-local prefix.

Both replies contain `worldspace`, `affected[]` (grid, CELL and LAND IDs,
previous and winning LAND source files), `dirty` and `verified` sample count.
The paint reply also identifies the layer, texture and whether it was created.
These are LAND edits, not edits to any external BTD, LOD or precombined data.

## 0.48 — Export winning world placements as indexed NDJSON

`world.export_placements {file, formId, out, grid?}` takes the **WRLD** locator
as in `world.large_references`. Omit `grid` for the complete world or pass
`[minX,minY,maxX,maxY]` (inclusive, signed 16-bit). Capability:
`supports.worldExportPlacements`. This is a synchronous export of in-memory
winners; it neither saves nor mutates plugins. The pipe returns only the receipt:
`schema`, `path`, `bytes`, `sha256`, `cells`, `placements`, `rnam`, `extra`,
`indexOffset` and `elapsedMs`. The digest covers all file bytes, including the
final LF. The artifact is a snapshot, not a live binding; export again after edits.

**Output contract.** `out` is an existing absolute local directory, not a file.
A host must launch the daemon with `-automation-export-root:<directory>`; the
MCP launcher reads only an explicitly configured `BGS_XEDIT_EXPORT_ROOT`.
The xEdit and scene hosts share this dedicated runtime directory. Create a
unique child directory per request and pass it as `out`; its creator owns
cleanup, e.g. when closing a scene. Do not use the evidence or release tree
as the runtime root. Without a root the command fails closed. Output stays within that root, outside game Data;
network paths, drive roots, traversal, reparse points and paths longer than
190 characters are rejected. The daemon picks a unique `placements-<UUID>.ndjson`
name and publishes it only after a successful write; no overwrite option. Provide
a client timeout above the 210-second bulk transfer budget. Consumers manage
artifact retention independently of the xEdit session.

**On disk: `xedit-world-placements/v1`, UTF-8 without BOM, LF, one JSON object
per line.** All offsets and lengths are in **bytes**. Do not open in text mode
when seeking. The first object is `type:"header"`, carrying schema, WRLD ID
(`worldspace`), file, editorId, optional grid, `cellSize`, `rotationUnit:"degrees"`
and loaded `plugins` in order (file, order and modified). Then:

1. Each segment starts with a `type:"cell"` marker, followed by `count` plain
   placement objects (the default `cell.references` wire shape, **no** wrapper).
   Read every matching segment: several physical CELLs can share the same XY.
   A segment's `cell` identity is the source, not a new location inferred from
   its position. Empty cells are retained. Full load-order FormID deduplicates
   placements. `deleted` rows may have no DATA; test flags before transforms.
2. A direct child of the WRLD is a separate `persistent:true` segment without
   a grid. For rectangle queries, owned positions are filtered with
   `floor(x/cellSize),floor(y/cellSize)`; rows without coordinates are retained
   for state reconciliation. `cellSize` is 4096 for TES5/FO4 and 100 for SF1.
3. `type:"rnam"` rows preserve `coverage`, `source`, `carrierFile`, `ref` and
   `winner` from `world.large_references`. Resolve via `ref.formId`. If a matched
   REFR has **not** been emitted (e.g. its anchor lies beyond the requested grid),
   the first such row embeds the additional placement as `reference`; subsequent
   coverage rows refer to it by ID. Missing links stay unresolved. `rnam` counts
   coverage rows, **not** additional objects. `placements = sum(count) + extra`.
4. Seek to the receipt's `indexOffset` and read one line (`type:"index"`).
   `cells[]` contains marker fields plus `byteOffset`, `byteLength` (including
   marker and final LF), and `count`. `rnamOffset`, `rnamLength`, `rnamCount`
   and `extraCount` describe the RNAM block. The last `type:"end"` line repeats
   `indexOffset`, `cells` and `placements` for readers without the receipt.

```python
with open(receipt['path'], 'rb') as f:
    header = json.loads(f.readline())
    assert header['schema'] == 'xedit-world-placements/v1'
    f.seek(receipt['indexOffset'])
    index = json.loads(f.readline())
    for c in index['cells']:
        if c.get('grid') != [4, -12]:
            continue
        f.seek(c['byteOffset'])
        marker = json.loads(f.readline())
        for _ in range(c['count']):
            consume(json.loads(f.readline()))
        assert f.tell() == c['byteOffset'] + c['byteLength']
```

For a render, also read the persistent segment, apply the relevant coverage
mappings from the RNAM block and merge by complete FormID. Visibility, LOD,
geometry and material selection remain consumer decisions.

## 0.47.1 — Count CELL rosters and read RNAM placements directly

`world.cell_summary {file, interior?, sort?, offset?, limit?}` is a read-only
census of CELLs physically present in the addressed plugin. Omit `interior`
for both kinds, pass `true` for the top-level CELL group only, or `false` for
cells under WRLD (including world persistent cells without XCLC). Winners are
resolved from the live load order. Counts use the same merged child groups,
reparenting and FormID deduplication as `cell.references`; they include deleted
and disabled rows, not just drawable objects. No reverse-reference build is
required. No roster is cached across commands or edits.

Each item of `cells` carries `formId`, `editorId`, `interior`, `refr`, `achr`
and `total` (REFR + ACHR); `sourceFile` is present if the winner is in another
plugin, and `deleted:true` denotes a deleted cell. Top-level `total` is the
filtered CELL count before pagination. `offset` is zero-based, `limit` is
1–16000 (default 2000). `sort:'formId'` is the default; `sort:'count'` sorts by
descending total and ascending FormID for ties. Use `truncated` and `nextOffset`
to continue. Example: `{file:'Starfield.esm',interior:true,sort:'count',limit:10}`.
Capability: `supports.worldCellSummary`.

`world.large_references` accepts optional Boolean `includeReferences`. When true,
`rows[].reference` holds the winning placement using the `cell.references`
serializer, including the reference's origin and winning file, base and model,
position, degree rotation, scale, flags, deleted and initially-disabled state,
and parent CELL when available. Unresolved references are null. Carrier order,
coverage/source grid, requested pagination and omitted/false output are unchanged.
Capability: `supports.worldLargeReferencePlacements`.

## 0.47 — LAND winners and canonical texture identity

`terrain.land_layers` now defaults to `winning:true`, independent of the
water and grass switches. It resolves the winning CELL and LAND separately;
a metadata-only CELL override need not contain the winning LAND. Set
`winning:false` to inspect the addressed WRLD's own physical grid instead.
The result echoes `winning`. `includeWater:true` still adds water metadata
and can include a water-only CELL without a LAND. `alphaMode` echoes the
actual alpha format, not the name of a height option.

Every layer's `texture` now includes `canonicalFormId`, winning `sourceFile`
and `status` (`resolved`, `deleted` or `unresolved`) without opting into
`includeGrass`. A missing identity or source is null. `texture.formId` is
retained as the legacy raw field; its prefix can be a **file-local master
index**. Use `canonicalFormId` and `sourceFile` for follow-up reads of a
resolved LTEX, including a light plugin. `winning:false` controls physical
LAND selection, not the load-order namespace used for LTEX metadata.

Check `supports.terrainLandWinning` before passing `winning`, and
`supports.terrainCanonicalTexture` before relying on these fields by default.
On 0.41–0.46 request `includeWater:true` to follow LAND winners, and on
supported games `includeGrass:true` to get canonical texture IDs and the
`grass.ltex` source table. Do not send an unknown switch to an older daemon.

## 0.46 — Read an actor's appearance graph in one command

`actor.appearance {file, formId}` is a read-only query for TES5/SSE, Fallout 4
and Starfield. `supports.actorAppearance` indicates support. Use an `ACHR`
for placement and enable-parent data, or an `NPC_` for the base alone. All
references follow the current in-memory winner. `records` maps load-order IDs
to signature, defining `file`, `localId`, winning `sourceFile`, `editorId` and
`deleted`; `sources` and `templates` identify where effective fields came from.
A missing or deleted linked record does not silently become a valid model.

- `placement` includes position, rotation in degrees, scale, initial flags,
  `xesp` and a static preview of the direct enable parent. This is not runtime
  quest or save state. `npc`, `preview_traits` (if inherited), `race`, `sex`,
  `height`, `heightMin`, `heightMax`, `weight` and `scale` are the resolved
  preview fields. `scale` includes the placement, NPC height and race height.
- `appearance` includes male/female skeletons, the selected skeleton, race
  heights, available face textures and color data. A Fallout 4 CLFM remapping
  index is a float, not packed RGBA; HNAM/HLTX are race-specific LUTs.
- `headParts` includes race defaults and authored NPC parts, extra parts,
  models and available Starfield HDPT.MNAM references (`headMorph`, `tcmp`).
  Only an armor addon's selected world morph uses `parts[].morph`. `facegen` is a logical
  path derived from the defining plugin and local ID, not an assertion that
  this file is installed. `tintLayers` and `rawAppearance` retain authored
  field values and order; the daemon does not apply morphs or decode animation.
- `outfitItems`, `leveledItems` and `leveledNpcs` retain authoring choices.
  For the deterministic preview, use all LVLI entries when `Use All` is set,
  otherwise the first; this does not simulate game rolls, level or conditions.
  `addons` includes race and slot compatibility and both sexes' independent
  first/third-person paths. `parts` lists selected parts; outfit overlap only
  suppresses the underlying skin, not other authored outfit pieces. `slots`
  preserves all contributors as well as a priority-based preview. Extra graph
  depth, cycles and absent dependencies are reported instead of guessing.

## 0.45 — Inspect full subrecord bytes and page large arrays

`records.subrecord_bytes {file, formId, signature, index?, offset?, limit?}`
returns the exact record identity plus the byte `length` and lowercase `sha256`
of one current, decompressed subrecord payload. This excludes record and
subrecord headers, `XXXX` framing, compression and unrelated siblings. An
unsaved override is read from the same daemon, without saving it. Repeated
signatures are indexed from zero in xEdit's element order, including nested
components; no fallback to the master occurs when the requested plugin lacks
that record. When `limit` is supplied (0–65536), `offset`, `count`, `hex` and
`hasMore` describe a byte slice; the digest always covers the full payload.
The command is read-only; see `supports.subrecordBytes`.

With `supports.largeContainerPaging`, listing a record still returns its
immediate children. A child above 64 KiB reports `summaryOmitted` and `dataSize`
instead of rendering value/edit/summary text. Listing such a container with
more than 200 children and without `offset` or `limit` now returns the first
eight child locators, their types, `total`, `summaryOnly:true` and a paging
hint. Pass `offset` and `limit` (1–1000) to select a normal page. A traversal
array in a Starfield override can be omitted from a semantic diff only when
its payload is identical and source FormIDs have the same master mapping.

## 0.44 — Copy Reflection streams that fully decode, with FormID remap

Starfield reflection streams are now admitted to `records.copy_into` when the
wire walker reports a complete decode, which also locates every embedded FormID
slot so the copy can rebase them for the target's master list. A stream that
keeps any undecoded or unsupported branch is still refused with
`Source contains Reflection and can not be copied`, and the 0.43.1 diagnostic
still names the blocking record and component. Zero slots is a complete decode:
every byte is copied verbatim, so a probe-only CELL (for example New Atlantis
`00012531`) round-trips byte-identically.

- `supports.starfieldReflectionCopy` reports the capability. It says the daemon
  will copy fully decoded streams; it does not certify that an arbitrary editor
  produces a stream the walker can decode.
- Verification duty stays with the caller: compare the copied override against
  its master (`records.diff_against_master`) and treat any element difference as
  a failure, exactly as for other large records.
- `dfInternalEditOnly` is unchanged: reflection streams remain non-assignable
  outside an internal edit, so ordinary GUI editing keeps its old restriction.

## 0.43.1 — Identify Reflection-blocked copy ancestors

When `records.copy_into` cannot create a required ancestor because xEdit's
native Reflection copy guard rejected it, `mutation_not_allowed` identifies
the actual record (`file`, eight-digit FormID and signature), component when
known, and the native reason. Example: copying New Atlantis `REFR:0011C0B3`
can require `Starfield.esm:00012531 [CELL]`, which contains
`ReflectionProbes_Component`. This changes diagnostics, not copy eligibility.
The same FormID alone does not establish fidelity: record assignment can omit
protected members, and embedded FormIDs in Reflection payloads have file-local
master encodings. Do not infer a safe override or bypass the existing guard.

## 0.43 — Large exterior reads and valid exponent notation

`cell.references` accelerates exterior queries by visiting only matching
blocks/sub-blocks in unchanged plugins while keeping direct world-level CELLs.
It still inspects in-memory modified copies without relying on their group labels
and preserves pagination, reference order, winning overrides, and light/water
metadata. `offset` must be a non-negative signed 32-bit integer. Its upper
bound is checked before conversion and later page arithmetic cannot overflow.
The default page size and the 2,000-row maximum are unchanged.

Automation replies no longer append `.0` after exponent digits (for example,
`4E-6.0`). Scientific-notation numbers remain numbers; strings containing the
same character sequence are unchanged. This applies to both CLI and pipe
reply envelopes, including echoed correlation values.

## 0.42 — Starfield water and authored WRLD large references

On Starfield, `terrain.land_layers` and `cell.references` opt in with
`includeWater:true`, as on TES5/FO4. CELL `water` retains physical XCLW,
`Has Water`/`No LOD Water`, XCWT, and separate WRLD default and LOD heights.
Starfield values are native meters. When a WRLD is known, the result contains
one `worldspace.water.starfield` object with `sourceFile`, `unit: "meters"`,
optional WRLD NAM2 `waterType`, and `rows: [{ordinal, grid: [x,y], height}]`.
`rows` are the complete sparse authored WRLD XCLW/WHGT pairs in array order,
including coordinates without LAND or CELL. Duplicate coordinates, mismatched
array counts, and invalid WHGT fail explicitly. This does not replace CELL
XCLW or predict runtime water height. Without the opt-in, existing results are
unchanged. `supports.cellWaterMetadata` now includes Starfield.

`world.large_references {file, formId, grid?, offset?, limit?}` returns authored
RNAM rows for a WRLD in TES5/SSE, Fallout 4 or Starfield. `grid` is optional
`[x,y]` or inclusive `[minX,minY,maxX,maxY]` of **coverage** cells, not source
cells. The page (`offset` 0 by default, `limit` 256, max 2000) includes `rows`,
`total`, `returned` and `hasMore`. Each row is `{coverage:[x,y], source:[x,y],
ref:{file?,formId}, carrierFile, winner?}`. `ref` points to the originating
REFR when resolved; `winner` adds the current version and its `deleted` and
`initiallyDisabled` flags. Unresolved links retain an ID when readable, without
a fabricated winner. Source and coverage are authored, not inferred from
position.

The top-level `worldspace` and `winner` identify the originating and winning
WRLD. `carriers` lists physical non-deleted WRLD versions with RNAM and their
bucket count and number of matching rows. `mergePolicy: "authored-rows-by-load-order"`
retains rows from all these carriers, even duplicates, in load order and native
record order. A WRLD override that omits RNAM does not suppress earlier carriers.
This is record data only; it does not apply engine or xEdit LOD eligibility
filters. Capability: `supports.worldLargeReferences`.

## 0.41 — opt-in authored terrain grass metadata

`terrain.land_layers {includeGrass:true}` adds `texture.canonicalFormId` to each
BTXT/ATXT row and a shared `grass` object: `{units, ltex, gras}`. Both tables are
keyed by eight-digit load-order FormID. The layer key is based on the resolved
link or file-to-load-order mapping, not a formatted display string. A null key
means no canonical ID could be read. Existing LAND selection, layer ordering,
alpha, height, and optional water output are otherwise unchanged.

Each `grass.ltex[id]` reads the winning LTEX's `Grasses/GNAM` in xEdit's array
order, on TES5/SSE and Fallout 4. `grassFormIds` is empty for a resolved LTEX
with no links, null for a deleted or unresolved LTEX, and may contain null for
an individual absent/unmappable link. A link with a recoverable ID but no
resolved GRAS has its own `status: "unresolved"` table entry. `status` is one of
`resolved`, `unresolved`, `deleted`; `sourceFile` names the winning file when
known. A tombstone is not replaced by an older record.

Resolved GRAS rows return `modelLogical` and all named `DATA` fields: `density`,
`minSlope`, `maxSlope`, `unitsFromWater`, `unitsFromWaterType`, `positionRange`,
`heightRange`, `colorRange`, `wavePeriod`, and `flags`. Flags also include the
known `flagsText` names and their booleans: `vertexLighting` (0x01),
`uniformScaling` (0x02), `fitToSlope` (0x04). Missing or invalid leaf values and
missing model paths are null, not zeros. The `units` map distinguishes authored
bytes, degrees, game units, authored enum and native scalars. No placement,
density normalization, height filtering or engine sampling is performed.

This option is supported where `supports.terrainGrassMetadata` is true.
Omission and `false` preserve the 0.40 response bytes.

## 0.40 — opt-in CELL/WRLD water metadata

For TES5/SSE and Fallout 4, `terrain.land_layers` and `cell.references` accept
`includeWater:true`. Omission and `false` retain the prior enumeration and
response. Look for `supports.cellWaterMetadata` before sending the new argument.

`terrain.land_layers` attaches `water` and `landPresent` to each `cells[]` row.
In this mode it enumerates the exterior CELLs at every requested coordinate
across loaded WRLD versions, once per FormID; more than one distinct CELL can
share a coordinate. A CELL without a live LAND still appears in `cells[]` with
`landPresent:false` and without LAND payload. `missing[]` still identifies grid
coordinates without a resolved CELL. Water is from the winning CELL and the
winning WRLD; LAND may be inherited from another physical version of the CELL.

`cell.references` attaches `water` to `cell`, and for WRLD+grid also to every
`grid.cells[]` entry, including when the grid contains one CELL or no references.
The water blocks are not paged with the references. `winning:false` continues
to read the addressed physical records, including for water metadata.

```json
{"has":true,"noLodWater":false,"height":{"state":"sentinel","value":null},
 "worldDefault":{"height":450,"source":"WRLD DNAM"},
 "lodHeight":{"value":450,"source":"WRLD NAM4"},"waterType":"00000018"}
```

- TES5: `CELL\DATA` bit 1 (`0x0002`) = `Has Water`; bit 3 (`0x0008`) = `No LOD Water`,
  per `Core/wbDefinitionsTES5.pas`.
- Fallout 4: the same bit masks are explicitly annotated in
  `Core/wbDefinitionsFO4.pas`. These are CELL data flags, not record-header flags.
- `height` reports `CELL\XCLW`: a finite ordinary f32 gives `explicit` and
  its height in native game units (zero is valid); an absent or unreadable height
  gives `missing` and `null`. Raw f32 bits `0x7F7FFFFF` and `0xFF7FFFFF`
  (xEdit display `Default` and `Min`) give `sentinel` and `null`.
- `worldDefault.height` is the selected WRLD's `DNAM\Default Water Height`, and
  `lodHeight.value` is that WRLD's `NAM4`. Both may be null. Neither field is
  copied into `height.value`; this is record data, not an engine prediction of
  sentinel behavior or parent-worldspace inheritance. `waterType` is the
  load-order FormID of a non-null `CELL\XCWT`, omitted when absent.

## 0.39 — `cell.references` uses winning overrides by default

For both a CELL and a WRLD exterior `grid`, the command walks all loaded versions of
matching cells and returns each REFR/ACHR load-order FormID once. The row uses the
current xEdit winner, including unsaved overrides and new references introduced by a
plugin. A reference whose winner is filed under another CELL belongs to that CELL.
`file` and `formId` identify the originating record; `sourceFile` names the plugin
supplying the row's placement, selected base link, flags and other reference fields.
The linked base uses the existing `BaseRecord` resolution; this does not implement a
separate winning-base or CELL-lighting policy.

`flags` is the winner's raw unsigned record-header mask (not the `baseLight.flags`
mask). `deleted` and `initiallyDisabled` still reflect its header; neither removes
the row. When present, `xesp` reports the enable parent's `{file, formId}` (or
`reference` display text if unresolved), raw `flags`, and `oppositeOfParent`.
This is authored data, not a prediction of runtime enable state.

The optional boolean `winning:false` restores 0.38's exact addressed-file child-group
walk and row shape, without `sourceFile`, `flags` or `xesp`. It does not force the
origin file if the caller explicitly addresses an override. `maxRefs`, `offset`
and `limit` apply to the deduplicated roster in winning mode. Capability:
`supports.cellReferencesWinning`.

## 0.38 — FO4 coverage for the one-call light list

FO4's light and cell-lighting records are a superset of TES5's, not a different shape (the `LIGH\DATA`
flags table above is per game — the shadow bits agree, the low bits do not): `LIGH\DATA` has
the same `Time/Radius/Color/Flags/Falloff/FOV/Near Clip/Flicker Effect/Value/Weight` sequence (without
the inverse-square union), `CELL\XCLL` and `LGTM\DATA` carry the same first fourteen fields and the same
`Inherits` flag word, and `LTMP` → `LGTM` resolves the same way. Three things were missing and are now
reported:

- `baseLight.fadeValue` from the `FNAM` subrecord ("Fade value" on FO4, "Fade Value"/"Intensity" on
  TES5), which is a sibling of `DATA` and is not reached by the struct walk.
- FO4-only light scalars: `constant`, `scalar`, `exponent`, `godRaysNearClip`.
- FO4-only cell-lighting fields: `nearHeightMid`, `nearHeightRange`, `farHeightMid`, `farHeightRange`,
  `fogColorHighNear`, `fogColorHighFar`, `highDensityScale`, `fogNearScale`, `fogFarScale`,
  `fogHighNearScale`, `fogHighFarScale` (FO4's height-fog family, part of the cell's atmosphere).

Acceptance on `Fallout4.esm:00001E44` (`DmndEarlsHouse01`, "Earl Sterling's House"), one
`cell.references {includeLightRadius:true}` call in 0.31 s: 317 references, 14 lights, every light
carrying `lightRadius` (XRDS) and `baseLight` with `fadeValue`; `cellLighting.local` and
`cellLighting.template` (`000C5858 DiamondInteriorTemplate`) with both the TES5-shape fields and the
height-fog family; `inheritsMask 0`, so `effective` equals `local` for this cell. The inheritance branch
itself is implemented from the `Inherits` flag definition but no observed acceptance cell uses it yet —
`inheritsMask` is emitted so that case is diagnosable the first time it appears.

## 0.37 — a whole light list in one call, and resolved cell lighting

`cell.references {includeLightRadius:true}` is now enough to build a cell's light list without walking
each light's elements.

**TES5/FO4 references gain `baseLight`** (the `LIGH` prototype's `DATA`), beside the existing
`lightRadius` (`XRDS`, `abs(value)`):

```json
"lightRadius": {"present": true, "value": -260.991913, "unit": "native BU"},
"baseLight": {"fadeTime": -1.0, "radius": 512.0, "color": [0.776471, 0.635294, 0.392157],
              "flags": 9, "flagsBinary": "1001", "nearClip": 1.0,
              "flicker": {"period": 0.0033, "intensityAmplitude": 0.4, "movementAmplitude": 16.0},
              "value": 0.0, "weight": 0.0}
```

`color` is 0..1 (authored byte/255). `flags` is the record's raw bitfield and `flagsBinary` keeps
xEdit's own rendering of the same word. The bit meanings below are copied from xEdit's own
`wbDefinitions` (`Core/wbDefinitionsTES5.pas`, `Core/wbDefinitionsFO4.pas`, `LIGH\DATA` -> `Flags`) —
do not maintain a private table, and do not renumber bits by reading the flag text (a caller that did
that turned `Dynamic|Flicker` into `Dynamic|Negative`):

TES5 (`{n}` in the definition is a bit index, so `{0}` = 0x00000001):

| mask | meaning | | mask | meaning |
|---|---|---|---|---|
| 0x00000001 | Dynamic | | 0x00000100 | Pulse Slow |
| 0x00000002 | Can be Carried | | 0x00000200 | Spot Light |
| 0x00000004 | Negative | | 0x00000400 | Shadow Spotlight |
| 0x00000008 | Flicker | | 0x00000800 | Shadow Hemisphere |
| 0x00000010 | Unknown 4 | | 0x00001000 | Shadow Omnidirectional |
| 0x00000020 | Off By Default | | 0x00002000 | Portal-strict |
| 0x00000040 | Flicker Slow | | 0x00004000 | Inverse Square (SSE only) |
| 0x00000080 | Pulse | | | |

FO4:

| mask | meaning | | mask | meaning |
|---|---|---|---|---|
| 0x00000001 | Unknown 0 | | 0x00002000 | Unknown 13 |
| 0x00000002 | Can be Carried | | 0x00004000 | NonShadow Spotlight |
| 0x00000004 | Unknown 2 | | 0x00008000 | Non Specular |
| 0x00000008 | Flicker | | 0x00010000 | Attenuation Only |
| 0x00000010 | Unknown 4 | | 0x00020000 | NonShadow Box |
| 0x00000020 | Off By Default | | 0x00040000 | Ignore Roughness |
| 0x00000040 | Unknown 6 | | 0x00080000 | No Rim Lighting |
| 0x00000080 | Pulse | | 0x00100000 | Ambient Only |
| 0x00000100 | Unknown 8 | | 0x00200000 | Unknown 21 |
| 0x00000200 | Unknown 9 | | 0x00000400 | Shadow Spotlight |
| 0x00000800 | Shadow Hemisphere | | 0x00001000 | Shadow OmniDirectional |

The three shadow bits (`0x400` / `0x800` / `0x1000`) mean the same thing in both games, and `0x8` is
`Flicker` in both. What actually differs is the low/middle range: TES5 spends `0x4` on `Negative`,
`0x40` on `Flicker Slow`, `0x100` on `Pulse Slow` and `0x200` on `Spot Light`, where FO4 leaves those
as `Unknown`, and FO4 assigns real meanings to `0x4000`–`0x200000` where TES5 only has `Inverse Square`
at `0x4000`. Verified against record data: TES5 `4105` = `0x1009` = `Dynamic` + `Flicker` +
`Shadow Omnidirectional`. Fields whose definition depends on flags (falloff vs inverse-square, FOV vs
size, flicker) appear only when the record carries them.

**The reply now carries `cellLighting`** (interior cells), resolving `CELL\XCLL` against its lighting
template instead of handing back only the raw block:

```json
"cellLighting": {
  "local":     {"ambient": [...], "directionalColor": [...], "fogColorNear": [...], "fogNear": 0.0,
                "fogFar": 4000.0, "fogMax": 1.0, "fogPower": 1.0, "fogClipDistance": 0.0,
                "directionalRotationXY": 0, "directionalRotationZ": 150, "directionalFade": 0.0,
                "fogColorFar": [...], "lightFadeBegin": 0.0, "lightFadeEnd": 0.0},
  "template":  {"file": "Skyrim.esm", "formId": "000A1196", "editorId": "FarmLightingTemplate",
                "values": {... same shape ...}},
  "effective": {... same shape, with inherited fields taken from the template ...},
  "inheritsMask": 0,
  "templateResolved": true
}
```

`effective` applies the XCLL `Inherits` flag word (`inheritsMask`): a set bit means that field comes from
the template. `000133C6` inherits nothing (`inheritsMask 0`), so its `effective` equals `local`. A cell
with no `XCLL` emits no `cellLighting` block. Everything here is emitted only when
`includeLightRadius:true`, so the plain reply is unchanged.

## 0.36 — Starfield light parameters and override diffs

**`cell.references` `includeLightRadius` now covers Starfield.** In TES5/FO4 the radius is the
reference's own `XRDS` float in world units (report unchanged: `{"present":true,"value":-260.991913,
"unit":"native BU"}`). Starfield stores its light differently, so the reply carries three more blocks
when they exist and the unit says what it is:

```json
"lightRadius": {"present": true, "value": -0.717594, "unit": "native",
                "unitNote": "Starfield XRDS radius is a signed native float, not a world-unit radius; use lightData/areaLight/baseLight"},
"lightData":  {"fovOffAxis": 0.0, "luminousScale": 1.6, "endDistanceCap": 0.0,
               "nearClip": 0.615, "innerFov": 0.0, "shadowOffset": 0.0},
"areaLight":  {"width": 0.0, "height": 0.0, "radius": 0.0, "isDiffuse": false},
"baseLight":  {"radius": 5.0, "falloffExponent": 1.0, "fov": 90.0, "nearClip": 0.1,
               "luminousPower": 5000.0, "radiusFalloffExponent": 4.0}
```

`lightData`/`areaLight` come from the reference (`XLIG`, `XALD`); `baseLight` is the prototype on the
`LIGH` base record (`DAT2`). The gate widened from "base is LIGH" to "the reference carries any light
data", so a Starfield reference with `XLIG` but a non-`LIGH` base is still reported. Measured on
`Starfield.esm:00000025`: 1355 references, 31 with light data (e.g. `0020FBED` →
`LGT_ShipInterior_Spot_SS_Red_001_5k`, XRDS `-0.717594`, luminous scale `1.6`, base radius `5.0`,
luminous power `5000`). **The magnitude of Starfield's `XRDS` is not a radius in world units** — it is a
small signed float — so `unit` says `native` and the note points at the blocks that are usable; do not
feed it into a distance calculation.

**`records.diff_against_master {file, formId}`** returns the element-level difference between an
in-memory override and the record it overrides, so an agent can read back what it actually changed
instead of diffing element trees itself:

```json
{"file": "Test.esp", "formId": "00080123"}
→ {"record": {"file": "Test.esp", "formId": "00080123", "signature": "LIGH"},
   "master": {"file": "Skyrim.esm", "formId": "0005ED8F"},
   "isOverride": true, "diffCount": 1, "truncated": false,
   "diffs": [{"path": "[7]\[1]", "kind": "changed", "old": "5.000000", "new": "100.000000"}]}
```

`old` is the master's edit value, `new` the override's, both in the same string form
`elements.set_value` accepts, so an entry can be fed straight back into a fix. `kind` is `changed`,
`added` or `removed`; `path` is the record-relative element path from the element locator. A record that
is not an override returns `isOverride: false` with `master` omitted and `diffCount: 0`. `limit`
(default 400, ceiling 4000) caps the walk; `truncated` reports when it stopped.

## 0.35 — light radius on references, on-demand reference build

Two additive changes; neither alters an existing reply.

**`cell.references` gains an optional `includeLightRadius`** (boolean). When true, every reference whose
base is a `LIGH` record also carries its own `XRDS - Radius`:

```json
"lightRadius": {"present": true, "value": -260.991913, "unit": "native BU"}
```

`XRDS` is a float subrecord on the *reference*, not on the light base record, so the value is the
per-reference override radius. It is stored negated in the file (the engine treats the sign specially);
consumers should use `abs(value)` and must not assume it equals the base record's `DATA` radius — a
non-zero `XRDS` is what makes the override effective. Without the flag the reply is byte-identical to
0.34, and non-`LIGH` rows never get the field. An unknown or non-boolean value is rejected with
`invalid_request`.

**`system.build_references`** builds the reverse-reference table inside a running daemon, so a session
that started lazy (0.34 default) can gain `records.referenced_by` without restarting and without losing
in-memory edits:

```json
{"command": "system.build_references", "args": {}}
→ {"built": true, "alreadyBuilt": false, "filesBuilt": 5, "elapsedMs": 81922, "referencesBuilt": true}
```

It is **synchronous and blocking**: xEdit's builder is not thread safe and must not run while the serve
loop touches records, so the whole session is unavailable for the duration. Measured: 87 s on TES5
1.5.97 with the five official masters, and 621 s (10.4 min) on Starfield 1.16.244 with the ten stock
plugins loaded. Clients need a per-call timeout
above that. Calling it again when the table already exists returns `alreadyBuilt: true` immediately.
`system.capabilities` advertises `supports.buildReferencesCommand`.

## 0.34 — lazy reverse references by default

Automation serve no longer builds xEdit's reverse-reference table during load. It was the dominant
share of cold start and most commands never touch it: measured on the shipped x64 binary, pipe
readiness drops from 78 s to 12 s (TES5), 182 s to 13 s (FO4) and 665–820 s to 35 s (Starfield).

- Launch: `-buildrefs` restores the eager build; `-nobuildrefs` still forces lazy; neither given means
  lazy. A caller that needs the table relaunches with `buildRefs:true` through `xedit_start`.
- `system.capabilities` now reports `referencesBuilt` / `referencesRequested` and
  `supports.buildRefsOption: true`, so a client can tell a lazy session from an eager one.
- Commands that need the table answer `references_not_built` (with `details.hint` and
  `details.affectedCommand`) instead of returning an empty list that looks like "no referrers".
  Currently gated: `records.referenced_by`. Everything else — `records.list/get`,
  `records.conflict_status`, `cell.references`, `terrain.land_layers`, `elements.*`, files and jobs —
  works unchanged; the three plugin-analysis entry points that call `BuildOrLoadRef` themselves build
  the table on demand.

Cold-start measurements (x64, pipeline ready, stock read-only data):

| game (x64, stock read-only data) | lazy (default) | `-buildrefs` |
|---|---|---|
| TES5 classic 1.5.97 | **11.3 s** | 80.5 s |
| TES5 NG 1.7.104 | **11.3 s** | 76.7 s |
| FO4 1.10.163 | **10.8 s** | 130.9 s |
| Starfield 1.16.244 | **36.3 s** | 665–820 s |

## 0.33 — rotation unit is declared in the reply

`cell.references` has always reported `rotation` in **degrees** (xEdit's angle type converts the
stored radians on read), but a consumer had to know that from prose. Every reply now states it:

- top level: `"rotationUnit": "degrees"` — applies to every `references[].rotation`;
- per vector: `"rotation": {"x":0.0,"y":0.0,"z":205.7715,"present":true,"unit":"degrees"}`.

Values are unchanged, so an existing consumer that already converts degrees to radians keeps working;
it just no longer has to guess. Do not convert twice — one `deg2rad` per rotation, at the point where
the scene package is built.

Other commands were audited: `terrain.land_layers` exposes no angle (LAND layers, VTXT opacity and
VHGT heights are scalars), and no other automation command emits a rotation.

## 0.32 — grid mode merges every CELL of a grid

Starfield stores one exterior grid coordinate across more than one CELL record (its persistent and
temporary halves are separate records with the same XCLC pair). Asking the worldspace block tree for
"the cell of grid [x, y]" therefore returns only one of them and silently undercounts: Eleos Retreat
grid `[0,0]` is `001711D9` (3392 references) plus `001711F2` (57), so the old reply said 3392 while
the grid actually holds 3449.

`cell.references` in WRLD+grid mode now walks the worldspace, collects **every** CELL whose `XCLC`
matches the requested pair, and concatenates their references in worldspace order. When more than one
cell contributes, the reply carries the breakdown:

```json
{"grid":{"pair":[0,0],"cellCount":2,
         "cells":[{"file":"Starfield.esm","formId":"001711D9","signature":"CELL",
                   "editorId":"SettleEleosRetreatExt06","referenceCount":3392},
                  {"file":"Starfield.esm","formId":"001711F2","signature":"CELL",
                   "referenceCount":57}]},
 "cell":{"file":"Starfield.esm","formId":"001711D9","editorId":"SettleEleosRetreatExt06", ...},
 "total":3449}
```

`cell` is the first contributor in worldspace order (on Eleos `[0,0]` that is `001711F2`, the smaller
of the two), every entry in `references[]` carries its own owning cell in `references[].cell`, and
`grid.cells` lists every contributor in that same order with its own count, and
`offset`/`limit` page across the merged list — `offset 3390, limit 60` on Eleos `[0,0]` returns the
last 59 references and `hasMore: false`. When only one CELL matches, `grid` keeps the 0.30 shape
(`pair` only) and no `cells`/`cellCount` is emitted.

Worldspaces whose cells carry no readable `XCLC` keep the previous block-tree lookup as a fallback, so
TES5 and FO4 answers are unchanged: Skyrim Tamriel `[4,-12]` (Riverwood) still returns 189 references
for one cell, Tamriel `[0,0]` reports `cellCount 2` with 15261 references, and FO4 `0000003C` `[0,0]`
still returns 1151.

## 0.32a — CELL addressing regression fixed

The grid-merge change briefly left the CELL addressing mode walking an empty cell list, so a plain
`{file, formId(CELL)}` call answered `total 0`; the first 0.32 build was deployed with that defect and
replaced within the hour. Verified after the fix on the deployed binary: `Skyrim.esm:000133C6`
returns 484 again, and both addressing modes agree with their per-cell counts.

## 0.31 — decoded VHGT rows, strict arguments

Two fixes driven by consumer reports:

1. **`terrain.land_layers` returns the height grid, not just bytes.** With `includeHeight`
   (aliases accepted: `includeHeights`, `heights`) each cell now carries
   `height: {"offset": <f32>, "rows": [[33 signed bytes] x 33], "hasHeights": true,
   "byteCount": 1096, "layout": ..., "rawHex": ...}`. `rows` is the decoded 33x33 vertex grid
   (row = south to north, column = west to east); consumers apply `height = offset*8 + acc*8`
   with the cross-row accumulation. `hasHeights` is false when the cell has no VHGT.
2. **Unknown arguments are rejected.** Both `terrain.land_layers` and `cell.references` now answer
   `invalid_request` naming the offending argument and listing the accepted set, instead of
   silently ignoring it and returning a reply that looks successful but lacks the requested data.

## `cell.references` — cell-scoped reference enumeration (0.30)

One call returns every object reference that belongs to a cell, which is what the scene renderer
and the agent tooling used to re-derive with hand-written Pascal scripts (and got wrong on
`NAME` display strings, `_File` availability and `ChildGroup` walking).

Request:

```json
{"command":"cell.references","args":{
  "file":"Skyrim.esm",
  "formId":"000133C6",
  "offset":0,
  "limit":500}}
```

```json
{"command":"cell.references","args":{
  "file":"Fallout4.esm",
  "formId":"0000003C",
  "grid":[0,0]}}
```

- Addressing mode A: `formId` is a CELL. Mode B: `formId` is a WRLD and `grid` is the `[x, y]`
  exterior cell coordinate; the CELL is resolved through the worldspace block tree.
- `offset` (default 0) and `limit` (default 500, cap 2000) page over the collected list;
  `maxRefs` (default 20000, cap 100000) bounds the collection walk itself.
- Persistent and temporary child groups are both walked, and interior cells whose children hang
  directly off the cell are covered. The walk never leaves the requested cell, so it cannot drift
  into the worldspace.

Response `result`:

```json
{"cell":{"file":"Skyrim.esm","formId":"000133C6","signature":"CELL",
         "editorId":"RiverwoodSleepingGiantInn","name":"Sleeping Giant Inn","exterior":false},
 "grid":{"pair":[0,0]},
 "scannedElements":487,
 "total":484,"offset":0,"limit":500,"returned":484,"truncated":false,"hasMore":false,
 "collectionTruncated":false,
 "references":[{
   "file":"Skyrim.esm","formId":"0010FEDB","signature":"REFR","editorId":"...",
   "base":{"file":"Skyrim.esm","formId":"0000003B","signature":"STAT",
           "editorId":"XMarker","model":"MarkerX.nif","modelLogical":"meshes/markerx.nif"},
   "position":{"x":-822.347778,"y":683.181152,"z":1362.318848,"present":true},
   "rotation":{"x":0.0,"y":0.0,"z":0.0,"present":true},
   "scale":1.0,"initiallyDisabled":false,"deleted":false,
   "cell":{"file":"Skyrim.esm","formId":"000133C6"}}]}
```

Load-bearing properties:

1. **`base` comes from `BaseRecord`, not from `NAME`.** The NAME subrecord renders as a display
   string ("XMarkerHeading [STAT:0000003B]"); the contract exposes the resolved base record's
   FormID, signature, editor id and model path, plus a `BaseRecordID` fallback when the base is
   unresolved.
2. **`model` is Data-relative, `modelLogical` is the VFS path.** MODL is stored as
   `Architecture\Farmhouse\Interior\FarmIntInnWall01.nif` with author casing; `modelLogical`
   prefixes `meshes/`, lower-cases it and uses forward slashes so asset resolvers can consume it
   directly. Both are empty strings when the base has no model.
3. **Transforms are what xEdit exposes.** `position` numbers are scene units, `rotation` numbers are
   **degrees** — `TwbFloatAngle` (`wbFloatAngle`) converts the stored radians to degrees in
   `NativeValue`, and the daemon deliberately does not convert back, so consumers get the same numbers
   xEdit shows in its UI (e.g. `z: 205.7715`). Do not multiply by `180/pi` again. `present` reports
   whether the sub-structure existed at all. Denormal residues below 1e-3 are clamped to 0 so the emitted JSON
   never needs exponent notation (see the note below).
4. **Flags are separate booleans.** `initiallyDisabled` is the record's Initially Disabled flag and
   `deleted` its Deleted flag; `XLKR` is emitted as `xlkr` when the game has it (FO4/Starfield).
5. **Paging is honest.** `total` is the full collected count, `returned` the size of this page,
   `truncated`/`hasMore` say whether further pages exist, and `collectionTruncated` reports whether
   the `maxRefs` budget stopped the walk.

Acceptance (2026-12-10): `Skyrim.esm:000133C6` (Sleeping Giant Inn, NG 1.7.104) returns
**481 REFR + 3 ACHR = 484**, `scannedElements 487`, 461 bases with a model, 64 references with a
non-default XSCL, 4 initially-disabled. Outer cells are verified through the WRLD+grid mode; FO4
and Starfield interior cells are verified in the same run.

Failure codes: `invalid_request` (bad args, non-CELL record without grid, non-WRLD with grid,
inverted paging), `record_not_found` (the addressed record or the grid cell does not resolve).

Unit note (2026-12-10): an earlier revision of this section said rotation was in radians. That was
wrong — the values are degrees, as xEdit's angle type exposes them. Behaviour is unchanged; only the
documentation was corrected, and no contract version bump was needed for a text fix.

## `terrain.land_layers` — batch LAND reads (0.29)

Read-only batch read of landscape records for an inclusive exterior cell grid of a worldspace.
The consumer is the independent scene renderer, which needs per-cell terrain layer tables to
blend near terrain instead of drawing a single flat texture.

Request:

```json
{"command":"terrain.land_layers","args":{
  "file":"Fallout4.esm",
  "formId":"0000003C",
  "gridMin":[7,7],
  "gridMax":[8,7],
  "includeHeight":true,
  "alpha":"hex",
  "alphaLimit":1089,
  "maxCells":16}}
```

- `file` + `formId` address the WRLD record exactly as `records.get` does; the signature must be `WRLD`.
- `gridMin` / `gridMax` are inclusive `[x, y]` integer cell coordinates; `min` must not exceed `max`.
- `maxCells` (default 16, cap 64) is a hard budget: a range that needs more cells is rejected with
  `invalid_request` instead of being silently truncated.
- `alpha` selects the VTXT payload shape: `hex` (default) returns the stored bytes verbatim as an
  upper-case hex string, `decoded` returns `{position, opacity}` numbers, `none` returns counts only.
- `alphaLimit` caps decoded entries per layer (default 1089).
- `includeHeight` adds the VHGT payload.

Response `result`:

```json
{"worldspace":{"file":"Fallout4.esm","formId":"0000003C","editorId":"Commonwealth"},
 "gridRange":{"min":[7,7],"max":[8,7]},
 "limits":{"maxCells":16,"requestedCells":2},
 "alphaMode":"hex",
 "cellCount":2,"missingCount":0,"truncated":false,
 "cells":[{"grid":[7,7],
   "cell":{"file":"Fallout4.esm","formId":"0000xxxx","editorId":"..."},
   "locator":{"file":"Fallout4.esm","formId":"...","path":""},
   "object":{"...standard record summary..."},
   "flags":{"raw":4,"hasNormals":false,"hasColors":false,"hasLayers":true},
   "layerCount":21,
   "layers":[{"layerIndex":0,"kind":"base",
              "texture":{"formId":"00021336","signature":"LTEX","editorId":"LDirtGravel01"},
              "quadrant":0,"quadrantName":"Bottom Left","layer":-1},
             {"layerIndex":1,"kind":"alpha",
              "texture":{"formId":"000AB07D","signature":"LTEX","editorId":"LCWDefault01Grass01"},
              "quadrant":0,"quadrantName":"Bottom Left","layer":0}],
   "alpha":[{"layerIndex":1,"count":129,"entryBytes":8,"emitted":129,
             "layout":"u16 position, 2 unused bytes, f32 opacity (little endian)",
             "hex":"01002D008A89093F..."}],
   "height":{"layout":"f32 offset, 1089 signed bytes, 3 unused bytes (little endian)",
             "rawHex":"0000AA420002...","byteCount":1096}}],
 "missing":[]}
```

Load-bearing properties:

1. **Layer order is the record order.** `layers[i].layerIndex` is the position in the LAND
   `Layers` array; `kind` is `base` for BTXT and `alpha` for ATXT. `quadrant` is 0..3
   (`Bottom Left`, `Bottom Right`, `Top Left`, `Top Right`), `layer` is the engine layer slot
   (-1 on base layers). `texture` carries the LTEX FormID plus its signature and editor id.
2. **Alpha payloads are byte-exact.** VTXT entries are 8 native bytes (`u16 position`,
   2 unused bytes, `f32 opacity`), and `position` is the 33x33 vertex index inside the quadrant.
   `hex` mode returns the stored bytes unchanged, so consumers decode exactly what xEdit shows;
   `count` differs per layer because FO4 only stores the entries that carry an alpha.
3. **VHGT arrives as raw bytes under simple records.** The automation daemon runs in simple-record
   mode, so the height map is one 1096-byte payload (f32 offset, 1089 signed vertex bytes,
   3 unused) instead of a 33x33 nested array; `rawHex` + `byteCount` describe it.
4. **Missing terrain is reported, not fabricated.** Cells without a CELL record land in
   `missing[]` with `reason: cell_not_found`, cells without LAND with `reason: land_not_found`;
   the response stays `ok:true`, and `cellCount` counts only the cells that produced a landscape.
5. **Bounded by construction.** The grid budget rejects oversized batches up front, and combined
   with the 0.28 reply guard one oversized batch fails that exchange only.

Failure codes: `invalid_request` (bad args, non-WRLD record, inverted or over-budget grid),
`record_not_found` when the WRLD FormID does not resolve in the addressed file.

## Save / durability semantics

`session.get_dirty_state` reports both unsaved in-memory changes and deferred
rename state:

```json
{
  "dirtyFiles": [],
  "unsavedChangeCount": 0,
  "dirty": false,
  "pendingShutdownFiles": [
    {
      "tempFile": "Patch.esp.save.2026_08_11_12_34_56",
      "file": { "name": "Patch.esp", "fileName": "Patch.esp" }
    }
  ],
  "pendingShutdownCount": 1
}
```

`session.save` is the explicit save seam. A successful response reports what
xEdit did during that save operation:

- `savedFilesNow`: files saved immediately in that call.
- `savedFilesPendingShutdown`: files whose save succeeded but whose final rename/durability is deferred until shutdown.
- `savedNowCount` and `savePendingShutdownCount`: counts for the two arrays.
- `dirtyState`: dirty-state readback after the save operation.

For an already-loaded memory-mapped plugin, xEdit writes the saved bytes to a
`<name>.save.<timestamp>` temp file in the data path and queues the rename onto
the final module name. That rename is deferred until process exit or
`session.flush`. Saving clears the plugin's modified flag, so `dirty:false` can
coexist with `pendingShutdownCount > 0`; pending readback is the lifecycle
all-clear companion to dirty state, not another form of dirty state. Both
`session.get_dirty_state` and `session.save.result.dirtyState` use this shape.

Clients can discover the readback through `supports.pendingSaveReadback: true`.

A successful `session.save` response is not by itself a fresh-restart durability
proof. Strong durability claims need `session.flush` or a later process-exit plus
fresh-relaunch readback. The earlier durability audit captured:

- `audits\save-now.json`: `savedNowCount: 1`, `savePendingShutdownCount: 0`, and `dirtyState.dirty: false` for a newly created first-save file.
- `audits\save-pending.json`: `savedNowCount: 0`, `savePendingShutdownCount: 1`, and `dirtyState.dirty: false` after reloading an already-on-disk target, mutating it again, and saving.
- `audits\save-pending-after-restart.json`: a fresh daemon readback found the second saved keyword in `VT_AutomationAudit_Pending_rerun2_20260508.esp`, proving the pending-shutdown response needed the explicit restart/readback step for a strong durability claim.

See `examples/05-save-durability.md` for the wrapper-facing save example and the locator/durability audit for the corresponding audit table.

## `session.flush` (0.23)

`session.flush` is a `session-mutation` command and therefore requires daemon
consent (`-IKnowWhatImDoing`). It snapshots dirty state, drains the pending-rename
queue in-band, reports each rename, and arms a clean daemon self-exit. The serve
loop writes and flushes the complete response bytes before honoring that exit;
once exit is armed, no further commands are accepted.

Optional argument:

- `force` (boolean, default `false`). Without it, a pre-flush dirty state with
  unsaved modified files returns `state_conflict`, because those files are not in
  the pending-rename queue. Call `session.save` first or explicitly pass
  `force:true` to accept discarding those unsaved changes during exit.

Success response:

```json
{
  "flushedFiles": [
    { "fileName": "Patch.esp", "renamed": true }
  ],
  "pendingRemaining": [],
  "pendingRemainingCount": 0,
  "dirtyState": {
    "dirtyFiles": [],
    "unsavedChangeCount": 0,
    "dirty": false,
    "pendingShutdownFiles": [
      {
        "tempFile": "Patch.esp.save.2026_08_11_12_34_56",
        "file": { "name": "Patch.esp", "fileName": "Patch.esp" }
      }
    ],
    "pendingShutdownCount": 1
  }
}
```

Each `flushedFiles` entry contains `fileName`, `renamed`, and optional `error`.
`pendingRemaining` is an array of file-name strings (not objects) for the pairs
still queued after the drain. A failed rename remains queued for the normal
process-exit retry and stays visible in `pendingRemaining`. The returned
`dirtyState` is the pre-drain snapshot used by
the safety check, so it still shows pending entries that the same response reports
as successfully drained. An empty pending queue follows the same
unambiguous lifecycle: the command returns empty arrays and then exits.

Clients can discover this command through `supports.sessionFlush: true`.

## Client parsing rules

- Do not parse prose in `error.message` or script `messages` to decide control flow.
- Branch on `error.code`.
- Use documented `error.details` keys only.
- Treat `messages` as ordered observational output for operators and diagnostics.
- Ignore unknown keys for forward compatibility.
- Ignore unknown `object.kind` values for forward compatibility; `child_group` is additive in 0.13 and future kinds may appear.
- Keep `scripts.run` outside `jobs.*`; it is synchronous and non-cancelable in this contract.

## 0.9 — Consent gate (`consent_required`)

Mutating daemon commands now require the daemon to have been launched with `-IKnowWhatImDoing`.

When the flag is absent, mutating commands fail at the request boundary with:

- `error.code: "consent_required"`
- `error.details.deniedReason: "iknowwhatimdoing-required"`
- `error.details.commandName: <the rejected command>`
- `error.details.mutationCategory: <the policy classifier category>`

This is a request-validation tier refusal. No script lifecycle has started yet, so no `messages`, `messagesTruncated`, `ranInitialize`, `ranFinalize`, or `processed` fields appear on this error code.

Read-only commands are unaffected.

`script_runtime_error` remains reserved for real script execution failures after execution starts; consent refusal is never reported through that lifecycle code.

The capability descriptor `result.supports.scripts.execution.iKnowWhatImDoing` reflects the daemon's current launch state.

See `examples/06-consent-required.md` for a source-linked example.
