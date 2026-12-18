{******************************************************************************

  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.

*******************************************************************************}

unit xeAutomationCommandsRecords;

interface

uses
  JsonDataObjects,
  wbInterface,
  xeAutomationConflictSnapshot,
  xeAutomationDataLookup,
  xeAutomationObjectModel;

procedure xeAutomationRegisterRecordsCommands;
// Shared by owned-edit LAND commands so override creation uses the normal
// native master preflight, consent, ownership and copy refusal checks.
function xeAutomationRecordsCopyInto(const AArgs: TJsonObject): TJsonObject;

implementation

uses
  Classes,
  SysUtils,
  Hash,
  wbDefinitionsSignatures,
  wbImplementation,
  xeAutomationErrors,
  xeAutomationSession,
  xeAutomationMutationPolicy,
  xeAutomationReadSetMeasurement,
  xeAutomationRegistry,
  xeAutomationTypes;

const
  xeAutomationRecordsListLimit = 100;

type
  TxeAutomationCreateParentSpec = record
    HasParent: Boolean;
    FileName: string;
    FormId: Cardinal;
    HasSubGroup: Boolean;
    SubGroup: string;
    HasCoords: Boolean;
    CoordX: SmallInt;
    CoordY: SmallInt;
  end;

function xeAutomationCompareFileLoadOrder(AList: TStringList; AIndex1, AIndex2: Integer): Integer;
var
  lFile1: IwbFile;
  lFile2: IwbFile;
begin
  if AIndex1 = AIndex2 then
    Exit(0);

  lFile1 := IwbFile(Pointer(AList.Objects[AIndex1]));
  lFile2 := IwbFile(Pointer(AList.Objects[AIndex2]));
  if Assigned(lFile1) and Assigned(lFile2) then begin
    Result := lFile1.LoadOrder - lFile2.LoadOrder;
    if Result <> 0 then
      Exit;
  end else if Assigned(lFile1) then
    Exit(-1)
  else if Assigned(lFile2) then
    Exit(1);

  Result := AnsiCompareText(AList[AIndex1], AList[AIndex2]);
end;

function xeAutomationNewMasterReport: TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.A['added'];
  Result.A['alreadyPresent'];
  Result.A['skipped'];
end;

procedure xeAutomationCaptureFileMasters(const AFile: IwbFile; const AMasters: TStrings);
var
  i: Integer;
begin
  AMasters.Clear;
  for i := 0 to Pred(AFile.MasterCount[True]) do
    AMasters.Add(AFile.Masters[i, True].FileName);
end;

function xeAutomationMasterAlreadyPresent(const AMasters: TStrings; const AFileName: string): Boolean;
begin
  Result := AMasters.IndexOf(AFileName) >= 0;
end;

function xeAutomationCollectCopyRequiredMasters(const ASourceRecord: IwbMainRecord; const AAsNew,
  ADeepCopy: Boolean): TStringList;
var
  lMasters: TwbFilesSet;
  lFile: IwbFile;
  lChildGroup: IwbGroupRecord;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  try
    lMasters := TwbFilesSet.Create;
    try
      // Required-master collection is delegated to xEdit's native walker so copy_into
      // follows the same dependency rules as GUI copy operations for override/new modes.
      ASourceRecord.ReportRequiredMasters(lMasters, AAsNew, True, True);
      // Deep-copying a record with a child group uses the GUI's child-group copy seam,
      // so master preflight must include child-only dependencies before copy/add checks.
      if ADeepCopy and Supports(ASourceRecord.ChildGroup, IwbGroupRecord, lChildGroup) then
        lChildGroup.ReportRequiredMasters(lMasters, AAsNew);
      for lFile in lMasters do
        Result.AddObject(lFile.FileName, Pointer(lFile));
    finally
      lMasters.Free;
    end;
    Result.Sorted := False;
    Result.CustomSort(xeAutomationCompareFileLoadOrder);
  except
    Result.Free;
    raise;
  end;
end;

function xeAutomationApplyCopyRequiredMasters(const ATargetFile: IwbFile; const ARequested: TStrings;
  const AAddRequiredMasters: Boolean): TJsonObject;
var
  lBefore: TStringList;
  lAfter: TStringList;
  lToAdd: TStringList;
  lMasterFile: IwbFile;
  i: Integer;
begin
  Result := xeAutomationNewMasterReport;
  try
    lBefore := nil;
    lAfter := nil;
    lToAdd := nil;
    try
      lBefore := TStringList.Create;
      lAfter := TStringList.Create;
      lToAdd := TStringList.Create;
      lBefore.Sorted := True;
      lBefore.Duplicates := dupIgnore;
      lAfter.Sorted := True;
      lAfter.Duplicates := dupIgnore;
      lToAdd.Sorted := True;
      lToAdd.Duplicates := dupIgnore;

      xeAutomationCaptureFileMasters(ATargetFile, lBefore);

      for i := 0 to Pred(ARequested.Count) do begin
        lMasterFile := IwbFile(Pointer(ARequested.Objects[i]));
        if SameText(ARequested[i], ATargetFile.FileName) then begin
          Result.A['skipped'].Add(ARequested[i]);
          Continue;
        end;

        if xeAutomationMasterAlreadyPresent(lBefore, ARequested[i]) then begin
          Result.A['alreadyPresent'].Add(ARequested[i]);
          Continue;
        end;

        if not AAddRequiredMasters then
          lToAdd.AddObject(ARequested[i], ARequested.Objects[i])
        else begin
          if Assigned(lMasterFile) and (lMasterFile.LoadOrder >= ATargetFile.LoadOrder) then
            raise xeAutomationInvalidTarget(Format(
              'Automation required master "%s" can not be added to "%s" because it does not load before the target',
              [ARequested[i], ATargetFile.FileName]
            ));
          lToAdd.AddObject(ARequested[i], ARequested.Objects[i]);
        end;
      end;

      if (lToAdd.Count > 0) and not AAddRequiredMasters then
        raise xeAutomationMutationNotAllowed(
          'Automation copy requires missing masters and addRequiredMasters is false'
        );

      if lToAdd.Count > 0 then begin
        lToAdd.Sorted := False;
        lToAdd.CustomSort(xeAutomationCompareFileLoadOrder);
        try
          ATargetFile.AddMastersIfMissing(lToAdd, True, True);
        except
          on E: ExeAutomationError do
            raise;
          on E: Exception do
            raise xeAutomationInvalidTarget(Format(
              'Automation required masters could not be added to "%s": %s',
              [ATargetFile.FileName, E.Message]
            ));
        end;
      end;

      xeAutomationCaptureFileMasters(ATargetFile, lAfter);
      for i := 0 to Pred(lToAdd.Count) do
        if not xeAutomationMasterAlreadyPresent(lBefore, lToAdd[i]) and xeAutomationMasterAlreadyPresent(lAfter, lToAdd[i]) then
          Result.A['added'].Add(lToAdd[i])
        else if xeAutomationMasterAlreadyPresent(lAfter, lToAdd[i]) then
          Result.A['alreadyPresent'].Add(lToAdd[i])
        else
          Result.A['skipped'].Add(lToAdd[i]);
    finally
      lToAdd.Free;
      lAfter.Free;
      lBefore.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

function xeAutomationReadBooleanArgDefault(const AArgs: TJsonObject; const AName: string;
  const ADefault: Boolean): Boolean;
var
  lHasValue: Boolean;
begin
  Result := xeAutomationReadBooleanArg(AArgs, AName, lHasValue);
  if not lHasValue then
    Result := ADefault;
end;

function xeAutomationReadIncludeParentsArg(const AArgs: TJsonObject): Boolean;
begin
  Result := xeAutomationReadBooleanArgDefault(AArgs, 'includeParents', False);
end;

function xeAutomationRequireCreatableRecordSignature(const AArgs: TJsonObject): string;
begin
  Result := UpperCase(xeAutomationRequireStringArg(AArgs, 'signature'));
end;

function xeAutomationInvalidCreateParentRequest(const AMessage, AInvalidField: string): ExeAutomationError;
var
  lDetails: TJsonObject;
begin
  lDetails := TJsonObject.Create;
  try
    if AInvalidField <> '' then
      lDetails.S['invalidField'] := AInvalidField;
    Result := xeAutomationNewError(xeAutomationErrorInvalidRequest, AMessage, lDetails);
  finally
    lDetails.Free;
  end;
end;

function xeAutomationUnsupportedCreateParentRequest(const AParentSignature, AMessage: string): ExeAutomationError;
var
  lDetails: TJsonObject;
begin
  lDetails := TJsonObject.Create;
  try
    lDetails.S['unsupportedParent'] := AParentSignature;
    Result := xeAutomationNewError(xeAutomationErrorInvalidRequest, AMessage, lDetails);
  finally
    lDetails.Free;
  end;
end;

function xeAutomationReadCreateParentSpec(const AArgs: TJsonObject; out AParentSpec: TxeAutomationCreateParentSpec): Boolean;
var
  lParent: TJsonObject;
  lCoords: TJsonArray;
  lFormID: string;
  lCoordValue: Int64;
  i: Integer;
begin
  AParentSpec.HasParent := False;
  AParentSpec.FileName := '';
  AParentSpec.FormId := 0;
  AParentSpec.HasSubGroup := False;
  AParentSpec.SubGroup := '';
  AParentSpec.HasCoords := False;
  AParentSpec.CoordX := 0;
  AParentSpec.CoordY := 0;

  Result := xeAutomationArgPresent(AArgs, 'parent');
  if not Result then
    Exit;

  if AArgs.Types['parent'] <> jdtObject then
    raise xeAutomationInvalidCreateParentRequest('Automation records.create parent must be an object', 'parent');

  lParent := AArgs.O['parent'];
  AParentSpec.HasParent := True;
  AParentSpec.FileName := xeAutomationRequireStringArg(lParent, 'file');
  lFormID := xeAutomationRequireStringArg(lParent, 'formId');
  try
    AParentSpec.FormId := xeAutomationParseFormIdHex(lFormID);
  except
    on E: ExeAutomationError do
      raise xeAutomationInvalidCreateParentRequest(E.Message, 'parent.formId');
  end;
  AParentSpec.HasSubGroup := xeAutomationArgPresent(lParent, 'subGroup');
  if AParentSpec.HasSubGroup then begin
    AParentSpec.SubGroup := xeAutomationReadStringArg(lParent, 'subGroup');
    if AParentSpec.SubGroup = '' then
      raise xeAutomationInvalidCreateParentRequest('Automation records.create parent.subGroup must be a non-empty string', 'parent.subGroup');
  end;
  AParentSpec.HasCoords := xeAutomationArgPresent(lParent, 'coords');
  if AParentSpec.HasCoords then begin
    if lParent.Types['coords'] <> jdtArray then
      raise xeAutomationInvalidCreateParentRequest('Automation records.create parent.coords must be a two-integer array', 'parent.coords');
    lCoords := lParent.A['coords'];
    if lCoords.Count <> 2 then
      raise xeAutomationInvalidCreateParentRequest('Automation records.create parent.coords must contain exactly two integers: [x,y]', 'parent.coords');
    for i := 0 to 1 do begin
      if not (lCoords.Types[i] in [jdtInt, jdtLong]) then
        raise xeAutomationInvalidCreateParentRequest('Automation records.create parent.coords values must be integers', 'parent.coords');
      lCoordValue := lCoords.L[i];
      if (lCoordValue < Low(SmallInt)) or (lCoordValue > High(SmallInt)) then
        raise xeAutomationInvalidCreateParentRequest('Automation records.create parent.coords values must be in signed int16 range', 'parent.coords');
      if i = 0 then
        AParentSpec.CoordX := SmallInt(lCoordValue)
      else
        AParentSpec.CoordY := SmallInt(lCoordValue);
    end;
  end;
