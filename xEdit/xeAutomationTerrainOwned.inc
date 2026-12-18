// The host sets the route marker only on an explicitly consented Stock launch.
// A writable MO2 daemon, a read-only Stock session, or a game master must never
// be sufficient to authorize these memory-only operations.
type
  TxeTerrainEdit = record
    Patch: IwbFile;
    World, Source, Owner: IwbMainRecord;
    Grid: TwbGridCell;
  end;
  TxeTerrainHeights = array[0..32, 0..32] of Double;
  TxeTerrainDeltas = array[0..32, 0..32] of ShortInt;
  TxeTerrainOpacity = array[0..288] of Single;

function xeTerrainResolveID(const Args: TJsonObject; const Key: string; const Sig: TwbSignature): IwbMainRecord;
begin
  var ID := xeAutomationRequireFormID(xeAutomationRequireStringArg(Args, Key));
  Result := wbRecordByLoadOrderFormID(ID, nil);
  if Assigned(Result) then Result := Result.MasterOrSelf.HighestOverrideOrSelf[High(Integer)];
  if not Assigned(Result) or (Result.Signature <> Sig) or (Result.LoadOrderFormID <> ID) or Result.IsDeleted then
    raise xeAutomationInvalidTarget(Key + ' is not a live ' + string(Sig) + ' load-order FormID');
end;

function xeTerrainAt(const World: IwbMainRecord; Grid: TwbGridCell; out Owner: IwbMainRecord): IwbMainRecord;
var Cells: TDynMainRecords; X,Y: Integer;
begin
  Result := nil;
  Owner := nil;
  xeCellCollectWinningGridRange(World, Grid, Grid, Cells);
  for var Cell in Cells do begin
    var Winner := Cell.HighestOverrideOrSelf[High(Integer)];
    if Winner.IsDeleted then Continue;
    if not xeCellGridCoord(Winner, X, Y) and not xeCellGridCoord(Cell, X, Y) then Continue;
    if (X <> Grid.x) or (Y <> Grid.y) then Continue;
    var Candidate := xeTerrainWinningLand(Cell);
    if not Assigned(Candidate) then Continue;
    if Assigned(Result) and (Result.LoadOrderFormID <> Candidate.LoadOrderFormID) then
      raise xeAutomationInvalidTarget('More than one winning LAND in the requested grid');
    Result := Candidate;
    Owner := Winner;
  end;
end;

function xeTerrainPrepare(const Args: TJsonObject): TxeTerrainEdit;
begin
  var Reason: string;
  if not xeAutomationMutationPolicyConsentSatisfied(Reason) or not FindCmdLineSwitch('automation-stock-owned-edit') then
    raise xeAutomationMutationNotAllowed('Terrain writes require a stock-owned-edit session');
  if not (wbGameMode in [gmTES5,gmSSE,gmFO4]) then
    raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode,
      'Terrain editing requires a TES5/FO4 LAND record; Starfield BTD is not a writable LAND');
  Result.Patch := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(Args, 'file'));
  xeAutomationRequireWritableTargetFile(Result.Patch);
  if not (fsIsNew in Result.Patch.FileStates) then
    raise xeAutomationMutationNotAllowed('file must be an in-memory patch created by files.create');
  Result.World := xeTerrainResolveID(Args, 'worldspace', WRLD);
  if not xeTerrainIntPair(Args,'cell',Result.Grid.x,Result.Grid.y) or
    (Abs(Int64(Result.Grid.x)) > 32767) or (Abs(Int64(Result.Grid.y)) > 32767) or
    (Args.A['cell'].L[0] <> Result.Grid.x) or (Args.A['cell'].L[1] <> Result.Grid.y) then
    raise xeAutomationInvalidRequest('cell must be [x, y] grid coordinates');
  Result.Source := xeTerrainAt(Result.World, Result.Grid, Result.Owner);
  if not Assigned(Result.Source) then raise xeAutomationInvalidTarget('No winning LAND in this grid');
  if Result.Source._File.LoadOrder > Result.Patch.LoadOrder then
    raise xeAutomationStateConflict('The output patch must win over the current LAND');
