{ Inside wbImplementation only, WB_READSET_TESTS. Real native classes/headers,
  indices, master links and group getters; no parallel private class layouts.
  Empty loaded-memory constructors intentionally bypass disk/module discovery,
  NOT the native lookup/winner/ancestry algorithms under test. }

type
  TReadSetStorageClass = class of TwbDataContainer;
  TReadSetGraph = class(TInterfacedObject, IwbReadSetTestGraph)
  private
    FFiles: TArray<IwbFile>;
    FRecords: TList<TwbMainRecord>;
    FPins: TList<IwbContainerElementRef>;
    FBuffers: TList<TBytes>;
    FMutable: TwbSubRecord;
    FMutableRecord: TwbMainRecord;
    FPartialTail: TwbMainRecord;
    FHeaderDef, FCellDef, FReferenceDef: IwbMainRecordDef;
    FDataDef: IwbSubRecordDef;
    function Buffer(Size: Integer): TBytes;
    procedure Definitions;
    procedure FileHeader(FileIndex: Integer);
    function Group(const Parent: IwbContainer; Kind: Integer; LabelID: Cardinal): IwbContainer;
    function Main(const FileIndex: Integer; const Parent: IwbContainer;
      const Sig: TwbSignature; LocalID: Cardinal; DataBits: Cardinal = 0): TwbMainRecord;
    procedure Data(const RecordRef: TwbMainRecord; Bits: Cardinal);
    procedure IndexFiles;
  public
    constructor Create(WithUnresolved: Boolean);
    destructor Destroy; override;
    function GetFiles: TArray<IwbFile>;
    function GetTargetID: Cardinal;
    function GetMutableID: Cardinal;
    procedure ChangeOwnedPayload(Bits: Cardinal);
    function DirtyFileCount: Integer;
    procedure ArmPinObservation;
    function PinObservation: Boolean;
    function LookupCount: Integer;
    procedure AddUnrelatedRecords;
    function AddPartialTail: IwbMainRecord;
    procedure ClearPartialTailFlag;
  end;

var
  RSExpected: TArray<TwbMainRecord>;
  RSCounts: TArray<Integer>;
  RSLookupCount: Integer;
  RSObserve, RSAllPinned: Boolean;
  RSStage: string;

procedure ReadSetFixtureStage(const Stage: string);
begin
  RSStage := Stage;
  Writeln('CASE core-readset/', Stage); Flush(Output);
end;

procedure ReadSetFixtureOriginal(const Failure: Exception; Address: Pointer);
begin
  // Preserve the FIRST constructor/setup exception before Delphi invokes
  // automatic destruction. Cleanup assertions remain enabled, never swallowed.
  try
    Writeln(ErrOutput, 'CORE-READSET-ORIGINAL stage=', RSStage,
      ' class=', Failure.ClassName, ' message=', Failure.Message,
      ' exceptionAddress=', IntToHex(NativeUInt(Address), SizeOf(Pointer) * 2));
    Flush(ErrOutput);
  except
    // A logging failure must not replace the original exception being raised.
  end;
end;

procedure wbReadSetObserveLookup;
begin
  if not RSObserve then Exit;
  Inc(RSLookupCount);
  if RSLookupCount <> 1 then Exit;
  RSAllPinned := Length(RSExpected) > 0;
  for var I := 0 to High(RSExpected) do
    RSAllPinned := RSAllPinned and (RSExpected[I].cntElementRefs > RSCounts[I]);
end;

constructor TwbContainer.CreateReadSetParent(const Parent: IwbContainer);
begin
  // Named seam deliberately reaches TwbElement's parent constructor, not the
  // hidden record/file Create overloads that scan data or discover modules.
  try
    inherited Create(Parent);
  except
    on E: Exception do begin ReadSetFixtureOriginal(E, ExceptAddr); raise; end;
  end;
end;

constructor TwbFile.CreateReadSetFixture(const Name: string; Slot: TwbFileID; Ordinal: Integer);
begin
  flFileName := Name;
  flLoadOrderFileID := Slot;
  flLoadOrder := Ordinal;
  flRecordNeedCompactFrom := High(Integer);
  flFormIDsSorted := True;
  flLoadFinished := True;
  flGeneration := 1;
  flFileHandle := INVALID_HANDLE_VALUE;
  flMapHandle := INVALID_HANDLE_VALUE;
  // Empty loaded in-memory collection. No module catalog, handles, mapping,
  // CreateNew, BuildOrLoadRef, game definitions or process file list touched.
  cntStates := [csInit, csInitOnce, csInitDone];
  inherited CreateReadSetParent(nil);
