// A terrain file is a JSON header, contiguous binary cell segments, then a
// JSON index and end marker. File offsets count bytes, not UTF-16 characters.
const
  xeTerrainExportSchema = 'xedit-world-terrain/v1';

type
  TxeExportHeights = array[0..32,0..32] of Single;
  TxeVtxtSample = packed record
    Position, Unused: Word;
    Opacity: Single;
  end;
  PxeVtxtSample = ^TxeVtxtSample;

// Read the current xEdit subrecord, not its containing file. Decompressed
// buffers also cover SIMPLE views; they avoid constructing millions of leaves.
function xeTerrainPayload(const Element: IwbElement; out Size: Integer): PByte;
var Sub: IwbSubRecord;
begin
  if not Supports(Element,IwbSubRecord,Sub) then
    raise xeAutomationInvalidTarget('Expected a LAND subrecord');
  Size := Sub.DataSize;
  Result := Sub.DataBasePtr;
  if (Size < 0) or ((Size > 0) and not Assigned(Result)) or
     (NativeUInt(Sub.DataEndPtr) <> NativeUInt(Result) + NativeUInt(Size)) then
    raise xeAutomationInvalidTarget('No stable LAND subrecord payload');
end;

procedure xeExportHeights(const VHGT: IwbElement; out Heights: TxeExportHeights);
var N: Integer; Base, Corner, Height: Double;
begin
  var P := xeTerrainPayload(VHGT,N);
  if N <> 1096 then raise xeAutomationInvalidTarget('Expected a 1096-byte VHGT');
  Base := PSingle(P)^;
  if IsNaN(Base) or IsInfinite(Base) then raise xeAutomationInvalidTarget('Invalid VHGT anchor');
  Corner := Base * 8.0;
  Inc(P,4);
  for var Y := 0 to 32 do begin
    Height := Corner;
    for var X := 0 to 32 do begin
      Height := Height + 8.0 * PShortInt(P)^;
      Inc(P);
      if X = 0 then Corner := Height;
      Heights[Y,X] := Height;
    end;
  end;
end;

procedure xeExportOpacity(const VTXT: IwbElement; const Exact: Boolean;
  const Factor: Double; out Alpha: TxeTerrainOpacity);
var N: Integer; Sample: PxeVtxtSample; Opacity: Double;
begin
  FillChar(Alpha,SizeOf(Alpha),0);
  if not Assigned(VTXT) then Exit;
  Sample := PxeVtxtSample(xeTerrainPayload(VTXT,N));
  if (N mod SizeOf(TxeVtxtSample)) <> 0 then raise xeAutomationInvalidTarget('Incomplete VTXT sample');
  // The default land_layers wire representation is hex of *native* opacity.
  // The structured read-only route rounds via TwbFloatDef.ToValue; owned
  // edits and simple byte-array records use the exact stored float instead.
  var Raw := Exact or (VTXT.ValueDef.DefType = dtByteArray);
  for var I := 0 to Pred(N div SizeOf(TxeVtxtSample)) do begin
    if Sample.Position > High(Alpha) then raise xeAutomationInvalidTarget('VTXT position outside its quadrant');
    Opacity := Sample.Opacity;
    if IsNaN(Opacity) or IsInfinite(Opacity) then raise xeAutomationInvalidTarget('Invalid VTXT opacity');
    if not Raw then begin
      if Abs(Opacity) <= 5e-7 then Opacity := 0
      else Opacity := Round(Opacity / Factor) * Factor;
    end;
    Alpha[Sample.Position] := Opacity;
    Inc(Sample);
  end;
end;

