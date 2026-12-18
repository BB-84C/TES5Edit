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

uses JsonDataObjects, wbInterface, Windows, Classes, Generics.Collections, System.Hash;

// Both indexed world projections share the same pinned-directory, create-new
// staging and atomic publication boundary. Neither accepts an output filename.
type
  TxeWorldExportKind = (wekPlacements, wekTerrain);
  TxeWorldExportSink = class
  private
    FHandle: THandle;
    FParents: TList<THandle>;
    FStream: THandleStream;
    FPending, FName: string;
    FBuffer: TArray<Byte>;
    FUsed: Integer;
    FBytes: Int64;
    FHash: THashSHA2;
    procedure PinDirectory(const Directory: string);
    procedure Flush;
  public
    constructor Create(const Destination: string; Kind: TxeWorldExportKind = wekPlacements);
    destructor Destroy; override;
    procedure Append(const Data; N: Integer);
    procedure Line(const Value: TJsonObject);
    procedure Publish(const Receipt: TJsonObject);
    property Bytes: Int64 read FBytes;
  end;

procedure xeAutomationRegisterCellCommands;
// Shared native accessors also keep actor.appearance placement units and XESP
// semantics identical to the corresponding cell.references entry.
function xeCellContainer(const AElement: IwbElement): IwbContainerElementRef;
function xeCellChildByPath(const AElement: IwbElement; const APath: string): IwbElement;
function xeCellElementFloat(const AElement: IwbElement): Double;
function xeCellStructChild(const AElement: IwbElement; const AIndex: Integer): IwbElement;
function xeCellResolveFormElement(const AElement: IwbElement): IwbMainRecord;
procedure xeCellWriteVector(const ATarget: TJsonObject; const ARecord: IwbMainRecord; const APrefix: string);
procedure xeCellWriteEnableParent(const AReference: IwbMainRecord; const ATarget: TJsonObject);
function xeCellModelPath(const ABase: IwbMainRecord): string;
function xeCellLogicalModelPath(const AModel: string): string;
function xeCellGridCoord(const ACell: IwbMainRecord; var AX, AY: Integer): Boolean;
procedure xeCellCollectWinningGridRange(const AWorld: IwbMainRecord; const AMin, AMax: TwbGridCell;
  var AList: TDynMainRecords);
procedure xeCellRequireWaterSupport;
procedure xeCellWriteStarfieldWorldWater(const ATarget: TJsonObject; const AWorld: IwbMainRecord;
  const AWinning: Boolean);
procedure xeCellWriteWater(const ATarget: TJsonObject; const ACell, AWorld: IwbMainRecord;
  const AWinning: Boolean);

implementation

uses
  SysUtils,
  StrUtils,
  Generics.Defaults,
  Math,
  Variants,
  wbCommandLine,
  wbLoadOrder,
  xeAutomationHostCli,
  wbImplementation,
  wbDefinitionsCommon,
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
  TxeCellRefList = TList<IwbMainRecord>;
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

function xeCellGridGroupIntersects(const ALabel: Cardinal; const AWidth: Integer;
  const AMin, AMax: TwbGridCell): Boolean;
var
  lX, lY: Integer;
begin
  lX := Integer(SmallInt(Word(ALabel shr 16))) * AWidth;
  lY := Integer(SmallInt(Word(ALabel))) * AWidth;
  Result := (lX <= AMax.x) and (lX + AWidth - 1 >= AMin.x) and
            (lY <= AMax.y) and (lY + AWidth - 1 >= AMin.y);
end;

procedure xeCellCollectGridCells(const AGroup: IwbGroupRecord; const ADepth: Integer;
  const AMin, AMax: TwbGridCell; const APruneGrid: Boolean; var AList: TxeCellList);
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
      // Keep direct WRLD-level CELLs (including FO4's persistent [0,0]) in the
      // original scan order. Exterior blocks/sub-blocks have signed XY labels.
      if APruneGrid then begin
        if (lSubGroup.GroupType = 4) and
           not xeCellGridGroupIntersects(lSubGroup.GroupLabel, 32, AMin, AMax) then
          Continue;
        if (lSubGroup.GroupType = 5) and
           not xeCellGridGroupIntersects(lSubGroup.GroupLabel, 8, AMin, AMax) then
          Continue;
      end;
      // CELL child groups contain placed records, not new exterior CELLs.
      if lSubGroup.GroupType in [6, 8, 9, 10] then
        Continue;
      xeCellCollectGridCells(lSubGroup, ADepth + 1, AMin, AMax, APruneGrid, AList);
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
      // An in-memory XCLC edit need not yet match the saved group label.
      xeCellCollectGridCells(lVersion.ChildGroup, 0, AMin, AMax, not lVersion._File.Modified, lCandidates);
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
  if not (wbGameMode in [gmTES5, gmSSE, gmFO4, gmSF1]) then
    raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode,
      'Water metadata is supported for TES5, Fallout 4 and Starfield');
