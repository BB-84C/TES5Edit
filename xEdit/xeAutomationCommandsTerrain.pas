unit xeAutomationCommandsTerrain;

{ Batch terrain reads for the independent scene renderer.

  `terrain.land_layers` takes a WRLD locator plus an inclusive cell grid range and returns,
  per cell, the LAND landscape record: DATA flags, the ordered layer table (BTXT base layers
  and ATXT alpha-layer headers with quadrant / texture / layer index), the VTXT alpha payload
  per alpha layer, and optionally the VHGT height grid.

  Alpha payloads are returned as exact little-endian hex by default (8 bytes per entry:
  u16 Position, 2 unused bytes, f32 Opacity) so large layers stay inside the serve limit;
  `alpha:"decoded"` returns numbers instead, and `alpha:"none"` returns counts only.

  Read-only: this unit never mutates a record and never saves a file. }

interface

procedure xeAutomationRegisterTerrainCommands;

implementation

uses
  SysUtils,
  Classes,
  Generics.Collections,
  System.Hash,
  Math,
  Variants,
  Windows,
  JsonDataObjects,
  wbInterface,
  wbImplementation,
  wbDefinitionsSignatures,
  xeAutomationCommandsCells,
  xeAutomationCommandsRecords,
  xeAutomationMutationPolicy,
  xeAutomationDataLookup,
  xeAutomationErrors,
  xeAutomationObjectModel,
  xeAutomationRegistry,
  xeAutomationTypes;

const
  xeTerrainLandMaxCells = 64;
  xeTerrainLandDefaultCells = 16;
  xeTerrainAlphaEntryBytes = 8;
  xeTerrainAlphaDefaultDecodedLimit = 1089;
  xeTerrainHexMaxBytes = 512 * 1024;

type
  TxeTerrainAlphaMode = (tamNone, tamHex, tamDecoded);

function xeTerrainElementInt64(const AElement: IwbElement): Int64;
var
  lValue: Variant;
begin
  Result := 0;
  if not Assigned(AElement) then
    Exit;
  lValue := AElement.NativeValue;
  case VarType(lValue) and varTypeMask of
    varSmallint, varInteger, varShortInt, varByte, varWord:
      Result := lValue;
    varLongWord, varInt64, varUInt64:
      Result := lValue;
    varSingle, varDouble:
      Result := Trunc(Double(lValue));
  end;
end;

function xeTerrainElementDouble(const AElement: IwbElement): Double;
var
  lValue: Variant;
begin
  Result := 0;
  if not Assigned(AElement) then
    Exit;
  lValue := AElement.NativeValue;
  case VarType(lValue) and varTypeMask of
    varSingle, varDouble:
      Result := Double(lValue);
    varSmallint, varInteger, varShortInt, varByte, varWord,
    varLongWord, varInt64, varUInt64:
      Result := Int64(lValue);
  end;
end;

// The generic float formatter rounds through a display precision factor;
// even an integral VHGT offset of 39 can be read as 38.9999999015345. That
// breaks exact boundary checks. VHGT always uses the stored f32, including
// in-memory edits. For opacity the owned edit route needs the same precision.
function xeTerrainStoredFloat(const E: IwbElement; const AlwaysExact: Boolean = False): Double;
var Data: IwbDataContainer; P: Pointer; V: Single;
begin
  if (AlwaysExact or FindCmdLineSwitch('automation-stock-owned-edit')) and Supports(E, IwbDataContainer, Data) then begin
    P := Data.DataBasePtr;
    if Assigned(P) and (NativeUInt(Data.DataEndPtr) = NativeUInt(P) + SizeOf(V)) then begin
      Move(P^,V,SizeOf(V));
      if not IsNaN(V) and not IsInfinite(V) then Exit(V);
    end;
  end;
  Result := xeTerrainElementDouble(E);
end;

function xeTerrainContainer(const AElement: IwbElement): IwbContainerElementRef;
begin
  Result := nil;
  if not Assigned(AElement) then
    Exit;
  if not Supports(AElement, IwbContainerElementRef, Result) then
    Result := nil;
end;

function xeTerrainChildByPath(const AElement: IwbElement; const APath: string): IwbElement;
var
  lContainer: IwbContainerElementRef;
begin
  Result := nil;
  lContainer := xeTerrainContainer(AElement);
  if not Assigned(lContainer) then
    Exit;
  try
    Result := lContainer.ElementByPath[APath];
  except
    Result := nil;
  end;
end;

function xeTerrainChildBySignature(const AElement: IwbElement;
  const ASignature: string): IwbElement;
var
  lContainer: IwbContainerElementRef;
  lChild: IwbElement;
  lHasSignature: IwbHasSignature;
  i: Integer;
begin
  Result := nil;
  lContainer := xeTerrainContainer(AElement);
  if not Assigned(lContainer) then
    Exit;
  for i := 0 to Pred(lContainer.ElementCount) do begin
    lChild := lContainer.Elements[i];
    if not Assigned(lChild) then
      Continue;
    lHasSignature := nil;
    if Supports(lChild, IwbHasSignature, lHasSignature) and
       SameText(Trim(lHasSignature.Signature), Trim(ASignature)) then
      Exit(lChild);
  end;
end;

// Fallback lookup for nodes that xEdit exposes under a decorated name rather than as a
// directly addressable subrecord (LAND VTXT / VHGT live inside anonymous struct members).
function xeTerrainFindChild(const AParent: IwbElement; const ASignature, ANamePart: string): IwbElement;
var
  lContainer: IwbContainerElementRef;
  lChild: IwbElement;
  lHasSignature: IwbHasSignature;
  i: Integer;