end;

function xeTerrainOverride(const E: TxeTerrainEdit): IwbMainRecord;
begin
  if E.Source._File.Equals(E.Patch) then Result := E.Source
  else begin
    var Request := TJsonObject.Create;
    try
      Request.O['source'].S['file'] := E.Source._File.FileName;
      Request.O['source'].S['formId'] := E.Source.LoadOrderFormID.ToString(False);
      Request.O['target'].S['file'] := E.Patch.FileName;
      Request.S['mode'] := 'override';
      Request.B['deepCopy'] := True;
      xeAutomationRecordsCopyInto(Request).Free;
    finally
      Request.Free;
    end;
    Result := xeAutomationResolveOwnedMainRecordInFile(E.Patch, E.Source.LoadOrderFormID.ToString(False));
  end;
  if not Assigned(Result) or not Result._File.Equals(E.Patch) or (Result.Signature <> LAND) or
     (Result.LoadOrderFormID <> E.Source.LoadOrderFormID) then
    raise xeAutomationInvalidTarget('Cannot locate owned LAND after native override copy');
  xeAutomationRequireWritableRootRecordTarget(Result);
end;

function xeTerrainReceipt(const E: TxeTerrainEdit; const R: IwbMainRecord): TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.B['changed'] := True;
  Result.B['dirty'] := R._File.Modified;
  Result.S['worldspace'] := E.World.LoadOrderFormID.ToString(False);
  Result.S['file'] := E.Patch.FileName;
  var Row := Result.A['affected'].AddObject;
  Row.A['grid'].Add(E.Grid.x); Row.A['grid'].Add(E.Grid.y);
  Row.S['cell'] := E.Owner.LoadOrderFormID.ToString(False);
  Row.S['land'] := R.LoadOrderFormID.ToString(False);
  Row.S['sourceFile'] := R._File.FileName;
  Row.S['previousSourceFile'] := E.Source._File.FileName;
end;

function xeTerrainValue(const A: TJsonArray; Index: Integer): Double;
begin
  case A.Types[Index] of
    jdtInt, jdtLong: Result := A.L[Index];
    jdtFloat: Result := A.F[Index];
  else raise xeAutomationInvalidRequest('A grid entry must be a finite JSON number');
  end;
  if IsNan(Result) or IsInfinite(Result) or (Abs(Result) > 1e12) then
    raise xeAutomationInvalidRequest('Grid value exceeds supported numeric range');
end;

function xeTerrainMatrix(const Args: TJsonObject; const Key: string; N: Integer): TJsonArray;
begin
  if (Args.Types[Key] <> jdtArray) or (Args.A[Key].Count <> N) then
    raise xeAutomationInvalidRequest(Format('%s must have %d rows', [Key,N]));
  Result := Args.A[Key];
  for var Y := 0 to N-1 do
    if (Result.Types[Y] <> jdtArray) or (Result.A[Y].Count <> N) then
      raise xeAutomationInvalidRequest(Format('%s row %d must have %d columns', [Key,Y,N]));
end;

procedure xeTerrainDecode(const R: IwbMainRecord; out Heights: TxeTerrainHeights);
var H: TJsonObject; Start, Current: Double;
begin
  H := TJsonObject.Create;
  try
    xeTerrainWriteHeight(H,xeTerrainFindChild(R,'VHGT','VERTEX HEIGHT'));
    if not H.B['hasHeights'] or (H.I['rowCount'] <> 33) or not H.Contains('offset') then
      raise xeAutomationInvalidTarget('LAND has no complete VHGT');
    Start := H.F['offset'] * 8.0;
    for var Y := 0 to 32 do begin
      var Row := H.A['rows'].A[Y];
      if Row.Count <> 33 then raise xeAutomationInvalidTarget('VHGT row is incomplete');
      Current := Start;
      for var X := 0 to 32 do begin
        Current := Current + 8.0 * Row.I[X];
        Heights[Y,X] := Current;
        if X = 0 then Start := Current;
      end;
    end;
  finally H.Free end;
