unit xeAutomationCommandsCells;

{ Cell-scoped reference enumeration for the scene renderer and the agent tooling.

  `cell.references` returns every object reference (REFR / ACHR) that belongs to one CELL:
  persistent and temporary child groups as well as interior cells whose children hang directly
  off the cell. It never walks up to the worldspace, so a request always stays inside the cell
  the caller asked for.

  By default, enumerate the master and override child groups, then serialize one winning REFR/ACHR
  per load-order FormID. `file` identifies the origin and `sourceFile` the winning version.
  With `winning:false`, use only the addressed record's physical child groups, as in 0.38.
  Paging is offset/limit over the collected list.

  Read-only: nothing is mutated and no file is saved. }

interface

uses JsonDataObjects, wbInterface;

procedure xeAutomationRegisterCellCommands;
function xeCellModelPath(const ABase: IwbMainRecord): string;
function xeCellLogicalModelPath(const AModel: string): string;
function xeCellGridCoord(const ACell: IwbMainRecord; var AX, AY: Integer): Boolean;
procedure xeCellCollectWinningGridRange(const AWorld: IwbMainRecord; const AMin, AMax: TwbGridCell;
  var AList: TDynMainRecords);
procedure xeCellRequireWaterSupport;
procedure xeCellWriteWater(const ATarget: TJsonObject; const ACell, AWorld: IwbMainRecord;
  const AWinning: Boolean);

implementation

uses
  SysUtils,
  Classes,
  Generics.Collections,
  Math,
  Variants,
  Windows,
  wbImplementation,
  wbDefinitionsSignatures,
  xeAutomationDataLookup,
  xeAutomationErrors,
  xeAutomationObjectModel,
  xeAutomationRegistry,
  xeAutomationTypes;

const
  xeCellRefsDefaultLimit = 500;
  xeCellRefsMaxLimit = 2000;
  xeCellRefsDefaultMaxRefs = 20000;
  xeCellRefsMaxMaxRefs = 100000;
  xeCellRefsMaxGroupDepth = 6;

type
  TxeCellRefList = TDynMainRecords;
  TxeCellList = TDynMainRecords;

// Reject arguments the command does not understand instead of silently ignoring them: a typo in
// a switch name otherwise produces a successful-looking reply with the requested data missing.
procedure xeCellRejectUnknownArgs(const AArgs: TJsonObject; const AAllowed: array of string);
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
          'Automation cell.references does not accept the argument "%s"; allowed: %s',
          [AArgs.Names[i], lNames.CommaText]));
  finally
    lNames.Free;
  end;
end;

function xeCellContainer(const AElement: IwbElement): IwbContainerElementRef;
begin
  Result := nil;
  if not Assigned(AElement) then
    Exit;
  if not Supports(AElement, IwbContainerElementRef, Result) then
    Result := nil;
end;

function xeCellChildByPath(const AElement: IwbElement; const APath: string): IwbElement;
var
  lContainer: IwbContainerElementRef;
begin
  Result := nil;
  lContainer := xeCellContainer(AElement);
  if not Assigned(lContainer) then
    Exit;
  try
    Result := lContainer.ElementByPath[APath];
  except
    Result := nil;
  end;
end;

// JsonDataObjects serialises a Double through FloatToStr, which emits exponent notation for
// denormal magnitudes (a TES5 REFR can carry a 4e-6 residue on an axis). Sub-metre-milli noise is
// meaningless for a scene transform, so clamp it to zero and round the rest; that keeps every
// emitted number in plain decimal form and therefore valid JSON for the clients.
function xeCellSafeFloat(const AValue: Double): Double;
begin
  if IsNan(AValue) or IsInfinite(AValue) then
    Exit(0);
  if Abs(AValue) < 1e-3 then
    Exit(0);
  if Abs(AValue) > 1e15 then
    Exit(AValue);
  Result := RoundTo(AValue, -6);
end;

function xeCellElementFloat(const AElement: IwbElement): Double;
var
  lValue: Variant;
begin
  Result := 0;
  if not Assigned(AElement) then
    Exit;
  try
    lValue := AElement.NativeValue;
  except
    Exit;
  end;
  case VarType(lValue) and varTypeMask of
    varSingle, varDouble:
      Result := Double(lValue);
    varSmallint, varInteger, varLongWord, varInt64, varShortInt, varByte, varWord, varUInt64:
      Result := Int64(lValue);
  end;
end;

function xeCellSafePathValue(const AElement: IwbElement; const APath: string): string;
var
  lChild: IwbElement;
begin
  Result := '';
  lChild := xeCellChildByPath(AElement, APath);
  if not Assigned(lChild) then
    Exit;
  try
    Result := Trim(lChild.EditValue);
  except
    Result := '';
  end;
end;

// Try the engine's Model sub-struct first, then the bare MODL subrecord (older records), so the
// model path resolves for TES5, FO4 and Starfield without the caller guessing the layout.
// MODL is stored relative to Data and with whatever casing the author used, while consumers
// (scene renderer, asset resolver) need the logical VFS path: "meshes/..." lower-cased and with
// forward slashes. Emit both so nobody has to re-derive it.
function xeCellLogicalModelPath(const AModel: string): string;
var
  i: Integer;
  lChar: Char;
begin
  Result := '';
  if Trim(AModel) = '' then
    Exit;
  Result := 'meshes/' + LowerCase(Trim(AModel));
  for i := 1 to Length(Result) do begin
    lChar := Result[i];
    if lChar = '\' then
      Result[i] := '/';
  end;
end;

function xeCellModelPath(const ABase: IwbMainRecord): string;
begin
  Result := '';
  if not Assigned(ABase) then
    Exit;
  Result := xeCellSafePathValue(ABase, 'Model\MODL');
  if Result = '' then
    Result := xeCellSafePathValue(ABase, 'MODL');
  if Result = '' then
    Result := xeCellSafePathValue(ABase, 'Model\MOD2');
end;

function xeCellStructChildByName(const AElement: IwbElement; const AName: string): IwbElement;
var
  lContainer: IwbContainer;
  i: Integer;
begin
  Result := nil;
  if not Assigned(AElement) then
    Exit;
  if not Supports(AElement, IwbContainer, lContainer) then
    Exit;
  for i := 0 to Pred(lContainer.ElementCount) do
    if Assigned(lContainer.Elements[i]) and SameText(lContainer.Elements[i].Name, AName) then
      Exit(lContainer.Elements[i]);
end;

function xeCellStructChild(const AElement: IwbElement; const AIndex: Integer): IwbElement;
var
  lContainer: IwbContainer;
begin
  Result := nil;
  if not Assigned(AElement) then
    Exit;
  if not Supports(AElement, IwbContainer, lContainer) then
    Exit;
  if (AIndex < 0) or (AIndex >= lContainer.ElementCount) then
    Exit;
  Result := lContainer.Elements[AIndex];