end;

constructor TwbMainRecord.CreateReadSetFixture(const Parent: IwbContainer; Header: Pointer;
  const Definition: IwbMainRecordDef);
begin
  // AddElement/SetContainer and later subrecord attachment call native methods
  // which require a real definition; establish it BEFORE joining the parent.
  if not Assigned(Definition) then raise Exception.Create('Missing native fixture definition');
  mrDef := Definition;
  dcBasePtr := Header;
  dcEndPtr := PByte(Header) + SizeOf(TwbMainRecordStruct);
  dcDataBasePtr := dcEndPtr;
  dcDataEndPtr := dcEndPtr;
  eMastersGeneration := _MastersGeneration;
  cntStates := [csInit, csInitOnce, csInitDone];
  inherited CreateReadSetParent(Parent);
end;

procedure TReadSetGraph.Definitions;
var
  Part: IwbStructDef;
  Flags: IwbFlagsDef;
begin
  ReadSetFixtureStage('graph/nonregistering-native-definitions');
  FHeaderDef := wbCreateReadSetRecordDef(StrToSignature('TES4'), 'Fixture file header', nil, []);
  FCellDef := wbCreateReadSetRecordDef(StrToSignature('CELL'), 'Fixture cell', nil, []);
  Part := wbInterface.wbStruct('Position', [wbFloat('X'), wbFloat('Y'), wbFloat('Z')]);
  FDataDef := wbInterface.wbStruct(StrToSignature('DATA'), 'Data', [Part,
    wbInterface.wbStruct('Rotation', [wbFloatAngle('X'), wbFloatAngle('Y'), wbFloatAngle('Z')])]);
  Flags := wbFlags(['', '', '', '', '', '', '', '', '', '', '', '', '', '', 'Partial Form']);
  FReferenceDef := wbCreateReadSetRecordDef(StrToSignature('REFR'), 'Fixture reference', Flags, [FDataDef]);
  // Use the constructor-owned member, retaining native parent/declaration links.
  FDataDef := FReferenceDef.Members[0] as IwbSubRecordDef;
  if not FReferenceDef.CanBePartial then raise Exception.Create('Native partial declaration not recognized');
end;

procedure TReadSetGraph.FileHeader(FileIndex: Integer);
var
  Bytes: TBytes;
  Header: PwbMainRecordStruct;
  Native: TwbMainRecord;
  First: IwbMainRecord;
  Slot: TwbFileID;
begin
  ReadSetFixtureStage('graph/file-' + IntToStr(FileIndex) + '/TES4-child-zero');
  if FFiles[FileIndex].ElementCount <> 0 then raise Exception.Create('File header must be first');
  Slot := FFiles[FileIndex].LoadOrderFileID;
  Bytes := Buffer(SizeOf(TwbMainRecordStruct));
  Header := PwbMainRecordStruct(@Bytes[0]);
  Header.mrsSignature := 'TES4'; Header.mrsDataSize := 0;
  Header.mrsFormID^ := TwbFormID.FromCardinal(0);
  Header.mrsFlags.SetLocalized(False);
  Header.mrsFlags.SetESM(FileIndex in [0, 3, 4]);
  Header.mrsFlags.SetLight(Slot.ModuleType = mtLight);
  Header.mrsFlags.SetMedium(Slot.ModuleType = mtMedium);
  Native := TwbMainRecord.CreateReadSetFixture(FFiles[FileIndex], Header, FHeaderDef);
  FPins.Add(Native as IwbContainerElementRef);
  First := FFiles[FileIndex].Elements[0] as IwbMainRecord;
  if (Header.mrsSignature <> 'TES4') or (First.Signature <> 'TES4')
    or not First.FormID.IsNull or (Header.mrsDataSize <> 0) or First.IsLocalized
    or (First.IsLight <> (Slot.ModuleType = mtLight))
    or (First.IsMedium <> (Slot.ModuleType = mtMedium)) then
    raise Exception.Create('Invalid native TES4 file-header fixture');
  // A null-ID TES4 is a structural child, not a flat indexed main record:
  // native TwbFile.AddMainRecord likewise excludes null FixedFormID.
  // FPins (not FRecords) owns the header until before FBuffers is released.