end;

procedure xeTerrainValidateEdges(const E: TxeTerrainEdit; const Original: TxeTerrainHeights;
  var Heights: TxeTerrainHeights; const Details: TJsonObject; Align: Boolean);
var Grid: TwbGridCell; Owner, Other: IwbMainRecord; H, Edges: TxeTerrainHeights;
    X, Y, NX, NY: Integer; Seen: array[0..32,0..32] of Boolean;
    Issue: TJsonObject;
begin
  // Do not reject an unrelated interior edit over an existing authored seam.
  // Alignment only changes this patch's edge; adjacent LANDs stay untouched.
  FillChar(Seen,SizeOf(Seen),0);
  Details.A['warnings'].Clear;
  Details.A['aligned'].Clear;
  for var Side := 0 to 3 do begin
    Grid := E.Grid;
    case Side of
      0: Dec(Grid.x); 1: Inc(Grid.x); 2: Dec(Grid.y); 3: Inc(Grid.y);
    end;
    Other := xeTerrainAt(E.World,Grid,Owner);
    if not Assigned(Other) then Continue;
    xeTerrainDecode(Other,H);
    for var I := 0 to 32 do begin
      X := I; Y := I; NX := I; NY := I;
      case Side of
        0: begin X:=0; NX:=32 end;
        1: begin X:=32; NX:=0 end;
        2: begin Y:=0; NY:=32 end;
        3: begin Y:=32; NY:=0 end;
      end;
      if Align and Seen[Y,X] and (Edges[Y,X] <> H[NY,NX]) then
        Issue := Details.A['conflicts'].AddObject
      else begin
        Edges[Y,X] := H[NY,NX];
        Seen[Y,X] := True;
        if Heights[Y,X] = H[NY,NX] then Continue;
        if Align then Issue := Details.A['aligned'].AddObject
        else if Heights[Y,X] = Original[Y,X] then Issue := Details.A['warnings'].AddObject
        else Issue := Details.A['conflicts'].AddObject;
      end;
      Issue.A['vertex'].Add(X); Issue.A['vertex'].Add(Y);
      Issue.A['neighbor'].Add(Grid.x); Issue.A['neighbor'].Add(Grid.y);
      Issue.F['original'] := Original[Y,X];
      Issue.F['requested'] := Heights[Y,X];
      Issue.F['neighborHeight'] := H[NY,NX];
      if Align then Heights[Y,X] := H[NY,NX];
    end;
  end;
  if Details.Contains('conflicts') then begin
    var First := Details.A['conflicts'].O[0];
    raise ExeAutomationError.Create(xeAutomationErrorStateConflict,
      Format('Conflicting edge vertices: %d. First [%d,%d] must match grid [%d,%d] at %g BU',
        [Details.A['conflicts'].Count, First.A['vertex'].I[0],First.A['vertex'].I[1],
         First.A['neighbor'].I[0],First.A['neighbor'].I[1],First.F['neighborHeight']]), Details);
  end;
end;

procedure xeTerrainWriteVHGT(const R: IwbMainRecord; Offset: Single; const Deltas: TxeTerrainDeltas);
begin
  var H := xeTerrainFindChild(R,'VHGT','VERTEX HEIGHT');
  if not Assigned(H) then raise xeAutomationInvalidTarget('Missing target VHGT');
  var Rows := xeTerrainContainer(xeTerrainChildByPath(H,'Height Data'));
  if not Assigned(Rows) then begin
    var Bytes := xeTerrainHexToBytes(xeTerrainElementHex(H));
    if Length(Bytes) <> 1096 then raise xeAutomationInvalidTarget('Unexpected VHGT size');
    Move(Offset,Bytes[0],4);
    Move(Deltas,Bytes[4],SizeOf(Deltas));
    H.EditValue := xeTerrainBytesToHex(Bytes);
  end else begin
    if Rows.ElementCount <> 33 then raise xeAutomationInvalidTarget('Expected 33 VHGT rows');
    xeTerrainChildByPath(H,'Offset').NativeValue := Offset;
    for var Y := 0 to 32 do begin
      var Row := xeTerrainContainer(Rows.Elements[Y]);
      if not Assigned(Row) or (Row.ElementCount <> 33) then raise xeAutomationInvalidTarget('Expected 33 VHGT columns');
      for var X := 0 to 32 do
        if xeTerrainElementInt64(Row.Elements[X]) <> Deltas[Y,X] then Row.Elements[X].NativeValue := Deltas[Y,X];
    end;
  end;