end;

function xeCellStructFloat(const AElement: IwbElement; const AIndex: Integer): Double;
var
  lChild: IwbElement;
begin
  Result := 0.0;
  lChild := xeCellStructChild(AElement, AIndex);
  if Assigned(lChild) then
    Result := xeCellSafeFloat(xeCellElementFloat(lChild));
end;

function xeCellRound6(const AValue: Double): Double;
begin
  // JsonDataObjects writes invalid JSON for exponent-notation floats, so every float this command
  // emits is rounded to a fixed number of decimals before it reaches the encoder.
  Result := Round(AValue * 1000000) / 1000000;
end;

function xeCellLightKey(const AName: string; const ALightMode: Boolean): string;
begin
  // Normalised names shared by the cell lighting block (CELL\XCLL and LGTM\DATA) and the LIGH base
  // data block. Anything not listed is skipped rather than dumped raw: the point of this command is a
  // ready-to-consume light list, not another element tree.
  Result := '';
  if SameText(AName, 'Ambient Color') then Result := 'ambient'
  else if SameText(AName, 'Directional Color') then Result := 'directionalColor'
  else if SameText(AName, 'Fog Color Near') then Result := 'fogColorNear'
  else if SameText(AName, 'Fog Color Far') then Result := 'fogColorFar'
  else if SameText(AName, 'Fog Near') then Result := 'fogNear'
  else if SameText(AName, 'Fog Far') then Result := 'fogFar'
  else if SameText(AName, 'Fog Max') then Result := 'fogMax'
  else if SameText(AName, 'Fog Power') then Result := 'fogPower'
  else if SameText(AName, 'Fog Clip Distance') then Result := 'fogClipDistance'
  else if SameText(AName, 'Fog Clip Dist') then Result := 'fogClipDistance'
  else if SameText(AName, 'Directional Rotation XY') then Result := 'directionalRotationXY'
  else if SameText(AName, 'Directional Rotation Z') then Result := 'directionalRotationZ'
  else if SameText(AName, 'Directional Fade') then Result := 'directionalFade'
  else if SameText(AName, 'Light Fade Begin') then Result := 'lightFadeBegin'
  else if SameText(AName, 'Light Fade End') then Result := 'lightFadeEnd'
  else if SameText(AName, 'Specular') then Result := 'specular'
  else if SameText(AName, 'Fresnel Power') then Result := 'fresnelPower'
  // FO4 adds a height-fog family on top of the TES5 block; they are separate records fields, not
  // derived values, so a FO4 interior needs them to reproduce the cell's atmosphere.
  else if SameText(AName, 'Near Height Mid') then Result := 'nearHeightMid'
  else if SameText(AName, 'Near Height Range') then Result := 'nearHeightRange'
  else if SameText(AName, 'Far Height Mid') then Result := 'farHeightMid'
  else if SameText(AName, 'Far Height Range') then Result := 'farHeightRange'
  else if SameText(AName, 'Fog Color High Near') then Result := 'fogColorHighNear'
  else if SameText(AName, 'Fog Color High Far') then Result := 'fogColorHighFar'
  else if SameText(AName, 'High Density Scale') then Result := 'highDensityScale'
  else if SameText(AName, 'Fog Near Scale') then Result := 'fogNearScale'
  else if SameText(AName, 'Fog Far Scale') then Result := 'fogFarScale'
  else if SameText(AName, 'Fog High Near Scale') then Result := 'fogHighNearScale'
  else if SameText(AName, 'Fog High Far Scale') then Result := 'fogHighFarScale'
  else if SameText(AName, 'Start') then Result := 'lightFadeBegin'
  else if SameText(AName, 'End') then Result := 'lightFadeEnd'
  else if ALightMode and SameText(AName, 'Time') then Result := 'fadeTime'
  else if ALightMode and SameText(AName, 'Radius') then Result := 'radius'
  else if ALightMode and SameText(AName, 'Color') then Result := 'color'
  else if ALightMode and SameText(AName, 'Flags') then Result := 'flags'
  else if ALightMode and SameText(AName, 'Falloff Exponent') then Result := 'falloffExponent'
  else if ALightMode and SameText(AName, 'Inverse Square Falloff') then Result := 'falloffExponent'
  else if ALightMode and SameText(AName, 'FOV') then Result := 'fov'
  else if ALightMode and SameText(AName, 'Size') then Result := 'fov'
  else if ALightMode and SameText(AName, 'Near Clip') then Result := 'nearClip'
  else if ALightMode and SameText(AName, 'Flicker Effect') then Result := 'flicker'
  else if ALightMode and SameText(AName, 'Period') then Result := 'period'
  else if ALightMode and SameText(AName, 'Intensity Amplitude') then Result := 'intensityAmplitude'
  else if ALightMode and SameText(AName, 'Movement Amplitude') then Result := 'movementAmplitude'
  else if ALightMode and SameText(AName, 'Value') then Result := 'value'
  else if ALightMode and SameText(AName, 'Weight') then Result := 'weight'
  // FO4 keeps a few scalar shader inputs that TES5 does not have; carry them so a FO4 light list is
  // complete without a second read.
  else if ALightMode and SameText(AName, 'Constant') then Result := 'constant'
  else if ALightMode and SameText(AName, 'Scalar') then Result := 'scalar'
  else if ALightMode and SameText(AName, 'Exponent') then Result := 'exponent'
  else if ALightMode and SameText(AName, 'God Rays - Near Clip') then Result := 'godRaysNearClip'
  else if ALightMode and SameText(AName, 'Fade value') then Result := 'fadeValue'
  else if ALightMode and SameText(AName, 'Fade Value') then Result := 'fadeValue'
  else if ALightMode and SameText(AName, 'Intensity') then Result := 'fadeValue';
end;

function xeCellColorBound(const AElement: IwbElement): Boolean;
begin
  Result := Assigned(xeCellStructChildByName(AElement, 'Red')) and
            Assigned(xeCellStructChildByName(AElement, 'Green')) and
            Assigned(xeCellStructChildByName(AElement, 'Blue'));
end;

procedure xeCellWriteColor(const ATarget: TJsonObject; const AName: string; const AElement: IwbElement);
var
  lColor: TJsonArray;
  lRed, lGreen, lBlue: IwbElement;
begin
  lRed := xeCellStructChildByName(AElement, 'Red');
  lGreen := xeCellStructChildByName(AElement, 'Green');
  lBlue := xeCellStructChildByName(AElement, 'Blue');
  if not (Assigned(lRed) and Assigned(lGreen) and Assigned(lBlue)) then
    Exit;
  lColor := ATarget.A[AName];
  lColor.Add(xeCellRound6(xeCellElementFloat(lRed) / 255));
  lColor.Add(xeCellRound6(xeCellElementFloat(lGreen) / 255));
  lColor.Add(xeCellRound6(xeCellElementFloat(lBlue) / 255));