end;

procedure xeAutomationValidateWrldCreateParentShape(
  const AParentSpec: TxeAutomationCreateParentSpec;
  const ACreateSignature: TwbSignature);
begin
  // WRLD authoring must choose a CELL-owned worldspace bucket explicitly; other
  // signatures belong under a concrete CELL parent via the Phase 15D route.
  if ACreateSignature <> 'CELL' then
    raise xeAutomationInvalidCreateParentRequest(
      'Automation records.create WRLD parent requires signature CELL; create child records under a CELL parent instead',
      'signature'
    );
  if AParentSpec.HasSubGroup and AParentSpec.HasCoords then
    raise xeAutomationInvalidCreateParentRequest(
      'Automation records.create WRLD parent accepts either parent.subGroup:"Persistent" or parent.coords, not both',
      'parent'
    );
  if not AParentSpec.HasSubGroup and not AParentSpec.HasCoords then
    raise xeAutomationInvalidCreateParentRequest(
      'Automation records.create WRLD parent requires parent.subGroup:"Persistent" or parent.coords:[x,y]',
      'parent'
    );
end;

procedure xeAutomationResolveWrldCreateParentTarget(
  const AParentSpec: TxeAutomationCreateParentSpec;
  const AParent: IwbMainRecord;
  out ATargetGroup: IwbGroupRecord;
  out AExistingRecord: IwbMainRecord;
  out ACreateName: string);
var
  lChildGroup: IwbGroupRecord;
  lGridCell: TwbGridCell;
begin
  ATargetGroup := nil;
  AExistingRecord := nil;
  ACreateName := '';

  xeAutomationValidateWrldCreateParentShape(AParentSpec, 'CELL');

  if AParentSpec.HasSubGroup then begin
    if not SameText(AParentSpec.SubGroup, 'Persistent') then
      raise xeAutomationInvalidCreateParentRequest(
        Format('Automation records.create parent.subGroup "%s" is not supported for WRLD; use "Persistent" or parent.coords:[x,y]', [AParentSpec.SubGroup]),
        'parent.subGroup'
      );

    lChildGroup := AParent.EnsureChildGroup;
    ATargetGroup := lChildGroup;
    AExistingRecord := xeAutomationFindPersistentWorldCell(lChildGroup);
    if not Assigned(AExistingRecord) then
      ACreateName := 'CELL[P]';
    Exit;
  end;

  // Native group Add accepts the same silent world-CELL parameter syntax as the
  // GUI path (CELL[x,y]); that keeps Block/Sub-Block creation inside xEdit core.
  lChildGroup := AParent.EnsureChildGroup;
  ATargetGroup := lChildGroup;
  lGridCell.x := AParentSpec.CoordX;
  lGridCell.y := AParentSpec.CoordY;
  AExistingRecord := AParent.ChildByGridCell[lGridCell];
  if not Assigned(AExistingRecord) then
    ACreateName := Format('CELL[%d,%d]', [AParentSpec.CoordX, AParentSpec.CoordY]);
end;

function xeAutomationDefaultCellChildGroupForSignature(const ACreateSignature: TwbSignature): Integer;
begin
  if (ACreateSignature = 'REFR') or
     (ACreateSignature = 'ACHR') or
     (ACreateSignature = 'PGRD') or
     (ACreateSignature = 'LAND') or
     (ACreateSignature = 'NAVM') then
    Result := 9
  else
    Result := 8;
end;

function xeAutomationCellChildGroupForSubGroup(const ASubGroup: string): Integer;
begin
  if SameText(ASubGroup, 'Persistent') then
    Exit(8);
  if SameText(ASubGroup, 'Temporary') then
    Exit(9);
  if SameText(ASubGroup, 'Visible when Distant') then
    Exit(10);

  raise xeAutomationInvalidCreateParentRequest(
    Format('Automation records.create parent.subGroup "%s" is not supported for CELL', [ASubGroup]),
    'parent.subGroup'
  );
end;

function xeAutomationResolveCreateParentTarget(
  const AParentSpec: TxeAutomationCreateParentSpec;
  const ACreateSignature: TwbSignature;
  out ATargetGroup: IwbGroupRecord;
  out AExistingRecord: IwbMainRecord;
  out ACreateName: string): Boolean;
var
  lLocator: TxeAutomationLocator;
  lParent: IwbMainRecord;
  lChildGroup: IwbGroupRecord;
  lTargetGroupType: Integer;
begin
  ATargetGroup := nil;
  AExistingRecord := nil;
  ACreateName := '';
  Result := AParentSpec.HasParent;
  if not Result then
    Exit;

  lLocator.FileName := AParentSpec.FileName;
  lLocator.FormID := IntToHex(AParentSpec.FormId, 8);
  lLocator.Path := '';
  lParent := xeAutomationRequireMainRecord(lLocator);

  // The parent object is the write-side substitute for synthetic ChildGroup paths:
  // validate the small owner set before native Add sees a malformed target GRUP.
  if lParent.Signature = 'WRLD' then begin
    xeAutomationValidateWrldCreateParentShape(AParentSpec, ACreateSignature);
    xeAutomationResolveWrldCreateParentTarget(AParentSpec, lParent, ATargetGroup, AExistingRecord, ACreateName);
    Exit;
  end;
  if (lParent.Signature <> 'CELL') and (lParent.Signature <> 'DIAL') and (lParent.Signature <> 'QUST') then
    raise xeAutomationInvalidCreateParentRequest('parent record does not own a ChildGroup', 'parent.formId');

  if lParent.Signature = 'CELL' then begin
    if AParentSpec.HasSubGroup then
      lTargetGroupType := xeAutomationCellChildGroupForSubGroup(AParentSpec.SubGroup)
    else
      lTargetGroupType := xeAutomationDefaultCellChildGroupForSignature(ACreateSignature);

    lChildGroup := lParent.EnsureChildGroup;
    ATargetGroup := lChildGroup.FindChildGroup(lTargetGroupType, lParent);
    if not Assigned(ATargetGroup) then begin
      if lTargetGroupType = xeAutomationDefaultCellChildGroupForSignature(ACreateSignature) then
        ATargetGroup := lChildGroup
      else
        raise xeAutomationInvalidTarget(Format('Automation CELL sub-group "%s" is not resolvable for parent %s', [AParentSpec.SubGroup, lParent.LoadOrderFormID.ToString(False)]));
    end;
    Exit;
  end;

  if AParentSpec.HasSubGroup then
    raise xeAutomationInvalidCreateParentRequest(
      Format('Automation records.create parent.subGroup is not supported for %s parents', [string(lParent.Signature)]),
      'parent.subGroup'
    );

  // DIAL and QUST are one-level ChildGroup owners. EnsureChildGroup mirrors native
  // editor behavior for empty parents so the following Add remains the only record
  // creation seam and xEdit still owns signature validity.
  ATargetGroup := lParent.EnsureChildGroup;
end;

procedure xeAutomationWriteRecordSummary(const ATarget: TJsonObject; const ARecord: IwbMainRecord);
begin
  ATarget.S['kind'] := 'record';
  ATarget.S['signature'] := ARecord.Signature;
  ATarget.S['formId'] := ARecord.LoadOrderFormID.ToString(False);
  ATarget.B['isMaster'] := ARecord.IsMaster;
  ATarget.B['isDeleted'] := ARecord.IsDeleted;
  ATarget.B['isWinningOverride'] := ARecord.IsWinningOverride;
  ATarget.I['overrideCount'] := ARecord.OverrideCount;

  if ARecord.CanHaveEditorID and (Trim(ARecord.EditorID) <> '') then
    ATarget.S['editorId'] := xeAutomationBoundedText(ARecord.EditorID);
  if ARecord.CanHaveFullName and (Trim(ARecord.FullName) <> '') then
    ATarget.S['fullName'] := xeAutomationBoundedText(ARecord.FullName);
  if Trim(ARecord.DisplayNameKey) <> '' then
    ATarget.S['displayNameKey'] := xeAutomationBoundedText(ARecord.DisplayNameKey);
end;

function xeAutomationNewRecordResponse(const ARecord: IwbMainRecord): TJsonObject;
begin
  Result := xeAutomationNewObjectResponse(
    ARecord._File.FileName,
    ARecord.LoadOrderFormID.ToString(False),
    ''
  );
  xeAutomationWriteRecordSummary(Result.O['object'], ARecord);
  // Record responses stay shallow and point traversal through elements.children so
  // callers do not accidentally trigger an unbounded recursive record dump.
  xeAutomationAddChildrenRelation(Result);
end;

function xeAutomationNewListedRecordSummary(const ARecord: IwbMainRecord): TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.O['locator'].S['file'] := ARecord._File.FileName;
  Result.O['locator'].S['formId'] := ARecord.LoadOrderFormID.ToString(False);
  Result.O['locator'].S['path'] := '';
  // List results stay intentionally shallow so the first enumeration primitive is
  // reviewable and bounded by summaries plus locators, not implicit deep traversal.
  xeAutomationWriteRecordSummary(Result.O['object'], ARecord);
end;

function xeAutomationNewListedRecordSummaryWithParents(const ARecord: IwbMainRecord;
  const AIncludeParents: Boolean): TJsonObject;
begin
  Result := xeAutomationNewListedRecordSummary(ARecord);
  if AIncludeParents then
    xeAutomationAppendParentsRelation(Result, xeAutomationCollectAncestorChain(ARecord, 16));
end;

function xeAutomationNewRecordResponseWithParents(const ARecord: IwbMainRecord;
  const AIncludeParents: Boolean): TJsonObject;
begin
  Result := xeAutomationNewRecordResponse(ARecord);
  if AIncludeParents then
    xeAutomationAppendParentsRelation(Result, xeAutomationCollectAncestorChain(ARecord, 16));
end;

procedure xeAutomationAppendChildGroupConflictSubBlock(const AResult: TJsonObject;
  const ASnapshot: TxeAutomationConflictSnapshot);
var
  lChildGroup: TJsonObject;
  lSignatures: TJsonObject;
  lHits: TJsonArray;
  lHit: TJsonObject;
  i: Integer;