end;

function xeTerrainSetHeights(const Args: TJsonObject): TJsonObject;
var Heights, Check: TxeTerrainHeights; Deltas: TxeTerrainDeltas;
    Offset: Single; Previous, Delta: Double;
begin
  xeTerrainRejectUnknownArgs(Args,['file','worldspace','cell','heights','alignEdges']);
  if Args.Contains('alignEdges') and (Args.Types['alignEdges'] <> jdtBool) then
    raise xeAutomationInvalidRequest('alignEdges must be boolean');
  var Align := Args.Contains('alignEdges') and Args.B['alignEdges'];
  var E := xeTerrainPrepare(Args);
  var Matrix := xeTerrainMatrix(Args,'heights',33);
  xeTerrainDecode(E.Source,Check);
  for var Y := 0 to 32 do
    for var X := 0 to 32 do Heights[Y,X] := xeTerrainValue(Matrix.A[Y],X);
  var Details := TJsonObject.Create;
  try
  xeTerrainValidateEdges(E,Check,Heights,Details,Align);
  // The only free parameter is the anchor (first delta). Prefer zero,
  // and search the valid signed range if a simple float32 cast loses bits.
  var Found := False;
  for var Step := 0 to 255 do begin
    var First := Step;
    if Step > 127 then First := Step - 256;
    Offset := Heights[0,0] / 8.0 - First;
    if (Double(Offset) + First) * 8.0 = Heights[0,0] then begin
      Found := True;
      Break;
    end;
  end;
  if not Found then raise xeAutomationInvalidRequest('VHGT first height has no exact float32 anchor');
  for var Y := 0 to 32 do begin
    if Y = 0 then Previous := Double(Offset) * 8.0 else Previous := Heights[Y-1,0];
    for var X := 0 to 32 do begin
      Delta := (Heights[Y,X] - Previous) / 8.0;
      if (Delta < -128) or (Delta > 127) or (Delta <> Trunc(Delta)) then
        raise xeAutomationInvalidRequest(Format('VHGT delta at [%d,%d] is not representable as signed int8 * 8 BU',[X,Y]));
      Deltas[Y,X] := Trunc(Delta);
      Previous := Heights[Y,X];
    end;
  end;
  var R := xeTerrainOverride(E);
  xeTerrainWriteVHGT(R, Offset, Deltas);
  xeTerrainDecode(R,Check);
  for var Y := 0 to 32 do
    for var X := 0 to 32 do if Check[Y,X] <> Heights[Y,X] then
      raise xeAutomationStateConflict('VHGT readback differs from requested heights');
  Result := xeTerrainReceipt(E,R);
  Result.F['offset'] := Offset;
  Result.I['verified'] := 1089;
  Result.B['alignEdges'] := Align;
  Result.A['warnings'].Assign(Details.A['warnings']);
  Result.A['aligned'].Assign(Details.A['aligned']);
  Result.B['neighborsModified'] := False;
  finally Details.Free end;
end;

// Select by authored quadrant and resolved LTEX, never by file-local FormID
// prefix or by the physical index of another quadrant's array entry.
function xeTerrainChooseLayer(const R: IwbMainRecord; Q: Integer; const Texture: IwbMainRecord;
  out Layer: Integer): IwbContainerElementRef;
