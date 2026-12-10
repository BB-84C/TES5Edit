{ SOURCE integration suite. Native-memory cases use production parser, handler,
  collector, encoder and diagnostic writer. --envelope-double is transport ONLY.
  No test loads plugins, constructs MainForm or uses installed game resources. }
unit xeReadSetDiagnosticIntegrationTests;
{$C+}
{$R+}

interface
uses SysUtils;
function RunReadSetDiagnosticIntegrationTests(const Report: TProc<Exception, Pointer>): Integer;

implementation
uses Windows, Classes, IOUtils, Hash, JsonDataObjects, wbInterface, wbImplementation,
  wbLoadOrder, xeAutomationTypes, xeAutomationErrors, xeAutomationRegistry,
  xeAutomationCommandsRecords, xeAutomationHostCli, xeAutomationTransportPipe,
  xeAutomationReadSet, xeAutomationReadSetEncoding, xeAutomationReadSetDiagnostics,
  xeAutomationReadSetMeasurement;

{$IFNDEF WB_READSET_DIAGNOSTIC_INTEGRATION_TESTS}
  {$MESSAGE FATAL 'Use ReadSetDiagnosticIntegrationTests.dproj'}
{$ENDIF}

type
  TAdmission = class(TInterfacedObject, IxeReadSetHost)
  public
    DenyDepth: Integer;
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;
  TTestCase = procedure;

const
  BudgetNames: array[0..9] of string = ('maxFiles', 'maxRecordVisits', 'maxCandidates',
    'maxAncestrySteps', 'maxFieldVisits', 'maxOwnedBytes', 'maxPayloadBytes',
    'maxPlannedPinBytes', 'maxColdRecordBytes', 'maxEncodingBytes');

var
  EvidenceDir, CurrentCase: string;
  Serial, Depth, ProviderCalls, ObserverCalls, TerminalCalls, TerminalBadDepth,
    EnvelopeDoubleCalls: Integer;
  TerminalThrow: Boolean;
  Owner: TObject;
  Graph: IwbReadSetTestGraph;
  FixtureIDs: TArray<Cardinal>;
  Host: IxeReadSetHost;
  Admission: TAdmission;
  Provider: TxeReadSetFilesProvider;
  Captured: TxeReadSetEncoding;

procedure Check(Value: Boolean; const MessageText: string);
begin
  if not Value then raise Exception.Create(CurrentCase + ': ' + MessageText);
end;

procedure SaveBytes(const Name: string; const Bytes: TBytes);
var Target, Part: string;
begin
  Target := TPath.Combine(EvidenceDir, Name);
  Part := Target + '.part';
  if FileExists(Target) or FileExists(Part) then raise Exception.Create('Evidence identity already exists');
  TFile.WriteAllBytes(Part, Bytes);
  TFile.Move(Part, Target); // Never publish a partial evidence file as complete.
end;

procedure SaveText(const Name, Text: string);
begin SaveBytes(Name, TEncoding.UTF8.GetBytes(Text)); end;

function HashBytes(const Bytes: TBytes): string;
var Stream: TBytesStream;
begin
  Stream := TBytesStream.Create(Bytes);
  try Result := THashSHA2.GetHashString(Stream, THashSHA2.TSHA2Version.SHA256);
  finally Stream.Free; end;
end;

function NextStem: string;
begin Inc(Serial); Result := Format('%.4d', [Serial]); end;

procedure SaveEncoding(const LabelText: string; const Value: TxeReadSetEncoding);
var O: TJsonObject; Stem: string;
begin
  Stem := NextStem; O := TJsonObject.Create;
  try
    O.S['label'] := LabelText; O.S['provisionalHash'] := Value.ProvisionalHash;
    O.S['semanticHash'] := Value.SemanticHash;
    O.L['provisionalBytes'] := Length(Value.ProvisionalBytes);
    O.L['semanticBytes'] := Length(Value.SemanticBytes);
    O.S['independentProvisionalHash'] := HashBytes(Value.ProvisionalBytes);
    O.S['independentSemanticHash'] := HashBytes(Value.SemanticBytes);
    SaveBytes(Stem + '.v1.utf8', Value.ProvisionalBytes);
    SaveBytes(Stem + '.semantic-v1.utf8', Value.SemanticBytes);
    SaveText(Stem + '.encoding.json', O.ToJSON(True));
  finally O.Free; end;
end;

