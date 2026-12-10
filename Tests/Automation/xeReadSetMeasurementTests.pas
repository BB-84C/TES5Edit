{ Production parser/handler/provider/encoder tests, with explicit memory-native
  graph fixtures. --envelope-double is a SEPARATE process mode: only that mode
  substitutes a records.get handler to produce exact-size transport payloads. }
unit xeReadSetMeasurementTests;
{$C+}
{$R+}
interface
procedure RunReadSetMeasurementTests;
function ReadSetMeasurementCurrentCase: string;
implementation
uses
  Windows, SysUtils, Classes, IOUtils, Hash, JsonDataObjects,
  wbInterface, wbImplementation, wbLoadOrder,
  xeAutomationTypes, xeAutomationErrors, xeAutomationObjectModel,
  xeAutomationRegistry, xeAutomationCommandsRecords, xeAutomationHostCli,
  xeAutomationTransportPipe, xeAutomationReadSet, xeAutomationReadSetEncoding,
  xeAutomationReadSetMeasurement;

const
  BudgetNames: array[0..9] of string = ('maxFiles', 'maxRecordVisits', 'maxCandidates',
    'maxAncestrySteps', 'maxFieldVisits', 'maxOwnedBytes', 'maxPayloadBytes',
    'maxPlannedPinBytes', 'maxColdRecordBytes', 'maxEncodingBytes');
  MaxProgressObservations = 32;
  MaxProgressStatusChars = 240;

type
  TProgressObservation = record
    Status: string;
    OriginalStatusLength, MessageDepth, ProviderCount, LookupCount: Integer;
    Terminal, GraphPresent, ThrowEnabled: Boolean;
    CurrentTickAtEntry: UInt64;
  end;
  TProgressDiagnostics = record
    Total, Terminal, Nonterminal, ThrowAttempts, Dropped: Int64;
    Retained, MaxTerminalStatusLength: Integer;
    CompoundBodyLogged: Boolean;
    Entries: array[0..MaxProgressObservations - 1] of TProgressObservation;
  end;

  TAdmissionDouble = class(TInterfacedObject, IxeReadSetHost)
  public
    DenyDepth: Integer;
    Checks: TArray<Integer>;
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;

var
  CurrentCase, EvidenceDir: string;
  Depth, ProviderCalls, EnvelopeDoubleCalls: Integer;
  Owner: TObject;
  Graph: IwbReadSetTestGraph;
  Probe: TAdmissionDouble;
  Host: IxeReadSetHost;
  Provider: TxeReadSetFilesProvider;
  Modules: TArray<PwbModuleInfo>;
  ProgressCalls, ProgressProviderFloor: Integer;
  ProgressEarly, ProgressThrow, ProgressExpectAcquisition, ProgressMonitor: Boolean;
  ProgressLines: TArray<string>;
  ProgressDiagnostics: TProgressDiagnostics;
  EnvelopeCallIndex: Integer;
  EnvelopeCallDiagnostics: TProgressDiagnostics;
  EnvelopeForwardProgress: TwbProgressCallback;

function ReadSetMeasurementCurrentCase: string;
begin Result := CurrentCase; end;

procedure Trace(const Name: string);
begin CurrentCase := Name; Writeln('CASE measurement/', Name); Flush(Output); end;

procedure Check(Value: Boolean; const MessageText: string);
begin if not Value then raise Exception.Create('Measurement test: ' + MessageText); end;

function ByteCount(const Text: string): Integer;
begin Result := TEncoding.UTF8.GetByteCount(Text); end;

function HashBytes(const Bytes: TBytes): string;
var Stream: TBytesStream;
begin
  Stream := TBytesStream.Create(Bytes);
  try Result := THashSHA2.GetHashString(Stream, THashSHA2.TSHA2Version.SHA256);
  finally Stream.Free; end;
end;

procedure SaveText(const Name, Text: string);
begin TFile.WriteAllBytes(TPath.Combine(EvidenceDir, Name), TEncoding.UTF8.GetBytes(Text)); end;

procedure SaveNativeContext(const Name: string; OldSize, AppliedSize: Integer;
  const OldHeader: IwbValueDef; Restored, NativeCleanupRan: Boolean);
var Context: TJsonObject;
begin
  Context := TJsonObject.Create;
  try
    Context.S['mode'] := 'native-memory-fixture';
    if Restored then Context.S['stage'] := 'restored' else Context.S['stage'] := 'configured';
    Context.I['oldHeaderSize'] := OldSize;
    Context.I['appliedHeaderSize'] := AppliedSize;
    Context.I['currentHeaderSize'] := wbSizeOfMainRecordStruct;
    Context.B['oldHeaderAssigned'] := Assigned(OldHeader);
    Context.B['currentHeaderAssigned'] := Assigned(wbMainRecordHeader);
    Context.B['headerIdentityEqualsOld'] := wbMainRecordHeader = OldHeader;
    Context.B['sizeEqualsOld'] := wbSizeOfMainRecordStruct = OldSize;
    Context.S['temporaryHeaderFactory'] := 'wbInterface.wbStruct';
    Context.S['temporaryHeaderName'] := 'Record Header';
    Context.I['temporaryDeclaredMembers'] := 0;
    Context.B['gmSF1'] := wbGameMode = gmSF1;
    Context.B['complexFileFileID'] := wbComplexFileFileID;
    Context.B['reportMode'] := wbReportMode;
    Context.B['nativeCleanupRan'] := NativeCleanupRan;
    Context.B['graphAbsent'] := not Assigned(Graph);
    Context.B['providerAbsent'] := not Assigned(Provider);
    Context.B['hostAbsent'] := not Assigned(Host);
    SaveText(Name, Context.ToJSON(True));
  finally Context.Free; end;
end;

procedure ResetProgressDiagnostics;
begin
  ProgressDiagnostics := Default(TProgressDiagnostics);
end;

procedure SaveProgressDiagnostics(const Name: string; Succeeded: Boolean);
var Snapshot, Item: TJsonObject;
begin
  // Caller-only I/O after Wire returns. The callback records fixed-capacity
  // scalars and copied short text only; it never writes files or samples time.
  Snapshot := TJsonObject.Create;
  try
    Snapshot.S['case'] := Copy(CurrentCase, 1, MaxProgressStatusChars);
    Snapshot.B['aSucceeded'] := Succeeded;
    Snapshot.S['cause'] := 'UNKNOWN';
    Snapshot.I['maxEntries'] := MaxProgressObservations;
    Snapshot.I['maxStatusChars'] := MaxProgressStatusChars;
    Snapshot.L['total'] := ProgressDiagnostics.Total;
    Snapshot.L['terminal'] := ProgressDiagnostics.Terminal;
    Snapshot.L['nonterminal'] := ProgressDiagnostics.Nonterminal;
    Snapshot.L['throwAttempts'] := ProgressDiagnostics.ThrowAttempts;
    Snapshot.L['dropped'] := ProgressDiagnostics.Dropped;
    Snapshot.I['retained'] := ProgressDiagnostics.Retained;
    Snapshot.I['maxOriginalTerminalStatusLength'] := ProgressDiagnostics.MaxTerminalStatusLength;
    Snapshot.B['compoundBodyLogged'] := ProgressDiagnostics.CompoundBodyLogged;
    Snapshot.B['progressEarly'] := ProgressEarly;
    Snapshot.B['progressThrow'] := ProgressThrow;
    Snapshot.B['progressMonitor'] := ProgressMonitor;
    Snapshot.B['progressExpectAcquisition'] := ProgressExpectAcquisition;
    Snapshot.I['progressCalls'] := ProgressCalls;
    Snapshot.A['entries'];
    for var I := 0 to ProgressDiagnostics.Retained - 1 do begin
      Item := Snapshot.A['entries'].AddObject;
      Item.I['ordinal'] := I + 1;
      Item.S['status'] := ProgressDiagnostics.Entries[I].Status;
      Item.I['originalStatusLength'] := ProgressDiagnostics.Entries[I].OriginalStatusLength;
      Item.B['statusTruncated'] := ProgressDiagnostics.Entries[I].OriginalStatusLength > MaxProgressStatusChars;
      Item.B['terminal'] := ProgressDiagnostics.Entries[I].Terminal;
      Item.B['throwEnabled'] := ProgressDiagnostics.Entries[I].ThrowEnabled;
      Item.I['depth'] := ProgressDiagnostics.Entries[I].MessageDepth;
      Item.I['providerCalls'] := ProgressDiagnostics.Entries[I].ProviderCount;
      Item.B['graphPresent'] := ProgressDiagnostics.Entries[I].GraphPresent;
      Item.I['lookupCount'] := ProgressDiagnostics.Entries[I].LookupCount;
      Item.U['wbCurrentTickAtEntry'] := ProgressDiagnostics.Entries[I].CurrentTickAtEntry;
    end;
    SaveText(Name, Snapshot.ToJSON(True));
  finally Snapshot.Free; end;
end;