var Used: set of 0..7; L: Integer; Linked: IwbMainRecord;
begin
  Result := nil;
  Used := [];
  Layer := -1;
  var Layers := xeTerrainContainer(xeTerrainChildByPath(R,'Layers'));
  if not Assigned(Layers) then raise xeAutomationInvalidTarget('LAND is missing its Layers array');
  for var I := 0 to Pred(Layers.ElementCount) do begin
    var Node := Layers.Elements[I];
    var Header := xeTerrainChildBySignature(Node,'ATXT');
    if not Assigned(Header) then Continue;
    if xeTerrainElementInt64(xeTerrainChildByPath(Header,'Quadrant')) <> Q then Continue;
    L := xeTerrainElementInt64(xeTerrainChildByPath(Header,'Layer'));
    if (L < 0) or (L > 7) or (L in Used) then
      raise xeAutomationStateConflict('Quadrant has invalid or duplicate ATXT layer numbers');
    Include(Used,L);
    if xeTerrainGrassLink(xeTerrainChildByPath(Header,'Texture'),LTEX,Linked) = Texture.LoadOrderFormID.ToString(False) then begin
      if Assigned(Result) then raise xeAutomationStateConflict('Ambiguous LTEX: more than one matching ATXT');
      Result := xeTerrainContainer(Node);
      Layer := L;
    end;
  end;
  if Assigned(Result) then Exit;
  for L := 0 to 7 do if not (L in Used) then begin
    Layer := L;
    Exit;
  end;
  raise xeAutomationStateConflict('Quadrant already has eight ATXT layers');
end;

procedure xeTerrainSetOpacity(const V: IwbElement; const Alpha: TxeTerrainOpacity);
var Entries: IwbContainerElementRef; B: TBytes;
begin
  // Use one explicit sample per position. In particular an all-zero repaint
  // clears coverage but preserves layer identity and blending order.
  if V.ValueDef.DefType = dtByteArray then begin
    SetLength(B,289*8);
    for var I := 0 to 288 do begin
      PWord(@B[I*8])^ := I;
      Move(Alpha[I],B[I*8+4],4);
    end;
    V.EditValue := xeTerrainBytesToHex(B);
    Exit;
  end;
  Entries := xeTerrainContainer(V);
  if not Assigned(Entries) then raise xeAutomationInvalidTarget('Cannot resolve VTXT array');
  // Keep the original struct when a sample already exists, including its two
  // unused bytes. Track by position because xEdit sorts the variable array.
  var Samples: array[0..288] of IwbElement;
  for var I := 0 to Pred(Entries.ElementCount) do begin
    var Entry := Entries.Elements[I];
    var P := xeTerrainElementInt64(xeTerrainChildByPath(Entry,'Position'));
    if (P < 0) or (P > 288) or Assigned(Samples[P]) then
      raise xeAutomationStateConflict('Invalid or duplicate VTXT sample position');
    Samples[P] := Entry;
  end;
  for var I := 0 to 288 do begin
    if not Assigned(Samples[I]) then begin
      Samples[I] := Entries.Assign(wbAssignAdd,nil,False);
      if not Assigned(Samples[I]) then raise xeAutomationInvalidTarget('Cannot add a VTXT sample');
      xeTerrainChildByPath(Samples[I],'Position').NativeValue := I;
    end;
    xeTerrainChildByPath(Samples[I],'Opacity').NativeValue := Alpha[I];
  end;
end;

