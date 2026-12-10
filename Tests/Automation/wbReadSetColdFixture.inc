{ WB_READSET_HOST_TESTS only, inside the real wbImplementation private scope.
  Reuses accepted native file/header/pin ownership; never writes plugin files.
  Skips file-loader/record ScanData setup, NOT TwbMainRecord.Init under test. }

var
  ColdCurrentCase: string;

procedure ColdTrace(const Name: string);
begin
  ColdCurrentCase := Name; Writeln('CASE core-cold/', Name); Flush(Output);
end;

function wbReadSetColdCurrentCase: string;
begin Result := ColdCurrentCase; end;

procedure ColdCheck(Value: Boolean; const Description: string);
begin
  if not Value then raise Exception.Create('Native cold readset: ' + Description);
end;

function ColdPayload(IncludeName, IncludeData: Boolean): TBytes;
var
  P: Integer;
  Bits: Cardinal;
begin
  SetLength(Result, Ord(IncludeName) * (TwbSubRecordHeaderStruct.SizeOf + 4)
    + Ord(IncludeData) * (TwbSubRecordHeaderStruct.SizeOf + 24));
  P := 0;
  if IncludeName then begin
    PwbSubRecordHeaderStruct(@Result[P]).srsSignature := 'NAME';
    PwbSubRecordHeaderStruct(@Result[P]).srsDataSize := 4;
    Inc(P, TwbSubRecordHeaderStruct.SizeOf);
    Bits := $00003001; Move(Bits, Result[P], 4); Inc(P, 4);
  end;
  if IncludeData then begin
    PwbSubRecordHeaderStruct(@Result[P]).srsSignature := 'DATA';
    PwbSubRecordHeaderStruct(@Result[P]).srsDataSize := 24;
    Inc(P, TwbSubRecordHeaderStruct.SizeOf);
    for var I := 0 to 5 do begin Bits := $3F000000 + Cardinal(I); Move(Bits, Result[P + 4 * I], 4); end;
  end;
end;

function ColdDefinition: IwbMainRecordDef;
var
  DataDef: IwbSubRecordDef;
begin
  DataDef := wbInterface.wbStruct(StrToSignature('DATA'), 'Data', [
    wbInterface.wbStruct('Position', [wbFloat('X'), wbFloat('Y'), wbFloat('Z')]),
    wbInterface.wbStruct('Rotation', [wbFloat('X'), wbFloat('Y'), wbFloat('Z')])], cpNormal, True);
  Result := wbCreateReadSetRecordDef(StrToSignature('REFR'), 'Cold fixture reference', nil, [
    wbFormID(StrToSignature('NAME'), 'Base', cpNormal, True), DataDef,
    wbFloat(StrToSignature('XSCL'), 'Scale')]);
end;

function MakeColdRecord(const Graph: TReadSetGraph; const Payload: TBytes;
  Compressed: Boolean = False; const Definition: IwbMainRecordDef = nil): TwbMainRecord;
var
  Bytes: TBytes;
  Header: PwbMainRecordStruct;
  Parent: IwbContainer;
  UsedDef: IwbMainRecordDef;
begin
  Bytes := Graph.Buffer(wbSizeOfMainRecordStruct + Length(Payload));
  Header := PwbMainRecordStruct(@Bytes[0]);
  Header.mrsSignature := 'REFR'; Header.mrsDataSize := Length(Payload);
  Header.mrsFormID^ := TwbFormID.FromCardinal($01001C00);
  Header.mrsVersion^ := 576;
  Header.mrsFlags.SetCompressed(Compressed);
  if Length(Payload) > 0 then Move(Payload[0], Bytes[wbSizeOfMainRecordStruct], Length(Payload));
  Parent := Graph.Group(Graph.Group(Graph.FFiles[1], 6, $00000800), 9, $00000800);
  UsedDef := Definition; if not Assigned(UsedDef) then UsedDef := ColdDefinition;
  Result := TwbMainRecord.CreateReadSetFixture(Parent, Header, UsedDef);
  Graph.FPins.Add(Result as IwbContainerElementRef);
  // Describe a loader-retained serialized record with NO materialized children.
  // The warm parent-attachment constructor is reused solely for safe setup.
  Result.dcEndPtr := PByte(Header) + Length(Bytes);
  Result.dcDataBasePtr := PByte(Header) + wbSizeOfMainRecordStruct;
  Result.dcDataEndPtr := Result.dcEndPtr;
  Result.cntStates := Result.cntStates - [csInit, csInitOnce, csInitDone, csSortedBySortOrder];
  ColdCheck(Length(Result.cntElements) = 0, 'cold fixture has no prebuilt children');
  Graph.FRecords.Add(Result); Graph.IndexFiles;