end;

procedure xeCellWriteLightStruct(const AStruct: IwbElement; const ATarget: TJsonObject;
  const ALightMode: Boolean);
var
  lContainer: IwbContainer;
  lChild, lNested: IwbElement;
  lNestedContainer: IwbContainer;
  lKey, lName: string;
  i: Integer;
  lNestedTarget: TJsonObject;
  lIsColor, lIsInt: Boolean;
begin
  if not Assigned(AStruct) then
    Exit;
  if not Supports(AStruct, IwbContainer, lContainer) then
    Exit;
  for i := 0 to Pred(lContainer.ElementCount) do begin
    lChild := lContainer.Elements[i];
    if not Assigned(lChild) then
      Continue;
    lName := lChild.Name;
    lKey := xeCellLightKey(lName, ALightMode);
    if lKey = '' then
      Continue;
    lIsColor := xeCellColorBound(lChild);
    lIsInt := SameText(lName, 'Flags') or SameText(lName, 'Directional Rotation XY') or
              SameText(lName, 'Directional Rotation Z') or SameText(lName, 'Inherits');
    if lIsColor then
      xeCellWriteColor(ATarget, lKey, lChild)
    else if lIsInt then begin
      // Flags/rotation words are integers, and a flags field also exposes its set names as children;
      // treat it as a value before the container branch so it is not flattened into an empty object.
      ATarget.I[lKey] := Trunc(xeCellElementFloat(lChild));
      if SameText(lName, 'Flags') then
        // Keep xEdit's own rendering beside the raw bitfield: callers that re-derived a bit index get
        // a visibly different number, while the raw value is what the record actually stores.
        ATarget.S[lKey + 'Binary'] := lChild.EditValue;
    end
    else if Supports(lChild, IwbContainer, lNestedContainer) and (lNestedContainer.ElementCount > 0) then begin
      lNestedTarget := ATarget.O[lKey];
      for var j := 0 to Pred(lNestedContainer.ElementCount) do begin
        lNested := lNestedContainer.Elements[j];
        if not Assigned(lNested) then
          Continue;
        if xeCellColorBound(lNested) then
          Continue;
        if xeCellLightKey(lNested.Name, ALightMode) <> '' then
          lNestedTarget.F[xeCellLightKey(lNested.Name, ALightMode)] :=
            xeCellRound6(xeCellElementFloat(lNested));
      end;
    end else
      ATarget.F[lKey] := xeCellRound6(xeCellElementFloat(lChild));
  end;
end;

function xeCellRecordChildByLeafName(const ARecord: IwbMainRecord; const AName: string): IwbElement;
var
  lContainer: IwbContainer;
  i: Integer;
begin
  Result := nil;
  if not Assigned(ARecord) then
    Exit;
  if not Supports(ARecord, IwbContainer, lContainer) then
    Exit;
  for i := 0 to Pred(lContainer.ElementCount) do
    // Record-level children are labelled "<SIGNATURE> - <name>" ("FNAM - Fade value"), so match on the
    // contained text rather than the whole label.
    if Assigned(lContainer.Elements[i]) and
       (Pos(UpperCase(AName), UpperCase(lContainer.Elements[i].Name)) > 0) then
      Exit(lContainer.Elements[i]);
end;

function xeCellResolveFormElement(const AElement: IwbElement): IwbMainRecord;
var
  lLinked: IwbElement;
begin
  Result := nil;
  if not Assigned(AElement) then
    Exit;
  lLinked := AElement.LinksTo;
  if Assigned(lLinked) and Supports(lLinked, IwbMainRecord, Result) then
    Exit;
  Result := nil;
end;

// CELL\XCLL carries the cell's own lighting values plus an `Inherits` flag word saying which fields
// still come from the cell's lighting template (LGTM, referenced by LTMP). Report the raw local block,
// the template block and the resolved result, so a renderer does not have to re-implement inheritance.
procedure xeCellWriteCellLighting(const ACell: IwbMainRecord; const ATarget: TJsonObject);
var
  lXcll, lLtmpElement, lTemplate: IwbElement;
  lLgtm: IwbMainRecord;
  lLocalTarget, lTemplateTarget, lEffectiveTarget, lTemplateWrap: TJsonObject;
  lInherits: Cardinal;
  lLocalValues, lTemplateValues: TJsonObject;
  lFieldNames: TArray<string>;
  lKey: string;
  i: Integer;

  function TemplateHas(const AKey: string): Boolean;
  begin
    // Contains() rather than Types[...] <> jdtNull: JsonDataObjects has no jdtNull member here, and a
    // missing key must read as "template has no value for this field".
    Result := Assigned(lTemplateValues) and lTemplateValues.Contains(AKey);
  end;

  procedure ApplyInherit(const ABit: Integer; const AKey: string);
  begin
    if (lInherits and (Cardinal(1) shl ABit)) = 0 then
      Exit;
    if not TemplateHas(AKey) then
      Exit;
    if lTemplateValues.Types[AKey] = jdtArray then begin
      lEffectiveTarget.A[AKey].Clear;
      for var j := 0 to Pred(lTemplateValues.A[AKey].Count) do
        lEffectiveTarget.A[AKey].Add(lTemplateValues.A[AKey].F[j]);
    end else if lTemplateValues.Types[AKey] = jdtInt then
      lEffectiveTarget.I[AKey] := lTemplateValues.I[AKey]
    else
      lEffectiveTarget.F[AKey] := lTemplateValues.F[AKey];
  end;

  procedure CopyValues(const ASource, ADest: TJsonObject);
  var
    lName: string;
    k: Integer;
  begin
    for k := 0 to Pred(ASource.Count) do begin
      lName := ASource.Names[k];
      case ASource.Types[lName] of
        jdtArray: begin
          ADest.A[lName].Clear;
          for var m := 0 to Pred(ASource.A[lName].Count) do
            ADest.A[lName].Add(ASource.A[lName].F[m]);
        end;
        jdtInt: ADest.I[lName] := ASource.I[lName];
        jdtLong: ADest.I[lName] := ASource.I[lName];
        jdtFloat: ADest.F[lName] := ASource.F[lName];
        jdtBool: ADest.B[lName] := ASource.B[lName];
        jdtString: ADest.S[lName] := ASource.S[lName];
      end;
    end;
  end;