begin
  Result := xeTerrainChildBySignature(AParent, ASignature);
  if Assigned(Result) then
    Exit;
  lContainer := xeTerrainContainer(AParent);
  if not Assigned(lContainer) then
    Exit;
  for i := 0 to Pred(lContainer.ElementCount) do begin
    lChild := lContainer.Elements[i];
    if not Assigned(lChild) then
      Continue;
    if (ANamePart <> '') and (Pos(ANamePart, UpperCase(lChild.Name)) > 0) then
      Exit(lChild);
    if Assigned(xeTerrainContainer(lChild)) then begin
      Result := xeTerrainFindChild(lChild, ASignature, ANamePart);
      if Assigned(Result) then
        Exit;
    end;
  end;
end;

procedure xeTerrainWriteFormIDRef(const ATarget: TJsonObject; const AElement: IwbElement);
var
  lLinked: IwbElement;
  lRecord: IwbMainRecord;
  lValue: Variant;
begin
  if not Assigned(AElement) then
    Exit;
  // Preserve the legacy native value. Its prefix can be local to the LAND
  // plugin's masters: this is not the canonical load-order identity.
  try
    lValue := AElement.NativeValue;
  except
    VarClear(lValue);
  end;
  if VarIsOrdinal(lValue) then
    ATarget.S['formId'] := IntToHex(Int64(lValue), 8)
  else begin
    try
      ATarget.S['formId'] := AElement.EditValue;
    except
      ATarget.S['formId'] := '';
    end;
  end;
  lLinked := nil;
  try
    lLinked := AElement.LinksTo;
  except
    lLinked := nil;
  end;
  if Assigned(lLinked) and Supports(lLinked, IwbMainRecord, lRecord) then begin
    ATarget.S['signature'] := lRecord.Signature;
    if Trim(lRecord.EditorID) <> '' then
      ATarget.S['editorId'] := lRecord.EditorID;
  end;
end;

function xeTerrainBytesToHex(const aBytes: TBytes): string;
const
  HexDigits: array [0..15] of Char = '0123456789ABCDEF';
var
  i: Integer;
begin
  SetLength(Result, Length(aBytes) * 2);
  for i := 0 to Pred(Length(aBytes)) do begin
    Result[i * 2 + 1] := HexDigits[aBytes[i] shr 4];
    Result[i * 2 + 2] := HexDigits[aBytes[i] and $0F];
  end;
end;

// Reject arguments the command does not understand instead of silently ignoring them: a typo in
// a switch name produced a successful-looking reply with the requested data missing.
procedure xeTerrainRejectUnknownArgs(const AArgs: TJsonObject; const AAllowed: array of string);
var
  lNames: TStringList;
  i: Integer;
begin
  lNames := TStringList.Create;
  try
    lNames.CaseSensitive := False;
    for i := Low(AAllowed) to High(AAllowed) do
      lNames.Add(AAllowed[i]);
    for i := 0 to Pred(AArgs.Count) do
      if lNames.IndexOf(AArgs.Names[i]) < 0 then
        raise xeAutomationInvalidRequest(Format(
          'Automation terrain.land_layers does not accept the argument "%s"; allowed: %s',
          [AArgs.Names[i], lNames.CommaText]));
  finally
    lNames.Free;
  end;
end;

function xeTerrainHexToBytes(const AHex: string): TBytes;
var
  i: Integer;
begin
  SetLength(Result, Length(AHex) div 2);
  for i := 0 to Pred(Length(Result)) do
    Result[i] := Byte(StrToInt('$' + Copy(AHex, i * 2 + 1, 2)));
end;

function xeTerrainSafeFloat(const AValue: Double): Double;
begin
  if IsNan(AValue) or IsInfinite(AValue) then
    Exit(0);
  if Abs(AValue) < 1e-3 then
    Exit(0);
  Result := RoundTo(AValue, -6);
end;

// The legacy texture.formId is not used as an identity: a FormID payload can be file-local.
function xeTerrainGrassLink(const AElement: IwbElement; const ASignature: TwbSignature;
  out ARecord: IwbMainRecord): string;
var
  lLinked: IwbMainRecord;
  lValue: Variant;
  lID: TwbFormID;
begin
  Result := '';
  ARecord := nil;
  if not Assigned(AElement) then
    Exit;
  try
    if Supports(AElement.LinksTo, IwbMainRecord, lLinked) then begin
      Result := lLinked.LoadOrderFormID.ToString(False);
      if lLinked.Signature = ASignature then
        ARecord := lLinked.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
      Exit;
    end;
    lValue := AElement.NativeValue;
    if not VarIsOrdinal(lValue) then
      Exit;
    lID := TwbFormID.FromCardinal(Cardinal(lValue));
    if not lID.IsNull then begin
      lID := AElement._File.FileFormIDtoLoadOrderFormID(lID, AElement.MastersUpdated);
      if not lID.IsNull then
        Result := lID.ToString(False);
    end;
  except
    // An unresolvable/malformed link remains absent, never coerced to a valid key.
  end;
end;

function xeTerrainWriteGrassStatus(const ARow: TJsonObject; const ARecord: IwbMainRecord): Boolean;
begin
  Result := False;
  if not Assigned(ARecord) then begin
    ARow.S['status'] := 'unresolved';
    Exit;
  end;
  ARow.S['sourceFile'] := ARecord._File.FileName;
  if ARecord.IsDeleted then
    ARow.S['status'] := 'deleted'
  else begin
    ARow.S['status'] := 'resolved';
    if ARecord.EditorID <> '' then
      ARow.S['editorId'] := ARecord.EditorID;
    Result := True;
  end;
end;

procedure xeTerrainWriteGrassRecord(const ARow: TJsonObject; const ARecord: IwbMainRecord);
const
  FlagNames: array[0..2] of string = ('Vertex Lighting', 'Uniform Scaling', 'Fit to Slope');