end;

function xeCellWriteFiniteWaterValue(const ATarget: TJsonObject; const AKey: string;
  const AValue: Double): Boolean;
var
  lText: string;
begin
  Result := False;
  if IsNan(AValue) or IsInfinite(AValue) then
    Exit;
  // The JSON encoder appends .0 to dotless scientific notation. Keep the authored
  // number when it is safely encodable, or use the exact integral value if possible.
  lText := FloatToStrF(AValue, ffGeneral, 15, 0, TFormatSettings.Invariant);
  if (Pos('E', UpperCase(lText)) = 0) or (Pos('.', lText) <> 0) then
    ATarget.F[AKey] := AValue
  else if (Abs(AValue) < 9e18) and (Frac(AValue) = 0) then
    ATarget.L[AKey] := Trunc(AValue)
  else
    Exit;
  Result := True;
end;

function xeCellReadWaterHeight(const AElement: IwbElement; const ATarget: TJsonObject;
  const AValueKey: string; const AExact: Boolean = False): string;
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
  if AExact then begin
    if not xeCellWriteFiniteWaterValue(ATarget, AValueKey, lHeight) then
      Exit;
  end else
    ATarget.F[AValueKey] := xeCellSafeFloat(lHeight);
  Result := 'explicit';
end;

function xeCellWorldAncestor(const ACell: IwbMainRecord): IwbMainRecord;
var
  lAncestor: IwbMainRecord;
begin
  Result := nil;
  for lAncestor in xeAutomationCollectAncestorChain(ACell, 16) do
    if lAncestor.Signature = WRLD then
      Exit(lAncestor);
end;

function xeCellReadCoord(const AValue: IwbElement; const ADescription: string): Integer;
var
  lValue: Variant;
begin
  if not Assigned(AValue) then
    raise xeAutomationInvalidTarget('Missing ' + ADescription);
  lValue := AValue.NativeValue;
  if not VarIsOrdinal(lValue) or (Int64(lValue) < Low(SmallInt)) or
     (Int64(lValue) > High(SmallInt)) then
    raise xeAutomationInvalidTarget('Invalid ' + ADescription);
  Result := Integer(lValue);
end;

function xeCellCanonicalLink(const AElement: IwbElement; out ARecord: IwbMainRecord): string;
var
  lValue: Variant;
  lID: TwbFormID;
begin
  Result := '';
  ARecord := xeCellResolveFormElement(AElement);
  if Assigned(ARecord) then
    Exit(ARecord.LoadOrderFormID.ToString(False));
  if not Assigned(AElement) then
    Exit;
  lValue := AElement.NativeValue;
  if not VarIsOrdinal(lValue) then
    Exit;
  lID := TwbFormID.FromCardinal(Cardinal(lValue));
  if lID.IsNull then
    Exit;
  lID := AElement._File.FileFormIDtoLoadOrderFormID(lID, AElement.MastersUpdated);
  if not lID.IsNull then
    Result := lID.ToString(False);
end;

procedure xeCellWriteStarfieldWorldWater(const ATarget: TJsonObject; const AWorld: IwbMainRecord;
  const AWinning: Boolean);
var
  lWorld, lType: IwbMainRecord;
  lLocations, lHeights: IwbContainerElementRef;
  lRows: TJsonArray;
  lData, lRow: TJsonObject;
  lSeen: TDictionary<Cardinal, Byte>;
  lKey: Cardinal;
  lTypeID: string;
  lValue: Variant;
  lX, lY, lLocationCount, lHeightCount, i: Integer;