procedure PrepareEvidence;
var Parent, Root, Normal: string; ID: TGUID;
begin
  Parent := ParamStr(1);
  if not TPath.IsPathRooted(Parent) or (Length(ExtractFileDrive(Parent)) <> 2) then
    raise Exception.Create('Pass an absolute existing repository readset-diagnostics artifact directory');
  Parent := ExcludeTrailingPathDelimiter(TPath.GetFullPath(Parent));
  Normal := StringReplace(LowerCase(Parent), '\', '/', [rfReplaceAll]);
  if not Normal.EndsWith('/.opencode/artifacts/readset-diagnostics') or not DirectoryExists(Parent) then
    raise Exception.Create('Evidence parent must be repository .opencode/artifacts/readset-diagnostics');
  Root := TPath.GetFullPath(TPath.Combine(Parent, '..\..\..'));
  if (ExcludeTrailingPathDelimiter(Root) = ExcludeTrailingPathDelimiter(TPath.GetPathRoot(Root))) or
    not FileExists(TPath.Combine(Root, 'xEdit.dpr')) or
    not FileExists(TPath.Combine(Root, 'Tests\Automation\ReadSetDiagnosticIntegrationTests.dpr')) then
    raise Exception.Create('Evidence parent is not inside the owning source repository');
  if CreateGUID(ID) <> 0 then raise Exception.Create('Cannot create evidence identity');
  EvidenceDir := TPath.Combine(Parent, 'diagnostic-integration-proof-' + GUIDToString(ID));
  if DirectoryExists(EvidenceDir) then raise Exception.Create('Evidence child already exists');
  TDirectory.CreateDirectory(EvidenceDir);
end;

function LockProbe: Integer;
begin Inc(Depth); Result := Depth; end;
function UnlockProbe: Integer;
begin Dec(Depth); Result := Depth; end;

function TAdmission.CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
begin
  Check(Depth = ExpectedMessageLockDepth, 'actual message lock depth');
  Result := ExpectedMessageLockDepth <> DenyDepth;
  if Result then Reason := '' else Reason := 'diagnostic-test-host-busy';
end;

procedure EncodingObservation(const Value: TxeReadSetEncoding);
begin
  Inc(ObserverCalls);
  Captured := Value; // Completed owned bytes from THIS service call only.
end;

procedure TerminalObservation(const Status: string);
begin
  if Status.StartsWith('Automation request:') or Status.StartsWith('Automation result:') then begin
    Inc(TerminalCalls);
    if Depth <> 0 then Inc(TerminalBadDepth);
    if TerminalThrow then raise Exception.Create('diagnostic-test-terminal-callback');
  end;
end;

function ArgsForGraph(Diagnostics: Boolean = True): TJsonObject;
var O, D: TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.S['file'] := 'memory-master.esm';
  Result.S['formId'] := IntToHex(Graph.GetTargetID, 8);
  Result.B['includeReadSetMeasurement'] := True;
  O := Result.O['readSetMeasurementOptions'];
  for var Path in TArray<string>.Create('Position\X', 'Position\Y', 'Position\Z',
    'Rotation\X', 'Rotation\Y', 'Rotation\Z') do O.A['dataPaths'].Add(Path);
  for var Name in BudgetNames do O.L[Name] := 64 * 1024 * 1024;
  O.I['maxFiles'] := 10; O.I['maxRecordVisits'] := 10000;
  O.I['maxCandidates'] := 1000; O.I['maxAncestrySteps'] := 10000;
  O.I['maxFieldVisits'] := 10000;
  if Diagnostics then begin
    O.B['includeDiagnostics'] := True; D := O.O['diagnosticOptions'];
    D.I['maxGroups'] := 64; D.I['maxSamplesPerGroup'] := 4;
    D.L['maxBytes'] := 16 * 1024 * 1024;
  end;
end;

function WireRequest(const Request: TJsonObject; out Succeeded: Boolean): TJsonObject;
var Text, Stem: string; Evidence: TJsonObject;
begin
  Stem := NextStem;
  SaveText(Stem + '.request.json', Request.ToJSON(True));
  Captured := Default(TxeReadSetEncoding); ObserverCalls := 0;
  xeReadSetEncodingObserver := EncodingObservation;
  try Text := xeAutomationExecuteRequestText(Request.ToJSON(True), Succeeded);
  finally xeReadSetEncodingObserver := nil; end;
  SaveText(Stem + '.response.json', Text);
  Evidence := TJsonObject.Create;
  try
    Evidence.S['case'] := CurrentCase; Evidence.B['aSucceeded'] := Succeeded;
    Evidence.I['providerCalls'] := ProviderCalls; Evidence.I['lockDepth'] := Depth;
    Evidence.I['observerCalls'] := ObserverCalls; Evidence.I['terminalCalls'] := TerminalCalls;
    Evidence.I['terminalBadDepth'] := TerminalBadDepth;
    Evidence.L['responseUtf8Bytes'] := TEncoding.UTF8.GetByteCount(Text);
    if ObserverCalls <> 0 then begin
      Evidence.S['provisionalHash'] := Captured.ProvisionalHash;
      Evidence.S['semanticHash'] := Captured.SemanticHash;
      Evidence.S['independentProvisionalHash'] := HashBytes(Captured.ProvisionalBytes);
      Evidence.S['independentSemanticHash'] := HashBytes(Captured.SemanticBytes);
      SaveBytes(Stem + '.same-call-v1.utf8', Captured.ProvisionalBytes);
      SaveBytes(Stem + '.same-call-semantic-v1.utf8', Captured.SemanticBytes);
    end;
    SaveText(Stem + '.observations.json', Evidence.ToJSON(True));
  finally Evidence.Free; end;
  Result := TJsonObject.Parse(Text) as TJsonObject;
end;

function Wire(const Args: TJsonObject; out Succeeded: Boolean;
  const Correlation: string = ''): TJsonObject;
var Request: TJsonObject;
begin
  Request := TJsonObject.Create;
  try
    Request.S['command'] := 'records.get'; Request.O['args'].Assign(Args);
    Request.S['requestId'] := Correlation;
    Request.O['id'].A['typed'].Add(123); Request.O['id'].A['typed'].Add(True);
    Result := WireRequest(Request, Succeeded);
  finally Request.Free; end;
end;

procedure SaveOwned(const LabelText: string; const Data: TxeOwnedReadSet);
var O: TJsonObject;
begin
  O := TJsonObject.Create;
  try
    O.S['label'] := LabelText; O.S['stopReason'] := Data.StopReason;
    O.B['complete'] := Data.Complete; O.B['fieldsComplete'] := Data.FieldsComplete;
    O.I['materializationFailures'] := Data.MaterializationFailures;
    O.I['fieldsMissing'] := Data.FieldsMissing; O.I['fieldsUnsupported'] := Data.FieldsUnsupported;
    O.I['fieldsCopied'] := Data.FieldsCopied;
    O.L['ownedBytes'] := Data.OwnedBytes; O.L['payloadBytes'] := Data.PayloadBytes;
    O.L['rowSize'] := SizeOf(TxeOwnedReadSetRow);
    xeWriteReadSetDiagnostics(O.O['diagnostics'], Data.Diagnostics);
    for var Row in Data.Rows do begin
      var Item := O.A['rows'].AddObject;
      Item.S['formId'] := IntToHex(Row.FullID, 8); Item.S['winnerFile'] := Row.Winner.FileName;
      Item.S['outcome'] := Row.Outcome; Item.S['materializationReason'] := Row.MaterializationReason;
      for var Field in Row.Fields do begin
        var F := Item.A['fields'].AddObject;
        F.S['path'] := Field.Path; F.S['state'] := Field.State; F.S['reason'] := Field.Reason;
        F.I['payloadBytes'] := Length(Field.Payload);
      end;
    end;
    SaveText(NextStem + '.owned.json', O.ToJSON(True));
  finally O.Free; end;
end;

procedure CheckConservation(const D: TJsonObject; Mat, Missing, Unsupported: Int64);
var Count, Omitted, Examples: Int64; G: TJsonObject;
begin
  Check(D.L['materializationEvents'] = Mat, 'materialization commits match base counter');
  Check(D.L['missingFieldEvents'] = Missing, 'missing commits match base counter');
  Check(D.L['unsupportedFieldEvents'] = Unsupported, 'unsupported commits match base counter');
  Check(D.L['totalEvents'] = Mat + Missing + Unsupported, 'population totals, not unique rows');
  Count := D.L['unrepresentedEvents']; Omitted := Count;
  for var I := 0 to D.A['groups'].Count - 1 do begin
    G := D.A['groups'].O[I]; Inc(Count, G.L['count']); Examples := 0;
    for var J := 0 to G.A['examples'].Count - 1 do Inc(Examples, G.A['examples'].O[J].L['occurrences']);
    Check(G.L['sampleUnrepresentedEvents'] = G.L['count'] - Examples, 'sample event conservation');
    Inc(Omitted, G.L['sampleUnrepresentedEvents']);
    if not G.O['context'].B['hasMemberSignature'] then
      Check(G.O['context'].IsNull('memberSignature'), 'absent signature is JSON null');
  end;
  Check(Count = D.L['totalEvents'], 'retained count plus unrepresented events');
  Check(Omitted = D.L['sampleUnrepresentedEvents'], 'global sample omission events');
end;

procedure FreshGraph(Kind: Integer);
begin
  Graph := nil; FixtureIDs := nil;
  Graph := wbCreateReadSetDiagnosticGraph(Kind, FixtureIDs);
end;

procedure TestNativeMixed;
var Args, Response, M, D, G: TJsonObject; OK, AfterLoad, ForwardString: Boolean;
begin
  FreshGraph(0); Args := ArgsForGraph;
  try
    for var ID in FixtureIDs do
      if Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Count < 4 then
        Args.O['readSetMeasurementOptions'].A['sampleFormIds'].Add(IntToHex(ID, 8));
    Response := Wire(Args, OK);
    try
      Check(OK and Response.B['ok'], 'real records.get measurement succeeded');
      M := Response.O['result'].O['readSetMeasurement']; D := M.O['diagnostics'];
      CheckConservation(D, M.O['counters'].I['materializationFailures'],
        M.O['counters'].I['fieldsMissing'], M.O['counters'].I['fieldsUnsupported']);
      Check((D.L['materializationEvents'] = 4) and (M.O['counters'].I['fieldsCopied'] > 0),
        'mixed success, two required-member failures and two eager refusals');
      Check(D.B['selectedTraversalComplete'] and D.B['countsComplete'], 'completed selected traversal despite field refusals');
      AfterLoad := False; ForwardString := False;
      for var I := 0 to D.A['groups'].Count - 1 do begin
        G := D.A['groups'].O[I];
        if G.O['context'].S['rule'] = 'after_load_callback' then begin
          AfterLoad := True;
          Check(G.O['context'].S['memberSignature'] = 'EDID', 'real eager callback signature');
          Check(G.A['examples'].O[0].S['formId'] = '21001C04', 'callback representative is native fixture');
          Check(G.A['examples'].O[0].S['winnerFile'] = 'memory-a.esp', 'owned winner from native row');
        end;
        if G.O['context'].S['rule'] = 'string_forward' then begin
          ForwardString := True;
          Check(G.O['context'].S['memberSignature'] = 'FULL', 'real eager forward signature');
        end;
      end;
      Check(AfterLoad and ForwardString and (wbReadSetDiagnosticCallbackCalls = 0),
        'distinct eager contexts without executing callback');
      Check(ObserverCalls = 1, 'same-call encoder observer');
      Check(M.O['encoding'].S['hash'] = Captured.ProvisionalHash, 'same-call original v1 hash');
      Check(HashBytes(Captured.ProvisionalBytes) = Captured.ProvisionalHash, 'independent hash of this call original bytes');
      Check(HashBytes(Captured.SemanticBytes) = Captured.SemanticHash, 'independent semantic byte hash');
      Check(M.O['encoding'].L['provisionalByteCount'] = Length(Captured.ProvisionalBytes), 'same-call original v1 length');
      Check(M.O['encoding'].S['format'] = 'xedit-owned-readset-netstrings-v1', 'encoding version unchanged');
      Check(Graph.DirtyFileCount = 0, 'no native repair/dirty side effect');
    finally Response.Free; end;
  finally Args.Free; end;
end;

procedure ExpectInvalid(const Args: TJsonObject; const Description: string);
var R: TJsonObject; OK: Boolean; Before: Integer;
begin
  Before := ProviderCalls; R := Wire(Args, OK);
  try
    Check(not OK and not R.B['ok'], Description + ' rejected');
    Check(R.O['error'].S['code'] = xeAutomationErrorInvalidRequest, Description + ' invalid_request');
    Check((ProviderCalls = Before) and (Depth = 0), Description + ' before provider/lock');
  finally R.Free; end;
end;

procedure TestParser;
const Names: array[0..2] of string = ('maxGroups', 'maxSamplesPerGroup', 'maxBytes');
var A, O, D, R: TJsonObject; Parsed: TxeReadSetMeasurementOptions; OK: Boolean;
begin
  FreshGraph(0);
  for var Flag in TArray<string>.Create('null', '1', '"true"', '{}', '[]') do begin
    A := ArgsForGraph;
    try
      D := TJsonObject.Parse('{"includeDiagnostics":' + Flag + '}') as TJsonObject;
      try A.O['readSetMeasurementOptions']['includeDiagnostics'] := D['includeDiagnostics'];
      finally D.Free; end;
      ExpectInvalid(A, 'strict diagnostics boolean');
    finally A.Free; end;
  end;
  for var Shape := 0 to 4 do begin
    A := ArgsForGraph;
    try
      O := A.O['readSetMeasurementOptions']; O.Remove('diagnosticOptions');
      case Shape of
        0: ;
        1: O['diagnosticOptions'] := nil;
        2: O.S['diagnosticOptions'] := 'wrong';
        3: O.A['diagnosticOptions'].Add(1);
        4: O.O['diagnosticOptions'].S['unknown'] := 'bad';
      end;
      ExpectInvalid(A, 'nonnull strict options object');
    finally A.Free; end;
  end;
  for var Name in Names do
    for var Bad := 0 to 8 do begin
      A := ArgsForGraph;
      try
        D := A.O['readSetMeasurementOptions'].O['diagnosticOptions'];
        case Bad of
          0: D.Remove(Name);
          1: D[Name] := nil;
          2: D.B[Name] := True;
          3: D.S[Name] := '12';
          4: D.F[Name] := 1.5;
          5: D.L[Name] := 0;
          6: D.L[Name] := -1;
          7: D.U[Name] := High(UInt64);
          8: begin
            if Name = 'maxGroups' then D.L[Name] := 65
            else if Name = 'maxSamplesPerGroup' then D.L[Name] := 5
            else begin D.Remove(Name); D.O[Name].S['bad'] := 'shape'; end;
          end;
        end;
        ExpectInvalid(A, Name + ' invalid case ' + IntToStr(Bad));
      finally A.Free; end;
    end;
  A := ArgsForGraph;
  try
    A.O['readSetMeasurementOptions'].O['diagnosticOptions'].L['maxBytes'] := High(Int64);
    Parsed := xeParseReadSetMeasurement(A);
    SaveText(NextStem + '.int64-parser.txt', IntToStr(Parsed.DiagnosticBudget.MaxBytes));
    Check(Parsed.IncludeDiagnostics and (Parsed.DiagnosticBudget.MaxBytes = High(Int64)), 'positive Int64 untruncated');
  finally A.Free; end;
  for var Enabled := 0 to 1 do
    for var Shape := 0 to 3 do begin
      A := ArgsForGraph(False);
      try
        O := A.O['readSetMeasurementOptions'];
        if Enabled = 1 then O.B['includeDiagnostics'] := False;
        case Shape of
          0: O['diagnosticOptions'] := nil;
          1: O.S['diagnosticOptions'] := 'ignored';
          2: O.A['diagnosticOptions'].Add(1);
          3: O.O['diagnosticOptions'].S['unknown'] := 'ignored';
        end;
        R := Wire(A, OK);
        try Check(OK and not R.O['result'].O['readSetMeasurement'].Contains('diagnostics'), 'false/omitted ignores nested malformed value');
        finally R.Free; end;
      finally A.Free; end;
    end;
end;

function IdentityCharge(const Identity: TxeOwnedIdentity): Int64;
begin Result := TEncoding.UTF8.GetByteCount(Identity.FileName) + TEncoding.UTF8.GetByteCount(Identity.Signature); end;

function FieldCharge(const Field: TxeOwnedField): Int64;
begin
  Result := TEncoding.UTF8.GetByteCount(Field.Path) + TEncoding.UTF8.GetByteCount(Field.State)
    + TEncoding.UTF8.GetByteCount(Field.Reason) + Length(Field.Payload);
end;

function RowCharge(const Row: TxeOwnedReadSetRow): Int64;
begin
  Result := Int64(Length(Row.Sources)) * SizeOf(TxeOwnedOccurrence);
  for var Source in Row.Sources do Inc(Result, IdentityCharge(Source.Identity));
  Inc(Result, IdentityCharge(Row.Winner)); Inc(Result, TEncoding.UTF8.GetByteCount(Row.Outcome));
  Inc(Result, TEncoding.UTF8.GetByteCount(Row.MaterializationReason));
  Inc(Result, Int64(Length(Row.MissingMembers) + Length(Row.IgnoredMembers)) * SizeOf(string));
  for var Text in Row.MissingMembers do Inc(Result, TEncoding.UTF8.GetByteCount(Text));
  for var Text in Row.IgnoredMembers do Inc(Result, TEncoding.UTF8.GetByteCount(Text));
  for var Field in Row.Fields do Inc(Result, FieldCharge(Field));
end;

procedure TestRealBudgetPrefixes;
var A: TJsonObject; O: TxeReadSetMeasurementOptions; Full, Prefix: TxeOwnedReadSet;
  Limit: Int64; Index, ExpectedMissing, ExpectedUnsupported: Integer;
begin
  FreshGraph(1); A := ArgsForGraph;
  try
    O := xeParseReadSetMeasurement(A);
    Full := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('full-before-derived-second-field-boundary', Full);
    Index := -1;
    for var I := 0 to High(Full.Rows) do if Full.Rows[I].FullID = $21001C02 then Index := I;
    Check(Index >= 0, 'actual missing-NAME row exists');
    Check(Full.Rows[Index].Fields[0].State = 'unsupported', 'actual native refusal, not injected budget stop');
    Limit := Full.OwnedBytes;
    for var I := Index + 1 to High(Full.Rows) do Dec(Limit, RowCharge(Full.Rows[I]));
    for var I := 1 to 5 do Dec(Limit, FieldCharge(Full.Rows[Index].Fields[I]));
    SaveText(NextStem + '.derived-owned-boundary.txt', 'full=' + IntToStr(Full.OwnedBytes) + ' limit=' + IntToStr(Limit));
    ExpectedMissing := 0; ExpectedUnsupported := 1;
    for var I := 0 to Index - 1 do
      for var F in Full.Rows[I].Fields do begin
        if F.State = 'missing' then Inc(ExpectedMissing);
        if F.State = 'unsupported' then Inc(ExpectedUnsupported);
      end;
    FreshGraph(1); O.Request.Budget.MaxOwnedBytes := Limit;
    Prefix := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('derived-owned-budget-prefix', Prefix);
    Check((Prefix.StopReason = 'owned_budget') and not Prefix.Diagnostics.SelectedTraversalComplete
      and not Prefix.Diagnostics.CountsComplete, 'real second-field budget interruption');
    Check((Prefix.MaterializationFailures = 1) and (Prefix.Diagnostics.MaterializationEvents = 1), 'committed materialization event survives');
    Check((Prefix.FieldsMissing = ExpectedMissing) and (Prefix.FieldsUnsupported = ExpectedUnsupported), 'only first rejected field committed');
    Check(Prefix.Rows[High(Prefix.Rows)].Fields[0].State = 'unsupported', 'first field retained');
    Check(Prefix.Rows[High(Prefix.Rows)].Fields[1].State = '', 'second field not committed');
    FreshGraph(2); O.Request.Budget.MaxOwnedBytes := 64 * 1024 * 1024;
    O.Request.Budget.MaxColdRecordBytes := 1;
    Prefix := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('real-cold-budget-prefix', Prefix);
    Check((Prefix.StopReason = 'cold_record_budget') and (Prefix.MaterializationFailures = 0)
      and (Prefix.Diagnostics.MaterializationEvents = 0), 'cold budget before materialization failure counter');
    Check(not Prefix.Diagnostics.CountsComplete, 'cold budget has explicit incomplete selected traversal');
  finally A.Free; end;
end;

procedure TestOwnedProjectionIsolation;
var A, J: TJsonObject; O: TxeReadSetMeasurementOptions; Data, Changed: TxeOwnedReadSet;
  Before, After: TxeReadSetEncoding; Tiny: TReadSetDiagnosticBudget;
begin
  FreshGraph(0); A := ArgsForGraph;
  try
    O := xeParseReadSetMeasurement(A);
    Data := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('owned-base-for-v1-isolation', Data);
    Before := xeEncodeOwnedReadSet(Data, O.MaxEncodingBytes);
    SaveEncoding('same-owned-before', Before);
    Changed := Data; Changed.Diagnostics := Default(TReadSetDiagnostics);
    After := xeEncodeOwnedReadSet(Changed, O.MaxEncodingBytes);
    SaveEncoding('same-owned-diagnostics-disabled', After);
    SaveBytes(NextStem + '.same-owned-enabled-v1.utf8', Before.ProvisionalBytes);
    SaveBytes(NextStem + '.same-owned-disabled-v1.utf8', After.ProvisionalBytes);
    Check((Before.ProvisionalHash = After.ProvisionalHash) and (Before.SemanticHash = After.SemanticHash),
      'diagnostics excluded from same-owned base v1 bytes/hash');
    Tiny := O.DiagnosticBudget; Tiny.MaxBytes := 1;
    Changed.Diagnostics := Default(TReadSetDiagnostics); ReadSetDiagnosticsInit(Changed.Diagnostics, Tiny);
    Changed.Diagnostics := ReadSetDiagnosticsFinalise(Changed.Diagnostics, False, False);
    After := xeEncodeOwnedReadSet(Changed, O.MaxEncodingBytes);
    SaveEncoding('same-owned-changed-diagnostic-buckets', After);
    Check(Before.ProvisionalHash = After.ProvisionalHash, 'summary bucket change does not affect base hash');
    FreshGraph(0);
    Changed := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, Tiny);
    SaveOwned('native-tiny-diagnostic-budget', Changed);
    Check((Changed.OwnedBytes = Data.OwnedBytes) and (Changed.PayloadBytes = Data.PayloadBytes)
      and (Changed.FieldsCopied = Data.FieldsCopied) and (Changed.FieldsMissing = Data.FieldsMissing)
      and (Changed.FieldsUnsupported = Data.FieldsUnsupported) and (Changed.Complete = Data.Complete)
      and (Changed.FieldsComplete = Data.FieldsComplete), 'diagnostic byte exhaustion does not change base');
    J := TJsonObject.Create;
    try
      xeWriteReadSetDiagnostics(J, Changed.Diagnostics); SaveText(NextStem + '.tiny-writer.json', J.ToJSON(True));
      CheckConservation(J, Changed.MaterializationFailures, Changed.FieldsMissing, Changed.FieldsUnsupported);
      Check((J.A['groups'].Count = 0) and (J.L['unrepresentedEvents'] = J.L['totalEvents'])
        and J.B['countsComplete'] and not J.B['groupsComplete'], 'retention partial independent of selected traversal');
    finally J.Free; end;
    Graph := nil;
    After := xeEncodeOwnedReadSet(Data, O.MaxEncodingBytes);
    SaveEncoding('same-owned-after-native-release', After);
    Check(Before.ProvisionalHash = After.ProvisionalHash, 'owned summary/base survive native release');
  finally A.Free; end;
