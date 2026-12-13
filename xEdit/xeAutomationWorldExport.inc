// Included from xeAutomationCommandsCells: the file and pipe projections share
// the winner walk, RNAM carrier policy, angle convention, and placement writer.
const
  xePlacementSchema = 'xedit-world-placements/v1';

type
  TxePlacementSink = class
  private
    FHandle: THandle;
    FParents: TList<THandle>;
    FStream: THandleStream;
    FPending, FName: string;
    FBuffer: TBytes;
    FUsed: Integer;
    FBytes: Int64;
    FHash: THashSHA2;
    procedure PinDirectory(const Directory: string);
    procedure Flush;
  public
    constructor Create(const Destination: string);
    destructor Destroy; override;
    procedure Line(const Value: TJsonObject);
    procedure Publish(const Receipt: TJsonObject);
    property Bytes: Int64 read FBytes;
  end;

function xeExportDirectory(const Path: string): string;
var Part: string; Attr: Cardinal;
begin
  Result := ExcludeTrailingPathDelimiter(StringReplace(Path, '/', '\', [rfReplaceAll]));
  if (Length(Result) < 4) or (Length(Result) > MAX_PATH - 70) or not CharInSet(Result[1], ['A'..'Z','a'..'z']) or
     (Copy(Result, 2, 2) <> ':\') or (Pos(':', Result, 3) > 0) or (Pos(#0, Result) > 0) or
     (GetDriveType(PChar(Copy(Result, 1, 3))) <> DRIVE_FIXED) or
     not SameText(ExpandFileName(Result), Result) then
    raise xeAutomationInvalidRequest('out must be an existing absolute local work directory');
  Part := Result;
  while Length(Part) > 3 do begin
    Attr := GetFileAttributes(PChar(Part));
    if CharInSet(Part[Length(Part)], [' ','.']) or (Attr = INVALID_FILE_ATTRIBUTES) or
       ((Attr and (FILE_ATTRIBUTE_DIRECTORY or FILE_ATTRIBUTE_REPARSE_POINT)) <> FILE_ATTRIBUTE_DIRECTORY) then
      raise xeAutomationInvalidRequest('Export directory must exist and contain no reparse points');
    Part := ExtractFileDir(Part);
  end;
end;

// Hold every directory from the drive down while creating and publishing a
// new leaf. Checking attributes alone would allow a parent to be exchanged
// for a junction between validation and CreateFile.
procedure TxePlacementSink.PinDirectory(const Directory: string);
var Info: TByHandleFileInformation; H: THandle;
begin
  if Length(Directory) <= 3 then Exit;
  PinDirectory(ExtractFileDir(Directory));
  H := CreateFile(PChar(Directory), FILE_READ_ATTRIBUTES, FILE_SHARE_READ or FILE_SHARE_WRITE,
    nil, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS or FILE_FLAG_OPEN_REPARSE_POINT, 0);
  if H = INVALID_HANDLE_VALUE then RaiseLastOSError;
  FParents.Add(H);
  if not GetFileInformationByHandle(H, Info) then RaiseLastOSError;
  if Info.dwFileAttributes and (FILE_ATTRIBUTE_REPARSE_POINT or FILE_ATTRIBUTE_DIRECTORY) <> FILE_ATTRIBUTE_DIRECTORY then
    raise xeAutomationInvalidRequest('Export parent must be an ordinary directory');
end;

constructor TxePlacementSink.Create(const Destination: string);
var Root, Dir: string; Ticket: TGUID;
begin
  inherited Create;
  FHandle := INVALID_HANDLE_VALUE;
  FParents := TList<THandle>.Create;
  if not wbFindCmdLineParam('automation-export-root', Root) or (Root = '') then
    raise xeAutomationInvalidTarget('No host export root; configure BGS_XEDIT_EXPORT_ROOT and launch a new session');
  Root := IncludeTrailingPathDelimiter(xeExportDirectory(Root));
  Dir := IncludeTrailingPathDelimiter(xeExportDirectory(Destination));
  if not StartsText(Root, Dir) or StartsText(IncludeTrailingPathDelimiter(wbDataPath), Dir) then
    raise xeAutomationInvalidRequest('out must be inside the host export root and outside game Data');
  PinDirectory(ExcludeTrailingPathDelimiter(Dir));
  // The client selects a directory, never the filename. No existing leaf is
  // opened for writing. Publish only after every byte was successfully written.
  if CreateGUID(Ticket) <> 0 then raise xeAutomationInvalidTarget('Cannot allocate export ID');
  FName := Dir + 'placements-' + Copy(GUIDToString(Ticket), 2, 36) + '.ndjson';
  FHandle := CreateFile(PChar(FName + '.partial'), GENERIC_WRITE, 0, nil,
    CREATE_NEW, FILE_ATTRIBUTE_NORMAL or FILE_FLAG_SEQUENTIAL_SCAN, 0);
  if FHandle = INVALID_HANDLE_VALUE then RaiseLastOSError;
  FPending := FName + '.partial';
  FStream := THandleStream.Create(FHandle);
  FHash := THashSHA2.Create(THashSHA2.TSHA2Version.SHA256);
  SetLength(FBuffer, 1024 * 1024);
end;

destructor TxePlacementSink.Destroy;
begin
  FStream.Free;
  if FHandle <> INVALID_HANDLE_VALUE then CloseHandle(FHandle);
  if FPending <> '' then SysUtils.DeleteFile(FPending);
  if Assigned(FParents) then begin
    for var H in FParents do CloseHandle(H);
    FParents.Free;
  end;
  inherited;
end;

procedure TxePlacementSink.Flush;
begin
  if FUsed = 0 then Exit;
  FStream.WriteBuffer(FBuffer[0], FUsed);
  FHash.Update(FBuffer[0], FUsed);
  FUsed := 0;
end;

procedure TxePlacementSink.Line(const Value: TJsonObject);
var Text: UTF8String; N: Integer;
begin
  Text := UTF8String(xeAutomationSerializeResponse(Value) + #10);
  N := Length(Text);
  if FUsed + N > Length(FBuffer) then Flush;
  if N > Length(FBuffer) then SetLength(FBuffer, N);
  Move(Text[1], FBuffer[FUsed], N);
  Inc(FUsed, N);
  Inc(FBytes, N);
end;

procedure TxePlacementSink.Publish(const Receipt: TJsonObject);
begin
  Flush;
  Receipt.S['path'] := FName;
  Receipt.S['sha256'] := LowerCase(FHash.HashAsString);
  Receipt.L['bytes'] := Bytes;
  FreeAndNil(FStream);
  CloseHandle(FHandle);
  FHandle := INVALID_HANDLE_VALUE;
  if not MoveFile(PChar(FPending), PChar(FName)) then RaiseLastOSError;
  FPending := '';
end;

function xeAutomationWorldExportPlacements(const Args: TJsonObject): TJsonObject;
var
  Sink: TxePlacementSink;
  World: IwbMainRecord;
  MinX, MinY, MaxX, MaxY, CellCount, RowCount, RNAMCount, ExtraCount: Integer;
  Seen, CellIDs: TDictionary<Cardinal, Byte>;
  Refs: TxeCellRefList;
  Cache: TxeBaseCache;
  Header, Footer, Index, RNAMArgs, RefRow: TJsonObject;
  Start, IndexAt, RNAMAt: UInt64;
  Limited: Boolean;

  function InRange(X,Y: Integer): Boolean;
  begin
    Result := not Limited or ((X >= MinX) and (Y >= MinY) and (X <= MaxX) and (Y <= MaxY));
  end;

  procedure Place(const Ref, Cell: IwbMainRecord; Persistent: Boolean);
  begin
    RefRow.Clear;
    xeCellWritePlacement(RefRow, Ref, Cell, True, False, Cache);
    if Persistent and Limited then begin
      var Pos := RefRow.O['position'];
      // Half-open world bounds implement floor even for negative coordinates
      // without converting out-of-world sentinel values to integers.
      if Pos.B['present'] and ((Pos.F['x'] < MinX * wbCellSizeFactor) or
         (Pos.F['x'] >= (MaxX + 1) * wbCellSizeFactor) or (Pos.F['y'] < MinY * wbCellSizeFactor) or
         (Pos.F['y'] >= (MaxY + 1) * wbCellSizeFactor)) then begin
        // An out-of-range persistent reference can still be needed by RNAM.
        Seen.Remove(Ref.LoadOrderFormID.ToCardinal);
        Exit;
      end;
    end;
    Sink.Line(RefRow);
    Inc(RowCount);
  end;

  procedure Segment(const Cell: IwbMainRecord; Persistent: Boolean);
  var Origin, Winner, Version: IwbMainRecord;
      Scanned, X, Y, Before: Integer; Truncated, HasGrid: Boolean;
      Offset: Int64; Item: TJsonObject;
  begin
    Origin := Cell.MasterOrSelf;
    if not CellIDs.TryAdd(Origin.LoadOrderFormID.ToCardinal, 0) then Exit;
    Winner := Origin.HighestOverrideOrSelf[High(Integer)];
    HasGrid := not Persistent and (xeCellGridCoord(Winner, X, Y) or xeCellGridCoord(Origin, X, Y));
    if not Persistent and Limited and (not HasGrid or not InRange(X,Y)) then Exit;
    Refs.Clear;
    Scanned := 0;
    Truncated := False;
    for var i := -1 to Pred(Origin.OverrideCount) do begin
      if i < 0 then Version := Origin else Version := Origin.Overrides[i];
      xeCellCollectGroup(Version.ChildGroup, 0, High(Integer), Origin, Seen, Refs, Scanned, Truncated);
    end;
    Before := RowCount;
    Offset := Sink.Bytes;
    Item := Index.A['cells'].AddObject;
    Item.S['type'] := 'cell';
    Item.S['file'] := Origin._File.FileName;
    Item.S['formId'] := Origin.LoadOrderFormID.ToString(False);
    Item.S['sourceFile'] := Winner._File.FileName;
    Item.B['persistent'] := Persistent;
    if HasGrid then begin
      Item.A['grid'].Add(X);
      Item.A['grid'].Add(Y);
    end;
    Item.B['deleted'] := Winner.IsDeleted;
    Sink.Line(Item);
    for var Ref in Refs do Place(Ref, Origin, Persistent);
    Item.L['byteOffset'] := Offset;
    Item.L['byteLength'] := Sink.Bytes - Offset;
    Item.I['count'] := RowCount - Before;
    Inc(CellCount);
  end;

  procedure Walk(const Group: IwbGroupRecord; Depth: Integer);
  var E: IwbElement; Child: IwbGroupRecord; Cell: IwbMainRecord;
  begin
    if not Assigned(Group) or (Depth > 3) then Exit;
    for var j := 0 to Pred(Group.ElementCount) do begin
      E := Group.Elements[j];
      if Supports(E, IwbGroupRecord, Child) then begin
        if Child.GroupType in [4,5] then Walk(Child, Depth+1);
      end else if Supports(E, IwbMainRecord, Cell) and (Cell.Signature = 'CELL') then
        Segment(Cell, Depth = 0);
    end;
  end;

  procedure Export;
  var Entry, RNAMReceipt: TJsonObject; Master, Parent: IwbMainRecord; M: IwbFile;
  begin
    Header.S['type'] := 'header';
    Header.S['schema'] := xePlacementSchema;
    Header.S['file'] := World._File.FileName;
    Header.S['worldspace'] := World.LoadOrderFormID.ToString(False);
    Header.S['editorId'] := World.EditorID;
    Header.S['rotationUnit'] := 'degrees';
    Header.F['cellSize'] := wbCellSizeFactor;
    for var ModInfo in wbModulesByLoadOrder do begin
      M := xeAutomationTryPluginFileFromModule(ModInfo);
      if not Assigned(M) then Continue;
      Entry := Header.A['plugins'].AddObject;
      Entry.S['file'] := M.FileName;
      Entry.I['order'] := M.LoadOrder;
      Entry.B['modified'] := M.Modified;
    end;
    RNAMArgs.S['file'] := Header.S['file'];
    RNAMArgs.S['formId'] := Header.S['worldspace'];
    if Limited then begin
      RNAMArgs.A['grid'].Assign(Args.A['grid']);
      Header.A['grid'].Assign(Args.A['grid']);
    end;
    Sink.Line(Header);
    Index.A['cells'].Clear; // Preserve an empty array for an uncovered grid.
    Master := World.MasterOrSelf;
    Walk(Master.ChildGroup, 0);
    for var i := 0 to Pred(Master.OverrideCount) do Walk(Master.Overrides[i].ChildGroup, 0);
    RNAMAt := Sink.Bytes;
    RNAMReceipt := xeCellLargeReferences(RNAMArgs,
      procedure(const Row: TJsonObject; const Ref: IwbMainRecord)
      begin
        Row.S['type'] := 'rnam';
        if Assigned(Ref) and Seen.TryAdd(Ref.LoadOrderFormID.ToCardinal, 0) then begin
          Parent := xeCellReferenceParent(Ref);
          if Assigned(Parent) then Parent := Parent.MasterOrSelf;
          xeCellWritePlacement(Row.O['reference'], Ref, Parent, True, False, Cache);
          Inc(ExtraCount);
        end;
        Sink.Line(Row);
        Inc(RNAMCount);
      end);
    RNAMReceipt.Free;
    IndexAt := Sink.Bytes;
    Index.S['type'] := 'index';
    Index.L['rnamOffset'] := RNAMAt;
    Index.L['rnamLength'] := IndexAt - RNAMAt;
    Index.I['rnamCount'] := RNAMCount;
    Index.I['extraCount'] := ExtraCount;
    Sink.Line(Index);
    Footer.S['type'] := 'end';
    Footer.L['indexOffset'] := IndexAt;
    Footer.I['cells'] := CellCount;
    Footer.I['placements'] := RowCount + ExtraCount;
    Sink.Line(Footer);
  end;

  function Axis(Index: Integer): Integer;
  begin
    var Grid := Args.A['grid'];
    if not (Grid.Types[Index] in [jdtInt,jdtLong]) or (Grid.L[Index] < Low(SmallInt)) or
       (Grid.L[Index] > High(SmallInt)) then raise xeAutomationInvalidRequest('Expected signed 16-bit grid coordinates');
    Result := Grid.I[Index];
  end;

begin
  Start := GetTickCount64;
  xeCellRejectUnknownArgs(Args, ['file', 'formId', 'grid', 'out']);
  World := xeAutomationResolveMainRecordInFile(xeAutomationRequirePluginFile(xeAutomationRequireStringArg(Args,'file')),
    xeAutomationRequireStringArg(Args,'formId'));
  if not Assigned(World) or (World.Signature <> WRLD) then
    raise xeAutomationInvalidRequest('world.export_placements requires a WRLD locator');
  Limited := Args.Contains('grid');
  if Limited then begin
    if (Args.Types['grid'] <> jdtArray) or (Args.A['grid'].Count <> 4) then
      raise xeAutomationInvalidRequest('grid must be [minX,minY,maxX,maxY]');
    MinX := Axis(0); MinY := Axis(1); MaxX := Axis(2); MaxY := Axis(3);
    if (MinX > MaxX) or (MinY > MaxY) then raise xeAutomationInvalidRequest('grid bounds inverted');
  end;
  CellCount := 0; RowCount := 0; RNAMCount := 0; ExtraCount := 0;
  Sink := TxePlacementSink.Create(xeAutomationRequireStringArg(Args, 'out'));
  try
    Seen := TDictionary<Cardinal, Byte>.Create;
    CellIDs := TDictionary<Cardinal, Byte>.Create;
    Refs := TxeCellRefList.Create;
    Cache := TxeBaseCache.Create([doOwnsValues]);
    Header := TJsonObject.Create;
    RefRow := TJsonObject.Create;
    Index := TJsonObject.Create;
    Footer := TJsonObject.Create;
    RNAMArgs := TJsonObject.Create;
    try
      Export;
      Result := TJsonObject.Create;
      try
        Result.S['schema'] := xePlacementSchema;
        Result.I['cells'] := CellCount;
        Result.I['placements'] := RowCount + ExtraCount;
        Result.I['rnam'] := RNAMCount;
        Result.I['extra'] := ExtraCount;
        Result.L['indexOffset'] := IndexAt;
        Sink.Publish(Result);
        Result.L['elapsedMs'] := GetTickCount64 - Start;
      except
        Result.Free;
        raise;
      end;
    finally
      RNAMArgs.Free; Footer.Free; Index.Free; RefRow.Free; Header.Free;
      Cache.Free; Refs.Free; CellIDs.Free; Seen.Free;
    end;
  finally
    Sink.Free;
  end;
end;