begin
  lWorld := AWorld;
  if AWinning then
    lWorld := AWorld.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
  lData := ATarget.O['water'].O['starfield'];
  lData.S['sourceFile'] := lWorld._File.FileName;
  lData.S['unit'] := 'meters';
  lTypeID := xeCellCanonicalLink(lWorld.ElementBySignature[NAM2], lType);
  if lTypeID <> '' then
    lData.S['waterType'] := lTypeID;
  lRows := lData.A['rows'];
  lLocations := xeCellContainer(xeCellChildByPath(lWorld, 'Water Height Data\XCLW'));
  lHeights := xeCellContainer(xeCellChildByPath(lWorld, 'Water Height Data\WHGT'));
  lLocationCount := 0;
  lHeightCount := 0;
  if Assigned(lLocations) then
    lLocationCount := lLocations.ElementCount;
  if Assigned(lHeights) then
    lHeightCount := lHeights.ElementCount;
  if lLocationCount <> lHeightCount then
    raise xeAutomationInvalidTarget('Starfield WRLD XCLW/WHGT count mismatch');
  lSeen := TDictionary<Cardinal, Byte>.Create;
  try
    for i := 0 to Pred(lLocationCount) do begin
      // Use the field names, not the X/Y captions in the rendered element summary.
      lX := xeCellReadCoord(xeCellChildByPath(lLocations.Elements[i], 'Cell X'), 'Starfield XCLW Cell X');
      lY := xeCellReadCoord(xeCellChildByPath(lLocations.Elements[i], 'Cell Y'), 'Starfield XCLW Cell Y');
      lKey := (Cardinal(lX and $FFFF) shl 16) or Cardinal(lY and $FFFF);
      if lSeen.ContainsKey(lKey) then
        raise xeAutomationInvalidTarget('Duplicate Starfield WRLD XCLW coordinate');
      lSeen.Add(lKey, 0);
      lRow := lRows.AddObject;
      lRow.I['ordinal'] := i;
      lRow.A['grid'].Add(lX);
      lRow.A['grid'].Add(lY);
      // The stable leaf-payload API deliberately excludes arrays; WHGT's own declaration
      // is a plain float array (no scaling or presentation units), so use its typed leaf.
      lValue := lHeights.Elements[i].NativeValue;
      if not ((VarType(lValue) and varTypeMask) in [varSingle, varDouble]) or
         (Abs(Double(lValue)) >= MaxSingle) or
         not xeCellWriteFiniteWaterValue(lRow, 'height', Double(lValue)) then
        raise xeAutomationInvalidTarget('Invalid Starfield WRLD WHGT height');
    end;
  finally
    lSeen.Free;
  end;
end;

procedure xeCellWriteWater(const ATarget: TJsonObject; const ACell, AWorld: IwbMainRecord;
  const AWinning: Boolean);
var
  lCell, lWorld: IwbMainRecord;
  lType: IwbElement;
  lTypeID: TwbFormID;
  lHeight, lWorldDefault, lLodHeight: TJsonObject;
  lFlags: Integer;
begin
  lCell := ACell;
  lWorld := AWorld;
  if AWinning then
    lCell := lCell.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
  if not Assigned(lWorld) then begin
    lWorld := xeCellWorldAncestor(lCell);
    if (wbGameMode = gmSF1) and not Assigned(lWorld) then
      lWorld := xeCellWorldAncestor(ACell);
  end;
  if AWinning and Assigned(lWorld) then
    lWorld := lWorld.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];

  lFlags := xeCellElementInt(lCell.ElementBySignature[DATA]);
  ATarget.B['has'] := (lFlags and $02) <> 0;
  ATarget.B['noLodWater'] := (lFlags and $08) <> 0;
  lHeight := ATarget.O['height'];
  lHeight.S['state'] := xeCellReadWaterHeight(lCell.ElementBySignature[XCLW], lHeight, 'value', wbGameMode = gmSF1);
  if wbGameMode = gmSF1 then
    ATarget.S['unit'] := 'meters';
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
  const AList: TxeCellRefList; var AScanned: Integer; var ATruncated: Boolean);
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
    if AList.Count >= AMaxRefs then begin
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

type
  TxeBaseCache = TObjectDictionary<IwbMainRecord, TJsonObject>;

procedure xeCellWritePlacement(const lRefObject: TJsonObject; const ARef, ACell: IwbMainRecord;
  const lWinning, lIncludeLightRadius: Boolean; const ACache: TxeBaseCache = nil);
var
  lBase: IwbMainRecord;
  lBaseObject, lCached: TJsonObject;
  lFormID, lSignature, lBaseFormID, lXlkr: string;
  lScale: Double;
  lXrds, lFadeElement: IwbElement;
  lIsLightBase, lSimple: Boolean;
  lLeaves: TwbPlacementLeaves;
  lPin: IwbContainerElementRef;

  procedure WriteSimpleVector(const Obj: TJsonObject; const First: Integer);
  const Axes: array[0..2] of string = ('x','y','z');
  var Def: IwbStructDef; P: PByte; Value: Variant;
  begin
    // Use the same native float definitions (not an independent conversion
    // or formatter) to preserve xEdit's degree normalization and precision.
    Def := (wbPosRot as IwbStructDef).Members[First div 3] as IwbStructDef;
    for var Axis := 0 to 2 do begin
      P := @lLeaves.Transform[First + Axis];
      Value := Def.Members[Axis].ToNativeValue(P, P + SizeOf(Single), ARef);
      if VarIsNumeric(Value) then Obj.F[Axes[Axis]] := xeCellSafeFloat(Double(Value))
      else Obj.F[Axes[Axis]] := 0.0;
    end;
    Obj.B['present'] := True;
  end;
