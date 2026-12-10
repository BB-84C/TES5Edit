{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeAutomationReadSetEncoding;

interface

uses SysUtils, xeAutomationReadSet;

type
  TxeReadSetEncoding = record
    // Internal proof bytes, never a command result or a file sink. The caller
    // owns these arrays and tests can independently hash precisely these bytes.
    ProvisionalBytes, SemanticBytes: TBytes;
    ProvisionalHash, SemanticHash: string;
  end;
{$IFDEF WB_READSET_TESTS}
type
  // Standalone-test observation of the COMPLETED owned encoding only. Absent
  // from shipping; no SDK/native references, protocol option or production sink.
  TxeReadSetEncodingObserver = reference to procedure(const Encoding: TxeReadSetEncoding);
var
  xeReadSetEncodingObserver: TxeReadSetEncodingObserver;
{$ENDIF}

function xeEncodeOwnedReadSet(const Data: TxeOwnedReadSet;
  MaxEncodingBytes: Int64): TxeReadSetEncoding;

implementation

uses Classes, Hash, JsonDataObjects, xeAutomationErrors;

type
  TReadSetWriter = class
  private
    FStream: TMemoryStream;
    FLimit: Int64;
    procedure Put(const Text: string);
  public
    constructor Create(Limit: Int64);
    destructor Destroy; override;
    procedure Text(const Value: string);
    procedure Number(Value: Int64);
    procedure Flag(Value: Boolean);
    procedure Identity(const Value: TxeOwnedIdentity);
    procedure Strings(const Values: TArray<string>);
    procedure Payload(const Bytes: TBytes);
    function Finish(out Digest: string): TBytes;
  end;

procedure EncodingBudget(Limit, Observed: Int64);
var Details: TJsonObject;
begin
  Details := TJsonObject.Create;
  try
    Details.S['reason'] := 'encoding_budget';
    Details.L['limitBytes'] := Limit;
    Details.L['observedBytes'] := Observed;
    raise xeAutomationNewError(xeAutomationErrorReadSetMeasurementBudgetExceeded,
      'Readset measurement encoding exceeds its explicit budget', Details);
  finally
    Details.Free;
  end;
end;

constructor TReadSetWriter.Create(Limit: Int64);
begin
  inherited Create;
  if Limit < 1 then raise xeAutomationInvalidRequest('maxEncodingBytes must be positive');
  FLimit := Limit;
  FStream := TMemoryStream.Create;
end;

destructor TReadSetWriter.Destroy;
begin
  FStream.Free;
  inherited;
end;

procedure TReadSetWriter.Put(const Text: string);
var Count: Integer; Bytes: TBytes;
begin
  Count := TEncoding.UTF8.GetByteCount(Text);
  // Count before allocating/converting. The Delphi byte-array representation
  // also needs an addressable length; this is not a measured native heap peak.
  if (FStream.Size > FLimit - Count) or (FStream.Size > MaxInt - Count) then
    EncodingBudget(FLimit, FStream.Size + Count);
  Bytes := TEncoding.UTF8.GetBytes(Text);
  if Count <> 0 then FStream.WriteBuffer(Bytes[0], Count);
end;

procedure TReadSetWriter.Text(const Value: string);
begin
  // Netstrings use UTF8 BYTE lengths, not UTF16 character counts. Empty strings,
  // embedded delimiters, NUL, Unicode and array boundaries remain unambiguous.
  Put(IntToStr(TEncoding.UTF8.GetByteCount(Value)) + ':');
  Put(Value);
  Put(',');
end;

procedure TReadSetWriter.Number(Value: Int64);
begin Text(IntToStr(Value)); end;

procedure TReadSetWriter.Flag(Value: Boolean);
begin Number(Ord(Value)); end;

procedure TReadSetWriter.Identity(const Value: TxeOwnedIdentity);
begin
  Text(Value.FileName); Text(Value.Signature); Number(Value.FullID);
  Number(Value.PhysicalFileSlot); Number(Value.NamespaceSlot); Flag(Value.Injected);
end;

procedure TReadSetWriter.Strings(const Values: TArray<string>);
begin
  Number(Length(Values));
  for var Value in Values do Text(Value);
end;

procedure TReadSetWriter.Payload(const Bytes: TBytes);
begin
  // Hex is deliberately provisional TEXT, not JSON wire size or native layout.
  // One byte at a time avoids an unbounded temporary hex/string allocation.
  Number(Length(Bytes));
  for var Value in Bytes do Put(IntToHex(Value, 2));
  Put(';');
end;

function TReadSetWriter.Finish(out Digest: string): TBytes;
begin
  FStream.Position := 0;
  Digest := THashSHA2.GetHashString(FStream, THashSHA2.TSHA2Version.SHA256);
  SetLength(Result, Integer(FStream.Size));
  FStream.Position := 0;
  if Length(Result) <> 0 then FStream.ReadBuffer(Result[0], Length(Result));
end;

function Encode(const Data: TxeOwnedReadSet; Measurements: Boolean;
  Limit: Int64; out Digest: string): TBytes;
var W: TReadSetWriter;
begin
  W := TReadSetWriter.Create(Limit);
  try
    W.Text('xedit-owned-readset-netstrings-v1');
    W.Flag(Measurements);
    W.Flag(Data.Complete); W.Flag(Data.FieldsComplete); W.Flag(Data.DiscoveryComplete);
    W.Text(Data.StopReason); W.Text(Data.NativeExceptionClass); W.Identity(Data.Target);
    W.Number(Length(Data.Rows));
    for var Row in Data.Rows do begin
      W.Number(Row.FullID); W.Text(Row.Outcome); W.Identity(Row.Winner);
      W.Number(Row.WinnerCellID); W.Flag(Row.WinnerCellResolved);
      W.Flag(Row.Deleted); W.Flag(Row.InitiallyDisabled); W.Flag(Row.Persistent);
      W.Number(Length(Row.Sources));
      for var Source in Row.Sources do begin
        W.Identity(Source.Identity); W.Number(Source.CellID);
        W.Flag(Source.CellResolved); W.Number(Source.Subgroup); W.Flag(Source.IsPartial);
      end;
      W.Number(Length(Row.Fields));
      for var Field in Row.Fields do begin
        W.Text(Field.Path); W.Text(Field.State); W.Text(Field.Reason); W.Payload(Field.Payload);
      end;
      W.Text(Row.MaterializationReason); W.Strings(Row.MissingMembers); W.Strings(Row.IgnoredMembers);
    end;
    // All DTO counters/accounting/timings are excluded from semanticHash. This
    // separate domain is useful for cold/warm comparisons, not a snapshot token.
    if Measurements then begin
      W.Number(Data.FilesConsidered); W.Number(Data.FilesPinned); W.Number(Data.FilesCompleted);
      W.Number(Data.RecordVisits); W.Number(Data.CandidatesPinned);
      W.Number(Data.DiscoveryResolved); W.Number(Data.DiscoveryUnresolved);
      W.Number(Data.PhysicalMatches); W.Number(Data.UniqueReferences);
      W.Number(Data.AncestrySteps); W.Number(Data.FieldVisits);
      W.Number(Data.Members); W.Number(Data.DeletedRows); W.Number(Data.MovedOutRows); W.Number(Data.UnresolvedRows);
      W.Number(Data.FieldsCopied); W.Number(Data.FieldsMissing); W.Number(Data.FieldsUnsupported);
      W.Number(Data.OwnedBytes); W.Number(Data.PayloadBytes);
      W.Number(Data.PinMilliseconds); W.Number(Data.ResolveMilliseconds);
      W.Number(Data.PrepassVisits); W.Number(Data.PlannedPinBytes); W.Number(Data.PrepassMilliseconds);
      W.Number(Data.ColdPlannedBytes); W.Number(Data.ColdRecords); W.Number(Data.MaterializationFailures);
    end;
    Result := W.Finish(Digest);
  finally W.Free; end;
end;

function xeEncodeOwnedReadSet(const Data: TxeOwnedReadSet;
  MaxEncodingBytes: Int64): TxeReadSetEncoding;
begin
  Result := Default(TxeReadSetEncoding);
  Result.ProvisionalBytes := Encode(Data, True, MaxEncodingBytes, Result.ProvisionalHash);
  Result.SemanticBytes := Encode(Data, False, MaxEncodingBytes, Result.SemanticHash);
{$IFDEF WB_READSET_TESTS}
  // Both passes succeeded. Observe the actual same-call bytes before return;
  // the owned test caller is responsible for clearing its temporary closure.
  if Assigned(xeReadSetEncodingObserver) then
    xeReadSetEncodingObserver(Result);
{$ENDIF}
end;

end.