end;

procedure TestEarlyExitAndEmptyReason;
var A, J: TJsonObject; O: TxeReadSetMeasurementOptions; Data: TxeOwnedReadSet; Found: Boolean;
begin
  FreshGraph(2); A := ArgsForGraph;
  try
    O := xeParseReadSetMeasurement(A); O.Request.TargetFile := 'not-loaded.esm';
    Data := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('early-target-file-not-loaded', Data);
    Check((Data.StopReason = 'target_file_not_loaded') and not Data.Diagnostics.CountsComplete
      and (Data.Diagnostics.TotalEvents = 0), 'early Exit returns finalised empty incomplete channel');
    O.Request.TargetFile := 'memory-master.esm'; Admission.DenyDepth := 1;
    try Data := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    finally Admission.DenyDepth := -1; end;
    SaveOwned('early-inner-admission', Data);
    Check(Data.Diagnostics.Enabled and not Data.Diagnostics.CountsComplete, 'provider-frame early return retains channel');
    FreshGraph(2); Data := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('empty-field-reason', Data); Found := False;
    for var G in Data.Diagnostics.Groups do
      if (G.Key.Population = rdpField) and (G.Key.State = rdsMissing) and (G.Key.Reason = '') then Found := True;
    Check(Found, 'actual missing leaf with empty reason is a valid event');
    J := TJsonObject.Create;
    try xeWriteReadSetDiagnostics(J, Data.Diagnostics); SaveText(NextStem + '.empty-reason-writer.json', J.ToJSON(True));
    finally J.Free; end;
  finally A.Free; end;