begin
  lSimple := Assigned(ACache) and not lIncludeLightRadius and wbTryReadPlacementLeaves(ARef, lLeaves);
  if not lSimple and Assigned(ACache) then lPin := ARef as IwbContainerElementRef;
  lFormID := ARef.LoadOrderFormID.ToString(False);
  lSignature := ARef.Signature;
  if lWinning then begin
    lRefObject.S['file'] := ARef.MasterOrSelf._File.FileName;
    lRefObject.S['sourceFile'] := ARef._File.FileName;
  end else
    lRefObject.S['file'] := ARef._File.FileName;
  lRefObject.S['formId'] := lFormID;
  lRefObject.S['signature'] := lSignature;
  if lSimple then lBase := lLeaves.Base
  else begin
    if Trim(ARef.EditorID) <> '' then
      lRefObject.S['editorId'] := ARef.EditorID;
    lBase := ARef.BaseRecord;
  end;
  lBaseObject := lRefObject.O['base'];
  if Assigned(lBase) then begin
    if Assigned(ACache) and ACache.TryGetValue(lBase, lCached) then
      lBaseObject.Assign(lCached)
    else begin
      lBaseFormID := lBase.LoadOrderFormID.ToString(False);
      lBaseObject.S['file'] := lBase._File.FileName;
      lBaseObject.S['formId'] := lBaseFormID;
      lBaseObject.S['signature'] := lBase.Signature;
      if Trim(lBase.EditorID) <> '' then
        lBaseObject.S['editorId'] := lBase.EditorID;
      lBaseObject.S['model'] := xeCellModelPath(lBase);
      if lBaseObject.S['model'] <> '' then
        lBaseObject.S['modelLogical'] := xeCellLogicalModelPath(lBaseObject.S['model']);
      if Assigned(ACache) then ACache.Add(lBase, lBaseObject.Clone as TJsonObject);
    end;
  end else begin
    // Unresolved base: report the raw link so callers can still see it in the cell.
    try
      lBaseFormID := ARef.BaseRecordID.ToString(False);
    except
      lBaseFormID := '';
    end;
    if lBaseFormID <> '' then
      lBaseObject.S['formId'] := lBaseFormID;
    lBaseObject.S['model'] := '';
  end;
  if lBaseObject.S['model'] = '' then
    lBaseObject.S['modelLogical'] := '';

  if lSimple then begin
    WriteSimpleVector(lRefObject.O['position'], 0);
    WriteSimpleVector(lRefObject.O['rotation'], 3);
    lScale := lLeaves.Scale;
  end else begin
    xeCellWriteVector(lRefObject.O['position'], ARef, 'Position');
    xeCellWriteVector(lRefObject.O['rotation'], ARef, 'Rotation');
    lScale := 1.0;
    if Assigned(xeCellChildByPath(ARef, 'XSCL')) then
      lScale := xeCellElementFloat(xeCellChildByPath(ARef, 'XSCL'));
  end;
  lRefObject.O['rotation'].S['unit'] := 'degrees';
  lRefObject.F['scale'] := xeCellSafeFloat(lScale);

  if lIncludeLightRadius then begin
    lXrds := xeCellChildByPath(ARef, 'XRDS');
    lIsLightBase := Assigned(lBase) and (lBase.Signature = 'LIGH');
    // Any reference that carries a light radius or Starfield light structs is reported, not just
    // LIGH bases: Starfield attaches XLIG/XALD to the reference and keeps the LIGH base as a
    // prototype, so gating on the base signature would hide exactly the values the renderer needs.
    if lIsLightBase or Assigned(lXrds) or Assigned(xeCellChildByPath(ARef, 'XLIG'))
       or Assigned(xeCellChildByPath(ARef, 'XALD')) then begin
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
        xeCellWriteStarfieldLight(ARef, lBase, lRefObject);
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

  lRefObject.B['initiallyDisabled'] := ARef.IsInitiallyDisabled;
  lRefObject.B['deleted'] := ARef.IsDeleted;
  if lWinning then begin
    lRefObject.L['flags'] := ARef.Flags._Flags;
    if not lSimple then xeCellWriteEnableParent(ARef, lRefObject);
  end;

  if not lSimple then begin
    lXlkr := xeCellSafePathValue(ARef, 'XLKR');
    if lXlkr <> '' then lRefObject.S['xlkr'] := lXlkr;
  end;

  if Assigned(ACell) then begin
    lRefObject.O['cell'].S['file'] := ACell._File.FileName;
    lRefObject.O['cell'].S['formId'] := ACell.LoadOrderFormID.ToString(False);
  end;
end;