begin
  lXcll := xeCellChildByPath(ACell, 'XCLL');
  if not Assigned(lXcll) then
    Exit;
  lLocalTarget := ATarget.O['cellLighting'].O['local'];
  lLocalValues := TJsonObject.Create;
  try
    xeCellWriteLightStruct(lXcll, lLocalValues, False);
    CopyValues(lLocalValues, lLocalTarget);
    lInherits := 0;
    if lLocalValues.Types['inherits'] = jdtInt then
      lInherits := Cardinal(lLocalValues.I['inherits']);

    lTemplateWrap := ATarget.O['cellLighting'].O['template'];
    lLtmpElement := xeCellChildByPath(ACell, 'LTMP');
    lLgtm := xeCellResolveFormElement(lLtmpElement);
    lTemplateValues := nil;
    if Assigned(lLgtm) then begin
      lTemplateWrap.S['file'] := lLgtm._File.FileName;
      lTemplateWrap.S['formId'] := lLgtm.LoadOrderFormID.ToString(False);
      if Trim(lLgtm.EditorID) <> '' then
        lTemplateWrap.S['editorId'] := lLgtm.EditorID;
      lTemplate := xeCellChildByPath(lLgtm, 'DATA');
      if Assigned(lTemplate) then begin
        lTemplateTarget := lTemplateWrap.O['values'];
        lTemplateValues := TJsonObject.Create;
        xeCellWriteLightStruct(lTemplate, lTemplateValues, False);
        CopyValues(lTemplateValues, lTemplateTarget);
      end;
    end;

    lEffectiveTarget := ATarget.O['cellLighting'].O['effective'];
    CopyValues(lLocalValues, lEffectiveTarget);
    // Bits follow the XCLL "Inherits" flags in wbDefinitionsTES5: each set bit means "take this field
    // from the lighting template".
    ApplyInherit(0, 'ambient');
    ApplyInherit(1, 'directionalColor');
    ApplyInherit(2, 'fogColorNear');
    ApplyInherit(2, 'fogColorFar');
    ApplyInherit(3, 'fogNear');
    ApplyInherit(4, 'fogFar');
    ApplyInherit(5, 'directionalRotationXY');
    ApplyInherit(5, 'directionalRotationZ');
    ApplyInherit(6, 'directionalFade');
    ApplyInherit(7, 'fogClipDistance');
    ApplyInherit(8, 'fogPower');
    ApplyInherit(9, 'fogMax');
    ApplyInherit(10, 'lightFadeBegin');
    ApplyInherit(10, 'lightFadeEnd');
    ATarget.O['cellLighting'].I['inheritsMask'] := Integer(lInherits);
    ATarget.O['cellLighting'].B['templateResolved'] := Assigned(lLgtm);
  finally
    lLocalValues.Free;
    lTemplateValues.Free;
  end;
end;

// Starfield keeps the real light parameters on the reference: XLIG (FOV, luminous scale, caps) and
// XALD (area light). The LIGH base record keeps the prototype values in DAT2. Report all of them
// beside the XRDS float so a consumer does not have to walk elements for each light.
procedure xeCellWriteStarfieldLight(const ARefs: IwbMainRecord; const ABase: IwbMainRecord;
  const ATarget: TJsonObject);
var
  lXlig, lXald, lDat2: IwbElement;
  lLight: TJsonObject;
begin
  lXlig := xeCellChildByPath(ARefs, 'XLIG');
  lXald := xeCellChildByPath(ARefs, 'XALD');
  if Assigned(lXlig) then begin
    lLight := ATarget.O['lightData'];
    lLight.F['fovOffAxis'] := xeCellStructFloat(lXlig, 0);
    lLight.F['luminousScale'] := xeCellStructFloat(lXlig, 1);
    lLight.F['endDistanceCap'] := xeCellStructFloat(lXlig, 2);
    lLight.F['nearClip'] := xeCellStructFloat(lXlig, 3);
    lLight.F['innerFov'] := xeCellStructFloat(lXlig, 4);
    lLight.F['shadowOffset'] := xeCellStructFloat(lXlig, 5);
  end;
  if Assigned(lXald) then begin
    lLight := ATarget.O['areaLight'];
    lLight.F['width'] := xeCellStructFloat(lXald, 0);
    lLight.F['height'] := xeCellStructFloat(lXald, 1);
    lLight.F['radius'] := xeCellStructFloat(lXald, 2);
    lLight.B['isDiffuse'] := xeCellStructFloat(lXald, 4) <> 0.0;
  end;
  if Assigned(ABase) and (ABase.Signature = 'LIGH') then begin
    lDat2 := xeCellChildByPath(ABase, 'DAT2');
    if Assigned(lDat2) then begin
      lLight := ATarget.O['baseLight'];
      lLight.F['radius'] := xeCellStructFloat(lDat2, 1);
      lLight.F['falloffExponent'] := xeCellStructFloat(lDat2, 5);
      lLight.F['fov'] := xeCellStructFloat(lDat2, 6);
      lLight.F['nearClip'] := xeCellStructFloat(lDat2, 7);
      lLight.F['luminousPower'] := xeCellStructFloat(lDat2, 12);
      lLight.F['radiusFalloffExponent'] := xeCellStructFloat(lDat2, 16);
    end;
  end;
end;

procedure xeCellWriteVector(const ATarget: TJsonObject; const ARecord: IwbMainRecord;
  const APrefix: string);
var
  lX, lY, lZ: IwbElement;
