{ Owned, bounded metadata for events already committed by a caller. This unit
  does not discover records or infer events from reason text. It is independent
  of ReadSet/Measurement, their row layouts and the netstrings-v1 encoder. }
unit xeAutomationReadSetDiagnostics;

interface

uses SysUtils, wbInterface;

const
  ReadSetDiagnosticProfile = 'owned-rejection-summary-v1';
  ReadSetDiagnosticMaxGroups = 64;
  ReadSetDiagnosticMaxSamples = 4;

type
  EReadSetDiagnosticBudget = class(Exception);
  EReadSetDiagnosticOverflow = class(Exception);

  TReadSetDiagnosticBudget = record
    MaxGroups, MaxSamplesPerGroup: Integer;
    MaxBytes: Int64;
  end;

  TReadSetDiagnosticPopulation = (rdpMaterialization, rdpField);
  TReadSetDiagnosticState = (rdsNone, rdsCopied, rdsMissing, rdsUnsupported);

  TReadSetDiagnosticKey = record
    Population: TReadSetDiagnosticPopulation;
    State: TReadSetDiagnosticState;
    FieldPath, Reason: string;
    Context: TwbReadRejectionContext;
  end;

  TReadSetDiagnosticExample = record
    FormID: Cardinal;
    WinnerFile: string;
    Occurrences: Int64;
  end;

  TReadSetDiagnosticGroup = record
    Key: TReadSetDiagnosticKey;
    Count, SampleUnrepresentedEvents: Int64;
    Examples: TArray<TReadSetDiagnosticExample>;
  end;

  { Default(record) is a disabled channel, with no arrays allocated. Only call
    Init when diagnostics are enabled and their external options are validated.
    Treat fields as read-only outside these procedures. Derived coverage and
    sample-omission fields are populated by Finalise, not by the accumulator. }
  TReadSetDiagnostics = record
    Enabled: Boolean;
    Budget: TReadSetDiagnosticBudget;
    TotalEvents, MaterializationEvents, MissingFieldEvents,
      UnsupportedFieldEvents: Int64;
    ContextAvailableEvents, ContextUnavailableEvents,
      ContextMetadataOmittedEvents: Int64;
    AccountedBytes, UnrepresentedEvents, SampleUnrepresentedEvents: Int64;
    SelectedTraversalComplete, SourceDiscoveryComplete: Boolean;
    CountsComplete, GroupsComplete, SamplesComplete,
      ContextMetadataComplete: Boolean;
    GroupLimitReached, SampleLimitReached, MetadataByteLimitReached: Boolean;
    Groups: TArray<TReadSetDiagnosticGroup>;
  end;

{ These account a logical descriptor, not Delphi heap or serialized JSON bytes.
  No UTF8 byte array or concatenated category key is constructed. }
function ReadSetDiagnosticCheckedAdd(A, B: Int64): Int64;
function ReadSetDiagnosticUtf8Bytes(const Text: string): Int64;
function ReadSetDiagnosticGroupBytes(const Key: TReadSetDiagnosticKey): Int64;
function ReadSetDiagnosticExampleBytes(const WinnerFile: string): Int64;
function ReadSetDiagnosticCompareKeys(const A, B: TReadSetDiagnosticKey): Integer;

procedure ReadSetDiagnosticsInit(var Summary: TReadSetDiagnostics;
  const Budget: TReadSetDiagnosticBudget);
procedure ReadSetDiagnosticMaterialization(var Summary: TReadSetDiagnostics;
  FormID: Cardinal; const WinnerFile, Reason: string;
  const Context: TwbReadRejectionContext);
procedure ReadSetDiagnosticField(var Summary: TReadSetDiagnostics;
  FormID: Cardinal; const WinnerFile: string; State: TReadSetDiagnosticState;
  const FieldPath, Reason: string; const Context: TwbReadRejectionContext);
function ReadSetDiagnosticsFinalise(const Summary: TReadSetDiagnostics;
  SelectedTraversalComplete, SourceDiscoveryComplete: Boolean): TReadSetDiagnostics;

implementation