end;

function wbCreateReadSetColdGraph(IncludeName, IncludeData: Boolean; out ColdID: Cardinal): IwbReadSetTestGraph;
var
  Graph: TReadSetGraph;
begin
  Result := wbCreateReadSetTestGraph(False);
  Graph := (Result as TObject) as TReadSetGraph;
  MakeColdRecord(Graph, ColdPayload(IncludeName, IncludeData));
  ColdID := $21001C00;
end;

function ColdMember(const Rec: TwbMainRecord; const Signature: TwbSignature): TwbSubRecord;
begin
  for var Internal in Rec.cntElements do begin
    var Obj := (Internal as IwbElement) as TObject;
    if (Obj.ClassType = TwbSubRecord) and (TwbSubRecord(Obj).GetSignature = Signature) then
      Exit(Obj as TwbSubRecord);
  end;
  Result := nil;
end;

function ColdSerializedCopy(const Rec: TwbMainRecord): TBytes;
begin
  SetLength(Result, wbSizeOfMainRecordStruct + Rec.mrStruct.mrsDataSize);
  if Length(Result) > 0 then Move(Rec.dcBasePtr^, Result[0], Length(Result));
end;

procedure CheckColdRestored(const Rec: TwbMainRecord; Base, Data: Pointer);
begin
  ColdCheck(Rec.dcBasePtr = Base, 'original serialized header pointer restored');
  ColdCheck(Rec.dcDataBasePtr = Data, 'original payload pointer restored');
  ColdCheck(Length(Rec.cntElements) = 0, 'failed parse children released');
  ColdCheck(Rec.cntStates * [csInit, csInitOnce, csInitDone, csInitializing, csReseting] = [], 'no poisoned init flags');
  ColdCheck(not (mrsQuickInitDone in Rec.mrStates), 'quick-init cache restored');
  ColdCheck(not Assigned(ReadInitGuard), 'scoped guard restored');
end;

procedure ColdRequiredAndRetry(IncludeName, IncludeData: Boolean);
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Diagnostic: TwbReadMaterialization;
  Base, Data: Pointer;
begin
  ColdTrace('required-rejection-and-unguarded-legacy-retry/' + IntToStr(Ord(IncludeName)) + IntToStr(Ord(IncludeData)));
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := MakeColdRecord(Graph, ColdPayload(IncludeName, IncludeData));
  Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr;
  ReadTestRequiredAssignCalls := 0; ReadTestAfterLoadCalls := 0;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), 'missing native accepted member rejected');
  ColdCheck(Diagnostic.Reason = 'missing_required_members', Diagnostic.Reason);
  ColdCheck(Length(Diagnostic.MissingSignatures) = 1, 'one actual required declaration absent');
  if not IncludeName then ColdCheck(Diagnostic.MissingSignatures[0] = 'NAME', 'missing NAME')
  else ColdCheck(Diagnostic.MissingSignatures[0] = 'DATA', 'missing DATA');
  ColdCheck((ReadTestRequiredAssignCalls = 0) and (ReadTestAfterLoadCalls = 0), 'no AfterLoad/default Assign before rejection');
  ColdCheck(Graph.DirtyFileCount = 0, 'read rejection does not create dirty files');
  CheckColdRestored(Rec, Base, Data);
  // Exercise the REAL unguarded getter/repair, with its original internal-edit
  // permission still enabled, not a global flag switched to hide the hazard.
  ColdCheck(not wbEditAllowed and wbAllowInternalEdit, 'owned process keeps normal consent-false/internal-edit policy');
  Rec.GetElementCount;
  ColdCheck((ReadTestRequiredAssignCalls > 0) and Assigned(ColdMember(Rec, 'NAME'))
    and Assigned(ColdMember(Rec, 'DATA')), 'legacy getter still repairs after failed guarded attempt');