end;

procedure TestNativeRetentionCaps;
var A, J: TJsonObject; O: TxeReadSetMeasurementOptions;
  Baseline, Limited: TxeOwnedReadSet; Budget: TReadSetDiagnosticBudget;
  Before, After: TxeReadSetEncoding;
begin
  FreshGraph(0); A := ArgsForGraph;
  try
    for var I := 0 to 5 do
      A.O['readSetMeasurementOptions'].A['dataPaths'].S[I] := 'Absent' + IntToStr(I);
    O := xeParseReadSetMeasurement(A);
    Baseline := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, O.DiagnosticBudget);
    SaveOwned('retention-baseline-actual-missing-leaves', Baseline);
    Before := xeEncodeOwnedReadSet(Baseline, O.MaxEncodingBytes);
    SaveEncoding('native-retention-baseline', Before);
    for var Kind := 0 to 1 do begin
      FreshGraph(0); Budget := O.DiagnosticBudget;
      if Kind = 0 then Budget.MaxGroups := 1 else Budget.MaxSamplesPerGroup := 1;
      Limited := xeAcquireOwnedReadSetFromProviderWithDiagnostics(Provider, O.Request, Host, Budget);
      SaveOwned('retention-native-limit-' + IntToStr(Kind), Limited);
      After := xeEncodeOwnedReadSet(Limited, O.MaxEncodingBytes);
      SaveEncoding('native-retention-limit-' + IntToStr(Kind), After);
      Check((Baseline.OwnedBytes = Limited.OwnedBytes) and
        (Baseline.FieldsMissing = Limited.FieldsMissing) and
        (Baseline.FieldsUnsupported = Limited.FieldsUnsupported) and
        (Baseline.PayloadBytes = Limited.PayloadBytes) and
        (Baseline.Complete = Limited.Complete) and
        (Before.SemanticHash = After.SemanticHash), 'retention does not alter base owned projection');
      if Kind = 0 then Check(not Limited.Diagnostics.GroupsComplete, 'native group cap genuinely omits events')
      else Check(Limited.Diagnostics.GroupsComplete and not Limited.Diagnostics.SamplesComplete,
        'native example cap leaves counts complete but examples partial');
      J := TJsonObject.Create;
      try
        xeWriteReadSetDiagnostics(J, Limited.Diagnostics); SaveText(NextStem + '.retention-writer.json', J.ToJSON(True));
        CheckConservation(J, Limited.MaterializationFailures, Limited.FieldsMissing, Limited.FieldsUnsupported);
      finally J.Free; end;
    end;
  finally A.Free; end;
