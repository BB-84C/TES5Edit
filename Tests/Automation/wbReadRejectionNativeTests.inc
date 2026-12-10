{ Isolated WB_READSET_REJECTION_CONTEXT_TESTS in wbImplementation private scope.
  Reuses native graph/serialized-header factories without changing old suites. }
{$IFOPT R-}{$MESSAGE FATAL 'Rejection native tests require range checking'}{$ENDIF}
{$IFOPT C-}{$MESSAGE FATAL 'Rejection native tests require assertions'}{$ENDIF}
type
  TReadRejectionObservation = record
    Accepted, BytesSame, FlagsSame, ColdRestored, GuardRestored: Boolean;
    Diagnostic: TwbReadMaterialization;
    CallbackCalls, RequiredAssignCalls, AfterLoadCalls: Integer;
    DirtyBefore, DirtyAfter: Integer;
  end;

procedure RejectionCheck(Value: Boolean; const Message: string);
begin
  if not Value then raise Exception.Create('Rejection native: ' + Message);
end;

procedure TraceRejection(const LabelText: string; const Value: TReadRejectionObservation);
var
  SignatureText: string;
begin
  SignatureText := 'unavailable';
  if Value.Diagnostic.RejectionContext.HasMemberSignature then
    SignatureText := string(Value.Diagnostic.RejectionContext.MemberSignature);
  Writeln('NATIVE ', LabelText, ' accepted=', Value.Accepted,
    ' reason=', Value.Diagnostic.Reason, ' cold=', Value.Diagnostic.WasCold,
    ' planned=', Value.Diagnostic.PlannedColdBytes,
    ' missing=', Length(Value.Diagnostic.MissingSignatures),
    ' ignored=', Length(Value.Diagnostic.IgnoredSignatures),
    ' context=', Value.Diagnostic.RejectionContext.Available,
    ' complete=', Value.Diagnostic.RejectionContext.MetadataComplete,
    ' stage=', Value.Diagnostic.RejectionContext.Stage,
    ' rule=', Value.Diagnostic.RejectionContext.Rule,
    ' class=', Value.Diagnostic.RejectionContext.DefinitionClass,
    ' hasSignature=', Value.Diagnostic.RejectionContext.HasMemberSignature,
    ' signature=', SignatureText,
    ' callbacks=', Value.CallbackCalls, ' requiredAssign=', Value.RequiredAssignCalls,
    ' afterLoad=', Value.AfterLoadCalls, ' bytesSame=', Value.BytesSame,
    ' dirtyBefore=', Value.DirtyBefore, ' dirtyAfter=', Value.DirtyAfter,
    ' flagsSame=', Value.FlagsSame, ' coldRestored=', Value.ColdRestored,
    ' guardRestored=', Value.GuardRestored); Flush(Output);
end;

function RejectionTextPayload(const Signature: TwbSignature): TBytes;
begin
  SetLength(Result, TwbSubRecordHeaderStruct.SizeOf + 4);
  PwbSubRecordHeaderStruct(@Result[0]).srsSignature := Signature;
  PwbSubRecordHeaderStruct(@Result[0]).srsDataSize := 4;
  Result[TwbSubRecordHeaderStruct.SizeOf] := Ord('x');
end;

function RejectionCompressed(const Raw: TBytes): TBytes;
var
  Input: TBytesStream;
  Output: TMemoryStream;
  Declared: Cardinal;
begin
  Input := TBytesStream.Create(Raw); Output := TMemoryStream.Create;
  try
    ZCompressStream(Input, Output);
    SetLength(Result, 4 + Output.Size); Declared := Length(Raw);
    Move(Declared, Result[0], 4);
    if Output.Size > 0 then Move(Output.Memory^, Result[4], Output.Size);
  finally Output.Free; Input.Free; end;
end;

procedure ObserveRejection(Kind: Integer; Detailed: Boolean; out Value: TReadRejectionObservation);
var
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Rec: TwbMainRecord;
  Ref: IwbMainRecord;
  ChildPin: IwbContainerElementRef;
  Child: TwbSubRecord;
  Def: IwbMainRecordDef;
  Member: IwbRecordMemberDef;
  Bytes, BeforeBytes, AfterBytes: TBytes;
  BeforeFlags: TwbDataContainerFlags;
  BeforeStates: TwbElementStates;
  Base, Data: Pointer;
  Budget: Int64;
  Calls, RequiredBefore, AfterLoadBefore: Integer;
  Compressed: Boolean;