function ReadSetDiagnosticCheckedAdd(A, B: Int64): Int64;
begin
  if (A < 0) or (B < 0) then
    raise EReadSetDiagnosticOverflow.Create('Negative diagnostic accounting operand');
  if A > High(Int64) - B then
    raise EReadSetDiagnosticOverflow.Create('Nonnegative diagnostic Int64 overflow');
  Result := A + B;
end;

function ReadSetDiagnosticUtf8Bytes(const Text: string): Int64;
var
  I, N, Width: Integer;
  Ch: Word;
begin
  Result := 0;
  I := 1;
  N := Length(Text);
  while I <= N do begin
    Ch := Ord(Text[I]);
    Width := 1;
    if Ch > $7F then Width := 2;
    if Ch > $7FF then Width := 3;
    if (Ch >= $D800) and (Ch <= $DBFF) and (I < N) then
      if (Ord(Text[I + 1]) >= $DC00) and (Ord(Text[I + 1]) <= $DFFF) then begin
        Width := 4;
        Inc(I);
      end;
    { An unpaired surrogate accounts as the three-byte replacement scalar.
      The original UTF16 string stays exact in the key; it is never rewritten. }
    Result := ReadSetDiagnosticCheckedAdd(Result, Width);
    if I = N then Break;
    Inc(I);
  end;
end;

function ReadSetDiagnosticGroupBytes(const Key: TReadSetDiagnosticKey): Int64;
begin
  { 8 count + 1 population + 1 state + 3 context flags + 5*8 string lengths.
    Signature contributes 4 only when present. Root/derived control scalars and
    array bookkeeping do not enter this declared variable-descriptor budget. }
  Result := 53;
  if Key.Context.HasMemberSignature then Inc(Result, 4);
  Result := ReadSetDiagnosticCheckedAdd(Result, ReadSetDiagnosticUtf8Bytes(Key.FieldPath));
  Result := ReadSetDiagnosticCheckedAdd(Result, ReadSetDiagnosticUtf8Bytes(Key.Reason));
  Result := ReadSetDiagnosticCheckedAdd(Result, ReadSetDiagnosticUtf8Bytes(Key.Context.Stage));
  Result := ReadSetDiagnosticCheckedAdd(Result, ReadSetDiagnosticUtf8Bytes(Key.Context.Rule));
  Result := ReadSetDiagnosticCheckedAdd(Result, ReadSetDiagnosticUtf8Bytes(Key.Context.DefinitionClass));
end;

function ReadSetDiagnosticExampleBytes(const WinnerFile: string): Int64;
begin
  { 4 full ID + 8 occurrences + 8 UTF8 string length + UTF8 filename. }
  Result := ReadSetDiagnosticCheckedAdd(20, ReadSetDiagnosticUtf8Bytes(WinnerFile));
end;

function OrdinalText(const A, B: string): Integer;
var
  I, N: Integer;
begin
  N := Length(A);
  if Length(B) < N then N := Length(B);
  for I := 1 to N do begin
    if Ord(A[I]) < Ord(B[I]) then Exit(-1);
    if Ord(A[I]) > Ord(B[I]) then Exit(1);
  end;
  Result := 0;
  if Length(A) < Length(B) then Result := -1;
  if Length(A) > Length(B) then Result := 1;
end;

function ReadSetDiagnosticCompareKeys(const A, B: TReadSetDiagnosticKey): Integer;
var
  I: Integer;
begin
  Result := Ord(A.Population) - Ord(B.Population); if Result <> 0 then Exit;
  Result := Ord(A.State) - Ord(B.State); if Result <> 0 then Exit;
  Result := OrdinalText(A.FieldPath, B.FieldPath); if Result <> 0 then Exit;
  Result := OrdinalText(A.Reason, B.Reason); if Result <> 0 then Exit;
  Result := Ord(A.Context.Available) - Ord(B.Context.Available); if Result <> 0 then Exit;
  Result := Ord(A.Context.MetadataComplete) - Ord(B.Context.MetadataComplete); if Result <> 0 then Exit;
  Result := OrdinalText(A.Context.Stage, B.Context.Stage); if Result <> 0 then Exit;
  Result := OrdinalText(A.Context.Rule, B.Context.Rule); if Result <> 0 then Exit;
  Result := OrdinalText(A.Context.DefinitionClass, B.Context.DefinitionClass); if Result <> 0 then Exit;
  Result := Ord(A.Context.HasMemberSignature) - Ord(B.Context.HasMemberSignature);
  if (Result <> 0) or not A.Context.HasMemberSignature then Exit;
  for I := Low(A.Context.MemberSignature) to High(A.Context.MemberSignature) do begin
    Result := Ord(A.Context.MemberSignature[I]) - Ord(B.Context.MemberSignature[I]);
    if Result <> 0 then Exit;
  end;