end;

procedure TestCapabilitiesAndCallbacks;
var Cap, Args, R: TJsonObject; OK: Boolean; OldProgress: TwbProgressCallback;
begin
  Cap := TJsonObject.Create;
  try
    xeWriteReadSetMeasurementCapabilities(Cap); SaveText(NextStem + '.capability-writer.json', Cap.ToJSON(True));
    Check((Cap.S['profile'] = xeReadSetMeasurementProfile) and
      (Cap.S['resultMarker'] = xeReadSetMeasurementMarker), 'old measurement identities retained');
    Check(not Cap.O['diagnostics'].B['default'] and
      (Cap.O['diagnostics'].I['maxGroupsPolicy'] = 64) and
      (Cap.O['diagnostics'].I['maxSamplesPerGroupPolicy'] = 4), 'diagnostic policy advertised');
    Check(Cap.L['responseEnvelopeMaxUtf8Bytes'] = 4194304, 'original whole-envelope policy');
  finally Cap.Free; end;
  FreshGraph(0); Args := ArgsForGraph; OldProgress := _wbProgressCallback;
  try
    TerminalCalls := 0; TerminalBadDepth := 0; TerminalThrow := True;
    _wbProgressCallback := TerminalObservation;
    R := Wire(Args, OK, 'typed-callback-correlation');
    try
      Check(OK and (TerminalCalls >= 2) and (TerminalBadDepth = 0), 'throwing terminal diagnostic callbacks are deferred until unlocked');
      Check((R.S['requestId'] = 'typed-callback-correlation') and
        (R.O['id'].A['typed'].Types[0] = jdtInt) and R.O['id'].A['typed'].B[1], 'typed correlations retained');
    finally R.Free; end;
  finally _wbProgressCallback := OldProgress; TerminalThrow := False; Args.Free; end;
