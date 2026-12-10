# Exact leaf-value console tests

This first-party console project exercises the production value-details helpers
without loading, creating, saving or modifying a plugin. It is not an automation
command or a shipping self-test verb. The project selects LiteDebug/Win64 and
keeps its DCUs separate from the application project.

## Production source boundaries

- `../../Core/wbImplementation.pas`: stable native leaf payload copy. Test-only
  instrumentation and `wbStableLeafCoreTests.inc` exercise its actual guards.
- `../../Core/wbInterface.pas`: qualified static native inline decoding.
- `../../xEdit/xeAutomationValueDetails.pas`: integer IEEE classification, payload
  JSON, typed failures and exact-width round-trip verification.
- `../../xEdit/xeAutomationUcrtDouble.pas`: finite binary64 decimal conversion
  only. Binary32 retains its separately tested RTL format9 / Double parse /
  Single rounding path. NaN/Inf are classified before either conversion path.

The original native Core getters, storage guards and plugin locator policy are
not changed by the UCRT conversion backend.

## Why finite binary64 has a separate backend

A qualified Win64 run found that the Delphi RTL formatted maximum finite double
(`7FEFFFFFFFFFFFFF`) as `1.7976931348623158E308` and parsed that text as
`7FEFFFFFFFFFFFFE`. Requesting 17 digits was not sufficient to prove a round trip.
Neither a 15-digit JSON serializer nor a parser that omits subnormal support is
an acceptable replacement.

The selected backend dynamically resolves **only the Windows system UCRT**.
There is no download, bundled C runtime, global `setlocale`, manual decimal
algorithm, or fallback to the unreliable RTL binary64 path.

### ABI and allocation contract

The supported native-call layout is Windows AMD64. Other targets fail codec
creation with `ucrt_double_abi_unsupported`; a successful Win64 test is not a
Win32 compatibility claim.

The codec obtains `ucrtbase.dll` by an absolute `GetSystemDirectoryW` path. Each
instance holds one module reference and one `_create_locale(4, "C")` result until
its interface is released. Initialization failures release the module reference;
successful instances call `_free_locale` and release the reference in destruction.
Other processes and existing module references are not managed by this code.

Four cdecl exports are required:

| Export | Delphi argument/result shape |
|---|---|
| `_create_locale` | `(Integer, PAnsiChar): Pointer` |
| `_free_locale` | `(Pointer)` |
| `__stdio_common_vsprintf` | `(UInt64, PAnsiChar, NativeUInt, PAnsiChar, Pointer, Pointer): Integer` |
| `_strtod_l` | `(PAnsiChar, var PAnsiChar, Pointer): Double` |

The formatter uses fixed `%.17g`, fixed options `$22` (standard snprintf behavior
and standard rounding), at most 64 stack bytes, and one addressable Double slot
as the x64 `va_list`. It does not use Delphi `array of const` or a guessed
variadic declaration. Positive count, count below capacity, NUL termination and
an ASCII numeric result are required. Tiny/invalid buffers fail explicitly.

The parser uses the same owned C numeric locale, bounded ASCII input and complete
consumption. NaN/Inf results fail its finite contract. ERANGE alone is not a
failure: correctly rounded subnormals can set it. The production caller still
compares all 64 parsed bits with the original bits before publishing text.

Missing library/exports/locale produce explicit unsupported reasons in the
automation adapter. Conversion failures retain `float_roundtrip` plus backend
diagnostics. There is no retry, unbounded probing or silent fallback.

### Floating-point state

Each initialization, format, parse and destruction scope saves MXCSR and restores
the complete original value in `finally`. A small AMD64 `LDMXCSR` leaf is used:
the installed Delphi `System.SetMXCSR` strips status flags and writes the RTL's
global `DefaultMXCSR`, so it cannot provide the required exact scoped restore.
The leaf writes only hardware state and a temporary stack slot. During native conversion it selects
nearest/even, clears DAZ and FTZ, masks traps and clears temporary status flags.
It does not alter the process locale or write the x87 control word. The tests
require exact MXCSR restoration (including pre-existing flags), unchanged x87
control, unchanged RTL global DefaultMXCSR, and correct ties/subnormals under an incoming upward-rounding + DAZ/FTZ
environment. The chosen AMD64 C double ABI uses SSE; this policy does not claim
an untested x87/Win32 implementation.

