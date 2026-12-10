{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeAutomationReadSet;

interface

uses
  SysUtils, wbInterface, xeAutomationReadSetDiagnostics;

type
  // Internal experiment, NOT a command/JSON protocol. A real host must attest
  // loader completion and absence of a yielding action/script. No default admit.
  IxeReadSetHost = interface
    ['{BA9F26E6-3696-4B8A-AF28-E1BAE54D2749}']
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;
  TxeReadSetFilesProvider = reference to function: TArray<IwbFile>;
  TxeReadSetBudget = record
    MaxFiles, MaxRecordVisits, MaxCandidates, MaxAncestrySteps, MaxFieldVisits: Integer;
    MaxOwnedBytes, MaxPayloadBytes, MaxPlannedPinBytes, MaxColdRecordBytes: Int64;
  end;
  TxeReadSetRequest = record
    TargetFile: string;
    TargetFullID: Cardinal;
    DataPaths: array[0..5] of string; // relative to actual DATA, never index 3
    Budget: TxeReadSetBudget;
  end;
  TxeOwnedIdentity = record
    FileName, Signature: string;
    FullID, PhysicalFileSlot, NamespaceSlot: Cardinal;
    Injected: Boolean;
  end;
  TxeOwnedField = record
    Path, State, Reason: string; // copied / missing / unsupported / budget
    Payload: TBytes;
  end;
  TxeOwnedOccurrence = record
    Identity: TxeOwnedIdentity;
    CellID: Cardinal;
    CellResolved: Boolean;
    Subgroup: Integer;
    IsPartial: Boolean;
  end;
  TxeOwnedReadSetRow = record
    FullID: Cardinal;
    Outcome: string; // selected IDs only: member / deleted / moved-out / unresolved
    Winner: TxeOwnedIdentity;
    WinnerCellID: Cardinal;
    WinnerCellResolved, Deleted, InitiallyDisabled, Persistent: Boolean;
    Sources: TArray<TxeOwnedOccurrence>;
    Fields: array[0..5] of TxeOwnedField;
    MaterializationReason: string;
    MissingMembers, IgnoredMembers: TArray<string>;
  end;
  TxeOwnedReadSet = record
    Complete, FieldsComplete, DiscoveryComplete: Boolean;
    StopReason, NativeExceptionClass: string;
    Target: TxeOwnedIdentity;
    Rows: TArray<TxeOwnedReadSetRow>;
    FilesConsidered, FilesPinned, FilesCompleted, RecordVisits, CandidatesPinned: Integer;
    DiscoveryResolved, DiscoveryUnresolved: Integer; // global physical discovery, not rows
    PhysicalMatches, UniqueReferences, AncestrySteps, FieldVisits: Integer;
    Members, DeletedRows, MovedOutRows, UnresolvedRows: Integer; // selected output only
    FieldsCopied, FieldsMissing, FieldsUnsupported: Integer;
    OwnedBytes, PayloadBytes: Int64; // accounted DTO/string/payload bytes, not heap total
    PinMilliseconds, ResolveMilliseconds: Int64;
    PrepassVisits: Integer;
    PlannedPinBytes, PrepassMilliseconds, ColdPlannedBytes: Int64;
    ColdRecords, MaterializationFailures: Integer;
    // Separate opt-in metadata channel: never charged as part of a row and
    // deliberately absent from the original netstrings-v1 encoding.
    Diagnostics: TReadSetDiagnostics;
  end;

function xeAcquireOwnedReadSet(const Files: TArray<IwbFile>;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost): TxeOwnedReadSet;
function xeAcquireOwnedReadSetFromProvider(const FilesProvider: TxeReadSetFilesProvider;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost): TxeOwnedReadSet;
function xeAcquireOwnedReadSetFromProviderWithDiagnostics(const FilesProvider: TxeReadSetFilesProvider;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost;
  const DiagnosticBudget: TReadSetDiagnosticBudget): TxeOwnedReadSet;

implementation

uses
  Windows, Classes, Diagnostics, Generics.Collections, wbImplementation;

type
  PReadSetDiagnosticBudget = ^TReadSetDiagnosticBudget;
  // These native references NEVER appear in the owned result.
  TNativePin = record
    RecordRef: IwbMainRecord;
    ElementPin: IwbContainerElementRef;
    FileRef: IwbFile;
    FullID, CellID: Cardinal;
    CellResolved: Boolean;
    Subgroup: Integer;
  end;
  TLogicalPins = class
    Indices: TList<Integer>;
    constructor Create;
    destructor Destroy; override;
  end;
  EReadSetBudget = class(Exception);

constructor TLogicalPins.Create;
begin
  inherited;
  Indices := TList<Integer>.Create;
end;

destructor TLogicalPins.Destroy;
begin
  Indices.Free;
  inherited;
end;

function AcquireInsideNonPump(const Files: TArray<IwbFile>;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost;
  DiagnosticBudget: PReadSetDiagnosticBudget): TxeOwnedReadSet;
var
  R: TxeOwnedReadSet;
  Pins: TList<TNativePin>;
  FilePins: TArray<IwbContainerElementRef>;
  Logical: TObjectDictionary<Cardinal, TLogicalPins>;
  Order: TList<Cardinal>;
  TargetFile, F: IwbFile;
  Candidate, Winner, Target: IwbMainRecord;
  WinnerPin: IwbContainerElementRef;
  Pin: TNativePin;
  Bucket: TLogicalPins;
  Row: TxeOwnedReadSetRow;
  Source: TxeOwnedOccurrence;
  DataElement, FieldElement: IwbElement;
  DataContainer: IwbContainer;
  PathPins: TList<IwbContainerElementRef>;
  FieldPin: IwbContainerElementRef;
  Snapshot: TwbLeafPayloadSnapshot;
  Value: TwbStaticLeafValue;
  Reason: string;
  FileIndex, RecordIndex, Count, RowIndex, ActiveRowIndex, I: Integer;
  Key: Cardinal;
  AnyUnresolved: Boolean;
  Timer: TStopwatch;
  PlannedCandidates: Integer;
  SelectedTraversalFinished: Boolean;

  function FinishResult: TxeOwnedReadSet;
  begin
    // Called BEFORE Exit copies the result, including every early-return path.
    // This is owned-only work; no native lookup or message pumping occurs.
    if Assigned(DiagnosticBudget) then
      R.Diagnostics := ReadSetDiagnosticsFinalise(R.Diagnostics,
        SelectedTraversalFinished, R.DiscoveryComplete);
    Result := R;
  end;

  procedure RecordField(const Field: TxeOwnedField;
    const Context: TwbReadRejectionContext);
  var State: TReadSetDiagnosticState;
  begin
    if not Assigned(DiagnosticBudget) then Exit;
    if Field.State = 'missing' then State := rdsMissing
    else if Field.State = 'unsupported' then State := rdsUnsupported
    else Exit;
    ReadSetDiagnosticField(R.Diagnostics, Row.FullID, Row.Winner.FileName,
      State, Field.Path, Field.Reason, Context);
  end;

  procedure Charge(Bytes: Int64);
  begin
    if (Bytes < 0) or (R.OwnedBytes > Request.Budget.MaxOwnedBytes - Bytes) then
      raise EReadSetBudget.Create('owned_budget');
    Inc(R.OwnedBytes, Bytes);
  end;

  function OwnText(const Text: string): string;
  begin
    Charge(TEncoding.UTF8.GetByteCount(Text));
    Result := Text; // Delphi managed strings retain independent COW ownership
  end;

  function Identity(const Rec: IwbMainRecord): TxeOwnedIdentity;
  var
    ID: TwbFormID;
    PhysicalFile: IwbFile;
  begin
    Result := Default(TxeOwnedIdentity);
    PhysicalFile := Rec._File;
    if not Assigned(PhysicalFile) then raise Exception.Create('record_without_file');
    Result.FileName := OwnText(PhysicalFile.FileName);
    Result.Signature := OwnText(string(Rec.Signature));
    ID := Rec.LoadOrderFormID;
    Result.FullID := ID.ToCardinal;
    Result.PhysicalFileSlot := PhysicalFile.LoadOrderFileID.BaseFormID;
    Result.NamespaceSlot := ID.FileID.BaseFormID;
    Result.Injected := Rec.IsInjected;
  end;

  function NearestCell(const Rec: IwbMainRecord; out Cell: Cardinal;
    out Subgroup: Integer): Boolean;
  var
    Container: IwbContainer;
    Owner: IwbMainRecord;
    Group: IwbGroupRecord;
    Seen: TList<IwbContainer>;
  begin
    Cell := 0;
    Subgroup := -1;
    Result := False;
    Seen := TList<IwbContainer>.Create;
    try
      Container := Rec.Container;
      while Assigned(Container) do begin
        if R.AncestrySteps >= Request.Budget.MaxAncestrySteps then
          raise EReadSetBudget.Create('ancestry_budget');
        Inc(R.AncestrySteps);
        if Seen.Contains(Container) then Exit;
        Seen.Add(Container);
        if Supports(Container, IwbMainRecord, Owner) and (Owner.Signature = 'CELL') then begin
          Cell := Owner.LoadOrderFormID.ToCardinal;
          Exit(True);
        end;
        if Supports(Container, IwbGroupRecord, Group) then begin
          if (Subgroup = -1) and (Group.GroupType in [8, 9, 10]) then Subgroup := Group.GroupType;
          Owner := Group.ChildrenOf; // native file-local label/master visibility
          if Assigned(Owner) and (Owner.Signature = 'CELL') then begin
            Cell := Owner.LoadOrderFormID.ToCardinal;
            Exit(True);
          end;
        end;
        Container := Container.Container;
      end;
    finally
      Seen.Free;
    end;
  end;

  function WinnerIsLoaded(const Rec: IwbMainRecord): Boolean;
  begin
    Result := False;
    for var Loaded in Files do if Loaded = Rec._File then Exit(True);
  end;

  procedure CopyFields;
  var
    Field: TxeOwnedField;
    Container: IwbContainer;
    Child: IwbElement;
    Definition: IwbNamedDef;
    Parts: TArray<string>;
    Found: Boolean;
    Materialization: TwbReadMaterialization;
    HasMissingData: Boolean;
    NoContext: TwbReadRejectionContext;
  begin
    NoContext := Default(TwbReadRejectionContext);
    if Assigned(DiagnosticBudget) then
      Found := wbTryMaterializeExistingMembersWithContext(Winner, Request.Budget.MaxColdRecordBytes, Materialization)
    else
      Found := wbTryMaterializeExistingMembers(Winner, Request.Budget.MaxColdRecordBytes, Materialization);
    Row.MaterializationReason := OwnText(Materialization.Reason);
    if Materialization.WasCold then Inc(R.ColdRecords);
    if R.ColdPlannedBytes > High(Int64) - Materialization.PlannedColdBytes then
      raise EReadSetBudget.Create('cold_accounting_overflow');
    Inc(R.ColdPlannedBytes, Materialization.PlannedColdBytes);
    HasMissingData := False;
    Charge(Int64(Length(Materialization.MissingSignatures) + Length(Materialization.IgnoredSignatures)) * SizeOf(string));
    SetLength(Row.MissingMembers, Length(Materialization.MissingSignatures));
    for var J := 0 to High(Row.MissingMembers) do begin
      Row.MissingMembers[J] := OwnText(string(Materialization.MissingSignatures[J]));
      HasMissingData := HasMissingData or (Materialization.MissingSignatures[J] = 'DATA');
    end;
    SetLength(Row.IgnoredMembers, Length(Materialization.IgnoredSignatures));
    for var J := 0 to High(Row.IgnoredMembers) do
      Row.IgnoredMembers[J] := OwnText(string(Materialization.IgnoredSignatures[J]));
    if not Found then begin
      if Materialization.Reason = 'cold_record_budget' then
        raise EReadSetBudget.Create('cold_record_budget');
      Inc(R.MaterializationFailures);
      if Assigned(DiagnosticBudget) then
        ReadSetDiagnosticMaterialization(R.Diagnostics, Row.FullID,
          Row.Winner.FileName, Materialization.Reason, Materialization.RejectionContext);
      R.FieldsComplete := False;
      for var J := 0 to 5 do begin
        Row.Fields[J].Path := OwnText(Request.DataPaths[J]);
        Row.Fields[J].Reason := OwnText(Materialization.Reason);
        if HasMissingData then begin Row.Fields[J].State := OwnText('missing'); Inc(R.FieldsMissing); end
        else begin Row.Fields[J].State := OwnText('unsupported'); Inc(R.FieldsUnsupported); end;
        RecordField(Row.Fields[J], Materialization.RejectionContext);
      end;
      Exit;
    end;
    // Signature discovery handles arbitrary header/subrecord offsets. Native
    // path materialization occurs in the non-pump scope; 3B copy never rebuilds.
    Found := wbTryGetReadMaterializationData(Winner, DataElement, Reason);
    if not Found and (Reason <> 'missing_data') then begin
      R.FieldsComplete := False;
      for var J := 0 to 5 do begin
        Row.Fields[J].Path := OwnText(Request.DataPaths[J]);
        Row.Fields[J].State := OwnText('unsupported'); Row.Fields[J].Reason := OwnText(Reason);
        Inc(R.FieldsUnsupported);
        RecordField(Row.Fields[J], NoContext);
      end;
      Exit;
    end;
    DataContainer := nil;
    if Assigned(DataElement) then Supports(DataElement, IwbContainer, DataContainer);
    for var FieldIndex := 0 to 5 do begin
      Field := Default(TxeOwnedField);
      Field.Path := OwnText(Request.DataPaths[FieldIndex]);
      FieldElement := nil;
      FieldPin := nil;
      PathPins.Clear;
      Container := DataContainer;
      // Resolve only static declaration names. ElementByPath/ElementByName can
      // fall back to display getters for a missing name. Retain EACH parent
      // element-ref until the copy ends, so nested lazy containers cannot reset
      // between finding the leaf and qualifying its original declaration.
      Parts := Field.Path.Split(['\']);
      for var Part in Parts do begin
        FieldElement := nil;
        if not Assigned(Container) or (Part = '') then Break;
        PathPins.Add(Container as IwbContainerElementRef);
        Found := False;
        for var ChildIndex := 0 to Container.ElementCount - 1 do begin
          if R.FieldVisits >= Request.Budget.MaxFieldVisits then
            raise EReadSetBudget.Create('field_visit_budget');
          Inc(R.FieldVisits);
          Child := Container.Elements[ChildIndex];
          if not Assigned(Child) then Continue;
          Definition := Child.Def;
          if Assigned(Definition) and SameText(Definition.Name, Part) then begin
            FieldElement := Child;
            Found := True;
            Break;
          end;
        end;
        if not Found then begin FieldElement := nil; Break; end;
        Container := nil;
        Supports(FieldElement, IwbContainer, Container);
      end;
      if not Assigned(FieldElement) then begin
        Field.State := OwnText('missing');
        Inc(R.FieldsMissing);
        RecordField(Field, NoContext);
        R.FieldsComplete := False;
      end else begin
        FieldPin := nil;
        Supports(FieldElement, IwbContainerElementRef, FieldPin);
        if not wbTryCopyStableLeafPayload(FieldElement, 8, Snapshot, Reason)
          or not wbTryDecodeStaticLeafPayload(FieldElement, Snapshot, 0, Value, Reason) then begin
          Field.State := OwnText('unsupported');
          Field.Reason := OwnText(Reason);
          Inc(R.FieldsUnsupported);
          RecordField(Field, NoContext);
          R.FieldsComplete := False;
        end else if not (Value.Kind in [slkFloat32, slkFloat64]) then begin
          Field.State := OwnText('unsupported');
          Field.Reason := OwnText('not_float');
          Inc(R.FieldsUnsupported);
          RecordField(Field, NoContext);
          R.FieldsComplete := False;
        end else begin
          if R.PayloadBytes > Request.Budget.MaxPayloadBytes - Length(Snapshot.Payload) then
            raise EReadSetBudget.Create('payload_budget');
          Charge(Length(Snapshot.Payload));
          Field.Payload := Copy(Snapshot.Payload); // no SDK/definition/pointer escapes
          Field.State := OwnText('copied');
          Inc(R.PayloadBytes, Length(Field.Payload));
          Inc(R.FieldsCopied);
        end;
      end;
      Row.Fields[FieldIndex] := Field;
      Snapshot := Default(TwbLeafPayloadSnapshot);
      FieldPin := nil; FieldElement := nil; Child := nil; Container := nil;
      Definition := nil; PathPins.Clear;
    end;
  end;

begin
  R := Default(TxeOwnedReadSet);
  SelectedTraversalFinished := False;
  if Assigned(DiagnosticBudget) then ReadSetDiagnosticsInit(R.Diagnostics, DiagnosticBudget^);
  ActiveRowIndex := -1;
  Pins := nil; Logical := nil; Order := nil; PathPins := nil;
  try
    Pins := TList<TNativePin>.Create;
    Logical := TObjectDictionary<Cardinal, TLogicalPins>.Create([doOwnsValues]);
    Order := TList<Cardinal>.Create;
    PathPins := TList<IwbContainerElementRef>.Create;
    try
      try
        // Recheck admission after entering the host's existing non-pump scope.
        if not Host.CheckQuiescent(1, Reason) then begin R.StopReason := Reason; Exit(FinishResult); end;
        if Length(Files) > Request.Budget.MaxFiles then
          raise EReadSetBudget.Create('file_budget');
        // Pure prescan: no ID, parent, value, lookup or initializer calls.
        // Planned storage is bounded before pin-array/list allocation, not a
        // promise about the allocator or native heap peak.
        Timer := TStopwatch.StartNew; PlannedCandidates := 0;
        R.PlannedPinBytes := Int64(Length(Files)) * SizeOf(IwbContainerElementRef);
        for var FileRef in Files do begin
          if not Assigned(FileRef) then begin R.StopReason := 'nil_loaded_file'; Exit(FinishResult); end;
          for var J := 0 to FileRef.RecordCount - 1 do begin
            if R.PrepassVisits >= Request.Budget.MaxRecordVisits then raise EReadSetBudget.Create('prepass_visit_budget');
            Inc(R.PrepassVisits);
            Candidate := FileRef.Records[J];
            if Assigned(Candidate) and (Candidate.Signature = 'REFR') then begin
              if PlannedCandidates >= Request.Budget.MaxCandidates then raise EReadSetBudget.Create('candidate_budget');
              Inc(PlannedCandidates);
              if R.PlannedPinBytes > High(Int64) - SizeOf(TNativePin) then raise EReadSetBudget.Create('pin_plan_overflow');
              Inc(R.PlannedPinBytes, SizeOf(TNativePin));
            end;
          end;
        end;
        R.PrepassMilliseconds := Timer.ElapsedMilliseconds;
        if R.PlannedPinBytes > Request.Budget.MaxPlannedPinBytes then raise EReadSetBudget.Create('planned_pin_budget');
        SetLength(FilePins, Length(Files));
        Pins.Capacity := PlannedCandidates;
        Timer := TStopwatch.StartNew;
        for FileIndex := 0 to High(Files) do begin
          if R.FilesConsidered >= Request.Budget.MaxFiles then
            raise EReadSetBudget.Create('file_budget');
          Inc(R.FilesConsidered);
          F := Files[FileIndex];
          if not Assigned(F) then begin R.StopReason := 'nil_loaded_file'; Exit(FinishResult); end;
          for I := 0 to FileIndex - 1 do if SameText(Files[I].FileName, F.FileName) then begin
            R.StopReason := 'duplicate_loaded_file'; Exit(FinishResult);
          end;
          FilePins[FileIndex] := F as IwbContainerElementRef;
          Inc(R.FilesPinned);
          if SameText(F.FileName, Request.TargetFile) then TargetFile := F;
          Count := F.RecordCount;
          for RecordIndex := 0 to Count - 1 do begin
            if R.RecordVisits >= Request.Budget.MaxRecordVisits then
              raise EReadSetBudget.Create('record_visit_budget');
            Inc(R.RecordVisits);
            Candidate := F.Records[RecordIndex];
            if not Assigned(Candidate) or (Candidate.Signature <> 'REFR') then Continue;
            if Pins.Count >= Request.Budget.MaxCandidates then
              raise EReadSetBudget.Create('candidate_budget');
            Pin.RecordRef := Candidate;
            Pin.FileRef := F;
            Pin.ElementPin := Candidate as IwbContainerElementRef;
            Pins.Add(Pin);
            Inc(R.CandidatesPinned);
          end;
          Inc(R.FilesCompleted);
        end;
        R.PinMilliseconds := Timer.ElapsedMilliseconds;
        Timer := TStopwatch.StartNew;
        // The FIRST ID/ancestry/winner lookup is after EVERY file's candidates
        // have been retained. FindFormID is allowed to compact holes only now.
        if not Assigned(TargetFile) then begin R.StopReason := 'target_file_not_loaded'; Exit(FinishResult); end;
        Target := TargetFile.ContainedRecordByLoadOrderFormID[TwbFormID.FromCardinal(Request.TargetFullID), True];
        if not Assigned(Target) or (Target._File <> TargetFile)
          or (Target.LoadOrderFormID.ToCardinal <> Request.TargetFullID)
          or (Target.Signature <> 'CELL') then begin
          R.StopReason := 'exact_target_not_found'; Exit(FinishResult);
        end;
        R.Target := Identity(Target);
        // Discovery stays global, but only a physical occurrence actually
        // resolved to the target selects an ID. Unresolved discovery cannot be
        // silently called "outside", nor copied into the target's output rows.
        for I := 0 to Pins.Count - 1 do begin
          Pin := Pins[I];
          Candidate := Pin.RecordRef;
          if Candidate._File <> Pin.FileRef then begin R.StopReason := 'physical_owner_mismatch'; Exit(FinishResult); end;
          Pin.FullID := Candidate.LoadOrderFormID.ToCardinal;
          Pin.CellResolved := NearestCell(Candidate, Pin.CellID, Pin.Subgroup);
          Pins[I] := Pin;
          if not Pin.CellResolved then Inc(R.DiscoveryUnresolved)
          else begin
            Inc(R.DiscoveryResolved);
            if Pin.CellID = Request.TargetFullID then begin
              Inc(R.PhysicalMatches);
              if not Logical.ContainsKey(Pin.FullID) then begin
                Bucket := TLogicalPins.Create;
                Logical.Add(Pin.FullID, Bucket);
                Order.Add(Pin.FullID);
              end;
            end;
          end;
        end;
        R.DiscoveryComplete := R.DiscoveryUnresolved = 0;
        // Selection is now frozen. Retain EVERY supplied physical occurrence
        // for each selected ID, including moved/partial/unresolved chain tails.
        for I := 0 to Pins.Count - 1 do
          if Logical.TryGetValue(Pins[I].FullID, Bucket) then Bucket.Indices.Add(I);
        Order.Sort;
        R.UniqueReferences := Order.Count;
        Charge(Int64(Order.Count) * SizeOf(TxeOwnedReadSetRow));
        SetLength(R.Rows, Order.Count);
        R.Complete := R.DiscoveryComplete;
        R.FieldsComplete := True;
        for RowIndex := 0 to Order.Count - 1 do begin
          // A FOR control variable is undefined after normal termination. Only
          // this separately managed index may be consulted by exception paths.
          Row := Default(TxeOwnedReadSetRow);
          ActiveRowIndex := RowIndex;
          Key := Order[RowIndex];
          Row.FullID := Key;
          Bucket := Logical[Key];
          AnyUnresolved := False;
          Charge(Int64(Bucket.Indices.Count) * SizeOf(TxeOwnedOccurrence));
          SetLength(Row.Sources, Bucket.Indices.Count);
          for I := 0 to Bucket.Indices.Count - 1 do begin
            Pin := Pins[Bucket.Indices[I]];
            Candidate := Pin.RecordRef;
            Source := Default(TxeOwnedOccurrence);
            Source.Identity := Identity(Candidate);
            Source.CellResolved := Pin.CellResolved;
            Source.CellID := Pin.CellID;
            Source.Subgroup := Pin.Subgroup;
            Source.IsPartial := Candidate.IsPartialForm;
            AnyUnresolved := AnyUnresolved or not Source.CellResolved;
            Row.Sources[I] := Source;
          end;
          Candidate := Pins[Bucket.Indices[0]].RecordRef;
          Winner := Candidate.WinningOverride; // global, not header/file-visible winner
          WinnerPin := nil;
          if Assigned(Winner) then WinnerPin := Winner as IwbContainerElementRef;
          if not Assigned(Winner) or not WinnerIsLoaded(Winner)
            or (Winner.Signature <> 'REFR') or (Winner.LoadOrderFormID.ToCardinal <> Key) then begin
            Row.Outcome := OwnText('unresolved');
            R.Complete := False;
          end else begin
            Row.Winner := Identity(Winner);
            Row.Deleted := Winner.IsDeleted;
            Row.InitiallyDisabled := Winner.IsInitiallyDisabled;
            Row.Persistent := Winner.IsPersistent;
            Row.WinnerCellResolved := NearestCell(Winner, Row.WinnerCellID, Count);
            if AnyUnresolved or not Row.WinnerCellResolved then begin
              Row.Outcome := OwnText('unresolved'); R.Complete := False;
            end else if Row.Deleted then Row.Outcome := OwnText('deleted')
            else if Row.WinnerCellID = Request.TargetFullID then begin
              Row.Outcome := OwnText('member');
              CopyFields;
            end else Row.Outcome := OwnText('moved-out');
          end;
          if Row.Outcome = 'member' then Inc(R.Members)
          else if Row.Outcome = 'deleted' then Inc(R.DeletedRows)
          else if Row.Outcome = 'moved-out' then Inc(R.MovedOutRows)
          else Inc(R.UnresolvedRows);
          R.Rows[RowIndex] := Row;
          ActiveRowIndex := -1;
        end;
        SelectedTraversalFinished := True;
        if not R.DiscoveryComplete then R.StopReason := 'unresolved_discovery'
        else if not R.Complete then R.StopReason := 'unresolved_membership';
        R.ResolveMilliseconds := Timer.ElapsedMilliseconds;
      except
        on E: EReadSetBudget do begin
          R.Complete := False; R.FieldsComplete := False; R.StopReason := E.Message;
          if (ActiveRowIndex >= 0) and (ActiveRowIndex < Length(R.Rows)) then begin
            R.Rows[ActiveRowIndex] := Row;
            SetLength(R.Rows, ActiveRowIndex + 1);
            ActiveRowIndex := -1;
          end;
        end;
        on E: EAccessViolation do raise;
        on E: EInvalidPointer do raise;
        on E: EReadSetDiagnosticOverflow do raise;
        on E: Exception do begin
          R.Complete := False; R.FieldsComplete := False;
          R.StopReason := 'native_exception'; R.NativeExceptionClass := E.ClassName;
          if (ActiveRowIndex >= 0) and (ActiveRowIndex < Length(R.Rows)) then begin
            R.Rows[ActiveRowIndex] := Row;
            SetLength(R.Rows, ActiveRowIndex + 1);
            ActiveRowIndex := -1;
          end;
        end;
      end;
    finally
      Snapshot := Default(TwbLeafPayloadSnapshot);
      FieldPin := nil; FieldElement := nil; DataContainer := nil; DataElement := nil;
      PathPins.Clear;
      WinnerPin := nil; Winner := nil; Candidate := nil; Target := nil;
      Pin := Default(TNativePin);
      Pins.Clear; FilePins := nil; F := nil; TargetFile := nil;
    end;
  finally
    // Release pins while source buffers/owning caller session are still alive.
    FieldPin := nil; WinnerPin := nil; Pins.Free; FilePins := nil;
    Logical.Free; Order.Free; PathPins.Free;
  end;
  Result := FinishResult;
end;

function AcquireProviderInsideNonPump(const FilesProvider: TxeReadSetFilesProvider;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost;
  DiagnosticBudget: PReadSetDiagnosticBudget): TxeOwnedReadSet;
var
  Files: TArray<IwbFile>;
  Reason: string;
  InProvider: Boolean;
begin
  Result := Default(TxeOwnedReadSet);
  if Assigned(DiagnosticBudget) then begin
    ReadSetDiagnosticsInit(Result.Diagnostics, DiagnosticBudget^);
    Result.Diagnostics := ReadSetDiagnosticsFinalise(Result.Diagnostics, False, False);
  end;
  InProvider := False;
  try
    if not Host.CheckQuiescent(1, Reason) then begin Result.StopReason := Reason; Exit; end;
    InProvider := True;
    Files := FilesProvider();
    InProvider := False;
    Result := AcquireInsideNonPump(Files, Request, Host, DiagnosticBudget);
  except
    on E: EAccessViolation do raise;
    on E: EInvalidPointer do raise;
    on E: EReadSetDiagnosticOverflow do raise;
    on E: Exception do begin
      Result.Complete := False; Result.FieldsComplete := False;
      if InProvider then Result.StopReason := 'provider_exception' else Result.StopReason := 'native_exception';
      Result.NativeExceptionClass := E.ClassName;
    end;
  end;
  // Provider return temporaries and ALL native references finalize in this
  // frame before the outer caller unlocks, including exceptional exits.
end;

function AcquireFromProvider(const FilesProvider: TxeReadSetFilesProvider;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost;
  DiagnosticBudget: PReadSetDiagnosticBudget): TxeOwnedReadSet;
var
  Reason: string;
begin
  Result := Default(TxeOwnedReadSet);
  if Assigned(DiagnosticBudget) then begin
    // Validate and initialise even for pre-admission failures. Old request
    // builders retain their exact layout and never supply an implicit flag.
    ReadSetDiagnosticsInit(Result.Diagnostics, DiagnosticBudget^);
    Result.Diagnostics := ReadSetDiagnosticsFinalise(Result.Diagnostics, False, False);
  end;
  if not Assigned(FilesProvider) then begin Result.StopReason := 'files_provider_unqualified'; Exit; end;
  if not Assigned(Host) then begin Result.StopReason := 'host_unqualified'; Exit; end;
  if GetCurrentThreadID <> MainThreadID then begin Result.StopReason := 'not_main_thread'; Exit; end;
  if not Assigned(wbLockProcessMessages) or not Assigned(wbUnLockProcessMessages)
    or (@wbLockProcessMessages = @DummyIntegerFunction)
    or (@wbUnLockProcessMessages = @DummyIntegerFunction) then begin
    Result.StopReason := 'nonpump_hooks_unqualified'; Exit;
  end;
  if not Host.CheckQuiescent(0, Reason) then begin Result.StopReason := Reason; Exit; end;
  if (Request.Budget.MaxFiles < 1) or (Request.Budget.MaxRecordVisits < 1)
    or (Request.Budget.MaxFieldVisits < 1) or (Request.Budget.MaxCandidates < 1)
    or (Request.Budget.MaxAncestrySteps < 1) or (Request.Budget.MaxOwnedBytes < 1)
    or (Request.Budget.MaxPayloadBytes < 0) or (Request.Budget.MaxPlannedPinBytes < 1)
    or (Request.Budget.MaxColdRecordBytes < 1) or (Request.TargetFile = '') then begin
    Result.StopReason := 'invalid_explicit_request'; Exit;
  end;
  for var I := 0 to 5 do if Request.DataPaths[I] = '' then begin
    Result.StopReason := 'missing_selected_data_path'; Exit;
  end;
  wbLockProcessMessages;
  try
    // The callee owns ALL SDK locals and compiler-generated managed-record
    // temporaries. Its finalization (including exception unwinding) must finish
    // before this outer frame unlocks; clearing named pins alone is not enough.
    Result := AcquireProviderInsideNonPump(FilesProvider, Request, Host, DiagnosticBudget);
  finally
    wbUnLockProcessMessages;
  end;
end;

function xeAcquireOwnedReadSetFromProvider(const FilesProvider: TxeReadSetFilesProvider;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost): TxeOwnedReadSet;
begin
  Result := AcquireFromProvider(FilesProvider, Request, Host, nil);
end;

function xeAcquireOwnedReadSetFromProviderWithDiagnostics(const FilesProvider: TxeReadSetFilesProvider;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost;
  const DiagnosticBudget: TReadSetDiagnosticBudget): TxeOwnedReadSet;
begin
  Result := AcquireFromProvider(FilesProvider, Request, Host, @DiagnosticBudget);
end;

function xeAcquireOwnedReadSet(const Files: TArray<IwbFile>;
  const Request: TxeReadSetRequest; const Host: IxeReadSetHost): TxeOwnedReadSet;
var
  Provider: TxeReadSetFilesProvider;
begin
  Provider := function: TArray<IwbFile>
    begin Result := Files; end;
  Result := xeAcquireOwnedReadSetFromProvider(Provider, Request, Host);
end;

end.