end;

procedure ColdValidWarmAndPin;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Diagnostic: TwbReadMaterialization;
  NativePin, DataPin: IwbContainerElementRef;
  Before, After: TBytes;
  BeforeCount: Integer;
  Data: TwbSubRecord;
  Bits: Cardinal;
begin
  ColdTrace('pure-cold-pin-real-init-and-warm-dirty');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := MakeColdRecord(Graph, ColdPayload(True, True));
  Before := ColdSerializedCopy(Rec);
  ReadTestInitCalls := 0; ReadTestAfterLoadCalls := 0; ReadTestRequiredAssignCalls := 0;
  Graph.ArmPinObservation;
  NativePin := Rec as IwbContainerElementRef; NativePin := nil;
  ColdCheck((ReadTestInitCalls = 0) and (Graph.LookupCount = 0)
    and not (csInit in Rec.cntStates), 'real cold element-ref pin does not init or lookup');
  BeforeCount := Graph.FFiles[0].RecordCount;
  ColdCheck(Assigned(Graph.FFiles[0].ContainedRecordByLoadOrderFormID[TwbFormID.FromCardinal(Graph.GetTargetID), True]), 'native lookup control');
  ColdCheck(Graph.FFiles[0].RecordCount = BeforeCount - 1, 'lookup, not pin, compacts actual native hole');
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), Diagnostic.Reason);
  ColdCheck(Diagnostic.WasCold and (ReadTestInitCalls = 1) and (ReadTestRequiredAssignCalls = 0), 'real Init ran without synthesis');
  After := ColdSerializedCopy(Rec);
  ColdCheck(CompareMem(@Before[0], @After[0], Length(Before)), 'original serialized bytes preserved');
  ColdCheck(not Assigned(ColdMember(Rec, 'XSCL')), 'optional XSCL not invented');
  Data := ColdMember(Rec, 'DATA'); DataPin := Data as IwbContainerElementRef; Data.DoInit(False);
  Bits := $40400000; Move(Bits, Data.dcDataBasePtr^, 4);
  Include(Rec.eStates, esModified); Include(Rec.eStates, esUnsaved);
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic) and not Diagnostic.WasCold, 'warm dirty is not reset');
  ColdCheck(PCardinal(Data.dcDataBasePtr)^ = Bits, 'held child storage/edit retained');
  ColdCheck((esModified in Rec.eStates) and (esUnsaved in Rec.eStates), 'dirty flags retained');
  DataPin := nil;
end;

procedure ColdFailurePaths;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Diagnostic: TwbReadMaterialization;
  Base, Data: Pointer;
  Callback: TwbAfterLoadCallback;
  Calls: Integer;
begin
  ColdTrace('callback-rejection-and-native-exception-restore');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := MakeColdRecord(Graph, ColdPayload(True, True));
  Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr; Calls := 0;
  Callback := procedure(const Element: IwbElement) begin Inc(Calls); end;
  var OriginalDef := Rec.mrDef;
  // Unlocked SetAfterLoad mutates in place. A saved INTERFACE is not a backup.
  // Mutate a separately created native definition, then restore in finally.
  var CallbackDef := ColdDefinition;
  Rec.mrDef := CallbackDef.SetAfterLoad(Callback) as IwbMainRecordDef;
  try
    ColdCheck(not wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic) and (Calls = 0), 'unknown callback not executed');
  finally Rec.mrDef := OriginalDef; end;
  ReadTestInitCalls := 0;
  ReadTestRaiseInGuard := True;
  try ColdCheck(not wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), 'native parse injection fails closed');
  finally ReadTestRaiseInGuard := False; end;
  ColdCheck((ReadTestInitCalls = 1) and (Pos('native_init_exception:', Diagnostic.Reason) = 1),
    'fault injection reached REAL Native Init, not callback-unsupported preflight');
  CheckColdRestored(Rec, Base, Data);
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), 'same cold record retry succeeds');
end;