begin
  Value := Default(TReadRejectionObservation);
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  Rec := nil; Child := nil; Calls := 0; Budget := 4096; Compressed := False;
  try
    Bytes := ColdPayload(Kind <> 5, Kind <> 6); Def := ColdDefinition;
    case Kind of
      1: begin
        Member := wbString(StrToSignature('EDID'), 'Editor ID');
        Member := Member.SetAfterLoad(procedure(const Element: IwbElement) begin Inc(Calls); end);
        Def := wbCreateReadSetRecordDef(StrToSignature('REFR'), 'Callback fixture', nil,
          [Member, Def.Members[0], Def.Members[1]]);
        Bytes := RejectionTextPayload(StrToSignature('EDID')) + Bytes;
      end;
      2, 3: begin
        if Kind = 2 then Member := wbStringForward(StrToSignature('FULL'), 'Forward full')
        else Member := wbInteger(StrToSignature('FULL'), 'Formatted full', itU32, wbEnum(['zero', 'one']));
        Def := wbCreateReadSetRecordDef(StrToSignature('REFR'), 'Full fixture', nil,
          [Member, Def.Members[0], Def.Members[1]]);
        Bytes := RejectionTextPayload(StrToSignature('FULL')) + Bytes;
      end;
      7: Def := Def.SetIgnoreList([StrToSignature('NAME')]);
      8: Bytes := TBytes.Create(1, 2, 3);
      9, 14: begin
        Bytes := RejectionCompressed(Bytes); Compressed := True;
        if Kind = 9 then Budget := Length(Bytes);
      end;
      10: begin Bytes := TBytes.Create(40, 0, 0, 0, $FF); Compressed := True; end;
      11: begin
        SetLength(Bytes, Length(Bytes) + TwbSubRecordHeaderStruct.SizeOf);
        PwbSubRecordHeaderStruct(@Bytes[Length(Bytes) - TwbSubRecordHeaderStruct.SizeOf]).srsSignature := 'ZZZZ';
      end;
    end;
    Rec := MakeColdRecord(Graph, Bytes, Compressed, Def); Ref := Rec;
    if Kind = 13 then begin
      RejectionCheck(wbTryMaterializeExistingMembers(Ref, Budget, Value.Diagnostic), 'warm fixture setup');
      Child := ColdMember(Rec, 'DATA'); ChildPin := Child as IwbContainerElementRef;
      Child.DoInit(False);
      SetLength(Child.dcDataStorage, 24); Move(Child.dcDataBasePtr^, Child.dcDataStorage[0], 24);
      Child.dcDataBasePtr := @Child.dcDataStorage[0]; Child.dcDataEndPtr := PByte(Child.dcDataBasePtr) + 24;
      Include(Child.dcFlags, dcfBasePtrInvalid); PCardinal(Child.dcDataBasePtr)^ := $40400000;
      Include(Rec.eStates, esModified); Include(Rec.eStates, esUnsaved);
    end;
    BeforeBytes := ColdSerializedCopy(Rec); BeforeFlags := Rec.dcFlags; BeforeStates := Rec.eStates;
    Base := Rec.dcBasePtr; Data := Rec.dcDataBasePtr;
    RequiredBefore := ReadTestRequiredAssignCalls; AfterLoadBefore := ReadTestAfterLoadCalls;
    Value.DirtyBefore := Graph.DirtyFileCount;
    if Kind = 12 then ReadRejectionTestBeforeValidate := procedure
      begin raise Exception.Create('context-test-native-exception'); end;
    try
      Value.Diagnostic.RejectionContext.Available := True;
      Value.Diagnostic.RejectionContext.Rule := 'stale-from-previous-call';
      if Detailed then Value.Accepted := wbTryMaterializeExistingMembersWithContext(Ref, Budget, Value.Diagnostic)
      else Value.Accepted := wbTryMaterializeExistingMembers(Ref, Budget, Value.Diagnostic);
    finally ReadRejectionTestBeforeValidate := nil; end;
    Value.CallbackCalls := Calls;
    Value.RequiredAssignCalls := ReadTestRequiredAssignCalls - RequiredBefore;
    Value.AfterLoadCalls := ReadTestAfterLoadCalls - AfterLoadBefore;
    Value.DirtyAfter := Graph.DirtyFileCount;
    AfterBytes := ColdSerializedCopy(Rec);
    Value.BytesSame := (Length(BeforeBytes) = Length(AfterBytes))
      and CompareMem(@BeforeBytes[0], @AfterBytes[0], Length(BeforeBytes));
    Value.FlagsSame := (Rec.dcFlags = BeforeFlags) and (Rec.eStates = BeforeStates);
    Value.ColdRestored := (Rec.dcBasePtr = Base) and (Rec.dcDataBasePtr = Data)
      and (Length(Rec.cntElements) = 0)
      and (Rec.cntStates * [csInit, csInitOnce, csInitDone, csInitializing, csReseting] = []);
    Value.GuardRestored := not Assigned(ReadInitGuard) and not Assigned(ReadInitExecutingRecord);
    TraceRejection(IntToStr(Kind) + '/' + BoolToStr(Detailed, True), Value);
    RejectionCheck(Value.BytesSame, 'source bytes unchanged');
    RejectionCheck(Value.DirtyAfter = Value.DirtyBefore, 'no new dirty file');
    RejectionCheck(Value.GuardRestored, 'guard/executing record restored');
    RejectionCheck((Calls = 0) and (Value.RequiredAssignCalls = 0), 'callbacks/default repair blocked');
    if not Value.Accepted then begin
      RejectionCheck(Value.FlagsSame and Value.ColdRestored, 'failed cold restores original flags/storage');
      if Kind in [5, 6, 7] then begin
        // An unguarded retry is a separate recovery assertion, NEVER the paired
        // legacy-vs-detailed observation used above.
        Rec.GetElementCount;
        Writeln('RECOVERY kind=', Kind, ' requiredAssignDelta=', ReadTestRequiredAssignCalls - RequiredBefore); Flush(Output);
        RejectionCheck(ReadTestRequiredAssignCalls > RequiredBefore, 'legacy repair still possible');
      end;
      if Kind = 12 then begin
        var Retry: TwbReadMaterialization;
        var Retried := wbTryMaterializeExistingMembersWithContext(Ref, Budget, Retry);
        Writeln('RECOVERY native-exception retried=', Retried, ' reason=', Retry.Reason,
          ' context=', Retry.RejectionContext.Available); Flush(Output);
        RejectionCheck(Retried and not Retry.RejectionContext.Available, 'ordinary exception leaves cold record retryable');
      end;
    end;
    if Kind = 13 then
      RejectionCheck(Value.Accepted and not Value.Diagnostic.WasCold and Value.FlagsSame
        and (PCardinal(Child.dcDataBasePtr)^ = $40400000), 'warm dirty owned bytes not reset');
  finally
    // Drop every SDK ref/pin and graph before the caller restores global header.
    ReadRejectionTestBeforeValidate := nil; ChildPin := nil; Child := nil;
    Ref := nil; Rec := nil; Member := nil; Def := nil; Owner := nil; Graph := nil;
  end;
