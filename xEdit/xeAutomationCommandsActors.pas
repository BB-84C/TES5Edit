{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeAutomationCommandsActors;

interface

procedure xeAutomationRegisterActorCommands;

implementation

uses
  Classes, SysUtils, StrUtils, Math, Variants, JsonDataObjects,
  wbInterface, xeAutomationCommandsCells, xeAutomationDataLookup,
  xeAutomationErrors, xeAutomationObjectModel, xeAutomationRegistry;

// A preview is a deterministic projection, not a game roll. Keep the actual
// winning records and all leveled choices alongside the selected geometry.
type
  TAppearance = class
  private
    Output, Records: TJsonObject;
    Race, ArmorRace, Traits, Inventory: IwbMainRecord;
    Sex: string;
    OutfitSlots: UInt64;
    VisitedArmor, VisitedLevels, ActiveHeads: TStringList;
    RawBudget: Integer;
    procedure Note(const Msg: string);
    function Remember(const R: IwbMainRecord): IwbMainRecord;
    function Link(const E: IwbElement; const Path: string = ''): IwbMainRecord;
    function LeveledNPC(const R: IwbMainRecord; Depth: Integer): IwbMainRecord;
    function ResolveTemplate(const R: IwbMainRecord; const Category: string; Mask: Integer): IwbMainRecord;
    procedure ReadPlacement(const R: IwbMainRecord);
    procedure ReadColor(const R: IwbMainRecord; const Target: TJsonObject);
    procedure ReadRace(const Target: TJsonObject);
    procedure ReadTree(const E: IwbElement; const Target: TJsonObject; Depth: Integer);
    procedure ReadFeatures;
    procedure Head(const R: IwbMainRecord; const Origin: string; Index: Integer;
      const Dest: TJsonArray; Depth: Integer);
    procedure ReadHeads;
    procedure Addon(const R, Armor: IwbMainRecord; const Kind: string; Index: Integer);
    procedure Gear(const R: IwbMainRecord; const Kind: string; Depth: Integer);
  public
    constructor Create(const Target: TJsonObject);
    destructor Destroy; override;
    procedure Resolve(const R: IwbMainRecord);
  end;

function ID(const R: IwbMainRecord): string;
begin
  if Assigned(R) then Result := R.LoadOrderFormID.ToString(False) else Result := '';
end;

procedure WriteID(const Target: TJsonObject; const Key: string; const R: IwbMainRecord);
begin
  if Assigned(R) then Target.S[Key] := ID(R) else Target.Values[Key] := Null;
end;

function TextAt(const E: IwbElement; const Path: string): string;
var Child: IwbElement;
begin
  Result := '';
  Child := xeCellChildByPath(E, Path);
  if Assigned(Child) then Result := Trim(Child.Value);
end;

function NumberAt(const E: IwbElement; const Path: string; Default: Double = 0): Double;
var Child: IwbElement;
begin
  Child := xeCellChildByPath(E, Path);
  if not Assigned(Child) then Exit(Default);
  Result := xeCellElementFloat(Child);
  if IsNan(Result) or IsInfinite(Result) then Result := Default;
end;

function Bits(const E: IwbElement; const Path: string): UInt64;
var Child: IwbElement; V: Variant;
begin
  Result := 0;
  Child := xeCellChildByPath(E, Path);
  if not Assigned(Child) then Exit;
  V := Child.NativeValue;
  if VarType(V) = varUInt64 then Result := UInt64(V)
  else if VarIsOrdinal(V) then Result := UInt64(Int64(V));
end;

function Rows(const E: IwbElement; const Path: string): IwbContainerElementRef;
begin
  Result := xeCellContainer(xeCellChildByPath(E, Path));
end;

function Asset(const Text, Folder, Extension: string): string;
begin
  Result := LowerCase(StringReplace(Trim(Text), '\', '/', [rfReplaceAll]));
  if Result.StartsWith('data/') then Delete(Result, 1, 5);
  if not Result.EndsWith(Extension) or Result.StartsWith('/') or Result.Contains(':') or
     Result.Contains('//') or ('/' + Result + '/').Contains('/../') or
     ('/' + Result + '/').Contains('/./') or Result.Contains('"') or Result.Contains('#') then
    Exit('');
  for var Ch in Result do if Ord(Ch) < 32 then Exit('');
  if not Result.StartsWith(Folder + '/') then Result := Folder + '/' + Result;
end;

function Mesh(const R: IwbMainRecord; const Path: string): string;
begin
  Result := Asset(TextAt(R, Path), 'meshes', '.nif');
end;

constructor TAppearance.Create(const Target: TJsonObject);
begin
  inherited Create;
  Output := Target;
  Records := Output.O['records'];
  VisitedArmor := TStringList.Create;
  VisitedLevels := TStringList.Create;
  ActiveHeads := TStringList.Create;
  RawBudget := 8192;
end;

destructor TAppearance.Destroy;
begin
  ActiveHeads.Free;
  VisitedLevels.Free;
  VisitedArmor.Free;
  inherited;
end;

procedure TAppearance.Note(const Msg: string);
begin
  if Output.A['warnings'].Count < 64 then Output.A['warnings'].Add(Msg);
end;

function TAppearance.Remember(const R: IwbMainRecord): IwbMainRecord;
var Row: TJsonObject; Key: string;
begin
  if not Assigned(R) then Exit(nil);
  Result := R.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
  Key := ID(Result);
  if not Records.Contains(Key) then begin
    if Records.Count >= 1024 then raise xeAutomationInvalidTarget('Actor graph exceeds 1024 records');
    Row := Records.O[Key];
    Row.S['signature'] := string(Result.Signature);
    Row.S['formId'] := Key;
    Row.S['localId'] := IntToHex(Result.LoadOrderFormID.ObjectID, 8);
    Row.S['file'] := Result.MasterOrSelf._File.FileName;
    Row.S['sourceFile'] := Result._File.FileName;
    Row.S['editorId'] := Result.EditorID;
    Row.B['deleted'] := Result.IsDeleted;
    if Result.IsDeleted then Note('deleted:' + Key);
  end;
end;

function TAppearance.Link(const E: IwbElement; const Path: string): IwbMainRecord;
var L: IwbElement;
begin
  if Path <> '' then L := xeCellChildByPath(E, Path) else L := E;
  Result := Remember(xeCellResolveFormElement(L));
  if Assigned(Result) and Result.IsDeleted then Result := nil;
end;

function TAppearance.LeveledNPC(const R: IwbMainRecord; Depth: Integer): IwbMainRecord;
var Entries: IwbContainerElementRef; Choice: IwbMainRecord; Row: TJsonObject;
begin
  Result := nil;
  if not Assigned(R) then Exit;
  if R.Signature = 'NPC_' then Exit(R);
  if (R.Signature <> 'LVLN') or (Depth >= 16) then begin
    Note('unresolved_template:' + ID(R));
    Exit;
  end;
  Entries := Rows(R, 'Leveled List Entries');
  if not Assigned(Entries) then Exit;
  if Output.A['leveledNpcs'].Count >= 128 then begin
    Note('leveled_npc_expansion_limit:' + ID(R));
    Exit;
  end;
  Row := Output.A['leveledNpcs'].AddObject;
  Row.S['list'] := ID(R);
  for var i := 0 to Pred(Entries.ElementCount) do begin
    Choice := Link(Entries.Elements[i], 'LVLO\NPC');
    if not Assigned(Choice) then Continue;
    Row.A['choices'].Add(ID(Choice));
    if not Assigned(Result) then Result := LeveledNPC(Choice, Depth + 1);
  end;
  WriteID(Row, 'preview', Result);
end;

function TAppearance.ResolveTemplate(const R: IwbMainRecord; const Category: string; Mask: Integer): IwbMainRecord;
var Seen: TStringList; Next: IwbMainRecord; Hop: TJsonObject; Flags: Integer;
begin
  Result := R;
  Seen := TStringList.Create;
  try
    while Assigned(Result) do begin
      if (Seen.Count >= 16) or (Seen.IndexOf(ID(Result)) >= 0) then begin
        Note('template_cycle_or_depth:' + Category + ':' + ID(Result));
        Break;
      end;
      Seen.Add(ID(Result));
      Flags := Integer(Bits(Result, 'ACBS\Template Flags'));
      Hop := Output.O['templates'].A[Category].AddObject;
      Hop.S['npc'] := ID(Result);
      Hop.I['flags'] := Flags;
      if (Flags and Mask) = 0 then Break;
      Next := Link(Result, 'TPTA\' + Category);
      if Assigned(Next) then Hop.S['via'] := 'TPTA\' + Category
      else begin
        Next := Link(Result, 'TPLT');
        Hop.S['via'] := 'TPLT';
      end;
      WriteID(Hop, 'template', Next);
      Next := LeveledNPC(Next, 0);
      if not Assigned(Next) then begin
        Note('template_missing:' + Category + ':' + ID(Result));
        Break;
      end;
      Result := Next;
    end;
  finally
    Seen.Free;
  end;
end;

procedure TAppearance.ReadPlacement(const R: IwbMainRecord);
var P, X: TJsonObject; Parent: IwbMainRecord; Effective: Boolean;
begin
  P := Output.O['placement'];
  P.S['achr'] := ID(R);
  P.F['scale'] := NumberAt(R, 'XSCL', 1);
  P.B['initiallyDisabled'] := R.IsInitiallyDisabled;
  P.B['deleted'] := R.IsDeleted;
  xeCellWriteVector(P.O['position'], R, 'Position');
  xeCellWriteVector(P.O['rotation'], R, 'Rotation');
  P.O['rotation'].S['unit'] := 'degrees';
  xeCellWriteEnableParent(R, P);
  Effective := not R.IsInitiallyDisabled and not R.IsDeleted;
  if P.Contains('xesp') then begin
    X := P.O['xesp'];
    Parent := Remember(xeCellResolveFormElement(xeCellStructChild(xeCellChildByPath(R, 'XESP'), 0)));
    if Assigned(Parent) then begin
      X.B['initiallyDisabled'] := Parent.IsInitiallyDisabled;
      X.B['deleted'] := Parent.IsDeleted;
      Effective := Effective and not Parent.IsDeleted and
        (Parent.IsInitiallyDisabled = X.B['oppositeOfParent']);
    end else begin
      Note('unresolved_enable_parent');
      P.Values['previewEnabled'] := Null;
      Exit;
    end;
  end;
  P.B['previewEnabled'] := Effective;
end;

procedure TAppearance.ReadColor(const R: IwbMainRecord; const Target: TJsonObject);
var Flags: Cardinal; Value: Cardinal; Index: Single; Lut: string;
begin
  Target.S['clfm'] := ID(R);
  Flags := Cardinal(Bits(R, 'FNAM'));
  Target.L['flags'] := Flags;
  if wbGameMode in [gmTES5, gmSSE] then begin
    Target.A['rgb'].Add(Integer(Bits(R, 'CNAM\Red')));
    Target.A['rgb'].Add(Integer(Bits(R, 'CNAM\Green')));
    Target.A['rgb'].Add(Integer(Bits(R, 'CNAM\Blue')));
    Target.I['alpha'] := Integer(Bits(R, 'CNAM\Alpha'));
    Exit;
  end;
  if not Assigned(xeCellChildByPath(R, 'CNAM')) then Exit;
  Value := Cardinal(Bits(R, 'CNAM'));
  Target.S['raw'] := IntToHex(Value, 8);
  if (Flags and 2) = 0 then begin
    for var i := 0 to 2 do Target.A['rgb'].Add(Integer((Value shr (8 * i)) and $FF));
    Target.I['alpha'] := Value shr 24;
  end else begin
    Move(Value, Index, SizeOf(Index));
    if not IsNan(Index) and not IsInfinite(Index) then Target.F['index'] := Index;
    if (Flags and 4) <> 0 then Lut := 'HLTX' else Lut := 'HNAM';
    Target.S['lutField'] := Lut;
    Target.S['lut'] := Asset(TextAt(Race, Lut), 'textures', '.dds');
  end;
end;

procedure TAppearance.ReadRace(const Target: TJsonObject);
var Data, Prefix, Texture, SexKey: string; SkinTexture, Color: IwbMainRecord;
begin
  if wbGameMode = gmSF1 then Data := 'DAT2' else Data := 'DATA';
  for var i := 0 to 1 do begin
    if i = 0 then SexKey := 'Male' else SexKey := 'Female';
    Target.O['raceHeights'].F[SexKey] := NumberAt(Race, Data + '\' + SexKey + ' Height', 1);
    if wbGameMode = gmSF1 then begin
      Prefix := 'Skeleton Data\' + SexKey + ' Data\';
      Target.O['skeletons'].S[SexKey] := Mesh(Race, Prefix + 'ANAM');
      Target.O['rigs'].S[SexKey] := TextAt(Race, Prefix + 'NAM5');
    end else
      Target.O['skeletons'].S[SexKey] := Mesh(Race, 'ANAM - ' + SexKey + ' Skeletal Model');
  end;
  Target.S['skeleton'] := Target.O['skeletons'].S[Sex];
  if Sex = 'Female' then Texture := 'DFTF' else Texture := 'DFTM';
  if wbGameMode in [gmTES5, gmSSE] then Texture := 'Head Data\' + Sex + ' Head Data\' + Texture;
  SkinTexture := Link(Race, Texture);
  if Assigned(SkinTexture) then begin
    Target.S['txst'] := ID(SkinTexture);
    Texture := Asset(TextAt(SkinTexture, 'Textures (RGB/A)\TX00'), 'textures', '.dds');
    if Texture = '' then Texture := Asset(TextAt(SkinTexture, 'MNAM'), 'materials', '.bgsm');
    Target.S['base'] := Texture;
  end;
  Color := Link(Traits, 'HCLF');
  if Assigned(Color) and (Color.Signature = 'CLFM') then ReadColor(Color, Target.O['hair']);
  Color := Link(Traits, 'BCLF');
  if Assigned(Color) and (Color.Signature = 'CLFM') then ReadColor(Color, Target.O['facialHair']);
  if wbGameMode = gmFO4 then begin
    Target.O['hairLuts'].S['HNAM'] := Asset(TextAt(Race, 'HNAM'), 'textures', '.dds');
    Target.O['hairLuts'].S['HLTX'] := Asset(TextAt(Race, 'HLTX'), 'textures', '.dds');
  end;
end;

// Appearance data is authored rather than simulated: project raw numbers and
// strings in order, retaining duplicate field names and index/group boundaries.
procedure TAppearance.ReadTree(const E: IwbElement; const Target: TJsonObject; Depth: Integer);
var C: IwbContainerElementRef; V: Variant; Num: Double;
begin
  if not Assigned(E) then Exit;
  Dec(RawBudget);
  if (RawBudget < 0) or (Depth > 10) then
    raise xeAutomationInvalidTarget('Actor appearance data exceeds supported depth or size');
  Target.S['name'] := E.Name;
  C := xeCellContainer(E);
  if Assigned(C) and (C.ElementCount > 0) then begin
    for var i := 0 to Pred(C.ElementCount) do ReadTree(C.Elements[i], Target.A['items'].AddObject, Depth + 1);
    Exit;
  end;
  V := E.NativeValue;
  if VarIsOrdinal(V) then Target.L['value'] := V
  else if VarIsFloat(V) then begin
    Num := V;
    if not IsNan(Num) and not IsInfinite(Num) then Target.F['value'] := Num;
  end else if VarIsStr(V) then Target.S['value'] := VarToStr(V)
  else Target.S['value'] := E.EditValue;
end;

procedure TAppearance.ReadFeatures;
var Path: string; Layers: IwbContainerElementRef;
  procedure Field(const Key: string);
  var E: IwbElement;
  begin
    E := xeCellChildByPath(Traits, Key);
    if Assigned(E) then ReadTree(E, Output.O['rawAppearance'].O[Key], 0);
  end;
begin
  if wbGameMode = gmSF1 then begin
    Path := 'AVMD Tints';
    Field('STON'); Field('HCOL'); Field('FHCL'); Field('BCOL'); Field('ECOL'); Field('JCOL'); Field('TETC');
    Field('Face Dial Positions'); Field('Morph Groups');
  end else if wbGameMode = gmFO4 then begin
    Path := 'Face Tinting Layers';
    Field('MSDK'); Field('MSDV');
  end else begin
    Path := 'Tint Layers';
    Field('NAM9'); Field('NAMA');
  end;
  Field('MRSV'); Field('Face Morphs'); Field('QNAM');
  Layers := Rows(Traits, Path);
  Output.A['tintLayers'];
  if Assigned(Layers) then
    for var i := 0 to Pred(Layers.ElementCount) do ReadTree(Layers.Elements[i], Output.A['tintLayers'].AddObject, 0);
end;

procedure TAppearance.Head(const R: IwbMainRecord; const Origin: string; Index: Integer;
  const Dest: TJsonArray; Depth: Integer);
var Row: TJsonObject; Extra: IwbContainerElementRef; Morph: IwbMainRecord;
begin
  if not Assigned(R) or (R.Signature <> 'HDPT') then Exit;
  if (Depth >= 12) or (ActiveHeads.IndexOf(ID(R)) >= 0) then begin
    Note('head_part_cycle_or_depth:' + ID(R));
    Exit;
  end;
  Dec(RawBudget);
  if RawBudget < 0 then raise xeAutomationInvalidTarget('Actor head part expansion is too large');
  ActiveHeads.Add(ID(R));
  try
    Row := Dest.AddObject;
    Row.S['source'] := Origin;
    Row.S['hdpt'] := ID(R);
    Row.S['part'] := 'head';
    Row.S['type'] := TextAt(R, 'PNAM');
    Row.S['model'] := Mesh(R, 'Model\MODL');
    Row.I['flags'] := Integer(Bits(R, 'DATA'));
    if Index >= 0 then Row.I['index'] := Index;
    if wbGameMode = gmSF1 then begin
      Morph := Link(R, 'MNAM');
      if Assigned(Morph) then begin
        // The preview uses `morph` for ARMA world morphs. A head's chargen
        // template is HDPT.MNAM, not an ARMA morph to apply.
        Row.S['headMorph'] := ID(Morph);
        Row.S['tcmp'] := TextAt(Morph, 'TCMP');
      end;
    end;
    Extra := Rows(R, 'Extra Parts');
    if Assigned(Extra) then
      for var i := 0 to Pred(Extra.ElementCount) do
        Head(Link(Extra.Elements[i]), ID(R), -1, Row.A['extraParts'], Depth + 1);
  finally
    ActiveHeads.Delete(ActiveHeads.Count - 1);
  end;
end;

procedure TAppearance.ReadHeads;
var Path, Kind: string; Heads: IwbContainerElementRef; All, Selected: TJsonArray;
    ByType: TStringList; At: Integer; Chosen: TJsonObject;
begin
  if wbGameMode = gmSF1 then Path := 'Head Parts and Bone Modifiers\' + Sex + ' Data\Head Parts'
  else if wbGameMode = gmFO4 then Path := Sex + ' Head Parts'
  else Path := 'Head Data\' + Sex + ' Head Data\Head Parts';
  All := Output.A['headParts'];
  Heads := Rows(Race, Path);
  if Assigned(Heads) then
    for var i := 0 to Pred(Heads.ElementCount) do
      Head(Link(Heads.Elements[i], 'HEAD'), 'race', Integer(Bits(Heads.Elements[i], 'INDX')), All, 0);
  Heads := Rows(Traits, 'Head Parts');
  if Assigned(Heads) then
    for var i := 0 to Pred(Heads.ElementCount) do Head(Link(Heads.Elements[i]), 'npc', -1, All, 0);
  if wbGameMode <> gmSF1 then Exit;
  // Match the preview's neutral race head, retaining NPC hair/brows. This does
  // not claim to apply character morphs or that a baked FaceGeom file exists.
  ByType := TStringList.Create;
  try
    for var i := 0 to Pred(All.Count) do begin
      Chosen := All.O[i];
      Kind := Chosen.S['type'];
      if (Chosen.S['model'] = '') or not MatchText(Kind,
         ['Face', 'Left Eye', 'Right Eye', 'Teeth', 'Hair', 'Eyebrows', 'Facial Hair']) then Continue;
      At := ByType.IndexOf(Kind);
      if At < 0 then ByType.AddObject(Kind, Chosen)
      else if MatchText(Kind, ['Hair', 'Eyebrows', 'Facial Hair']) then ByType.Objects[At] := Chosen;
    end;
    Selected := Output.A['parts'];
    for var i := 0 to Pred(ByType.Count) do Selected.Add(TJsonObject(ByType.Objects[i]).Clone);
  finally
    ByType.Free;
  end;
end;

procedure TAppearance.Addon(const R, Armor: IwbMainRecord; const Kind: string; Index: Integer);
var
  Row, Models, Slot: TJsonObject;
  Primary, Other, Morph: IwbMainRecord;
  Additional: IwbContainerElementRef;
  Compatible: Boolean;
  Flags: UInt64;
  Offset: Integer;
  Gender, Suffix, Path, Model, VariantName: string;

  procedure WriteMorph(const Key, Field: string);
  begin
    Morph := Link(R, Field);
    if not Assigned(Morph) then Exit;
    Models.S[Key] := ID(Morph);
    Models.S[Key + 'Tcmp'] := TextAt(Morph, 'TCMP');
  end;

  function Matches(const Candidate: IwbMainRecord): Boolean;
  begin
    Result := Assigned(Candidate) and ((ID(Candidate) = ID(Race)) or (ID(Candidate) = ID(ArmorRace)));
  end;

begin
  if not Assigned(R) or (R.Signature <> 'ARMA') then Exit;
  if Output.A['addons'].Count >= 1024 then raise xeAutomationInvalidTarget('Too many actor addons');
  Row := Output.A['addons'].AddObject;
  Row.S['part'] := Kind;
  Row.S['armo'] := ID(Armor);
  Row.S['arma'] := ID(R);
  Row.I['addonIndex'] := Index;
  Primary := Link(R, 'RNAM');
  WriteID(Row, 'race', Primary);
  Compatible := Matches(Primary);
  Additional := Rows(R, 'Additional Races');
  if Assigned(Additional) then
    for var i := 0 to Pred(Additional.ElementCount) do begin
      Other := Link(Additional.Elements[i]);
      if not Assigned(Other) then Continue;
      Row.A['additionalRaces'].Add(ID(Other));
      Compatible := Compatible or Matches(Other);
    end;
  Row.B['raceCompatible'] := Compatible;
  Offset := 30;
  if wbGameMode = gmSF1 then begin
    Offset := 0;
    Path := 'BO64\First Person Flags';
  end else if Assigned(xeCellChildByPath(R, 'BOD2')) then Path := 'BOD2\First Person Flags'
  else Path := 'BODT\First Person Flags';
  Flags := Bits(R, Path);
  Row.S['slotFlags'] := IntToHex(Flags, 16);
  Row.S['slotField'] := Path;
  Row.A['slots'];
  for var i := 0 to 63 do if (Flags and (UInt64(1) shl i)) <> 0 then Row.A['slots'].Add(i + Offset);
  for var i := 0 to 1 do begin
    if i = 0 then Gender := 'Male' else Gender := 'Female';
    Models := Row.O['models'].O[Gender];
    Suffix := Gender;
    if wbGameMode = gmSF1 then Suffix := Suffix + ' Biped Model';
    Models.S['thirdPerson'] := Mesh(R, 'Biped Model\' + Suffix + '\MOD' + IntToStr(i + 2));
    Models.S['firstPerson'] := Mesh(R, '1st Person\' + Gender + '\MOD' + IntToStr(i + 4));
    Models.I['priority'] := Integer(Bits(R, 'DNAM\' + Gender + ' Priority'));
    if wbGameMode = gmSF1 then begin
      WriteMorph('worldMorph', 'NAM' + IntToStr(4 + i * 2));
      WriteMorph('firstPersonMorph', 'NAM' + IntToStr(5 + i * 2));
    end;
  end;
  VariantName := Sex;
  if (wbGameMode = gmSF1) and (Sex = 'Female') and
     (Row.O['models'].O[Sex].S['thirdPerson'] = '') then VariantName := 'Male';
  Models := Row.O['models'].O[VariantName];
  Model := Models.S['thirdPerson'];
  Row.S['model_variant'] := VariantName;
  Row.S['model'] := Model;
  if Models.Contains('worldMorph') then Row.S['morph'] := Models.S['worldMorph'];
  if not Compatible then Row.S['excluded'] := 'race'
  else if Model = '' then Row.S['excluded'] := 'missing_model'
  else if (Flags = 0) and (wbGameMode <> gmSF1) then Row.S['excluded'] := 'no_slots'
  else if (Kind = 'skin') and ((Flags and OutfitSlots) <> 0) then Row.S['excluded'] := 'covered_by_outfit'
  else begin
    if Kind = 'outfit' then OutfitSlots := OutfitSlots or Flags;
    Row.B['selected'] := True;
    Output.A['parts'].Add(Row.Clone);
    // Several authored pieces can legitimately share one body slot. Keep all
    // selected contributors, with the preview's highest-priority entry marked.
    for var i := 0 to Pred(Row.A['slots'].Count) do begin
      Slot := Output.O['slots'].O[IntToStr(Row.A['slots'].I[i])];
      Slot.A['contributors'].Add(ID(R));
      if not Slot.Contains('arma') or (Models.I['priority'] > Slot.I['priority']) then begin
        Slot.S['arma'] := ID(R);
        Slot.S['model'] := Model;
        Slot.I['priority'] := Models.I['priority'];
        Slot.S['firstPerson'] := Row.O['models'].O[Sex].S['firstPerson'];
      end;
    end;
  end;
end;

procedure TAppearance.Gear(const R: IwbMainRecord; const Kind: string; Depth: Integer);
var Items: IwbContainerElementRef; UseAll: Boolean; Entry, List: TJsonObject;
    Target: IwbMainRecord; Item: IwbElement; Flags: UInt64;
begin
  if not Assigned(R) then Exit;
  if Depth >= 32 then begin Note('list_depth:' + ID(R)); Exit; end;
  if R.Signature = 'OTFT' then begin
    Items := Rows(R, 'INAM');
    if not Assigned(Items) then Exit;
    for var i := 0 to Pred(Items.ElementCount) do begin
      Target := Link(Items.Elements[i]);
      Entry := Output.A['outfitItems'].AddObject;
      Entry.I['index'] := i;
      WriteID(Entry, 'item', Target);
      Gear(Target, Kind, Depth + 1);
    end;
  end else if R.Signature = 'LVLI' then begin
    if VisitedLevels.IndexOf(ID(R)) >= 0 then Exit;
    VisitedLevels.Add(ID(R));
    List := Output.A['leveledItems'].AddObject;
    List.S['list'] := ID(R);
    Flags := Bits(R, 'LVLF');
    List.L['flags'] := Int64(Flags);
    UseAll := (Flags and 4) <> 0;
    List.B['useAll'] := UseAll;
    Items := Rows(R, 'Leveled List Entries');
    if not Assigned(Items) then Exit;
    for var i := 0 to Pred(Items.ElementCount) do begin
      Item := Items.Elements[i];
      Target := Link(Item, 'LVLO\Item');
      Entry := List.A['entries'].AddObject;
      Entry.I['level'] := Integer(Bits(Item, 'LVLO\Level'));
      Entry.I['count'] := Integer(Bits(Item, 'LVLO\Count'));
      WriteID(Entry, 'item', Target);
      Entry.B['preview'] := UseAll or (i = 0);
      if UseAll or (i = 0) then Gear(Target, Kind, Depth + 1);
    end;
  end else if R.Signature = 'ARMO' then begin
    if VisitedArmor.IndexOf(Kind + ':' + ID(R)) >= 0 then Exit;
    VisitedArmor.Add(Kind + ':' + ID(R));
    if wbGameMode in [gmTES5, gmSSE] then begin
      Items := Rows(R, 'Armature');
      if Assigned(Items) then
        for var i := 0 to Pred(Items.ElementCount) do Addon(Link(Items.Elements[i]), R, Kind, i);
    end else begin
      Items := Rows(R, 'Models');
      if Assigned(Items) then
        for var i := 0 to Pred(Items.ElementCount) do
          Addon(Link(Items.Elements[i], 'MODL'), R, Kind, Integer(Bits(Items.Elements[i], 'INDX')));
    end;
  end else Note('unsupported_outfit_item:' + ID(R));
end;

procedure TAppearance.Resolve(const R: IwbMainRecord);
var Root, NPC, Skin, Outfit: IwbMainRecord; Source, Appearance, Part: TJsonObject;
    Scale, Height: Double; FaceOwner, FacePath: string;
begin
  Root := Remember(R);
  Output.S['root'] := ID(Root);
  Output.S['selection'] := 'static_preview_first_entry_unless_use_all';
  Scale := 1;
  if Root.Signature = 'ACHR' then begin
    Output.S['achr'] := ID(Root);
    ReadPlacement(Root);
    Scale := Output.O['placement'].F['scale'];
    NPC := LeveledNPC(Link(Root, 'NAME'), 0);
  end else if Root.Signature = 'NPC_' then NPC := Root
  else raise xeAutomationInvalidTarget('actor.appearance requires an ACHR or NPC_');
  if not Assigned(NPC) or NPC.IsDeleted then begin
    Note('missing_or_deleted_actor_base');
    Exit;
  end;
  Output.S['npc'] := ID(NPC);
  Output.S['editor_id'] := NPC.EditorID;
  Output.L['npcFlags'] := Int64(Bits(NPC, 'ACBS\Flags'));
  Output.L['templateFlags'] := Int64(Bits(NPC, 'ACBS\Template Flags'));
  Traits := ResolveTemplate(NPC, 'Traits', 1);
  Inventory := ResolveTemplate(NPC, 'Inventory', $100);
  if ID(Traits) <> ID(NPC) then Output.S['preview_traits'] := ID(Traits);
  Source := Output.O['sources'];
  Source.S['traits'] := ID(Traits);
  Source.S['inventory'] := ID(Inventory);
  Source.S['headParts'] := ID(Traits);
  Source.S['appearance'] := ID(Traits);
  Source.S['outfit'] := ID(Inventory);
  Race := Link(Traits, 'RNAM');
  if not Assigned(Race) or (Race.Signature <> 'RACE') then begin
    Note('missing_race');
    Exit;
  end;
  ArmorRace := Link(Race, 'RNAM');
  WriteID(Output, 'armorRace', ArmorRace);
  Source.S['race'] := ID(Traits);
  Output.S['race'] := ID(Race);
  if (Bits(Traits, 'ACBS\Flags') and 1) <> 0 then Sex := 'Female' else Sex := 'Male';
  Output.S['sex'] := Sex;
  Output.L['traitFlags'] := Int64(Bits(Traits, 'ACBS\Flags'));
  Appearance := Output.O['appearance'];
  ReadRace(Appearance);
  Height := NumberAt(Traits, 'NAM6', 1);
  Output.F['heightMin'] := Height;
  if wbGameMode in [gmFO4, gmSF1] then begin
    Height := NumberAt(Traits, 'NAM4', Height);
    Output.O['weight'].F['thin'] := NumberAt(Traits, 'MWGT\Thin');
    Output.O['weight'].F['muscular'] := NumberAt(Traits, 'MWGT\Muscular');
    Output.O['weight'].F['fat'] := NumberAt(Traits, 'MWGT\Fat');
  end else Output.F['weight'] := NumberAt(Traits, 'NAM7');
  Output.F['heightMax'] := Height;
  Output.F['height'] := Height;
  Output.F['scale'] := Scale * Height * Appearance.O['raceHeights'].F[Sex];
  Skin := Link(Traits, 'WNAM');
  if Assigned(Skin) then Source.S['skin'] := ID(Traits)
  else begin
    Skin := Link(Race, 'WNAM');
    Source.S['skin'] := ID(Race);
  end;
  Outfit := Link(Inventory, 'DOFT');
  WriteID(Output, 'skin', Skin);
  WriteID(Output, 'outfit', Outfit);
  // FaceGen is keyed by the defining NPC file, never by the winning override.
  FaceOwner := Traits.MasterOrSelf._File.FileName;
  Output.S['defining_plugin'] := FaceOwner;
  Source.S['facegen'] := ID(Traits);
  FacePath := Asset('actors/character/facegendata/facegeom/' + FaceOwner + '/' +
    IntToHex(Traits.LoadOrderFormID.ObjectID, 8) + '.nif', 'meshes', '.nif');
  Output.S['facegen'] := FacePath;
  Output.A['parts'];
  if (wbGameMode <> gmSF1) and (FacePath <> '') then begin
    Part := Output.A['parts'].AddObject;
    Part.S['part'] := 'facegen';
    Part.S['model'] := FacePath;
  end;
  Gear(Outfit, 'outfit', 0);
  Gear(Skin, 'skin', 0);
  if (wbGameMode = gmFO4) and ((OutfitSlots and 1) <> 0) then Appearance.B['hair_top_covered'] := True;
  ReadHeads;
  ReadFeatures;
end;

function xeActorAppearance(const Args: TJsonObject): TJsonObject;
var Graph: TAppearance; Plugin: IwbFile; Root: IwbMainRecord;
begin
  if not (wbGameMode in [gmTES5, gmSSE, gmFO4, gmSF1]) then
    raise xeAutomationInvalidTarget('actor.appearance supports TES5, SSE, Fallout 4 and Starfield');
  for var i := 0 to Pred(Args.Count) do
    if not MatchText(Args.Names[i], ['file', 'formId']) then
      raise xeAutomationInvalidRequest('Unknown actor.appearance argument: ' + Args.Names[i]);
  Plugin := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(Args, 'file'));
  Root := xeAutomationResolveMainRecordInFile(Plugin, xeAutomationRequireStringArg(Args, 'formId'));
  Result := TJsonObject.Create;
  try
    Graph := TAppearance.Create(Result);
    try
      Graph.Resolve(Root);
    finally
      Graph.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure xeAutomationRegisterActorCommands;
begin
  xeAutomationRegisterCommand('actor.appearance', xeActorAppearance);
end;

end.