procedure ProgressCallbackProbe(const Status: string);
var Terminal: Boolean; EntryTick: UInt64; EntryIndex: Integer;
begin
  EntryTick := wbCurrentTick; // Read only: do NOT advance/reset the native tick.
  // Record violations OUTSIDE the callback's exception path: production now
  // deliberately swallows diagnostic exceptions, so raising an assertion here
  // would hide a failing assertion instead of proving anything.
  Inc(ProgressCalls);
  Terminal := Status.StartsWith('Automation request:') or Status.StartsWith('Automation result:');
  Inc(ProgressDiagnostics.Total);
  if Terminal then begin
    Inc(ProgressDiagnostics.Terminal);
    if Length(Status) > ProgressDiagnostics.MaxTerminalStatusLength then
      ProgressDiagnostics.MaxTerminalStatusLength := Length(Status);
    ProgressDiagnostics.CompoundBodyLogged := ProgressDiagnostics.CompoundBodyLogged or
      (Pos('correlation-body-must-not-be-logged', Status) <> 0);
    // Keep the previous terminal-line assertions, but do not retain an arbitrary
    // full callback string or let repeated messages grow this diagnostic array.
    if Length(ProgressLines) < MaxProgressObservations then
      ProgressLines := ProgressLines + [Copy(Status, 1, MaxProgressStatusChars)];
  end else
    Inc(ProgressDiagnostics.Nonterminal);
  EntryIndex := ProgressDiagnostics.Retained;
  if EntryIndex < MaxProgressObservations then begin
    ProgressDiagnostics.Entries[EntryIndex].Status := Copy(Status, 1, MaxProgressStatusChars);
    ProgressDiagnostics.Entries[EntryIndex].OriginalStatusLength := Length(Status);
    ProgressDiagnostics.Entries[EntryIndex].Terminal := Terminal;
    ProgressDiagnostics.Entries[EntryIndex].ThrowEnabled := ProgressThrow;
    ProgressDiagnostics.Entries[EntryIndex].MessageDepth := Depth;
    ProgressDiagnostics.Entries[EntryIndex].ProviderCount := ProviderCalls;
    ProgressDiagnostics.Entries[EntryIndex].CurrentTickAtEntry := EntryTick;
    ProgressDiagnostics.Entries[EntryIndex].GraphPresent := Assigned(Graph);
    ProgressDiagnostics.Entries[EntryIndex].LookupCount := -1;
    // This existing test-fixture getter returns only its observation counter;
    // do not add any SDK value/record/member getter that could warm the graph.
    if Assigned(Graph) then
      ProgressDiagnostics.Entries[EntryIndex].LookupCount := Graph.LookupCount;
    Inc(ProgressDiagnostics.Retained);
  end else
    Inc(ProgressDiagnostics.Dropped);
  if ProgressMonitor then begin
    if ProgressExpectAcquisition and ((ProviderCalls <= ProgressProviderFloor)
      or (Graph.LookupCount = 0)) then ProgressEarly := True;
    if Terminal and (Depth <> 0) then ProgressEarly := True;
  end;
  if ProgressThrow then begin
    Inc(ProgressDiagnostics.ThrowAttempts);
    // Preserve the original diagnostic run: ALL callbacks still throw here,
    // including native/nonterminal calls. Terminal-only is NOT this experiment.
    raise Exception.Create('controlled diagnostic callback failure');
  end;
end;

function LockDouble: Integer;
begin Inc(Depth); Result := Depth; end;
function UnlockDouble: Integer;
begin Dec(Depth); Result := Depth; end;

function TAdmissionDouble.CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
begin
  Check(Depth = ExpectedMessageLockDepth, 'collector host checks actual lock depth');
  Checks := Checks + [ExpectedMessageLockDepth];
  Result := ExpectedMessageLockDepth <> DenyDepth;
  if Result then Reason := '' else Reason := 'controlled_host_busy';
end;

function ArgsForGraph: TJsonObject;
var Options: TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.S['file'] := 'memory-master.esm';
  Result.S['formId'] := IntToHex(Graph.GetTargetID, 8);
  Result.B['includeReadSetMeasurement'] := True;
  Options := Result.O['readSetMeasurementOptions'];
  for var Path in TArray<string>.Create('Position\X', 'Position\Y', 'Position\Z',
    'Rotation\X', 'Rotation\Y', 'Rotation\Z') do Options.A['dataPaths'].Add(Path);
  for var Name in BudgetNames do Options.L[Name] := 1024 * 1024;
  Options.I['maxFiles'] := 10; Options.I['maxRecordVisits'] := 10000;
  Options.I['maxCandidates'] := 1000; Options.I['maxAncestrySteps'] := 10000;
  Options.I['maxFieldVisits'] := 10000;
end;

function Wire(const Args: TJsonObject; out Succeeded: Boolean;
  const RequestID: string = ''; AddCorrelations: Boolean = False): TJsonObject;