## Test coverage and limits

`xeValueDetailsTests.pas` retains the binary32 cases, signed-zero/nonfinite and
payload assertions, native decoder cases, mocked pipeline ordering checks and
real Core guard tests. Every case writes and flushes a diagnostic before running.

`xeUcrtDoubleTests.pas` independently tests the actual production formatter and
parser with pinned expected strings/bits, rather than accepting mere agreement
between two potentially faulty conversions. Cases include both maximum signs,
minimum normal, smallest/largest subnormal, adjacent boundary values, four exact
halfway literals (nearest/even), signed zero, malformed/partial text, nonfinite
rejection and tiny buffers. A frozen-seed corpus adds 256 finite bit patterns and
22 signed boundary inputs; each also traverses the production JSON helper.

Repeated locale ownership and failed-export cleanup use conditional counters in
the production backend. Missing-export injection exists only under
`WB_STABLE_LEAF_TESTS`; all successful formatter/parser tests call the real system
exports. These counters do not independently prove the ABI: the compiled Delphi
calls and pinned output tests must run on the supported target.

This console project does not test the GUI-dependent metadata adapter, complete
`elements.get` resolution, actual game files, MO2, unsaved plugin edits or native
MCP response compatibility. Those remain separate readback scenarios.

## Build and execution

Follow the repository's build discipline. Launch **one** canonical BDS job in the
background, with the tool path supplied by the operator, for example:

```powershell
Start-Process -FilePath $BdsExe -ArgumentList @('-b', ('"{0}"' -f $TestProject)) -WorkingDirectory $TestProjectDirectory -WindowStyle Hidden -PassThru
```

Here `$TestProject` is the absolute path of `ValueDetailsTests.dproj`. Do not add
`/p` or `/target`, substitute dcc/MSBuild, or wait inline for a lingering IDE.
The supervising session checks the fresh `.err` transcript and executable.
Output is `Build/Tests/Automation/Win64/LiteDebug/ValueDetailsTests.exe`; DCUs are
under `Temp/Tests/Automation/Win64/LiteDebug` relative to the repository root.

Execute the owned test binary with hidden, file-backed output and an owned
artifact working directory. Inspect its exit code and flushed case/error logs.
No new test result is asserted by this README. The UCRT ABI, locale ownership,
FP-state and corpus assertions require a fresh build/run of the current source;
older qualified binaries do not cover a new delta.

## Native reference seams

- Delphi RTL `System.Win.Crtl.pas`, UCRT section: declarations identify the
  `__stdio_common_vsprintf` exported seam and note SDK-inline wrappers.
- Windows SDK `stdio.h`: `_snprintf_l` constructs a `va_list` and delegates.
- SDK `corecrt_stdio_config.h`: standard snprintf and standard-rounding option
  bits are 1 and 5, giving `$22`.
- SDK `locale.h` / `stdlib.h`: LC_NUMERIC 4, locale ownership and `_strtod_l` ABI.
- MSVC `vadefs.h`: native x64 `va_list` is a pointer and consumes an 8-byte slot
  for a promoted Double.

These references justify the source binding. They do not replace execution of
the actual Delphi AMD64 caller against the installed system runtime.

## Internal owned-readset harness

`ReadSetTests.dproj` is a separate first-party console experiment. It links
`../../xEdit/xeAutomationReadSet.pas`, `xeReadSetTests.pas` and native fixtures in
`wbReadSetFixture.inc`. It does not register a shipping command or public schema,
change the automation contract, connect to an installed daemon, or parse/load
real plugin files. The normal application project does not register the collector.