begin
  if not ASnapshot.ChildGroup.Present then
    Exit;

  lChildGroup := AResult.O['childGroup'];
  lChildGroup.I['count'] := ASnapshot.ChildGroup.Count;
  lChildGroup.B['hasConflict'] := ASnapshot.ChildGroup.HasConflict;
  lChildGroup.B['conflictingHitsTruncated'] := ASnapshot.ChildGroup.ConflictingHitsTruncated;

  lSignatures := lChildGroup.O['signatures'];
  for i := Low(ASnapshot.ChildGroup.Signatures) to High(ASnapshot.ChildGroup.Signatures) do begin
    lSignatures.O[ASnapshot.ChildGroup.Signatures[i].Signature].I['total'] := ASnapshot.ChildGroup.Signatures[i].Total;
    lSignatures.O[ASnapshot.ChildGroup.Signatures[i].Signature].I['conflicting'] := ASnapshot.ChildGroup.Signatures[i].Conflicting;
  end;

  lHits := lChildGroup.A['conflictingHits'];
  for i := Low(ASnapshot.ChildGroup.ConflictingHits) to High(ASnapshot.ChildGroup.ConflictingHits) do begin
    lHit := xeAutomationNewListedRecordSummary(ASnapshot.ChildGroup.ConflictingHits[i].RecordRef);
    xeAutomationWriteConflictBlock(
      lHit.O['conflict'],
      ASnapshot.ChildGroup.ConflictingHits[i].ConflictAll,
      ASnapshot.ChildGroup.ConflictingHits[i].ConflictThis,
      nil
    );
    lHits.Add(lHit);
  end;
end;

function xeAutomationNewRecordConflictStatusResponse(const ARecord: IwbMainRecord;
  const ASnapshot: TxeAutomationConflictSnapshot): TJsonObject;
var
  lRecordObject: TJsonObject;
  lChildren: TJsonArray;
  i: Integer;
begin
  Result := TJsonObject.Create;
  lRecordObject := Result.O['record'];
  lRecordObject.O['locator'].S['file'] := ARecord._File.FileName;
  lRecordObject.O['locator'].S['formId'] := ARecord.LoadOrderFormID.ToString(False);
  lRecordObject.O['locator'].S['path'] := '';
  xeAutomationWriteRecordSummary(lRecordObject.O['object'], ARecord);

  xeAutomationWriteConflictBlock(Result.O['conflict'], ASnapshot.ConflictAll, ASnapshot.ConflictThis, ASnapshot.Participants);

  Result.O['children'].I['count'] := Length(ASnapshot.Children);
  Result.O['children'].B['truncated'] := ASnapshot.ChildrenTruncated;
  lChildren := Result.O['children'].A['items'];
  for i := Low(ASnapshot.Children) to High(ASnapshot.Children) do
    xeAutomationWriteConflictChildStub(lChildren.AddObject, ARecord, ASnapshot.Children[i]);

  // ChildGroup conflict signal is an additive read-only block; records without a
  // populated ChildGroup omit it entirely so pre-15C clients keep their old shape.
  xeAutomationAppendChildGroupConflictSubBlock(Result, ASnapshot);
end;

function xeAutomationRequireRootRecord(const AArgs: TJsonObject): IwbMainRecord;
var
  lLocator: TxeAutomationLocator;
begin
  lLocator := xeAutomationParseLocator(AArgs, True, False);

  // These relationship commands stay root-record only. Allowing child paths here
  // would silently widen the contract beyond the approved surface.
  if lLocator.Path <> '' then
    raise xeAutomationInvalidRequest('Automation locator path is not supported for this records command');

  Result := xeAutomationRequireMainRecord(lLocator);
end;

function xeAutomationRequireRootMutationRecord(const AArgs: TJsonObject): IwbMainRecord;
var
  lLocator: TxeAutomationLocator;
begin
  lLocator := xeAutomationParseLocator(AArgs, True, True);

  // Root-level record mutations are intentionally separated from element-path edits:
  // deleting or flagging a child path would cross into native container semantics that
  // are handled by dedicated element commands and different removability rules.
  if Trim(lLocator.Path) <> '' then
    raise xeAutomationInvalidRequest('Automation records mutation path must address the record root');

  // Mutation locators must name a record owned by the addressed file, not a master
  // record merely reachable through that file's load-order dependencies.
  Result := xeAutomationRequireOwnedMainRecord(lLocator);
end;

function xeAutomationNewListedRecordHitsResponse(const ASearch: TxeAutomationBoundedMainRecordSearch): TJsonObject;
var
  lHits: TJsonArray;
  i: Integer;
begin
  Result := TJsonObject.Create;
  Result.B['truncated'] := ASearch.Truncated;
  lHits := Result.A['hits'];
  for i := Low(ASearch.Hits) to High(ASearch.Hits) do
    lHits.Add(xeAutomationNewListedRecordSummary(ASearch.Hits[i]));

  Result.I['count'] := lHits.Count;
end;

function xeAutomationRecordsFindByFormID(const AArgs: TJsonObject): TJsonObject;
var
  lSearch: TxeAutomationMainRecordSearch;
  lHits: TJsonArray;
  lFileName: string;
  lIncludeParents: Boolean;
  i: Integer;
begin
  lIncludeParents := xeAutomationReadIncludeParentsArg(AArgs);
  lFileName := xeAutomationReadStringArg(AArgs, 'file');
  lSearch := xeAutomationFindMainRecordsByLoadOrderFormID(
    xeAutomationRequireStringArg(AArgs, 'formId'),
    lFileName
  );

  Result := TJsonObject.Create;
  Result.B['truncated'] := lSearch.Truncated;
  lHits := Result.A['hits'];
  for i := Low(lSearch.Hits) to High(lSearch.Hits) do
    lHits.Add(xeAutomationNewListedRecordSummaryWithParents(lSearch.Hits[i], lIncludeParents));

  Result.I['count'] := lHits.Count;

  // Keep the identity lookup response shallow: callers get concrete hits plus the
  // two canonical endpoints for the same FormID, without any recursive expansion.
  if Assigned(lSearch.MasterOrSelf) then
    Result.O['masterOrSelf'] := xeAutomationNewListedRecordSummaryWithParents(lSearch.MasterOrSelf, lIncludeParents);
  if Assigned(lSearch.WinningOverride) then
    Result.O['winningOverride'] := xeAutomationNewListedRecordSummaryWithParents(lSearch.WinningOverride, lIncludeParents);
end;

function xeAutomationRecordsFindByEditorID(const AArgs: TJsonObject): TJsonObject;
var
  lSearch: TxeAutomationBoundedMainRecordSearch;
  lHits: TJsonArray;
  lIncludeParents: Boolean;
  i: Integer;
begin
  lIncludeParents := xeAutomationReadIncludeParentsArg(AArgs);
  // Keep request-shape validation at the boundary so malformed signature inputs
  // fail as structured invalid_request responses before any record traversal starts.
  lSearch := xeAutomationFindMainRecordsByEditorID(
    xeAutomationRequireStringArg(AArgs, 'editorId'),
    xeAutomationReadStringArg(AArgs, 'signature')
  );

  Result := TJsonObject.Create;
  Result.B['truncated'] := lSearch.Truncated;
  lHits := Result.A['hits'];
  for i := Low(lSearch.Hits) to High(lSearch.Hits) do
    lHits.Add(xeAutomationNewListedRecordSummaryWithParents(lSearch.Hits[i], lIncludeParents));

  Result.I['count'] := lHits.Count;
end;

function xeAutomationRecordsApplyFilter(const AArgs: TJsonObject): TJsonObject;
var
  lSearch: TxeAutomationBoundedMainRecordSearch;
  lHits: TJsonArray;
  lOffset: Integer;
  lLimit: Integer;
  i: Integer;
begin
  // records.list remains the simple enumerator; the broader Apply Filter contract is
  // isolated here so callers opt into file-scoped glob and status matching explicitly.
  // Phase 16 (contract 0.21): request-boundary pagination is echoed back through
  // offset / limit / (optional) nextOffset so cursor-style drain is trivial for
  // wrappers and total is intentionally NOT emitted -- the underlying scan is
  // early-exit and cannot cheaply produce a full match count without breaking
  // the per-page containment guarantee that keeps context bounded.
  lOffset := xeAutomationReadOffsetArg(AArgs);
  lLimit := xeAutomationReadApplyFilterLimitArg(AArgs);
  lSearch := xeAutomationFilterMainRecords(AArgs);

  Result := TJsonObject.Create;
  Result.B['truncated'] := lSearch.Truncated;
  Result.I['offset'] := lOffset;
  Result.I['limit'] := lLimit;
  lHits := Result.A['hits'];
  for i := Low(lSearch.Hits) to High(lSearch.Hits) do
    lHits.Add(xeAutomationNewListedRecordSummary(lSearch.Hits[i]));

  Result.I['count'] := lHits.Count;
  if lSearch.Truncated then
    // nextOffset is the load-bearing cursor primitive: wrappers can re-issue the
    // same filter with offset=nextOffset until truncated is false without ever
    // materializing a total. Omitting nextOffset when not truncated keeps the
    // "no more pages" terminator unambiguous for pure-JSON clients.
    Result.I['nextOffset'] := lOffset + lHits.Count;
  if lSearch.RegexTimeouts > 0 then
    Result.I['regexTimeouts'] := lSearch.RegexTimeouts;
  if lSearch.RegexSlotsExhausted > 0 then
    Result.I['regexSlotsExhausted'] := lSearch.RegexSlotsExhausted;
end;