function xeAutomationWorldExportTerrain(const Args: TJsonObject): TJsonObject;
var World: IwbMainRecord; MinGrid, MaxGrid: TwbGridCell;
    Sink: TxeWorldExportSink; Header, Index, Footer, Grass: TJsonObject;
    Cells: TDynMainRecords; Started, IndexAt: UInt64;
    Exact, IncludeGrass: Boolean; Factor: Double;
    LandCount, HeightCount, LayerCount, AlphaCount: Integer;

  function Axis(I: Integer): Integer;
  begin
    var Grid := Args.A['grid'];
    if not (Grid.Types[I] in [jdtInt,jdtLong]) or (Grid.L[I] < Low(SmallInt)) or
       (Grid.L[I] > High(SmallInt)) then raise xeAutomationInvalidRequest('Expected signed 16-bit grid coordinates');
    Result := Grid.I[I];
  end;

  procedure Segment(const Origin: IwbMainRecord);
  var X,Y: Integer; Heights: TxeExportHeights; Alpha: TxeTerrainOpacity;
      Digest: THashSHA2; Layers: IwbContainerElementRef;
      Layer, VHGT, VTXT, Key: IwbElement;
  begin
    var Cell := Origin.HighestOverrideOrSelf[High(Integer)];
    if Cell.IsDeleted then Exit;
    if not xeCellGridCoord(Cell,X,Y) and not xeCellGridCoord(Origin,X,Y) then Exit;
    if (X < MinGrid.x) or (X > MaxGrid.x) or (Y < MinGrid.y) or (Y > MaxGrid.y) then Exit;
    var Landscape := xeTerrainWinningLand(Origin);
    var Row := Index.A['cells'].AddObject;
    Row.A['grid'].Add(X); Row.A['grid'].Add(Y);
    Row.O['cell'].S['file'] := Cell._File.FileName;
    Row.O['cell'].S['formId'] := Cell.LoadOrderFormID.ToString(False);
    if Trim(Cell.EditorID) <> '' then Row.O['cell'].S['editorId'] := Cell.EditorID;
    Row.L['byteOffset'] := Sink.Bytes;
    Row.B['landPresent'] := Assigned(Landscape);
    Row.B['hasHeights'] := False;
    Row.A['layers'].Clear;
    xeCellWriteWater(Row.O['water'],Cell,World,True);
    if not Assigned(Landscape) then begin
      Row.S['reason'] := 'land_not_found';
      Row.I['byteLength'] := 0;
      Exit;
    end;
    Inc(LandCount);
    Row.O['locator'].S['file'] := Landscape._File.FileName;
    Row.O['locator'].S['formId'] := Landscape.LoadOrderFormID.ToString(False);
    Row.O['locator'].S['path'] := '';
    xeTerrainWriteFlags(Row.O['flags'],Landscape.ElementBySignature[DATA]);
    Digest := THashSHA2.Create(THashSHA2.TSHA2Version.SHA256);
    VHGT := Landscape.ElementBySignature[wbDefinitionsSignatures.VHGT];
    if Assigned(VHGT) then begin
      xeExportHeights(VHGT,Heights);
      Row.B['hasHeights'] := True;
      Row.L['heightOffset'] := Sink.Bytes;
      Sink.Append(Heights,SizeOf(Heights));
      Digest.Update(Heights,SizeOf(Heights));
      Inc(HeightCount);
    end;
    Layers := xeTerrainContainer(xeTerrainChildByPath(Landscape,'Layers'));
    if Assigned(Layers) then
      for var I := 0 to Pred(Layers.ElementCount) do begin
        Layer := Layers.Elements[I];
        Key := xeTerrainChildBySignature(Layer,'BTXT');
        var IsBase := Assigned(Key);
        if not IsBase then Key := xeTerrainChildBySignature(Layer,'ATXT');
        if not Assigned(Key) then raise xeAutomationInvalidTarget('Unknown LAND layer header');
        var Entry := Row.A['layers'].AddObject;
        Inc(LayerCount);
        if IsBase then
          xeTerrainWriteLayerHeader(Entry,'base',I,Key,Grass)
        else begin
          xeTerrainWriteLayerHeader(Entry,'alpha',I,Key,Grass);
          VTXT := xeTerrainChildBySignature(Layer,'VTXT');
          xeExportOpacity(VTXT,Exact,Factor,Alpha);
          Entry.L['alphaOffset'] := Sink.Bytes;
          Entry.B['hasVtxt'] := Assigned(VTXT);
          Sink.Append(Alpha,SizeOf(Alpha));
          Digest.Update(Alpha,SizeOf(Alpha));
          Inc(AlphaCount);
        end;
      end;
    Row.L['byteLength'] := Sink.Bytes - Row.L['byteOffset'];
    Row.S['payloadSHA256'] := LowerCase(Digest.HashAsString);
  end;

