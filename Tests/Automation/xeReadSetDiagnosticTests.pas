{ SOURCE-only pure summary cases. No native fixtures, wire projection or loader. }
unit xeReadSetDiagnosticTests;

interface

uses SysUtils;

function RunReadSetDiagnosticTests(const Report: TProc<Exception, Pointer>): Integer;

implementation

uses wbInterface, xeAutomationReadSetDiagnostics;

{$IFNDEF WB_READSET_DIAGNOSTIC_TESTS}
  {$MESSAGE FATAL 'Use the isolated ReadSetDiagnosticTests project'}
{$ENDIF}
{$R+}
{$Q+}
{$C+}

type
  TDiagnosticCase = procedure;

procedure Check(Value: Boolean; const MessageText: string);
begin
  if not Value then raise Exception.Create(MessageText);
end;

function Budget(Groups: Integer = 64; Samples: Integer = 4;
  Bytes: Int64 = 1048576): TReadSetDiagnosticBudget;
begin
  Result.MaxGroups := Groups;
  Result.MaxSamplesPerGroup := Samples;
  Result.MaxBytes := Bytes;
end;

function Context: TwbReadRejectionContext;
begin
  Result := Default(TwbReadRejectionContext);
  Result.Available := True;
  Result.MetadataComplete := True;
  Result.Stage := 'qualify';
  Result.Rule := 'callback';
  Result.DefinitionClass := 'TValue';
end;

function Key(const Reason: string): TReadSetDiagnosticKey;
begin
  Result := Default(TReadSetDiagnosticKey);
  Result.Population := rdpMaterialization;
  Result.State := rdsNone;
  Result.Reason := Reason;
  Result.Context := Context;
end;

procedure Observe(var S: TReadSetDiagnostics; const K: TReadSetDiagnosticKey;
  ID: Cardinal = 1; const Winner: string = 'winner.esm');
begin
  if K.Population = rdpMaterialization then
    ReadSetDiagnosticMaterialization(S, ID, Winner, K.Reason, K.Context)
  else
    ReadSetDiagnosticField(S, ID, Winner, K.State, K.FieldPath,
      K.Reason, K.Context);
end;

procedure Snapshot(const Name: string; const S: TReadSetDiagnostics);
var
  I, J: Integer;
begin
  { Bounded primitive observations precede assertions; capture stdout when run.
    No test writes to a shared temp directory or an implicit artifact path. }
  Writeln('OBS ', Name, ' total=', S.TotalEvents,
    ' materialization=', S.MaterializationEvents, ' missing=', S.MissingFieldEvents,
    ' unsupported=', S.UnsupportedFieldEvents, ' bytes=', S.AccountedBytes,
    ' groups=', Length(S.Groups), ' unrepresented=', S.UnrepresentedEvents,
    ' sampleUnrepresented=', S.SampleUnrepresentedEvents,
    ' traversal=', S.SelectedTraversalComplete, ' discovery=', S.SourceDiscoveryComplete,
    ' countsComplete=', S.CountsComplete, ' groupsComplete=', S.GroupsComplete,
    ' samplesComplete=', S.SamplesComplete, ' contextComplete=', S.ContextMetadataComplete,
    ' contextAvailable=', S.ContextAvailableEvents, ' contextUnavailable=', S.ContextUnavailableEvents,
    ' contextMetadataOmitted=', S.ContextMetadataOmittedEvents,
    ' groupLimit=', S.GroupLimitReached, ' sampleLimit=', S.SampleLimitReached,
    ' byteLimit=', S.MetadataByteLimitReached);
  for I := 0 to High(S.Groups) do begin
    Writeln('GROUP ', I, ' population=', Ord(S.Groups[I].Key.Population),
      ' state=', Ord(S.Groups[I].Key.State), ' reason=', S.Groups[I].Key.Reason,
      ' path=', S.Groups[I].Key.FieldPath,
      ' available=', S.Groups[I].Key.Context.Available,
      ' metadataComplete=', S.Groups[I].Key.Context.MetadataComplete,
      ' stage=', S.Groups[I].Key.Context.Stage, ' rule=', S.Groups[I].Key.Context.Rule,
      ' class=', S.Groups[I].Key.Context.DefinitionClass,
      ' hasSignature=', S.Groups[I].Key.Context.HasMemberSignature,
      ' count=', S.Groups[I].Count, ' sampleOmitted=', S.Groups[I].SampleUnrepresentedEvents);
    if S.Groups[I].Key.Context.HasMemberSignature then
      Writeln('SIGNATURE bytes=', Ord(S.Groups[I].Key.Context.MemberSignature[0]), ',',
        Ord(S.Groups[I].Key.Context.MemberSignature[1]), ',',
        Ord(S.Groups[I].Key.Context.MemberSignature[2]), ',',
        Ord(S.Groups[I].Key.Context.MemberSignature[3]));
    for J := 0 to High(S.Groups[I].Examples) do
      Writeln('EXAMPLE ', IntToHex(S.Groups[I].Examples[J].FormID, 8),
        ' winner=', S.Groups[I].Examples[J].WinnerFile,
        ' occurrences=', S.Groups[I].Examples[J].Occurrences);
  end;
  Flush(Output);