procedure ColdWarmOwnedPayload;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Data: TwbSubRecord;
  Pin: IwbContainerElementRef;
  Element: IwbElement;
  Diagnostic: TwbReadMaterialization;
  Reason: string;
  Base: Pointer;
begin
  ColdTrace('warm-owned-payload-does-not-require-current-serialized-header');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := MakeColdRecord(Graph, ColdPayload(True, True));
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), Diagnostic.Reason);
  Data := ColdMember(Rec, 'DATA'); Pin := Data as IwbContainerElementRef;
  // Explicit owned-buffer scaffold for the native editor storage state. No
  // serialized-header rewrite and no private class-layout reproduction.
  SetLength(Data.dcDataStorage, 24);
  Move(Data.dcDataBasePtr^, Data.dcDataStorage[0], 24);
  Data.dcDataBasePtr := @Data.dcDataStorage[0];
  Data.dcDataEndPtr := PByte(Data.dcDataBasePtr) + 24;
  Include(Data.dcFlags, dcfBasePtrInvalid);
  Include(Rec.eStates, esModified); Include(Rec.eStates, esUnsaved);
  Base := Data.dcDataBasePtr; ReadTestInitCalls := 0;
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic) and not Diagnostic.WasCold,
    'warm dirty record is not reconstructed');
  ColdCheck(wbTryGetReadMaterializationData(Rec, Element, Reason), Reason);
  ColdCheck((Element = (Data as IwbElement)) and (Data.dcDataBasePtr = Base)
    and (ReadTestInitCalls = 0), 'owned DATA remains accessible without replacing held storage');
end;

procedure ColdMalformedAndCompressed;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Raw, CompressedPayload: TBytes;
  Input: TBytesStream;
  Output: TMemoryStream;
  Diagnostic: TwbReadMaterialization;
  Base, Data: Pointer;
  Declared: Cardinal;
begin
  ColdTrace('compressed-declared-budget-and-malformed-storage');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Raw := ColdPayload(True, True); Input := TBytesStream.Create(Raw); Output := TMemoryStream.Create;
  try
    ZCompressStream(Input, Output);
    SetLength(CompressedPayload, 4 + Output.Size); Declared := Length(Raw);
    Move(Declared, CompressedPayload[0], 4); if Output.Size > 0 then Move(Output.Memory^, CompressedPayload[4], Output.Size);
  finally Output.Free; Input.Free; end;
  Rec := MakeColdRecord(Graph, CompressedPayload, True);
  ReadTestInitCalls := 0;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, Length(CompressedPayload), Diagnostic)
    and (Diagnostic.Reason = 'cold_record_budget') and (ReadTestInitCalls = 0), 'declared expanded bytes budget checked before native allocation');
  ColdCheck(wbTryMaterializeExistingMembers(Rec, 4096, Diagnostic), 'real native decompression/init');
  // Separate graph context for each malformed/retryable case.
  Rec := nil; Owner := nil;
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := MakeColdRecord(Graph, TBytes.Create(1, 2, 3));
  Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), 'truncated framing rejected');
  CheckColdRestored(Rec, Base, Data);
  Rec := nil; Owner := nil;
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  CompressedPayload := TBytes.Create(40, 0, 0, 0, $FF);
  Rec := MakeColdRecord(Graph, CompressedPayload, True); Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic)
    and (Diagnostic.Reason = 'decompression_failed'), 'malformed compressed stream does not become missing/default DATA');
  CheckColdRestored(Rec, Base, Data);
end;

