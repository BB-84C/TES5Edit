{ First-party 3E Task1 tests, not a production host/admission facade. }
unit xeReadSetColdTests;

interface

uses SysUtils, xeValueDetailsTests;

function RunReadSetColdTests(const Report: TxeTestFailureReporter): Integer;
function ReadSetColdCurrentCase: string;

implementation

uses Classes, wbInterface, wbImplementation, xeAutomationReadSet;

{$IFNDEF WB_READSET_HOST_TESTS}
  {$MESSAGE FATAL 'Cold test unit requires WB_READSET_HOST_TESTS'}
{$ENDIF}

type
  TColdAdmissionDouble = class(TInterfacedObject, IxeReadSetHost)
  public
    Busy: Boolean;
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;
var
  Depth, Entries, Leaves: Integer;
  CurrentCase: string;

function ReadSetColdCurrentCase: string;
begin
  if CurrentCase = 'native core suite' then Result := wbReadSetColdCurrentCase else Result := CurrentCase;
end;

procedure Check(Value: Boolean; const Reason: string);
begin if not Value then raise Exception.Create('Cold collector: ' + Reason); end;

function EnterDouble: Integer;
begin Inc(Depth); Inc(Entries); Result := Depth; end;
function LeaveDouble: Integer;
begin Dec(Depth); Inc(Leaves); Result := Depth; end;

function TColdAdmissionDouble.CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
begin
  Reason := '';
  if Busy then Reason := 'busy_double'
  else if Depth <> ExpectedMessageLockDepth then Reason := 'message_depth_mismatch';
  Result := Reason = '';
end;

function Request(Target: Cardinal): TxeReadSetRequest;
begin
  Result := Default(TxeReadSetRequest);
  Result.TargetFile := 'memory-master.esm'; Result.TargetFullID := Target;
  Result.DataPaths[0] := 'Position\X'; Result.DataPaths[1] := 'Position\Y'; Result.DataPaths[2] := 'Position\Z';
  Result.DataPaths[3] := 'Rotation\X'; Result.DataPaths[4] := 'Rotation\Y'; Result.DataPaths[5] := 'Rotation\Z';
  Result.Budget.MaxFiles := 10; Result.Budget.MaxRecordVisits := 1000;
  Result.Budget.MaxCandidates := 100; Result.Budget.MaxAncestrySteps := 2000;
  Result.Budget.MaxFieldVisits := 10000; Result.Budget.MaxPayloadBytes := 65536;
  Result.Budget.MaxOwnedBytes := 1048576; Result.Budget.MaxPlannedPinBytes := 1048576;
  Result.Budget.MaxColdRecordBytes := 1048576;
end;

function RowFor(const Data: TxeOwnedReadSet; ID: Cardinal): TxeOwnedReadSetRow;
begin
  for var Row in Data.Rows do if Row.FullID = ID then Exit(Row);
  raise Exception.Create('Native cold row not found');
end;

procedure ProviderAndPrepass;
var
  Graph: IwbReadSetTestGraph;
  HostObject: TColdAdmissionDouble;
  Host: IxeReadSetHost;
  Provider: TxeReadSetFilesProvider;
  Data: TxeOwnedReadSet;
  Options: TxeReadSetRequest;
  Calls, BeforeCount: Integer;
begin
  CurrentCase := 'provider-after-fixed-0-1-admission-and-planned-storage';
  Graph := wbCreateReadSetTestGraph(False);
  HostObject := TColdAdmissionDouble.Create; Host := HostObject;
  Options := Request(Graph.GetTargetID); Calls := 0;
  Provider := function: TArray<IwbFile>
    begin
      Check(Depth = 1, 'file provider cannot run before lock/inner qualification');
      Inc(Calls); Result := Graph.GetFiles;
    end;
  HostObject.Busy := True;
  Data := xeAcquireOwnedReadSetFromProvider(Provider, Options, Host);
  Check((Calls = 0) and not Data.Complete and (Depth = 0), 'outer busy does not obtain files');
  HostObject.Busy := False;
  Options.Budget.MaxPlannedPinBytes := 1; BeforeCount := Graph.LookupCount;
  Data := xeAcquireOwnedReadSetFromProvider(Provider, Options, Host);
  Check((Calls = 1) and not Data.Complete and (Data.StopReason = 'planned_pin_budget')
    and (Data.CandidatesPinned = 0) and (Graph.LookupCount = BeforeCount), 'pin storage budget before allocation/lookup');
  Options := Request(Graph.GetTargetID); Graph.ArmPinObservation;
  Data := xeAcquireOwnedReadSetFromProvider(Provider, Options, Host);
  Check(Data.Complete and Graph.PinObservation and (Data.PrepassVisits > 0)
    and (Data.PlannedPinBytes > 0), 'prepass and native all-file pin invariant retained');
  Check((Depth = 0) and (Entries = Leaves), 'provider acquisition finally balanced');
  Provider := nil; Host := nil; Graph := nil;
end;

procedure ColdCollector(IncludeName, IncludeData: Boolean);
var
  Graph: IwbReadSetTestGraph;
  Host: IxeReadSetHost;
  Provider: TxeReadSetFilesProvider;
  Data: TxeOwnedReadSet;
  Row: TxeOwnedReadSetRow;
  ID, Bits: Cardinal;
  OldHeader: IwbValueDef;