end;

procedure Conservation(const S: TReadSetDiagnostics);
var
  G: TReadSetDiagnosticGroup;
  E: TReadSetDiagnosticExample;
  Counts, Samples, GroupSamples, Bytes: Int64;
begin
  Counts := S.UnrepresentedEvents;
  Samples := S.UnrepresentedEvents;
  Bytes := 0;
  for G in S.Groups do begin
    Counts := ReadSetDiagnosticCheckedAdd(Counts, G.Count);
    GroupSamples := 0;
    Bytes := ReadSetDiagnosticCheckedAdd(Bytes, ReadSetDiagnosticGroupBytes(G.Key));
    for E in G.Examples do begin
      GroupSamples := ReadSetDiagnosticCheckedAdd(GroupSamples, E.Occurrences);
      Bytes := ReadSetDiagnosticCheckedAdd(Bytes, ReadSetDiagnosticExampleBytes(E.WinnerFile));
    end;
    Check(G.SampleUnrepresentedEvents = G.Count - GroupSamples, 'per-group sample conservation');
    Samples := ReadSetDiagnosticCheckedAdd(Samples, G.SampleUnrepresentedEvents);
    Check(Length(G.Examples) <= S.Budget.MaxSamplesPerGroup, 'sample cap');
  end;
  Check(Counts = S.TotalEvents, 'event conservation');
  Check(Samples = S.SampleUnrepresentedEvents, 'global sample conservation');
  Check(S.TotalEvents = S.MaterializationEvents + S.MissingFieldEvents + S.UnsupportedFieldEvents,
    'population conservation');
  Check(Bytes = S.AccountedBytes, 'descriptor accounting');
  Check(Bytes <= S.Budget.MaxBytes, 'byte cap');
  Check(Length(S.Groups) <= S.Budget.MaxGroups, 'shared group cap');
end;

procedure PopulationsAndContext;
var
  S, R: TReadSetDiagnostics;
  K: TReadSetDiagnosticKey;
  C, Saved: TwbReadRejectionContext;