procedure ColdIgnoredMember;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Diagnostic: TwbReadMaterialization;
begin
  ColdTrace('native-ignore-is-not-physical-absence');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := MakeColdRecord(Graph, ColdPayload(True, True));
  Rec.mrDef := Rec.mrDef.SetIgnoreList([StrToSignature('NAME')]);
  ReadTestRequiredAssignCalls := 0;
  ColdCheck(not wbTryMaterializeExistingMembers(Rec, 1024, Diagnostic), 'ignored required member is not accepted');
  ColdCheck((Length(Diagnostic.IgnoredSignatures) = 1) and (Diagnostic.IgnoredSignatures[0] = 'NAME')
    and (Length(Diagnostic.MissingSignatures) = 1) and (Diagnostic.MissingSignatures[0] = 'NAME'),
    'native PresentRecords minus required and ignored provenance both reported');
  ColdCheck(ReadTestRequiredAssignCalls = 0, 'ignored required member not repaired by reader');
end;

procedure ColdComplexMasterTables;
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Modules: TArray<PwbModuleInfo>;
  NativeFile: TwbFile;
  OldComplex: Boolean;
  ID: TwbFormID;
  RecordRef: IwbMainRecord;
begin
  ColdTrace('native-complex-mixed-master-tables');
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  OldComplex := wbComplexFileFileID; SetLength(Modules, 5);
  try
    for var I := 0 to 4 do begin
      New(Modules[I]);
      NativeFile := (Graph.FFiles[I] as TObject) as TwbFile;
      Modules[I].miName := NativeFile.flFileName;
      Modules[I].miFlags := [mfValid, mfHasFile, mfLoaded];
      Modules[I].miFile := NativeFile;
      Modules[I].miFileID := NativeFile.flLoadOrderFileID;
      if I = 3 then Include(Modules[I].miFlags, mfHasLightFlag);
      if I = 4 then Include(Modules[I].miFlags, mfHasMediumFlag);
      NativeFile.flModule := Modules[I];
    end;
    // Acyclic loaded order: master -> light -> medium -> A -> B. Full IDs are
    // independent of these ordinals. Each table mixes native module kinds.
    ((Graph.FFiles[3] as TObject) as TwbFile).flLoadOrder := 1;
    ((Graph.FFiles[4] as TObject) as TwbFile).flLoadOrder := 2;
    ((Graph.FFiles[1] as TObject) as TwbFile).flLoadOrder := 3;
    ((Graph.FFiles[2] as TObject) as TwbFile).flLoadOrder := 4;
    NativeFile := (Graph.FFiles[4] as TObject) as TwbFile;
    SetLength(NativeFile.flMasters, 2); NativeFile.flMasters[0] := Graph.FFiles[0]; NativeFile.flMasters[1] := Graph.FFiles[3];
    NativeFile := (Graph.FFiles[1] as TObject) as TwbFile;
    SetLength(NativeFile.flMasters, 3); NativeFile.flMasters[0] := Graph.FFiles[0];
    NativeFile.flMasters[1] := Graph.FFiles[3]; NativeFile.flMasters[2] := Graph.FFiles[4];
    NativeFile := (Graph.FFiles[2] as TObject) as TwbFile;
    SetLength(NativeFile.flMasters, 4); NativeFile.flMasters[0] := Graph.FFiles[3];
    NativeFile.flMasters[1] := Graph.FFiles[0]; NativeFile.flMasters[2] := Graph.FFiles[4]; NativeFile.flMasters[3] := Graph.FFiles[1];
    wbComplexFileFileID := True;
    for var Rec in Graph.FRecords do begin
      if (Rec.GetFile = Graph.FFiles[3]) and (Rec.GetFormID.ToCardinal = $01000900) then begin
        ID := TwbFormID.FromCardinal($900); ID.FileID := TwbFileID.CreateLight(0); Rec.mrStruct.mrsFormID^ := ID;
      end;
      if (Rec.GetFile = Graph.FFiles[4]) and (Rec.GetFormID.ToCardinal = $01000900) then begin
        ID := TwbFormID.FromCardinal($900); ID.FileID := TwbFileID.CreateMedium(0); Rec.mrStruct.mrsFormID^ := ID;
      end;
      Rec.mrFixedFormID := TwbFormID.Null; Rec.mrLoadOrderFormID := TwbFormID.Null;
      Exclude(Rec.mrStates, mrsIsInjectedChecked);
    end;
    Graph.IndexFiles;
    ID := TwbFormID.FromCardinal($1900); ID.FileID := TwbFileID.CreateFull(1);
    ColdCheck(Graph.FFiles[2].FileFormIDtoLoadOrderFormID(ID, False).ToCardinal = $21001900, 'native full subtable, not combined ordinal');
    ID := TwbFormID.FromCardinal($900); ID.FileID := TwbFileID.CreateLight(0);
    ColdCheck(Graph.FFiles[1].FileFormIDtoLoadOrderFormID(ID, False).ToCardinal = Cardinal($FE007900), 'native light master subtable');
    ID.FileID := TwbFileID.CreateMedium(0);
    ColdCheck(Graph.FFiles[1].FileFormIDtoLoadOrderFormID(ID, False).ToCardinal = Cardinal($FD030900), 'native medium master subtable');
    RecordRef := Graph.FFiles[3].ContainedRecordByLoadOrderFormID[TwbFormID.FromCardinal(Cardinal($FE007900)), True];
    ColdCheck(Assigned(RecordRef) and (RecordRef.LoadOrderFormID.ToCardinal = Cardinal($FE007900)), 'real exact light identity');
    RecordRef := Graph.FFiles[4].ContainedRecordByLoadOrderFormID[TwbFormID.FromCardinal(Cardinal($FD030900)), True];
    ColdCheck(Assigned(RecordRef) and (RecordRef.LoadOrderFormID.ToCardinal = Cardinal($FD030900)), 'same object number, distinct native medium namespace');
    RecordRef := Graph.FFiles[1].ContainedRecordByLoadOrderFormID[TwbFormID.FromCardinal($20001A00), True];
    ColdCheck(Assigned(RecordRef) and RecordRef.IsInjected and (RecordRef._File = Graph.FFiles[1]), 'native injected physical source distinct from origin');
    var GroupRef := RecordRef.Container as IwbGroupRecord;
    ColdCheck(GroupRef.ChildrenOf.LoadOrderFormID.ToCardinal = $20000800, 'headerless CELL ancestry resolves via native master table');
    RecordRef := nil; GroupRef := nil;
  finally
    // No module catalog registration. Only owned actual TwbModuleInfo records
    // are detached/disposed; source framework types are never reimplemented.
    for var FileRef in Graph.FFiles do ((FileRef as TObject) as TwbFile).flModule := nil;
    for var Module in Modules do if Assigned(Module) then Dispose(Module);
    wbComplexFileFileID := OldComplex;
  end;
