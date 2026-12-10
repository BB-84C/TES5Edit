{ New diagnostic-integration macro only. Existing constructors, serialized
  memory buffers, definitions and real Init/lookup paths are reused unchanged.
  Kind 0: mixed graph; 1: missing-NAME prefix; 2: valid cold budget control. }
function wbCreateReadSetDiagnosticGraph(Kind: Integer;
  out FixtureIDs: TArray<Cardinal>): IwbReadSetTestGraph;
var
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Def, BaseDef: IwbMainRecordDef;
  Member: IwbRecordMemberDef;
  Payload, Prefix: TBytes;
  CaseIndex, N: Integer;
begin
  if not (Kind in [0, 1, 2]) then raise Exception.Create('Unknown diagnostic graph kind');
  Result := wbCreateReadSetTestGraph(False);
  Graph := (Result as TObject) as TReadSetGraph;
  FixtureIDs := nil;
  wbReadSetDiagnosticCallbackCalls := 0;
  for CaseIndex := 1 to 5 do begin
    if (Kind = 1) and (CaseIndex <> 2) then Continue;
    if (Kind = 2) and (CaseIndex <> 1) then Continue;
    BaseDef := ColdDefinition;
    Def := BaseDef;
    Payload := ColdPayload(CaseIndex <> 2, CaseIndex <> 3);
    if CaseIndex in [4, 5] then begin
      if CaseIndex = 4 then begin
        Member := wbString(StrToSignature('EDID'), 'Diagnostic editor ID');
        Member := Member.SetAfterLoad(
          procedure(const Element: IwbElement)
          begin Inc(wbReadSetDiagnosticCallbackCalls); end);
      end else
        Member := wbStringForward(StrToSignature('FULL'), 'Diagnostic forward full');
      Def := wbCreateReadSetRecordDef(StrToSignature('REFR'), 'Diagnostic eager fixture',
        nil, [Member, BaseDef.Members[0], BaseDef.Members[1]]);
      SetLength(Prefix, TwbSubRecordHeaderStruct.SizeOf + 4);
      if CaseIndex = 4 then PwbSubRecordHeaderStruct(@Prefix[0]).srsSignature := 'EDID'
      else PwbSubRecordHeaderStruct(@Prefix[0]).srsSignature := 'FULL';
      PwbSubRecordHeaderStruct(@Prefix[0]).srsDataSize := 4;
      Prefix[TwbSubRecordHeaderStruct.SizeOf] := Ord('x');
      Payload := Prefix + Payload;
    end;
    Rec := MakeColdRecord(Graph, Payload, False, Def);
    { MakeColdRecord's fixed ID is setup scaffolding. Assign disjoint serialized
      fixture IDs, invalidate only its setup ID caches, then use native indexing.
      No shipping class layout, guard, resolver or materialization is replaced. }
    Rec.mrStruct.mrsFormID^ := TwbFormID.FromCardinal($01001C00 + Cardinal(CaseIndex));
    Rec.mrFixedFormID := TwbFormID.Null;
    Rec.mrLoadOrderFormID := TwbFormID.Null;
    N := Length(FixtureIDs); SetLength(FixtureIDs, N + 1);
    FixtureIDs[N] := $21001C00 + Cardinal(CaseIndex);
    Rec := nil; Member := nil; Def := nil; BaseDef := nil;
  end;
  Graph.IndexFiles;
end;