end;

procedure RejectionPair(Kind: Integer; const Rule, ClassName, Signature: string);
var
  OldValue, NewValue: TReadRejectionObservation;
begin
  // Separate fresh graphs, same header/definitions/input, for both calls.
  ObserveRejection(Kind, False, OldValue);
  ObserveRejection(Kind, True, NewValue);
  RejectionCheck((OldValue.Accepted = NewValue.Accepted)
    and (OldValue.Diagnostic.Reason = NewValue.Diagnostic.Reason)
    and (OldValue.Diagnostic.WasCold = NewValue.Diagnostic.WasCold)
    and (OldValue.Diagnostic.PlannedColdBytes = NewValue.Diagnostic.PlannedColdBytes), 'same outcome/planning');
  RejectionCheck(Length(OldValue.Diagnostic.MissingSignatures) = Length(NewValue.Diagnostic.MissingSignatures), 'same missing count');
  for var I := 0 to High(OldValue.Diagnostic.MissingSignatures) do
    RejectionCheck(OldValue.Diagnostic.MissingSignatures[I] = NewValue.Diagnostic.MissingSignatures[I], 'same missing identity');
  RejectionCheck(Length(OldValue.Diagnostic.IgnoredSignatures) = Length(NewValue.Diagnostic.IgnoredSignatures), 'same ignored count');
  for var I := 0 to High(OldValue.Diagnostic.IgnoredSignatures) do
    RejectionCheck(OldValue.Diagnostic.IgnoredSignatures[I] = NewValue.Diagnostic.IgnoredSignatures[I], 'same ignored identity');
  RejectionCheck(not OldValue.Diagnostic.RejectionContext.Available, 'legacy path remains opt-out');
  if Rule <> '' then begin
    RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'reached_value_definition_unsupported'), 'original generic reason');
    RejectionCheck(NewValue.Diagnostic.RejectionContext.Available and NewValue.Diagnostic.RejectionContext.MetadataComplete
      and NewValue.Diagnostic.RejectionContext.HasMemberSignature
      and (NewValue.Diagnostic.RejectionContext.Stage = 'eager-known-member')
      and (NewValue.Diagnostic.RejectionContext.Rule = Rule)
      and (NewValue.Diagnostic.RejectionContext.DefinitionClass = ClassName)
      and (string(NewValue.Diagnostic.RejectionContext.MemberSignature) = Signature), 'exact eager primitive context');
  end else begin
    case Kind of
      4, 14: RejectionCheck(NewValue.Accepted and (NewValue.Diagnostic.Reason = 'materialized_existing'), 'cold positive control');
      5, 6, 7: begin
        RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'missing_required_members')
          and (Length(NewValue.Diagnostic.MissingSignatures) = 1), 'missing required control');
        if Kind = 6 then RejectionCheck(NewValue.Diagnostic.MissingSignatures[0] = 'DATA', 'DATA absent')
        else RejectionCheck(NewValue.Diagnostic.MissingSignatures[0] = 'NAME', 'NAME absent/ignored');
        if Kind = 7 then RejectionCheck((Length(NewValue.Diagnostic.IgnoredSignatures) = 1)
          and (NewValue.Diagnostic.IgnoredSignatures[0] = 'NAME'), 'ignored provenance');
      end;
      8: RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'malformed_subrecord_header'), 'malformed framing control');
      9: RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'cold_record_budget'), 'compressed budget control');
      10: RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'decompression_failed'), 'invalid compression control');
      11: RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'native_parse_error'), 'later parse error control');
      12: RejectionCheck(not NewValue.Accepted and (NewValue.Diagnostic.Reason = 'native_init_exception:Exception'), 'ordinary exception control');
      13: RejectionCheck(NewValue.Accepted and (NewValue.Diagnostic.Reason = 'warm_existing'), 'warm dirty control');
    end;
    RejectionCheck(not NewValue.Diagnostic.RejectionContext.Available
      and not NewValue.Diagnostic.RejectionContext.HasMemberSignature
      and (NewValue.Diagnostic.RejectionContext.Stage = '')
      and (NewValue.Diagnostic.RejectionContext.Rule = '')
      and (NewValue.Diagnostic.RejectionContext.DefinitionClass = ''), 'other outcomes explicitly unavailable, not last successful member');
  end;
