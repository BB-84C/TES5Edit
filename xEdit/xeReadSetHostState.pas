{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeReadSetHostState;

interface

type
  TxeReadSetTreeState = record
    Present, Editing, EditPending, HasEditLink: Boolean;
    UpdateCount: Cardinal;
  end;
  TxeReadSetHostState = record
    MainThread, Live, Enabled, Closing: Boolean;
    LoaderDone, CompletionSucceeded, LoaderError, Terminating, ParallelRefs: Boolean;
    CompletionDepth: Integer;
    ThreadsRetired, ThreadObservationFailed: Boolean;
    MainHandleAllocated, MainEnabled, ClientEnabled, ScriptHeld: Boolean;
    ExecutingJobDepth, WaitLifetimeCount, ModalLevel: Integer;
    MessageLockDepth, DispatchDepth: Integer;
    Trees: array[0..3] of TxeReadSetTreeState;
  end;

  // UI-thread-only bookkeeping. A WM completion does not imply thread exit.
  // Its caller ends this scope AFTER the body and its managed locals unwind.
  TxeReadSetLoadState = record
    Pending, Depth: Integer;
    Failed, Succeeded: Boolean;
    procedure Started;
    procedure EnterCompletion;
    procedure LeaveCompletion(Success: Boolean);
  end;

function xeReadSetHostIsQuiescent(const State: TxeReadSetHostState;
  ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;

implementation

uses SysUtils;

procedure TxeReadSetLoadState.Started;
begin
  Inc(Pending);
  Succeeded := False;
end;

procedure TxeReadSetLoadState.EnterCompletion;
begin
  Inc(Depth);
  Succeeded := False;
end;

procedure TxeReadSetLoadState.LeaveCompletion(Success: Boolean);
begin
  Assert(Depth > 0);
  Dec(Depth);
  if Pending > 0 then
    Dec(Pending)
  else
    Failed := True; // unsolicited completion cannot qualify an unstarted host
  Failed := Failed or not Success;
  Succeeded := not Failed and (Depth = 0) and (Pending = 0);
end;

function xeReadSetHostIsQuiescent(const State: TxeReadSetHostState;
  ExpectedMessageLockDepth: Integer; out Reason: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  Reason := '';
  if not State.MainThread then Reason := 'not_main_thread'
  else if not State.Live then Reason := 'host_destroyed'
  else if State.Closing then Reason := 'host_closing'
  else if not State.Enabled then Reason := 'provider_disabled'
  else if State.ThreadObservationFailed then Reason := 'loader_observation_failed'
  else if not State.ThreadsRetired then Reason := 'loader_not_retired'
  else if not State.LoaderDone then Reason := 'loader_not_done'
  else if State.CompletionDepth <> 0 then Reason := 'loader_completion_active'
  else if not State.CompletionSucceeded then Reason := 'loader_completion_incomplete'
  else if State.LoaderError then Reason := 'loader_error'
  else if State.Terminating then Reason := 'terminating'
  else if State.ParallelRefs then Reason := 'parallel_references'
  else if not State.MainHandleAllocated then Reason := 'main_handle_unallocated'
  else if not State.MainEnabled or not State.ClientEnabled then Reason := 'ui_disabled'
  else if State.ScriptHeld then Reason := 'script_running'
  else if State.ExecutingJobDepth <> 0 then Reason := 'job_executing'
  else if State.WaitLifetimeCount <> 0 then Reason := 'wait_form_alive'
  else if State.ModalLevel <> 0 then Reason := 'modal_active'
  else if (ExpectedMessageLockDepth <> 0) and (ExpectedMessageLockDepth <> 1) then Reason := 'invalid_expected_message_depth'
  else if State.MessageLockDepth <> ExpectedMessageLockDepth then Reason := 'message_lock_depth'
  else if State.DispatchDepth <> 1 then Reason := 'not_single_dispatch';
  if Reason <> '' then Exit;
  for I := Low(State.Trees) to High(State.Trees) do begin
    if not State.Trees[I].Present then Reason := 'tree_unavailable'
    else if State.Trees[I].Editing then Reason := 'tree_editing'
    else if State.Trees[I].EditPending then Reason := 'tree_edit_pending'
    else if State.Trees[I].HasEditLink then Reason := 'tree_edit_link'
    else if State.Trees[I].UpdateCount <> 0 then Reason := 'tree_updating';
    if Reason <> '' then begin
      Reason := Reason + ':' + IntToStr(I);
      Exit;
    end;
  end;
  Result := True;
end;

end.