end;

function wbRunReadSetColdCoreTests(const Report: TProc<Exception, Pointer>): Integer;
var
  OldHeader: IwbValueDef;
  Failed: Integer;
  procedure Group(const Name: string; const Action: TProc);
  begin
    ColdTrace(Name);
    try Action(); Writeln('PASS cold-core-group=', Name); Flush(Output);
    except
      on E: EAccessViolation do raise;
      on E: EInvalidPointer do raise;
      on E: Exception do begin Inc(Failed); Report(E, ExceptAddr); end;
    end;
  end;
begin
  Failed := 0;
  OldHeader := wbMainRecordHeader;
  // Native record initializer needs a header definition, not a GUI/main form.
  // This is owned test context only; no editor-permission flag is changed.
  wbMainRecordHeader := wbInterface.wbStruct('Record Header', []);
  try
    Group('cold valid/pin/warm dirty', ColdValidWarmAndPin);
    Group('missing NAME legacy retry', procedure begin ColdRequiredAndRetry(False, True); end);
    Group('missing DATA legacy retry', procedure begin ColdRequiredAndRetry(True, False); end);
    Group('exception/callback', ColdFailurePaths);
    Group('warm owned DATA', ColdWarmOwnedPayload);
    Group('compressed/malformed', ColdMalformedAndCompressed);
    Group('native accepted versus ignored', ColdIgnoredMember);
    Group('complex master namespaces', ColdComplexMasterTables);
  finally wbMainRecordHeader := OldHeader; end;
  Result := Failed;
end;