var
  lData, lFlags: IwbElement;
  lModel: string;
  lRawFlags: Int64;
  lFlagText: TJsonArray;
  i: Integer;

  procedure ReadField(const AKey, AName: string; const AInteger: Boolean);
  var
    lLeaf: IwbElement;
    lValue: Variant;
    lNumber: Double;
    lText: string;
  begin
    ARow.O[AKey] := nil;
    lLeaf := xeTerrainChildByPath(lData, AName);
    if not Assigned(lLeaf) then
      Exit;
    lValue := lLeaf.NativeValue;
    if AInteger then begin
      if VarIsOrdinal(lValue) then
        ARow.L[AKey] := Int64(lValue);
    end else if (VarType(lValue) and varTypeMask) in [varSingle, varDouble] then begin
      lNumber := Double(lValue);
      if IsNan(lNumber) or IsInfinite(lNumber) then
        Exit;
      // The JSON encoder appends .0 to dotless scientific notation. Keep the authored
      // number when it can be encoded, use an exact integer if possible, otherwise null.
      lText := FloatToStrF(lNumber, ffGeneral, 15, 0, TFormatSettings.Invariant);
      if (Pos('E', UpperCase(lText)) = 0) or (Pos('.', lText) <> 0) then
        ARow.F[AKey] := lNumber
      else if (Abs(lNumber) < 9e18) and (Frac(lNumber) = 0) then
        ARow.L[AKey] := Trunc(lNumber);
    end;
  end;

begin
  if not xeTerrainWriteGrassStatus(ARow, ARecord) then
    Exit;
  lModel := xeCellLogicalModelPath(xeCellModelPath(ARecord));
  if lModel = '' then
    ARow.O['modelLogical'] := nil
  else
    ARow.S['modelLogical'] := lModel;
  lData := ARecord.ElementBySignature[DATA];
  ReadField('density', 'Density', True);
  ReadField('minSlope', 'Min Slope', True);
  ReadField('maxSlope', 'Max Slope', True);
  ReadField('unitsFromWater', 'Units From Water', True);
  ReadField('unitsFromWaterType', 'Units From Water Type', True);
  ReadField('positionRange', 'Position Range', False);
  ReadField('heightRange', 'Height Range', False);
  ReadField('colorRange', 'Color Range', False);
  ReadField('wavePeriod', 'Wave Period', False);
  lFlags := xeTerrainChildByPath(lData, 'Flags');
  if not Assigned(lFlags) or not VarIsOrdinal(lFlags.NativeValue) then begin
    ARow.O['flags'] := nil;
    ARow.O['flagsText'] := nil;
    ARow.O['vertexLighting'] := nil;
    ARow.O['uniformScaling'] := nil;
    ARow.O['fitToSlope'] := nil;
    Exit;
  end;
  lRawFlags := xeTerrainElementInt64(lFlags);
  ARow.L['flags'] := lRawFlags;
  lFlagText := ARow.A['flagsText'];
  for i := Low(FlagNames) to High(FlagNames) do
    if (lRawFlags and (1 shl i)) <> 0 then
      lFlagText.Add(FlagNames[i]);
  ARow.B['vertexLighting'] := (lRawFlags and $01) <> 0;
  ARow.B['uniformScaling'] := (lRawFlags and $02) <> 0;
  ARow.B['fitToSlope'] := (lRawFlags and $04) <> 0;
end;

procedure xeTerrainWriteTexture(const ATexture: TJsonObject; const ALink: IwbElement;
  const AGrass: TJsonObject);
var
  lLtex, lGras: IwbMainRecord;
  lList: IwbContainerElementRef;
  lTextureID, lGrassID: string;
  lTextures, lRecords, lRow: TJsonObject;
  lRefs: TJsonArray;
  i: Integer;
begin
  xeTerrainWriteFormIDRef(ATexture, ALink);
  lTextureID := xeTerrainGrassLink(ALink, LTEX, lLtex);
  if lTextureID = '' then ATexture.Values['canonicalFormId'] := Null
  else ATexture.S['canonicalFormId'] := lTextureID;
  if not Assigned(lLtex) then ATexture.Values['sourceFile'] := Null;
  xeTerrainWriteGrassStatus(ATexture, lLtex);
  // Only the deduplicated GNAM/GRAS expansion depends on includeGrass.
  if not Assigned(AGrass) or (lTextureID = '') then Exit;
  lTextures := AGrass.O['ltex'];
  if lTextures.Contains(lTextureID) then
    Exit;
  lRow := lTextures.O[lTextureID];
  if not xeTerrainWriteGrassStatus(lRow, lLtex) then begin
    lRow.O['grassFormIds'] := nil;
    Exit;
  end;
  lRefs := lRow.A['grassFormIds'];
  lList := xeTerrainContainer(xeTerrainChildByPath(lLtex, 'Grasses'));
  if not Assigned(lList) then
    Exit; // Resolved LTEX without GNAM: known empty list.
  lRecords := AGrass.O['gras'];
  for i := 0 to Pred(lList.ElementCount) do begin
    lGrassID := xeTerrainGrassLink(lList.Elements[i], GRAS, lGras);
    if lGrassID = '' then begin
      lRefs.Add(TJsonObject(nil));
      Continue;
    end;
    lRefs.Add(lGrassID);
    if not lRecords.Contains(lGrassID) then
      xeTerrainWriteGrassRecord(lRecords.O[lGrassID], lGras);
  end;
end;

procedure xeTerrainWriteLayerHeader(const ATarget: TJsonObject; const AKind: string;
  const ALayerIndex: Integer; const AHeader: IwbElement; const AGrass: TJsonObject);