The project selects LiteDebug/Win64 with assertions, range checking and
`WB_READSET_TESTS` plus `WB_STABLE_LEAF_TESTS`. With repository-root-relative paths,
its output is `Build/Tests/ReadSet/Win64/LiteDebug/ReadSetTests.exe` and its isolated
DCU/DCP directory is `Temp/Tests/ReadSet/Win64/LiteDebug`. Use the canonical
background BDS pattern above with `$TestProject` set to this project's absolute
path. Keep the supervising process's cwd/TEMP/TMP and execution logs in a newly
owned artifact directory; inspect the fresh `.err`, qualified executable and
per-group logs. Do not deploy the console executable or reuse production state.

The harness runs the five existing value-details groups followed by five groups:

1. Native graph: pin candidates before native lookup compacts holes; keep target
   selection separate from unrelated live/deleted records.
2. Exact namespace/unresolved: reject a wrong-valid alias and retain incomplete
   discovery instead of inventing unrelated target rows.
3. Owned values/source changes: preserve copies after repeated changes to one
   already-dirty source and after releasing the source graph.
4. Native partial winner: use the real partial flag and winner implementation,
   then clear the flag as a counterfactual and verify membership/value changes.
5. Host doubles/explicit budgets: exercise admission, partial results and balanced
   scope cleanup on refusals, budget exhaustion and expected ordinary exceptions.

Fixtures use real Core objects and methods, but construct their own memory
buffers and indices. Every file has TES4 at child zero; a headerless contributor
lacks a local CELL header, not TES4. Definitions exist before parent attachment
and use a test-only non-registering native factory. Each new group compares the
actual native definition registries before and after, rather than a mock registry.

The qualified 2026-10-29 Win64 experiment passed all ten groups with zero failures,
exit 0, empty stderr, 167 scope entries/exits and all five registry checks.
Acceptance is bounded to that internal experiment. Host admission/locking remain
doubles; the real VCL facade is not connected and off-main-thread refusal has
source-only support. Complex master allocation, live plugin parsing, actual
unsaved/concurrent state and complete scene collection are not covered.

`accountedOwned` is internal row/string/payload accounting, not heap peak or a
hard native-allocation bound. The provisional UTF-8 length includes measurements;
the separate semantic encoding excludes measurements. The accepted run retained
only length/digest logs, not raw encoding for independent digest recomputation.
Tiny-graph millisecond timings do not establish real loaded-graph performance.
These private test encodings do not define a public API, paging or retention model.

This section was appended after the accepted build. The original README was one
of its 22 captured files: comparison of current files must allow this explicit
documentation delta while keeping the other 21 source/build files unchanged.
It is not a reason to rewrite the accepted snapshots or claim all 22 current
files are still byte-identical. New code changes require their own qualification.

## Host, SF1 definitions and measurement harnesses

The earlier owned-readset section records its own internal-experiment scope.
Later isolated projects extend that evidence without turning the older runs into
production MainForm or live-plugin tests:

- `ReadSetHostTests.dproj`: hidden VCL/VT controls, Jobs/script guard, shared
  message locking and self-free RTL thread cases; pure/OS doubles are explicitly
  separate. It does not instantiate the production MainForm.
- `ReadSetSF1Tests.dproj`: real registered SF1 definitions with constructed native
  memory fixtures, including cold required-member/unsafe-callback boundaries.
  The range-check exception covers DefineSF1 implementation **and its nested
  runtime callbacks (R-)**; Core/parser/guard/tests remain R+/C+. This is not an
  all-runtime R+ or actual game-plugin-loader claim.
- `ReadSetMeasurementTests.dproj`: two separately executed modes of one qualified
  console executable. Normal invocation takes the existing owned evidence-parent
  directory; adding `--envelope-double` selects controlled-registry HostCli tests.
  Use separate owned cwd/TEMP/logs and serialize access to that evidence parent.