begin
  Started := GetTickCount64;
  if not (wbGameMode in [gmTES5,gmSSE,gmFO4]) then
    raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode,'Terrain export requires TES5 or Fallout 4 LAND records');
  xeTerrainRejectUnknownArgs(Args,['file','formId','worldspace','out','grid','includeGrass']);
  if Args.Contains('worldspace') then begin
    if Args.Contains('file') or Args.Contains('formId') then
      raise xeAutomationInvalidRequest('Give a worldspace ID or a file/formId locator, not both');
    World := xeTerrainResolveID(Args,'worldspace',WRLD).MasterOrSelf;
  end else begin
    World := xeAutomationResolveMainRecordInFile(xeAutomationRequirePluginFile(xeAutomationRequireStringArg(Args,'file')),
      xeAutomationRequireStringArg(Args,'formId'));
    if not Assigned(World) or (World.Signature <> WRLD) or World.MasterOrSelf.HighestOverrideOrSelf[High(Integer)].IsDeleted then
      raise xeAutomationInvalidRequest('world.export_terrain requires a live WRLD locator');
  end;
  IncludeGrass := False;
  if Args.Contains('includeGrass') then begin
    if Args.Types['includeGrass'] <> jdtBool then raise xeAutomationInvalidRequest('includeGrass must be boolean');
    IncludeGrass := Args.B['includeGrass'];
  end;
  MinGrid.x := Low(SmallInt); MinGrid.y := Low(SmallInt);
  MaxGrid.x := High(SmallInt); MaxGrid.y := High(SmallInt);
  if Args.Contains('grid') then begin
    if (Args.Types['grid'] <> jdtArray) or (Args.A['grid'].Count <> 4) then
      raise xeAutomationInvalidRequest('grid must be [minX,minY,maxX,maxY]');
    MinGrid.x := Axis(0); MinGrid.y := Axis(1); MaxGrid.x := Axis(2); MaxGrid.y := Axis(3);
    if (MinGrid.x > MaxGrid.x) or (MinGrid.y > MaxGrid.y) then raise xeAutomationInvalidRequest('grid bounds inverted');
  end;
  Exact := FindCmdLineSwitch('automation-stock-owned-edit');
  Factor := IntPower(10,-wbFloatDigits);
  LandCount := 0; HeightCount := 0; LayerCount := 0; AlphaCount := 0;
  Sink := TxeWorldExportSink.Create(xeAutomationRequireStringArg(Args,'out'),wekTerrain);
  try
    Header := TJsonObject.Create;
    Index := TJsonObject.Create;
    Footer := TJsonObject.Create;
    try
      Header.S['type'] := 'header'; Header.S['schema'] := xeTerrainExportSchema;
      Header.S['file'] := World._File.FileName;
      Header.S['worldspace'] := World.LoadOrderFormID.ToString(False);
      Header.S['editorId'] := World.EditorID;
      Header.F['cellSize'] := wbCellSizeFactor;
      Header.S['encoding'] := 'float32-le'; Header.S['units'] := 'BU';
      Header.S['order'] := 'row-major, south to north, west to east';
      Header.I['heightSide'] := 33; Header.I['alphaSide'] := 17;
      Header.B['includeGrass'] := IncludeGrass;
      if Args.Contains('grid') then Header.A['grid'].Assign(Args.A['grid']);
      Sink.Line(Header);
      Index.S['type'] := 'index'; Index.A['cells'].Clear;
      Grass := nil;
      if IncludeGrass then begin
        Grass := Index.O['grass'];
        Grass.O['ltex'] := TJsonObject.Create;
        Grass.O['gras'] := TJsonObject.Create;
      end;
      xeCellCollectWinningGridRange(World,MinGrid,MaxGrid,Cells);
      for var Cell in Cells do Segment(Cell);
      IndexAt := Sink.Bytes;
      Sink.Line(Index);
      Footer.S['type'] := 'end'; Footer.L['indexOffset'] := IndexAt;
      Footer.I['cells'] := Index.A['cells'].Count;
      Footer.I['lands'] := LandCount; Footer.I['heights'] := HeightCount;
      Footer.I['layers'] := LayerCount; Footer.I['alphaLayers'] := AlphaCount;
      Sink.Line(Footer);
      Result := TJsonObject.Create;
      try
        Result.S['schema'] := xeTerrainExportSchema;
        Result.I['cells'] := Index.A['cells'].Count;
        Result.I['lands'] := LandCount; Result.I['heights'] := HeightCount;
        Result.I['layers'] := LayerCount; Result.I['alphaLayers'] := AlphaCount;
        Result.L['indexOffset'] := IndexAt;
        Sink.Publish(Result);
        Result.L['elapsedMs'] := GetTickCount64 - Started;
      except Result.Free; raise end;
    finally Footer.Free; Index.Free; Header.Free end;
  finally Sink.Free end;
end;