end;

constructor TwbGroupRecord.CreateReadSetFixture(const Parent: IwbContainer; Header: Pointer);
begin
  dcBasePtr := Header;
  dcEndPtr := PByte(Header) + SizeOf(TwbGroupRecordStruct);
  dcDataBasePtr := dcEndPtr;
  dcDataEndPtr := dcEndPtr;
  eMastersGeneration := _MastersGeneration;
  cntStates := [csInit, csInitOnce, csInitDone];
  inherited CreateReadSetParent(Parent);
end;

function TReadSetGraph.Buffer(Size: Integer): TBytes;
begin
  SetLength(Result, Size);
  FBuffers.Add(Result); // array lifetime exceeds every borrowed native span
end;

function TReadSetGraph.Group(const Parent: IwbContainer; Kind: Integer; LabelID: Cardinal): IwbContainer;
var
  Bytes: TBytes;
  Header: PwbGroupRecordStruct;
  Native: TwbGroupRecord;
begin
  Bytes := Buffer(SizeOf(TwbGroupRecordStruct));
  Header := PwbGroupRecordStruct(@Bytes[0]);
  Header.grsSignature := 'GRUP';
  Header.grsGroupSize := Length(Bytes);
  Header.grsGroupType := Kind;
  Header.grsLabel := LabelID;
  Native := TwbGroupRecord.CreateReadSetFixture(Parent, Header);
  Result := Native as IwbContainer;
  FPins.Add(Native as IwbContainerElementRef);
end;

procedure TReadSetGraph.Data(const RecordRef: TwbMainRecord; Bits: Cardinal);
var
  Bytes: TBytes;
  Base, Limit: Pointer;
  Native: TwbSubRecord;
  WordBits: Cardinal;
begin
  // Four real filler subrecords before DATA: its child offset is not 3.
  for var I := 0 to 4 do begin
    if I < 4 then begin
      Bytes := Buffer(TwbSubRecordHeaderStruct.SizeOf + 2);
      PwbSubRecordHeaderStruct(@Bytes[0]).srsSignature := StrToSignature('ZZ0' + IntToStr(I));
      PwbSubRecordHeaderStruct(@Bytes[0]).srsDataSize := 2;
      Bytes[TwbSubRecordHeaderStruct.SizeOf] := Ord('x');
    end else begin
      Bytes := Buffer(TwbSubRecordHeaderStruct.SizeOf + 24);
      PwbSubRecordHeaderStruct(@Bytes[0]).srsSignature := 'DATA';
      PwbSubRecordHeaderStruct(@Bytes[0]).srsDataSize := 24;
      for var J := 0 to 5 do begin
        WordBits := Bits + Cardinal(J);
        Move(WordBits, Bytes[TwbSubRecordHeaderStruct.SizeOf + 4 * J], 4);
      end;
    end;
    Base := @Bytes[0]; Limit := PByte(Base) + Length(Bytes);
    Native := TwbSubRecord(TReadSetStorageClass(TwbSubRecord).Create(RecordRef as IwbContainer, Base, Limit, nil));
    FPins.Add(Native as IwbContainerElementRef);
    if I = 4 then begin
      Native.srDef := FDataDef;
      Native.DoInit(False);
      if not Assigned(FMutable) then begin FMutable := Native; FMutableRecord := RecordRef; end;
    end;
    Native.eSortOrder := I;
  end;
end;

function TReadSetGraph.Main(const FileIndex: Integer; const Parent: IwbContainer;
  const Sig: TwbSignature; LocalID: Cardinal; DataBits: Cardinal): TwbMainRecord;
var
  Bytes: TBytes;
  Header: PwbMainRecordStruct;
  ParentGroup: IwbGroupRecord;
  Definition: IwbMainRecordDef;
