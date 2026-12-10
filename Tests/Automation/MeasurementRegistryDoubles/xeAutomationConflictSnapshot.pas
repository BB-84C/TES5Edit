{ Test-link dependency double for UNUSED conflict commands. These are declaration
  shapes only; any attempt to use a conflict implementation fails explicitly.
  records.get and its legacy summaries remain the actual production methods. }
unit xeAutomationConflictSnapshot;
interface
uses wbInterface;
type
  TxeAutomationConflictParticipant = record
    FileRef: IwbFile;
    Role: string;
    Present: Boolean;
  end;
  TxeAutomationConflictParticipants = array of TxeAutomationConflictParticipant;
  TxeAutomationConflictChildSnapshot = record
    Element, LocatorElement: IwbElement;
    ConflictAll: TConflictAll;
    ConflictThis: TConflictThis;
    Participants: TxeAutomationConflictParticipants;
  end;
  TxeAutomationConflictChildSnapshots = array of TxeAutomationConflictChildSnapshot;
  TxeAutomationConflictChildGroupSignature = record
    Signature: string;
    Total, Conflicting: Integer;
  end;
  TxeAutomationConflictChildGroupSignatures = array of TxeAutomationConflictChildGroupSignature;
  TxeAutomationConflictChildGroupHit = record
    RecordRef: IwbMainRecord;
    ConflictAll: TConflictAll;
    ConflictThis: TConflictThis;
  end;
  TxeAutomationConflictChildGroupHits = array of TxeAutomationConflictChildGroupHit;
  TxeAutomationConflictChildGroupSnapshot = record
    Present: Boolean;
    Count: Integer;
    HasConflict: Boolean;
    Signatures: TxeAutomationConflictChildGroupSignatures;
    ConflictingHits: TxeAutomationConflictChildGroupHits;
    ConflictingHitsTruncated: Boolean;
  end;
  TxeAutomationConflictSnapshot = record
    Element: IwbElement;
    ConflictAll: TConflictAll;
    ConflictThis: TConflictThis;
    Participants: TxeAutomationConflictParticipants;
    Children: TxeAutomationConflictChildSnapshots;
    ChildrenTruncated: Boolean;
    ChildGroup: TxeAutomationConflictChildGroupSnapshot;
  end;
function xeAutomationSnapshotRecordConflict(const ARecord: IwbMainRecord; const ALimit: Integer): TxeAutomationConflictSnapshot;
function xeAutomationSnapshotElementConflict(const AElement: IwbElement; const ALimit: Integer): TxeAutomationConflictSnapshot;
implementation
uses SysUtils;
function xeAutomationSnapshotRecordConflict(const ARecord: IwbMainRecord; const ALimit: Integer): TxeAutomationConflictSnapshot;
begin
  raise Exception.Create('Unused conflict registry double called; no conflict coverage in measurement harness');
end;
function xeAutomationSnapshotElementConflict(const AElement: IwbElement; const ALimit: Integer): TxeAutomationConflictSnapshot;
begin
  raise Exception.Create('Unused conflict registry double called; no conflict coverage in measurement harness');
end;
end.