The native measurement mode exercises the real parser, handler, collector and
encoder against native memory fixtures. The envelope mode uses a named registry
double to produce exact-size responses while exercising real transport code;
it cannot establish production registry or native acquisition behavior. The
accepted local run reached nine native and four envelope groups with exit 0 and
empty stderr. Live evidence is a separate lane, not inferred from console PASS.

Keep request/response bytes, typed netstring buffers and same-call hashes
distinct. The WB_READSET_TESTS-only completed-encoding observer preserves the
first Wire's buffers; it is absent from shipping builds. Reacquisition can change
visit counts when native lookup compresses an index hole; do not normalize those
counters or substitute the second call's bytes for the first. Some callback text
captures retain only a prefix plus original length. Source mutation/release
assertions reached in a suite do not create separately captured raw post-states.

Follow the canonical supervised BDS pattern above, selecting the desired project
through variables and preserving its actual configuration/output identities.
Normal shipping builds do not inherit test defines, doubles or forced range-check
switches. No script should deploy or restart a live tool merely to run a console
harness. No public capture/paging/TTL policy follows from these tests.

## Rejection context and diagnostic summaries (0.26)

Three additional isolated projects cover this additive extension. All select
LiteDebug/Win64, assertions and range checking with separate output directories;
none of these test macros belongs in a normal shipping build.

| Project | Additional WB defines | Repository-relative executable directory |
|---|---|---|
| `ReadSetRejectionContextTests.dproj` | `WB_READSET_REJECTION_CONTEXT_TESTS`, `WB_READSET_HOST_TESTS`, `WB_READSET_TESTS` | `Build/Tests/ReadSetRejectionContext/Win64/LiteDebug` |
| `ReadSetDiagnosticTests.dproj` | `WB_READSET_DIAGNOSTIC_TESTS` | `Build/Tests/ReadSetDiagnostic/Win64/LiteDebug` |
| `ReadSetDiagnosticIntegrationTests.dproj` | `WB_READSET_DIAGNOSTIC_INTEGRATION_TESTS`, `WB_READSET_HOST_TESTS`, `WB_READSET_TESTS` | `Build/Tests/ReadSetDiagnosticIntegration/Win64/LiteDebug` |

The corresponding DCUs use `Temp/Tests/<project-family>/<Platform>/<Config>`.
Follow the existing supervised BDS procedure with an explicit project path;
do not execute against a live mod-manager instance or deploy a test executable.

The rejection-context project exercised 20 qualifier and 17 native groups.
The pure-summary project exercised ten groups over owned events, limits,
completeness, UTF-8 accounting, ordering and overflow. Those are per-project
execution counts, not a total-suite certification and not a count of nested
CASE trace markers. Foreign-interface/class conversion, metadata allocation
failure and AV/invalid-pointer branches retain source-only coverage.

The integration executable has two separately executed modes: default native
mode with nine groups, and `--envelope-double` with one transport scenario
containing four calls. The latter must not be described as four independent
groups or as native/full-registry coverage. Both take an existing owned evidence
parent under the repository artifact tree; the runner validates that parent and
creates a unique child. Preserve requests, responses, same-call netstrings,
observations, source identities, stdout/stderr and exit status without overwriting
an earlier run. Do not substitute reacquisition bytes for the original call.

Native cases cover committed event prefixes, strict parser/type validation,
disabled malformed options, metadata/group/sample exhaustion, owned-only
projection, original encoding separation, real legacy handler behavior and
correlation/envelope limits. Pure success alone does not prove those integrations.
Logical diagnostic accounting is not serialized JSON size or heap use.

Some successful-context-reset trace fields are default-initialized but not
measured in that case; a printed FALSE for bytes/flags/guard comparison is not
itself a measured failure. Read the assignments and assertions for that case.
Likewise callback/dirty assertions and source-release ordering are not a complete
callback log or heap trace. An oversized native JSON buffer replaced by an error
cannot be independently rehashed if it was not retained. Live diagnosis, profile
file protection and startup provenance remain separate acceptance surfaces.