function xeAutomationRecordsGet(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
begin
  // Do not resolve/summarize first: legacy display getters may initialize cold
  // native data. Measurement is a separate owned-only response, not decoration.
  if xeReadSetMeasurementRequested(AArgs) then
    Exit(xeMeasureReadSet(AArgs));
  lRecord := xeAutomationRequireMainRecord(xeAutomationParseLocator(AArgs, True, False));
  Result := xeAutomationNewRecordResponseWithParents(lRecord, xeAutomationReadIncludeParentsArg(AArgs));
end;

function xeAutomationRecordsBaseRecord(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
  lBaseRecord: IwbMainRecord;
begin
  lRecord := xeAutomationRequireRootRecord(AArgs);

  Result := TJsonObject.Create;
  Result.O['record'] := xeAutomationNewListedRecordSummary(lRecord);

  if lRecord.CanHaveBaseRecord and Supports(lRecord.BaseRecord, IwbMainRecord, lBaseRecord) then
    Result.O['baseRecord'] := xeAutomationNewListedRecordSummary(lBaseRecord)
  else
    Result['baseRecord'] := nil;
end;

function xeAutomationRecordsReferences(const AArgs: TJsonObject): TJsonObject;
var
  lHasRecursive: Boolean;
  lRecursive: Boolean;
begin
  lRecursive := xeAutomationReadBooleanArg(AArgs, 'recursive', lHasRecursive);
  if not lHasRecursive then
    lRecursive := False;
  Result := xeAutomationNewListedRecordHitsResponse(
    xeAutomationCollectOutgoingReferences(
      xeAutomationRequireRootRecord(AArgs),
      xeAutomationReadSearchLimit(AArgs),
      lRecursive
    )
  );
end;

function xeAutomationRecordsReferencedBy(const AArgs: TJsonObject): TJsonObject;
begin
  // Without the reverse-reference table ReferencedByCount is always 0, so answering would look like
  // "no referrers" instead of "not built"; fail with the relaunch hint instead.
  if not xeAutomationReferencesBuilt then
    raise xeAutomationReferencesNotBuilt('records.referenced_by');
  Result := xeAutomationNewListedRecordHitsResponse(
    xeAutomationCollectReferencedByRecords(
      xeAutomationRequireRootRecord(AArgs),
      xeAutomationReadSearchLimit(AArgs)
    )
  );
end;

// Locate physical subrecords, including ones nested in component unions. Never
// descend into the subrecord payload, linked records or a placed child group.
function xeAutomationSubrecordBytes(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
  lWanted: string;
  lSub: IwbSubRecord;
  lSeen, lIndex, lOffset, lLimit, lCount: Integer;
  lBase, lEnd: PByte;
  lStream: TMemoryStream;
  lHex: string;

  function Find(const C: IwbContainer; Depth: Integer): Boolean;
  var
    Child: IwbElement;
    Nested: IwbContainer;
    Sub: IwbSubRecord;
  begin
    Result := False;
    if Depth > 32 then
      raise xeAutomationInvalidTarget('Subrecord wrapper nesting exceeds 32 levels');
    for var j := 0 to Pred(C.ElementCount) do begin
      Child := C.Elements[j];
      if not Assigned(Child) then Continue;
      if Supports(Child, IwbSubRecord, Sub) then begin
        if SameText(string(Sub.Signature), lWanted) then begin
          if lSeen = lIndex then begin
            lSub := Sub;
            Exit(True);
          end;
          Inc(lSeen);
        end;
      end else if (Child.ElementType in [etSubRecordArray, etSubRecordStruct]) and
          Supports(Child, IwbContainer, Nested) and Find(Nested, Depth + 1) then
        Exit(True);
    end;
  end;

  function Nonnegative(const Key: string; MaxValue: Integer): Integer;
  begin
    Result := 0;
    if not AArgs.Contains(Key) then Exit;
    if not (AArgs.Types[Key] in [jdtInt, jdtLong, jdtULong]) or
       (AArgs.L[Key] < 0) or (AArgs.L[Key] > MaxValue) then
      raise xeAutomationInvalidRequest(Format('%s must be an integer between 0 and %d', [Key, MaxValue]));
    Result := Integer(AArgs.L[Key]);
  end;

begin
  lWanted := UpperCase(xeAutomationRequireStringArg(AArgs, 'signature'));
  if Length(lWanted) <> 4 then
    raise xeAutomationInvalidRequest('A subrecord signature has four characters');
  lIndex := Nonnegative('index', High(Integer));
  lOffset := Nonnegative('offset', High(Integer));
  lLimit := Nonnegative('limit', 65536);
  lRecord := xeAutomationRequireRootRecord(AArgs);
  if not SameText(lRecord._File.FileName, xeAutomationRequireStringArg(AArgs, 'file')) then
    raise xeAutomationInvalidTarget('The requested plugin does not contain that record');
  lSeen := 0;
  if not Find(lRecord, 0) then
    raise xeAutomationInvalidTarget(Format('No %s subrecord at occurrence %d', [lWanted, lIndex]));
  // Read the current decompressed subrecord payload, not the potentially stale
  // packed header size or a renderer-oriented, bounded string representation.
  lCount := lSub.DataSize;
  lBase := lSub.DataBasePtr;
  lEnd := lSub.DataEndPtr;
  if (NativeUInt(lEnd) < NativeUInt(lBase)) or
     (NativeUInt(lEnd) - NativeUInt(lBase) > High(Integer)) or
     ((lBase = nil) and (lEnd <> nil)) then
    raise xeAutomationInvalidTarget('Invalid subrecord payload extent');
  if lCount <> Integer(NativeUInt(lEnd) - NativeUInt(lBase)) then
    raise xeAutomationInvalidTarget('Subrecord payload has no stable byte extent');
  lStream := TMemoryStream.Create;
  try
    if lCount > 0 then lStream.WriteBuffer(lBase^, lCount);
    lStream.Position := 0;
    Result := TJsonObject.Create;
    try
      Result.S['file'] := lRecord._File.FileName;
      Result.S['formId'] := lRecord.LoadOrderFormID.ToString(False);
      Result.S['signature'] := lWanted;
      Result.I['index'] := lIndex;
      Result.I['length'] := lCount;
      Result.S['sha256'] := LowerCase(THashSHA2.GetHashString(lStream, THashSHA2.TSHA2Version.SHA256));
      if AArgs.Contains('limit') then begin
        if lOffset >= lCount then lLimit := 0
        else if lLimit > lCount - lOffset then lLimit := lCount - lOffset;
        SetLength(lHex, lLimit * 2);
        if lLimit > 0 then BinToHex(PByte(lStream.Memory) + lOffset, PChar(lHex), lLimit);
        Result.I['offset'] := lOffset;
        Result.I['count'] := lLimit;
        Result.S['hex'] := lHex;
        Result.B['hasMore'] := Int64(lOffset) + lLimit < lCount;
      end;
    except
      Result.Free;
      raise;
    end;
  finally
    lStream.Free;
  end;
end;

procedure xeAutomationRecordsAddDiff(const ADiffs: TJsonArray; const APath, AKind: string;
  const AOldValue, ANewValue: string);
var
  lEntry: TJsonObject;
begin
  lEntry := ADiffs.AddObject;
  lEntry.S['path'] := APath;
  lEntry.S['kind'] := AKind;
  lEntry.S['old'] := AOldValue;
  lEntry.S['new'] := ANewValue;
end;

// A byte match is a valid shortcut for Starfield traversals only when every
// source FormID prefix retains its meaning. Require the exact ordered source
// master list followed by the source plugin itself at the front of the target
// list (also preserves the separate full/light/medium spaces). Otherwise use
// the normal semantic diff, even if the raw payload happens to be identical.
function xeAutomationSameTraversals(const AOld, ANew: IwbElement): Boolean;
var
  OldSub, NewSub: IwbSubRecord;
  OldFile, NewFile: IwbFile;
  OldView, NewView: Boolean;
  MasterCount, Size: Integer;
  OldBase, NewBase: Pointer;
begin
  Result := False;
  if (wbGameMode <> gmSF1) or (AOld.ElementType <> etSubRecord) or
     (ANew.ElementType <> etSubRecord) or not Supports(AOld, IwbSubRecord, OldSub) or
     (OldSub.Signature <> 'XTV2') or not Supports(ANew, IwbSubRecord, NewSub) or
     (NewSub.Signature <> 'XTV2') then Exit;
  OldFile := AOld._File;
  NewFile := ANew._File;
  OldView := AOld.MastersUpdated;
  NewView := ANew.MastersUpdated;
  MasterCount := OldFile.MasterCount[OldView];
  if (NewFile.MasterCount[NewView] <= MasterCount) or
     not NewFile.Masters[MasterCount, NewView].Equals(OldFile) then Exit;
  for var i := 0 to Pred(MasterCount) do
    if not OldFile.Masters[i, OldView].Equals(NewFile.Masters[i, NewView]) then Exit;
  Size := OldSub.DataSize;
  if (Size = 0) or (NewSub.DataSize <> Size) then Exit;
  OldBase := OldSub.DataBasePtr;
  NewBase := NewSub.DataBasePtr;
  Result := Assigned(OldBase) and Assigned(NewBase) and
    (NativeUInt(OldSub.DataEndPtr) = NativeUInt(OldBase) + NativeUInt(Size)) and
    (NativeUInt(NewSub.DataEndPtr) = NativeUInt(NewBase) + NativeUInt(Size)) and
    CompareMem(OldBase, NewBase, Size);
end;

// Walk the override and its master side by side. Containers are paired by child index (an override
// cannot reorder a record's own elements) and leaves are compared by their edit value, which is the
// same string elements.set_value accepts, so a caller can feed an entry straight back into a fix.
procedure xeAutomationRecordsDiffElements(const AOld, ANew: IwbElement;
  const ADiffs: TJsonArray; var ACount: Integer; const ALimit: Integer);
var
  lOldContainer, lNewContainer: IwbContainer;
  lOldChild, lNewChild: IwbElement;
  lPath, lName: string;
  i, lCount: Integer;
begin
  if ACount >= ALimit then
    Exit;
  if not Assigned(AOld) and not Assigned(ANew) then
    Exit;
  if not Assigned(AOld) then begin
    lPath := xeAutomationElementLocatorPath(ANew);
    xeAutomationRecordsAddDiff(ADiffs, lPath, 'added', '', ANew.EditValue);
    Inc(ACount);
    Exit;
  end;
  if not Assigned(ANew) then begin
    lPath := xeAutomationElementLocatorPath(AOld);
    xeAutomationRecordsAddDiff(ADiffs, lPath, 'removed', AOld.EditValue, '');
    Inc(ACount);
    Exit;
  end;

  if xeAutomationSameTraversals(AOld, ANew) then Exit;
  if Supports(AOld, IwbContainer, lOldContainer) and Supports(ANew, IwbContainer, lNewContainer)
     and (lOldContainer.ElementCount > 0) then begin
    lCount := lOldContainer.ElementCount;
    if lNewContainer.ElementCount > lCount then
      lCount := lNewContainer.ElementCount;
    for i := 0 to Pred(lCount) do begin
      if ACount >= ALimit then
        Exit;
      lOldChild := nil;
      lNewChild := nil;
      if i < lOldContainer.ElementCount then
        lOldChild := lOldContainer.Elements[i];
      if i < lNewContainer.ElementCount then
        lNewChild := lNewContainer.Elements[i];
      // The record header carries file bookkeeping (flags, form version, next object id), not data a
      // caller edited, and it always differs across a copy; keep it out of the answer.
      if Assigned(lNewChild) and SameText(lNewChild.Name, 'Record Header') then
        Continue;
      if Assigned(lOldChild) and SameText(lOldChild.Name, 'Record Header') then
        Continue;
      xeAutomationRecordsDiffElements(lOldChild, lNewChild, ADiffs, ACount, ALimit);
    end;
    Exit;
  end;

  if AOld.EditValue = ANew.EditValue then
    Exit;
  lPath := xeAutomationElementLocatorPath(ANew);
  lName := ANew.Name;
  if Trim(lPath) = '' then
    lPath := lName;
  xeAutomationRecordsAddDiff(ADiffs, lPath, 'changed', AOld.EditValue, ANew.EditValue);
  Inc(ACount);
end;

function xeAutomationRecordsDiffAgainstMaster(const AArgs: TJsonObject): TJsonObject;
var
  lRecord, lMaster: IwbMainRecord;
  lDiffs: TJsonArray;
  lEntry: TJsonObject;
  lLimit, lCount: Integer;
begin
  // Answers "what did I actually change" for an in-memory override without the caller walking every
  // element twice. old is the master's edit value, new is the override's, both in the string form
  // elements.set_value accepts.
  lLimit := xeAutomationReadSearchLimit(AArgs, 'limit', 400);
  if lLimit < 1 then
    lLimit := 1;
  if lLimit > 4000 then
    lLimit := 4000;

  lRecord := xeAutomationRequireRootRecord(AArgs);
  Result := TJsonObject.Create;
  lEntry := Result.O['record'];
  lEntry.S['file'] := lRecord._File.FileName;
  lEntry.S['formId'] := lRecord.LoadOrderFormID.ToString(False);
  lEntry.S['signature'] := lRecord.Signature;
  if Trim(lRecord.EditorID) <> '' then
    lEntry.S['editorId'] := lRecord.EditorID;

  lMaster := lRecord.Master;
  lDiffs := Result.A['diffs'];
  lCount := 0;
  if Assigned(lMaster) then begin
    lEntry := Result.O['master'];
    lEntry.S['file'] := lMaster._File.FileName;
    lEntry.S['formId'] := lMaster.LoadOrderFormID.ToString(False);
    xeAutomationRecordsDiffElements(lMaster, lRecord, lDiffs, lCount, lLimit);
  end;
  Result.I['diffCount'] := lCount;
  Result.B['truncated'] := lCount >= lLimit;
  Result.B['isOverride'] := Assigned(lMaster);
end;

function xeAutomationRecordsConflictStatus(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
  lSnapshot: TxeAutomationConflictSnapshot;
begin
  lRecord := xeAutomationRequireRootRecord(AArgs);
  lSnapshot := xeAutomationSnapshotRecordConflict(lRecord, xeAutomationReadSearchLimit(AArgs));
  Result := xeAutomationNewRecordConflictStatusResponse(lRecord, lSnapshot);
end;

function xeAutomationRecordsList(const AArgs: TJsonObject): TJsonObject;
var
  lFile: IwbFile;
  lRecordList: TJsonArray;
  lSignature: string;
  lTruncated: Boolean;
  lRecord: IwbMainRecord;
  i: Integer;
begin
  lFile := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(AArgs, 'file'));
  lSignature := xeAutomationReadStringArg(AArgs, 'signature');

  Result := TJsonObject.Create;
  lRecordList := Result.A['records'];
  lTruncated := False;

  // Keep the first list surface bounded and shallow by streaming directly from the
  // file and stopping after a small internal cap instead of materializing matches.
  for i := 0 to Pred(lFile.RecordCount) do
    if Supports(lFile.Records[i], IwbMainRecord, lRecord) then
      if (lSignature = '') or SameText(lRecord.Signature, lSignature) then begin
        // Report truncation only when the hard cap actually clips one more matching
        // record, so bounded list callers can trust count/truncated together.
        if lRecordList.Count >= xeAutomationRecordsListLimit then begin
          lTruncated := True;
          Break;
        end;

        lRecordList.Add(xeAutomationNewListedRecordSummary(lRecord));
      end;

  Result.I['count'] := lRecordList.Count;
  Result.B['truncated'] := lTruncated;
end;

function xeAutomationRecordsCreate(const AArgs: TJsonObject): TJsonObject;
var
  lFile: IwbFile;
  lGroupElement: IwbElement;
  lNewElement: IwbElement;
  lGroup: IwbGroupRecord;
  lParentSpec: TxeAutomationCreateParentSpec;
  lParentTargetGroup: IwbGroupRecord;
  lExistingParentRecord: IwbMainRecord;
  lRecord: IwbMainRecord;
  lSignature: string;
  lCreateSignature: TwbSignature;
  lCreateName: string;
  lEditorID: string;
  lAlreadyExists: Boolean;
  lDeniedReason: string;
begin
  if not xeAutomationMutationPolicyConsentSatisfied(lDeniedReason) then begin
    Result := xeAutomationErrorsBuildConsentRequired('records.create', 'records-mutation', lDeniedReason);
    Exit;
  end;

  lFile := xeAutomationRequirePluginFile(xeAutomationRequireStringArg(AArgs, 'targetFile'));
  lSignature := xeAutomationRequireCreatableRecordSignature(AArgs);
  lCreateSignature := StrToSignature(lSignature);
  lEditorID := xeAutomationReadStringArg(AArgs, 'editorId');
  xeAutomationReadCreateParentSpec(AArgs, lParentSpec);
  xeAutomationRequireWritableTargetFile(lFile);

  try
    lAlreadyExists := False;
    if xeAutomationResolveCreateParentTarget(lParentSpec, lCreateSignature, lParentTargetGroup, lExistingParentRecord, lCreateName) then begin
      if not Assigned(lParentTargetGroup) then
        raise xeAutomationInvalidTarget(Format('Automation parent target group could not be resolved for signature %s', [lSignature]));
      if not SameText(lParentTargetGroup._File.FileName, lFile.FileName) then
        raise xeAutomationInvalidTarget(Format(
          'Automation records.create parent target must be owned by targetFile "%s"; create or copy the parent override first',
          [lFile.FileName]
        ));

      // Parent-spec creation lands in an existing ChildGroup owner chosen by the
      // caller, but still delegates signature support to the same native Add seam.
      if Assigned(lExistingParentRecord) then begin
        lNewElement := lExistingParentRecord;
        lAlreadyExists := True;
      end else begin
        if lCreateName = '' then
          lCreateName := lSignature;
        lNewElement := lParentTargetGroup.Add(lCreateName, True);
      end;
    end else begin
      // Top-level groups are a native file-structure seam. Automation deliberately
      // avoids protocol-side signature allow-lists here and lets xEdit's Add path
      // decide which signatures the active game/file model can actually create.
      lGroupElement := lFile.Add(lSignature, True);
      if not Supports(lGroupElement, IwbGroupRecord, lGroup) then
        raise xeAutomationInvalidTarget(Format('Automation record group could not be created for signature %s', [lSignature]));

      lNewElement := lGroup.Add(lSignature, True);
    end;

    if not Supports(lNewElement, IwbMainRecord, lRecord) then
      raise xeAutomationInvalidTarget(Format('Automation record could not be created for signature %s', [lSignature]));

    if lEditorID <> '' then begin
      if not lRecord.CanHaveEditorID then
        raise xeAutomationMutationNotAllowed(Format('Automation record signature %s cannot have an EditorID', [lSignature]));
      lRecord.EditorID := lEditorID;
    end;
  except
    on E: ExeAutomationError do
      raise;
    on E: Exception do
      raise xeAutomationInvalidTarget(Format('Automation record could not be created: %s', [E.Message]));
  end;

  Result := TJsonObject.Create;
  try
    Result.B['changed'] := not lAlreadyExists;
    Result.B['created'] := lRecord.IsMaster and not lAlreadyExists;
    Result.B['override'] := not lRecord.IsMaster;
    if lAlreadyExists then
      Result.B['alreadyExists'] := True;
    Result.B['dirty'] := lFile.Modified;
    Result.O['file'] := xeAutomationNewFileSummary(lFile);
    Result.O['locator'].S['file'] := lFile.FileName;
    Result.O['locator'].S['formId'] := lRecord.LoadOrderFormID.ToString(False);
    Result.O['locator'].S['path'] := '';
    xeAutomationWriteRecordSummary(Result.O['record'], lRecord);
  except
    Result.Free;
    raise;
  end;
end;

function xeAutomationRecordsDelete(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
  lChildGroup: IwbGroupRecord;
  lFile: IwbFile;
  lRemovedRecord: TJsonObject;
  lDeniedReason: string;
begin
  if not xeAutomationMutationPolicyConsentSatisfied(lDeniedReason) then begin
    Result := xeAutomationErrorsBuildConsentRequired('records.delete', 'records-mutation', lDeniedReason);
    Exit;
  end;

  lRemovedRecord := nil;
  lRecord := xeAutomationRequireRootMutationRecord(AArgs);
  xeAutomationRequireWritableRootRecordTarget(lRecord);

  lFile := lRecord._File;
  lChildGroup := lRecord.ChildGroup;
  lRemovedRecord := xeAutomationNewListedRecordSummary(lRecord);
  try
    // Physical removal uses xEdit's native structure mutation seam and remains only in
    // daemon memory until session.save; records.mark_deleted covers Deleted-flag edits.
    lRecord.Remove;
    // Mirror native UI physical delete ordering so child GRUP data is removed with
    // records that own one instead of leaving orphaned groups in the patch structure.
    if Assigned(lChildGroup) then
      lChildGroup.Remove;

    Result := TJsonObject.Create;
    try
      Result.B['changed'] := True;
      Result.B['dirty'] := lFile.Modified;
      Result.O['file'] := xeAutomationNewFileSummary(lFile);
      Result.O['removedRecord'] := lRemovedRecord;
      lRemovedRecord := nil;
    except
      Result.Free;
      raise;
    end;
  finally
    lRemovedRecord.Free;
  end;
end;

function xeAutomationRecordsMarkDeleted(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
  lFile: IwbFile;
  lExpectedDeleted: Boolean;
  lHasExpectedDeleted: Boolean;
  lBeforeDeleted: Boolean;
  lChanged: Boolean;
  lDeniedReason: string;
begin
  if not xeAutomationMutationPolicyConsentSatisfied(lDeniedReason) then begin
    Result := xeAutomationErrorsBuildConsentRequired('records.mark_deleted', 'records-mutation', lDeniedReason);
    Exit;
  end;

  lRecord := xeAutomationRequireRootMutationRecord(AArgs);
  xeAutomationRequireWritableRootRecordTarget(lRecord);

  lExpectedDeleted := xeAutomationReadBooleanArg(AArgs, 'expectedDeleted', lHasExpectedDeleted);
  lBeforeDeleted := lRecord.IsDeleted;

  if lHasExpectedDeleted and (lExpectedDeleted <> lBeforeDeleted) then
    // Expected-state checks fail before touching the native Deleted flag so clients can
    // safely retry optimistic workflows without accidentally changing stale targets.
    raise xeAutomationStateConflict(Format(
      'Automation records.mark_deleted expectedDeleted mismatch for %s:%s',
      [lRecord._File.FileName, lRecord.LoadOrderFormID.ToString(False)]
    ));

  lFile := lRecord._File;
  lChanged := not lBeforeDeleted;
  if lChanged then
    // xEdit exposes record deletion as a flag mutation here, distinct from Remove;
    // automation deliberately offers no undelete path through this surface.
    lRecord.IsDeleted := True;

  Result := TJsonObject.Create;
  try
    Result.B['changed'] := lChanged;
    Result.B['dirty'] := lFile.Modified;
    Result.O['file'] := xeAutomationNewFileSummary(lFile);
    Result.O['locator'].S['file'] := lFile.FileName;
    Result.O['locator'].S['formId'] := lRecord.LoadOrderFormID.ToString(False);
    Result.O['locator'].S['path'] := '';
    Result.O['before'].B['isDeleted'] := lBeforeDeleted;
    Result.O['after'].B['isDeleted'] := lRecord.IsDeleted;
    xeAutomationWriteRecordSummary(Result.O['record'], lRecord);
  except
    Result.Free;
    raise;
  end;
end;

function xeAutomationCopyIntoNilCopyHint(const ACopySource: IwbElement; const ATargetFile: IwbFile): string;
begin
  Result := 'Automation records.copy_into could not identify the copied main record';

  // This mirrors the nil-return gates in TwbGroupRecord.AddIfMissingInternal.CopyMainRecord.
  // Keep this diagnosis in sync if the planned Phase 17 native gates change.
  if wbIsStarfield and Assigned(ACopySource) and ACopySource.ContainsReflection
     and ACopySource.ContainsUnsafeReflection then
    Exit('Source contains Reflection and can not be copied');

  if Assigned(ACopySource) and ACopySource.ContainsUnmappedFormID then
    if Assigned(ATargetFile) and (ATargetFile.FileStates * [fsIsGameMaster, fsIsHardcoded] = []) then
      if (ATargetFile.MasterCount[True] < 1) or (ATargetFile.Masters[0, True].FileStates * [fsIsGameMaster] = []) then
        Exit('Source contains Unmapped FormID and can not be copied into a module which does not have the game master as its first master');
end;

function xeAutomationIdentifyCopiedMainRecord(const ACopiedElement: IwbElement; const ACopySource: IwbElement;
  const ASourceRecord: IwbMainRecord; const ATargetFile: IwbFile; const AAsNew: Boolean): IwbMainRecord;
var
  lCopiedGroup: IwbGroupRecord;
begin
  Result := nil;

  if not AAsNew then begin
    // Deep-copying a child group mirrors the GUI seam and may return a group rather
    // than the owning record, so override mode re-resolves the stable source FormID
    // strictly in the target file instead of accepting a master-chain fallback.
    Result := xeAutomationResolveOwnedMainRecordInFile(ATargetFile, ASourceRecord.LoadOrderFormID.ToString(False));
    if Assigned(Result) then
      Exit;
  end;

  if Supports(ACopiedElement, IwbMainRecord, Result) then
    Exit;

  if Supports(ACopiedElement, IwbGroupRecord, lCopiedGroup) then
    Supports(lCopiedGroup.ChildrenOf, IwbMainRecord, Result);

  if not Assigned(Result) then
    if Assigned(ACopiedElement) then
      raise xeAutomationMutationNotAllowed('Automation records.copy_into could not identify the copied main record')
    else
      raise xeAutomationMutationNotAllowed(xeAutomationCopyIntoNilCopyHint(ACopySource, ATargetFile));
end;

function xeAutomationRecordsCopyInto(const AArgs: TJsonObject): TJsonObject;
var
  lSourceLocator: TxeAutomationLocator;
  lTargetLocator: TxeAutomationLocator;
  lSourceRecord: IwbMainRecord;
  lTargetFile: IwbFile;
  lExistingTarget: IwbMainRecord;
  lCopySource: IwbElement;
  lCopiedElement: IwbElement;
  lCopiedRecord: IwbMainRecord;
  lRequiredMasters: TStringList;
  lMasterReport: TJsonObject;
  lMode: string;
  lAsNew: Boolean;
  lDeepCopy: Boolean;
  lCopyRecordBody: Boolean;
  lNativeDeepCopy: Boolean;
  lOverwrite: Boolean;
  lAddRequiredMasters: Boolean;
  lOverwroteExisting: Boolean;
  lBodyMembersCopied: Integer;
  lBodyMembersSkipped: Integer;
  lBodyMembersFailed: Integer;
  lBodyDefMembers: Integer;
  lBodyDefResolved: Integer;
  lCopiedContainer: IwbContainerElementRef;
  lSourceMember: IwbElement;
  lAssignedMember: IwbElement;
  lBodyFailureDetail, lNativeRefusal: string;
  lBodyResolvedSignatures: string;
  lBodyUnresolvedSignatures: string;
  lSourceRecordDef: IwbRecordDef;
  lMemberDef: IwbRecordMemberDef;
  lMemberSignatureDef: IwbSignatureDef;
  lMemberSignature: TwbSignature;
  lEditorIDPrefix: string;
  lEditorIDSuffix: string;
  lDeniedReason: string;
  j: Integer;
begin
  if not xeAutomationMutationPolicyConsentSatisfied(lDeniedReason) then begin
    Result := xeAutomationErrorsBuildConsentRequired('records.copy_into', 'records-mutation', lDeniedReason);
    Exit;
  end;

  lMasterReport := nil;
  lSourceLocator := xeAutomationParseNestedLocatorArg(AArgs, 'source', True, True);
  lTargetLocator := xeAutomationParseNestedLocatorArg(AArgs, 'target', False, True);

  // copy_into is intentionally record-root only. Reject child paths at the protocol
  // boundary before native copy routines can infer broader element semantics.
  if lSourceLocator.Path <> '' then
    raise xeAutomationInvalidRequest('Automation records.copy_into source path is not supported');
  if lTargetLocator.Path <> '' then
    raise xeAutomationInvalidRequest('Automation records.copy_into target path is not supported');

  lMode := LowerCase(xeAutomationRequireStringArg(AArgs, 'mode'));
  if lMode = 'override' then
    lAsNew := False
  else if lMode = 'new' then
    lAsNew := True
  else
    raise xeAutomationInvalidRequest(Format('Automation records.copy_into mode "%s" is not supported', [lMode]));

  lDeepCopy := xeAutomationReadBooleanArgDefault(AArgs, 'deepCopy', False);
  lCopyRecordBody := xeAutomationReadBooleanArgDefault(AArgs, 'copyRecordBody', False);
  lOverwrite := xeAutomationReadBooleanArgDefault(AArgs, 'overwrite', False);
  lAddRequiredMasters := xeAutomationReadBooleanArgDefault(AArgs, 'addRequiredMasters', True);
  if lAsNew and lOverwrite then
    raise xeAutomationInvalidRequest('Automation records.copy_into overwrite is only supported for override mode');
  if lCopyRecordBody then begin
    // The record-body path is override-only: copy-as-new derives one fresh FormID per
    // native copy call, so a body copy followed by a child-group copy would land in two
    // different records instead of one complete new record.
    if lAsNew then
      raise xeAutomationInvalidRequest('Automation records.copy_into copyRecordBody is only supported for override mode');
    // The body copy is a native deep copy by definition; accepting deepCopy=false would
    // silently produce the default shell this argument exists to avoid.
    if not lDeepCopy then
      raise xeAutomationInvalidRequest('Automation records.copy_into copyRecordBody requires deepCopy');
  end;

  lEditorIDPrefix := xeAutomationReadStringArg(AArgs, 'editorIdPrefix');
  lEditorIDSuffix := xeAutomationReadStringArg(AArgs, 'editorIdSuffix');

  lSourceRecord := xeAutomationRequireMainRecord(lSourceLocator);
  lTargetFile := xeAutomationRequirePluginFile(lTargetLocator.FileName);
  xeAutomationRequireWritableTargetFile(lTargetFile);

  if not lSourceRecord.CanCopy then
    raise xeAutomationMutationNotAllowed('Automation records.copy_into source record cannot be copied');

  lExistingTarget := nil;
  if not lAsNew then begin
    // The existence precheck is about target ownership. A master record reachable
    // through the target's masters is not an existing override in the target file.
    lExistingTarget := xeAutomationResolveOwnedMainRecordInFile(lTargetFile, lSourceRecord.LoadOrderFormID.ToString(False));
    if Assigned(lExistingTarget) then begin
      if not lOverwrite then
        raise xeAutomationStateConflict(Format(
          'Automation records.copy_into target already contains override %s in %s',
          [lSourceRecord.LoadOrderFormID.ToString(False), lTargetFile.FileName]
        ));
      xeAutomationRequireWritableRootRecordTarget(lExistingTarget);
    end;
  end;
  lOverwroteExisting := Assigned(lExistingTarget) and lOverwrite;
  lBodyMembersCopied := 0;
  lBodyMembersSkipped := 0;
  lBodyMembersFailed := 0;
  lBodyDefMembers := 0;
  lBodyDefResolved := 0;
  lBodyFailureDetail := '';
  lBodyResolvedSignatures := '';
  lBodyUnresolvedSignatures := '';

  lNativeDeepCopy := lDeepCopy;
  if lOverwroteExisting then
    // wbCopyElementToFile only performs the desired replace/update path for existing
    // overrides when deep copy is forced, but the response still echoes caller intent.
    lNativeDeepCopy := True;

  // Use the same native-deep-copy decision for master preflight and the copy source;
  // otherwise child-group-only dependencies could bypass addRequiredMasters=false.
  lRequiredMasters := xeAutomationCollectCopyRequiredMasters(lSourceRecord, lAsNew, lNativeDeepCopy);
  try
    lMasterReport := xeAutomationApplyCopyRequiredMasters(lTargetFile, lRequiredMasters, lAddRequiredMasters);
  finally
    lRequiredMasters.Free;
  end;

  try
    // Master addition is the intentional pre-copy mutation boundary: native copy needs
    // dependencies present first, so later copy failures may leave audited master-list
    // changes, while addRequiredMasters=false still fails before hidden master edits.
    lCopySource := lSourceRecord;
    if not lCopyRecordBody and lNativeDeepCopy and Assigned(lSourceRecord.ChildGroup) then
      lCopySource := lSourceRecord.ChildGroup;

    try
      if lCopyRecordBody then begin
        // The default deep-copy seam substitutes the child group as the copy source for
        // records that own one, so only ChildGroup-owned content lands and the record body
        // stays a default shell. Copy the record itself first (this is the native
        // Result.Assign(wbAssignThis, source) path, which keeps dfNoCopyAsOverride members
        // out) and then add the child group into that same override. The order is load
        // bearing: a main-record Assign releases the target's elements, so a child-group
        // copy that ran first would be dropped again.
        lCopiedElement := wbCopyElementToFileWithRefusal(
          lSourceRecord,
          lTargetFile,
          False,
          True,
          '',
          '',
          lEditorIDPrefix,
          lEditorIDSuffix,
          lOverwrite, lNativeRefusal
        );
        if not Assigned(lCopiedElement) and (lNativeRefusal <> '') then
          raise xeAutomationMutationNotAllowed(lNativeRefusal);
        lCopiedRecord := xeAutomationIdentifyCopiedMainRecord(lCopiedElement, lSourceRecord, lSourceRecord, lTargetFile, False);
        if Assigned(lSourceRecord.ChildGroup) then begin
          lCopiedElement := wbCopyElementToFileWithRefusal(
            lSourceRecord.ChildGroup,
            lTargetFile,
            False,
            True,
            '',
            '',
            lEditorIDPrefix,
            lEditorIDSuffix,
            lOverwrite, lNativeRefusal
          );
          if not Assigned(lCopiedElement) and (lNativeRefusal <> '') then
            raise xeAutomationMutationNotAllowed(lNativeRefusal);
          lCopiedRecord := xeAutomationIdentifyCopiedMainRecord(lCopiedElement, lSourceRecord.ChildGroup, lSourceRecord, lTargetFile, False);
        end;
        // A record-level Assign cannot materialize every member shape. TES5 WRLD MHDT is a
        // variable-size subrecord struct whose row/column counts are callbacks over its own
        // Dimensions member, so the native record pass leaves it out while an element-level
        // Assign at the member index copies it correctly. Re-run the element copy over the
        // record definition's member list, resolving each source member by its signature so
        // members the lazy element tree does not expose are still addressable. Already-copied
        // members are simply assigned again; dfNoCopyAsOverride members stay out (CK rule).
        if Supports(lCopiedRecord, IwbContainerElementRef, lCopiedContainer)
           and Supports(lSourceRecord.Def, IwbRecordDef, lSourceRecordDef) then begin
          lBodyDefMembers := lSourceRecordDef.MemberCount;
          for j := 0 to Pred(lSourceRecordDef.MemberCount) do begin
            lMemberDef := lSourceRecordDef.Members[j];
            if not Assigned(lMemberDef) then
              Continue;
            if not Supports(lMemberDef, IwbSignatureDef, lMemberSignatureDef) then
              Continue;
            lMemberSignature := lMemberSignatureDef.DefaultSignature;
            // dfNoCopyAsOverride is the native "do not copy this on an override" rule and it is
            // what keeps TES5 RNAM/Large References out, exactly as CK does. Upstream xEdit also
            // marks the WRLD max-height payload (MHDT) with it for TES5/FO76/SF1, but that member
            // is ordinary record payload (the terrain height grid the caller asked for), so
            // copyRecordBody copies it explicitly by member index; every other flagged member
            // stays out.
            if (dfNoCopyAsOverride in lMemberDef.DefFlags) and (lMemberSignature <> MHDT) then begin
              Inc(lBodyMembersSkipped);
              Continue;
            end;
            try
              lSourceMember := lSourceRecord.ElementBySignature[lMemberSignature];
            except
              lSourceMember := nil;
            end;
            if not Assigned(lSourceMember) then begin
              if Length(lBodyUnresolvedSignatures) < 900 then
                lBodyUnresolvedSignatures := lBodyUnresolvedSignatures + lMemberSignature + ';';
              Continue;
            end;
            Inc(lBodyDefResolved);
            if Length(lBodyResolvedSignatures) < 900 then
              lBodyResolvedSignatures := lBodyResolvedSignatures + lMemberSignature + ';';
            try
              lAssignedMember := lCopiedContainer.Assign(j, lSourceMember, False);
              if Assigned(lAssignedMember) then
                Inc(lBodyMembersCopied)
              else begin
                Inc(lBodyMembersFailed);
                if Length(lBodyFailureDetail) < 1200 then
                  lBodyFailureDetail := lBodyFailureDetail + Format('%d/%s/no-effect;',
                    [j, lMemberSignature]);
              end;
            except
              on E: Exception do begin
                Inc(lBodyMembersFailed);
                if Length(lBodyFailureDetail) < 1200 then
                  lBodyFailureDetail := lBodyFailureDetail + Format('%d/%s/%s;',
                    [j, lMemberSignature, E.Message]);
              end;
            end;
          end;
          // The member pass re-assigns EDID from the raw source, so re-apply the requested
          // rename exactly as the native deep copy does for the record-level seam.
          if ((lEditorIDPrefix <> '') or (lEditorIDSuffix <> ''))
             and not lCopiedRecord.IsDeleted and (lSourceRecord.EditorID <> '') then
            try
              lCopiedRecord.EditorID := lEditorIDPrefix + lSourceRecord.EditorID + lEditorIDSuffix;
            except
              Inc(lBodyMembersFailed);
            end;
        end;
      end else begin
        lCopiedElement := wbCopyElementToFileWithRefusal(
          lCopySource,
          lTargetFile,
          lAsNew,
          lNativeDeepCopy,
          '',
          '',
          lEditorIDPrefix,
          lEditorIDSuffix,
          lOverwrite, lNativeRefusal
        );
        if not Assigned(lCopiedElement) and (lNativeRefusal <> '') then
          raise xeAutomationMutationNotAllowed(lNativeRefusal);
        lCopiedRecord := xeAutomationIdentifyCopiedMainRecord(lCopiedElement, lCopySource, lSourceRecord, lTargetFile, lAsNew);
      end;
    except
      on E: ExeAutomationError do
        raise;
      on E: Exception do
        raise xeAutomationInvalidTarget(Format('Automation record could not be copied: %s', [E.Message]));
    end;

    Result := TJsonObject.Create;
    try
      Result.B['changed'] := True;
      Result.B['dirty'] := lTargetFile.Modified;
      Result.S['mode'] := lMode;
      Result.B['deepCopy'] := lDeepCopy;
      Result.B['copyRecordBody'] := lCopyRecordBody;
      if lCopyRecordBody then begin
        // Members recovered by the post-pass after the native record-level Assign, plus the
        // element/member populations that pass walked. Diagnostics, not a second contract.
        Result.I['copyRecordBodyMembersCopied'] := lBodyMembersCopied;
        with Result.O['copyRecordBodyDiagnostics'] do begin
          I['definitionMembers'] := lBodyDefMembers;
          I['definitionMembersResolved'] := lBodyDefResolved;
          I['definitionMembersSkipped'] := lBodyMembersSkipped;
          I['memberCopyFailures'] := lBodyMembersFailed;
          if lBodyFailureDetail <> '' then
            S['memberFailureDetail'] := lBodyFailureDetail;
          if lBodyResolvedSignatures <> '' then
            S['resolvedSignatures'] := lBodyResolvedSignatures;
          if lBodyUnresolvedSignatures <> '' then
            S['unresolvedSignatures'] := lBodyUnresolvedSignatures;
        end;
      end;
      Result.B['overwrite'] := lOverwrite;
      Result.B['overwroteExisting'] := lOverwroteExisting;
      Result.O['source'].S['file'] := lSourceLocator.FileName;
      Result.O['source'].S['formId'] := lSourceLocator.FormID;
      Result.O['source'].S['path'] := lSourceLocator.Path;
      Result.O['target'].S['file'] := lTargetFile.FileName;
      Result.O['target'].S['path'] := lTargetLocator.Path;
      Result.O['locator'].S['file'] := lCopiedRecord._File.FileName;
      Result.O['locator'].S['formId'] := lCopiedRecord.LoadOrderFormID.ToString(False);
      Result.O['locator'].S['path'] := '';
      Result.O['masters'] := lMasterReport;
      lMasterReport := nil;
      xeAutomationWriteRecordSummary(Result.O['record'], lCopiedRecord);
    except
      Result.Free;
      raise;
    end;
  except
    lMasterReport.Free;
    raise;
  end;
end;

function xeAutomationRecordsMasterOrSelf(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
begin
  lRecord := xeAutomationRequireMainRecord(xeAutomationParseLocator(AArgs, True, False)).MasterOrSelf;
  Result := xeAutomationNewRecordResponseWithParents(lRecord, xeAutomationReadIncludeParentsArg(AArgs));
end;

function xeAutomationRecordsWinningOverride(const AArgs: TJsonObject): TJsonObject;
var
  lRecord: IwbMainRecord;
begin
  lRecord := xeAutomationRequireMainRecord(xeAutomationParseLocator(AArgs, True, False)).WinningOverride;
  Result := xeAutomationNewRecordResponseWithParents(lRecord, xeAutomationReadIncludeParentsArg(AArgs));
end;

function xeAutomationRecordsQueryWorldPersistentGrid(const AArgs: TJsonObject): TJsonObject;
const
  MaxLayers = 256;
  MaxWorldChildren = 4096;
  MaxCellGroups = 32;
  MaxRows = 32768;
  MaxHits = 64;
  MaxCells = 8;
type
  TLayer = record
    World, Cell: IwbMainRecord;
    Group: IwbGroupRecord;
    Count, Scanned: Integer;
    State: string;
  end;
var
  lMaster, lWorldWinner, lChild, lRecord, lWinner, lBase: IwbMainRecord;
  lWorldFile: IwbFile;
  lFormID: TwbFormID;
  lGroup, lOwner: IwbGroupRecord;
  lLayers: TArray<TLayer>;
  lCells: array [0..MaxCells - 1] of TwbGridCell;
  lPosition: TwbVector;
  lGrid: TwbGridCell;
  lCoords, lPair, lHits, lOutputLayers, lValues: TJsonArray;
  lScope, lRow, lCounts: TJsonObject;
  lLocator: TxeAutomationLocator;
  lKey: string;
  lBudget, lLimit, lCellCount, lTotal, lScanned, lMatched, lUnknown, i, j, k: Integer;
  lFound, lIncompleteLayers: Boolean;
  lXBits, lYBits, lCellLabel: Cardinal;

  function Invalid(const AKey, AMessage: string): ExeAutomationError;
  begin
    Result := ExeAutomationError.Create(xeAutomationErrorInvalidRequest, AKey + ': ' + AMessage);
  end;

  function CountArg(const AName: string; AMax, ADefault: Integer): Integer;
  var
    N: Int64;
  begin
    if not AArgs.Contains(AName) then begin
      if ADefault > 0 then
        Exit(ADefault);
      raise Invalid(AName, 'required');
    end;
    if not (AArgs.Types[AName] in [jdtInt, jdtLong]) then
      raise Invalid(AName, 'expected JSON integer');
    N := AArgs.L[AName];
    if (N < 1) or (N > AMax) then
      raise Invalid(AName, Format('expected 1..%d', [AMax]));
    Result := Integer(N);
  end;

  function Axis(const APair: TJsonArray; AIndex: Integer): Integer;
  var
    N: Int64;
  begin
    if not (APair.Types[AIndex] in [jdtInt, jdtLong]) then
      raise Invalid('cells', 'expected JSON integer axes');
    N := APair.L[AIndex];
    if (N < Low(SmallInt)) or (N > High(SmallInt)) then
      raise Invalid('cells', 'axis outside signed 16-bit grid');
    Result := Integer(N);
  end;

  procedure WriteLocator(const AOut: TJsonObject; const ARecord: IwbMainRecord);
  begin
    AOut.S['file'] := ARecord._File.FileName;
    AOut.S['formId'] := ARecord.LoadOrderFormID.ToString(False);
    AOut.S['path'] := '';
  end;

  function ReadAxisBits(const ARecord: IwbMainRecord; const AAxis: string; out AValue: Single;
    out ABits: Cardinal): Boolean;
  var
    E: IwbElement;
    Snapshot: TwbLeafPayloadSnapshot;
    Value: TwbStaticLeafValue;
    Reason: string;
  begin
    Result := False;
    E := ARecord.ElementByPath['DATA\Position\' + AAxis];
    if not Assigned(E) or not wbTryCopyStableLeafPayload(E, 4, Snapshot, Reason) then
      Exit;
    if Length(Snapshot.Payload) <> 4 then
      Exit;
    if not wbTryDecodeStaticLeafPayload(E, Snapshot, 0, Value, Reason) or (Value.Kind <> slkFloat32) then
      Exit;
    Move(Snapshot.Payload[0], ABits, SizeOf(ABits));
    if (ABits and $7F800000) = $7F800000 then
      Exit;
    Move(ABits, AValue, SizeOf(AValue));
    // Bound before the native integer conversion. No sign or precision is lost
    // to display text, including negative-zero and the negative boundary.
    Result := (AValue >= -134217728.0) and (AValue < 134217728.0);
  end;

  procedure Exclude(const AReason: string; AUnknown: Boolean = False);
  begin
    lCounts.I[AReason] := lCounts.I[AReason] + 1;
    if AUnknown then
      Inc(lUnknown);
  end;

begin
  if wbGameMode <> gmSSE then
    raise ExeAutomationError.Create(xeAutomationErrorUnsupportedGameMode, 'World persistent grid requires gmSSE');
  for i := 0 to Pred(AArgs.Count) do begin
    lKey := AArgs.Names[i];
    if (lKey <> 'world') and (lKey <> 'cells') and (lKey <> 'scanBudget') and (lKey <> 'limit') then
      raise Invalid(lKey, 'unknown argument; continuation is not supported');
  end;
  if AArgs.Types['world'] <> jdtObject then
    raise Invalid('world', 'expected exact file and formId locator');
  lScope := AArgs.O['world'];
  if (lScope.Count <> 2) or not lScope.Contains('file') or not lScope.Contains('formId') then
    raise Invalid('world', 'expected only file and formId');
  lLocator := xeAutomationParseLocator(lScope, True, False);
  lBudget := CountArg('scanBudget', MaxRows, 0);
  lLimit := CountArg('limit', MaxHits, 32);
  if AArgs.Types['cells'] <> jdtArray then
    raise Invalid('cells', 'expected grid pairs');
  lCoords := AArgs.A['cells'];
  lCellCount := lCoords.Count;
  if (lCellCount < 1) or (lCellCount > MaxCells) then
    raise Invalid('cells', 'expected 1..8 unique grid pairs');
  for i := 0 to Pred(lCellCount) do begin
    if lCoords.Types[i] <> jdtArray then
      raise Invalid('cells', 'each cell must be an array');
    lPair := lCoords.A[i];
    if lPair.Count <> 2 then
      raise Invalid('cells', 'expected exactly two axes');
    lCells[i].x := Axis(lPair, 0);
    lCells[i].y := Axis(lPair, 1);
    for j := 0 to Pred(i) do
      if (lCells[i].x = lCells[j].x) and (lCells[i].y = lCells[j].y) then
        raise Invalid('cells', 'duplicate cell');
  end;

  // An exact public locator must not enter the legacy file-local fallback.
  lWorldFile := xeAutomationRequirePluginFile(lLocator.FileName);
  lFormID := xeAutomationRequireFormID(lLocator.FormID);
  lMaster := lWorldFile.ContainedRecordByLoadOrderFormID[lFormID, True];
  if not Assigned(lMaster) or (lMaster._File <> lWorldFile) or
     (lMaster.LoadOrderFormID.ToCardinal <> lFormID.ToCardinal) then
    raise Invalid('world', 'no physical record with this load-order FormID in the named file');
  if lMaster.Signature <> 'WRLD' then
    raise Invalid('world', 'locator does not address WRLD');
  lMaster := lMaster.MasterOrSelf;
  lWorldWinner := lMaster.WinningOverride;
  if not Assigned(lWorldWinner) or lWorldWinner.IsDeleted then
    raise Invalid('world', 'no undeleted winning world');
  if lMaster.OverrideCount >= MaxLayers then
    raise Invalid('world', 'override count exceeds layer budget');
  SetLength(lLayers, lMaster.OverrideCount + 1);
  lLayers[0].World := lMaster;
  for i := 1 to High(lLayers) do
    lLayers[i].World := lMaster.Overrides[i - 1];
  lTotal := 0;
  lIncompleteLayers := False;
  for i := 0 to High(lLayers) do begin
    lLayers[i].State := 'absent';
    lGroup := lLayers[i].World.ChildGroup;
    if not Assigned(lGroup) then
      Continue;
    if (lGroup.GroupType <> 1) or (lGroup.ElementCount > MaxWorldChildren) then begin
      lLayers[i].State := 'unresolved';
      lIncompleteLayers := True;
      Continue;
    end;
    // Exactly one direct persistent CELL in this physical WRLD copy. Do not
    // use a winning CELL to resolve another plugin's GRUP or traverse blocks.
    for j := 0 to Pred(lGroup.ElementCount) do
      if Supports(lGroup.Elements[j], IwbMainRecord, lChild) and (lChild.Signature = 'CELL') and lChild.IsPersistent then begin
        if Assigned(lLayers[i].Cell) or (lChild._File <> lLayers[i].World._File) then begin
          lLayers[i].State := 'unresolved';
          lIncompleteLayers := True;
          Break;
        end;
        lLayers[i].Cell := lChild;
      end;
    if (lLayers[i].State = 'unresolved') or not Assigned(lLayers[i].Cell) then
      Continue;
    lGroup := lLayers[i].Cell.ChildGroup;
    if not Assigned(lGroup) then
      Continue;
    if (lGroup.GroupType <> 6) or (lGroup.ElementCount > MaxCellGroups) then begin
      lLayers[i].State := 'unresolved';
      lIncompleteLayers := True;
      Continue;
    end;
    // Use the same file-local label as FindChildGroup, but require a unique
    // direct GRUP 8 before counting any rows from this physical layer.
    lCellLabel := lLayers[i].Cell.FormID.ToCardinal;
    for j := 0 to Pred(lGroup.ElementCount) do
      if Supports(lGroup.Elements[j], IwbGroupRecord, lOwner) and
         (lOwner.GroupType = 8) and (lOwner.GroupLabel = lCellLabel) then begin
        if Assigned(lLayers[i].Group) then begin
          lLayers[i].Group := nil;
          lLayers[i].State := 'unresolved';
          lIncompleteLayers := True;
          Break;
        end;
        lLayers[i].Group := lOwner;
      end;
    if not Assigned(lLayers[i].Group) then
      Continue;
    lLayers[i].State := 'group';
    lLayers[i].Count := lLayers[i].Group.ElementCount;
    Inc(lTotal, lLayers[i].Count);
  end;

  Result := TJsonObject.Create;
  try
    WriteLocator(Result.O['world'].O['master'], lMaster);
    WriteLocator(Result.O['world'].O['winner'], lWorldWinner);
    lHits := Result.A['hits'];
    lCounts := Result.O['excludedCounts'];
    lCounts.I['unsupportedSignature'] := 0;
    lCounts.I['invalidRow'] := 0;
    lCounts.I['deletedWinner'] := 0;
    lCounts.I['nonWinner'] := 0;
    lCounts.I['winnerOutsideGroup'] := 0;
    lCounts.I['badPosition'] := 0;
    lCounts.I['outsideGrid'] := 0;
    lScanned := 0;
    lMatched := 0;
    lUnknown := 0;
    for i := 0 to High(lLayers) do
      for j := 0 to Pred(lLayers[i].Count) do begin
        if lScanned >= lBudget then
          Break;
        Inc(lScanned);
        Inc(lLayers[i].Scanned);
        if not Supports(lLayers[i].Group.Elements[j], IwbMainRecord, lRecord) or
           (lRecord._File <> lLayers[i].World._File) then begin
          Exclude('invalidRow', True);
          Continue;
        end;
        if (lRecord.Signature <> 'REFR') and (lRecord.Signature <> 'ACHR') then begin
          Exclude('unsupportedSignature');
          Continue;
        end;
        lWinner := lRecord.WinningOverride;
        if not Assigned(lWinner) then begin
          Exclude('invalidRow', True);
          Continue;
        end;
        if lWinner.IsDeleted then begin
          Exclude('deletedWinner');
          Continue;
        end;
        if not lRecord.IsWinningOverride then begin
          lFound := False;
          if Supports(lWinner.Container, IwbGroupRecord, lOwner) then
            for k := 0 to High(lLayers) do
              if lOwner = lLayers[k].Group then begin
                lFound := True;
                Break;
              end;
          if lFound then
            Exclude('nonWinner')
          else
            Exclude('winnerOutsideGroup');
          Continue;
        end;
        if not ReadAxisBits(lWinner, 'X', lPosition.x, lXBits) or
           not ReadAxisBits(lWinner, 'Y', lPosition.y, lYBits) then begin
          Exclude('badPosition', True);
          Continue;
        end;
        lPosition.z := 0;
        lGrid := wbPositionToGridCell(lPosition);
        lFound := False;
        for k := 0 to Pred(lCellCount) do
          if (lGrid.x = lCells[k].x) and (lGrid.y = lCells[k].y) then begin
            lFound := True;
            Break;
          end;
        if not lFound then begin
          Exclude('outsideGrid');
          Continue;
        end;
        Inc(lMatched);
        if lHits.Count >= lLimit then
          Continue;
        lRow := lHits.AddObject;
        WriteLocator(lRow.O['locator'], lWinner);
        WriteLocator(lRow.O['parentCell'], lLayers[i].Cell);
        lRow.I['groupType'] := 8;
        lRow.S['signature'] := lWinner.Signature;
        lRow.B['isWinningOverride'] := True;
        lRow.B['isDeleted'] := False;
        if lWinner.CanHaveBaseRecord and Supports(lWinner.BaseRecord, IwbMainRecord, lBase) then
          WriteLocator(lRow.O['base'], lBase);
        lValues := lRow.A['grid'];
        lValues.Add(lGrid.x);
        lValues.Add(lGrid.y);
        lValues := lRow.A['positionXY'];
        lValues.Add(Double(lPosition.x));
        lValues.Add(Double(lPosition.y));
        lValues := lRow.A['positionXYBits'];
        lValues.Add(IntToHex(lXBits, 8));
        lValues.Add(IntToHex(lYBits, 8));
      end;
    lOutputLayers := Result.A['layers'];
    for i := 0 to High(lLayers) do begin
      lRow := lOutputLayers.AddObject;
      WriteLocator(lRow.O['world'], lLayers[i].World);
      lRow.S['file'] := lLayers[i].World._File.FileName;
      if Assigned(lLayers[i].Cell) then
        WriteLocator(lRow.O['parentCell'], lLayers[i].Cell);
      lRow.S['status'] := lLayers[i].State;
      lRow.I['totalRows'] := lLayers[i].Count;
      lRow.I['scannedRows'] := lLayers[i].Scanned;
    end;
    Result.I['scanBudget'] := lBudget;
    Result.I['limit'] := lLimit;
    Result.I['scannedRows'] := lScanned;
    Result.I['totalRows'] := lTotal;
    Result.I['matchedRows'] := lMatched;
    Result.I['unclassifiedRows'] := lUnknown;
    Result.B['unresolvedLayers'] := lIncompleteLayers;
    Result.B['outputTruncated'] := lMatched > lHits.Count;
    Result.B['coverageIncomplete'] := lIncompleteLayers or (lScanned <> lTotal) or
      (lUnknown <> 0) or (lMatched > lHits.Count);
    Result.B['continuationSupported'] := False;
  except
    Result.Free;
    raise;
  end;
end;

procedure xeAutomationRegisterRecordsCommands;
begin
  xeAutomationRegisterCommand('records.list', xeAutomationRecordsList);
  xeAutomationRegisterCommand('records.query_world_persistent_grid', xeAutomationRecordsQueryWorldPersistentGrid);
  xeAutomationRegisterCommand('records.apply_filter', xeAutomationRecordsApplyFilter);
  xeAutomationRegisterCommand('records.base_record', xeAutomationRecordsBaseRecord);
  xeAutomationRegisterCommand('records.create', xeAutomationRecordsCreate);
  xeAutomationRegisterCommand('records.copy_into', xeAutomationRecordsCopyInto);
  xeAutomationRegisterCommand('records.delete', xeAutomationRecordsDelete);
  xeAutomationRegisterCommand('records.mark_deleted', xeAutomationRecordsMarkDeleted);
  xeAutomationRegisterCommand('records.conflict_status', xeAutomationRecordsConflictStatus);
  xeAutomationRegisterCommand('records.references', xeAutomationRecordsReferences);
  xeAutomationRegisterCommand('records.referenced_by', xeAutomationRecordsReferencedBy);
  xeAutomationRegisterCommand('records.diff_against_master', xeAutomationRecordsDiffAgainstMaster);
  xeAutomationRegisterCommand('records.subrecord_bytes', xeAutomationSubrecordBytes);
  xeAutomationRegisterCommand('records.find_by_form_id', xeAutomationRecordsFindByFormID);
  xeAutomationRegisterCommand('records.find_by_editor_id', xeAutomationRecordsFindByEditorID);
  xeAutomationRegisterCommand('records.get', xeAutomationRecordsGet);
  xeAutomationRegisterCommand('records.master_or_self', xeAutomationRecordsMasterOrSelf);
  xeAutomationRegisterCommand('records.winning_override', xeAutomationRecordsWinningOverride);
end;

end.


