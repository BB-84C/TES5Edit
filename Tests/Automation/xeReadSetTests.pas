{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeReadSetTests;

{$IFNDEF WB_READSET_TESTS}
  {$MESSAGE FATAL 'Readset fixtures require the standalone test-only define'}
{$ENDIF}

interface

uses SysUtils, xeValueDetailsTests;

function RunReadSetTests(const Report: TxeTestFailureReporter): Integer;
function ReadSetCurrentCase: string;

implementation

uses
  Classes, Hash, Diagnostics, Generics.Collections, Generics.Defaults,
  wbInterface, wbImplementation, xeAutomationReadSet;

type
  TNativeRegistrySnapshot = record
    Entries: TwbRecordDefEntries;
    References: TwbMainRecordDefs;
    Buckets: array[0..RecordDefHashMapSize - 1] of Integer;
  end;

  TAdmissionDouble = class(TInterfacedObject, IxeReadSetHost)
  public
    BusyReason: string;
    Checks: Integer;
    BusyInsideScope: Boolean;
    ThrowInsideScope: Boolean;
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;

var
  CurrentCase: string;
  Depth, Enters, Leaves: Integer;

function ReadSetCurrentCase: string;
begin Result := CurrentCase; end;

procedure Trace(const Name: string);
begin
  CurrentCase := Name; Writeln('CASE readset/', Name); Flush(Output);
end;

procedure Check(Value: Boolean; const MessageText: string);
begin
  if not Value then raise Exception.Create('Readset test: ' + MessageText);
end;

function CaptureNativeRegistry: TNativeRegistrySnapshot;
begin
  // Copies of the ACTUAL registry containers, including definition identity.
  // Reading these public native tables invokes no resolver or display getter.
  Result.Entries := Copy(wbRecordDefs);
  Result.References := Copy(wbRefRecordDefs);
  for var I := 0 to High(Result.Buckets) do Result.Buckets[I] := wbRecordDefHashMap[I];
end;

procedure CheckNativeRegistryUnchanged(const Before: TNativeRegistrySnapshot);
begin
  Check(Length(wbRecordDefs) = Length(Before.Entries), 'global native record-definition count changed');
  Check(Length(wbRefRecordDefs) = Length(Before.References), 'global native reference-definition count changed');
  for var I := 0 to High(Before.Entries) do begin
    Check((wbRecordDefs[I].rdeSignature = Before.Entries[I].rdeSignature)
      and (wbRecordDefs[I].rdeHash = Before.Entries[I].rdeHash)
      and (wbRecordDefs[I].rdeNext = Before.Entries[I].rdeNext)
      and (wbRecordDefs[I].rdeDef = Before.Entries[I].rdeDef), 'global native record-definition entry changed');
  end;
  for var I := 0 to High(Before.References) do
    Check(wbRefRecordDefs[I] = Before.References[I], 'global native reference-definition identity changed');
  for var I := 0 to High(Before.Buckets) do
    Check(wbRecordDefHashMap[I] = Before.Buckets[I], 'global native signature-map bucket changed');
end;

procedure CheckNativeFileHeaders(const Files: TArray<IwbFile>);
var
  Header: IwbMainRecord;
  RecordRef: IwbMainRecord;
begin
  Trace('native/TES4-first-child-and-nullid-not-indexed');
  for var FileRef in Files do begin
    Check((FileRef.ElementCount > 0) and Supports(FileRef.Elements[0], IwbMainRecord, Header),
      'every file has a real native first-child main record');
    Check((Header.Signature = 'TES4') and Header.FormID.IsNull and not Header.IsLocalized,
      'native first child is nonlocalized null-ID TES4, not CELL or GRUP');
    Check((Header.IsLight = (FileRef.LoadOrderFileID.ModuleType = mtLight))
      and (Header.IsMedium = (FileRef.LoadOrderFileID.ModuleType = mtMedium)), 'header flags match namespace type');
    Check(not FileRef.IsLocalized, 'actual native GetIsLocalized can read TES4 child zero');
    for var I := 0 to FileRef.RecordCount - 1 do begin
      RecordRef := FileRef.Records[I];
      if Assigned(RecordRef) then
        Check((RecordRef.Signature <> 'TES4') and not RecordRef.FormID.IsNull, 'null-ID headers excluded from flat index');
    end;
  end;
end;

function LockDouble: Integer;
begin Inc(Depth); Inc(Enters); Result := Depth; end;
function UnlockDouble: Integer;
begin Dec(Depth); Inc(Leaves); Result := Depth; end;

function TAdmissionDouble.CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
begin
  Inc(Checks);
  if ThrowInsideScope and (ExpectedMessageLockDepth = 1) then raise Exception.Create('owned host exception');
  Reason := BusyReason;
  if Depth <> ExpectedMessageLockDepth then Reason := 'message_depth_mismatch';
  if BusyInsideScope and (ExpectedMessageLockDepth = 1) then Reason := 'loader_busy';
  Result := Reason = '';
end;

function RequestFor(const Graph: IwbReadSetTestGraph): TxeReadSetRequest;
begin
  Result := Default(TxeReadSetRequest);
  Result.TargetFile := 'memory-master.esm'; Result.TargetFullID := Graph.GetTargetID;
  Result.DataPaths[0] := 'Position\X'; Result.DataPaths[1] := 'Position\Y';
  Result.DataPaths[2] := 'Position\Z'; Result.DataPaths[3] := 'Rotation\X';
  Result.DataPaths[4] := 'Rotation\Y'; Result.DataPaths[5] := 'Rotation\Z';
  Result.Budget.MaxFiles := 10;
  Result.Budget.MaxRecordVisits := 1000; Result.Budget.MaxCandidates := 100;
  Result.Budget.MaxFieldVisits := 10000;
  Result.Budget.MaxAncestrySteps := 1000; Result.Budget.MaxOwnedBytes := 1024 * 1024;
  Result.Budget.MaxPayloadBytes := 64 * 1024;
  Result.Budget.MaxPlannedPinBytes := 1024 * 1024;
  Result.Budget.MaxColdRecordBytes := 1024 * 1024;
end;

function FindRow(const Data: TxeOwnedReadSet; ID: Cardinal): TxeOwnedReadSetRow;
begin
  for var Row in Data.Rows do if Row.FullID = ID then Exit(Row);
  raise Exception.Create('Owned row missing: ' + IntToHex(ID, 8));
end;

function HasRow(const Data: TxeOwnedReadSet; ID: Cardinal): Boolean;
begin
  for var Row in Data.Rows do if Row.FullID = ID then Exit(True);
  Result := False;
end;

function FirstWord(const Field: TxeOwnedField): Cardinal;
begin
  Check((Field.State = 'copied') and (Length(Field.Payload) = 4), 'real four-byte field');
  Move(Field.Payload[0], Result, 4);
end;

function SHA256OwnedBytes(const Bytes: TBytes): string;
var
  Stream: TBytesStream;
begin
  // Installed System.Hash exposes string/TStream, not TBytes, overloads.
  // TBytesStream retains this exact finite byte array without decoding or BOM.
  Stream := TBytesStream.Create(Bytes);
  try
    Stream.Position := 0;
    Result := THashSHA2.GetHashString(Stream, THashSHA2.TSHA2Version.SHA256);
  finally
    Stream.Free;
  end;
end;

function Provisional(const Data: TxeOwnedReadSet; IncludeMeasurements: Boolean = False): string;
var
  Builder: TStringBuilder;
  Sources: TArray<TxeOwnedOccurrence>;

  procedure Text(const Value: string);
  begin Builder.Append(Length(Value)).Append(':').Append(Value).Append('|'); end;
  procedure ID(const Value: TxeOwnedIdentity);
  begin
    Text(Value.FileName); Text(Value.Signature);
    Text(IntToHex(Value.FullID, 8)); Text(IntToHex(Value.PhysicalFileSlot, 8));
    Text(IntToHex(Value.NamespaceSlot, 8)); Text(IntToStr(Ord(Value.Injected)));
  end;
begin
  // Test-only provisional UTF-8 encoding, NOT a renderer/schema decision.
  // Sorted semantic digest excludes work counters and wall-clock timings.
  Builder := TStringBuilder.Create;
  try
    Text(IntToStr(Ord(Data.Complete))); Text(IntToStr(Ord(Data.FieldsComplete)));
    Text(IntToStr(Ord(Data.DiscoveryComplete)));
    Text(Data.StopReason); Text(Data.NativeExceptionClass); ID(Data.Target);
    Text(IntToStr(Length(Data.Rows)));
    for var Row in Data.Rows do begin
      Text(IntToHex(Row.FullID, 8)); Text(Row.Outcome); ID(Row.Winner);
      Text(IntToHex(Row.WinnerCellID, 8)); Text(IntToStr(Ord(Row.WinnerCellResolved)));
      Text(IntToStr(Ord(Row.Deleted))); Text(IntToStr(Ord(Row.InitiallyDisabled)));
      Text(IntToStr(Ord(Row.Persistent)));
      Text(Row.MaterializationReason);
      Text(IntToStr(Length(Row.MissingMembers)));
      for var Missing in Row.MissingMembers do Text(Missing);
      Text(IntToStr(Length(Row.IgnoredMembers)));
      for var Ignored in Row.IgnoredMembers do Text(Ignored);
      Sources := Copy(Row.Sources);
      Text(IntToStr(Length(Sources)));
      TArray.Sort<TxeOwnedOccurrence>(Sources, TComparer<TxeOwnedOccurrence>.Construct(
        function(const A, B: TxeOwnedOccurrence): Integer
        begin Result := CompareStr(A.Identity.FileName, B.Identity.FileName); end));
      for var Source in Sources do begin
        ID(Source.Identity); Text(IntToHex(Source.CellID, 8));
        Text(IntToStr(Ord(Source.CellResolved))); Text(IntToStr(Source.Subgroup));
        Text(IntToStr(Ord(Source.IsPartial)));
      end;
      for var Field in Row.Fields do begin
        Text(Field.Path); Text(Field.State); Text(Field.Reason);
        Text(IntToStr(Length(Field.Payload)));
        for var ByteValue in Field.Payload do Builder.Append(IntToHex(ByteValue, 2));
      end;
    end;
    if IncludeMeasurements then begin
      Text('measurements');
      Text(IntToStr(Data.FilesConsidered)); Text(IntToStr(Data.FilesPinned));
      Text(IntToStr(Data.FilesCompleted)); Text(IntToStr(Data.RecordVisits));
      Text(IntToStr(Data.CandidatesPinned)); Text(IntToStr(Data.PhysicalMatches));
      Text(IntToStr(Data.DiscoveryResolved)); Text(IntToStr(Data.DiscoveryUnresolved));
      Text(IntToStr(Data.UniqueReferences)); Text(IntToStr(Data.AncestrySteps));
      Text(IntToStr(Data.FieldVisits)); Text(IntToStr(Data.Members));
      Text(IntToStr(Data.DeletedRows)); Text(IntToStr(Data.MovedOutRows));
      Text(IntToStr(Data.UnresolvedRows));
      Text(IntToStr(Data.FieldsCopied)); Text(IntToStr(Data.FieldsMissing));
      Text(IntToStr(Data.FieldsUnsupported)); Text(IntToStr(Data.OwnedBytes));
      Text(IntToStr(Data.PayloadBytes)); Text(IntToStr(Data.PinMilliseconds));
      Text(IntToStr(Data.ResolveMilliseconds));
      Text(IntToStr(Data.PrepassVisits)); Text(IntToStr(Data.PlannedPinBytes));
      Text(IntToStr(Data.PrepassMilliseconds)); Text(IntToStr(Data.ColdPlannedBytes));
      Text(IntToStr(Data.ColdRecords)); Text(IntToStr(Data.MaterializationFailures));
    end;
    Result := Builder.ToString;
  finally Builder.Free; end;
end;

procedure NativeGraph;
var
  Graph: IwbReadSetTestGraph;
  Files: TArray<IwbFile>;
  Admission: IxeReadSetHost;
  Request: TxeReadSetRequest;
  Data, Reordered, WithUnrelated: TxeOwnedReadSet;
  Row: TxeOwnedReadSetRow;
  BeforeCount: Integer;
  Encoded: string;
begin
  Trace('owned-bytes/sha256-known-vectors');
  Check(SameText(SHA256OwnedBytes(nil),
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'), 'empty byte stream SHA256');
  Check(SameText(SHA256OwnedBytes(TBytes.Create($61, $62, $63)),
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'), 'abc byte stream SHA256');
  Trace('native/flat-headerless-chain-membership');
  Graph := wbCreateReadSetTestGraph(False); Files := Graph.GetFiles;
  Admission := TAdmissionDouble.Create; Request := RequestFor(Graph);
  CheckNativeFileHeaders(Files);
  BeforeCount := Files[0].RecordCount;
  Graph.ArmPinObservation;
  Data := xeAcquireOwnedReadSet(Files, Request, Admission);
  Check(Data.Complete, 'complete native graph: ' + Data.StopReason + '/' + Data.NativeExceptionClass);
  Check(Graph.PinObservation and (Graph.LookupCount > 0), 'ALL native candidates pinned before FIRST lookup');
  Check(Files[0].RecordCount = BeforeCount - 1, 'actual FindFormID compacted native hole');
  Check((Data.FilesCompleted = 5) and (Data.CandidatesPinned > Data.UniqueReferences), 'physical dedup population');
  Row := FindRow(Data, $20001000);
  Check((Row.Outcome = 'member') and (Row.Winner.FileName = 'memory-a.esp') and Row.Persistent,
    'instance winner/flag is not header winner');
  Check((Length(Row.Sources) = 2) and (Row.Sources[0].Subgroup = 9)
    and (Row.Sources[1].Subgroup = 8), 'real native subgroup changed');
  for var FieldIndex := 0 to 5 do
    Check(FirstWord(Row.Fields[FieldIndex]) = $3F800000 + Cardinal(FieldIndex),
      'all six raw DATA floats, including angle bits, after four filler subrecords');
  Check((FindRow(Data, $20001001).Outcome = 'moved-out'), 'no resurrection in old CELL');
  Check((FindRow(Data, $20001002).Outcome = 'deleted'), 'native global tombstone retained');
  Row := FindRow(Data, $20001003);
  Check((Length(Row.Sources) = 3) and (Row.Winner.FileName = 'memory-b.esp'), 'intermediate override retained');
  Check((Row.Outcome = 'member') and Row.InitiallyDisabled and not Row.Deleted,
    'initially disabled is not deleted/visibility');
  Check(FindRow(Data, $21001900).Outcome = 'member', 'headerless full-origin record');
  Check(FindRow(Data, Cardinal($FE007900)).Outcome = 'member', 'light namespace');
  Check(FindRow(Data, Cardinal($FD030900)).Outcome = 'member', 'medium namespace with same object number');
  Row := FindRow(Data, $20001A00);
  Check(Row.Winner.Injected and (Row.Winner.PhysicalFileSlot <> Row.Winner.NamespaceSlot), 'native injection source/namespace');
  Row := FindRow(Data, $20001004);
  Check((Row.Fields[0].State = 'missing') and (Data.FieldsMissing = 6)
    and not Data.FieldsComplete, 'absence is explicit, no synthesized default');
  Check((Data.FieldsCopied = 36) and (Data.FieldsUnsupported = 0)
    and (Data.PayloadBytes = 144), 'six selected raw float payloads per present member');
  Check(not HasRow(Data, $20001006), 'resolved unrelated CELL is NOT selected output');
  Check((Length(Data.Rows) = 9) and (Data.UniqueReferences = 9)
    and (Data.CandidatesPinned = 15) and (Data.DiscoveryResolved = 15)
    and (Data.DiscoveryUnresolved = 0) and Data.DiscoveryComplete,
    'selected target set is separate from global physical discovery');
  Check((Data.Members = 7) and (Data.DeletedRows = 1) and (Data.MovedOutRows = 1)
    and (Data.UnresolvedRows = 0), 'selected population reconciles');
  Encoded := Provisional(Data);
  Writeln('MEASURE native files=', Data.FilesCompleted, ' visits=', Data.RecordVisits,
    ' pinned=', Data.CandidatesPinned, ' physicalMatches=', Data.PhysicalMatches,
    ' unique=', Data.UniqueReferences, ' copied=', Data.FieldsCopied,
    ' members=', Data.Members, ' deleted=', Data.DeletedRows,
    ' movedOut=', Data.MovedOutRows,
    ' discoveryResolved=', Data.DiscoveryResolved, ' discoveryUnresolved=', Data.DiscoveryUnresolved,
    ' unresolved=', Data.UnresolvedRows, ' fieldVisits=', Data.FieldVisits,
    ' missing=', Data.FieldsMissing, ' unsupported=', Data.FieldsUnsupported,
    ' accountedOwned=', Data.OwnedBytes, ' payload=', Data.PayloadBytes,
    ' pinMs=', Data.PinMilliseconds, ' resolveMs=', Data.ResolveMilliseconds,
    ' provisionalUtf8=', TEncoding.UTF8.GetByteCount(Provisional(Data, True)),
    ' semanticSHA256=', SHA256OwnedBytes(TEncoding.UTF8.GetBytes(Encoded)));
  for var I := 0 to Length(Files) div 2 - 1 do begin
    var Temp := Files[I]; Files[I] := Files[High(Files) - I]; Files[High(Files) - I] := Temp;
  end;
  Reordered := xeAcquireOwnedReadSet(Files, Request, Admission);
  Check(Provisional(Reordered) = Encoded, 'winner/canonical owned value independent of input file order');
  Trace('native/unrelated-live-and-deleted-do-not-contaminate-target');
  Graph.AddUnrelatedRecords;
  Files := Graph.GetFiles;
  Graph.ArmPinObservation;
  WithUnrelated := xeAcquireOwnedReadSet(Files, Request, Admission);
  Check(Graph.PinObservation, 'new unrelated records are also pinned before discovery');
  Check(WithUnrelated.Complete and WithUnrelated.DiscoveryComplete,
    'resolved unrelated additions do not invalidate target completeness');
  Check((WithUnrelated.CandidatesPinned = Data.CandidatesPinned + 2)
    and (WithUnrelated.RecordVisits = Data.RecordVisits + 2)
    and (WithUnrelated.DiscoveryResolved = Data.DiscoveryResolved + 2), 'global discovery sees both extra records');
  Check(not HasRow(WithUnrelated, $20001007) and not HasRow(WithUnrelated, $20001008),
    'neither unrelated live nor unrelated tombstone has a selected row');
  Check((Length(WithUnrelated.Rows) = 9) and (WithUnrelated.UniqueReferences = 9)
    and (WithUnrelated.DeletedRows = 1) and (WithUnrelated.OwnedBytes = Data.OwnedBytes)
    and (WithUnrelated.PayloadBytes = Data.PayloadBytes), 'target rows/deletion/accounting unchanged');
  Check(Provisional(WithUnrelated) = Encoded, 'unrelated additions cannot change target semantic encoding');
  Files := nil; Graph := nil;
  Check(Provisional(Data) = Encoded, 'no source interfaces/borrowed payload after graph release');
end;

procedure ExactIdentityAndUnresolved;
var
  Graph: IwbReadSetTestGraph;
  Files: TArray<IwbFile>;
  Host: IxeReadSetHost;
  Request: TxeReadSetRequest;
  Data: TxeOwnedReadSet;
begin
  Trace('native/exact-full-id-no-legacy-alias');
  Graph := wbCreateReadSetTestGraph(False); Files := Graph.GetFiles;
  Host := TAdmissionDouble.Create; Request := RequestFor(Graph);
  // Negative control: old native file-local fallback resolves this wrong-valid
  // runtime prefix. The NEW exact contained helper must not return that alias.
  Check(Assigned(Files[0].RecordByFormID[TwbFormID.FromCardinal(Cardinal($99000800)), True, False]), 'real native legacy alias control');
  Request.TargetFullID := Cardinal($99000800);
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(not Data.Complete and (Data.StopReason = 'exact_target_not_found'), 'wrong full ID rejected');
  Request := RequestFor(Graph); Request.TargetFile := 'memory-a.esp';
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(not Data.Complete and (Data.StopReason = 'exact_target_not_found'), 'foreign physical file rejected');
  Request := RequestFor(Graph); Request.TargetFullID := $20001000;
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(not Data.Complete and (Data.StopReason = 'exact_target_not_found'), 'wrong signature rejected');
  Files := nil; Graph := nil;
  Trace('native/unresolved-owner-is-not-complete');
  Graph := wbCreateReadSetTestGraph(True); Files := Graph.GetFiles; Request := RequestFor(Graph);
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(not Data.Complete and not Data.DiscoveryComplete
    and (Data.StopReason = 'unresolved_discovery') and (Data.DiscoveryUnresolved = 1),
    'unknown discovery has an explicit completeness diagnosis');
  Check(not HasRow(Data, $21001B00) and (Length(Data.Rows) = 9)
    and (Data.UnresolvedRows = 0), 'unselected unknown is not fabricated as target row or outside');
end;

procedure ExercisePartialWinner(const Graph: IwbReadSetTestGraph);
var
  Files: TArray<IwbFile>;
  Host: IxeReadSetHost;
  Tail, ActualWinner: IwbMainRecord;
  Request: TxeReadSetRequest;
  Before, After, OtherCell: TxeOwnedReadSet;
  Row: TxeOwnedReadSetRow;
  FoundPartialSource: Boolean;
begin
  try
    Trace('partial/create-real-definition-and-terminal-override');
    Tail := Graph.AddPartialTail;
    Check(Tail.IsPartialForm, 'FIRST check: actual native getter recognizes partial-capable definition AND flag');
    Check(not Tail.IsInitiallyDisabled and not Tail.IsDeleted, 'terminal native flags differ from previous winner');
    ActualWinner := Tail.WinningOverride;
    Check((ActualWinner <> Tail) and (ActualWinner._File.FileName = 'memory-b.esp'),
      'actual native WinningOverride skips the terminal partial record');
    Files := Graph.GetFiles; Host := TAdmissionDouble.Create; Request := RequestFor(Graph);
    Trace('partial/collect-while-native-tail-is-partial');
    Graph.ArmPinObservation;
    Before := xeAcquireOwnedReadSet(Files, Request, Host);
    Check(Graph.PinObservation, 'partial tail participates in global pre-discovery pins');
    Check(Before.Complete and (Before.UniqueReferences = 9), 'selected population still complete');
    Row := FindRow(Before, $20001003);
    Check((Row.Outcome = 'member') and (Row.Winner.FileName = 'memory-b.esp')
      and Row.InitiallyDisabled and (FirstWord(Row.Fields[0]) = $40A00000),
      'collector uses preceding native winner payload/flags/membership');
    FoundPartialSource := False;
    for var Source in Row.Sources do
      if Source.Identity.FileName = 'memory-light.esl' then
        FoundPartialSource := Source.IsPartial and Source.CellResolved and (Source.CellID = $20000801);
    Check((Length(Row.Sources) = 4) and FoundPartialSource, 'terminal partial provenance retained in complete selected chain');
    Trace('partial/clear-header-flag-counterfactual');
    Graph.ClearPartialTailFlag;
    Check(not Tail.IsPartialForm, 'actual native getter observes cleared header bit');
    ActualWinner := Tail.WinningOverride;
    Check(ActualWinner = Tail, 'clearing only partial flag changes actual native winner');
    After := xeAcquireOwnedReadSet(Files, Request, Host);
    Row := FindRow(After, $20001003);
    Check(After.Complete and (Row.Outcome = 'moved-out')
      and (Row.Winner.FileName = 'memory-light.esl') and (Row.WinnerCellID = $20000801)
      and not Row.InitiallyDisabled, 'counterfactual changes selected membership and flags');
    Request.TargetFullID := $20000801;
    OtherCell := xeAcquireOwnedReadSet(Files, Request, Host);
    Row := FindRow(OtherCell, $20001003);
    Check(OtherCell.Complete and (Row.Outcome = 'member')
      and (FirstWord(Row.Fields[0]) = $41400000), 'new native winner has its own distinct DATA payload');
    Check(FindRow(Before, $20001003).Winner.FileName = 'memory-b.esp', 'prior owned winner remains unchanged');
  finally
    ActualWinner := nil; Tail := nil; Files := nil; Host := nil;
  end;
end;

procedure NativePartialWinner;
var
  Graph: IwbReadSetTestGraph;
begin
  // The native-reading frame (including compiler temporaries holding Tail or
  // Files) must finish before the owning frame can destroy borrowed buffers.
  // Keep this graph/group independent of all previous native test scenarios.
  Trace('partial/construct-independent-native-graph');
  Graph := wbCreateReadSetTestGraph(False);
  try
    ExercisePartialWinner(Graph);
  finally
    Graph := nil;
  end;
end;

procedure OwnedMutation;
var
  Graph: IwbReadSetTestGraph;
  Files: TArray<IwbFile>;
  Host: IxeReadSetHost;
  Request: TxeReadSetRequest;
  First, Second, Third: TxeOwnedReadSet;
  Seal: string;
begin
  Trace('native/two-payload-changes-same-already-dirty-file');
  Graph := wbCreateReadSetTestGraph(False); Files := Graph.GetFiles;
  Host := TAdmissionDouble.Create; Request := RequestFor(Graph);
  First := xeAcquireOwnedReadSet(Files, Request, Host); Seal := Provisional(First);
  Graph.ChangeOwnedPayload($40000000);
  Check(Graph.DirtyFileCount = 1, 'one native fixture dirty flag');
  Second := xeAcquireOwnedReadSet(Files, Request, Host);
  Graph.ChangeOwnedPayload($40400000);
  Check(Graph.DirtyFileCount = 1, 'second change is not a new dirty file/generation');
  Third := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(FirstWord(FindRow(Second, Graph.GetMutableID).Fields[0]) = $40000000, 'second acquisition current bytes');
  Check(FirstWord(FindRow(Third, Graph.GetMutableID).Fields[0]) = $40400000, 'third acquisition current bytes');
  Files := nil; Graph := nil;
  Check(Provisional(First) = Seal, 'first owned readset unchanged after source modification/release');
end;

procedure AdmissionAndBudgets;
var
  Graph: IwbReadSetTestGraph;
  Files: TArray<IwbFile>;
  HostObject: TAdmissionDouble;
  Host: IxeReadSetHost;
  Request: TxeReadSetRequest;
  Data: TxeOwnedReadSet;
  BeforeEnters, BeforeLeaves: Integer;
begin
  Trace('host-doubles/admission-budgets-exception-finally');
  Graph := wbCreateReadSetTestGraph(False); Files := Graph.GetFiles;
  HostObject := TAdmissionDouble.Create; Host := HostObject; Request := RequestFor(Graph);
  Data := xeAcquireOwnedReadSet(Files, Request, nil);
  Check(Data.StopReason = 'host_unqualified', 'no invented host qualification');
  for var Busy in TArray<string>.Create('loader_busy', 'script_busy', 'long_action_busy') do begin
    HostObject.BusyReason := Busy; BeforeEnters := Enters;
    Data := xeAcquireOwnedReadSet(Files, Request, Host);
    Check(not Data.Complete and (Data.StopReason = Busy) and (Enters = BeforeEnters), 'busy double refused before lock');
  end;
  HostObject.BusyReason := '';
  HostObject.BusyInsideScope := True;
  BeforeEnters := Enters; BeforeLeaves := Leaves;
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(not Data.Complete and (Data.StopReason = 'loader_busy') and (Depth = 0)
    and (Enters = BeforeEnters + 1) and (Leaves = BeforeLeaves + 1), 'recheck refusal exits nonpump scope');
  HostObject.BusyInsideScope := False;
  for var Kind in TArray<string>.Create('files', 'visits', 'candidates', 'ancestry', 'fields', 'owned', 'payload') do begin
    Request := RequestFor(Graph);
    if Kind = 'files' then Request.Budget.MaxFiles := 1;
    if Kind = 'visits' then Request.Budget.MaxRecordVisits := 1;
    if Kind = 'candidates' then Request.Budget.MaxCandidates := 1;
    if Kind = 'ancestry' then Request.Budget.MaxAncestrySteps := 1;
    if Kind = 'fields' then Request.Budget.MaxFieldVisits := 1;
    if Kind = 'owned' then Request.Budget.MaxOwnedBytes := 1;
    if Kind = 'payload' then Request.Budget.MaxPayloadBytes := 1;
    BeforeEnters := Enters; BeforeLeaves := Leaves;
    Data := xeAcquireOwnedReadSet(Files, Request, Host);
    Check(not Data.Complete and (Pos('budget', Data.StopReason) > 0), 'explicit budget incomplete: ' + Kind);
    if (Kind = 'payload') or (Kind = 'fields') then begin
      Check(Length(Data.Rows) = 1, 'mid-row budget retains only the actual active row');
      Check((Data.Rows[0].FullID = $20001000) and not Data.FieldsComplete,
        'active row identity and incomplete field state survive budget failure');
    end;
    Check((Depth = 0) and (Enters > BeforeEnters)
      and (Enters - BeforeEnters = Leaves - BeforeLeaves), 'budget/nested native nonpump finally');
  end;
  Request := RequestFor(Graph); Request.DataPaths[0] := 'Position';
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(Data.Complete and not Data.FieldsComplete and (Data.FieldsUnsupported > 0), 'unsupported field is explicit status');
  Request := RequestFor(Graph); Request.DataPaths[0] := 'Position\X\not-a-child';
  Data := xeAcquireOwnedReadSet(Files, Request, Host);
  Check(FindRow(Data, Graph.GetMutableID).Fields[0].State = 'missing', 'never reuse a prefix leaf for an invalid suffix');
  HostObject.ThrowInsideScope := True;
  BeforeEnters := Enters; BeforeLeaves := Leaves;
  Data := xeAcquireOwnedReadSet(Files, RequestFor(Graph), Host);
  Check(not Data.Complete and (Data.StopReason = 'native_exception'), 'exception preserved as incomplete');
  Check((Depth = 0) and (Enters = BeforeEnters + 1) and (Leaves = BeforeLeaves + 1), 'exception nonpump finally');
end;

function RunReadSetTests(const Report: TxeTestFailureReporter): Integer;
var
  Failed: Integer;
  OldLock, OldUnlock: TIntegerFunction;
  OldMode: TwbGameMode;
  OldComplex: Boolean;
  OldRecordSize: Integer;

  procedure Group(const Name: string; const Action: TProc);
  var
    BeforeRegistry: TNativeRegistrySnapshot;
    GroupFailed: Boolean;
  begin
    Trace(Name);
    BeforeRegistry := CaptureNativeRegistry;
    GroupFailed := False;
    try
      Action(); Check(Depth = 0, 'scope depth returned to zero');
    except
      on E: EAccessViolation do raise;
      on E: EInvalidPointer do raise;
      on E: Exception do begin
        // Report constructor/setup failure FIRST. A separate registry finding
        // must never overwrite it with a cleanup/secondary exception.
        GroupFailed := True; Report(E, ExceptAddr);
      end;
    end;
    try
      CheckNativeRegistryUnchanged(BeforeRegistry);
      Writeln('PASS native-registry-unchanged group=', Name); Flush(Output);
    except
      on E: Exception do begin GroupFailed := True; Report(E, ExceptAddr); end;
    end;
    if GroupFailed then Inc(Failed)
    else begin
      Writeln('PASS readset-group=', Name); Flush(Output);
    end;
  end;
begin
  Failed := 0;
  OldLock := wbLockProcessMessages; OldUnlock := wbUnLockProcessMessages;
  OldMode := wbGameMode; OldComplex := wbComplexFileFileID;
  OldRecordSize := wbSizeOfMainRecordStruct;
  wbGameMode := gmSF1; wbComplexFileFileID := False;
  wbSizeOfMainRecordStruct := wbReadSetTestHeaderSize;
  wbLockProcessMessages := LockDouble; wbUnLockProcessMessages := UnlockDouble;
  try
    Group('native graph', NativeGraph);
    Group('exact namespace/unresolved', ExactIdentityAndUnresolved);
    Group('owned values/source changes', OwnedMutation);
    Group('native partial winner', NativePartialWinner);
    Group('host doubles/explicit budgets', AdmissionAndBudgets);
  finally
    wbLockProcessMessages := OldLock; wbUnLockProcessMessages := OldUnlock;
    wbGameMode := OldMode; wbComplexFileFileID := OldComplex;
    wbSizeOfMainRecordStruct := OldRecordSize;
  end;
  Writeln('SUMMARY readsetGroupsFailed=', Failed, ' scopeEnters=', Enters, ' scopeLeaves=', Leaves);
  Flush(Output); Result := Failed;
end;

end.