begin
  CurrentCase := 'collector-real-cold/' + IntToStr(Ord(IncludeName)) + IntToStr(Ord(IncludeData));
  OldHeader := wbMainRecordHeader; wbMainRecordHeader := wbStruct('Record Header', []);
  try
    Graph := wbCreateReadSetColdGraph(IncludeName, IncludeData, ID);
    Host := TColdAdmissionDouble.Create;
    Provider := function: TArray<IwbFile> begin Check(Depth = 1, 'native provider scope'); Result := Graph.GetFiles; end;
    Data := xeAcquireOwnedReadSetFromProvider(Provider, Request(Graph.GetTargetID), Host);
    Check(Data.Complete and (Data.ColdRecords = 1), 'native membership discovery plus cold member attempted');
    Row := RowFor(Data, ID);
    if IncludeName and IncludeData then begin
      Check((Row.Fields[0].State = 'copied') and (Length(Row.Fields[0].Payload) = 4), 'real cold DATA copied');
      Move(Row.Fields[0].Payload[0], Bits, 4); Check(Bits = $3F000000, 'original cold bits, not defaults');
    end else begin
      Check(not Data.FieldsComplete and (Length(Row.MissingMembers) = 1), 'required absence owned diagnostic');
      if not IncludeData then Check(Row.Fields[0].State = 'missing', 'missing DATA explicit')
      else Check((Row.Fields[0].State = 'unsupported') and (Row.MissingMembers[0] = 'NAME'), 'missing NAME does not pretend DATA absent');
      Check(Length(Row.Fields[0].Payload) = 0, 'no synthesized default bytes returned');
    end;
  finally
    Provider := nil; Host := nil; Graph := nil; wbMainRecordHeader := OldHeader;
  end;
end;

function RunReadSetColdTests(const Report: TxeTestFailureReporter): Integer;
var
  OldLock, OldUnlock: TIntegerFunction;
  OldMode: TwbGameMode;
  OldSize, Failures: Integer;
  OldComplex: Boolean;
  RegistryEntries: TwbRecordDefEntries;
  RegistryReferences: TwbMainRecordDefs;
  RegistryBuckets: array[0..RecordDefHashMapSize - 1] of Integer;
  procedure Group(const Name: string; const Action: TProc);
  begin
    CurrentCase := Name;
    try Action(); Check(Depth = 0, 'scope restored'); Writeln('PASS cold-collector-group=', Name); Flush(Output);
    except
      on E: EAccessViolation do raise;
      on E: EInvalidPointer do raise;
      on E: Exception do begin Inc(Failures); Report(E, ExceptAddr); end;
    end;
  end;
begin
  RegistryEntries := Copy(wbRecordDefs); RegistryReferences := Copy(wbRefRecordDefs);
  for var I := 0 to High(RegistryBuckets) do RegistryBuckets[I] := wbRecordDefHashMap[I];
  OldLock := wbLockProcessMessages; OldUnlock := wbUnLockProcessMessages;
  OldMode := wbGameMode; OldSize := wbSizeOfMainRecordStruct; OldComplex := wbComplexFileFileID;
  wbGameMode := gmSF1; wbComplexFileFileID := False; wbSizeOfMainRecordStruct := wbReadSetTestHeaderSize;
  wbLockProcessMessages := EnterDouble; wbUnLockProcessMessages := LeaveDouble; Failures := 0;
  try
    CurrentCase := 'native core suite';
    Inc(Failures, wbRunReadSetColdCoreTests(procedure(Failure: Exception; Address: Pointer) begin Report(Failure, Address); end));
    Group('provider/prepass', ProviderAndPrepass);
    Group('cold exact bytes', procedure begin ColdCollector(True, True); end);
    Group('cold missing NAME', procedure begin ColdCollector(False, True); end);
    Group('cold missing DATA', procedure begin ColdCollector(True, False); end);
    Group('cold registry unchanged', procedure
      begin
        Check((Length(RegistryEntries) = Length(wbRecordDefs))
          and (Length(RegistryReferences) = Length(wbRefRecordDefs)), 'native registry counts unchanged');
        for var I := 0 to High(RegistryEntries) do
          Check((RegistryEntries[I].rdeDef = wbRecordDefs[I].rdeDef)
            and (RegistryEntries[I].rdeSignature = wbRecordDefs[I].rdeSignature)
            and (RegistryEntries[I].rdeHash = wbRecordDefs[I].rdeHash)
            and (RegistryEntries[I].rdeNext = wbRecordDefs[I].rdeNext), 'native definition registry unchanged');
        for var I := 0 to High(RegistryReferences) do
          Check(RegistryReferences[I] = wbRefRecordDefs[I], 'native reference registry unchanged');
        for var I := 0 to High(RegistryBuckets) do Check(RegistryBuckets[I] = wbRecordDefHashMap[I], 'native map unchanged');
      end);
  finally
    wbLockProcessMessages := OldLock; wbUnLockProcessMessages := OldUnlock;
    wbGameMode := OldMode; wbSizeOfMainRecordStruct := OldSize; wbComplexFileFileID := OldComplex;
  end;
  Result := Failures;
end;

end.