function xeAutomationCellReferences(const AArgs: TJsonObject): TJsonObject;
var
  lFile: IwbFile;
  lRecord, lCell, lOrigin, lCellVersion, lWaterWorld: IwbMainRecord;
  lSeen: TDictionary<Cardinal, Byte>;
  lGrid: TwbGridCell;
  lGridPair: TJsonArray;
  lRefs: TxeCellRefList;
  lCells: TxeCellList;
  lPerCellCounts: array of Integer;
  lRefCellIndex: array of Integer;
  lCellIndex, lCellStart, lVersionIndex: Integer;
  lRefsArray: TJsonArray;
  lCellObject: TJsonObject;
  lCellsArray: TJsonArray;
  lOffset, lLimit, lMaxRefs, lScanned, i, lTotal, lLast: Integer;
  lTruncated, lWinning: Boolean;
  lCellName: string;
  lIncludeLightRadius, lIncludeWater: Boolean;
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
      xeCellCollectGridCells(lRecord.ChildGroup, 0, lGrid, lGrid, False, lCells);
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
    if not (AArgs.Types['offset'] in [jdtInt, jdtLong]) or
       (AArgs.L['offset'] < 0) or (AArgs.L['offset'] > High(Integer)) then
      raise xeAutomationInvalidRequest('Automation cell.references offset must be a non-negative 32-bit integer');
    lOffset := Integer(AArgs.L['offset']);
  end;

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

  lRefs := TxeCellRefList.Create;
  try
  SetLength(lPerCellCounts, Length(lCells));
  SetLength(lRefCellIndex, lMaxRefs);
  lScanned := 0;
  lTruncated := False;
  lSeen := nil;
  if lWinning then
    lSeen := TDictionary<Cardinal, Byte>.Create;
  try
    for lCellIndex := 0 to Pred(Length(lCells)) do begin
      lCellStart := lRefs.Count;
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
      lPerCellCounts[lCellIndex] := lRefs.Count - lCellStart;
      for i := lCellStart to Pred(lRefs.Count) do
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
      if wbGameMode = gmSF1 then begin
        if not Assigned(lWaterWorld) then
          lWaterWorld := xeCellWorldAncestor(lCell);
        if Assigned(lWaterWorld) then begin
          Result.O['worldspace'].S['file'] := lWaterWorld._File.FileName;
          Result.O['worldspace'].S['formId'] := lWaterWorld.LoadOrderFormID.ToString(False);
          xeCellWriteStarfieldWorldWater(Result.O['worldspace'], lWaterWorld, lWinning);
        end;
      end;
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
    Result.I['total'] := lRefs.Count;
    Result.I['offset'] := lOffset;
    Result.I['limit'] := lLimit;
    Result.B['collectionTruncated'] := lTruncated;

    lRefsArray := Result.A['references'];
    lTotal := lRefs.Count;
    lLast := lTotal - 1;
    if (lOffset < lTotal) and (lLimit < lTotal - lOffset) then
      lLast := lOffset + lLimit - 1;
    for i := lOffset to lLast do begin
      xeCellWritePlacement(lRefsArray.AddObject, lRefs[i], lCells[lRefCellIndex[i]], lWinning, lIncludeLightRadius);
    end;

    Result.I['returned'] := lRefsArray.Count;
    Result.B['truncated'] := (lOffset + lRefsArray.Count) < lTotal;
    Result.B['hasMore'] := (Int64(lOffset) + lRefsArray.Count) < lTotal;
  except
    Result.Free;
    raise;
  end;
  finally
    lRefs.Free;
  end;
end;

type
  TxeLargePlacement = reference to procedure(const Row: TJsonObject; const Winner: IwbMainRecord);