end;

procedure TestRealDiagnosticEnvelope;
var A, R: TJsonObject; OK: Boolean; Correlation: string;
begin
  Correlation := StringOfChar('c', 2800000);
  for var Enabled := 0 to 1 do begin
    Graph := nil; Graph := wbCreateReadSetTestGraph(False); A := ArgsForGraph(Enabled = 1);
    try
      for var I := 0 to 5 do
        A.O['readSetMeasurementOptions'].A['dataPaths'].S[I] := StringOfChar('p', 200000) + IntToStr(I);
      R := Wire(A, OK, Correlation);
      try
        Check(R.S['requestId'] = Correlation, 'large typed correlation preserved, not truncated');
        if Enabled = 0 then Check(OK and R.B['ok'], 'disabled old measurement still fits original envelope')
        else begin
          Check(not OK and not R.B['ok'], 'diagnostic projection included in whole success envelope bound');
          Check(R.O['error'].S['code'] = xeAutomationErrorReadSetMeasurementBudgetExceeded, 'stable existing budget error');
          Check(R.O['error'].O['details'].S['reason'] = 'response_envelope_budget', 'not fake base owned budget');
        end;
      finally R.Free; end;
    finally A.Free; end;
  end;
  FreshGraph(0); A := ArgsForGraph;
  try
    A.O['readSetMeasurementOptions'].O['diagnosticOptions'].S['padding'] := StringOfChar('e', 1600000);
    R := Wire(A, OK, Correlation);
    try Check(not OK and (R.S['requestId'] = Correlation), 'large error path retains typed correlation within same envelope rule');
    finally R.Free; end;
  finally A.Free; end;