var
  lElement: IwbElement;
begin
  ATarget.I['layerIndex'] := ALayerIndex;
  ATarget.S['kind'] := AKind;
  lElement := xeTerrainChildByPath(AHeader, 'Texture');
  xeTerrainWriteTexture(ATarget.O['texture'], lElement, AGrass);
  lElement := xeTerrainChildByPath(AHeader, 'Quadrant');
  if Assigned(lElement) then begin
    ATarget.I['quadrant'] := xeTerrainElementInt64(lElement);
    ATarget.S['quadrantName'] := lElement.EditValue;
  end;
  lElement := xeTerrainChildByPath(AHeader, 'Layer');
  if Assigned(lElement) then
    ATarget.I['layer'] := xeTerrainElementInt64(lElement);
end;

// VTXT entries are 8 native bytes: u16 Position, 2 unused bytes, f32 Opacity.
// xEdit materializes LAND VTXT/VHGT as plain byte arrays when simple records are enabled
// (the automation daemon runs in view/simple mode). Read the stored bytes verbatim instead of
// walking child elements in that case: the wire format is identical either way.
function xeTerrainElementHex(const AElement: IwbElement): string;
var
  lText: string;
  i: Integer;
begin
  Result := '';
  if not Assigned(AElement) then
    Exit;
  try
    lText := UpperCase(Trim(AElement.EditValue));
  except
    Exit;
  end;
  SetLength(Result, Length(lText));
  i := 0;
  for var lChar in lText do
    if CharInSet(lChar, ['0'..'9', 'A'..'F']) then begin
      Inc(i);
      Result[i] := lChar;
    end;
  SetLength(Result, i);
end;

function xeTerrainAlphaFromBytes(const ATarget: TJsonObject; const AAlpha: IwbElement;
  const AMode: TxeTerrainAlphaMode; const ADecodedLimit: Integer): Boolean;
var
  lHex: string;
  lEntries: TJsonArray;
  lEntryObject: TJsonObject;
  lBytes: TBytes;
  lByteOffset: Integer;
  i, lLimit: Integer;
begin
  Result := False;
  lHex := xeTerrainElementHex(AAlpha);
  if (lHex = '') or ((Length(lHex) mod (xeTerrainAlphaEntryBytes * 2)) <> 0) then
    Exit;
  Result := True;
  ATarget.I['count'] := Length(lHex) div (xeTerrainAlphaEntryBytes * 2);
  ATarget.I['entryBytes'] := xeTerrainAlphaEntryBytes;
  ATarget.S['layout'] := 'u16 position, 2 unused bytes, f32 opacity (little endian)';
  if AMode = tamNone then
    Exit;
  if AMode = tamHex then begin
    ATarget.I['emitted'] := ATarget.I['count'];
    ATarget.S['hex'] := lHex;
    Exit;
  end;
  // decoded: unpack u16 position + f32 opacity straight from the stored bytes
  if ATarget.I['count'] > 0 then begin
    lEntries := ATarget.A['entries'];
    lLimit := ATarget.I['count'];
    if (ADecodedLimit > 0) and (lLimit > ADecodedLimit) then begin
      lLimit := ADecodedLimit;
      ATarget.B['truncated'] := True;
    end;
    ATarget.I['emitted'] := lLimit;
    // Decode the stored bytes themselves (little endian), not the hex digits: a numeric read
    // of the hex string would silently byte-swap both the position and the opacity float.
    SetLength(lBytes, Length(lHex) div 2);
    for i := 0 to Pred(Length(lBytes)) do
      lBytes[i] := Byte(StrToInt('$' + Copy(lHex, i * 2 + 1, 2)));
    for i := 0 to Pred(lLimit) do
      begin
        lEntryObject := lEntries.AddObject;
        lByteOffset := i * xeTerrainAlphaEntryBytes;
        lEntryObject.I['position'] := PWord(@lBytes[lByteOffset])^;
        lEntryObject.F['opacity'] := PSingle(@lBytes[lByteOffset + 4])^;
      end;
  end;
end;

procedure xeTerrainWriteAlpha(const ATarget: TJsonObject; const AAlpha: IwbElement;
  const AMode: TxeTerrainAlphaMode; const ADecodedLimit: Integer);
var
  lEntry, lPosition, lOpacity: IwbElement;
  lContainer, lEntryContainer: IwbContainerElementRef;
  lEntries: TJsonArray;
  lBytes: TBytes;
  lCount, i: Integer;