function xeTerrainPaintLayer(const Args: TJsonObject): TJsonObject;
var Alpha: TxeTerrainOpacity; Layer: Integer; Added: Boolean;
begin
  xeTerrainRejectUnknownArgs(Args,['file','worldspace','cell','quadrant','ltex','alpha']);
  var E := xeTerrainPrepare(Args);
  if not (Args.Types['quadrant'] in [jdtInt,jdtLong]) or (Args.L['quadrant']<0) or (Args.L['quadrant']>3) then
    raise xeAutomationInvalidRequest('quadrant must be an integer 0..3');
  var Q := Args.I['quadrant'];
  var T := xeTerrainResolveID(Args,'ltex',LTEX);
  if not T.MasterOrSelf._File.Equals(E.Patch) and not E.Patch.HasMaster(T.MasterOrSelf._File.FileName) then
    raise xeAutomationInvalidTarget('LTEX defining file is not a master of the output patch');
  var Matrix := xeTerrainMatrix(Args,'alpha',17);
  for var I := 0 to 288 do begin
    var A := xeTerrainValue(Matrix.A[I div 17],I mod 17);
    if (A < 0) or (A > 1) then raise xeAutomationInvalidRequest('alpha samples must be 0..1');
    Alpha[I] := A;
    if Double(Alpha[I]) <> A then raise xeAutomationInvalidRequest('alpha must be exactly representable as float32');
  end;
  xeTerrainChooseLayer(E.Source,Q,T,Layer); // reject full/ambiguous quadrants before copying
  var R := xeTerrainOverride(E);
  var Layers := xeTerrainContainer(xeTerrainChildByPath(R,'Layers'));
  var Node := xeTerrainChooseLayer(R,Q,T,Layer);
  Added := not Assigned(Node);
  if Added then begin
    for var Template in Layers.GetAssignTemplates(wbAssignAdd) do
      if SameText(Template.Def.Name,'Alpha Layer') then begin
        Node := xeTerrainContainer(Layers.Assign(wbAssignAdd,Template,False));
        Break;
      end;
    if not Assigned(Node) then raise xeAutomationInvalidTarget('Cannot create an ATXT layer');
  end;
  try
    var Header := Node.Add('ATXT',True);
    if not Assigned(Header) then raise xeAutomationInvalidTarget('Cannot create the ATXT header');
    if Added then begin
      xeTerrainChildByPath(Header,'Quadrant').NativeValue := Q;
      xeTerrainChildByPath(Header,'Layer').NativeValue := Layer;
      xeTerrainChildByPath(Header,'Texture').LinksTo := T.MasterOrSelf;
    end;
    var V := Node.Add('VTXT',True);
    if not Assigned(V) then raise xeAutomationInvalidTarget('Cannot create VTXT data');
    xeTerrainSetOpacity(V,Alpha);
    var Readback := TJsonObject.Create;
    try
      xeTerrainWriteAlpha(Readback,V,tamDecoded,289);
      if Readback.I['count'] <> 289 then raise xeAutomationStateConflict('Expected exactly 289 VTXT samples');
      var Seen: array[0..288] of Boolean;
      FillChar(Seen,SizeOf(Seen),0);
      for var I := 0 to 288 do begin
        var Sample := Readback.A['entries'].O[I];
        var P := Sample.I['position'];
        if (P < 0) or (P > 288) or Seen[P] or (Sample.F['opacity'] <> Double(Alpha[P])) then
          raise xeAutomationStateConflict('VTXT sample readback differs from submitted matrix');
        Seen[P] := True;
      end;
    finally Readback.Free end;
    // IndexOf reads physical order before a newly keyed ATXT has been
    // sorted. Use the very same projection as the next terrain.land_layers.
    var Projected := TJsonObject.Create;
    try
      xeTerrainWriteLand(Projected,R,tamNone,0,False,nil);
      var Selected: TJsonObject := nil;
      for var I := 0 to Pred(Projected.A['layers'].Count) do begin
        var Row := Projected.A['layers'].O[I];
        if (Row.S['kind']='alpha') and (Row.I['quadrant']=Q) and (Row.I['layer']=Layer) and
           (Row.O['texture'].S['canonicalFormId']=T.LoadOrderFormID.ToString(False)) then begin
          Selected := Row;
          Break;
        end;
      end;
      if not Assigned(Selected) then raise xeAutomationStateConflict('Painted layer not present in winning projection');
      Result := xeTerrainReceipt(E,R);
      Result.O['layer'].Assign(Selected);
    finally Projected.Free end;
    Result.I['verified'] := 289;
    Result.B['created'] := Added;
    Result.S['zeroAlpha'] := 'retain-layer';
  except
    if Added then Layers.RemoveElement(Node,True);
    raise;
  end;
end;