end;

procedure TestLegacy;
var Files: TArray<IwbFile>; Modules: TArray<PwbModuleInfo>; A, R, S: TJsonObject; OK: Boolean;
begin
  Graph := nil; Graph := wbCreateReadSetTestGraph(False);
  Check(wbDataPath = '', 'empty native module-index setup only');
  wbLoadModules; Files := Graph.GetFiles; SetLength(Modules, Length(Files));
  try
    for var I := 0 to High(Files) do begin
      Modules[I] := TwbModuleInfo.AddNewModule(Files[I].FileName, False);
      Modules[I].miFile := Files[I] as TObject;
      Modules[I].miFileID := Files[I].LoadOrderFileID; Modules[I].miLoadOrder := Files[I].LoadOrder;
    end;
    A := TJsonObject.Create;
    try
      A.S['file'] := 'memory-master.esm'; A.S['formId'] := IntToHex(Graph.GetTargetID, 8);
      for var Parents := 0 to 1 do begin
        A.B['includeParents'] := Parents = 1; A.Remove('includeReadSetMeasurement');
        R := Wire(A, OK);
        try
          Check(OK and R.O['result'].Contains('object'), 'real legacy record summary');
          A.B['includeReadSetMeasurement'] := False;
          A.S['readSetMeasurementOptions'] := 'entire malformed options ignored';
          S := Wire(A, OK);
          try Check(OK and (R.ToJSON(True) = S.ToJSON(True)), 'old default/false/parents complete response preserved');
          finally S.Free; end;
        finally R.Free; end;
      end;
    finally A.Free; end;
  finally
    for var ModuleRef in Modules do if Assigned(ModuleRef) then ModuleRef.miFile := nil;
    Modules := nil; Files := nil;
  end;
