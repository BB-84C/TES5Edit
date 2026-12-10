{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeReadSetThreadObserver;

interface

uses Windows, Generics.Collections;

type
  TxeReadSetThreadObserver = class
  private
    FHandles: TList<THandle>;
    FFailed: Boolean;
  protected
    // Narrow OS seams also permit deterministic fault injection in the harness.
    function DuplicateForObservation(Source: THandle; out Owned: THandle): Boolean; virtual;
    function QuerySignal(Owned: THandle): DWORD; virtual;
    procedure CloseOwned(Owned: THandle); virtual;
    procedure RememberOwned(Owned: THandle); virtual;
  public
    constructor Create;
    destructor Destroy; override;
    procedure RegisterThread(Source: THandle);
    function AllRetired: Boolean;
    procedure ReapRetired;
    property Failed: Boolean read FFailed;
  end;

implementation

constructor TxeReadSetThreadObserver.Create;
begin
  inherited;
  FHandles := TList<THandle>.Create;
end;

destructor TxeReadSetThreadObserver.Destroy;
var
  H: THandle;
begin
  // Close ONLY our duplicates, whether signaled or not. Closing a duplicate
  // never terminates, joins or frees its original self-freeing TThread.
  if Assigned(FHandles) then begin
    for H in FHandles do CloseOwned(H);
    FHandles.Free;
  end;
  inherited;
end;

function TxeReadSetThreadObserver.DuplicateForObservation(Source: THandle;
  out Owned: THandle): Boolean;
begin
  Owned := 0;
  Result := DuplicateHandle(GetCurrentProcess, Source, GetCurrentProcess,
    @Owned, SYNCHRONIZE, False, 0);
end;

function TxeReadSetThreadObserver.QuerySignal(Owned: THandle): DWORD;
begin
  Result := WaitForSingleObject(Owned, 0);
end;

procedure TxeReadSetThreadObserver.CloseOwned(Owned: THandle);
begin
  CloseHandle(Owned);
end;

procedure TxeReadSetThreadObserver.RememberOwned(Owned: THandle);
begin
  FHandles.Add(Owned);
end;

procedure TxeReadSetThreadObserver.RegisterThread(Source: THandle);
var
  H: THandle;
begin
  H := 0;
  // Observation failure must not abort an otherwise working legacy loader.
  try
    if not DuplicateForObservation(Source, H) then begin
      FFailed := True;
      Exit;
    end;
    try
      RememberOwned(H);
    except
      CloseOwned(H);
      raise;
    end;
  except
    FFailed := True;
  end;
end;

function TxeReadSetThreadObserver.AllRetired: Boolean;
var
  H: THandle;
begin
  Result := not FFailed;
  for H in FHandles do
    case QuerySignal(H) of
      WAIT_OBJECT_0: ;
      WAIT_TIMEOUT: Result := False;
    else
      FFailed := True;
      Result := False;
    end;
end;

procedure TxeReadSetThreadObserver.ReapRetired;
var
  I: Integer;
begin
  // Deliberately separate from admission: a state query has no handle cleanup.
  for I := FHandles.Count - 1 downto 0 do
    case QuerySignal(FHandles[I]) of
      WAIT_OBJECT_0: begin
        CloseOwned(FHandles[I]);
        FHandles.Delete(I);
      end;
      WAIT_TIMEOUT: ;
    else
      FFailed := True;
    end;
end;

end.