begin
  ReadSetDiagnosticsInit(S, Budget);
  K := Key('generic'); Observe(S, K);
  K.Context.Stage := 'copy'; Observe(S, K);
  K := Key('generic'); K.Context.Rule := 'other'; Observe(S, K);
  K := Key('generic'); K.Context.DefinitionClass := 'TOther'; Observe(S, K);
  K := Key('generic'); K.Context.MetadataComplete := False; Observe(S, K);
  K := Key('generic'); K.Context.HasMemberSignature := True;
  K.Context.MemberSignature := 'NAME'; Observe(S, K);
  K.Context.MemberSignature := 'DATA'; Observe(S, K);
  K := Key('generic'); K.Context.Available := False; Observe(S, K);
  K := Key('generic'); K.Context := Default(TwbReadRejectionContext); Observe(S, K);
  C := Context; Saved := C;
  ReadSetDiagnosticField(S, 2, 'w.esm', rdsMissing, 'NAME', '', C);
  ReadSetDiagnosticField(S, 2, 'w.esm', rdsUnsupported, 'NAME', '', C);
  ReadSetDiagnosticField(S, 2, 'w.esm', rdsMissing, 'DATA', '', C);
  ReadSetDiagnosticField(S, 2, 'w.esm', rdsCopied, 'NAME', 'not a failure', C);
  R := ReadSetDiagnosticsFinalise(S, True, False);
  Snapshot('populations-context', R);
  Check(R.TotalEvents = 12, 'copied must not be an event');
  Check(R.MaterializationEvents = 9, 'materialization independent of fields');
  Check((R.MissingFieldEvents = 2) and (R.UnsupportedFieldEvents = 1), 'field totals');
  Check(Length(R.Groups) = 12, 'full primitive tuple separates keys');
  Check((R.ContextAvailableEvents = 10) and (R.ContextUnavailableEvents = 2) and
    (R.ContextMetadataOmittedEvents = 2), 'context counters');
  Check(not R.ContextMetadataComplete, 'incomplete/unavailable context remains explicit');
  Check((C.Stage = Saved.Stage) and (C.Rule = Saved.Rule) and
    (C.DefinitionClass = Saved.DefinitionClass) and (C.Available = Saved.Available) and
    (C.MetadataComplete = Saved.MetadataComplete) and
    (C.HasMemberSignature = Saved.HasMemberSignature) and
    (C.MemberSignature[0] = Saved.MemberSignature[0]) and
    (C.MemberSignature[1] = Saved.MemberSignature[1]) and
    (C.MemberSignature[2] = Saved.MemberSignature[2]) and
    (C.MemberSignature[3] = Saved.MemberSignature[3]), 'input context unchanged');
  Check(R.GroupsComplete and R.CountsComplete and not R.SourceDiscoveryComplete, 'independent coverage');
  Conservation(R);
end;

procedure FirstSeenSharedCap;
var
  S, R: TReadSetDiagnostics;
  A, B: TReadSetDiagnosticKey;
begin
  ReadSetDiagnosticsInit(S, Budget(1));
  A := Key('A'); B := Key('B');
  B.Population := rdpField; B.State := rdsMissing; B.FieldPath := 'DATA';
  Observe(S, A); Observe(S, B); Observe(S, A);
  R := ReadSetDiagnosticsFinalise(S, True, True);
  Snapshot('A-B-A-cap', R);
  Check((R.TotalEvents = 3) and (R.UnrepresentedEvents = 1), 'unrepresented is events');
  Check((Length(R.Groups) = 1) and (R.Groups[0].Count = 2), 'existing A increments at cap');
  Check(not R.GroupsComplete and R.CountsComplete, 'counts are not category coverage');
  Conservation(R);
  ReadSetDiagnosticsInit(S, Budget(1));
  Observe(S, B); Observe(S, A); Observe(S, A);
  R := ReadSetDiagnosticsFinalise(S, True, True);
  Snapshot('B-A-A-cap', R);
  Check((R.Groups[0].Key.Reason = 'B') and (R.UnrepresentedEvents = 2),
    'overflow selection is first-seen, not arbitrary-order invariant');
  Conservation(R);
end;

procedure LowestExamples;
var
  S, R: TReadSetDiagnostics;
  K: TReadSetDiagnosticKey;
begin
  ReadSetDiagnosticsInit(S, Budget(64, 2)); K := Key('A');
  Observe(S, K, 9); Observe(S, K, 9);
  Observe(S, K, 3, 'z.esm'); Observe(S, K, 3, 'A.esm');
  Observe(S, K, 3, 'A.esm'); Observe(S, K, 1); Observe(S, K, 1);
  R := ReadSetDiagnosticsFinalise(S, True, True);
  Snapshot('lowest-examples', R);
  Check(R.Groups[0].Count = 7, 'all group occurrences');
  Check((R.Groups[0].Examples[0].FormID = 1) and
    (R.Groups[0].Examples[0].Occurrences = 2), 'lowest full ID retained with duplicates');
  Check((R.Groups[0].Examples[1].WinnerFile = 'A.esm') and
    (R.Groups[0].Examples[1].Occurrences = 2), 'ordinal winner tie break');
  Check(R.SampleUnrepresentedEvents = 3, 'evicted occurrences omitted as events');
  Check(R.GroupsComplete and not R.SamplesComplete, 'sample cap not category cap');
  Conservation(R);
end;

procedure ExactByteBoundaries;
var
  S, R: TReadSetDiagnostics;
  K: TReadSetDiagnosticKey;
  G, E: Int64;