end;

function EnvelopeDouble(const Args: TJsonObject): TJsonObject;
begin
  Inc(EnvelopeDoubleCalls);
  if Args.B['error'] then raise xeAutomationInvalidRequest(Args.S['padding']);
  Result := TJsonObject.Create; Result.S['padding'] := Args.S['padding'];
end;

procedure TestTransportDouble;
var Request, R: TJsonObject; OK: Boolean;
begin
  xeAutomationRegisterCommand('records.get', EnvelopeDouble);
  for var Failure := 0 to 1 do begin
    Request := TJsonObject.Create;
    try
      Request.S['command'] := 'records.get'; Request.O['args'].B['includeReadSetMeasurement'] := True;
      Request.O['args'].B['error'] := Failure = 1;
      Request.O['args'].S['padding'] := StringOfChar('x', xeAutomationReadSetEnvelopeMaxBytes + 1024);
      Request.S['requestId'] := 'transport-only'; Request.A['id'].Add(True);
      R := WireRequest(Request, OK);
      try
        Check(not OK and (R.O['error'].S['code'] = xeAutomationErrorReadSetMeasurementBudgetExceeded), 'full success/error response budget');
        Check((R.S['requestId'] = 'transport-only') and R.A['id'].B[0], 'typed correlations for replacement error');
      finally R.Free; end;
      if Failure = 0 then begin
        Request.O['args'].B['includeReadSetMeasurement'] := False;
        R := WireRequest(Request, OK);
        try Check(OK and (Length(R.O['result'].S['padding']) > xeAutomationReadSetEnvelopeMaxBytes), 'legacy large output not tightened');
        finally R.Free; end;
        Request.O['args'].Remove('includeReadSetMeasurement'); R := WireRequest(Request, OK);
        try Check(OK, 'omitted legacy large output not tightened'); finally R.Free; end;
      end;
    finally Request.Free; end;
  end;
end;

function RunReadSetDiagnosticIntegrationTests(const Report: TProc<Exception, Pointer>): Integer;
const
  Cases: array[0..8] of TTestCase = (TestNativeMixed, TestParser, TestRealBudgetPrefixes,
    TestOwnedProjectionIsolation, TestEarlyExitAndEmptyReason, TestCapabilitiesAndCallbacks,
    TestRealDiagnosticEnvelope, TestLegacy, TestNativeRetentionCaps);
var OldSize: Integer; OldHeader: IwbValueDef; OldLock, OldUnlock: TIntegerFunction;
begin
  Result := 0; PrepareEvidence;
  if ParamStr(2) = '--envelope-double' then begin
    CurrentCase := 'transport-only-explicit-registry-double'; TestTransportDouble; Exit;
  end;
  if ParamStr(2) <> '' then raise Exception.Create('Unknown diagnostic integration mode');
  OldSize := wbSizeOfMainRecordStruct; OldHeader := wbMainRecordHeader;
  OldLock := wbLockProcessMessages; OldUnlock := wbUnLockProcessMessages;
  try
    wbSizeOfMainRecordStruct := wbReadSetTestHeaderSize;
    wbMainRecordHeader := wbInterface.wbStruct('Record Header', []);
    SaveText(NextStem + '.header-configured.txt', 'size=' + IntToStr(wbSizeOfMainRecordStruct));
    Check((wbSizeOfMainRecordStruct > 0) and Assigned(wbMainRecordHeader), 'header established BEFORE graph');
    wbLockProcessMessages := LockProbe; wbUnLockProcessMessages := UnlockProbe;
    Owner := TObject.Create; Admission := TAdmission.Create; Admission.DenyDepth := -1; Host := Admission;
    Provider := function: TArray<IwbFile>
      begin Check(Depth = 1, 'provider called under message lock'); Inc(ProviderCalls); Result := Graph.GetFiles; end;
    xeBindReadSetMeasurement(Owner, Host, Provider); xeAutomationRegisterRecordsCommands;
    try
      for var I := Low(Cases) to High(Cases) do begin
        CurrentCase := 'native-production-integration-' + IntToStr(I);
        Writeln('CASE ', CurrentCase); Flush(Output);
        try Cases[I](); Writeln('PASS ', CurrentCase);
        except on E: Exception do begin Inc(Result); Report(E, ExceptAddr); end; end;
      end;
    finally
      xeReadSetEncodingObserver := nil; xeUnbindReadSetMeasurement(Owner);
      Provider := nil; Graph := nil; FixtureIDs := nil; Host := nil; Admission := nil;
      Owner.Free; Owner := nil;
    end;
  finally
    wbLockProcessMessages := OldLock; wbUnLockProcessMessages := OldUnlock;
    wbMainRecordHeader := OldHeader; wbSizeOfMainRecordStruct := OldSize;
    SaveText(NextStem + '.header-restored.txt', 'size=' + IntToStr(wbSizeOfMainRecordStruct));
  end;
end;

end.
