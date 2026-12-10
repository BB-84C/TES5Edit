{ WB_READSET_SF1_TESTS only. DefineSF1/wbInitRecords run in the separate console
  process BEFORE this suite. Targets use registered production definitions,
  including their real AddInfo callbacks and compound/VMAD declarations.
  Only surrounding files/groups are owned in-memory scaffolding: no plugin IO,
  resource loading, MainForm, or registry-unchanged claim belongs to this suite. }

var
  SF1CurrentCase: string;

function wbReadSetSF1CurrentCase: string;
begin Result := SF1CurrentCase; end;

procedure SF1Trace(const Name: string);
begin
  SF1CurrentCase := Name; Writeln('CASE sf1-production/', Name); Flush(Output);
end;

function SF1Def(const Sig: TwbSignature): IwbMainRecordDef;
var
  Registered: PwbMainRecordDef;
begin
  ColdCheck(wbFindRecordDef(Sig, Registered), 'registered production definition exists: ' + string(Sig));
  Result := Registered^;
end;

function SF1Concat(const A, B: TBytes): TBytes;
begin
  SetLength(Result, Length(A) + Length(B));
  if Length(A) > 0 then Move(A[0], Result[0], Length(A));
  if Length(B) > 0 then Move(B[0], Result[Length(A)], Length(B));
end;

procedure SF1ResetCounters;
begin
  ReadTestInitCalls := 0; ReadTestRequiredAssignCalls := 0;
  ReadTestAfterLoadCalls := 0; SF1VMADInitCalls := 0;
  wbReadSetSF1AddInfoCalls := 0;
end;

procedure SF1Append(var Bytes: TBytes; const Sig: TwbSignature; const Payload: TBytes);
var
  P: Integer;
begin
  ColdCheck(Length(Payload) <= High(Word), 'short native subrecord fixture');
  P := Length(Bytes); SetLength(Bytes, P + TwbSubRecordHeaderStruct.SizeOf + Length(Payload));
  PwbSubRecordHeaderStruct(@Bytes[P]).srsSignature := Sig;
  PwbSubRecordHeaderStruct(@Bytes[P]).srsDataSize := Length(Payload);
  if Length(Payload) > 0 then Move(Payload[0], Bytes[P + TwbSubRecordHeaderStruct.SizeOf], Length(Payload));
end;

function SF1Record(const Graph: TReadSetGraph; const Payload: TBytes;
  const Def: IwbMainRecordDef; Compressed: Boolean = False): TwbMainRecord;
begin
  // The target and every TES4 header retain real registered definitions.
  // Surrounding warm neighbours deliberately remain the accepted graph scaffold.
  for var FileRef in Graph.FFiles do
    (((FileRef.Elements[0] as IwbMainRecord) as TObject) as TwbMainRecord).mrDef := SF1Def('TES4');
  Result := MakeColdRecord(Graph, Payload, Compressed, Def);
end;

procedure SF1CheckPreserved(const Rec: TwbMainRecord; const Before: TBytes);
var
  After: TBytes;
begin
  After := ColdSerializedCopy(Rec);
  ColdCheck((Length(Before) = Length(After)) and CompareMem(@Before[0], @After[0], Length(Before)),
    'production serialized header/payload byte-exact');
  ColdCheck((ReadTestRequiredAssignCalls = 0) and (wbReadSetSF1AddInfoCalls = 0),
    'no default Assign or production AddInfo callback');
  ColdCheck(not Assigned(ReadInitGuard) and not Assigned(ReadInitExecutingRecord), 'guard/execution scope restored');
end;

procedure SF1SixBits(const Rec: TwbMainRecord);
const
  Paths: array[0..5] of string = ('Position\X', 'Position\Y', 'Position\Z',
    'Rotation\X', 'Rotation\Y', 'Rotation\Z');
var
  Data, Leaf: IwbElement;
  Container: IwbContainer;
  Pins: TList<IwbContainerElementRef>;
  Snapshot: TwbLeafPayloadSnapshot;
  Reason: string;
  Bits: Cardinal;