end;

procedure RejectionSuccessClears;
var
  Rejected, Succeeded: TReadRejectionObservation;
  Diagnostic: TwbReadMaterialization;
  Owner: IwbReadSetTestGraph;
  Graph: TReadSetGraph;
  Ref: IwbMainRecord;
begin
  ObserveRejection(1, True, Rejected);
  RejectionCheck(Rejected.Diagnostic.RejectionContext.Available, 'real prior refusal has context');
  Diagnostic := Rejected.Diagnostic;
  Owner := wbCreateReadSetTestGraph(False); Graph := (Owner as TObject) as TReadSetGraph;
  try
    Ref := MakeColdRecord(Graph, ColdPayload(True, True));
    Succeeded := Default(TReadRejectionObservation);
    Succeeded.Accepted := wbTryMaterializeExistingMembersWithContext(Ref, 4096, Diagnostic);
    Succeeded.Diagnostic := Diagnostic;
    TraceRejection('success-after-real-refusal', Succeeded);
    RejectionCheck(Succeeded.Accepted and not Diagnostic.RejectionContext.Available
      and (Diagnostic.RejectionContext.Rule = '') and not Diagnostic.RejectionContext.HasMemberSignature, 'new success clears real previous evidence');
    RejectionCheck(Rejected.Diagnostic.RejectionContext.Rule = 'after_load_callback', 'copied refusal survives source disposal and success');
  finally Ref := nil; Owner := nil; Graph := nil; end;