begin
  if not Assigned(AAlpha) then
    Exit;
  lContainer := xeTerrainContainer(AAlpha);
  if (not Assigned(lContainer)) or (lContainer.ElementCount = 0) then begin
    if xeTerrainAlphaFromBytes(ATarget, AAlpha, AMode, ADecodedLimit) then
      Exit;
    if not Assigned(lContainer) then
      Exit;
  end;
  ATarget.I['count'] := lContainer.ElementCount;
  ATarget.I['entryBytes'] := xeTerrainAlphaEntryBytes;
  if AMode = tamNone then
    Exit;

  if AMode = tamDecoded then begin
    lEntries := ATarget.A['entries'];
    lCount := lContainer.ElementCount;
    if (ADecodedLimit > 0) and (lCount > ADecodedLimit) then begin
      lCount := ADecodedLimit;
      ATarget.B['truncated'] := True;
    end;
    ATarget.I['emitted'] := lCount;
    for i := 0 to Pred(lCount) do begin
      lEntryContainer := xeTerrainContainer(lContainer.Elements[i]);
      lPosition := nil;
      lOpacity := nil;
      if Assigned(lEntryContainer) then begin
        lPosition := xeTerrainChildByPath(lEntryContainer, 'Position');
        lOpacity := xeTerrainChildByPath(lEntryContainer, 'Opacity');
      end;
      with lEntries.AddObject do begin
        I['position'] := xeTerrainElementInt64(lPosition);
        F['opacity'] := xeTerrainStoredFloat(lOpacity);
      end;
    end;
    Exit;
  end;

  lCount := lContainer.ElementCount;
  if (lCount < 0) or (Int64(lCount) * xeTerrainAlphaEntryBytes > xeTerrainHexMaxBytes) then begin
    ATarget.B['truncated'] := True;
    ATarget.I['emitted'] := 0;
    Exit;
  end;
  SetLength(lBytes, lCount * xeTerrainAlphaEntryBytes);
  for i := 0 to Pred(lCount) do begin
    lEntryContainer := xeTerrainContainer(lContainer.Elements[i]);
    if not Assigned(lEntryContainer) then
      Continue;
    lPosition := xeTerrainChildByPath(lEntryContainer, 'Position');
    lOpacity := xeTerrainChildByPath(lEntryContainer, 'Opacity');
    if Assigned(lPosition) then
      PWord(@lBytes[i * xeTerrainAlphaEntryBytes])^ := Word(xeTerrainElementInt64(lPosition));
    if Assigned(lOpacity) then
      PSingle(@lBytes[i * xeTerrainAlphaEntryBytes + 4])^ := xeTerrainStoredFloat(lOpacity);
  end;
  ATarget.I['emitted'] := lCount;
  ATarget.S['layout'] := 'u16 position, 2 unused bytes, f32 opacity (little endian)';
  ATarget.S['hex'] := xeTerrainBytesToHex(lBytes);
end;

procedure xeTerrainWriteHeight(const ATarget: TJsonObject; const AVhgt: IwbElement);
var
  lOffset, lRows, lRowOut: IwbElement;
  lHex: string;
  lBytes: TBytes;
  lRowContainer, lContainer: IwbContainerElementRef;
  lRowJson, lRowsJson: TJsonArray;
  lRowNumber, lColumn: Integer;
  lValue: TJsonArray;
begin
  if not Assigned(AVhgt) then
    Exit;
  // Simple-record mode stores VHGT as the raw 4 + 1089 + 3 byte payload. Decode it here so
  // consumers get the 33x33 vertex grid plus the offset instead of a hex blob they must parse.
  if (not Assigned(xeTerrainContainer(AVhgt))) or
     (xeTerrainContainer(AVhgt).ElementCount = 0) then begin
    lHex := xeTerrainElementHex(AVhgt);
    if (lHex <> '') and (Length(lHex) >= (4 + 1089) * 2) then begin
      lBytes := xeTerrainHexToBytes(lHex);
      ATarget.S['layout'] := 'f32 offset, 1089 signed bytes (33x33, row = south->north), 3 unused';
      var Stored := PSingle(@lBytes[0])^;
      if IsNaN(Stored) or IsInfinite(Stored) then
        raise xeAutomationInvalidTarget('Non-finite VHGT offset');
      ATarget.F['offset'] := Stored;
      ATarget.I['byteCount'] := Length(lBytes);
      ATarget.B['hasHeights'] := True;
      lRowsJson := ATarget.A['rows'];
      for lRowNumber := 0 to 32 do begin
        lRowJson := lRowsJson.AddArray;
        for lColumn := 0 to 32 do
          lRowJson.Add(ShortInt(lBytes[4 + lRowNumber * 33 + lColumn]));
      end;
      ATarget.I['rowCount'] := 33;
      ATarget.I['columnCount'] := 33;
      ATarget.S['rawHex'] := lHex;
    end else
      ATarget.B['hasHeights'] := False;
    Exit;
  end;
  lOffset := xeTerrainChildByPath(AVhgt, 'Offset');
  if Assigned(lOffset) then
    ATarget.F['offset'] := xeTerrainStoredFloat(lOffset,True);
  lRows := xeTerrainChildByPath(AVhgt, 'Height Data');
  if not Assigned(lRows) then
    Exit;
  lContainer := xeTerrainContainer(lRows);
  if (not Assigned(lContainer)) or (lContainer.ElementCount = 0) then
    Exit;
  lRowsJson := ATarget.A['rows'];
  for lRowNumber := 0 to Pred(lContainer.ElementCount) do begin
    lValue := lRowsJson.AddArray;
    lRowOut := lContainer.Elements[lRowNumber];
    lRowContainer := xeTerrainContainer(lRowOut);
    if not Assigned(lRowContainer) then
      Continue;
    for lColumn := 0 to Pred(lRowContainer.ElementCount) do
      lValue.Add(xeTerrainElementInt64(lRowContainer.Elements[lColumn]));
  end;
  ATarget.I['rowCount'] := lRowsJson.Count;
  if lRowsJson.Count > 0 then
    ATarget.I['columnCount'] := lRowsJson.A[0].Count;
  ATarget.B['hasHeights'] := lRowsJson.Count > 0;
end;

function xeTerrainSignatureOf(const AElement: IwbElement): string;
var
  lHasSignature: IwbHasSignature;
begin
  Result := '';
  if not Assigned(AElement) then
    Exit;
  if Supports(AElement, IwbHasSignature, lHasSignature) then
    Result := UpperCase(Trim(lHasSignature.Signature));
end;
procedure xeTerrainWriteFlags(const ATarget: TJsonObject; const AFlags: IwbElement);
var
  lValue: Int64;
begin
  if not Assigned(AFlags) then
    Exit;
  lValue := xeTerrainElementInt64(AFlags);
  ATarget.L['raw'] := lValue;
  ATarget.B['hasNormals'] := (lValue and $001) <> 0;
  ATarget.B['hasColors'] := (lValue and $002) <> 0;
  ATarget.B['hasLayers'] := (lValue and $004) <> 0;