begin
  ColdCheck(wbTryGetReadMaterializationData(Rec, Data, Reason), Reason);
  Pins := TList<IwbContainerElementRef>.Create;
  try
    for var I := 0 to High(Paths) do begin
      Leaf := nil; Container := nil; Pins.Clear;
      Container := Data as IwbContainer;
      // Same static-name/pin walk as the collector: no display fallback and
      // each lazy ancestor stays pinned until stable-leaf copying is complete.
      for var Part in Paths[I].Split(['\']) do begin
        Pins.Add(Container as IwbContainerElementRef); Leaf := nil;
        for var J := 0 to Container.ElementCount - 1 do
          if Assigned(Container.Elements[J].Def) and (Container.Elements[J].Def.Name = Part) then begin
            Leaf := Container.Elements[J]; Break;
          end;
        ColdCheck(Assigned(Leaf), 'registered DATA declaration path exists');
        Container := nil; Supports(Leaf, IwbContainer, Container);
      end;
      Pins.Add(Leaf as IwbContainerElementRef);
      ColdCheck(wbTryCopyStableLeafPayload(Leaf, 4, Snapshot, Reason), Reason);
      ColdCheck(Length(Snapshot.Payload) = 4, 'actual DATA static float width');
      Move(Snapshot.Payload[0], Bits, 4);
      ColdCheck(Bits = $3F000000 + Cardinal(I), 'all six stored f32 bits, including angle storage');
    end;
  finally Leaf := nil; Container := nil; Pins.Free; end;
end;

procedure SF1Valid;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Before: TBytes;
  Diagnostic: TwbReadMaterialization;
begin
  SF1Trace('registered-REFR-NAME-DATA-six-raw-f32');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := SF1Record(Graph, ColdPayload(True, True), SF1Def('REFR'));
  Before := ColdSerializedCopy(Rec); SF1ResetCounters;
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), Diagnostic.Reason);
  ColdCheck(Diagnostic.WasCold and (ReadTestInitCalls = 1), 'positive reaches real cold native initializer');
  SF1SixBits(Rec);
  ColdCheck(not Assigned(ColdMember(Rec, 'XSCL')), 'optional XSCL remains absent');
  SF1CheckPreserved(Rec, Before);
end;

procedure SF1DeferredAndCompound;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Payload, Before, Raw: TBytes;
  Diagnostic: TwbReadMaterialization;
  Def: IwbMainRecordDef;
  Calls: Integer;
  VMAD: TwbSubRecord;
begin
  SF1Trace('registered-deferred-VMAD-and-safe-RStruct-native-XXXX');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Calls := 0;
  Def := wbReadSetSF1CloneAfterLoad(SF1Def('REFR'), 'VMAD',
    procedure(const Element: IwbElement) begin Inc(Calls); end);
  Payload := nil;
  // Valid empty-script production VMAD: ushort version/object format/count.
  // Main Init must NOT decode it; the explicit post-read control below does.
  SF1Append(Payload, 'VMAD', TBytes.Create(6, 0, 2, 0, 0, 0));
  Raw := ColdPayload(True, False); Payload := SF1Concat(Payload, Raw);
  SF1Append(Payload, 'XDTS', TBytes.Create(0));
  SF1Append(Payload, 'XDTF', TBytes.Create(0, 0, 0, 0, 0, 0, 0, 0));
  // Native extended-size handling must consume XXXX rather than a second parser.
  SF1Append(Payload, 'XXXX', TBytes.Create(24, 0, 0, 0));
  Raw := ColdPayload(False, True);
  PwbSubRecordHeaderStruct(@Raw[0]).srsDataSize := 0;
  Payload := SF1Concat(Payload, Raw);
  Rec := SF1Record(Graph, Payload, Def); Before := ColdSerializedCopy(Rec); SF1ResetCounters;
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), Diagnostic.Reason);
  ColdCheck((SF1VMADInitCalls = 0) and (Calls = 0), 'VMAD lazy native Init and callback both deferred');
  var CompoundFound := False;
  for var Internal in Rec.cntElements do
    if ((Internal as IwbElement) as TObject).ClassType = TwbSubRecordStruct then CompoundFound := True;
  ColdCheck(CompoundFound and not Assigned(ColdMember(Rec, 'XXXX')), 'real compound created and native XXXX consumed');
  SF1SixBits(Rec);
  ColdCheck((SF1VMADInitCalls = 0) and (Calls = 0), 'DATA accessor does not initialize unrelated VMAD');
  SF1CheckPreserved(Rec, Before);
  VMAD := ColdMember(Rec, 'VMAD'); ColdCheck(Assigned(VMAD), 'VMAD retained');
  VMAD.DoInit(False);
  ColdCheck((SF1VMADInitCalls = 1) and (Calls = 1), 'unguarded control proves deferred callback is live');
