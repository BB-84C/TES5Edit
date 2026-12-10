{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeReadSetHostAdapter;

interface

uses Windows, xeAutomationReadSet, xeReadSetHostState, xeReadSetThreadObserver;

type
  TxeReadSetStateReader = function: TxeReadSetHostState of object;
  TxeReadSetHostAdapter = class(TInterfacedObject, IxeReadSetHost)
  private
    FReadState: TxeReadSetStateReader;
    FObserver: TxeReadSetThreadObserver;
    FEnabled, FClosing: Boolean;
    FThreadFailure: Integer;
    FLoad: TxeReadSetLoadState;
  public
    constructor Create(Reader: TxeReadSetStateReader);
    destructor Destroy; override;
    procedure Invalidate;
    procedure LoaderStarted(Source: THandle);
    procedure LoaderFailed;
    procedure EnterCompletion;
    procedure LeaveCompletion(Success: Boolean);
    function DisableForClose: Boolean;
    procedure CancelClose(PreviouslyEnabled: Boolean);
    function CheckQuiescent(ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
  end;

implementation

uses Classes, SysUtils;

constructor TxeReadSetHostAdapter.Create(Reader: TxeReadSetStateReader);
begin
  inherited Create;
  FReadState := Reader; // plain method pointer, not a closure retaining TfrmMain
  FObserver := TxeReadSetThreadObserver.Create;
end;

destructor TxeReadSetHostAdapter.Destroy;
begin
  Invalidate;
  inherited;
end;

procedure TxeReadSetHostAdapter.Invalidate;
begin
  FEnabled := False;
  FClosing := True;
  FReadState := nil;
  FreeAndNil(FObserver);
end;

procedure TxeReadSetHostAdapter.LoaderStarted(Source: THandle);
begin
  FEnabled := False;
  FLoad.Started;
  if Assigned(FObserver) then begin
    FObserver.ReapRetired;
    FObserver.RegisterThread(Source);
  end;
end;

procedure TxeReadSetHostAdapter.EnterCompletion;
begin
  FLoad.EnterCompletion;
end;

procedure TxeReadSetHostAdapter.LoaderFailed;
begin
  // The worker owns an interface reference to this adapter, NOT to the form.
  // This is its only cross-thread write; it remains valid after Invalidate.
  InterlockedExchange(FThreadFailure, 1);
end;

procedure TxeReadSetHostAdapter.LeaveCompletion(Success: Boolean);
begin
  FLoad.LeaveCompletion(Success);
  // Eligibility is still freshly checked on every call, including retirement.
  if FLoad.Succeeded and not FClosing and Assigned(FReadState) then
    FEnabled := True;
end;

function TxeReadSetHostAdapter.DisableForClose: Boolean;
begin
  Result := FEnabled;
  FEnabled := False;
  FClosing := True;
end;

procedure TxeReadSetHostAdapter.CancelClose(PreviouslyEnabled: Boolean);
begin
  FClosing := False;
  FEnabled := PreviouslyEnabled;
  // No cached admission verdict is restored. CheckQuiescent must run again.
end;

function TxeReadSetHostAdapter.CheckQuiescent(ExpectedMessageLockDepth: Integer;
  out Reason: string): Boolean;
var
  State: TxeReadSetHostState;
  Retired, ObservationFailed: Boolean;
begin
  Result := False;
  if GetCurrentThreadId <> MainThreadID then begin
    Reason := 'not_main_thread';
    Exit;
  end;
  if not Assigned(FReadState) then begin
    Reason := 'host_destroyed';
    Exit;
  end;
  // Close may already have freed tree controls; do not call the facade then.
  if FClosing then begin
    Reason := 'host_closing';
    Exit;
  end;
  // Observe the kernel signal BEFORE reading the worker's final error/terminate
  // writes. Otherwise an error written between a state read and thread exit
  // could be hidden behind a newly signaled handle in this very admission call.
  Retired := False;
  ObservationFailed := True;
  if Assigned(FObserver) then begin
    Retired := FObserver.AllRetired;
    ObservationFailed := FObserver.Failed;
  end;
  if ObservationFailed then begin
    Reason := 'loader_observation_failed';
    Exit;
  end;
  if not Retired then begin
    Reason := 'loader_not_retired';
    Exit;
  end;
  State := FReadState();
  State.LoaderError := State.LoaderError or (InterlockedCompareExchange(FThreadFailure, 0, 0) <> 0);
  State.Enabled := FEnabled;
  State.Closing := FClosing;
  State.CompletionDepth := FLoad.Depth;
  State.CompletionSucceeded := FLoad.Succeeded;
  State.ThreadsRetired := Retired;
  State.ThreadObservationFailed := ObservationFailed;
  Result := xeReadSetHostIsQuiescent(State, ExpectedMessageLockDepth, Reason);
end;

end.