begin
  K := Key('A'); G := ReadSetDiagnosticGroupBytes(K);
  E := ReadSetDiagnosticExampleBytes('w.esm');
  ReadSetDiagnosticsInit(S, Budget(64, 4, G + E)); Observe(S, K, 1, 'w.esm');
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('exact-group-example', R);
  Check((R.AccountedBytes = G + E) and R.SamplesComplete, 'exact byte boundary'); Conservation(R);
  ReadSetDiagnosticsInit(S, Budget(64, 4, G + E - 1)); Observe(S, K, 1, 'w.esm');
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('one-byte-short-example', R);
  Check(R.GroupsComplete and not R.SamplesComplete and (R.AccountedBytes = G), 'sample-only byte omission');
  Conservation(R);
  ReadSetDiagnosticsInit(S, Budget(64, 4, G)); Observe(S, K);
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('exact-group', R);
  Check((Length(R.Groups) = 1) and (R.SampleUnrepresentedEvents = 1), 'group exact budget'); Conservation(R);
  ReadSetDiagnosticsInit(S, Budget(64, 4, G - 1)); Observe(S, K);
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('one-byte-short-group', R);
  Check((Length(R.Groups) = 0) and (R.UnrepresentedEvents = 1), 'no truncated key'); Conservation(R);
  ReadSetDiagnosticsInit(S, Budget(64, 4, 1)); Observe(S, K);
  R := ReadSetDiagnosticsFinalise(S, False, True); Snapshot('tiny-partial', R);
  Check((R.TotalEvents = 1) and not R.CountsComplete, 'partial prefix survives tiny budget'); Conservation(R);
end;

procedure Utf8AndLongMetadata;
var
  S, R: TReadSetDiagnostics;
  K: TReadSetDiagnosticKey;
  Wide, LongText: string;