function xeCellLargeReferences(const AArgs: TJsonObject; const Visit: TxeLargePlacement): TJsonObject;
var
  lFile: IwbFile;
  lWorld, lMaster: IwbMainRecord;
  lMin, lMax: TwbGridCell;
  lGrid, lRows, lCarriers: TJsonArray;
  lOffset, lLimit, lTotal, i: Integer;
  lIncludeReferences: Boolean;

  function ReadInt(const AName: string; const ADefault, AMin, AMax: Integer): Integer;
  begin
    Result := ADefault;
    if not AArgs.Contains(AName) then
      Exit;
    if not (AArgs.Types[AName] in [jdtInt, jdtLong]) or
       (AArgs.L[AName] < AMin) or (AArgs.L[AName] > AMax) then
      raise xeAutomationInvalidRequest(Format('world.large_references %s must be %d..%d',
        [AName, AMin, AMax]));
    Result := Integer(AArgs.L[AName]);
  end;

  function Axis(const AIndex: Integer): Integer;
  begin
    if not (lGrid.Types[AIndex] in [jdtInt, jdtLong]) or
       (lGrid.L[AIndex] < Low(SmallInt)) or (lGrid.L[AIndex] > High(SmallInt)) then
      raise xeAutomationInvalidRequest('world.large_references grid coordinates must be signed 16-bit integers');
    Result := Integer(lGrid.L[AIndex]);
  end;

  procedure WriteLocator(const ATarget: TJsonObject; const ARecord: IwbMainRecord);
  begin
    ATarget.S['file'] := ARecord._File.FileName;
    ATarget.S['formId'] := ARecord.LoadOrderFormID.ToString(False);
  end;

  procedure AppendCarrier(const ACarrier: IwbMainRecord);
  var
    lBuckets, lRefs: IwbContainerElementRef;
    lBucket, lEntry: IwbElement;
    lRef, lRefWinner: IwbMainRecord;
    lCarrierInfo, lRow, lRefInfo: TJsonObject;
    lID: string;
    j, k, lX, lY, lFromX, lFromY, lBefore: Integer;
  begin
    if ACarrier.IsDeleted then
      Exit;
    lBuckets := xeCellContainer(xeCellChildByPath(ACarrier, 'Large References'));
    if not Assigned(lBuckets) or (lBuckets.ElementCount = 0) then
      Exit;
    lCarrierInfo := lCarriers.AddObject;
    WriteLocator(lCarrierInfo, ACarrier);
    lCarrierInfo.B['esm'] := ACarrier._File.IsESM;
    lCarrierInfo.I['bucketCount'] := lBuckets.ElementCount;
    lBefore := lTotal;
    for j := 0 to Pred(lBuckets.ElementCount) do begin
      lBucket := lBuckets.Elements[j];
      lX := xeCellReadCoord(xeCellChildByPath(lBucket, 'X'), 'RNAM coverage X');
      lY := xeCellReadCoord(xeCellChildByPath(lBucket, 'Y'), 'RNAM coverage Y');
      if (lX < lMin.x) or (lX > lMax.x) or (lY < lMin.y) or (lY > lMax.y) then
        Continue;
      lRefs := xeCellContainer(xeCellChildByPath(lBucket, 'References'));
      if not Assigned(lRefs) then
        Continue;
      for k := 0 to Pred(lRefs.ElementCount) do begin
        Inc(lTotal);
        if not Assigned(Visit) and ((lTotal <= lOffset) or (lRows.Count >= lLimit)) then
          Continue;
        lRefWinner := nil;
        lEntry := lRefs.Elements[k];
        lFromX := xeCellReadCoord(xeCellChildByPath(lEntry, 'X'), 'RNAM source X');
        lFromY := xeCellReadCoord(xeCellChildByPath(lEntry, 'Y'), 'RNAM source Y');
        lRow := lRows.AddObject;
        lRow.A['coverage'].Add(lX);
        lRow.A['coverage'].Add(lY);
        lRow.A['source'].Add(lFromX);
        lRow.A['source'].Add(lFromY);
        lRow.S['carrierFile'] := ACarrier._File.FileName;
        lID := xeCellCanonicalLink(xeCellChildByPath(lEntry, 'Ref'), lRef);
        lRefInfo := lRow.O['ref'];
        if lID = '' then
          lRefInfo.O['formId'] := nil
        else
          lRefInfo.S['formId'] := lID;
        if Assigned(lRef) and (lRef.Signature = REFR) then begin
          lRef := lRef.MasterOrSelf;
          lRefInfo.S['file'] := lRef._File.FileName;
          lRefWinner := lRef.HighestOverrideOrSelf[High(Integer)];
          WriteLocator(lRow.O['winner'], lRefWinner);
          lRow.O['winner'].B['deleted'] := lRefWinner.IsDeleted;
          lRow.O['winner'].B['initiallyDisabled'] := lRefWinner.IsInitiallyDisabled;
          if lIncludeReferences then begin
            var lCell := xeCellReferenceParent(lRefWinner);
            if Assigned(lCell) then lCell := lCell.MasterOrSelf;
            xeCellWritePlacement(lRow.O['reference'], lRefWinner, lCell, True, False);
          end;
        end else if lIncludeReferences then
          lRow.Values['reference'] := Null;
        if Assigned(Visit) then begin
          Visit(lRow, lRefWinner);
          lRows.Clear;
        end;
      end;
    end;
    lCarrierInfo.I['matchingRows'] := lTotal - lBefore;
  end;