end;

procedure ReadSetDiagnosticsInit(var Summary: TReadSetDiagnostics;
  const Budget: TReadSetDiagnosticBudget);
var
  Requested: TReadSetDiagnosticBudget;
begin
  if (Budget.MaxGroups < 1) or (Budget.MaxGroups > ReadSetDiagnosticMaxGroups) or
    (Budget.MaxSamplesPerGroup < 1) or
    (Budget.MaxSamplesPerGroup > ReadSetDiagnosticMaxSamples) or (Budget.MaxBytes < 1) then
    raise EReadSetDiagnosticBudget.Create('Invalid diagnostic retention budget');
  Requested := Budget; { Also permits explicit reinitialisation with Summary.Budget. }
  Summary := Default(TReadSetDiagnostics);
  Summary.Enabled := True;
  Summary.Budget := Requested;
end;

function CompareExample(FormID: Cardinal; const WinnerFile: string;
  const Example: TReadSetDiagnosticExample): Integer;
begin
  if FormID < Example.FormID then Exit(-1);
  if FormID > Example.FormID then Exit(1);
  Result := OrdinalText(WinnerFile, Example.WinnerFile);
end;

procedure RetainExample(var Summary: TReadSetDiagnostics; GroupIndex: Integer;
  FormID: Cardinal; const WinnerFile: string);
var
  I, N, Position: Integer;
  Bytes, Credit, NextBytes: Int64;
begin
  N := Length(Summary.Groups[GroupIndex].Examples);
  Position := N;
  for I := 0 to N - 1 do begin
    if CompareExample(FormID, WinnerFile, Summary.Groups[GroupIndex].Examples[I]) = 0 then begin
      Summary.Groups[GroupIndex].Examples[I].Occurrences := ReadSetDiagnosticCheckedAdd(
        Summary.Groups[GroupIndex].Examples[I].Occurrences, 1);
      Exit;
    end;
    if (Position = N) and
      (CompareExample(FormID, WinnerFile, Summary.Groups[GroupIndex].Examples[I]) < 0) then
      Position := I;
  end;

  Credit := 0;
  if N = Summary.Budget.MaxSamplesPerGroup then begin
    Summary.SampleLimitReached := True;
    if Position = N then Exit;
    Credit := ReadSetDiagnosticExampleBytes(Summary.Groups[GroupIndex].Examples[N - 1].WinnerFile);
  end;
  Bytes := ReadSetDiagnosticExampleBytes(WinnerFile);
  { Subtraction is safe for owned, accounted descriptors; no allocation, key
    copy or resize happens until the prospective accounting is checked. }
  if Bytes > Summary.Budget.MaxBytes - (Summary.AccountedBytes - Credit) then begin
    Summary.MetadataByteLimitReached := True;
    Exit;
  end;
  NextBytes := ReadSetDiagnosticCheckedAdd(Summary.AccountedBytes - Credit, Bytes);
  if N < Summary.Budget.MaxSamplesPerGroup then begin
    SetLength(Summary.Groups[GroupIndex].Examples, N + 1);
    Inc(N);
  end;
  for I := N - 1 downto Position + 1 do
    Summary.Groups[GroupIndex].Examples[I] := Summary.Groups[GroupIndex].Examples[I - 1];
  Summary.Groups[GroupIndex].Examples[Position].FormID := FormID;
  Summary.Groups[GroupIndex].Examples[Position].WinnerFile := WinnerFile;
  Summary.Groups[GroupIndex].Examples[Position].Occurrences := 1;
  Summary.AccountedBytes := NextBytes;