end;

procedure xeTerrainWriteLand(const ATarget: TJsonObject; const ALand: IwbMainRecord;
  const AAlphaMode: TxeTerrainAlphaMode; const ADecodedLimit: Integer;
  const AIncludeHeight: Boolean; const AGrass: TJsonObject);
var
  lLayerContainer, lChildContainer: IwbContainerElementRef;
  lLayersNode, lChild, lLayerElement, lHeaderNode, lAlphaNode: IwbElement;
  lLayers: TJsonArray;
  lLayerObject, lAlphaObject: TJsonObject;
  lLayerNumber, lChildNumber, lLayerIndex: Integer;
  lSignature, lKind: string;
begin
  ATarget.O['locator'].S['file'] := ALand._File.FileName;
  ATarget.O['locator'].S['formId'] := ALand.LoadOrderFormID.ToString(False);
  ATarget.O['locator'].S['path'] := '';
  xeAutomationWriteElementSummary(ATarget.O['object'], ALand, '');

  xeTerrainWriteFlags(ATarget.O['flags'], xeTerrainFindChild(ALand, 'DATA', ''));

  lLayers := ATarget.A['layers'];
  lLayersNode := xeTerrainChildByPath(ALand, 'Layers');
  lLayerContainer := xeTerrainContainer(lLayersNode);
  lLayerIndex := -1;
  if Assigned(lLayerContainer) then
    for lLayerNumber := 0 to Pred(lLayerContainer.ElementCount) do begin
      // Each Layers entry is a union whose selected member is the "Base Layer" (BTXT) or
      // "Alpha Layer" (ATXT + VTXT) struct; the struct exposes its key member's signature,
      // so accept either the struct itself or a wrapper around it.
      lLayerElement := lLayerContainer.Elements[lLayerNumber];
      if not Assigned(lLayerElement) then
        Continue;
      lSignature := xeTerrainSignatureOf(lLayerElement);
      if (lSignature <> 'BTXT') and (lSignature <> 'ATXT') then begin
        lChildContainer := xeTerrainContainer(lLayerElement);
        if not Assigned(lChildContainer) then
          Continue;
        lLayerElement := nil;
        for lChildNumber := 0 to Pred(lChildContainer.ElementCount) do begin
          lChild := lChildContainer.Elements[lChildNumber];
          lSignature := xeTerrainSignatureOf(lChild);
          if (lSignature = 'BTXT') or (lSignature = 'ATXT') then begin
            lLayerElement := lChild;
            Break;
          end;
        end;
        if not Assigned(lLayerElement) then
          Continue;
      end;
      Inc(lLayerIndex);
      if lSignature = 'BTXT' then
        lKind := 'base'
      else
        lKind := 'alpha';
      lLayerObject := lLayers.AddObject;
      // The layer struct carries the BTXT / ATXT subrecord that holds Texture, Quadrant and Layer.
      if lSignature = 'BTXT' then
        lHeaderNode := xeTerrainFindChild(lLayerElement, 'BTXT', 'BASE LAYER')
      else
        lHeaderNode := xeTerrainFindChild(lLayerElement, 'ATXT', 'ALPHA LAYER');
      if not Assigned(lHeaderNode) then
        lHeaderNode := lLayerElement;
      xeTerrainWriteLayerHeader(lLayerObject, lKind, lLayerIndex, lHeaderNode, AGrass);
      if lKind = 'alpha' then begin
        lAlphaNode := xeTerrainFindChild(lLayerElement, 'VTXT', 'ALPHA LAYER DATA');
        if Assigned(lAlphaNode) then begin
          lAlphaObject := ATarget.A['alpha'].AddObject;
          lAlphaObject.I['layerIndex'] := lLayerIndex;
          xeTerrainWriteAlpha(lAlphaObject, lAlphaNode, AAlphaMode, ADecodedLimit);
        end;
      end;
    end;
  ATarget.I['layerCount'] := lLayers.Count;
  if AIncludeHeight then
    xeTerrainWriteHeight(ATarget.O['height'], xeTerrainFindChild(ALand, 'VHGT', 'VERTEX HEIGHT'));
end;

function xeTerrainIntPair(const AArgs: TJsonObject; const AName: string;
  out AX, AY: Integer): Boolean;
var
  lPair: TJsonArray;
begin
  Result := False;
  AX := 0;
  AY := 0;
  if (not AArgs.Contains(AName)) or (AArgs.Types[AName] <> jdtArray) then
    Exit;
  lPair := AArgs.A[AName];
  if (lPair.Count <> 2) or (not (lPair.Types[0] in [jdtInt, jdtLong])) or
     (not (lPair.Types[1] in [jdtInt, jdtLong])) then
    Exit;
  AX := Integer(lPair.L[0]);
  AY := Integer(lPair.L[1]);
  Result := True;
end;

function xeTerrainWinningLand(const ACell: IwbMainRecord): IwbMainRecord;
begin
  // A metadata-only CELL override does not delete an inherited landscape.
  Result := ACell.ChildBySignature[LAND];
  if not Assigned(Result) then
    for var j := 0 to Pred(ACell.OverrideCount) do begin
      Result := ACell.Overrides[j].ChildBySignature[LAND];
      if Assigned(Result) then Break;
    end;
  if Assigned(Result) then begin
    Result := Result.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
    if Result.IsDeleted then Result := nil;
  end;
end;