begin
  xeCellRejectUnknownArgs(AArgs, ['file', 'formId', 'grid', 'offset', 'limit', 'includeReferences']);
  lIncludeReferences := False;
  if AArgs.Contains('includeReferences') then begin
    if AArgs.Types['includeReferences'] <> jdtBool then
      raise xeAutomationInvalidRequest('world.large_references includeReferences must be boolean');
    lIncludeReferences := AArgs.B['includeReferences'];
  end;
  if not (wbGameMode in [gmTES5, gmSSE, gmFO4, gmSF1]) then
    raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode,
      'Large references are supported for TES5, Fallout 4 and Starfield');
  lMin.x := Low(SmallInt);
  lMin.y := Low(SmallInt);
  lMax.x := High(SmallInt);
  lMax.y := High(SmallInt);
  if AArgs.Contains('grid') then begin
    if AArgs.Types['grid'] <> jdtArray then
      raise xeAutomationInvalidRequest('world.large_references grid must be [x,y] or [minX,minY,maxX,maxY]');
    lGrid := AArgs.A['grid'];
    if not (lGrid.Count in [2, 4]) then
      raise xeAutomationInvalidRequest('world.large_references grid must be [x,y] or [minX,minY,maxX,maxY]');
    lMin.x := Axis(0);
    lMin.y := Axis(1);
    lMax := lMin;
    if lGrid.Count = 4 then begin
      lMax.x := Axis(2);
      lMax.y := Axis(3);
    end;
    if (lMin.x > lMax.x) or (lMin.y > lMax.y) then
      raise xeAutomationInvalidRequest('world.large_references grid bounds are inverted');
  end;
  lOffset := ReadInt('offset', 0, 0, High(Integer));
  lLimit := ReadInt('limit', 256, 1, 2000);
  lFile := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(AArgs, 'file'));
  lWorld := xeAutomationResolveMainRecordInFile(lFile, xeAutomationRequireStringArg(AArgs, 'formId'));
  if not Assigned(lWorld) or (lWorld.Signature <> WRLD) then
    raise xeAutomationInvalidRequest('world.large_references requires a WRLD locator');
  lMaster := lWorld.MasterOrSelf;
  Result := TJsonObject.Create;
  try
    WriteLocator(Result.O['worldspace'], lMaster);
    lWorld := lMaster.HighestOverrideOrSelf[High(Integer)];
    WriteLocator(Result.O['winner'], lWorld);
    Result.O['winner'].B['deleted'] := lWorld.IsDeleted;
    Result.S['mergePolicy'] := 'authored-rows-by-load-order';
    lCarriers := Result.A['carriers'];
    lRows := Result.A['rows'];
    lTotal := 0;
    AppendCarrier(lMaster);
    // RNAM is authored on physical WRLD copies; a winner without RNAM is not a tombstone
    // for the other carriers. Do not use wbLOD's renderer-specific eligibility filters here.
    for i := 0 to Pred(lMaster.OverrideCount) do
      AppendCarrier(lMaster.Overrides[i]);
    Result.I['offset'] := lOffset;
    Result.I['limit'] := lLimit;
    Result.I['total'] := lTotal;
    Result.I['returned'] := lRows.Count;
    Result.B['hasMore'] := (Int64(lOffset) + lRows.Count) < lTotal;
  except
    Result.Free;
    raise;
  end;
end;

function xeAutomationWorldLargeReferences(const AArgs: TJsonObject): TJsonObject;
begin
  Result := xeCellLargeReferences(AArgs, nil);
end;

{$I xeAutomationWorldExport.inc}

type
  TxeCellCount = record
    Cell: IwbMainRecord;
    ID: Cardinal;
    Interior: Boolean;
    Refr, Achr: Integer;
  end;

// CELL group membership, not XCLC absence, distinguishes actual interiors from
// persistent cells under WRLD. Do not descend into their REFRs while scanning
// for CELLs. Count the very same live, deduplicated rows as cell.references;
// this skips model, transform, texture and lighting reads for the entire file.
function xeAutomationWorldCellSummary(const Args: TJsonObject): TJsonObject;
var
  Plugin: IwbFile;
  Cells: TList<TxeCellCount>;
  Refs: TxeCellRefList;
  Seen: TDictionary<Cardinal, Byte>;
  Filter, Interior, ByCount: Boolean;
  Sort: string;
  Offset, Limit, Last: Integer;
  Items: TJsonArray;

  function PageArg(const Key: string; Default, Min, Max: Integer): Integer;
  begin
    if not Args.Contains(Key) then Exit(Default);
    if not (Args.Types[Key] in [jdtInt, jdtLong]) or (Args.L[Key] < Min) or (Args.L[Key] > Max) then
      raise xeAutomationInvalidRequest(Format('world.cell_summary %s must be %d..%d', [Key, Min, Max]));
    Result := Args.I[Key];
  end;

  procedure AddCell(const Cell: IwbMainRecord; IsInterior: Boolean);
  var Origin, Version: IwbMainRecord; Count: TxeCellCount;
      Scanned: Integer; Truncated: Boolean;
  begin
    Origin := Cell.MasterOrSelf;
    Count.Cell := Origin.HighestOverrideOrSelf[High(Integer)];
    Count.ID := Cell.LoadOrderFormID.ToCardinal;
    Count.Interior := IsInterior;
    Count.Refr := 0;
    Count.Achr := 0;
    Scanned := 0;
    Truncated := False;
    Refs.Clear;
    Seen.Clear;
    for var i := -1 to Pred(Origin.OverrideCount) do begin
      if i < 0 then Version := Origin else Version := Origin.Overrides[i];
      xeCellCollectGroup(Version.ChildGroup, 0, High(Integer), Origin, Seen, Refs, Scanned, Truncated);
    end;
    for var Ref in Refs do
      if Ref.Signature = 'ACHR' then Inc(Count.Achr) else Inc(Count.Refr);
    Cells.Add(Count);
  end;

  procedure Visit(const Group: IwbGroupRecord; IsInterior: Boolean);
  var Child: IwbElement; Nested: IwbGroupRecord; Cell: IwbMainRecord;
  begin
    if not Assigned(Group) then Exit;
    for var i := 0 to Pred(Group.ElementCount) do begin
      Child := Group.Elements[i];
      if Supports(Child, IwbGroupRecord, Nested) then begin
        if Nested.GroupType in [1, 2, 3, 4, 5] then Visit(Nested, IsInterior);
      end else if Supports(Child, IwbMainRecord, Cell) and (Cell.Signature = 'CELL') then
        AddCell(Cell, IsInterior);
    end;
  end;