end;

procedure SF1RequiredRetry(IncludeName, IncludeData, Compressed: Boolean);
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Diagnostic: TwbReadMaterialization;
  Payload, Before, CompressedPayload: TBytes;
  Input: TBytesStream;
  Output: TMemoryStream;
  Declared: Cardinal;
  Base, Data: Pointer;
begin
  SF1Trace('registered-required-rollback-legacy/' + IntToStr(Ord(IncludeName))
    + IntToStr(Ord(IncludeData)) + IntToStr(Ord(Compressed)));
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Payload := ColdPayload(IncludeName, IncludeData);
  if Compressed then begin
    Input := TBytesStream.Create(Payload); Output := TMemoryStream.Create;
    try
      ZCompressStream(Input, Output); SetLength(CompressedPayload, 4 + Output.Size);
      Declared := Length(Payload); Move(Declared, CompressedPayload[0], 4);
      if Output.Size > 0 then Move(Output.Memory^, CompressedPayload[4], Output.Size);
      Payload := CompressedPayload;
    finally Output.Free; Input.Free; end;
  end;
  Rec := SF1Record(Graph, Payload, SF1Def('REFR'), Compressed);
  Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr; Before := ColdSerializedCopy(Rec); SF1ResetCounters;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), 'actual required member missing');
  ColdCheck((Diagnostic.Reason = 'missing_required_members') and (Length(Diagnostic.MissingSignatures) = 1), Diagnostic.Reason);
  if IncludeName then ColdCheck(Diagnostic.MissingSignatures[0] = 'DATA', 'actual DATA requirement')
  else ColdCheck(Diagnostic.MissingSignatures[0] = 'NAME', 'actual NAME requirement');
  ColdCheck((ReadTestInitCalls = 1) and (ReadTestAfterLoadCalls = 0), 'reject after native parse before main AfterLoad');
  CheckColdRestored(Rec, Base, Data); SF1CheckPreserved(Rec, Before);
  ColdCheck(Graph.DirtyFileCount = 0, 'guarded rejection does not dirty files');
  Rec.GetElementCount;
  ColdCheck((ReadTestRequiredAssignCalls > 0) and Assigned(ColdMember(Rec, 'NAME'))
    and Assigned(ColdMember(Rec, 'DATA')), 'same record legacy repair works after cold/compressed rollback');
end;

procedure SF1ReachedCallback;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Payload, Before: TBytes;
  Diagnostic: TwbReadMaterialization;
  Calls: Integer;
  Def: IwbMainRecordDef;
  Base, Data: Pointer;
begin
  SF1Trace('registered-reached-RStruct-AfterLoad-rejected-before-call');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Calls := 0;
  Def := wbReadSetSF1CloneAfterLoad(SF1Def('REFR'), 'XDTS',
    procedure(const Element: IwbElement) begin Inc(Calls); end);
  Payload := ColdPayload(True, False);
  SF1Append(Payload, 'XDTS', TBytes.Create(0));
  SF1Append(Payload, 'XDTF', TBytes.Create(0, 0, 0, 0, 0, 0, 0, 0));
  Payload := SF1Concat(Payload, ColdPayload(False, True));
  Rec := SF1Record(Graph, Payload, Def); Before := ColdSerializedCopy(Rec);
  Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr; SF1ResetCounters;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), 'reached unknown compound callback refused');
  ColdCheck((Diagnostic.Reason = 'reached_afterload_callback') and (ReadTestInitCalls = 1)
    and (Calls = 0), 'not blanket preflight: native parse reaches callback site, not callback body');
  CheckColdRestored(Rec, Base, Data); SF1CheckPreserved(Rec, Before);
  Rec.GetElementCount;
  ColdCheck(Calls = 1, 'same callback executes on ordinary unguarded legacy path');
