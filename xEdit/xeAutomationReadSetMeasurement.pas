{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeAutomationReadSetMeasurement;

interface

uses SysUtils, JsonDataObjects, wbInterface, xeAutomationReadSet,
  xeAutomationReadSetDiagnostics;

const
  xeReadSetMeasurementProfile = 'sf1-cell-refr-data-static-f32-v1';
  xeReadSetMeasurementMarker = 'xedit-readset-measurement-v1';

type
  TxeReadSetMeasurementOptions = record
    Request: TxeReadSetRequest;
    MaxEncodingBytes: Int64;
    SampleFormIDs: TArray<Cardinal>;
    IncludeDiagnostics: Boolean;
    DiagnosticBudget: TReadSetDiagnosticBudget;
  end;

// Pure request parsing precedes host admission and every native lookup. False
// and omitted flags never inspect options, matching legacy records.get behavior.
function xeReadSetMeasurementRequested(const Args: TJsonObject): Boolean;
function xeParseReadSetMeasurement(const Args: TJsonObject): TxeReadSetMeasurementOptions;
function xeMeasureReadSet(const Args: TJsonObject): TJsonObject;
procedure xeWriteReadSetMeasurementCapabilities(const Dest: TJsonObject);
// Owned-only projection, also usable by isolated tests without a second acquire.
procedure xeWriteReadSetDiagnostics(const Dest: TJsonObject; const Data: TReadSetDiagnostics);

// A form owns its registration, but the service never retains the form. Clearing
// by identity prevents an obsolete owner from removing another live binding.
procedure xeBindReadSetMeasurement(Owner: TObject; const Host: IxeReadSetHost;
  const Provider: TxeReadSetFilesProvider);
procedure xeUnbindReadSetMeasurement(Owner: TObject);
function xeReadSetProductionFiles: TArray<IwbFile>;

implementation

uses Windows, Classes, Diagnostics, wbLoadOrder,
  xeAutomationDataLookup, xeAutomationObjectModel, xeAutomationTypes,
  xeAutomationReadSetEncoding, xeAutomationErrors, xeAutomationTransportPipe;

type
  TAdmissionProbe = class(TInterfacedObject, IxeReadSetHost)
  private
    FHost: IxeReadSetHost;
  public
    DeniedReason: string;
    constructor Create(const Host: IxeReadSetHost);
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;

var
  BoundOwner: TObject;
  BoundHost: IxeReadSetHost;
  BoundProvider: TxeReadSetFilesProvider;

function InvalidOption(const Field, MessageText: string): ExeAutomationError;
var Details: TJsonObject;
begin
  Details := TJsonObject.Create;
  try
    Details.S['invalidField'] := Field;
    Result := xeAutomationNewError(xeAutomationErrorInvalidRequest, MessageText, Details);
  finally Details.Free; end;
end;

procedure StateConflict(const Reason: string);
var Details: TJsonObject;
begin
  Details := TJsonObject.Create;
  try
    Details.S['reason'] := Reason;
    raise xeAutomationNewError(xeAutomationErrorStateConflict,
      'Readset measurement requires a live quiescent bound host', Details);
  finally Details.Free; end;
end;

function xeReadSetMeasurementRequested(const Args: TJsonObject): Boolean;
var HasValue: Boolean;
begin
  Result := xeAutomationReadBooleanArg(Args, 'includeReadSetMeasurement', HasValue);
end;

function PositiveInteger(const Options: TJsonObject; const Name: string; Maximum: Int64): Int64;
begin
  if not Options.Contains(Name) then raise InvalidOption(Name, Name + ' is required');
  // JDO numeric accessors otherwise coerce strings/floats and truncate. Validate
  // the parsed JSON type AND range before reading into any Integer field.
  case Options.Types[Name] of
    jdtInt, jdtLong: Result := Options.L[Name];
    jdtULong: begin
      if Options.U[Name] > UInt64(High(Int64)) then
        raise InvalidOption(Name, Name + ' exceeds Int64');
      Result := Int64(Options.U[Name]);
    end;
  else raise InvalidOption(Name, Name + ' must be a positive JSON integer');
  end;
  if (Result < 1) or (Result > Maximum) then
    raise InvalidOption(Name, Name + ' is outside its positive integer range');
end;

function IsOptionKey(const Name: string): Boolean;
begin
  Result := (Name = 'dataPaths') or (Name = 'maxFiles') or (Name = 'maxRecordVisits')
    or (Name = 'maxCandidates') or (Name = 'maxAncestrySteps') or (Name = 'maxFieldVisits')
    or (Name = 'maxOwnedBytes') or (Name = 'maxPayloadBytes') or (Name = 'maxPlannedPinBytes')
    or (Name = 'maxColdRecordBytes') or (Name = 'maxEncodingBytes') or (Name = 'sampleFormIds')
    or (Name = 'includeDiagnostics') or (Name = 'diagnosticOptions');
end;

function xeParseReadSetMeasurement(const Args: TJsonObject): TxeReadSetMeasurementOptions;
var
  Options, DiagnosticOptions: TJsonObject;
  Paths, Samples: TJsonArray;
  Locator: TxeAutomationLocator;
  Path, ID: string;
  HasFlag: Boolean;
begin
  Result := Default(TxeReadSetMeasurementOptions);
  if not xeReadSetMeasurementRequested(Args) then
    raise xeAutomationInvalidRequest('Measurement parser requires includeReadSetMeasurement:true');
  // JDO parsed null has type jdtObject with a nil value. Reject it explicitly
  // before O[]/Count; type checking alone is not a non-null object guarantee.
  if not Args.Contains('readSetMeasurementOptions') or Args.IsNull('readSetMeasurementOptions') or
    (Args.Types['readSetMeasurementOptions'] <> jdtObject) then
    raise InvalidOption('readSetMeasurementOptions', 'readSetMeasurementOptions must be an object');
  Options := Args.O['readSetMeasurementOptions'];
  for var I := 0 to Options.Count - 1 do
    if not IsOptionKey(Options.Names[I]) then
      raise InvalidOption(Options.Names[I], 'Unknown readSetMeasurementOptions key');
  Result.IncludeDiagnostics := xeAutomationReadBooleanArg(Options, 'includeDiagnostics', HasFlag);
  // False/omitted must not even read the nested value: malformed ignored options
  // remain inert, whereas true validates the entire budget before any provider.
  if Result.IncludeDiagnostics then begin
    if not Options.Contains('diagnosticOptions') or Options.IsNull('diagnosticOptions') or
      (Options.Types['diagnosticOptions'] <> jdtObject) then
      raise InvalidOption('diagnosticOptions', 'diagnosticOptions must be a non-null object');
    DiagnosticOptions := Options.O['diagnosticOptions'];
    for var I := 0 to DiagnosticOptions.Count - 1 do
      if (DiagnosticOptions.Names[I] <> 'maxGroups') and
        (DiagnosticOptions.Names[I] <> 'maxSamplesPerGroup') and
        (DiagnosticOptions.Names[I] <> 'maxBytes') then
        raise InvalidOption(DiagnosticOptions.Names[I], 'Unknown diagnosticOptions key');
    Result.DiagnosticBudget.MaxGroups := Integer(PositiveInteger(DiagnosticOptions,
      'maxGroups', ReadSetDiagnosticMaxGroups));
    Result.DiagnosticBudget.MaxSamplesPerGroup := Integer(PositiveInteger(DiagnosticOptions,
      'maxSamplesPerGroup', ReadSetDiagnosticMaxSamples));
    Result.DiagnosticBudget.MaxBytes := PositiveInteger(DiagnosticOptions, 'maxBytes', High(Int64));
  end;
  if not Options.Contains('dataPaths') or (Options.Types['dataPaths'] <> jdtArray) then
    raise InvalidOption('dataPaths', 'dataPaths must be an array of six relative DATA paths');
  Paths := Options.A['dataPaths'];
  if Paths.Count <> 6 then raise InvalidOption('dataPaths', 'Exactly six DATA paths are required');
  for var I := 0 to 5 do begin
    if Paths.Types[I] <> jdtString then raise InvalidOption('dataPaths', 'DATA paths must be strings');
    Path := Paths.S[I];
    if (Path = '') or (Path <> Trim(Path)) or (Pos('/', Path) <> 0)
      or (Pos(':', Path) <> 0) or (Pos('[', Path) <> 0) or (Pos(']', Path) <> 0) then
      raise InvalidOption('dataPaths', 'DATA paths must be nonempty relative static paths');
    for var Part in Path.Split(['\']) do
      if (Part = '') or (Part = '.') or (Part = '..') or (Part <> Trim(Part)) then
        raise InvalidOption('dataPaths', 'Empty, relative-navigation or padded path components are not allowed');
    for var J := 0 to I - 1 do
      if SameText(Path, Result.Request.DataPaths[J]) then
        raise InvalidOption('dataPaths', 'DATA paths must be distinct');
    Result.Request.DataPaths[I] := Path;
  end;
  Result.Request.Budget.MaxFiles := Integer(PositiveInteger(Options, 'maxFiles', MaxInt));
  Result.Request.Budget.MaxRecordVisits := Integer(PositiveInteger(Options, 'maxRecordVisits', MaxInt));
  Result.Request.Budget.MaxCandidates := Integer(PositiveInteger(Options, 'maxCandidates', MaxInt));
  Result.Request.Budget.MaxAncestrySteps := Integer(PositiveInteger(Options, 'maxAncestrySteps', MaxInt));
  Result.Request.Budget.MaxFieldVisits := Integer(PositiveInteger(Options, 'maxFieldVisits', MaxInt));
  Result.Request.Budget.MaxOwnedBytes := PositiveInteger(Options, 'maxOwnedBytes', High(Int64));
  Result.Request.Budget.MaxPayloadBytes := PositiveInteger(Options, 'maxPayloadBytes', High(Int64));
  Result.Request.Budget.MaxPlannedPinBytes := PositiveInteger(Options, 'maxPlannedPinBytes', High(Int64));
  Result.Request.Budget.MaxColdRecordBytes := PositiveInteger(Options, 'maxColdRecordBytes', High(Int64));
  Result.MaxEncodingBytes := PositiveInteger(Options, 'maxEncodingBytes', High(Int64));
  if Options.Contains('sampleFormIds') then begin
    if Options.Types['sampleFormIds'] <> jdtArray then
      raise InvalidOption('sampleFormIds', 'sampleFormIds must be an array');
    Samples := Options.A['sampleFormIds'];
    if Samples.Count > 4 then raise InvalidOption('sampleFormIds', 'At most four samples may be requested');
    SetLength(Result.SampleFormIDs, Samples.Count);
    for var I := 0 to Samples.Count - 1 do begin
      if Samples.Types[I] <> jdtString then raise InvalidOption('sampleFormIds', 'Sample IDs must be eight hex digits');
      ID := Samples.S[I];
      if Length(ID) <> 8 then raise InvalidOption('sampleFormIds', 'Sample IDs must be eight hex digits');
      for var C in ID do
        if not CharInSet(C, ['0'..'9', 'A'..'F', 'a'..'f']) then
          raise InvalidOption('sampleFormIds', 'Sample IDs must be eight hex digits');
      Result.SampleFormIDs[I] := xeAutomationRequireFormID(ID).ToCardinal;
      for var J := 0 to I - 1 do
        if Result.SampleFormIDs[J] = Result.SampleFormIDs[I] then
          raise InvalidOption('sampleFormIds', 'Sample IDs must be distinct');
    end;
  end;
  Locator := xeAutomationParseLocator(Args, True, False);
  if Locator.Path <> '' then raise InvalidOption('path', 'Measurement requires a record-root CELL locator');
  Result.Request.TargetFile := Locator.FileName;
  // Reuse the authoritative locator FormID parser; no manual/native fallback.
  Result.Request.TargetFullID := xeAutomationRequireFormID(Locator.FormID).ToCardinal;
end;

constructor TAdmissionProbe.Create(const Host: IxeReadSetHost);
begin inherited Create; FHost := Host; end;

function TAdmissionProbe.CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
begin
  Result := FHost.CheckQuiescent(ExpectedMessageLockDepth, Reason);
  if not Result then begin
    DeniedReason := Reason;
    if DeniedReason = '' then DeniedReason := 'host_not_quiescent';
  end;
end;

procedure xeBindReadSetMeasurement(Owner: TObject; const Host: IxeReadSetHost;
  const Provider: TxeReadSetFilesProvider);
begin
  if GetCurrentThreadID <> MainThreadID then StateConflict('not_main_thread');
  if not Assigned(Owner) or not Assigned(Host) or not Assigned(Provider) then StateConflict('invalid_binding');
  if Assigned(BoundOwner) and (BoundOwner <> Owner) then StateConflict('host_already_bound');
  BoundOwner := Owner; BoundHost := Host; BoundProvider := Provider;
end;

procedure xeUnbindReadSetMeasurement(Owner: TObject);
begin
  if BoundOwner <> Owner then Exit;
  BoundProvider := nil; BoundHost := nil; BoundOwner := nil;
end;

function xeReadSetProductionFiles: TArray<IwbFile>;
var Modules: TwbModuleInfos; FileRef: IwbFile; Count: Integer;
begin
  // Called only INSIDE collector admission (outer0, lock, inner1). Do not move
  // module enumeration or these native interface temporaries to registration.
  Result := nil;
  Modules := wbModulesByLoadOrder;
  SetLength(Result, Length(Modules)); Count := 0;
  for var ModuleRef in Modules do begin
    FileRef := xeAutomationTryPluginFileFromModule(ModuleRef);
    if not Assigned(FileRef) then Continue;
    Result[Count] := FileRef; Inc(Count);
  end;
  SetLength(Result, Count);
end;

procedure WriteIdentity(const Dest: TJsonObject; const Value: TxeOwnedIdentity);
begin
  Dest.S['file'] := Value.FileName; Dest.S['signature'] := Value.Signature;
  Dest.S['formId'] := IntToHex(Value.FullID, 8);
  Dest.S['physicalFileSlot'] := IntToHex(Value.PhysicalFileSlot, 8);
  Dest.S['namespaceSlot'] := IntToHex(Value.NamespaceSlot, 8);
  Dest.B['injected'] := Value.Injected;
end;

procedure WriteSample(const Dest: TJsonObject; const Row: TxeOwnedReadSetRow);
var Item: TJsonObject; Hex: string;
begin
  Dest.S['formId'] := IntToHex(Row.FullID, 8); Dest.S['outcome'] := Row.Outcome;
  WriteIdentity(Dest.O['winner'], Row.Winner);
  Dest.S['winnerCellId'] := IntToHex(Row.WinnerCellID, 8);
  Dest.B['winnerCellResolved'] := Row.WinnerCellResolved;
  Dest.B['deleted'] := Row.Deleted; Dest.B['initiallyDisabled'] := Row.InitiallyDisabled;
  Dest.B['persistent'] := Row.Persistent;
  Dest.A['sources'];
  for var Source in Row.Sources do begin
    Item := Dest.A['sources'].AddObject;
    WriteIdentity(Item.O['identity'], Source.Identity);
    Item.S['cellId'] := IntToHex(Source.CellID, 8); Item.B['cellResolved'] := Source.CellResolved;
    Item.I['subgroup'] := Source.Subgroup; Item.B['isPartial'] := Source.IsPartial;
  end;
  for var Field in Row.Fields do begin
    Item := Dest.A['fields'].AddObject;
    Item.S['path'] := Field.Path; Item.S['state'] := Field.State; Item.S['reason'] := Field.Reason;
    // This public profile only admits copied f32 leaves. A partial result may have
    // no bytes, never a fabricated zero or display-converted numeric value.
    Hex := '';
    for var ByteValue in Field.Payload do Hex := Hex + IntToHex(ByteValue, 2);
    Item.S['payloadHex'] := Hex; Item.I['payloadBytes'] := Length(Field.Payload);
  end;
  Dest.S['materializationReason'] := Row.MaterializationReason;
  Dest.A['missingMembers']; Dest.A['ignoredMembers'];
  for var Value in Row.MissingMembers do Dest.A['missingMembers'].Add(Value);
  for var Value in Row.IgnoredMembers do Dest.A['ignoredMembers'].Add(Value);
end;

procedure xeWriteReadSetDiagnostics(const Dest: TJsonObject; const Data: TReadSetDiagnostics);
var
  Item, C, Example, B: TJsonObject;
begin
  if not Data.Enabled then Exit;
  Dest.S['profile'] := ReadSetDiagnosticProfile;
  Dest.S['countsScope'] := 'events-committed-for-selected-output-rows';
  Dest.S['accountingKind'] := 'retained-variable-descriptors-and-utf8-metadata-not-heap-or-json';
  B := Dest.O['budget'];
  B.I['maxGroups'] := Data.Budget.MaxGroups;
  B.I['maxSamplesPerGroup'] := Data.Budget.MaxSamplesPerGroup;
  B.L['maxBytes'] := Data.Budget.MaxBytes;
  Dest.L['totalEvents'] := Data.TotalEvents;
  Dest.L['materializationEvents'] := Data.MaterializationEvents;
  Dest.L['missingFieldEvents'] := Data.MissingFieldEvents;
  Dest.L['unsupportedFieldEvents'] := Data.UnsupportedFieldEvents;
  Dest.L['contextAvailableEvents'] := Data.ContextAvailableEvents;
  Dest.L['contextUnavailableEvents'] := Data.ContextUnavailableEvents;
  Dest.L['contextMetadataOmittedEvents'] := Data.ContextMetadataOmittedEvents;
  Dest.L['accountedBytes'] := Data.AccountedBytes;
  Dest.L['unrepresentedEvents'] := Data.UnrepresentedEvents;
  Dest.L['sampleUnrepresentedEvents'] := Data.SampleUnrepresentedEvents;
  Dest.B['selectedTraversalComplete'] := Data.SelectedTraversalComplete;
  Dest.B['sourceDiscoveryComplete'] := Data.SourceDiscoveryComplete;
  Dest.B['countsComplete'] := Data.CountsComplete;
  Dest.B['groupsComplete'] := Data.GroupsComplete;
  Dest.B['samplesComplete'] := Data.SamplesComplete;
  Dest.B['contextMetadataComplete'] := Data.ContextMetadataComplete;
  Dest.B['groupLimitReached'] := Data.GroupLimitReached;
  Dest.B['sampleLimitReached'] := Data.SampleLimitReached;
  Dest.B['metadataByteLimitReached'] := Data.MetadataByteLimitReached;
  Dest.A['groups'];
  for var Group in Data.Groups do begin
    Item := Dest.A['groups'].AddObject;
    if Group.Key.Population = rdpMaterialization then begin
      Item.S['population'] := 'materialization'; Item.S['state'] := '';
    end else begin
      Item.S['population'] := 'field';
      if Group.Key.State = rdsMissing then Item.S['state'] := 'missing'
      else Item.S['state'] := 'unsupported';
    end;
    Item.S['path'] := Group.Key.FieldPath; Item.S['reason'] := Group.Key.Reason;
    Item.L['count'] := Group.Count;
    Item.L['sampleUnrepresentedEvents'] := Group.SampleUnrepresentedEvents;
    C := Item.O['context'];
    C.B['available'] := Group.Key.Context.Available;
    C.B['metadataComplete'] := Group.Key.Context.MetadataComplete;
    C.S['stage'] := Group.Key.Context.Stage; C.S['rule'] := Group.Key.Context.Rule;
    C.S['definitionClass'] := Group.Key.Context.DefinitionClass;
    C.B['hasMemberSignature'] := Group.Key.Context.HasMemberSignature;
    if Group.Key.Context.HasMemberSignature then
      C.S['memberSignature'] := string(Group.Key.Context.MemberSignature)
    else C['memberSignature'] := nil;
    Item.A['examples'];
    for var Sample in Group.Examples do begin
      Example := Item.A['examples'].AddObject;
      Example.S['formId'] := IntToHex(Sample.FormID, 8);
      Example.S['winnerFile'] := Sample.WinnerFile;
      Example.L['occurrences'] := Sample.Occurrences;
    end;
  end;
end;

function xeMeasureReadSet(const Args: TJsonObject): TJsonObject;
var
  Options: TxeReadSetMeasurementOptions;
  Data: TxeOwnedReadSet;
  Encoding: TxeReadSetEncoding;
  Probe: TAdmissionProbe;
  Host: IxeReadSetHost;
  Provider, ObservedProvider: TxeReadSetFilesProvider;
  ProviderCalled, Found: Boolean;
  Timer: TStopwatch;
  AcquireMs, EncodeMs: Int64;
  M, C, A, T, Sample: TJsonObject;
begin
  Options := xeParseReadSetMeasurement(Args);
  if wbGameMode <> gmSF1 then
    raise xeAutomationNewError(xeAutomationErrorUnsupportedGameMode,
      'Readset measurement profile supports SF1 only');
  if GetCurrentThreadID <> MainThreadID then StateConflict('not_main_thread');
  if not Assigned(BoundOwner) or not Assigned(BoundHost) or not Assigned(BoundProvider) then
    StateConflict('host_unbound');
  Probe := TAdmissionProbe.Create(BoundHost); Host := Probe;
  Provider := BoundProvider;
  ProviderCalled := False;
  ObservedProvider := function: TArray<IwbFile>
    begin ProviderCalled := True; Result := Provider(); end;
  Timer := TStopwatch.StartNew;
  if Options.IncludeDiagnostics then
    Data := xeAcquireOwnedReadSetFromProviderWithDiagnostics(ObservedProvider,
      Options.Request, Host, Options.DiagnosticBudget)
  else
    Data := xeAcquireOwnedReadSetFromProvider(ObservedProvider, Options.Request, Host);
  AcquireMs := Timer.ElapsedMilliseconds;
  if Probe.DeniedReason <> '' then StateConflict(Probe.DeniedReason);
  if not ProviderCalled then StateConflict(Data.StopReason);
  // The internal collector can also copy f64. That internal capability does not
  // silently broaden this explicitly SF1/static-f32 public measurement profile.
  // Never reinterpret wider payloads as f32 or synthesize replacement values.
  for var Row in Data.Rows do
    for var Field in Row.Fields do
      if (Field.State = 'copied') and (Length(Field.Payload) <> 4) then
        raise xeAutomationInvalidTarget('Readset measurement profile requires four-byte static float payloads');
  // No native getter, summary, lookup, path traversal or file enumeration below
  // this boundary. Both encoding and samples consume only the acquired owned DTO.
  Timer := TStopwatch.StartNew;
  Encoding := xeEncodeOwnedReadSet(Data, Options.MaxEncodingBytes);
  EncodeMs := Timer.ElapsedMilliseconds;
  Result := TJsonObject.Create;
  try
    M := Result.O['readSetMeasurement'];
    M.S['resultMarker'] := xeReadSetMeasurementMarker; M.S['profile'] := xeReadSetMeasurementProfile;
    WriteIdentity(M.O['target'], Data.Target);
    M.B['complete'] := Data.Complete; M.B['fieldsComplete'] := Data.FieldsComplete;
    M.B['discoveryComplete'] := Data.DiscoveryComplete;
    M.S['stopReason'] := Data.StopReason; M.S['nativeExceptionClass'] := Data.NativeExceptionClass;
    M.A['dataPaths'];
    for var Path in Options.Request.DataPaths do M.A['dataPaths'].Add(Path);
    C := M.O['counters'];
    C.I['filesConsidered'] := Data.FilesConsidered; C.I['filesPinned'] := Data.FilesPinned;
    C.I['filesCompleted'] := Data.FilesCompleted; C.I['recordVisits'] := Data.RecordVisits;
    C.I['candidatesPinned'] := Data.CandidatesPinned; C.I['discoveryResolved'] := Data.DiscoveryResolved;
    C.I['discoveryUnresolved'] := Data.DiscoveryUnresolved; C.I['physicalMatches'] := Data.PhysicalMatches;
    C.I['uniqueReferences'] := Data.UniqueReferences; C.I['ancestrySteps'] := Data.AncestrySteps;
    C.I['fieldVisits'] := Data.FieldVisits; C.I['members'] := Data.Members; C.I['deletedRows'] := Data.DeletedRows;
    C.I['movedOutRows'] := Data.MovedOutRows; C.I['unresolvedRows'] := Data.UnresolvedRows;
    C.I['fieldsCopied'] := Data.FieldsCopied; C.I['fieldsMissing'] := Data.FieldsMissing;
    C.I['fieldsUnsupported'] := Data.FieldsUnsupported; C.I['prepassVisits'] := Data.PrepassVisits;
    C.I['coldRecords'] := Data.ColdRecords; C.I['materializationFailures'] := Data.MaterializationFailures;
    A := M.O['accounting']; A.S['kind'] := 'accounted-and-planned-not-heap-peak';
    A.L['ownedBytes'] := Data.OwnedBytes; A.L['payloadBytes'] := Data.PayloadBytes;
    A.L['plannedPinBytes'] := Data.PlannedPinBytes; A.L['coldPlannedBytes'] := Data.ColdPlannedBytes;
    T := M.O['timings']; T.L['acquireMilliseconds'] := AcquireMs;
    T.L['prepassMilliseconds'] := Data.PrepassMilliseconds; T.L['pinMilliseconds'] := Data.PinMilliseconds;
    T.L['resolveMilliseconds'] := Data.ResolveMilliseconds; T.L['encodingMilliseconds'] := EncodeMs;
    T.B['collectorStageTimesMayBeIncomplete'] := Data.StopReason <> '';
    M.O['encoding'].S['format'] := 'xedit-owned-readset-netstrings-v1';
    M.O['encoding'].S['algorithm'] := 'sha256';
    M.O['encoding'].L['provisionalByteCount'] := Length(Encoding.ProvisionalBytes);
    M.O['encoding'].S['hash'] := Encoding.ProvisionalHash;
    M.O['encoding'].L['semanticByteCount'] := Length(Encoding.SemanticBytes);
    M.O['encoding'].S['semanticHash'] := Encoding.SemanticHash;
    M.O['encoding'].S['semanticHashExcludes'] := 'all DTO counters, accounting and timings';
    if Options.IncludeDiagnostics then xeWriteReadSetDiagnostics(M.O['diagnostics'], Data.Diagnostics);
    M.A['samples'];
    if Length(Options.SampleFormIDs) = 0 then M.S['sampleStatus'] := 'not_requested'
    else M.S['sampleStatus'] := 'requested';
    for var ID in Options.SampleFormIDs do begin
      Sample := M.A['samples'].AddObject; Sample.S['requestedFormId'] := IntToHex(ID, 8);
      Found := False;
      for var Row in Data.Rows do if Row.FullID = ID then begin
        WriteSample(Sample, Row); Found := True; Break;
      end;
      Sample.B['found'] := Found;
      if not Found then Sample.S['reason'] := 'not_in_owned_rows';
    end;
  except Result.Free; raise; end;
end;

procedure xeWriteReadSetMeasurementCapabilities(const Dest: TJsonObject);
var D: TJsonObject;
begin
  Dest.S['command'] := 'records.get'; Dest.S['optInArg'] := 'includeReadSetMeasurement';
  Dest.S['optionsArg'] := 'readSetMeasurementOptions'; Dest.B['default'] := False;
  Dest.S['profile'] := xeReadSetMeasurementProfile; Dest.S['resultMarker'] := xeReadSetMeasurementMarker;
  Dest.S['gameMode'] := 'SF1'; Dest.S['targetSignature'] := 'CELL'; Dest.S['rowSignature'] := 'REFR';
  Dest.S['fieldScope'] := 'six distinct caller-selected relative DATA static f32 leaves';
  Dest.I['dataPathCount'] := 6; Dest.I['maxSamples'] := 4; Dest.B['fullRowsReturned'] := False;
  Dest.B['explicitPositiveBudgetsRequired'] := True;
  Dest.S['countBudgetType'] := 'positive JSON integer <= 2147483647';
  Dest.S['byteBudgetType'] := 'positive JSON integer <= 9223372036854775807';
  Dest.S['unknownOptionKeys'] := 'invalid_request';
  for var Name in TArray<string>.Create('maxFiles', 'maxRecordVisits', 'maxCandidates',
    'maxAncestrySteps', 'maxFieldVisits', 'maxOwnedBytes', 'maxPayloadBytes',
    'maxPlannedPinBytes', 'maxColdRecordBytes', 'maxEncodingBytes') do Dest.A['budgets'].Add(Name);
  Dest.L['responseEnvelopeMaxUtf8Bytes'] := xeAutomationReadSetEnvelopeMaxBytes;
  Dest.S['responseEnvelopeScope'] := 'complete compact success and error envelopes including correlation';
  Dest.S['sampleSelection'] := 'optional sampleFormIds: at most four distinct eight-digit IDs; owned rows only';
  Dest.S['accountingKind'] := 'accounted-and-planned-not-heap-peak';
  Dest.S['availability'] := 'requires explicitly bound live quiescent host; no default admission';
  D := Dest.O['diagnostics'];
  D.S['optInArg'] := 'includeDiagnostics'; D.S['optionsArg'] := 'diagnosticOptions';
  D.S['optionsLocation'] := 'readSetMeasurementOptions'; D.B['default'] := False;
  D.S['profile'] := ReadSetDiagnosticProfile;
  D.I['maxGroupsPolicy'] := ReadSetDiagnosticMaxGroups;
  D.I['maxSamplesPerGroupPolicy'] := ReadSetDiagnosticMaxSamples;
  D.S['byteBudgetType'] := 'positive JSON integer <= 9223372036854775807';
  D.S['requiredBudgetKeys'] := 'maxGroups,maxSamplesPerGroup,maxBytes';
  D.S['countsScope'] := 'events-committed-for-selected-output-rows';
  D.S['accountingKind'] := 'retained-variable-descriptors-and-utf8-metadata-not-heap-or-json';
  D.S['groupAccounting'] := '53 + optional-signature-4 + utf8(path,reason,stage,rule,definitionClass)';
  D.S['exampleAccounting'] := '20 + utf8(winnerFile)';
  D.S['groupsSelection'] := 'first-seen in canonical row-ID/field-index order; ordinal key projection; overflow subset is not permutation-invariant';
  D.S['examplesSelection'] := 'lowest full-ID/ordinal winner-file pairs when byte budget permits; byte omissions can prevent smaller descriptor admission';
  D.S['countsComplete'] := 'explicit selected traversal completion; independent of source discovery and retention';
  D.S['groupsComplete'] := 'all observed events represented by retained keys/counts';
  D.S['samplesComplete'] := 'all observed events represented by retained example occurrences';
  D.S['contextMetadataComplete'] := 'all observed contexts available and metadataComplete';
  D.S['omissionCounts'] := 'events, not distinct keys or distinct IDs';
  D.S['disabledOptions'] := 'diagnosticOptions is not inspected when includeDiagnostics is false or omitted';
  D.S['compatibility'] := 'additive development contract 0.26; check capability before sending new option keys';
end;

initialization
  // Delphi requires an initialization section before finalization. Bindings
  // remain nil here; only the live form may register an admitted provider.
finalization
  BoundProvider := nil;
  BoundHost := nil;
  BoundOwner := nil;
end.