begin
  if LocalID = 0 then raise Exception.Create('Null-ID headers must use FileHeader');
  if Sig = 'CELL' then Definition := FCellDef
  else if Sig = 'REFR' then Definition := FReferenceDef
  else raise Exception.Create('Fixture main record needs a native definition');
  Bytes := Buffer(SizeOf(TwbMainRecordStruct));
  Header := PwbMainRecordStruct(@Bytes[0]);
  Header.mrsSignature := Sig;
  Header.mrsDataSize := 0;
  Header.mrsFormID^ := TwbFormID.FromCardinal(LocalID);
  if Supports(Parent, IwbGroupRecord, ParentGroup) then
    if ParentGroup.GroupType = 8 then Header.mrsFlags.SetPersistent(True);
  Result := TwbMainRecord.CreateReadSetFixture(Parent, Header, Definition);
  FPins.Add(Result as IwbContainerElementRef);
  FRecords.Add(Result);
  if Result.GetFile <> FFiles[FileIndex] then
    raise Exception.Create('Native fixture parent/file mismatch');
  if DataBits <> 0 then Data(Result, DataBits);
end;

procedure TReadSetGraph.IndexFiles;
var
  NativeFile: TwbFile;
  Values: TList<IwbMainRecord>;
begin
  Values := TList<IwbMainRecord>.Create;
  try
    for var FileRef in FFiles do begin
      NativeFile := (FileRef as TObject) as TwbFile;
      Values.Clear;
      for var Rec in FRecords do if Rec.GetFile = FileRef then Values.Add(Rec as IwbMainRecord);
      Values.Sort(TComparer<IwbMainRecord>.Construct(
        function(const A, B: IwbMainRecord): Integer
        begin Result := TwbFormID.Compare(A.FixedFormID, B.FixedFormID); end));
      // flRecords is a separately declared anonymous dynamic-array type, NOT
      // TDynMainRecords/TArray<IwbMainRecord>. Copy typed elements, not casts.
      SetLength(NativeFile.flRecords, Values.Count);
      for var I := 0 to Values.Count - 1 do NativeFile.flRecords[I] := Values[I];
      NativeFile.flRecordsCount := Length(NativeFile.flRecords);
    end;
    // Native FindFormID really compacts this hole at the first target lookup.
    NativeFile := (FFiles[0] as TObject) as TwbFile;
    SetLength(NativeFile.flRecords, Length(NativeFile.flRecords) + 1);
    for var I := High(NativeFile.flRecords) downto 3 do
      NativeFile.flRecords[I] := NativeFile.flRecords[I - 1];
    NativeFile.flRecords[2] := nil;
    NativeFile.flRecordNeedCompactFrom := 2;
  finally
    Values.Free;
  end;
end;

constructor TReadSetGraph.Create(WithUnresolved: Boolean);
var
  Root, A, B, Light, Medium: IwbContainer;
  Cell, Other, First, OverrideA, Chain, Moved, Deleted: TwbMainRecord;
  NativeFile: TwbFile;