var Request: TJsonObject; Text: string;
begin
  Request := TJsonObject.Create;
  try
    Request.S['command'] := 'records.get'; Request.O['args'].Assign(Args);
    if AddCorrelations then begin
      Request.S['requestId'] := RequestID;
      Request.O['id'].A['nested'].Add(123);
      Request.O['id'].A['nested'].Add(True);
      Request.O['id'].A['nested'].Add('quoted " slash \ newline' + #10 + #$03A9);
    end;
    Text := xeAutomationExecuteRequestText(Request.ToJSON(True), Succeeded);
    Result := TJsonObject.Parse(Text) as TJsonObject;
  finally Request.Free; end;
end;

procedure CaptureUnexpectedInvalidResponse(const Response: TJsonObject;
  const Description, ActualCode: string; Succeeded: Boolean);
var
  ID: TGUID;
  Stem, ResponseName: string;
  Bytes: TBytes;
  OriginalBytes: Integer;
  Context: TJsonObject;
begin
  // The response diagnostic is saved BEFORE the unchanged assertions below.
  // Unique task-owned files retain the failing case's real JSON instead of
  // reducing it to the final generic exception text. Diagnostic I/O failures
  // must not replace the original assertion failure.
  try
    if CreateGUID(ID) <> 0 then raise Exception.Create('Diagnostic GUID unavailable');
    Stem := 'unexpected-invalid-' + GUIDToString(ID);
    Bytes := TEncoding.UTF8.GetBytes(Response.ToJSON(True));
    OriginalBytes := Length(Bytes);
    ResponseName := Stem + '.response.json';
    if Length(Bytes) > xeAutomationReadSetEnvelopeMaxBytes then begin
      Bytes := Copy(Bytes, 0, xeAutomationReadSetEnvelopeMaxBytes);
      ResponseName := Stem + '.response.truncated.utf8';
    end;
    if FileExists(TPath.Combine(EvidenceDir, ResponseName))
      or FileExists(TPath.Combine(EvidenceDir, Stem + '.context.json')) then
      raise Exception.Create('Diagnostic identity already exists');
    TFile.WriteAllBytes(TPath.Combine(EvidenceDir, ResponseName), Bytes);
    Context := TJsonObject.Create;
    try
      Context.S['description'] := Copy(Description, 1, 512);
      Context.B['descriptionTruncated'] := Length(Description) > 512;
      Context.S['responseFile'] := ResponseName;
      Context.B['responseTruncated'] := OriginalBytes <> Length(Bytes);
      Context.I['originalResponseBytes'] := OriginalBytes;
      Context.I['capturedResponseBytes'] := Length(Bytes);
      Context.B['aSucceeded'] := Succeeded;
      Context.S['actualErrorCode'] := Copy(ActualCode, 1, 120);
      SaveText(Stem + '.context.json', Context.ToJSON(True));
    finally Context.Free; end;
  except
    on E: Exception do begin
      try
        Writeln(ErrOutput, 'DIAGNOSTIC-CAPTURE-FAILED class=', E.ClassName);
        Flush(ErrOutput);
      except
        // Even an unavailable stderr must leave the original checks in control.
      end;
    end;
  end;
end;

procedure ExpectInvalid(const Args: TJsonObject; const Description: string);
var Response, ErrorObject: TJsonObject; OK: Boolean; Before: Integer; ActualCode: string;
begin
  Before := ProviderCalls;
  Response := Wire(Args, OK);
  try
    ActualCode := '';
    if Response.Contains('error') and not Response.IsNull('error') and
      (Response.Types['error'] = jdtObject) then begin
      ErrorObject := Response.O['error'];
      if ErrorObject.Types['code'] = jdtString then ActualCode := ErrorObject.S['code'];
    end;
    if OK or (Response.Types['ok'] <> jdtBool) or Response.B['ok'] or
      (ActualCode <> xeAutomationErrorInvalidRequest) then
      CaptureUnexpectedInvalidResponse(Response, Description, ActualCode, OK);
    Check(not OK and not Response.B['ok'], Description + ' must fail');
    Check(Response.O['error'].S['code'] = xeAutomationErrorInvalidRequest, Description + ' invalid_request');
    Check(ProviderCalls = Before, Description + ' must not enter files provider');
    Check(Depth = 0, Description + ' preserves lock');
  finally Response.Free; end;
end;

procedure TestParser;
const
  ObjectShapeLabels: array[0..3] of string = ('missing', 'explicit-null', 'string', 'array');
var Args, Options, Response: TJsonObject; Parsed: TxeReadSetMeasurementOptions; OK: Boolean;
begin
  Trace('production-parser-all-types-and-ranges-before-native');
  for var Name in BudgetNames do begin
    Args := ArgsForGraph;
    try Args.O['readSetMeasurementOptions'].Remove(Name); ExpectInvalid(Args, Name + ' missing'); finally Args.Free; end;
    for var BadType := 0 to 5 do begin
      Args := ArgsForGraph;
      try
        Options := Args.O['readSetMeasurementOptions'];
        case BadType of
          0: Options.F[Name] := 1.5;
          1: Options.S[Name] := '123';
          2: Options.B[Name] := True;
          3: Options[Name] := nil;
          4: Options.L[Name] := 0;
          5: Options.L[Name] := -1;
        end;
        ExpectInvalid(Args, Name + ' invalid type/value');
      finally Args.Free; end;
    end;
    Args := ArgsForGraph;
    try
      Args.O['readSetMeasurementOptions'].U[Name] := High(UInt64);
      ExpectInvalid(Args, Name + ' unsigned overflow');
    finally Args.Free; end;
  end;
  for var I := 0 to 4 do begin
    Args := ArgsForGraph;
    try
      Args.O['readSetMeasurementOptions'].L[BudgetNames[I]] := Int64(MaxInt) + 1;
      ExpectInvalid(Args, BudgetNames[I] + ' Integer overflow');
    finally Args.Free; end;
  end;
  Args := ArgsForGraph;
  try
    for var I := 5 to 9 do Args.O['readSetMeasurementOptions'].L[BudgetNames[I]] := High(Int64);
    Parsed := xeParseReadSetMeasurement(Args);
    Check((Parsed.MaxEncodingBytes = High(Int64)) and (Parsed.Request.Budget.MaxOwnedBytes = High(Int64)),
      'full positive Int64 range is not truncated to Integer');
  finally Args.Free; end;
  for var BadShape := 0 to 3 do begin
    Args := ArgsForGraph;
    try
      case BadShape of
        0: Args.Remove('readSetMeasurementOptions');
        1: Args['readSetMeasurementOptions'] := nil;
        2: Args.S['readSetMeasurementOptions'] := 'wrong';
        3: begin Args.Remove('readSetMeasurementOptions'); Args.A['readSetMeasurementOptions'].Add(1); end;
      end;
      ExpectInvalid(Args, 'options object required BadShape=' + IntToStr(BadShape) + ' (' + ObjectShapeLabels[BadShape] + ')');
    finally Args.Free; end;
  end;
  for var InvalidFlag in TArray<string>.Create('null', '1', '"true"', '{}', '[]') do begin
    Args := TJsonObject.Parse('{"includeReadSetMeasurement":' + InvalidFlag + '}') as TJsonObject;
    try ExpectInvalid(Args, 'actual boolean flag required'); finally Args.Free; end;
  end;
  for var BadShape := 0 to 10 do begin
    Args := ArgsForGraph;
    try
      Options := Args.O['readSetMeasurementOptions'];
      case BadShape of
        0: Options.S['unknown'] := 'no';
        1: Options.A['dataPaths'].Delete(5);
        2: Options.A['dataPaths'].S[1] := 'position\x';
        3: Options.A['dataPaths'].S[0] := '\Position\X';
        4: Options.A['dataPaths'].S[0] := 'Position\\X';
        5: Options.A['dataPaths'].S[0] := '..\X';
        6: Options.A['dataPaths'].S[0] := 'Position[0]\X';
        7: Options.A['dataPaths'].S[0] := '';
        8: Options.A['dataPaths'].I[0] := 1;
        9: Options.A['sampleFormIds'].Add('123');
        10: begin Options.A['sampleFormIds'].Add('20001001'); Options.A['sampleFormIds'].Add('20001001'); end;
      end;
      ExpectInvalid(Args, 'option shape ' + IntToStr(BadShape));
    finally Args.Free; end;
  end;
  Args := ArgsForGraph;
  try
    for var I := 0 to 4 do Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Add(IntToHex(I, 8));
    ExpectInvalid(Args, 'fifth sample');
  finally Args.Free; end;
  Args := ArgsForGraph;
  try
    Args.O['readSetMeasurementOptions'].Remove('sampleFormIds');
    Args.S['formId'] := 'not-a-form'; ExpectInvalid(Args, 'authoritative locator parser');
    Args.S['formId'] := IntToHex(Graph.GetTargetID, 8); Args.S['path'] := 'DATA';
    ExpectInvalid(Args, 'root-only locator');
  finally Args.Free; end;
  Args := ArgsForGraph;
  try
    wbGameMode := gmTES5;
    Response := Wire(Args, OK);
    try Check(not OK and (Response.O['error'].S['code'] = xeAutomationErrorUnsupportedGameMode), 'only SF1 profile');
    finally Response.Free; end;
  finally wbGameMode := gmSF1; Args.Free; end;
end;

procedure TestAdmission;
var Args, Response: TJsonObject; OK: Boolean; Before: Integer; OtherOwner: TObject;
begin
  Trace('bound-host-outer0-inner1-before-provider-and-close-invalidation');
  Args := ArgsForGraph;
  try
    xeUnbindReadSetMeasurement(Owner);
    Before := ProviderCalls;
    Response := Wire(Args, OK);
    try
      Check(not OK and (Response.O['error'].S['code'] = xeAutomationErrorStateConflict), 'unbound is state_conflict');
      Check(Response.O['error'].O['details'].S['reason'] = 'host_unbound', 'explicit unbound reason');
      Check(ProviderCalls = Before, 'unbound zero provider access');
    finally Response.Free; end;
    xeBindReadSetMeasurement(Owner, Host, Provider);
    OtherOwner := TObject.Create;
    try xeUnbindReadSetMeasurement(OtherOwner); finally OtherOwner.Free; end;
    for var Denied := 0 to 1 do begin
      Probe.DenyDepth := Denied; Probe.Checks := nil;
      Before := ProviderCalls;
      Response := Wire(Args, OK);
      try
        Check(not OK and (Response.O['error'].S['code'] = xeAutomationErrorStateConflict), 'busy is state_conflict not consent');
        Check(Response.O['error'].O['details'].S['reason'] = 'controlled_host_busy', 'busy reason preserved');
        Check(ProviderCalls = Before, 'outer/inner busy zero provider calls');
        Check(Graph.LookupCount = 0, 'busy and prior invalid requests zero native lookups');
        Check(Depth = 0, 'busy unlock');
      finally Response.Free; end;
    end;
    Probe.DenyDepth := -1;
  finally Args.Free; end;
end;

procedure TestProgressBoundary;
var
  OldProgress: TwbProgressCallback;
  Args, Response: TJsonObject;
  OK: Boolean;
  ColdID: Cardinal;
  Before: Integer;
  Sample, Field: TJsonObject;
  Hex: string;
  Bits: Cardinal;
begin
  Trace('REAL-HOSTCLI-records.get-progress-only-after-validation-and-cold-acquisition');
  OldProgress := _wbProgressCallback;
  // The public cold helper still constructs native records/serialized DATA;
  // neither the HostCli nor the records.get handler is replaced in this group.
  Graph := wbCreateReadSetColdGraph(True, True, ColdID);
  Graph.ArmPinObservation;
  Probe.Checks := nil;
  try
    Args := ArgsForGraph;
    try
      Args.O['readSetMeasurementOptions'].Remove('maxFiles');
      ProgressCalls := 0; ProgressLines := nil; ProgressEarly := False;
      ResetProgressDiagnostics;
      ProgressExpectAcquisition := False; ProgressMonitor := True; ProgressThrow := True;
      ProgressProviderFloor := ProviderCalls; Before := ProviderCalls;
      _wbProgressCallback := ProgressCallbackProbe;
      Response := Wire(Args, OK);
      try
        SaveText('progress-invalid-options.json', Response.ToJSON(True));
        SaveProgressDiagnostics('progress-invalid-options.progress.json', OK);
        Check(not OK and (Response.O['error'].S['code'] = xeAutomationErrorInvalidRequest),
          'throwing progress cannot run before parser and replace typed invalid option with internal_error');
        Check(Response.O['error'].O['details'].S['invalidField'] = 'maxFiles', 'actual parser rejection retained');
        Check((ProviderCalls = Before) and (Length(Probe.Checks) = 0) and (Graph.LookupCount = 0),
          'invalid options reject before admission/provider/native lookup even with real progress callback');
        Check((ProgressCalls = 2) and (Length(ProgressLines) = 2) and not ProgressEarly,
          'both rejected measurement terminal callbacks run best-effort outside acquisition');
      finally Response.Free; end;
    finally Args.Free; end;
    Probe.Checks := nil;
    Args := ArgsForGraph;
    try
      Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Add(IntToHex(ColdID, 8));
      ProgressCalls := 0; ProgressLines := nil; ProgressEarly := False;
      ResetProgressDiagnostics;
      ProgressExpectAcquisition := True; ProgressProviderFloor := ProviderCalls;
      Response := Wire(Args, OK);
      try
        SaveText('progress-valid-cold.json', Response.ToJSON(True));
        SaveProgressDiagnostics('progress-valid-cold.progress.json', OK);
        Check(OK and Response.B['ok'], 'throwing callback cannot prevent actual cold handler completion');
        Check(not ProgressEarly, 'no callback before provider/native lookup; terminal callbacks after unlock');
        Check((Length(ProgressLines) = 2) and (ProviderCalls = ProgressProviderFloor + 1),
          'one cold acquisition then both deferred breadcrumbs');
        Check(Response.O['result'].O['readSetMeasurement'].O['counters'].I['coldRecords'] > 0,
          'real cold record was materialized before logging, not a warm-only substitute');
        Check(Response.O['result'].O['readSetMeasurement'].A['samples'].O[0].A['fields'].O[0].S['state'] = 'copied',
          'cold native DATA survived and was copied before diagnostics');
        Check(Response.O['result'].O['readSetMeasurement'].O['counters'].I['coldRecords'] = 1,
          'configured fixture attempts exactly its one cold record');
        Check(Response.O['result'].O['readSetMeasurement'].O['counters'].I['candidatesPinned'] = 16,
          'cold REFR header remains visible alongside fifteen base candidates');
        Check(Response.O['result'].O['readSetMeasurement'].O['counters'].I['uniqueReferences'] = 10,
          'cold reference adds its own tenth logical row');
        Sample := Response.O['result'].O['readSetMeasurement'].A['samples'].O[0];
        Check(Sample.B['found'] and (Sample.S['requestedFormId'] = IntToHex(ColdID, 8)),
          'the exact requested cold ID is present in owned samples');
        Check(Sample.A['fields'].Count = 6, 'cold sample retains all six selected fields');
        for var I := 0 to 5 do begin
          Field := Sample.A['fields'].O[I];
          Check((Field.S['state'] = 'copied') and (Field.I['payloadBytes'] = 4),
            'each cold sample field is copied f32 storage');
          Hex := Field.S['payloadHex'];
          Check(Length(Hex) = 8, 'each cold sample has exactly four raw bytes');
          Bits := 0;
          for var J := 0 to 3 do
            Bits := Bits or (Cardinal(StrToInt('$' + Copy(Hex, J * 2 + 1, 2))) shl (J * 8));
          Check(Bits = Cardinal($3F000000) + Cardinal(I), 'all six original ColdPayload bit patterns, not display values');
        end;
      finally Response.Free; end;
    finally Args.Free; end;
  finally
    _wbProgressCallback := OldProgress;
    ProgressMonitor := False; ProgressThrow := False;
    Graph := wbCreateReadSetTestGraph(False);
  end;
end;

procedure TestNativeOwned;
var
  Args, Response, M, Sample: TJsonObject;
  OK: Boolean;
  Options: TxeReadSetMeasurementOptions;
  Data: TxeOwnedReadSet;
  Encoding, Changed, Captured: TxeReadSetEncoding;
  ExpectedBits, ActualBits: Cardinal;
  ObserverCalls: Integer;
  Observation: TJsonObject;
begin
  Trace('production-records.get-native-owned-and-samples-after-source-release');
  Graph.ArmPinObservation;
  Probe.Checks := nil;
  Captured := Default(TxeReadSetEncoding); ObserverCalls := 0;
  Check(not Assigned(xeReadSetEncodingObserver), 'native Wire begins without a stale encoder observer');
  Args := ArgsForGraph;
  try
    Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Add(IntToHex(Graph.GetMutableID, 8));
    Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Add('DEADBEEF');
    xeReadSetEncodingObserver := procedure(const Completed: TxeReadSetEncoding)
      begin
        // Observe exactly this Wire's completed encoder result. No file I/O,
        // acquisition, clock normalization or native getter inside the observer.
        Inc(ObserverCalls);
        Captured := Completed;
        Captured.ProvisionalBytes := Copy(Completed.ProvisionalBytes);
        Captured.SemanticBytes := Copy(Completed.SemanticBytes);
      end;
    try
      Response := Wire(Args, OK, 'owned-' + #$03A9 + '"\' + #10, True);
    finally
      xeReadSetEncodingObserver := nil; // release the caller-owned closure on errors too
    end;
    try
      SaveText('native-response.json', Response.ToJSON(True));
      // These names belong ONLY to the original Wire. A later acquisition must
      // never overwrite them with different counters/timings under the same name.
      TFile.WriteAllBytes(TPath.Combine(EvidenceDir, 'native-provisional.utf8'), Captured.ProvisionalBytes);
      TFile.WriteAllBytes(TPath.Combine(EvidenceDir, 'native-semantic.utf8'), Captured.SemanticBytes);
      Observation := TJsonObject.Create;
      try
        Observation.S['scope'] := 'original Wire completed encoding, no reacquisition';
        Observation.I['observerCalls'] := ObserverCalls;
        Observation.B['observerCleared'] := not Assigned(xeReadSetEncodingObserver);
        Observation.I['provisionalBytes'] := Length(Captured.ProvisionalBytes);
        Observation.I['semanticBytes'] := Length(Captured.SemanticBytes);
        Observation.S['provisionalHash'] := Captured.ProvisionalHash;
        Observation.S['semanticHash'] := Captured.SemanticHash;
        Observation.S['independentProvisionalHash'] := HashBytes(Captured.ProvisionalBytes);
        Observation.S['independentSemanticHash'] := HashBytes(Captured.SemanticBytes);
        SaveText('native-encoding-observation.json', Observation.ToJSON(True));
      finally Observation.Free; end;
      Check(ObserverCalls = 1, 'exactly one completed encoding observed for the actual Wire');
      Check(not Assigned(xeReadSetEncodingObserver), 'Wire encoder observer cleared before further encodes');
      Check(OK and Response.B['ok'], 'real handler returns success measurement');
      Check(Response.O['result'].Count = 1, 'no legacy object/summary added');
      M := Response.O['result'].O['readSetMeasurement'];
      Check(M.S['resultMarker'] = xeReadSetMeasurementMarker, 'client marker');
      Check(M.S['profile'] = xeReadSetMeasurementProfile, 'explicit SF1 profile');
      Check(not M.Contains('rows') and not M.Contains('token'), 'no full rows/retention');
      Check(M.O['target'].S['formId'] = IntToHex(Graph.GetTargetID, 8), 'target comes from native acquisition');
      Check((Length(Probe.Checks) >= 3) and (Probe.Checks[0] = 0) and (Probe.Checks[1] = 1), 'actual collector check order');
      Check(Graph.PinObservation, 'actual all-file candidate retention before native lookup');
      Check(Depth = 0, 'scope unlocked before owned encoding');
      Check(M.A['samples'].Count = 2, 'only two caller-selected samples');
      Sample := M.A['samples'].O[0];
      Check(Sample.B['found'] and (Sample.A['fields'].Count = 6), 'requested row sample contains all six fields');
      Check(not M.A['samples'].O[1].B['found'], 'missing sample explicit and no extra lookup');
      Check(M.A['samples'].O[1].S['reason'] = 'not_in_owned_rows', 'missing reason');
      Check(HashBytes(Captured.ProvisionalBytes) = Captured.ProvisionalHash, 'same-call raw provisional SHA independently recomputes');
      Check(HashBytes(Captured.SemanticBytes) = Captured.SemanticHash, 'same-call raw semantic SHA independently recomputes');
      Check(M.O['encoding'].S['hash'] = Captured.ProvisionalHash, 'wire provisional digest matches raw saved bytes');
      Check(M.O['encoding'].L['provisionalByteCount'] = Length(Captured.ProvisionalBytes), 'wire byte count matches same raw bytes');
      Check(M.O['encoding'].S['semanticHash'] = Captured.SemanticHash, 'wire semantic digest matches same-call bytes');
      Check(M.O['encoding'].L['semanticByteCount'] = Length(Captured.SemanticBytes), 'wire semantic count matches same-call bytes');
      // Deliberately reacquire separately for semantic/lifetime checks. The
      // fixture contains ONE nil array slot, compacted by native FindFormID
      // after the first scan. Update 19->18 ONLY if that fixture is changed.
      Options := xeParseReadSetMeasurement(Args);
      Data := xeAcquireOwnedReadSetFromProvider(Provider, Options.Request, Host);
      Encoding := xeEncodeOwnedReadSet(Data, Options.MaxEncodingBytes);
      TFile.WriteAllBytes(TPath.Combine(EvidenceDir, 'native-reacquired-provisional.utf8'), Encoding.ProvisionalBytes);
      TFile.WriteAllBytes(TPath.Combine(EvidenceDir, 'native-reacquired-semantic.utf8'), Encoding.SemanticBytes);
      Observation := TJsonObject.Create;
      try
        Observation.S['scope'] := 'separate reacquisition with its own unmodified counters/timings';
        Observation.I['wireRecordVisits'] := M.O['counters'].I['recordVisits'];
        Observation.I['wirePrepassVisits'] := M.O['counters'].I['prepassVisits'];
        Observation.I['reacquiredRecordVisits'] := Data.RecordVisits;
        Observation.I['reacquiredPrepassVisits'] := Data.PrepassVisits;
        Observation.L['reacquiredPrepassMilliseconds'] := Data.PrepassMilliseconds;
        Observation.L['reacquiredPinMilliseconds'] := Data.PinMilliseconds;
        Observation.L['reacquiredResolveMilliseconds'] := Data.ResolveMilliseconds;
        Observation.I['provisionalBytes'] := Length(Encoding.ProvisionalBytes);
        Observation.S['provisionalHash'] := Encoding.ProvisionalHash;
        Observation.I['semanticBytes'] := Length(Encoding.SemanticBytes);
        Observation.S['semanticHash'] := Encoding.SemanticHash;
        SaveText('native-reacquired-encoding.json', Observation.ToJSON(True));
      finally Observation.Free; end;
      Check(HashBytes(Encoding.ProvisionalBytes) = Encoding.ProvisionalHash, 'raw provisional SHA recomputes');
      Check(HashBytes(Encoding.SemanticBytes) = Encoding.SemanticHash, 'raw semantic SHA recomputes');
      Check(M.O['encoding'].S['semanticHash'] = Encoding.SemanticHash, 'wire hash covers same owned semantics');
      Check((M.O['counters'].I['recordVisits'] = 19) and (M.O['counters'].I['prepassVisits'] = 19),
        'actual first Wire counts the fixture nil slot in both scans');
      Check((Data.RecordVisits = 18) and (Data.PrepassVisits = 18),
        'actual reacquisition sees the native-compacted eighteen positions');
      Check(Encoding.ProvisionalHash <> Captured.ProvisionalHash, 'different actual metric DTOs are not normalized into the same provisional proof');
      Check(ObserverCalls = 1, 'reacquisition encoder does not invoke the Wire-only observer');
      Check(M.O['counters'].I['candidatesPinned'] = Data.CandidatesPinned, 'wire exposes original counter');
      Check(M.O['accounting'].L['plannedPinBytes'] = Data.PlannedPinBytes, 'planned bytes not heap');
      ExpectedBits := 0;
      for var Row in Data.Rows do if Row.FullID = Graph.GetMutableID then
        Move(Row.Fields[0].Payload[0], ExpectedBits, 4);
      Graph.ChangeOwnedPayload($41200000);
      Changed := xeEncodeOwnedReadSet(Data, Options.MaxEncodingBytes);
      Check(Changed.ProvisionalHash = Encoding.ProvisionalHash, 'owned bytes survive native source mutation');
      ActualBits := StrToInt64('$' + Copy(Sample.A['fields'].O[0].S['payloadHex'], 1, 2));
      Check(ActualBits = (ExpectedBits and $FF), 'sample is original little-endian byte, not display float');
      Graph := nil;
      Changed := xeEncodeOwnedReadSet(Data, Options.MaxEncodingBytes);
      Check(Changed.ProvisionalHash = Encoding.ProvisionalHash, 'owned DTO re-encodes after ALL source graph buffers are released');
      Check(HashBytes(Captured.ProvisionalBytes) = Captured.ProvisionalHash, 'same-call captured encoding also survives all source release');
      Graph := wbCreateReadSetTestGraph(False);
    finally Response.Free; end;
  finally Args.Free; end;
  Args := ArgsForGraph;
  try
    Args.O['readSetMeasurementOptions'].L['maxEncodingBytes'] := 1;
    Response := Wire(Args, OK);
    try
      Check(not OK and (Response.O['error'].S['code'] = xeAutomationErrorReadSetMeasurementBudgetExceeded),
        'production handler enforces encoding budget');
      Check(Response.O['error'].O['details'].S['reason'] = 'encoding_budget', 'not response envelope budget');
      Check(Depth = 0, 'encoding failure after collector unlock');
    finally Response.Free; end;
  finally Args.Free; end;
  Args := ArgsForGraph;
  try
    Response := Wire(Args, OK);
    try Check(OK and (Response.O['result'].O['readSetMeasurement'].S['sampleStatus'] = 'not_requested'), 'no samples means explicit not_requested');
    finally Response.Free; end;
  finally Args.Free; end;
end;

procedure RegisterNativeModules;
var Files: TArray<IwbFile>;
begin
  // Controlled registry SETUP, not a native resolver clone. With wbDataPath=''
  // wbLoadModules creates no filesystem inventory and returns before profiles.
  Check(wbDataPath = '', 'no real Data path');
  wbLoadModules;
  Files := Graph.GetFiles;
  SetLength(Modules, Length(Files));
  for var I := 0 to High(Files) do begin
    Modules[I] := TwbModuleInfo.AddNewModule(Files[I].FileName, False);
    Modules[I].miFile := Files[I] as TObject;
    Modules[I].miFileID := Files[I].LoadOrderFileID;
    Modules[I].miLoadOrder := Files[I].LoadOrder;
  end;
end;

procedure TestLegacy;
var Args, A, B, C: TJsonObject; OK: Boolean;
begin
  Trace('actual-legacy-omitted-false-and-parents-ignore-options');
  RegisterNativeModules;
  Args := TJsonObject.Create;
  try
    Args.S['file'] := 'memory-master.esm'; Args.S['formId'] := IntToHex(Graph.GetTargetID, 8);
    A := Wire(Args, OK);
    try
      Check(OK and A.O['result'].Contains('object'), 'omitted actual old success shape');
      Args.B['includeReadSetMeasurement'] := False;
      Args.S['readSetMeasurementOptions'] := 'not even an object';
      B := Wire(Args, OK);
      try Check(OK and (A.ToJSON(True) = B.ToJSON(True)), 'false ignores malformed options byte-for-byte');
      finally B.Free; end;
      Args.Remove('includeReadSetMeasurement'); Args.B['includeParents'] := True;
      B := Wire(Args, OK);
      try
        Args.B['includeReadSetMeasurement'] := False;
        C := Wire(Args, OK);
        try Check(OK and (B.ToJSON(True) = C.ToJSON(True)), 'parents old response unchanged');
        finally C.Free; end;
      finally B.Free; end;
    finally A.Free; end;
  finally Args.Free; end;
  for var ModuleRef in Modules do ModuleRef.miFile := nil;
  Modules := nil;
end;

procedure TestEncoding;
var Data, Different: TxeOwnedReadSet; A, B: TxeReadSetEncoding; Rejected: Boolean;
begin
  // This exact-budget/framing group must not participate in a Wire observer.
  xeReadSetEncodingObserver := nil;
  Trace('production-provisional-framing-full-dto-and-semantic-separation');
  // Synthetic OWNED value cases are separate from native graph tests. They test
  // framing, embedded delimiters, NUL and Unicode, never pretend to be SDK data.
  Data := Default(TxeOwnedReadSet);
  Data.Target.FileName := 'file:' + #0 + #$03A9 + ',;"\'; Data.StopReason := 'ab';
  Data.NativeExceptionClass := 'c'; Data.Complete := True;
  SetLength(Data.Rows, 2);
  Data.Rows[0].Outcome := 'member'; Data.Rows[0].FullID := $FE007001;
  Data.Rows[0].Winner.FileName := 'source-' + #$4E2D;
  Data.Rows[0].Fields[0].Path := 'Position\X'; Data.Rows[0].Fields[0].State := 'copied';
  Data.Rows[0].Fields[0].Payload := TBytes.Create($00, $00, $00, $80);
  Data.Rows[1].Outcome := 'unresolved'; Data.Rows[1].MaterializationReason := 'missing_required';
  Data.Rows[1].MissingMembers := TArray<string>.Create('NAME', 'DATA');
  Data.Rows[1].IgnoredMembers := TArray<string>.Create('XXXX');
  SetLength(Data.Rows[1].Sources, 1);
  Data.Rows[1].Sources[0].Identity.FileName := 'tail';
  A := xeEncodeOwnedReadSet(Data, 65536);
  Check(HashBytes(A.ProvisionalBytes) = A.ProvisionalHash, 'provisional hash exact bytes including NUL');
  TFile.WriteAllBytes(TPath.Combine(EvidenceDir, 'framing-provisional.utf8'), A.ProvisionalBytes);
  TFile.WriteAllBytes(TPath.Combine(EvidenceDir, 'framing-semantic.utf8'), A.SemanticBytes);
  Different := Data; Different.StopReason := 'a'; Different.NativeExceptionClass := 'bc';
  B := xeEncodeOwnedReadSet(Different, 65536);
  Check(B.SemanticHash <> A.SemanticHash, 'length framing prevents concatenation collision');
  for var CaseIndex := 0 to 11 do begin
    // Deep copy only the modified managed arrays to keep the baseline immutable.
    Different := Data; Different.Rows := Copy(Data.Rows);
    case CaseIndex of
      0: Different.Target.FullID := 1;
      1: Different.Rows[1].Outcome := 'moved-out';
      2: Different.Rows[1].MaterializationReason := 'different';
      3: Different.Rows[1].MissingMembers := TArray<string>.Create('NAME');
      4: Different.Rows[1].IgnoredMembers := TArray<string>.Create('YYYY');
      5: begin Different.Rows[1].Sources := Copy(Data.Rows[1].Sources); Different.Rows[1].Sources[0].Identity.FileName := 'other'; end;
      6: Different.Rows[0].Fields[0].Payload := TBytes.Create($00, $00, $00, $00);
      7: Different.Rows[0].Fields[1].State := 'missing';
      8: Different.Rows[0].Fields[2].Reason := 'unsupported';
      9: Different.Rows[0].Winner.Injected := True;
      10: Different.Rows[0].WinnerCellResolved := True;
      11: Different.DiscoveryComplete := True;
    end;
    B := xeEncodeOwnedReadSet(Different, 65536);
    Check(B.SemanticHash <> A.SemanticHash, 'complete semantic coverage case ' + IntToStr(CaseIndex));
  end;
  Different := Data; Inc(Different.PinMilliseconds); Inc(Different.FilesConsidered);
  Inc(Different.OwnedBytes); Inc(Different.PrepassVisits); Inc(Different.ColdPlannedBytes);
  B := xeEncodeOwnedReadSet(Different, 65536);
  Check((B.SemanticHash = A.SemanticHash) and (B.ProvisionalHash <> A.ProvisionalHash),
    'timing/counter/accounting excluded only from semantic hash');
  B := xeEncodeOwnedReadSet(Data, Length(A.ProvisionalBytes));
  Check(B.ProvisionalHash = A.ProvisionalHash, 'exact encoding budget accepted');
  Rejected := False;
  try B := xeEncodeOwnedReadSet(Data, Length(A.ProvisionalBytes) - 1);
  except on E: ExeAutomationError do begin
    Check(E.Code = xeAutomationErrorReadSetMeasurementBudgetExceeded, 'encoding budget stable code');
    Check(E.Details.S['reason'] = 'encoding_budget', 'encoding budget reason'); Rejected := True;
  end; end;
  Check(Rejected, 'one-byte-under encoding budget rejected');
end;

function EnvelopeRegistryDouble(const Args: TJsonObject): TJsonObject;
begin
  Inc(EnvelopeDoubleCalls);
  if Args.B['errorCase'] then
    raise xeAutomationInvalidTarget('controlled-error-' + StringOfChar('x', Args.I['padding']));
  Result := TJsonObject.Create;
  Result.S['controlledRegistryDouble'] := #$03A9 + '"\' + #10;
  Result.S['padding'] := StringOfChar('x', Args.I['padding']);
end;

function EnvelopeRequest(Measurement, ErrorCase: Boolean; Padding: Integer): TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.S['command'] := 'records.get';
  Result.O['args'].B['includeReadSetMeasurement'] := Measurement;
  Result.O['args'].B['errorCase'] := ErrorCase;
  Result.O['args'].I['padding'] := Padding;
  Result.O['requestId'].S['unicode'] := #$4E2D + '"\' + #13#10;
  Result.A['id'].Add(42); Result.A['id'].Add(False); Result.A['id'].Add('x');
end;

procedure CheckCorrelation(const Request, Response: TJsonObject);
begin
  Check(Response.Types['requestId'] = jdtObject, 'requestId original object type');
  Check(Response.Types['id'] = jdtArray, 'id original array type');
  Check(Request.O['requestId'].ToJSON(True) = Response.O['requestId'].ToJSON(True), 'requestId original nested value');
  Check(Request.A['id'].ToJSON(True) = Response.A['id'].ToJSON(True), 'id original nested value');
end;

procedure PutTypedCorrelation(const Request: TJsonObject; const Name: string; Kind: Integer);
begin
  Request.Remove(Name);
  case Kind of
    0: Request[Name] := nil;
    1: Request.O[Name].S['payload'] := 'correlation-body-must-not-be-logged';
    2: Request.A[Name].Add('correlation-body-must-not-be-logged');
    3: Request.S[Name] := #$03A9 + '"\' + #10 + ' scalar';
    4: Request.L[Name] := High(Int64);
    5: Request.B[Name] := False;
  end;
end;

procedure CheckExactCorrelationValue(const Request, Response: TJsonObject; const Name: string);
var Expected, Actual: TJsonObject;
begin
  Check(Request.Contains(Name) = Response.Contains(Name), 'correlation key presence including null: ' + Name);
  if not Request.Contains(Name) then Exit;
  Check(Request.Types[Name] = Response.Types[Name], 'correlation original JSON type: ' + Name);
  Expected := TJsonObject.Create; Actual := TJsonObject.Create;
  try
    Expected.Values[Name] := Request.Values[Name]; Actual.Values[Name] := Response.Values[Name];
    Check(Expected.ToJSON(True) = Actual.ToJSON(True), 'exact correlation JSON including compound/null: ' + Name);
  finally Actual.Free; Expected.Free; end;
end;

procedure WriteCorrelationMetadata(const Dest, Source: TJsonObject);
var Item: TJsonObject;
begin
  // Metadata carries type/presence and a pointer to the EXACT saved JSON value,
  // not another multi-megabyte copy of a huge correlation in the sidecar.
  for var Name in TArray<string>.Create('requestId', 'id') do begin
    Item := Dest.O[Name];
    Item.B['present'] := Assigned(Source) and Source.Contains(Name);
    Item.S['jsonPointer'] := '/' + Name;
    if not Assigned(Source) or not Source.Contains(Name) then Continue;
    Item.I['jdoTypeOrdinal'] := Ord(Source.Types[Name]);
    Item.B['isNull'] := Source.IsNull(Name);
    if Source.IsNull(Name) then Item.S['jsonKind'] := 'null'
    else case Source.Types[Name] of
      jdtObject: Item.S['jsonKind'] := 'object';
      jdtArray: Item.S['jsonKind'] := 'array';
      jdtString: Item.S['jsonKind'] := 'string';
      jdtInt, jdtLong, jdtULong: Item.S['jsonKind'] := 'integer';
      jdtFloat: Item.S['jsonKind'] := 'number';
      jdtBool: Item.S['jsonKind'] := 'boolean';
    else Item.S['jsonKind'] := 'other';
    end;
  end;
end;

procedure EnvelopeEvidenceProgress(const Status: string);
var Terminal: Boolean; Index: Integer;
begin
  // Test-owned observer only. Bound memory, never write inside the callback,
  // then forward to the original probe unchanged (including its exceptions).
  Terminal := Status.StartsWith('Automation request:') or Status.StartsWith('Automation result:');
  Inc(EnvelopeCallDiagnostics.Total);
  if Terminal then Inc(EnvelopeCallDiagnostics.Terminal)
  else Inc(EnvelopeCallDiagnostics.Nonterminal);
  Index := EnvelopeCallDiagnostics.Retained;
  if Index < MaxProgressObservations then begin
    EnvelopeCallDiagnostics.Entries[Index].Status := Copy(Status, 1, MaxProgressStatusChars);
    EnvelopeCallDiagnostics.Entries[Index].OriginalStatusLength := Length(Status);
    EnvelopeCallDiagnostics.Entries[Index].Terminal := Terminal;
    EnvelopeCallDiagnostics.Entries[Index].ThrowEnabled := ProgressThrow;
    Inc(EnvelopeCallDiagnostics.Retained);
  end else Inc(EnvelopeCallDiagnostics.Dropped);
  if Assigned(EnvelopeForwardProgress) then
    try
      EnvelopeForwardProgress(Status);
    except
      Inc(EnvelopeCallDiagnostics.ThrowAttempts);
      raise; // preserve exactly what the existing caller/progress test receives
    end;
end;

function RecordedEnvelopeCall(const Request: TJsonObject; out Succeeded: Boolean;
  const LabelText: string): string;
var
  RequestText, Stem, RequestName, ResponseName: string;
  RequestBytes, ResponseBytes: TBytes;
  Before, After, ProbeBefore, ProbeAfter: Integer;
  ThrowBefore: Boolean;
  PreviousProgress: TwbProgressCallback;
  Metadata, Item: TJsonObject;
  Parsed: TJsonBaseObject;
begin
  RequestText := Request.ToJSON(True); // this exact text is passed to production
  Inc(EnvelopeCallIndex);
  Stem := 'envelope-call-' + IntToStr(EnvelopeCallIndex);
  RequestName := Stem + '.request.json'; ResponseName := Stem + '.response.json';
  if FileExists(TPath.Combine(EvidenceDir, RequestName))
    or FileExists(TPath.Combine(EvidenceDir, ResponseName))
    or FileExists(TPath.Combine(EvidenceDir, Stem + '.metadata.json')) then
    raise Exception.Create('Envelope call evidence already exists');
  EnvelopeCallDiagnostics := Default(TProgressDiagnostics);
  PreviousProgress := _wbProgressCallback;
  EnvelopeForwardProgress := PreviousProgress;
  Before := EnvelopeDoubleCalls; ProbeBefore := ProgressCalls; ThrowBefore := ProgressThrow;
  _wbProgressCallback := EnvelopeEvidenceProgress;
  try
    Result := xeAutomationExecuteRequestText(RequestText, Succeeded);
    After := EnvelopeDoubleCalls; ProbeAfter := ProgressCalls;
  finally
    _wbProgressCallback := PreviousProgress;
    EnvelopeForwardProgress := nil;
  end;
  // Save returned bytes BEFORE the caller parses/asserts. Legacy responses are
  // deliberately unsliced, including >4MiB; no production sink/telemetry is added.
  RequestBytes := TEncoding.UTF8.GetBytes(RequestText);
  ResponseBytes := TEncoding.UTF8.GetBytes(Result);
  TFile.WriteAllBytes(TPath.Combine(EvidenceDir, RequestName), RequestBytes);
  TFile.WriteAllBytes(TPath.Combine(EvidenceDir, ResponseName), ResponseBytes);
  Metadata := TJsonObject.Create; Parsed := nil;
  try
    Metadata.I['callIndex'] := EnvelopeCallIndex;
    Metadata.S['case'] := Copy(CurrentCase, 1, MaxProgressStatusChars);
    Metadata.S['label'] := Copy(LabelText, 1, MaxProgressStatusChars);
    Metadata.S['requestFile'] := RequestName; Metadata.S['responseFile'] := ResponseName;
    Metadata.B['callerOK'] := Succeeded;
    Metadata.I['handlerBefore'] := Before; Metadata.I['handlerAfter'] := After;
    Metadata.I['handlerDelta'] := After - Before;
    Metadata.I['probeCallsBefore'] := ProbeBefore; Metadata.I['probeCallsAfter'] := ProbeAfter;
    Metadata.B['probeThrowBefore'] := ThrowBefore; Metadata.B['probeThrowAfter'] := ProgressThrow;
    Metadata.B['forwardedExistingCallback'] := Assigned(PreviousProgress);
    Metadata.I['requestUtf8Bytes'] := Length(RequestBytes);
    Metadata.I['responseUtf8Bytes'] := Length(ResponseBytes);
    Metadata.S['requestSha256'] := HashBytes(RequestBytes);
    Metadata.S['responseSha256'] := HashBytes(ResponseBytes);
    Metadata.B['rawFilesTruncated'] := False;
    Metadata.S['byteRepresentation'] := 'exact executed/returned HostCli text encoded as UTF8 without BOM';
    WriteCorrelationMetadata(Metadata.O['requestCorrelations'], Request);
    try
      Parsed := TJsonBaseObject.Parse(Result);
      if Parsed is TJsonObject then begin
        Metadata.B['responseJsonObject'] := True;
        WriteCorrelationMetadata(Metadata.O['responseCorrelations'], TJsonObject(Parsed));
      end else Metadata.B['responseJsonObject'] := False;
    except
      on E: Exception do Metadata.S['responseParseErrorClass'] := E.ClassName;
    end;
    Metadata.O['callbacks'].L['total'] := EnvelopeCallDiagnostics.Total;
    Metadata.O['callbacks'].L['terminal'] := EnvelopeCallDiagnostics.Terminal;
    Metadata.O['callbacks'].L['nonterminal'] := EnvelopeCallDiagnostics.Nonterminal;
    Metadata.O['callbacks'].L['forwardedExceptions'] := EnvelopeCallDiagnostics.ThrowAttempts;
    Metadata.O['callbacks'].L['dropped'] := EnvelopeCallDiagnostics.Dropped;
    Metadata.O['callbacks'].I['retained'] := EnvelopeCallDiagnostics.Retained;
    Metadata.O['callbacks'].I['maxEntries'] := MaxProgressObservations;
    Metadata.O['callbacks'].I['maxStatusChars'] := MaxProgressStatusChars;
    Metadata.O['callbacks'].A['entries'];
    for var I := 0 to EnvelopeCallDiagnostics.Retained - 1 do begin
      Item := Metadata.O['callbacks'].A['entries'].AddObject;
      Item.S['status'] := EnvelopeCallDiagnostics.Entries[I].Status;
      Item.I['originalStatusLength'] := EnvelopeCallDiagnostics.Entries[I].OriginalStatusLength;
      Item.B['truncated'] := EnvelopeCallDiagnostics.Entries[I].OriginalStatusLength > MaxProgressStatusChars;
      Item.B['terminal'] := EnvelopeCallDiagnostics.Entries[I].Terminal;
      Item.B['probeThrowFlag'] := EnvelopeCallDiagnostics.Entries[I].ThrowEnabled;
    end;
    SaveText(Stem + '.metadata.json', Metadata.ToJSON(True));
  finally Parsed.Free; Metadata.Free; end;
end;

procedure TestTypedCorrelationLogging;
var
  OldProgress: TwbProgressCallback;
  Request, Response: TJsonObject;
  Text, Name: string;
  OK: Boolean;
  Before: Integer;
begin
  Trace('HOSTCLI-typed-null-id-only-object-array-and-best-effort-logging');
  OldProgress := _wbProgressCallback;
  _wbProgressCallback := ProgressCallbackProbe;
  ProgressMonitor := False;
  try
    // Each key is also tested ALONE: requestId presence must not mask id-only
    // object/array/null casts. Existing exact dual-correlation tests stay intact.
    for var KeyIndex := 0 to 1 do begin
      if KeyIndex = 0 then Name := 'id' else Name := 'requestId';
      for var Kind := 0 to 5 do
        for var ErrorCase := False to True do begin
          Request := EnvelopeRequest(True, ErrorCase, 0);
          try
            Request.Remove('id'); Request.Remove('requestId'); PutTypedCorrelation(Request, Name, Kind);
            ProgressCalls := 0; ProgressLines := nil; ProgressThrow := False;
            ResetProgressDiagnostics;
            Before := EnvelopeDoubleCalls;
            Text := RecordedEnvelopeCall(Request, OK, 'typed-normal-' + Name + '-' + IntToStr(Kind) + '-' + IntToStr(Ord(ErrorCase)));
            Response := TJsonObject.Parse(Text) as TJsonObject;
            try
              Check((EnvelopeDoubleCalls = Before + 1) and (OK = not ErrorCase), 'typed correlation reaches handler exactly once');
              Check(Response.B['ok'] = not ErrorCase, 'typed correlation keeps success/error envelope');
              if ErrorCase then Check(Response.O['error'].S['code'] = xeAutomationErrorInvalidTarget, 'typed error not replaced by logging cast');
              CheckExactCorrelationValue(Request, Response, 'id');
              CheckExactCorrelationValue(Request, Response, 'requestId');
              Check((ProgressCalls = 2) and (Length(ProgressLines) = 2), 'two bounded terminal log callbacks');
              Check(ProgressDiagnostics.MaxTerminalStatusLength < 1024, 'original untruncated terminal lines remain bounded');
              Check(not ProgressDiagnostics.CompoundBodyLogged, 'original untruncated lines do not log compound correlation payload');
              for var Line in ProgressLines do begin
                Check(Length(Line) < 1024, 'log line bounded independently of correlation body');
                Check(Pos('correlation-body-must-not-be-logged', Line) = 0, 'compound correlation only logs its type');
                if Kind = 0 then Check(Pos('[null]', Line) > 0, 'null summary');
                if Kind = 1 then Check(Pos('[object]', Line) > 0, 'object summary');
                if Kind = 2 then Check(Pos('[array]', Line) > 0, 'array summary');
              end;
            finally Response.Free; end;
            // Repeat against callbacks that THROW, checking parsed wire output,
            // not assertions inside the callback that production would swallow.
            ProgressThrow := True;
            Text := RecordedEnvelopeCall(Request, OK, 'typed-throwing-' + Name + '-' + IntToStr(Kind) + '-' + IntToStr(Ord(ErrorCase)));
            Response := TJsonObject.Parse(Text) as TJsonObject;
            try
              Check(OK = not ErrorCase, 'diagnostic failure does not change handler success');
              if ErrorCase then Check(Response.O['error'].S['code'] = xeAutomationErrorInvalidTarget, 'diagnostic exception cannot recurse out of typed error');
              CheckExactCorrelationValue(Request, Response, Name);
            finally Response.Free; end;
            SaveText('typed-correlation-' + Name + '-' + IntToStr(Kind) + '-' + IntToStr(Ord(ErrorCase)) + '.json', Text);
          finally Request.Free; end;
        end;
    end;
    for var Kind := 0 to 2 do begin
      Request := EnvelopeRequest(True, False, 0);
      try
        Request.Remove('requestId'); Request.Remove('id'); PutTypedCorrelation(Request, 'id', Kind);
        // A lone null cannot itself exceed any byte budget. Keep id:null and
        // overflow its companion; object/array cases overflow the id-only body.
        case Kind of
          0: Request.S['requestId'] := StringOfChar('x', xeAutomationReadSetEnvelopeMaxBytes);
          1: Request.O['id'].S['large'] := StringOfChar('x', xeAutomationReadSetEnvelopeMaxBytes);
          2: Request.A['id'].Add(StringOfChar('x', xeAutomationReadSetEnvelopeMaxBytes));
        end;
        Before := EnvelopeDoubleCalls; ProgressThrow := True; ProgressCalls := 0; ProgressLines := nil;
        ResetProgressDiagnostics;
        Text := RecordedEnvelopeCall(Request, OK, 'typed-preflight-' + IntToStr(Kind));
        Response := TJsonObject.Parse(Text) as TJsonObject;
        try
          Check(not OK and (EnvelopeDoubleCalls = Before), 'typed oversized correlation zero handler calls');
          Check(Response.O['error'].S['code'] = xeAutomationErrorInvalidRequest, 'parseable refusal despite throwing logger');
          Check(Response.O['error'].O['details'].S['reason'] = 'correlation_envelope_budget', 'typed correlation preflight refusal');
          Check(not Response.O['error'].O['details'].B['correlationEchoed'], 'explicit no echo');
          Check(not Response.Contains('requestId') and not Response.Contains('id'), 'no lossy echo in refusal');
          Check((ProgressCalls = 2) and (Length(ProgressLines) = 2), 'refusal also logs best-effort');
          Check(ProgressDiagnostics.MaxTerminalStatusLength < 1024, 'original huge-correlation terminal lines remain bounded');
          for var Line in ProgressLines do Check(Length(Line) < 1024, 'huge string correlation logging bounded');
          SaveText('typed-preflight-' + IntToStr(Kind) + '.json', Text);
        finally Response.Free; end;
      finally Request.Free; end;
    end;
  finally _wbProgressCallback := OldProgress; ProgressThrow := False; end;
end;

procedure TestEnvelopeDouble;
var
  Request, Response: TJsonObject;
  Text, BaseText: string;
  OK: Boolean;
  BaseSize, Wanted, Before: Integer;
begin
  Trace('HOSTCLI-ONLY-controlled-registry-double-exact-success-error-boundaries');
  xeAutomationRegisterCommand('records.get', EnvelopeRegistryDouble);
  TestTypedCorrelationLogging;
  for var ErrorCase := False to True do begin
    Request := EnvelopeRequest(True, ErrorCase, 0);
    try
      BaseText := RecordedEnvelopeCall(Request, OK, 'boundary-baseline-' + IntToStr(Ord(ErrorCase)));
      BaseSize := ByteCount(BaseText);
      for var Delta := -1 to 1 do begin
        Wanted := xeAutomationReadSetEnvelopeMaxBytes + Delta;
        Request.O['args'].I['padding'] := Wanted - BaseSize;
        Text := RecordedEnvelopeCall(Request, OK, 'boundary-' + IntToStr(Ord(ErrorCase)) + '-' + IntToStr(Delta));
        Response := TJsonObject.Parse(Text) as TJsonObject;
        try
          CheckCorrelation(Request, Response);
          if Delta <= 0 then begin
            Check(ByteCount(Text) = Wanted, 'exact complete UTF8 envelope size');
            Check(OK = not ErrorCase, 'success/error status at/below bound');
            Check(Response.B['ok'] = not ErrorCase, 'ok field at/below bound');
          end else begin
            Check(not OK and not Response.B['ok'], 'overflow always fails including success handler');
            Check(Response.O['error'].S['code'] = xeAutomationErrorReadSetMeasurementBudgetExceeded, 'overflow code');
            Check(Response.O['error'].O['details'].S['reason'] = 'response_envelope_budget', 'overflow reason');
            Check(Response.O['error'].O['details'].L['observedBytes'] = Wanted, 'observed counts COMPLETE bytes');
            Check(Response.O['error'].O['details'].L['limitBytes'] = xeAutomationReadSetEnvelopeMaxBytes, 'limit exact');
            Check(ByteCount(Text) <= xeAutomationReadSetEnvelopeMaxBytes, 'replacement itself fits');
          end;
          SaveText('envelope-' + IntToStr(Ord(ErrorCase)) + '-' + IntToStr(Delta + 1) + '.json', Text);
        finally Response.Free; end;
      end;
    finally Request.Free; end;
  end;
  Trace('oversized-two-correlations-refused-before-handler');
  Request := EnvelopeRequest(True, False, 0);
  try
    Request.S['requestId'] := StringOfChar('x', xeAutomationReadSetEnvelopeMaxBytes div 2);
    Request.S['id'] := StringOfChar('y', xeAutomationReadSetEnvelopeMaxBytes div 2);
    Before := EnvelopeDoubleCalls;
    Text := RecordedEnvelopeCall(Request, OK, 'oversized-two-correlations');
    Response := TJsonObject.Parse(Text) as TJsonObject;
    try
      Check(not OK and (EnvelopeDoubleCalls = Before), 'handler zero calls on correlation rejection');
      Check(Response.O['error'].S['code'] = xeAutomationErrorInvalidRequest, 'uncorrelated invalid_request');
      Check(Response.O['error'].O['details'].S['reason'] = 'correlation_envelope_budget', 'explicit correlation reason');
      Check(not Response.O['error'].O['details'].B['correlationEchoed'], 'correlationEchoed false');
      Check(not Response.Contains('id') and not Response.Contains('requestId'), 'no truncated/silently substituted correlations');
      SaveText('correlation-refusal.json', Text);
    finally Response.Free; end;
  finally Request.Free; end;
  Trace('legacy-3.5MiB-and-over4MiB-not-subjected-to-feature-budget');
  for var Size in TArray<Integer>.Create(7 * 1024 * 1024 div 2, xeAutomationReadSetEnvelopeMaxBytes + 17) do begin
    Request := EnvelopeRequest(False, False, Size);
    try
      Text := RecordedEnvelopeCall(Request, OK, 'legacy-false-' + IntToStr(Size));
      Response := TJsonObject.Parse(Text) as TJsonObject;
      try
        Check(OK and Response.B['ok'], 'false legacy big response not capped');
        Check(Length(Response.O['result'].S['padding']) = Size, 'no truncation');
      finally Response.Free; end;
      Request.O['args'].Remove('includeReadSetMeasurement');
      BaseText := RecordedEnvelopeCall(Request, OK, 'legacy-omitted-' + IntToStr(Size));
      Check(OK and (BaseText = Text), 'omitted legacy same bytes');
    finally Request.Free; end;
  end;
end;

procedure PrepareEvidence;
var Parent, Normal, RepositoryRoot: string; ID: TGUID;
begin
  // No default directory and no POSIX-on-Windows root paths. Supervisor supplies
  // an EXISTING task-owned artifact parent; this test owns a fresh child only.
  Parent := ParamStr(1);
  if not TPath.IsPathRooted(Parent) or (Length(ExtractFileDrive(Parent)) <> 2) then
    raise Exception.Create('Pass an absolute existing workspace readset-measurement artifact directory');
  Parent := ExcludeTrailingPathDelimiter(TPath.GetFullPath(Parent));
  Normal := StringReplace(LowerCase(Parent), '\', '/', [rfReplaceAll]);
  if (Pos('/.opencode/artifacts/readset-measurement', Normal) = 0) or
    not Normal.EndsWith('/readset-measurement') or not DirectoryExists(Parent) then
    raise Exception.Create('Evidence parent must be an existing workspace .opencode/artifacts/readset-measurement directory');
  RepositoryRoot := TPath.GetFullPath(TPath.Combine(Parent, '..\..\..'));
  if (ExcludeTrailingPathDelimiter(RepositoryRoot) = ExcludeTrailingPathDelimiter(TPath.GetPathRoot(RepositoryRoot)))
    or not FileExists(TPath.Combine(RepositoryRoot, 'xEdit.dpr'))
    or not FileExists(TPath.Combine(RepositoryRoot, 'Tests\Automation\ReadSetMeasurementTests.dpr')) then
    raise Exception.Create('Refusing evidence parent outside the owning xEdit source workspace');
  CreateGUID(ID);
  EvidenceDir := TPath.Combine(Parent, 'console-proof-' + GUIDToString(ID));
  if DirectoryExists(EvidenceDir) then raise Exception.Create('Evidence child already exists');
  TDirectory.CreateDirectory(EvidenceDir);
end;

procedure TestCapabilities;
var Cap: TJsonObject;
begin
  Trace('production-capability-writer-not-full-system-registry');
  Cap := TJsonObject.Create;
  try
    xeWriteReadSetMeasurementCapabilities(Cap);
    Check((Cap.S['profile'] = xeReadSetMeasurementProfile) and
      (Cap.S['resultMarker'] = xeReadSetMeasurementMarker), 'matching cap/result identity');
    Check((Cap.I['maxSamples'] = 4) and (Cap.A['budgets'].Count = 10), 'sample/budget policy');
    Check(Cap.L['responseEnvelopeMaxUtf8Bytes'] = xeAutomationReadSetEnvelopeMaxBytes, 'shared response policy');
    SaveText('capability-writer.json', Cap.ToJSON(True));
  finally Cap.Free; end;
end;

procedure RunReadSetMeasurementTests;
var
  OldLock, OldUnlock: TIntegerFunction;
  ColdID: Cardinal;
  Args, Response: TJsonObject;
  OK: Boolean;
  OldSize, AppliedSize: Integer;
  OldHeader: IwbValueDef;
  NativeCleanupRan: Boolean;
begin
  PrepareEvidence;
  if ParamStr(2) = '--envelope-double' then begin TestEnvelopeDouble; Exit; end;
  if ParamStr(2) <> '' then raise Exception.Create('Unknown measurement test mode');
  // Mirror the accepted cold runner's owned size/initializer context. A zero
  // size lets fixture payload overwrite its physical REFR header. This is not
  // a collector/progress fix, and envelope-double exits BEFORE this context.
  OldSize := wbSizeOfMainRecordStruct; OldHeader := wbMainRecordHeader;
  AppliedSize := wbReadSetTestHeaderSize; NativeCleanupRan := False;
  try
    wbSizeOfMainRecordStruct := AppliedSize;
    wbMainRecordHeader := wbInterface.wbStruct('Record Header', []);
    SaveNativeContext('native-context.json', OldSize, AppliedSize, OldHeader, False, NativeCleanupRan);
    Check((AppliedSize > 0) and (wbSizeOfMainRecordStruct = AppliedSize) and Assigned(wbMainRecordHeader),
      'native header size and initializer context configured before any tests');
    xeAutomationRegisterRecordsCommands;
    TestCapabilities;
    TestEncoding;
    Owner := TObject.Create;
    Probe := TAdmissionDouble.Create; Probe.DenyDepth := -1; Host := Probe;
    OldLock := wbLockProcessMessages; OldUnlock := wbUnLockProcessMessages;
    wbLockProcessMessages := LockDouble; wbUnLockProcessMessages := UnlockDouble;
    try
      Graph := wbCreateReadSetTestGraph(False);
      Provider := function: TArray<IwbFile>
        begin
          Check(Depth = 1, 'provider only inside locked collector scope');
          Check((Length(Probe.Checks) >= 2) and (Probe.Checks[0] = 0)
            and (Probe.Checks[1] = 1), 'outer0/inner1 before provider');
          if ProviderCalls = 0 then Check(Graph.LookupCount = 0, 'no pre-acquisition native lookup or summary');
          Inc(ProviderCalls); Result := Graph.GetFiles;
        end;
      xeBindReadSetMeasurement(Owner, Host, Provider);
      TestParser;
      TestAdmission;
      TestProgressBoundary;
      TestNativeOwned;
      TestLegacy;
      Trace('real-cold-required-missing-not-synthesized');
      Graph := wbCreateReadSetColdGraph(False, True, ColdID);
      Probe.Checks := nil;
      Args := ArgsForGraph;
      try
        Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Add(IntToHex(ColdID, 8));
        Response := Wire(Args, OK);
        try
          SaveText('cold-missing-response.json', Response.ToJSON(True));
          Check(OK, 'partial measurement still a measurement, not fabricated success data');
          Check(not Response.O['result'].O['readSetMeasurement'].B['fieldsComplete'], 'missing required prevents complete fields');
          Check(Response.O['result'].O['readSetMeasurement'].A['samples'].O[0].B['found'], 'cold sample returned');
          Check(Response.O['result'].O['readSetMeasurement'].A['samples'].O[0].A['fields'].O[0].S['state'] <> 'copied', 'no synthesized cold payload');
        finally Response.Free; end;
      finally Args.Free; end;
      Trace('post-unbind-no-stale-provider');
      xeUnbindReadSetMeasurement(Owner);
      Args := ArgsForGraph;
      try
        Response := Wire(Args, OK);
        try Check(not OK and (Response.O['error'].S['code'] = xeAutomationErrorStateConflict), 'destroyed binding fails closed');
        finally Response.Free; end;
      finally Args.Free; end;
    finally
      for var ModuleRef in Modules do ModuleRef.miFile := nil;
      Modules := nil;
      xeUnbindReadSetMeasurement(Owner);
      Provider := nil; Graph := nil; Host := nil; Probe := nil;
      Owner.Free; Owner := nil;
      wbLockProcessMessages := OldLock; wbUnLockProcessMessages := OldUnlock;
      NativeCleanupRan := True;
    end;
  finally
    // Outermost: TestEncoding/registration/setup failures also restore context;
    // native failures first finish the unchanged module/graph/provider/hook cleanup.
    wbMainRecordHeader := OldHeader; wbSizeOfMainRecordStruct := OldSize;
    SaveNativeContext('native-context-restored.json', OldSize, AppliedSize, OldHeader, True, NativeCleanupRan);
  end;
end;
end.