begin
  Wide := #$4E2D#$D83D#$DE00; { 3-byte scalar + 4-byte surrogate pair }
  Writeln('OBS utf8 wideBytes=', ReadSetDiagnosticUtf8Bytes(Wide),
    ' unpairedBytes=', ReadSetDiagnosticUtf8Bytes(#$D800),
    ' exampleBytes=', ReadSetDiagnosticExampleBytes(Wide)); Flush(Output);
  Check(ReadSetDiagnosticUtf8Bytes(Wide) = 7, 'UTF8 not UTF16 length');
  Check(ReadSetDiagnosticUtf8Bytes(#$D800) = 3, 'unpaired surrogate replacement width');
  Check(ReadSetDiagnosticExampleBytes(Wide) = 27, '20 fixed sample bytes plus UTF8');
  K := Key(''); K.Context := Default(TwbReadRejectionContext);
  Writeln('OBS empty-group bytes=', ReadSetDiagnosticGroupBytes(K)); Flush(Output);
  Check(ReadSetDiagnosticGroupBytes(K) = 53, 'explicit descriptor formula');
  K.Context.HasMemberSignature := True;
  Writeln('OBS signed-empty-group bytes=', ReadSetDiagnosticGroupBytes(K)); Flush(Output);
  Check(ReadSetDiagnosticGroupBytes(K) = 57, 'optional four-byte signature');
  LongText := StringOfChar('x', 65536) + Wide;
  K := Key(LongText); ReadSetDiagnosticsInit(S, Budget(64, 4, 64)); Observe(S, K);
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('long-metadata-not-retained', R);
  Check((Length(R.Groups) = 0) and (R.TotalEvents = 1), 'long key is neither retained nor shortened');
  Check(K.Reason = LongText, 'base primitive unchanged'); Conservation(R);
end;

procedure CompletionAndOwnership;
var
  S, R, T: TReadSetDiagnostics;
  K: TReadSetDiagnosticKey;
begin
  ReadSetDiagnosticsInit(S, Budget);
  R := ReadSetDiagnosticsFinalise(S, False, False); Snapshot('empty-incomplete', R);
  Check(not R.CountsComplete and not R.SelectedTraversalComplete and
    not R.SourceDiscoveryComplete, 'zero cannot imply completion');
  R := ReadSetDiagnosticsFinalise(S, True, False); Snapshot('empty-complete-selected', R);
  Check(R.CountsComplete and R.SelectedTraversalComplete and
    not R.SourceDiscoveryComplete, 'source discovery stays independent');
  K := Key('A'); Observe(S, K);
  R := ReadSetDiagnosticsFinalise(S, False, True); Snapshot('partial-prefix', R);
  Check(not R.CountsComplete and (R.TotalEvents = 1), 'early return has prefix counts');
  R.Groups[0].Key.Reason := 'changed output';
  R.Groups[0].Examples[0].Occurrences := 99;
  T := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('owned-result', T);
  Check((T.Groups[0].Key.Reason = 'A') and
    (T.Groups[0].Examples[0].Occurrences = 1), 'result arrays do not alias accumulator');
  Conservation(T);
end;

procedure ReorderedProjection;
var
  S, T, R, U: TReadSetDiagnostics;
  A, B: TReadSetDiagnosticKey;
  I, J: Integer;
begin
  ReadSetDiagnosticsInit(S, Budget); ReadSetDiagnosticsInit(T, Budget);
  A := Key('z'); B := Key('A');
  Observe(S, A, 9); Observe(S, B, 2); Observe(S, A, 1); Observe(S, A, 1);
  Observe(T, A, 1); Observe(T, A, 1); Observe(T, A, 9); Observe(T, B, 2);
  R := ReadSetDiagnosticsFinalise(S, True, True);
  U := ReadSetDiagnosticsFinalise(T, True, True);
  Snapshot('permutation-one', R); Snapshot('permutation-two', U);
  Check(R.Groups[0].Key.Reason = 'A', 'ordinal group projection');
  Check(Length(R.Groups) = Length(U.Groups), 'same groups');
  for I := 0 to High(R.Groups) do begin
    Check(ReadSetDiagnosticCompareKeys(R.Groups[I].Key, U.Groups[I].Key) = 0, 'same key');
    Check(R.Groups[I].Count = U.Groups[I].Count, 'same counts');
    Check(Length(R.Groups[I].Examples) = Length(U.Groups[I].Examples), 'same examples');
    for J := 0 to High(R.Groups[I].Examples) do
      Check((R.Groups[I].Examples[J].FormID = U.Groups[I].Examples[J].FormID) and
        (R.Groups[I].Examples[J].WinnerFile = U.Groups[I].Examples[J].WinnerFile) and
        (R.Groups[I].Examples[J].Occurrences = U.Groups[I].Examples[J].Occurrences), 'same example occurrences');
  end;
  Conservation(R); Conservation(U);
end;

procedure InvalidBudgetsAndOverflow;
var
  S: TReadSetDiagnostics;
  B: TReadSetDiagnosticBudget;
  K: TReadSetDiagnosticKey;
  I: Integer;
  Raised: Boolean;
begin
  for I := 0 to 6 do begin
    B := Budget;
    case I of
      0: B.MaxGroups := 0;
      1: B.MaxGroups := 65;
      2: B.MaxSamplesPerGroup := 0;
      3: B.MaxSamplesPerGroup := 5;
      4: B.MaxBytes := 0;
      5: B.MaxBytes := -1;
      6: B.MaxGroups := -1;
    end;
    Raised := False;
    try ReadSetDiagnosticsInit(S, B);
    except on E: EReadSetDiagnosticBudget do Raised := True; end;
    Writeln('OBS invalid-budget case=', I, ' rejected=', Raised); Flush(Output);
    Check(Raised, 'invalid budget rejected');
  end;
  Writeln('OBS exact-int64-boundary=', ReadSetDiagnosticCheckedAdd(High(Int64) - 1, 1)); Flush(Output);
  Check(ReadSetDiagnosticCheckedAdd(High(Int64) - 1, 1) = High(Int64), 'exact Int64 boundary');
  Raised := False;
  try ReadSetDiagnosticCheckedAdd(High(Int64), 1);
  except on E: EReadSetDiagnosticOverflow do Raised := True; end;
  Writeln('OBS arithmetic-overflow rejected=', Raised); Flush(Output);
  Check(Raised, 'explicit overflow, not wrap');
  ReadSetDiagnosticsInit(S, Budget); K := Key('A'); Observe(S, K);
  { Test-only fabricated near-boundary state; not an observed native event. }
  S.TotalEvents := High(Int64);
  Raised := False;
  try Observe(S, K);
  except on E: EReadSetDiagnosticOverflow do Raised := True; end;
  Snapshot('fabricated-counter-overflow', S);
  Check(Raised and (S.MaterializationEvents = 1) and (S.Groups[0].Count = 1),
    'counter preflight rejects without partial update');
end;

procedure DisabledAndAbsentSignature;
var
  S, R: TReadSetDiagnostics;
  A, B: TReadSetDiagnosticKey;
begin
  S := Default(TReadSetDiagnostics);
  A := Key('A');
  Observe(S, A);
  ReadSetDiagnosticField(S, 1, '', rdsNone, '', '', A.Context);
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('disabled', R);
  Check(not R.Enabled and (R.TotalEvents = 0) and (Length(R.Groups) = 0),
    'disabled channel ignores event inputs and has no storage');
  A.Context.MemberSignature := 'NAME';
  B := A; B.Context.MemberSignature := 'DATA';
  Check(ReadSetDiagnosticCompareKeys(A, B) = 0, 'absent signature bytes are not a value');
  B.Context.HasMemberSignature := True;
  B.Context.MemberSignature := #0#0#0#0;
  Check(ReadSetDiagnosticCompareKeys(A, B) <> 0, 'absent and present zero signature differ');
  ReadSetDiagnosticsInit(S, Budget); Observe(S, A); Observe(S, B);
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('signature-presence', R);
  Check(Length(R.Groups) = 2, 'signature presence is a key component'); Conservation(R);
end;

procedure HardCapsAndByteReplacement;
var
  S, R: TReadSetDiagnostics;
  K: TReadSetDiagnosticKey;
  I: Integer;
  G, E: Int64;
begin
  ReadSetDiagnosticsInit(S, Budget(64, 4));
  for I := 1 to 65 do begin
    K := Key(IntToStr(I)); Observe(S, K, Cardinal(I));
  end;
  K := Key('1'); Observe(S, K);
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('hard-64-groups', R);
  Check((Length(R.Groups) = 64) and (R.TotalEvents = 66) and
    (R.UnrepresentedEvents = 1) and R.GroupLimitReached, 'policy group maximum');
  Conservation(R);
  ReadSetDiagnosticsInit(S, Budget(64, 4)); K := Key('A');
  for I := 5 downto 1 do Observe(S, K, Cardinal(I));
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('hard-four-samples', R);
  Check((Length(R.Groups[0].Examples) = 4) and
    (R.Groups[0].Examples[0].FormID = 1) and
    (R.Groups[0].Examples[3].FormID = 4) and
    (R.SampleUnrepresentedEvents = 1), 'policy sample maximum'); Conservation(R);
  G := ReadSetDiagnosticGroupBytes(K); E := ReadSetDiagnosticExampleBytes('w.esm');
  ReadSetDiagnosticsInit(S, Budget(1, 1, G + E));
  Observe(S, K, 9, 'w.esm'); Observe(S, K, 1, 'w.esm'); Observe(S, K, 1, 'w.esm');
  R := ReadSetDiagnosticsFinalise(S, True, True); Snapshot('replacement-byte-credit', R);
  Check((R.AccountedBytes = G + E) and
    (R.Groups[0].Examples[0].FormID = 1) and
    (R.Groups[0].Examples[0].Occurrences = 2), 'replacement credits evicted bytes');
  Check((R.SampleUnrepresentedEvents = 1) and not R.MetadataByteLimitReached,
    'only event sample cap, not byte overflow'); Conservation(R);
end;

function RunReadSetDiagnosticTests(const Report: TProc<Exception, Pointer>): Integer;
const
  Cases: array[0..9] of TDiagnosticCase = (PopulationsAndContext, FirstSeenSharedCap,
    LowestExamples, ExactByteBoundaries, Utf8AndLongMetadata, CompletionAndOwnership,
    ReorderedProjection, InvalidBudgetsAndOverflow, DisabledAndAbsentSignature,
    HardCapsAndByteReplacement);
var
  I: Integer;
begin
  Result := 0;
  for I := Low(Cases) to High(Cases) do
    try
      Cases[I]();
      Writeln('PASS pure diagnostic case ', I);
    except
      on E: Exception do begin
        Inc(Result);
        Report(E, ExceptAddr);
      end;
    end;
end;

end.