begin
  inherited Create;
  ReadSetFixtureStage('graph/context');
  try
  if (wbGameMode <> gmSF1) or wbComplexFileFileID then
    raise Exception.Create('Readset native fixture requires owned gmSF1/noncomplex local-ID context');
  FRecords := TList<TwbMainRecord>.Create;
  FPins := TList<IwbContainerElementRef>.Create;
  FBuffers := TList<TBytes>.Create;
  Definitions;
  SetLength(FFiles, 5);
  for var I := 0 to 4 do begin
    ReadSetFixtureStage('graph/file-' + IntToStr(I));
    case I of
      0: NativeFile := TwbFile.CreateReadSetFixture('memory-master.esm', TwbFileID.CreateFull($20), 0);
      1: NativeFile := TwbFile.CreateReadSetFixture('memory-a.esp', TwbFileID.CreateFull($21), 1);
      2: NativeFile := TwbFile.CreateReadSetFixture('memory-b.esp', TwbFileID.CreateFull($22), 2);
      3: NativeFile := TwbFile.CreateReadSetFixture('memory-light.esl', TwbFileID.CreateLight(7), 3);
    else
      NativeFile := TwbFile.CreateReadSetFixture('memory-medium.esm', TwbFileID.CreateMedium(3), 4);
    end;
    FFiles[I] := NativeFile;
    FPins.Add(NativeFile as IwbContainerElementRef);
    FileHeader(I);
    if I > 0 then begin
      SetLength(NativeFile.flMasters, 1);
      NativeFile.flMasters[0] := FFiles[0];
    end;
  end;
  ReadSetFixtureStage('graph/headers-and-groups');
  Root := FFiles[0];
  Cell := Main(0, Root, StrToSignature('CELL'), $00000800);
  Other := Main(0, Root, StrToSignature('CELL'), $00000801);
  Root := Group(Group(Root, 6, $00000800), 9, $00000800);
  A := Group(Group(FFiles[1], 6, $00000800), 8, $00000800); // no local CELL header
  B := Group(Group(FFiles[2], 6, $00000800), 9, $00000800);
  Light := Group(Group(FFiles[3], 6, $00000800), 9, $00000800);
  Medium := Group(Group(FFiles[4], 6, $00000800), 9, $00000800);
  OverrideA := Main(2, FFiles[2], StrToSignature('CELL'), $00000800);
  Cell.AddOverride(OverrideA as IwbMainRecord); // header chain distinct from instances
  ReadSetFixtureStage('graph/reference-chains-and-data');
  First := Main(0, Root, StrToSignature('REFR'), $00001000);
  OverrideA := Main(1, A, StrToSignature('REFR'), $00001000, $3F800000);
  First.AddOverride(OverrideA as IwbMainRecord);
  FMutableRecord := OverrideA; // selected mutable field belongs to this winner
  Moved := Main(0, Root, StrToSignature('REFR'), $00001001);
  OverrideA := Main(2, Group(Group(FFiles[2], 6, $00000801), 9, $00000801),
    StrToSignature('REFR'), $00001001);
  Moved.AddOverride(OverrideA as IwbMainRecord);
  Deleted := Main(0, Root, StrToSignature('REFR'), $00001002);
  OverrideA := Main(2, B, StrToSignature('REFR'), $00001002);
  OverrideA.mrStruct.mrsFlags.SetDeleted(True);
  Deleted.AddOverride(OverrideA as IwbMainRecord);
  Chain := Main(0, Root, StrToSignature('REFR'), $00001003);
  OverrideA := Main(1, A, StrToSignature('REFR'), $00001003);
  Chain.AddOverride(OverrideA as IwbMainRecord);
  OverrideA := Main(2, B, StrToSignature('REFR'), $00001003, $40A00000);
  OverrideA.mrStruct.mrsFlags.SetInitiallyDisabled(True);
  Chain.AddOverride(OverrideA as IwbMainRecord);
  Main(0, Root, StrToSignature('REFR'), $00001004); // missing DATA, not defaulted
  Main(1, A, StrToSignature('REFR'), $01001900, $40000000); // new headerless contributor
  Main(1, A, StrToSignature('REFR'), $00001A00, $40400000); // first physical source is injection
  Main(3, Light, StrToSignature('REFR'), $01000900, $40800000);
  Main(4, Medium, StrToSignature('REFR'), $01000900, $40C00000);
  Main(0, Group(Group(FFiles[0], 6, $00000801), 9, $00000801), StrToSignature('REFR'), $00001006);
  if WithUnresolved then
    Main(1, Group(FFiles[1], 6, $0000F900), StrToSignature('REFR'), $01001B00);
  ReadSetFixtureStage('graph/index-and-hole');
  IndexFiles;
  except
    on E: Exception do begin ReadSetFixtureOriginal(E, ExceptAddr); raise; end;
  end;
end;

procedure TReadSetGraph.AddUnrelatedRecords;
var
  Parent: IwbContainer;
  Deleted: TwbMainRecord;
begin
  ReadSetFixtureStage('unrelated/resolved-live-and-tombstone');
  Parent := Group(Group(FFiles[0], 6, $00000801), 9, $00000801);
  Main(0, Parent, StrToSignature('REFR'), $00001007, $41800000);
  Deleted := Main(0, Parent, StrToSignature('REFR'), $00001008, $42000000);
  Deleted.mrStruct.mrsFlags.SetDeleted(True);
  IndexFiles;
end;

function TReadSetGraph.AddPartialTail: IwbMainRecord;
var
  Chain: TwbMainRecord;
  Parent: IwbContainer;