end;

procedure ObserveEvent(var Summary: TReadSetDiagnostics;
  const Key: TReadSetDiagnosticKey; FormID: Cardinal; const WinnerFile: string);
var
  I, GroupIndex: Integer;
  NextTotal, NextPopulation, NextAvailability, NextOmitted,
    NextGroupCount, NextUnrepresented, Bytes, NextBytes: Int64;
begin
  if not Summary.Enabled then Exit;
  { Counter overflow is a programming/representation failure, not a retention
    omission or a base owned_budget condition. No native exceptions are caught.
    Preflight counters before publishing any changed count. }
  NextTotal := ReadSetDiagnosticCheckedAdd(Summary.TotalEvents, 1);
  case Key.Population of
    rdpMaterialization: NextPopulation := ReadSetDiagnosticCheckedAdd(Summary.MaterializationEvents, 1);
    rdpField:
      if Key.State = rdsMissing then
        NextPopulation := ReadSetDiagnosticCheckedAdd(Summary.MissingFieldEvents, 1)
      else
        NextPopulation := ReadSetDiagnosticCheckedAdd(Summary.UnsupportedFieldEvents, 1);
  else
    raise EArgumentException.Create('Invalid diagnostic population');
  end;
  if Key.Context.Available then
    NextAvailability := ReadSetDiagnosticCheckedAdd(Summary.ContextAvailableEvents, 1)
  else
    NextAvailability := ReadSetDiagnosticCheckedAdd(Summary.ContextUnavailableEvents, 1);
  NextOmitted := Summary.ContextMetadataOmittedEvents;
  if not Key.Context.MetadataComplete then
    NextOmitted := ReadSetDiagnosticCheckedAdd(NextOmitted, 1);

  GroupIndex := -1;
  for I := 0 to High(Summary.Groups) do
    if ReadSetDiagnosticCompareKeys(Summary.Groups[I].Key, Key) = 0 then begin
      GroupIndex := I;
      Break;
    end;
  NextGroupCount := 1;
  if GroupIndex >= 0 then
    NextGroupCount := ReadSetDiagnosticCheckedAdd(Summary.Groups[GroupIndex].Count, 1);
  NextUnrepresented := Summary.UnrepresentedEvents;
  NextBytes := Summary.AccountedBytes;
  if GroupIndex < 0 then begin
    if Length(Summary.Groups) = Summary.Budget.MaxGroups then
      Summary.GroupLimitReached := True
    else begin
      Bytes := ReadSetDiagnosticGroupBytes(Key);
      if Bytes > Summary.Budget.MaxBytes - Summary.AccountedBytes then
        Summary.MetadataByteLimitReached := True
      else begin
        NextBytes := ReadSetDiagnosticCheckedAdd(Summary.AccountedBytes, Bytes);
        GroupIndex := Length(Summary.Groups);
        SetLength(Summary.Groups, GroupIndex + 1);
        Summary.Groups[GroupIndex] := Default(TReadSetDiagnosticGroup);
        Summary.Groups[GroupIndex].Key := Key;
        Summary.AccountedBytes := NextBytes;
      end;
    end;
    if GroupIndex < 0 then
      NextUnrepresented := ReadSetDiagnosticCheckedAdd(NextUnrepresented, 1);
  end;

  Summary.TotalEvents := NextTotal;
  if Key.Population = rdpMaterialization then Summary.MaterializationEvents := NextPopulation
  else if Key.State = rdsMissing then Summary.MissingFieldEvents := NextPopulation
  else Summary.UnsupportedFieldEvents := NextPopulation;
  if Key.Context.Available then Summary.ContextAvailableEvents := NextAvailability
  else Summary.ContextUnavailableEvents := NextAvailability;
  Summary.ContextMetadataOmittedEvents := NextOmitted;
  Summary.UnrepresentedEvents := NextUnrepresented;
  if GroupIndex >= 0 then begin
    Summary.Groups[GroupIndex].Count := NextGroupCount;
    RetainExample(Summary, GroupIndex, FormID, WinnerFile);
  end;
end;

