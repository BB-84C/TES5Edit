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
  Variants,
  Windows,
  JsonDataObjects,
  wbInterface,
  wbImplementation,
  wbDefinitionsSignatures,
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
  const ASignature: TwbSignature): IwbElement;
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
       (UpperCase(Trim(lHasSignature.Signature)) = UpperCase(Trim(ASignature))) then
      Exit(lChild);
  end;
  try
    Result := lContainer.ElementBySignature[ASignature];
  except
    Result := nil;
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
  Result := xeTerrainChildBySignature(AParent, TwbSignature(ASignature));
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
  // FormID subrecords expose the raw load-order FormID as an integer native value and the
  // linked record through LinksTo; EditValue carries the "[LTEX:...]" decoration, so prefer
  // the plain hex FormID and keep the editor id beside it.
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

procedure xeTerrainWriteLayerHeader(const ATarget: TJsonObject; const AKind: string;
  const ALayerIndex: Integer; const AHeader: IwbElement);
var
  lElement: IwbElement;
begin
  ATarget.I['layerIndex'] := ALayerIndex;
  ATarget.S['kind'] := AKind;
  lElement := xeTerrainChildByPath(AHeader, 'Texture');
  if Assigned(lElement) then
    xeTerrainWriteFormIDRef(ATarget.O['texture'], lElement);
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
        F['opacity'] := xeTerrainElementDouble(lOpacity);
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
      PSingle(@lBytes[i * xeTerrainAlphaEntryBytes + 4])^ := xeTerrainElementDouble(lOpacity);
  end;
  ATarget.I['emitted'] := lCount;
  ATarget.S['layout'] := 'u16 position, 2 unused bytes, f32 opacity (little endian)';
  ATarget.S['hex'] := xeTerrainBytesToHex(lBytes);
end;

procedure xeTerrainWriteHeight(const ATarget: TJsonObject; const AVhgt: IwbElement);
var
  lOffset, lRows, lRowOut: IwbElement;
  lHex: string;
  lRowContainer, lContainer: IwbContainerElementRef;
  lRowArray: TJsonArray;
  lRowNumber, lColumn: Integer;
  lValue: TJsonArray;
begin
  if not Assigned(AVhgt) then
    Exit;
  // Simple-record mode stores VHGT as the raw 4 + 1089 + 3 byte payload.
  if (not Assigned(xeTerrainContainer(AVhgt))) or
     (xeTerrainContainer(AVhgt).ElementCount = 0) then begin
    lHex := xeTerrainElementHex(AVhgt);
    if lHex <> '' then begin
      ATarget.S['layout'] := 'f32 offset, 1089 signed bytes, 3 unused bytes (little endian)';
      ATarget.S['rawHex'] := lHex;
      ATarget.I['byteCount'] := Length(lHex) div 2;
    end;
    Exit;
  end;
  lOffset := xeTerrainChildByPath(AVhgt, 'Offset');
  if Assigned(lOffset) then
    ATarget.F['offset'] := xeTerrainElementDouble(lOffset);
  lRows := xeTerrainChildByPath(AVhgt, 'Height Data');
  if not Assigned(lRows) then
    Exit;
  lContainer := xeTerrainContainer(lRows);
  if (not Assigned(lContainer)) or (lContainer.ElementCount = 0) then begin
    // Simple-record mode stores VHGT as the raw 4 + 1089 + 3 byte payload.
    lHex := xeTerrainElementHex(AVhgt);
    if lHex <> '' then begin
      ATarget.S['layout'] := 'f32 offset, 1089 signed bytes, 3 unused bytes (little endian)';
      ATarget.S['rawHex'] := lHex;
      ATarget.I['byteCount'] := Length(lHex) div 2;
      Exit;
    end;
    Exit;
  end;
  lRowArray := ATarget.A['rows'];
  for lRowNumber := 0 to Pred(lContainer.ElementCount) do begin
    lValue := lRowArray.AddArray;
    lRowOut := lContainer.Elements[lRowNumber];
    lRowContainer := xeTerrainContainer(lRowOut);
    if not Assigned(lRowContainer) then
      Continue;
    for lColumn := 0 to Pred(lRowContainer.ElementCount) do
      lValue.Add(xeTerrainElementInt64(lRowContainer.Elements[lColumn]));
  end;
  ATarget.I['rowCount'] := lRowArray.Count;
  if lRowArray.Count > 0 then
    ATarget.I['columnCount'] := lRowArray.A[0].Count;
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
  const AIncludeHeight: Boolean);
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
      xeTerrainWriteLayerHeader(lLayerObject, lKind, lLayerIndex, lHeaderNode);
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