end;

procedure RejectionNested;
var
  OuterOwner, InnerOwner: IwbReadSetTestGraph;
  OuterGraph, InnerGraph: TReadSetGraph;
  OuterRec, InnerRec: TwbMainRecord;
  OuterRef, InnerRef: IwbMainRecord;
  InnerDef: IwbMainRecordDef;
  CallbackMember: IwbRecordMemberDef;
  OuterDiagnostic, InnerDiagnostic: TwbReadMaterialization;
  Calls: Integer;
  DidInner, OuterResult, InnerResult: Boolean;
begin
  OuterOwner := wbCreateReadSetTestGraph(False); InnerOwner := wbCreateReadSetTestGraph(False);
  OuterGraph := (OuterOwner as TObject) as TReadSetGraph; InnerGraph := (InnerOwner as TObject) as TReadSetGraph;
  try
    Calls := 0; DidInner := False; InnerResult := True;
    OuterRec := MakeColdRecord(OuterGraph, ColdPayload(False, True)); OuterRef := OuterRec;
    InnerDef := ColdDefinition;
    CallbackMember := wbString(StrToSignature('EDID'), 'Editor ID');
    CallbackMember := CallbackMember.SetAfterLoad(procedure(const Element: IwbElement) begin Inc(Calls); end);
    InnerDef := wbCreateReadSetRecordDef(StrToSignature('REFR'), 'Inner', nil,
      [CallbackMember, InnerDef.Members[0], InnerDef.Members[1]]);
    InnerRec := MakeColdRecord(InnerGraph, RejectionTextPayload(StrToSignature('EDID')) + ColdPayload(True, True), False, InnerDef); InnerRef := InnerRec;
    ReadRejectionTestBeforeValidate := procedure
      var SavedGuard: PwbReadInitGuard; SavedExecuting: TwbMainRecord;
      begin
        if DidInner then Exit;
        DidInner := True; SavedGuard := ReadInitGuard; SavedExecuting := ReadInitExecutingRecord;
        InnerResult := wbTryMaterializeExistingMembersWithContext(InnerRef, 4096, InnerDiagnostic);
        Writeln('NESTED inner=', InnerResult, ' rule=', InnerDiagnostic.RejectionContext.Rule,
          ' outerContext=', ReadInitGuard.RejectionContext.Available); Flush(Output);
        RejectionCheck((ReadInitGuard = SavedGuard) and (ReadInitExecutingRecord = SavedExecuting), 'inner restores exact outer scope');
        RejectionCheck(not ReadInitGuard.RejectionContext.Available, 'inner evidence not copied to outer');
        // A non-target executing record must never qualify for this guard.
        ReadInitExecutingRecord := InnerRec;
        try RejectionCheck(not wbReadMaterializationGuardActive, 'nested non-target not admitted');
        finally ReadInitExecutingRecord := SavedExecuting; end;
      end;
    try OuterResult := wbTryMaterializeExistingMembersWithContext(OuterRef, 4096, OuterDiagnostic);
    finally ReadRejectionTestBeforeValidate := nil; end;
    Writeln('NESTED outer=', OuterResult, ' reason=', OuterDiagnostic.Reason,
      ' context=', OuterDiagnostic.RejectionContext.Available, ' callbacks=', Calls); Flush(Output);
    RejectionCheck(DidInner and not InnerResult and InnerDiagnostic.RejectionContext.Available, 'real nested helper rejected');
    RejectionCheck(not OuterResult and (OuterDiagnostic.Reason = 'missing_required_members')
      and not OuterDiagnostic.RejectionContext.Available and (Calls = 0), 'outer retains only its own missing reason');
    RejectionCheck(not Assigned(ReadInitGuard) and not Assigned(ReadInitExecutingRecord), 'outer scope unwound');
  finally
    ReadRejectionTestBeforeValidate := nil;
    InnerRef := nil; OuterRef := nil; InnerRec := nil; OuterRec := nil;
    CallbackMember := nil; InnerDef := nil; InnerOwner := nil; OuterOwner := nil;
    InnerGraph := nil; OuterGraph := nil;
  end;