begin
  for var i := 0 to Pred(Args.Count) do
    if not MatchText(Args.Names[i], ['file', 'interior', 'offset', 'limit', 'sort']) then
      raise xeAutomationInvalidRequest('Unknown world.cell_summary argument: ' + Args.Names[i]);
  Plugin := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(Args, 'file'));
  Filter := Args.Contains('interior');
  if Filter and (Args.Types['interior'] <> jdtBool) then
    raise xeAutomationInvalidRequest('world.cell_summary interior must be boolean');
  Interior := Filter and Args.B['interior'];
  Sort := 'formId';
  if Args.Contains('sort') then Sort := xeAutomationRequireStringArg(Args, 'sort');
  ByCount := SameText(Sort, 'count');
  if not ByCount and not SameText(Sort, 'formId') then
    raise xeAutomationInvalidRequest('world.cell_summary sort must be count or formId');
  Offset := PageArg('offset', 0, 0, High(Integer));
  Limit := PageArg('limit', 2000, 1, 16000);
  Cells := TList<TxeCellCount>.Create;
  Refs := TxeCellRefList.Create;
  Seen := TDictionary<Cardinal, Byte>.Create;
  try
    if not Filter or Interior then Visit(Plugin.GroupBySignature['CELL'], True);
    if not Filter or not Interior then Visit(Plugin.GroupBySignature['WRLD'], False);
    Cells.Sort(TComparer<TxeCellCount>.Construct(
      function(const Left, Right: TxeCellCount): Integer
      begin
        if ByCount then begin
          Result := (Right.Refr + Right.Achr) - (Left.Refr + Left.Achr);
          if Result <> 0 then Exit;
        end;
        if Left.ID < Right.ID then Result := -1
        else if Left.ID > Right.ID then Result := 1
        else Result := 0;
      end));
    Result := TJsonObject.Create;
    try
      Result.S['file'] := Plugin.FileName;
      Result.B['winning'] := True;
      Result.S['sort'] := Sort;
      Result.I['offset'] := Offset;
      Result.I['limit'] := Limit;
      Result.I['total'] := Cells.Count;
      Items := Result.A['cells'];
      Last := Cells.Count;
      if (Offset < Last) and (Limit < Last - Offset) then Last := Offset + Limit;
      for var i := Offset to Pred(Last) do begin
        var Entry := Cells[i];
        var Item := Items.AddObject;
        Item.S['formId'] := IntToHex(Entry.ID, 8);
        Item.S['editorId'] := Entry.Cell.EditorID;
        Item.B['interior'] := Entry.Interior;
        Item.I['refr'] := Entry.Refr;
        Item.I['achr'] := Entry.Achr;
        Item.I['total'] := Entry.Refr + Entry.Achr;
        if Entry.Cell.IsDeleted then Item.B['deleted'] := True;
        if not Entry.Cell._File.Equals(Plugin) then Item.S['sourceFile'] := Entry.Cell._File.FileName;
      end;
      Result.I['returned'] := Items.Count;
      Result.B['truncated'] := Last < Cells.Count;
      if Last < Cells.Count then Result.I['nextOffset'] := Last;
    except
      Result.Free;
      raise;
    end;
  finally
    Seen.Free;
    Refs.Free;
    Cells.Free;
  end;
end;

procedure xeAutomationRegisterCellCommands;
begin
  xeAutomationRegisterCommand('world.export_placements', xeAutomationWorldExportPlacements);
  xeAutomationRegisterCommand('world.cell_summary', xeAutomationWorldCellSummary);
  xeAutomationRegisterCommand('cell.references', xeAutomationCellReferences);
  xeAutomationRegisterCommand('world.large_references', xeAutomationWorldLargeReferences);
end;

end.