function xeAutomationTerrainLandLayers(const AArgs: TJsonObject): TJsonObject;
var
  lFile: IwbFile;
  lWorld, lCell, lLand: IwbMainRecord;
  lGrid: TwbGridCell;
  lMinX, lMinY, lMaxX, lMaxY, lCellCount, lMaxCells, lDecodedLimit, lX, lY: Integer;
  lAlphaMode: TxeTerrainAlphaMode;
  lAlphaText, lFileId: string;
  lIncludeHeight: Boolean;
  lCells, lMissing: TJsonArray;
  lCellObject: TJsonObject;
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

  lIncludeHeight := False;
  if AArgs.Contains('includeHeight') then begin
    if AArgs.Types['includeHeight'] <> jdtBool then
      raise xeAutomationInvalidRequest('Automation terrain.land_layers includeHeight must be a boolean');
    lIncludeHeight := AArgs.B['includeHeight'];
  end;

  Result := TJsonObject.Create;
  try
    Result.O['worldspace'].S['file'] := lFile.FileName;
    Result.O['worldspace'].S['formId'] := lWorld.LoadOrderFormID.ToString(False);
    if Trim(lWorld.EditorID) <> '' then
      Result.O['worldspace'].S['editorId'] := lWorld.EditorID;
    with Result.O['gridRange'] do begin
      A['min'].Add(lMinX);
      A['min'].Add(lMinY);
      A['max'].Add(lMaxX);
      A['max'].Add(lMaxY);
    end;
    Result.O['limits'].I['maxCells'] := lMaxCells;
    Result.O['limits'].I['requestedCells'] := lCellCount;
    Result.S['alphaMode'] := lAlphaText;

    lCells := Result.A['cells'];
    lMissing := Result.A['missing'];
    for lY := lMinY to lMaxY do
      for lX := lMinX to lMaxX do begin
        lGrid.x := lX;
        lGrid.y := lY;
        lCell := lWorld.ChildByGridCell[lGrid];
        if not Assigned(lCell) then begin
          lCellObject := lMissing.AddObject;
          lCellObject.A['grid'].Add(lX);
          lCellObject.A['grid'].Add(lY);
          lCellObject.S['reason'] := 'cell_not_found';
          Continue;
        end;
        lLand := lCell.ChildBySignature['LAND'];
        if not Assigned(lLand) then begin
          lCellObject := lMissing.AddObject;
          lCellObject.A['grid'].Add(lX);
          lCellObject.A['grid'].Add(lY);
          lCellObject.S['reason'] := 'land_not_found';
          Continue;
        end;
        lCellObject := lCells.AddObject;
        lCellObject.A['grid'].Add(lX);
        lCellObject.A['grid'].Add(lY);
        lCellObject.O['cell'].S['file'] := lCell._File.FileName;
        lCellObject.O['cell'].S['formId'] := lCell.LoadOrderFormID.ToString(False);
        if Trim(lCell.EditorID) <> '' then
          lCellObject.O['cell'].S['editorId'] := lCell.EditorID;
        xeTerrainWriteLand(lCellObject, lLand, lAlphaMode, lDecodedLimit, lIncludeHeight);
      end;
    Result.I['cellCount'] := lCells.Count;
    Result.I['missingCount'] := lMissing.Count;
    Result.B['truncated'] := False;
  except
    Result.Free;
    raise;
  end;
end;

procedure xeAutomationRegisterTerrainCommands;
begin
  xeAutomationRegisterCommand('terrain.land_layers', xeAutomationTerrainLandLayers);
end;

end.