end;

function wbRunReadRejectionNativeTests(const Report: TProc<Exception, Pointer>): Integer;
var
  OldHeader: IwbValueDef;
  OldMode: TwbGameMode;
  OldSize, Failures: Integer;
  OldComplex: Boolean;
  Registry: TwbRecordDefEntries;
  References: TwbMainRecordDefs;
  Buckets: array[0..RecordDefHashMapSize - 1] of Integer;

  procedure Group(const Name: string; Kind: Integer; const Rule, ClassName, Signature: string);
  begin
    Writeln('CASE rejection-native/', Name); Flush(Output);
    // Match the qualifier runner: group dispatch is a direct call, not a
    // procedure-to-TProc conversion or a closure around a local routine.
    try
      case Kind of
        1..14: RejectionPair(Kind, Rule, ClassName, Signature);
        15: RejectionNested;
        16: RejectionSuccessClears;
        17: begin
          RejectionCheck((Length(Registry) = Length(wbRecordDefs)) and (Length(References) = Length(wbRefRecordDefs)), 'registry sizes');
          for var I := 0 to High(Registry) do
            RejectionCheck((Registry[I].rdeDef = wbRecordDefs[I].rdeDef)
              and (Registry[I].rdeSignature = wbRecordDefs[I].rdeSignature)
              and (Registry[I].rdeHash = wbRecordDefs[I].rdeHash)
              and (Registry[I].rdeNext = wbRecordDefs[I].rdeNext), 'registry entries');
          for var I := 0 to High(References) do RejectionCheck(References[I] = wbRefRecordDefs[I], 'reference registry');
          for var I := 0 to High(Buckets) do RejectionCheck(Buckets[I] = wbRecordDefHashMap[I], 'registry hash buckets');
        end;
      else
        raise Exception.Create('Unknown rejection native group');
      end;
      Writeln('PASS rejection-native/', Name);
    except
      on E: EAccessViolation do raise;
      on E: EInvalidPointer do raise;
      on E: Exception do begin Inc(Failures); Report(E, ExceptAddr); end;
    end;
  end;

begin
  Failures := 0;
  Registry := Copy(wbRecordDefs); References := Copy(wbRefRecordDefs);
  for var I := 0 to High(Buckets) do Buckets[I] := wbRecordDefHashMap[I];
  OldHeader := wbMainRecordHeader; OldMode := wbGameMode;
  OldSize := wbSizeOfMainRecordStruct; OldComplex := wbComplexFileFileID;
  // BOTH globals are established before even the first native graph/header.
  wbGameMode := gmSF1; wbComplexFileFileID := False;
  wbSizeOfMainRecordStruct := wbReadSetTestHeaderSize;
  try
    wbMainRecordHeader := wbInterface.wbStruct('Record Header', []);
    Group('eager EDID callback', 1, 'after_load_callback', 'TwbSubRecordDef', 'EDID');
    Group('eager FULL forward', 2, 'string_forward', 'TwbStringDef', 'FULL');
    Group('eager FULL formatter', 3, 'integer_formatter_class', 'TwbIntegerDef', 'FULL');
    for var K := 4 to 14 do begin
      var Kind := K;
      Group('fresh-pair-' + IntToStr(Kind), Kind, '', '', '');
    end;
    Group('nested target isolation', 15, '', '', '');
    Group('success clears prior refusal', 16, '', '', '');
    Group('registry unchanged', 17, '', '', '');
  finally
    // ObserveRejection/RejectionNested have already dropped graph/pins/refs.
    ReadRejectionTestBeforeValidate := nil;
    wbMainRecordHeader := OldHeader; wbGameMode := OldMode;
    wbSizeOfMainRecordStruct := OldSize; wbComplexFileFileID := OldComplex;
  end;
  Result := Failures;
end;