end;

procedure SF1Malformed;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Payload, Before: TBytes;
  Diagnostic: TwbReadMaterialization;
  Base, Data: Pointer;
begin
  for var CaseIndex := 0 to 2 do begin
    SF1Trace('registered-malformed-before-display/' + IntToStr(CaseIndex));
    Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
    Payload := ColdPayload(True, True);
    case CaseIndex of
      0: SF1Append(Payload, 'ZZZZ', nil);
      1: begin SF1Append(Payload, 'XXXX', TBytes.Create(24, 0, 0)); SF1Append(Payload, 'DATA', nil); end;
      2: Payload := SF1Concat(Payload, TBytes.Create(1, 2, 3));
    end;
    Rec := SF1Record(Graph, Payload, SF1Def('REFR')); Before := ColdSerializedCopy(Rec);
    Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr; SF1ResetCounters;
    ColdCheck(not wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), 'malformed production record rejected');
    case CaseIndex of
      0: ColdCheck(Diagnostic.Reason = 'native_parse_error', Diagnostic.Reason);
      1: ColdCheck(Diagnostic.Reason = 'malformed_XXXX_payload', Diagnostic.Reason);
      2: ColdCheck(Diagnostic.Reason = 'malformed_subrecord_header', Diagnostic.Reason);
    end;
    CheckColdRestored(Rec, Base, Data); SF1CheckPreserved(Rec, Before);
    Rec := nil; Owner := nil;
  end;
end;

procedure SF1Cell;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Payload, Before: TBytes;
  Diagnostic: TwbReadMaterialization;
begin
  SF1Trace('registered-CELL-AddInfo-does-not-disqualify');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Payload := nil;
  SF1Append(Payload, 'DATA', TBytes.Create(1, 0, 0, 0));
  SF1Append(Payload, 'LTMP', TBytes.Create(0, 0, 0, 0));
  Rec := SF1Record(Graph, Payload, SF1Def('CELL'));
  Rec.mrStruct.mrsSignature := 'CELL'; Before := ColdSerializedCopy(Rec); SF1ResetCounters;
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), Diagnostic.Reason);
  ColdCheck(Diagnostic.WasCold and (ReadTestInitCalls = 1), 'real registered CELL initializer');
  SF1CheckPreserved(Rec, Before);
end;

function wbRunReadSetSF1CoreTests(const Report: TProc<Exception, Pointer>): Integer;
var
  Failed: Integer;
  procedure Group(const Name: string; const Action: TProc);
  begin
    SF1Trace(Name);
    try Action(); Writeln('PASS sf1-production-group=', Name); Flush(Output);
    except
      on E: EAccessViolation do raise;
      on E: EInvalidPointer do raise;
      on E: Exception do begin Inc(Failed); Report(E, ExceptAddr); end;
    end;
  end;
begin
  Failed := 0;
  ColdCheck((wbGameMode = gmSF1) and not wbComplexFileFileID
    and (wbSizeOfMainRecordStruct = 24) and Assigned(wbMainRecordHeader), 'owned actual DefineSF1 context');
  ColdCheck(not wbEditAllowed and wbAllowInternalEdit, 'normal consent-false/internal-edit policy unchanged');
  Group('actual REFR six bits', SF1Valid);
  Group('actual CELL', SF1Cell);
  Group('deferred VMAD/compound/XXXX', SF1DeferredAndCompound);
  Group('missing NAME', procedure begin SF1RequiredRetry(False, True, False); end);
  Group('missing DATA', procedure begin SF1RequiredRetry(True, False, False); end);
  Group('compressed missing DATA', procedure begin SF1RequiredRetry(True, False, True); end);
  Group('reached unsafe callback', SF1ReachedCallback);
  Group('malformed pre-display', SF1Malformed);
  Result := Failed;
end;