begin
  lX := xeCellChildByPath(ARecord, 'DATA\' + APrefix + '\X');
  lY := xeCellChildByPath(ARecord, 'DATA\' + APrefix + '\Y');
  lZ := xeCellChildByPath(ARecord, 'DATA\' + APrefix + '\Z');
  ATarget.F['x'] := xeCellSafeFloat(xeCellElementFloat(lX));
  ATarget.F['y'] := xeCellSafeFloat(xeCellElementFloat(lY));
  ATarget.F['z'] := xeCellSafeFloat(xeCellElementFloat(lZ));
  ATarget.B['present'] := Assigned(lX) or Assigned(lY) or Assigned(lZ);
end;

function xeCellElementInt(const AElement: IwbElement): Integer;
begin
  Result := 0;
  if not Assigned(AElement) then
    Exit;
  Result := AElement.NativeValue;
end;

// Exterior CELLs carry their grid coordinate in XCLC. Starfield splits one grid into several CELL
// records (persistent/temporary halves), so a caller that only asks the block tree for "the" cell
// of a grid silently loses the other half.
function xeCellGridCoord(const ACell: IwbMainRecord; var AX, AY: Integer): Boolean;
var
  lXclc, lX, lY: IwbElement;
begin
  Result := False;
  if not Assigned(ACell) then
    Exit;
  lXclc := xeCellChildByPath(ACell, 'XCLC');
  if not Assigned(lXclc) then
    Exit;
  lX := xeCellChildByPath(lXclc, 'X');
  lY := xeCellChildByPath(lXclc, 'Y');
  if (not Assigned(lX)) or (not Assigned(lY)) then
    Exit;
  AX := xeCellElementInt(lX);
  AY := xeCellElementInt(lY);
  Result := True;
end;

procedure xeCellCollectGridCells(const AGroup: IwbGroupRecord; const ADepth: Integer;
  const AMin, AMax: TwbGridCell; var AList: TxeCellList);
var
  i, lX, lY: Integer;
  lElement: IwbElement;
  lSubGroup: IwbGroupRecord;
  lRecord: IwbMainRecord;
begin
  if (not Assigned(AGroup)) or (ADepth > xeCellRefsMaxGroupDepth) then
    Exit;
  for i := 0 to Pred(AGroup.ElementCount) do begin
    lElement := AGroup.Elements[i];
    if not Assigned(lElement) then
      Continue;
    if Supports(lElement, IwbGroupRecord, lSubGroup) then begin
      xeCellCollectGridCells(lSubGroup, ADepth + 1, AMin, AMax, AList);
      Continue;
    end;
    if not Supports(lElement, IwbMainRecord, lRecord) then
      Continue;
    if not SameText(lRecord.Signature, 'CELL') then
      Continue;
    if not xeCellGridCoord(lRecord, lX, lY) then
      Continue;
    if (lX < AMin.x) or (lX > AMax.x) or (lY < AMin.y) or (lY > AMax.y) then
      Continue;
    SetLength(AList, Length(AList) + 1);
    AList[Pred(Length(AList))] := lRecord;
  end;
end;

procedure xeCellCollectWinningGridRange(const AWorld: IwbMainRecord; const AMin, AMax: TwbGridCell;
  var AList: TDynMainRecords);
var
  lWorld, lVersion, lCell: IwbMainRecord;
  lCandidates: TxeCellList;
  lSeen: TDictionary<Cardinal, Byte>;
  i: Integer;
  lID: Cardinal;
begin
  lWorld := AWorld.MasterOrSelf;
  lSeen := TDictionary<Cardinal, Byte>.Create;
  try
    // Use the same scan as legacy mode on each WRLD version. In FO4 the persistent CELL
    // can match [0,0] while sitting directly under the WRLD, outside the exterior block tree.
    for i := -1 to Pred(lWorld.OverrideCount) do begin
      if i < 0 then
        lVersion := lWorld
      else
        lVersion := lWorld.Overrides[i];
      lCandidates := nil;
      xeCellCollectGridCells(lVersion.ChildGroup, 0, AMin, AMax, lCandidates);
      for lCell in lCandidates do begin
        lID := lCell.LoadOrderFormID.ToCardinal;
        if lSeen.ContainsKey(lID) then
          Continue;
        lSeen.Add(lID, 0);
        AList.Add(lCell.MasterOrSelf);
      end;
    end;
  finally
    lSeen.Free;
  end;
end;

procedure xeCellRequireWaterSupport;
begin
  if not (wbGameMode in [gmTES5, gmSSE, gmFO4]) then
    raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode,
      'Water metadata is supported for TES5 and Fallout 4');
end;

function xeCellReadWaterHeight(const AElement: IwbElement; const ATarget: TJsonObject;
  const AValueKey: string): string;
var
  lSnapshot: TwbLeafPayloadSnapshot;
  lReason: string;
  lBits: Cardinal;
  lHeight: Single;
begin
  ATarget.O[AValueKey] := nil;
  Result := 'missing';
  if not Assigned(AElement) then
    Exit;
  if not wbTryCopyStableLeafPayload(AElement, 4, lSnapshot, lReason) or
     (Length(lSnapshot.Payload) <> 4) then
    Exit;
  Move(lSnapshot.Payload[0], lBits, SizeOf(lBits));
  // xEdit displays the extrema as Default/Min. Neither is a renderable Z coordinate.
  if (lBits = $7F7FFFFF) or (lBits = $FF7FFFFF) then
    Exit('sentinel');
  if (lBits and $7F800000) = $7F800000 then
    Exit; // Non-finite payload: no usable height.
  Move(lBits, lHeight, SizeOf(lHeight));
  ATarget.F[AValueKey] := xeCellSafeFloat(lHeight);
  Result := 'explicit';
end;

procedure xeCellWriteWater(const ATarget: TJsonObject; const ACell, AWorld: IwbMainRecord;
  const AWinning: Boolean);
var
  lCell, lWorld, lAncestor: IwbMainRecord;
  lType: IwbElement;
  lTypeID: TwbFormID;
  lHeight, lWorldDefault, lLodHeight: TJsonObject;
  lFlags: Integer;
begin
  lCell := ACell;
  lWorld := AWorld;
  if AWinning then
    lCell := lCell.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
  if not Assigned(lWorld) then
    for lAncestor in xeAutomationCollectAncestorChain(lCell, 16) do
      if lAncestor.Signature = 'WRLD' then begin
        lWorld := lAncestor;
        Break;
      end;
  if AWinning and Assigned(lWorld) then
    lWorld := lWorld.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];

  lFlags := xeCellElementInt(lCell.ElementBySignature[DATA]);
  ATarget.B['has'] := (lFlags and $02) <> 0;
  ATarget.B['noLodWater'] := (lFlags and $08) <> 0;
  lHeight := ATarget.O['height'];
  lHeight.S['state'] := xeCellReadWaterHeight(lCell.ElementBySignature[XCLW], lHeight, 'value');
  lWorldDefault := ATarget.O['worldDefault'];
  lWorldDefault.S['source'] := 'WRLD DNAM';
  lLodHeight := ATarget.O['lodHeight'];
  lLodHeight.S['source'] := 'WRLD NAM4';
  if Assigned(lWorld) then begin
    xeCellReadWaterHeight(xeCellChildByPath(lWorld, 'DNAM\Default Water Height'), lWorldDefault, 'height');
    xeCellReadWaterHeight(xeCellChildByPath(lWorld, 'LOD Data\NAM4'), lLodHeight, 'value');
  end else begin
    lWorldDefault.O['height'] := nil;
    lLodHeight.O['value'] := nil;
  end;
  lType := lCell.ElementBySignature[XCWT];
  if Assigned(lType) then begin
    lTypeID := TwbFormID.FromCardinal(lType.NativeValue);
    if not lTypeID.IsNull then begin
      lTypeID := lCell._File.FileFormIDtoLoadOrderFormID(lTypeID, lType.MastersUpdated);
      if not lTypeID.IsNull then
        ATarget.S['waterType'] := lTypeID.ToString(False);
    end;
  end;
end;

function xeCellReferenceParent(const AReference: IwbMainRecord): IwbMainRecord;
var
  lContainer: IwbContainer;
  lGroup: IwbGroupRecord;
begin
  Result := nil;
  lContainer := AReference.Container;
  while Supports(lContainer, IwbGroupRecord, lGroup) do begin
    if lGroup.GroupType = 6 then begin
      Result := lGroup.ChildrenOf;
      Exit;
    end;
    lContainer := lGroup.Container;
  end;
end;

procedure xeCellCollectGroup(const AGroup: IwbGroupRecord; ADepth: Integer;
  const AMaxRefs: Integer; const ACell: IwbMainRecord; const ASeen: TDictionary<Cardinal, Byte>;
  var AList: TxeCellRefList; var AScanned: Integer; var ATruncated: Boolean);
var
  i: Integer;
  lElement: IwbElement;
  lSubGroup: IwbGroupRecord;
  lRecord, lWinner, lParent: IwbMainRecord;
  lID: Cardinal;
  lSignature: string;
begin
  if ATruncated or (not Assigned(AGroup)) or (ADepth > xeCellRefsMaxGroupDepth) then
    Exit;
  for i := 0 to Pred(AGroup.ElementCount) do begin
    if ATruncated then
      Exit;
    lElement := AGroup.Elements[i];
    if not Assigned(lElement) then
      Continue;
    Inc(AScanned);
    if Supports(lElement, IwbGroupRecord, lSubGroup) then begin
      xeCellCollectGroup(lSubGroup, ADepth + 1, AMaxRefs, ACell, ASeen,
        AList, AScanned, ATruncated);
      Continue;
    end;
    if not Supports(lElement, IwbMainRecord, lRecord) then
      Continue;
    lSignature := UpperCase(Trim(lRecord.Signature));
    if (lSignature <> 'REFR') and (lSignature <> 'ACHR') then
      Continue;
    if Assigned(ASeen) then begin
      lID := lRecord.LoadOrderFormID.ToCardinal;
      if ASeen.ContainsKey(lID) then
        Continue;
      // Use the live override chain (independent of the reverse-reference table). The native
      // accessor also sorts new overrides by load order before choosing a non-partial version.
      lWinner := lRecord.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
      if not lRecord.Equals(lWinner) then begin
        lParent := xeCellReferenceParent(lWinner);
        // A reference reparented by its winner belongs only to the destination cell. For an
        // unresolved parent keep the row (including deletion tombstones) rather than losing it.
        if Assigned(lParent) and (lParent.LoadOrderFormID <> ACell.LoadOrderFormID) then
          Continue;
      end;
      lRecord := lWinner;
      ASeen.Add(lID, 0);
    end;
    if Length(AList) >= AMaxRefs then begin
      ATruncated := True;
      Exit;
    end;
    AList.Add(lRecord);
  end;
end;

procedure xeCellWriteEnableParent(const AReference: IwbMainRecord; const ATarget: TJsonObject);
var
  lXesp, lLink: IwbElement;
  lParent: IwbMainRecord;
  lData: TJsonObject;
  lFlags: Integer;
begin
  lXesp := xeCellChildByPath(AReference, 'XESP');
  if not Assigned(lXesp) then
    Exit;
  lData := ATarget.O['xesp'];
  lLink := xeCellStructChild(lXesp, 0);
  lParent := xeCellResolveFormElement(lLink);
  if Assigned(lParent) then begin
    lData.S['file'] := lParent.MasterOrSelf._File.FileName;
    lData.S['formId'] := lParent.LoadOrderFormID.ToString(False);
  end else if Assigned(lLink) then
    lData.S['reference'] := lLink.EditValue;
  lFlags := Trunc(xeCellStructFloat(lXesp, 1));
  lData.I['flags'] := lFlags;
  lData.B['oppositeOfParent'] := (lFlags and 1) <> 0;
end;

function xeAutomationCellReferences(const AArgs: TJsonObject): TJsonObject;
var
  lFile: IwbFile;
  lRecord, lCell, lBase, lOrigin, lCellVersion, lWaterWorld: IwbMainRecord;
  lSeen: TDictionary<Cardinal, Byte>;
  lGrid: TwbGridCell;
  lGridPair: TJsonArray;
  lRefs: TxeCellRefList;
  lCells: TxeCellList;
  lPerCellCounts: array of Integer;
  lRefCellIndex: array of Integer;
  lCellIndex, lCellStart, lVersionIndex: Integer;
  lRefsArray: TJsonArray;
  lRefObject, lBaseObject, lCellObject: TJsonObject;
  lCellsArray: TJsonArray;
  lOffset, lLimit, lMaxRefs, lScanned, i, lTotal, lLast: Integer;
  lTruncated, lWinning: Boolean;
  lFormID, lSignature, lBaseFormID, lXlkr, lCellName: string;
  lScale: Double;
  lIncludeLightRadius, lIncludeWater: Boolean;
  lXrds, lFadeElement: IwbElement;
  lIsLightBase: Boolean;
begin
  xeCellRejectUnknownArgs(AArgs,
    ['file', 'formId', 'grid', 'offset', 'limit', 'maxRefs', 'includeLightRadius', 'winning', 'includeWater']);

  lIncludeWater := False;
  if AArgs.Contains('includeWater') then begin
    if AArgs.Types['includeWater'] <> jdtBool then
      raise xeAutomationInvalidRequest('Automation cell.references includeWater must be a boolean');
    lIncludeWater := AArgs.B['includeWater'];
    if lIncludeWater then
      xeCellRequireWaterSupport;
  end;

  lWinning := True;
  if AArgs.Contains('winning') then begin
    if AArgs.Types['winning'] <> jdtBool then
      raise xeAutomationInvalidRequest('Automation cell.references winning must be a boolean');
    lWinning := AArgs.B['winning'];
  end;

  // Optional per-reference light radius. XRDS is a float subrecord on the reference itself, so it is
  // only read for references whose base is a LIGH record and only when the caller asks for it; the
  // reply is byte-identical without the flag.
  lIncludeLightRadius := False;
  if AArgs.Contains('includeLightRadius') then begin
    if AArgs.Types['includeLightRadius'] <> jdtBool then
      raise xeAutomationInvalidRequest(
        'Automation cell.references includeLightRadius must be a boolean');
    lIncludeLightRadius := AArgs.B['includeLightRadius'];
  end;

  lFile := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(AArgs, 'file'));
  lRecord := xeAutomationResolveMainRecordInFile(lFile,
    xeAutomationRequireStringArg(AArgs, 'formId'));
  if not Assigned(lRecord) then
    raise xeAutomationInvalidRequest(
      'Automation cell.references formId does not resolve in the addressed file');

  // Two addressing modes: an explicit CELL, or a WRLD plus an exterior grid coordinate.
  if AArgs.Contains('grid') then begin
    if AArgs.Types['grid'] <> jdtArray then
      raise xeAutomationInvalidRequest('Automation cell.references grid must be a [x, y] pair');
    lGridPair := AArgs.A['grid'];
    if (lGridPair.Count <> 2) or (not (lGridPair.Types[0] in [jdtInt, jdtLong])) or
       (not (lGridPair.Types[1] in [jdtInt, jdtLong])) then
      raise xeAutomationInvalidRequest('Automation cell.references grid must be a [x, y] pair');
    if not SameText(lRecord.Signature, 'WRLD') then
      raise xeAutomationInvalidRequest(
        'Automation cell.references needs a WRLD record when grid is given');
    lGrid.x := Integer(lGridPair.L[0]);
    lGrid.y := Integer(lGridPair.L[1]);
    SetLength(lCells, 0);
    if lWinning then
      xeCellCollectWinningGridRange(lRecord, lGrid, lGrid, lCells);
    if Length(lCells) = 0 then
      xeCellCollectGridCells(lRecord.ChildGroup, 0, lGrid, lGrid, lCells);
    if Length(lCells) = 0 then begin
      // Fall back to the block-tree lookup for worldspaces whose cells carry no readable XCLC.
      lCell := lRecord.ChildByGridCell[lGrid];
      if Assigned(lCell) then begin
        SetLength(lCells, 1);
        lCells[0] := lCell;
      end;
    end;
    if Length(lCells) = 0 then
      raise xeAutomationRecordNotFound(lFile.FileName, lRecord.LoadOrderFormID.ToString(False));
    lCell := lCells[0];
  end else begin
    lCell := lRecord;
    if not SameText(lCell.Signature, 'CELL') then
      raise xeAutomationInvalidRequest(
        'Automation cell.references needs a CELL record, or a WRLD record plus grid');
    // The collection loop below walks lCells; the CELL addressing mode contributes exactly this one.
    SetLength(lCells, 1);
    lCells[0] := lCell;
  end;

  lOffset := 0;
  if AArgs.Contains('offset') then begin
    if not (AArgs.Types['offset'] in [jdtInt, jdtLong]) then
      raise xeAutomationInvalidRequest('Automation cell.references offset must be an integer');
    lOffset := Integer(AArgs.L['offset']);
  end;
  if lOffset < 0 then
    raise xeAutomationInvalidRequest('Automation cell.references offset must not be negative');

  lLimit := xeCellRefsDefaultLimit;
  if AArgs.Contains('limit') then begin
    if not (AArgs.Types['limit'] in [jdtInt, jdtLong]) then
      raise xeAutomationInvalidRequest('Automation cell.references limit must be an integer');
    lLimit := Integer(AArgs.L['limit']);
  end;
  if (lLimit < 1) or (lLimit > xeCellRefsMaxLimit) then
    raise xeAutomationInvalidRequest(Format(
      'Automation cell.references limit must be 1..%d', [xeCellRefsMaxLimit]));

  lMaxRefs := xeCellRefsDefaultMaxRefs;
  if AArgs.Contains('maxRefs') then begin
    if not (AArgs.Types['maxRefs'] in [jdtInt, jdtLong]) then
      raise xeAutomationInvalidRequest('Automation cell.references maxRefs must be an integer');
    lMaxRefs := Integer(AArgs.L['maxRefs']);
  end;
  if (lMaxRefs < 1) or (lMaxRefs > xeCellRefsMaxMaxRefs) then
    raise xeAutomationInvalidRequest(Format(
      'Automation cell.references maxRefs must be 1..%d', [xeCellRefsMaxMaxRefs]));

  SetLength(lRefs, 0);
  SetLength(lPerCellCounts, Length(lCells));
  SetLength(lRefCellIndex, lMaxRefs);
  lScanned := 0;
  lTruncated := False;
  lSeen := nil;
  if lWinning then
    lSeen := TDictionary<Cardinal, Byte>.Create;
  try
    for lCellIndex := 0 to Pred(Length(lCells)) do begin
      lCellStart := Length(lRefs);
      if lWinning then begin
        lOrigin := lCells[lCellIndex].MasterOrSelf;
        for lVersionIndex := -1 to Pred(lOrigin.OverrideCount) do begin
          if lVersionIndex < 0 then
            lCellVersion := lOrigin
          else
            lCellVersion := lOrigin.Overrides[lVersionIndex];
          xeCellCollectGroup(lCellVersion.ChildGroup, 0, lMaxRefs, lOrigin, lSeen,
            lRefs, lScanned, lTruncated);
          if lTruncated then
            Break;
        end;
      end else
        xeCellCollectGroup(lCells[lCellIndex].ChildGroup, 0, lMaxRefs, lCells[lCellIndex], nil,
          lRefs, lScanned, lTruncated);
      lPerCellCounts[lCellIndex] := Length(lRefs) - lCellStart;
      for i := lCellStart to Pred(Length(lRefs)) do
        lRefCellIndex[i] := lCellIndex;
      if lTruncated then
        Break;
    end;
  finally
    lSeen.Free;
  end;

  Result := TJsonObject.Create;
  try
    Result.O['cell'].S['file'] := lCell._File.FileName;
    Result.O['cell'].S['formId'] := lCell.LoadOrderFormID.ToString(False);
    Result.O['cell'].S['signature'] := lCell.Signature;
    if Trim(lCell.EditorID) <> '' then
      Result.O['cell'].S['editorId'] := lCell.EditorID;
    // XCLC only exists on exterior cells; interior cells carry an interior DATA block instead.
    Result.O['cell'].B['exterior'] := Assigned(xeCellChildByPath(lCell, 'XCLC'));
    // The player-visible cell name (FULL); synthetic cells such as navmesh generators have none.
    lCellName := xeCellSafePathValue(lCell, 'FULL');
    if lCellName <> '' then
      Result.O['cell'].S['name'] := lCellName;
    if lIncludeWater then begin
      lWaterWorld := nil;
      if AArgs.Contains('grid') then
        lWaterWorld := lRecord;
      xeCellWriteWater(Result.O['cell'].O['water'], lCell, lWaterWorld, lWinning);
    end;
    if AArgs.Contains('grid') then begin
      Result.O['grid'].A['pair'].Add(lGrid.x);
      Result.O['grid'].A['pair'].Add(lGrid.y);
      // Starfield can split one grid across several CELL records; report each contributor so a
      // consumer can tell "the grid has 3449 references" from "one of its cells has 3392".
      if (Length(lCells) > 1) or lIncludeWater then begin
        lCellsArray := Result.O['grid'].A['cells'];
        Result.O['grid'].I['cellCount'] := Length(lCells);
        for lCellIndex := 0 to Pred(Length(lCells)) do begin
          lCellObject := lCellsArray.AddObject;
          lCellObject.S['file'] := lCells[lCellIndex]._File.FileName;
          lCellObject.S['formId'] := lCells[lCellIndex].LoadOrderFormID.ToString(False);
          lCellObject.S['signature'] := lCells[lCellIndex].Signature;
          if Trim(lCells[lCellIndex].EditorID) <> '' then
            lCellObject.S['editorId'] := lCells[lCellIndex].EditorID;
          lCellObject.I['referenceCount'] := lPerCellCounts[lCellIndex];
          if lIncludeWater then
            xeCellWriteWater(lCellObject.O['water'], lCells[lCellIndex], lWaterWorld, lWinning);
        end;
      end;
    end;
    // xEdit exposes angles in degrees (TwbFloatAngle); state the unit explicitly so a consumer
    // never has to guess, and never converts twice.
    Result.S['rotationUnit'] := 'degrees';
    if lIncludeLightRadius and (Length(lCells) > 0) then
      xeCellWriteCellLighting(lCells[0], Result);
    Result.I['scannedElements'] := lScanned;
    Result.I['total'] := Length(lRefs);
    Result.I['offset'] := lOffset;
    Result.I['limit'] := lLimit;
    Result.B['collectionTruncated'] := lTruncated;

    lRefsArray := Result.A['references'];
    lTotal := Length(lRefs);
    lLast := lTotal - 1;
    if lOffset + lLimit - 1 < lLast then
      lLast := lOffset + lLimit - 1;
    for i := lOffset to lLast do begin
      lRefObject := lRefsArray.AddObject;
      lFormID := lRefs[i].LoadOrderFormID.ToString(False);
      lSignature := lRefs[i].Signature;
      if lWinning then begin
        lRefObject.S['file'] := lRefs[i].MasterOrSelf._File.FileName;
        lRefObject.S['sourceFile'] := lRefs[i]._File.FileName;
      end else
        lRefObject.S['file'] := lRefs[i]._File.FileName;
      lRefObject.S['formId'] := lFormID;
      lRefObject.S['signature'] := lSignature;
      if Trim(lRefs[i].EditorID) <> '' then
        lRefObject.S['editorId'] := lRefs[i].EditorID;

      lBase := lRefs[i].BaseRecord;
      lBaseObject := lRefObject.O['base'];
      if Assigned(lBase) then begin
        lBaseFormID := lBase.LoadOrderFormID.ToString(False);
        lBaseObject.S['file'] := lBase._File.FileName;
        lBaseObject.S['formId'] := lBaseFormID;
        lBaseObject.S['signature'] := lBase.Signature;
        if Trim(lBase.EditorID) <> '' then
          lBaseObject.S['editorId'] := lBase.EditorID;
        lBaseObject.S['model'] := xeCellModelPath(lBase);
        if lBaseObject.S['model'] <> '' then
          lBaseObject.S['modelLogical'] := xeCellLogicalModelPath(lBaseObject.S['model']);
      end else begin
        // Unresolved base: report the raw link so callers can still see it in the cell.
        try
          lBaseFormID := lRefs[i].BaseRecordID.ToString(False);
        except
          lBaseFormID := '';
        end;
        if lBaseFormID <> '' then
          lBaseObject.S['formId'] := lBaseFormID;
        lBaseObject.S['model'] := '';
      end;
      if lBaseObject.S['model'] = '' then
        lBaseObject.S['modelLogical'] := '';

      xeCellWriteVector(lRefObject.O['position'], lRefs[i], 'Position');
      xeCellWriteVector(lRefObject.O['rotation'], lRefs[i], 'Rotation');
      lRefObject.O['rotation'].S['unit'] := 'degrees';

      lScale := 1.0;
      if Assigned(xeCellChildByPath(lRefs[i], 'XSCL')) then
        lScale := xeCellElementFloat(xeCellChildByPath(lRefs[i], 'XSCL'));
      lRefObject.F['scale'] := xeCellSafeFloat(lScale);

      if lIncludeLightRadius then begin
        lXrds := xeCellChildByPath(lRefs[i], 'XRDS');
        lIsLightBase := Assigned(lBase) and (lBase.Signature = 'LIGH');
        // Any reference that carries a light radius or Starfield light structs is reported, not just
        // LIGH bases: Starfield attaches XLIG/XALD to the reference and keeps the LIGH base as a
        // prototype, so gating on the base signature would hide exactly the values the renderer needs.
        if lIsLightBase or Assigned(lXrds) or Assigned(xeCellChildByPath(lRefs[i], 'XLIG'))
           or Assigned(xeCellChildByPath(lRefs[i], 'XALD')) then begin
          lRefObject.O['lightRadius'].B['present'] := Assigned(lXrds);
          if Assigned(lXrds) then
            lRefObject.O['lightRadius'].F['value'] := xeCellSafeFloat(xeCellElementFloat(lXrds))
          else
            lRefObject.O['lightRadius'].F['value'] := 0.0;
          if wbGameMode = gmSF1 then begin
            // Starfield's XRDS is a small signed float, not a BU radius: label it so a consumer never
            // feeds it to a distance calculation as metres.
            lRefObject.O['lightRadius'].S['unit'] := 'native';
            lRefObject.O['lightRadius'].S['unitNote'] :=
              'Starfield XRDS radius is a signed native float, not a world-unit radius; use lightData/areaLight/baseLight';
            xeCellWriteStarfieldLight(lRefs[i], lBase, lRefObject);
          end else begin
            lRefObject.O['lightRadius'].S['unit'] := 'native BU';
            // TES5/FO4: the colour, flags and flicker live on the LIGH base record, so report them here
            // instead of making a light list walk each light's children one by one.
            if lIsLightBase then begin
              xeCellWriteLightStruct(xeCellChildByPath(lBase, 'DATA'),
                lRefObject.O['baseLight'], True);
              // FNAM ("Fade value" on FO4, "Fade Value"/"Intensity" on TES5) is a sibling subrecord of
              // DATA and is addressed by its display name, so it is not reached by the struct walk
              // above. Report it as fadeValue beside the DATA time field.
              lFadeElement := xeCellRecordChildByLeafName(lBase, 'FNAM');
              if not Assigned(lFadeElement) then
                lFadeElement := xeCellRecordChildByLeafName(lBase, 'Fade');
              if Assigned(lFadeElement) then
                lRefObject.O['baseLight'].F['fadeValue'] :=
                  xeCellRound6(xeCellElementFloat(lFadeElement));
            end;
          end;
        end;
      end;

      lRefObject.B['initiallyDisabled'] := lRefs[i].IsInitiallyDisabled;
      lRefObject.B['deleted'] := lRefs[i].IsDeleted;
      if lWinning then begin
        lRefObject.L['flags'] := lRefs[i].Flags._Flags;
        xeCellWriteEnableParent(lRefs[i], lRefObject);
      end;

      lXlkr := xeCellSafePathValue(lRefs[i], 'XLKR');
      if lXlkr <> '' then
        lRefObject.S['xlkr'] := lXlkr;

      lRefObject.O['cell'].S['file'] := lCells[lRefCellIndex[i]]._File.FileName;
      lRefObject.O['cell'].S['formId'] :=
        lCells[lRefCellIndex[i]].LoadOrderFormID.ToString(False);
    end;

    Result.I['returned'] := lRefsArray.Count;
    Result.B['truncated'] := (lOffset + lRefsArray.Count) < lTotal;
    Result.B['hasMore'] := (lOffset + lRefsArray.Count) < lTotal;
  except
    Result.Free;
    raise;
  end;
end;

procedure xeAutomationRegisterCellCommands;
begin
  xeAutomationRegisterCommand('cell.references', xeAutomationCellReferences);
end;

end.