begin
  try
    ReadSetFixtureStage('partial/native-record-definition');
    if Assigned(FPartialTail) then raise Exception.Create('Partial tail already exists');
    // All fixture REFRs already use a real non-registering native definition.
    if not FReferenceDef.CanBePartial then raise Exception.Create('Native reference is not partial-capable');
    Chain := nil;
    for var Rec in FRecords do
      if Rec.GetLoadOrderFormID.ToCardinal = $20001003 then begin
        if not Assigned(Rec.mrMaster) then Chain := Rec;
      end;
    if not Assigned(Chain) then raise Exception.Create('Native partial-chain root missing');
    ReadSetFixtureStage('partial/terminal-override-other-cell');
    Parent := Group(Group(FFiles[3], 6, $00000801), 9, $00000801);
    FPartialTail := Main(3, Parent, StrToSignature('REFR'), $00001003, $41400000);
    FPartialTail.mrStruct.mrsFlags.SetPartialForm(True);
    // Tail is non-disabled, nonpersistent and nondeleted. Previous B winner is
    // initially-disabled and has different payload, in the original CELL.
    Chain.AddOverride(FPartialTail as IwbMainRecord);
    ReadSetFixtureStage('partial/reindex');
    IndexFiles;
    Result := FPartialTail as IwbMainRecord;
  except
    on E: Exception do begin ReadSetFixtureOriginal(E, ExceptAddr); raise; end;
  end;
end;

procedure TReadSetGraph.ClearPartialTailFlag;
begin
  ReadSetFixtureStage('partial/clear-real-header-bit');
  if not Assigned(FPartialTail) then raise Exception.Create('Native partial tail missing');
  FPartialTail.mrStruct.mrsFlags.SetPartialForm(False);
end;

destructor TReadSetGraph.Destroy;
  procedure ClearLinks;
  begin
    if Assigned(FRecords) then for var Rec in FRecords do begin
      Rec.mrOverrides := nil;
      Rec.SetMaster(nil);
    end;
    for var FileRef in FFiles do if Assigned(FileRef) then begin
      var Native := (FileRef as TObject) as TwbFile;
      Native.flRecords := nil; Native.flInjectedRecords := nil; Native.flMasters := nil;
    end;
  end;
begin
  RSObserve := False; RSExpected := nil; RSCounts := nil;
  // Break native index/master/override ownership cycles while every object is
  // still pinned. Buffers remain owned until AFTER all normal native releases.
  ClearLinks; // release temporary interfaces before dropping pins/buffer owners
  if Assigned(FPins) then begin
    for var I := FPins.Count - 1 downto 0 do FPins[I] := nil;
    FPins.Free;
  end;
  FRecords.Free;
  FFiles := nil;
  FBuffers.Free;
  inherited;
end;

function TReadSetGraph.GetFiles: TArray<IwbFile>;
begin Result := Copy(FFiles); end;
function TReadSetGraph.GetTargetID: Cardinal;
begin Result := $20000800; end;
function TReadSetGraph.GetMutableID: Cardinal;
begin Result := $20001000; end;
procedure TReadSetGraph.ChangeOwnedPayload(Bits: Cardinal);
begin
  Move(Bits, FMutable.dcDataBasePtr^, 4);
  Include(FMutableRecord.eStates, esModified);
  Include(((FMutableRecord.GetFile as TObject) as TwbFile).eStates, esModified);
end;
function TReadSetGraph.DirtyFileCount: Integer;
begin
  Result := 0;
  for var F in FFiles do if F.Modified then Inc(Result);
end;
procedure TReadSetGraph.ArmPinObservation;
var
  I: Integer;
begin
  RSObserve := False; RSExpected := nil; RSCounts := nil;
  for var Rec in FRecords do if Rec.GetSignature = 'REFR' then begin
    I := Length(RSExpected); SetLength(RSExpected, I + 1); SetLength(RSCounts, I + 1);
    RSExpected[I] := Rec; RSCounts[I] := Rec.cntElementRefs;
  end;
  RSLookupCount := 0; RSAllPinned := False; RSObserve := True;
end;
function TReadSetGraph.PinObservation: Boolean;
begin Result := RSAllPinned; end;
function TReadSetGraph.LookupCount: Integer;
begin Result := RSLookupCount; end;
function wbCreateReadSetTestGraph(WithUnresolved: Boolean): IwbReadSetTestGraph;
begin Result := TReadSetGraph.Create(WithUnresolved); end;
function wbReadSetTestHeaderSize: Integer;
begin Result := SizeOf(TwbMainRecordStruct); end;