function xeAutomationTerrainLandLayers(const AArgs: TJsonObject): TJsonObject;
var
  lFile: IwbFile;
  lWorld, lCell, lLand, lCandidate: IwbMainRecord;
  lGrid, lGridMin, lGridMax: TwbGridCell;
  lGridCells: TDynMainRecords;
  lCellX, lCellY: Integer;
  lFound: Boolean;
  lMinX, lMinY, lMaxX, lMaxY, lCellCount, lMaxCells, lDecodedLimit, lX, lY: Integer;
  lAlphaMode: TxeTerrainAlphaMode;
  lAlphaText, lFileId, lHeightKey: string;
  lIncludeHeight, lIncludeWater, lIncludeGrass, lWinning: Boolean;
  lCells, lMissing: TJsonArray;
  lCellObject, lGrass, lUnits: TJsonObject;

  procedure WriteCell(const ACell, ALand: IwbMainRecord);
  var
    lRow: TJsonObject;
  begin
    lRow := lCells.AddObject;
    lRow.A['grid'].Add(lGrid.x);
    lRow.A['grid'].Add(lGrid.y);
    lRow.O['cell'].S['file'] := ACell._File.FileName;
    lRow.O['cell'].S['formId'] := ACell.LoadOrderFormID.ToString(False);
    if Trim(ACell.EditorID) <> '' then
      lRow.O['cell'].S['editorId'] := ACell.EditorID;
    if lIncludeWater then begin
      lRow.B['landPresent'] := Assigned(ALand);
      xeCellWriteWater(lRow.O['water'], ACell, lWorld, lWinning);
    end;
    if Assigned(ALand) then
      xeTerrainWriteLand(lRow, ALand, lAlphaMode, lDecodedLimit, lIncludeHeight, lGrass);
  end;