procedure ReadSetDiagnosticMaterialization(var Summary: TReadSetDiagnostics;
  FormID: Cardinal; const WinnerFile, Reason: string;
  const Context: TwbReadRejectionContext);
var
  Key: TReadSetDiagnosticKey;
begin
  if not Summary.Enabled then Exit;
  Key := Default(TReadSetDiagnosticKey);
  Key.Population := rdpMaterialization;
  Key.State := rdsNone;
  Key.Reason := Reason;
  Key.Context := Context;
  ObserveEvent(Summary, Key, FormID, WinnerFile);
end;

procedure ReadSetDiagnosticField(var Summary: TReadSetDiagnostics;
  FormID: Cardinal; const WinnerFile: string; State: TReadSetDiagnosticState;
  const FieldPath, Reason: string; const Context: TwbReadRejectionContext);
var
  Key: TReadSetDiagnosticKey;
begin
  if not Summary.Enabled or (State = rdsCopied) then Exit;
  if not (State in [rdsMissing, rdsUnsupported]) then
    raise EArgumentException.Create('A field event must be missing or unsupported');
  Key := Default(TReadSetDiagnosticKey);
  Key.Population := rdpField;
  Key.State := State;
  Key.FieldPath := FieldPath;
  Key.Reason := Reason; { Empty reasons remain exact and valid. }
  Key.Context := Context;
  ObserveEvent(Summary, Key, FormID, WinnerFile);
end;

function ReadSetDiagnosticsFinalise(const Summary: TReadSetDiagnostics;
  SelectedTraversalComplete, SourceDiscoveryComplete: Boolean): TReadSetDiagnostics;
var
  I, J: Integer;
  RepresentedSamples: Int64;
  Group: TReadSetDiagnosticGroup;
begin
  Result := Summary;
  if not Summary.Enabled then Exit;
  { A finalised result owns its bounded arrays. Sorting or editing it cannot
    mutate an accumulator still used by a caller after a prefix snapshot. }
  Result.Groups := Copy(Summary.Groups, 0, Length(Summary.Groups));
  Result.SampleUnrepresentedEvents := Result.UnrepresentedEvents;
  for I := 0 to High(Result.Groups) do begin
    Result.Groups[I].Examples := Copy(Summary.Groups[I].Examples, 0,
      Length(Summary.Groups[I].Examples));
    RepresentedSamples := 0;
    for J := 0 to High(Result.Groups[I].Examples) do
      RepresentedSamples := ReadSetDiagnosticCheckedAdd(RepresentedSamples,
        Result.Groups[I].Examples[J].Occurrences);
    Result.Groups[I].SampleUnrepresentedEvents := Result.Groups[I].Count - RepresentedSamples;
    Result.SampleUnrepresentedEvents := ReadSetDiagnosticCheckedAdd(
      Result.SampleUnrepresentedEvents, Result.Groups[I].SampleUnrepresentedEvents);
  end;
  { Selection happens in caller canonical row-ID / field-index order; only the
    final projection is sorted. Overflow is deliberately not permutation-stable.
    Without byte omissions, samples are the smallest (full ID, ordinal file)
    pairs. Byte omissions can prevent a smaller descriptor being admitted;
    retained occurrences describe represented events, never inferred history. }
  for I := 1 to High(Result.Groups) do begin
    Group := Result.Groups[I];
    J := I;
    while J > 0 do begin
      if ReadSetDiagnosticCompareKeys(Result.Groups[J - 1].Key, Group.Key) <= 0 then Break;
      Result.Groups[J] := Result.Groups[J - 1];
      Dec(J);
    end;
    Result.Groups[J] := Group;
  end;
  Result.SelectedTraversalComplete := SelectedTraversalComplete;
  Result.SourceDiscoveryComplete := SourceDiscoveryComplete;
  Result.CountsComplete := SelectedTraversalComplete;
  Result.GroupsComplete := Result.UnrepresentedEvents = 0;
  Result.SamplesComplete := Result.SampleUnrepresentedEvents = 0;
  Result.ContextMetadataComplete := (Result.ContextUnavailableEvents = 0) and
    (Result.ContextMetadataOmittedEvents = 0);
end;

end.