begin
  lFileId := xeAutomationRequireStringArg(AArgs, 'file');
  lFile := xeAutomationRequirePluginFile(lFileId);
  lWorld := xeAutomationResolveMainRecordInFile(lFile, xeAutomationRequireStringArg(AArgs, 'formId'));
  if not Assigned(lWorld) then
    raise xeAutomationInvalidRequest('Automation terrain.land_layers formId does not resolve in the addressed file');
  if not SameText(lWorld.Signature, 'WRLD') then
    raise xeAutomationInvalidRequest('Automation terrain.land_layers requires a WRLD record');

  if not xeTerrainIntPair(AArgs, 'gridMin', lMinX, lMinY) then
    raise xeAutomationInvalidRequest('Automation terrain.land_layers gridMin must be [x, y] JSON integer pair');
  if not xeTerrainIntPair(AArgs, 'gridMax', lMaxX, lMaxY) then
    raise xeAutomationInvalidRequest('Automation terrain.land_layers gridMax must be [x, y] JSON integer pair');
  if (lMinX > lMaxX) or (lMinY > lMaxY) then
    raise xeAutomationInvalidRequest('Automation terrain.land_layers gridMin must not exceed gridMax');

  lMaxCells := xeTerrainLandDefaultCells;
  if AArgs.Contains('maxCells') then begin
    if not (AArgs.Types['maxCells'] in [jdtInt, jdtLong]) then
      raise xeAutomationInvalidRequest('Automation terrain.land_layers maxCells must be an integer');
    lMaxCells := Integer(AArgs.L['maxCells']);
  end;
  if (lMaxCells < 1) or (lMaxCells > xeTerrainLandMaxCells) then
    raise xeAutomationInvalidRequest(Format(
      'Automation terrain.land_layers maxCells must be 1..%d', [xeTerrainLandMaxCells]));

  lCellCount := (Int64(lMaxX - lMinX) + 1) * (Int64(lMaxY - lMinY) + 1);
  if lCellCount > lMaxCells then
    raise xeAutomationInvalidRequest(Format(
      'Automation terrain.land_layers requests %d cells, over the maxCells budget of %d; ' +
      'narrow gridMin/gridMax or raise maxCells (cap %d)',
      [lCellCount, lMaxCells, xeTerrainLandMaxCells]));

  lAlphaMode := tamHex;
  lAlphaText := 'hex';
  if AArgs.Contains('alpha') then begin
    lAlphaText := LowerCase(Trim(xeAutomationRequireStringArg(AArgs, 'alpha')));
    if lAlphaText = 'none' then
      lAlphaMode := tamNone
    else if lAlphaText = 'hex' then
      lAlphaMode := tamHex
    else if lAlphaText = 'decoded' then
      lAlphaMode := tamDecoded
    else
      raise xeAutomationInvalidRequest('Automation terrain.land_layers alpha must be "hex", "decoded" or "none"');
  end;

  lDecodedLimit := xeTerrainAlphaDefaultDecodedLimit;
  if AArgs.Contains('alphaLimit') then begin
    if not (AArgs.Types['alphaLimit'] in [jdtInt, jdtLong]) then
      raise xeAutomationInvalidRequest('Automation terrain.land_layers alphaLimit must be an integer');
    lDecodedLimit := Integer(AArgs.L['alphaLimit']);
  end;

  xeTerrainRejectUnknownArgs(AArgs, ['file', 'formId', 'gridMin', 'gridMax', 'maxCells',
    'alpha', 'alphaLimit', 'includeHeight', 'includeHeights', 'heights', 'includeWater', 'includeGrass', 'winning']);

  lWinning := True;
  if AArgs.Contains('winning') then begin
    if AArgs.Types['winning'] <> jdtBool then
      raise xeAutomationInvalidRequest('Automation terrain.land_layers winning must be a boolean');
    lWinning := AArgs.B['winning'];
  end;
  lIncludeGrass := False;
  if AArgs.Contains('includeGrass') then begin
    if AArgs.Types['includeGrass'] <> jdtBool then
      raise xeAutomationInvalidRequest('Automation terrain.land_layers includeGrass must be a boolean');
    lIncludeGrass := AArgs.B['includeGrass'];
    if lIncludeGrass and not (wbGameMode in [gmTES5, gmSSE, gmFO4]) then
      raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode,
        'Grass metadata is supported for TES5 and Fallout 4');
  end;

  lIncludeWater := False;
  if AArgs.Contains('includeWater') then begin
    if AArgs.Types['includeWater'] <> jdtBool then
      raise xeAutomationInvalidRequest('Automation terrain.land_layers includeWater must be a boolean');
    lIncludeWater := AArgs.B['includeWater'];
  end;
  if lIncludeWater then xeCellRequireWaterSupport;
  if lWinning then begin
    lGridMin.x := lMinX;
    lGridMin.y := lMinY;
    lGridMax.x := lMaxX;
    lGridMax.y := lMaxY;
    xeCellCollectWinningGridRange(lWorld, lGridMin, lGridMax, lGridCells);
  end;

  lIncludeHeight := False;
  // Accept the singular and the two common plural spellings: an ignored switch here silently
  // produced height-less replies for consumers that guessed a different name.
  for lHeightKey in ['includeHeight', 'includeHeights', 'heights'] do
    if AArgs.Contains(lHeightKey) then begin
      if AArgs.Types[lHeightKey] <> jdtBool then
        raise xeAutomationInvalidRequest(Format(
          'Automation terrain.land_layers %s must be a boolean', [lHeightKey]));
      lIncludeHeight := AArgs.B[lHeightKey];
    end;

  Result := TJsonObject.Create;
  try
    Result.O['worldspace'].S['file'] := lFile.FileName;
    Result.O['worldspace'].S['formId'] := lWorld.LoadOrderFormID.ToString(False);
    if Trim(lWorld.EditorID) <> '' then
      Result.O['worldspace'].S['editorId'] := lWorld.EditorID;
    if lIncludeWater and (wbGameMode = gmSF1) then
      xeCellWriteStarfieldWorldWater(Result.O['worldspace'], lWorld, lWinning);
    Result.B['winning'] := lWinning;
    with Result.O['gridRange'] do begin
      A['min'].Add(lMinX);
      A['min'].Add(lMinY);
      A['max'].Add(lMaxX);
      A['max'].Add(lMaxY);
    end;
    Result.O['limits'].I['maxCells'] := lMaxCells;
    Result.O['limits'].I['requestedCells'] := lCellCount;
    Result.S['alphaMode'] := lAlphaText;

    lGrass := nil;
    if lIncludeGrass then begin
      lGrass := Result.O['grass'];
      lUnits := lGrass.O['units'];
      lUnits.S['density'] := 'authored byte';
      lUnits.S['minSlope'] := 'degrees';
      lUnits.S['maxSlope'] := 'degrees';
      lUnits.S['unitsFromWater'] := 'native game units';
      lUnits.S['unitsFromWaterType'] := 'authored enum';
      lUnits.S['positionRange'] := 'native';
      lUnits.S['heightRange'] := 'native';
      lUnits.S['colorRange'] := 'native';
      lUnits.S['wavePeriod'] := 'native';
      lGrass.O['ltex'] := TJsonObject.Create;
      lGrass.O['gras'] := TJsonObject.Create;
    end;
    lCells := Result.A['cells'];
    lMissing := Result.A['missing'];
    for lY := lMinY to lMaxY do
      for lX := lMinX to lMaxX do begin
        lGrid.x := lX;
        lGrid.y := lY;
        lFound := False;
        lCell := nil;
        if lWinning then begin
          // Resolve CELL and LAND independently: a later CELL can carry only
          // metadata while a different plugin supplies the winning landscape.
          for lCandidate in lGridCells do begin
            var lWinner := lCandidate.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
            if lWinner.IsDeleted then Continue;
            if not xeCellGridCoord(lWinner, lCellX, lCellY) and
               not xeCellGridCoord(lCandidate, lCellX, lCellY) then Continue;
            if (lCellX <> lX) or (lCellY <> lY) then Continue;
            lCell := lWinner;
            lLand := xeTerrainWinningLand(lCandidate);
            if not Assigned(lLand) and not lIncludeWater then Continue;
            WriteCell(lCell, lLand);
            lFound := True;
          end;
        end else begin
          // Legacy control: only the physical grid in the addressed WRLD.
          lCell := lWorld.ChildByGridCell[lGrid];
          if Assigned(lCell) then begin
            lLand := lCell.ChildBySignature[LAND];
            if Assigned(lLand) or lIncludeWater then begin
              WriteCell(lCell, lLand);
              lFound := True;
            end;
          end;
        end;
        if not lFound then begin
          lCellObject := lMissing.AddObject;
          lCellObject.A['grid'].Add(lX);
          lCellObject.A['grid'].Add(lY);
          if Assigned(lCell) then lCellObject.S['reason'] := 'land_not_found'
          else lCellObject.S['reason'] := 'cell_not_found';
        end;
      end;
    Result.I['cellCount'] := lCells.Count;
    Result.I['missingCount'] := lMissing.Count;
    Result.B['truncated'] := False;
  except
    Result.Free;
    raise;
  end;
end;

{$I xeAutomationTerrainOwned.inc}
{$I xeAutomationTerrainExport.inc}

procedure xeAutomationRegisterTerrainCommands;
begin
  xeAutomationRegisterCommand('world.export_terrain', xeAutomationWorldExportTerrain);
  xeAutomationRegisterCommand('terrain.land_layers', xeAutomationTerrainLandLayers);
  xeAutomationRegisterCommand('terrain.set_heights', xeTerrainSetHeights);
  xeAutomationRegisterCommand('terrain.paint_layer', xeTerrainPaintLayer);
end;

end.







