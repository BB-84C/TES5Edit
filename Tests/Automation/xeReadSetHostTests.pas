{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeReadSetHostTests;

interface

procedure RunReadSetHostTests;

implementation

uses
  Windows, Messages, SysUtils, Classes, Types, Forms, Controls, StdCtrls, ExtCtrls,
  VirtualTrees, JsonDataObjects, xeMessagePump, xeHostActivity,
  xeReadSetHostState, xeReadSetThreadObserver, xeReadSetVclProbe,
  xeReadSetHostAdapter, xeAutomationReadSet, xeAutomationJobs,
  xeScriptExecutionGuard;

procedure Check(Value: Boolean; const Message: string);
begin
  if not Value then raise Exception.Create(Message);
end;

function IdleState: TxeReadSetHostState;
var
  I: Integer;
begin
  Result := Default(TxeReadSetHostState);
  Result.MainThread := True;
  Result.Live := True;
  Result.Enabled := True;
  Result.LoaderDone := True;
  Result.CompletionSucceeded := True;
  Result.ThreadsRetired := True;
  Result.MainHandleAllocated := True;
  Result.MainEnabled := True;
  Result.ClientEnabled := True;
  Result.DispatchDepth := 1;
  for I := 0 to 3 do Result.Trees[I].Present := True;
end;

procedure TestClassifier;
var
  S: TxeReadSetHostState;
  Reason: string;
  I, TreeIndex: Integer;
begin
  S := IdleState;
  Check(xeReadSetHostIsQuiescent(S, 0, Reason), 'qualified idle denied');
  S.MessageLockDepth := 1;
  Check(xeReadSetHostIsQuiescent(S, 1, Reason), 'inner depth one denied');
  Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'outer accepted depth one');
  Check(not xeReadSetHostIsQuiescent(S, 2, Reason), 'unsupported expected depth accepted');
  for I := 0 to 20 do begin
    S := IdleState;
    case I of
      0: S.MainThread := False;
      1: S.Live := False;
      2: S.Enabled := False;
      3: S.Closing := True;
      4: S.LoaderDone := False;
      5: S.CompletionSucceeded := False;
      6: S.CompletionDepth := 1;
      7: S.LoaderError := True;
      8: S.Terminating := True;
      9: S.ParallelRefs := True;
      10: S.ThreadsRetired := False;
      11: S.ThreadObservationFailed := True;
      12: S.MainHandleAllocated := False;
      13: S.MainEnabled := False;
      14: S.ClientEnabled := False;
      15: S.ScriptHeld := True;
      16: S.ExecutingJobDepth := 1;
      17: S.WaitLifetimeCount := 1;
      18: S.ModalLevel := 1;
      19: S.MessageLockDepth := -1;
      20: S.DispatchDepth := 0;
    end;
    Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'busy condition admitted: ' + IntToStr(I));
    Check(Reason <> '', 'busy reason empty');
  end;
  S := IdleState;
  S.DispatchDepth := 2;
  Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'nested dispatch admitted');
  for TreeIndex := 0 to 3 do
    for I := 0 to 4 do begin
      S := IdleState;
      case I of
        0: S.Trees[TreeIndex].Present := False;
        1: S.Trees[TreeIndex].Editing := True;
        2: S.Trees[TreeIndex].EditPending := True;
        3: S.Trees[TreeIndex].HasEditLink := True;
        4: S.Trees[TreeIndex].UpdateCount := 1;
      end;
      Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'editable tree admitted');
      Check(Copy(Reason, Length(Reason), 1) = IntToStr(TreeIndex), 'wrong tree in reason');
    end;
end;

type
  TCompletionFinalizer = class(TInterfacedObject)
    Load: ^TxeReadSetLoadState;
    ObservedActive: PBoolean;
    destructor Destroy; override;
  end;

destructor TCompletionFinalizer.Destroy;
begin
  ObservedActive^ := (Load^.Depth = 1) and not Load^.Succeeded;
  inherited;
end;

function CompletionBody(var L: TxeReadSetLoadState; Mode: Integer;
  var FinalizedInside: Boolean): Boolean;
var
  Witness: TCompletionFinalizer;
  Local: IInterface;
begin
  Witness := TCompletionFinalizer.Create;
  Witness.Load := @L;
  Witness.ObservedActive := @FinalizedInside;
  Local := Witness;
  if Mode = 1 then Exit(True); // same explicit success on native early exits
  if Mode = 2 then raise Exception.Create('completion body failure');
  Result := True;
end;

procedure TestCompletion;
var
  L: TxeReadSetLoadState;
  I: Integer;
  Success, FinalizedInside: Boolean;
begin
  L := Default(TxeReadSetLoadState);
  Check(not L.Succeeded, 'new host starts ready');
  L.Started;
  L.EnterCompletion;
  Check((L.Depth = 1) and not L.Succeeded, 'completion body admitted');
  L.LeaveCompletion(True);
  Check(L.Succeeded and (L.Depth = 0), 'successful completion missing');
  // Same state is reused for compare and delta launches, not just initial load.
  L.Started;
  Check(not L.Succeeded, 'compare launch retained old ready');
  L.EnterCompletion;
  L.Started;
  L.EnterCompletion;
  L.LeaveCompletion(True);
  Check(not L.Succeeded and (L.Depth = 1), 'nested completion admitted');
  L.LeaveCompletion(True);
  Check(L.Succeeded, 'all successful completions not ready');
  L.Started;
  L.EnterCompletion;
  try
    try
      raise Exception.Create('injected completion error');
    finally
      L.LeaveCompletion(False);
    end;
  except
    on E: Exception do Check(E.Message = 'injected completion error', 'wrong failure');
  end;
  Check(L.Failed and not L.Succeeded and (L.Depth = 0), 'error completion admitted');
  for I := 0 to 2 do begin
    L := Default(TxeReadSetLoadState);
    L.Started;
    L.EnterCompletion;
    Success := False;
    FinalizedInside := False;
    try
      try
        Success := CompletionBody(L, I, FinalizedInside);
      finally
        L.LeaveCompletion(Success);
      end;
    except
      on E: Exception do Check((I = 2) and (E.Message = 'completion body failure'), 'unexpected completion exception');
    end;
    Check(FinalizedInside, 'managed locals finalized outside completion depth');
    Check(L.Succeeded = (I <> 2), 'normal/early/error completion result wrong');
    Check(L.Depth = 0, 'completion depth leaked');
  end;
end;

type
  TPumpReceiver = class
    Calls, ObservedDepth: Integer;
    Window: HWND;
    procedure Receive(var Msg: TMessage);
  end;

procedure TPumpReceiver.Receive(var Msg: TMessage);
begin
  if Msg.Msg = WM_APP + 77 then begin
    Inc(Calls);
    ObservedDepth := xeProcessMessagesLockDepth;
    DoProcessMessages; // must be suppressed by the REAL shared depth
    Msg.Result := 0;
  end else Msg.Result := DefWindowProc(Window, Msg.Msg, Msg.WParam, Msg.LParam);
end;

procedure TestMessagePumpAndScopes;
var
  R: TPumpReceiver;
begin
  Check(xeProcessMessagesLockDepth = 0, 'entry message lock leak');
  Check(LockProcessMessages = 0, 'legacy lock return changed');
  Check(LockProcessMessages = 1, 'legacy nested lock return changed');
  Check(UnLockProcessMessages = 2, 'legacy nested unlock return changed');
  Check(UnLockProcessMessages = 1, 'legacy unlock return changed');
  Check(UnLockProcessMessages = 0, 'legacy negative unlock return changed');
  Check(xeProcessMessagesLockDepth = -1, 'legacy negative depth clamped');
  Check(LockProcessMessages = -1, 'legacy negative lock return changed');
  R := TPumpReceiver.Create;
  try
    R.Window := AllocateHWnd(R.Receive);
    Check(PostMessage(R.Window, WM_APP + 77, 0, 0), 'owned message post failed');
    LockProcessMessages;
    try
      DoProcessMessages;
      Check(R.Calls = 0, 'locked pump dispatched');
    finally
      UnLockProcessMessages;
    end;
    DoProcessMessages;
    Check((R.Calls = 1) and (R.ObservedDepth = 1), 'real VCL dispatch depth wrong');
    Check(xeProcessMessagesLockDepth = 0, 'pump leaked lock');
  finally
    if R.Window <> 0 then DeallocateHWnd(R.Window);
    R.Free;
  end;
  Check(xeTryEnterServePoll, 'first poll denied');
  try
    Check(not xeTryEnterServePoll, 'nested poll entered');
    Check(xeServePollDepth = 1, 'nested attempt changed sole-dispatch depth');
  finally
    xeLeaveServePoll;
  end;
  try
    Check(xeTryEnterServePoll, 'poll did not recover');
    try
      raise Exception.Create('injected poll error');
    finally
      xeLeaveServePoll;
    end;
  except
    on E: Exception do Check(E.Message = 'injected poll error', 'wrong poll exception');
  end;
  Check(xeServePollDepth = 0, 'exception leaked poll depth');
  // Shared production counter only; NOT an instantiated TfrmWait test.
  xeEnterWaitLifetime;
  try
    xeEnterWaitLifetime;
    try Check(xeWaitLifetimeCount = 2, 'nested wait lifetime lost');
    finally xeLeaveWaitLifetime; end;
    Check(xeWaitLifetimeCount = 1, 'hidden/deferred wait disappeared');
  finally xeLeaveWaitLifetime; end;
  Check(xeWaitLifetimeCount = 0, 'wait lifetime leaked');
end;

var
  JobObserved: Boolean;

procedure JobProbe(const AJobId: string; const ADryRun, ADryRunSpecified: Boolean;
  const ATarget, AOptions: TJsonObject; const AFindings: TJsonArray;
  const ASummary, AResult, AFailure: TJsonObject);
begin
  JobObserved := xeAutomationExecutingJobDepth = 1;
  if AOptions.B['throw'] then raise Exception.Create('owned handler failure');
end;

procedure TestJobsAndScript;
var
  Options, Started, Finished: TJsonObject;
  I: Integer;
  S: TxeReadSetHostState;
  Reason: string;
begin
  xeAutomationRegisterJobKind('readset-host-test', JobProbe);
  Options := TJsonObject.Create;
  try
    for I := 0 to 1 do begin
      Options.B['throw'] := I = 1;
      Started := xeAutomationStartJob('readset-host-test', True, True, nil, Options);
      try
        Check(Started.S['state'] = 'queued', 'job did not queue');
        Check(xeAutomationExecutingJobDepth = 0, 'queued job counted as executing');
        JobObserved := False;
        Finished := xeAutomationGetJob(Started.S['jobId']);
        try
          Check(JobObserved, 'real job handler not in executing scope');
          if I = 0 then Check(Finished.S['state'] = 'succeeded', 'job success lost')
          else Check(Finished.S['state'] = 'failed', 'native job error lost');
        finally Finished.Free; end;
        Check(xeAutomationExecutingJobDepth = 0, 'job scope leaked');
      finally Started.Free; end;
    end;
  finally Options.Free; end;
  Check(xeScriptGuardTryAcquire('readset-host-test'), 'script guard already held');
  try
    S := IdleState;
    S.ScriptHeld := xeScriptGuardIsHeld;
    Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'real script guard ignored');
  finally xeScriptGuardRelease; end;
end;

type
  TTreeInjection = class(TVirtualStringTree)
    procedure InjectPending(Value: Boolean);
    procedure InjectEditingFlag(Value: Boolean);
  end;
  TNoFocusEditLink = class(TInterfacedObject, IVTEditLink)
    Edit: TEdit; // owned by hidden form, never focused/shown by this link
    Began, Ended, Canceled: Integer;
    function BeginEdit: Boolean; stdcall;
    function CancelEdit: Boolean; stdcall;
    function EndEdit: Boolean; stdcall;
    function PrepareEdit(Tree: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex): Boolean; stdcall;
    procedure ProcessMessage(var Message: TMessage); stdcall;
    procedure SetBounds(R: TRect); stdcall;
  end;
  TEditorFactory = class
    Link: IVTEditLink;
    procedure CreateEditor(Sender: TBaseVirtualTree; Node: PVirtualNode;
      Column: TColumnIndex; out EditLink: IVTEditLink);
  end;

procedure TTreeInjection.InjectPending(Value: Boolean);
begin
  if Value then TreeStates := TreeStates + [tsEditPending]
  else TreeStates := TreeStates - [tsEditPending];
end;

procedure TTreeInjection.InjectEditingFlag(Value: Boolean);
begin
  if Value then TreeStates := TreeStates + [tsEditing]
  else TreeStates := TreeStates - [tsEditing];
end;

function TNoFocusEditLink.BeginEdit: Boolean;
begin
  Inc(Began);
  Result := True;
end;

function TNoFocusEditLink.CancelEdit: Boolean;
begin
  Inc(Canceled);
  Result := True;
end;

function TNoFocusEditLink.EndEdit: Boolean;
begin
  Inc(Ended);
  Result := True;
end;

function TNoFocusEditLink.PrepareEdit(Tree: TBaseVirtualTree; Node: PVirtualNode;
  Column: TColumnIndex): Boolean;
begin
  Result := True;
end;

procedure TNoFocusEditLink.ProcessMessage(var Message: TMessage);
begin
end;

procedure TNoFocusEditLink.SetBounds(R: TRect);
begin
  // Deliberately no stock editor: the stock BeginEdit calls SetFocus.
end;

procedure TEditorFactory.CreateEditor(Sender: TBaseVirtualTree; Node: PVirtualNode;
  Column: TColumnIndex; out EditLink: IVTEditLink);
begin
  EditLink := Link;
end;

procedure TestVclControls;
var
  Form: TForm;
  Client: TPanel;
  S: TxeReadSetHostState;
  H: HWND;
  Reason: string;
begin
  Form := TForm.CreateNew(nil);
  try
    Form.Visible := False;
    Client := TPanel.Create(Form);
    Client.Visible := False;
    Client.Parent := Form;
    Check(not Form.HandleAllocated and not Client.HandleAllocated, 'pristine controls allocated');
    S := IdleState;
    xeReadSetProbeControls(Form, Client, S);
    Check(not S.MainHandleAllocated, 'probe claims absent main HWND');
    Check(not Form.HandleAllocated and not Client.HandleAllocated, 'probe allocated HWND');
    H := Form.Handle; // explicit hidden test setup, not admission
    xeReadSetProbeControls(Form, Client, S);
    Check(S.MainHandleAllocated and S.MainEnabled and S.ClientEnabled, 'hidden allocated controls not enabled');
    Check(xeReadSetHostIsQuiescent(S, 0, Reason), 'hidden enabled control denied');
    Client.Enabled := False;
    xeReadSetProbeControls(Form, Client, S);
    Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'disabled real client admitted');
    Client.Enabled := True;
    Form.Enabled := False;
    xeReadSetProbeControls(Form, Client, S);
    Check(not S.MainEnabled, 'disabled VCL main missed');
    Form.Enabled := True;
    EnableWindow(H, False);
    try
      xeReadSetProbeControls(Form, Client, S);
      Check(not S.MainEnabled, 'native-only disabled HWND missed');
    finally EnableWindow(H, True); end;
  finally Form.Free; end;
end;

procedure TestVclTrees;
var
  Form: TForm;
  Tree: TTreeInjection;
  Factory: TEditorFactory;
  Link: TNoFocusEditLink;
  S: TxeReadSetHostState;
  P: TxeReadSetTreeState;
  Reason: string;
  I: Integer;
begin
  Form := TForm.CreateNew(nil);
  Factory := TEditorFactory.Create;
  try
    Form.Visible := False;
    Tree := TTreeInjection.Create(Form);
    Tree.Visible := False;
    Tree.Parent := Form;
    // No Handle read: the probe must not allocate handles even for pristine UI.
    Check(not Tree.HandleAllocated, 'test tree unexpectedly allocated');
    P := xeReadSetProbeTree(Tree);
    Check(P.Present and not P.Editing and not P.HasEditLink, 'pristine tree state wrong');
    Check(not Tree.HandleAllocated, 'probe created tree HWND');
    Tree.InjectPending(True); // explicit framework-state injection, not a mouse gesture
    P := xeReadSetProbeTree(Tree);
    Check(P.EditPending, 'pending protected state missed');
    Tree.InjectPending(False);
    Tree.BeginUpdate;
    try
      Check(xeReadSetProbeTree(Tree).UpdateCount > 0, 'real BeginUpdate missed');
    finally Tree.EndUpdate; end;
    Link := TNoFocusEditLink.Create;
    Factory.Link := Link;
    Link.Edit := TEdit.Create(Form);
    Link.Edit.Visible := False;
    Link.Edit.Parent := Form;
    Link.Edit.Text := 'uncommitted owned editor text';
    Tree.OnCreateEditor := Factory.CreateEditor;
    Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions + [toEditable];
    Check(Tree.EditNode(Tree.AddChild(nil), -1), 'actual VT EditNode did not begin');
    Check(Tree.IsEditing and (Link.Began = 1), 'actual editing not established');
    for I := 0 to 3 do begin
      S := IdleState;
      S.Trees[I] := xeReadSetProbeTree(Tree);
      Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'actual editor admitted');
      Check(Tree.IsEditing, 'probe ended editing');
      Check(Link.Edit.Text = 'uncommitted owned editor text', 'probe changed editor text');
      Check((Link.Ended = 0) and (Link.Canceled = 0), 'probe called EndEdit/CancelEdit');
    end;
    // Keep the native-created link but inject the flag transition explicitly.
    // This tests the separate link gate, not a claimed native transition event.
    Tree.InjectEditingFlag(False);
    try
      P := xeReadSetProbeTree(Tree);
      Check(not P.Editing and P.HasEditLink, 'edit-link-only state missed');
      S := IdleState;
      S.Trees[0] := P;
      Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'edit-link-only state admitted');
    finally Tree.InjectEditingFlag(True); end;
    Application.ModalStarted;
    try
      S := IdleState;
      S.ModalLevel := Application.ModalLevel;
      Check(not xeReadSetHostIsQuiescent(S, 0, Reason), 'VCL modal nesting ignored');
    finally Application.ModalFinished; end;
    // Teardown may cancel its own editor. The zero-commit/cancel assertion above
    // is scoped to admission; do not disguise ordinary destruction as a probe.
  finally
    Form.Free;
    Factory.Free;
  end;
end;

type
  TFaultObserver = class(TxeReadSetThreadObserver)
    DupOK, ThrowDup, ThrowRemember: Boolean;
    Signal: DWORD;
    Closed: PInteger;
    function DuplicateForObservation(Source: THandle; out Owned: THandle): Boolean; override;
    function QuerySignal(Owned: THandle): DWORD; override;
    procedure CloseOwned(Owned: THandle); override;
    procedure RememberOwned(Owned: THandle); override;
  end;

function TFaultObserver.DuplicateForObservation(Source: THandle; out Owned: THandle): Boolean;
begin
  Owned := 0;
  if ThrowDup then raise Exception.Create('injected duplicate failure');
  Result := DupOK;
  if Result then Owned := 123; // OS-double only; never passed to Win32
end;

function TFaultObserver.QuerySignal(Owned: THandle): DWORD;
begin
  Result := Signal;
end;

procedure TFaultObserver.CloseOwned(Owned: THandle);
begin
  Inc(Closed^);
end;

procedure TFaultObserver.RememberOwned(Owned: THandle);
begin
  if ThrowRemember then raise EOutOfMemory.Create('injected registration failure');
  inherited;
end;

procedure TestObserverFailures;
var
  O: TFaultObserver;
  Closed, I: Integer;
begin
  for I := 0 to 1 do begin
    Closed := 0;
    O := TFaultObserver.Create;
    O.Closed := @Closed;
    try
      O.ThrowDup := I = 1;
      O.RegisterThread(0);
      Check(O.Failed and not O.AllRetired, 'dup failure did not latch');
      O.ThrowDup := False;
      O.DupOK := True;
      O.Signal := WAIT_OBJECT_0;
      O.RegisterThread(0);
      Check(not O.AllRetired, 'later success erased failure');
      O.ReapRetired;
      O.ReapRetired;
      Check(Closed = 1, 'duplicate reaped more than once');
    finally O.Free; end;
    Check(Closed = 1, 'destructor double-closed reaped handle');
  end;
  Closed := 0;
  O := TFaultObserver.Create;
  O.Closed := @Closed;
  try
    O.DupOK := True;
    O.Signal := WAIT_FAILED;
    O.RegisterThread(0);
    Check(not O.AllRetired and O.Failed, 'WAIT_FAILED did not latch');
    O.Signal := WAIT_OBJECT_0;
    Check(not O.AllRetired, 'signal cleared WAIT_FAILED');
    Check(Closed = 0, 'admission cleaned handles');
  finally O.Free; end;
  Check(Closed = 1, 'destroy did not close owned duplicate exactly once');
  Closed := 0;
  O := TFaultObserver.Create;
  O.Closed := @Closed;
  try
    O.DupOK := True;
    O.ThrowRemember := True;
    O.RegisterThread(0);
    Check(O.Failed and not O.AllRetired, 'registration allocation failure escaped latch');
    Check(Closed = 1, 'failed registration leaked its unregistered duplicate');
  finally O.Free; end;
  Check(Closed = 1, 'failed registration duplicate closed twice');
end;

type
  TCountingObserver = class(TxeReadSetThreadObserver)
    Closes: Integer;
    FailDuplicate: Boolean;
    function DuplicateForObservation(Source: THandle; out Owned: THandle): Boolean; override;
    procedure CloseOwned(Owned: THandle); override;
  end;
  TWorkerControl = class
    ExecuteEntered, ExecuteRelease, TerminateEntered, DestroyEntered, DestroyRelease: THandle;
    TerminateRelease, TerminateCompleted: THandle;
    JoinHandle: THandle;
    Observer: TCountingObserver;
    ProbeHost: IxeReadSetHost;
    OffThreadRejected: Boolean;
    TerminateObservedBusy: Boolean;
    constructor Create;
    destructor Destroy; override;
    procedure OnTerminated(Sender: TObject);
  end;
  TSelfFreeWorker = class(TThread)
    C: TWorkerControl;
    constructor Create(Control: TWorkerControl);
    procedure Execute; override;
    procedure DoTerminate; override;
    destructor Destroy; override;
  end;

procedure AwaitEvent(Event: THandle; const Phase: string);
begin
  // Safety deadline is not an ordering oracle: every assertion is event-driven.
  Check(WaitForSingleObject(Event, 10000) = WAIT_OBJECT_0, 'owned event deadline: ' + Phase);
end;

procedure TCountingObserver.CloseOwned(Owned: THandle);
begin
  Inc(Closes);
  inherited;
end;

function TCountingObserver.DuplicateForObservation(Source: THandle; out Owned: THandle): Boolean;
begin
  Owned := 0;
  if FailDuplicate then Exit(False);
  Result := inherited DuplicateForObservation(Source, Owned);
end;

constructor TWorkerControl.Create;
begin
  inherited;
  Observer := TCountingObserver.Create;
  ExecuteEntered := CreateEvent(nil, True, False, nil);
  ExecuteRelease := CreateEvent(nil, True, False, nil);
  TerminateEntered := CreateEvent(nil, True, False, nil);
  TerminateRelease := CreateEvent(nil, True, True, nil);
  TerminateCompleted := CreateEvent(nil, True, False, nil);
  DestroyEntered := CreateEvent(nil, True, False, nil);
  DestroyRelease := CreateEvent(nil, True, False, nil);
  Check((ExecuteEntered <> 0) and (ExecuteRelease <> 0) and (TerminateEntered <> 0)
    and (TerminateRelease <> 0) and (TerminateCompleted <> 0)
    and (DestroyEntered <> 0) and (DestroyRelease <> 0), 'event creation failed');
end;

destructor TWorkerControl.Destroy;
begin
  if JoinHandle <> 0 then CloseHandle(JoinHandle);
  if ExecuteEntered <> 0 then CloseHandle(ExecuteEntered);
  if ExecuteRelease <> 0 then CloseHandle(ExecuteRelease);
  if TerminateEntered <> 0 then CloseHandle(TerminateEntered);
  if TerminateRelease <> 0 then CloseHandle(TerminateRelease);
  if TerminateCompleted <> 0 then CloseHandle(TerminateCompleted);
  if DestroyEntered <> 0 then CloseHandle(DestroyEntered);
  if DestroyRelease <> 0 then CloseHandle(DestroyRelease);
  Observer.Free;
  inherited;
end;

procedure TWorkerControl.OnTerminated(Sender: TObject);
begin
  TerminateObservedBusy := not Observer.AllRetired;
  // This worker's completed callback, not the process-wide RTL wake event,
  // is the handshake. Publish only after the observation has been written.
  SetEvent(TerminateCompleted);
end;

constructor TSelfFreeWorker.Create(Control: TWorkerControl);
begin
  C := Control;
  inherited Create(False);
  FreeOnTerminate := True;
  OnTerminate := C.OnTerminated;
  // Same registration point as both real TLoaderThread constructors.
  C.Observer.RegisterThread(Handle);
  if not DuplicateHandle(GetCurrentProcess, Handle, GetCurrentProcess,
    @C.JoinHandle, Windows.SYNCHRONIZE, False, 0) then begin
    SetEvent(C.ExecuteRelease);
    SetEvent(C.TerminateRelease);
    SetEvent(C.DestroyRelease);
    RaiseLastOSError;
  end;
end;

procedure TSelfFreeWorker.Execute;
var
  Reason: string;
begin
  if Assigned(C.ProbeHost) then
    C.OffThreadRejected := not C.ProbeHost.CheckQuiescent(0, Reason) and (Reason = 'not_main_thread');
  SetEvent(C.ExecuteEntered);
  AwaitEvent(C.ExecuteRelease, 'Execute release');
end;

procedure TSelfFreeWorker.DoTerminate;
begin
  SetEvent(C.TerminateEntered);
  AwaitEvent(C.TerminateRelease, 'before inherited DoTerminate');
  inherited; // actual RTL OnTerminate synchronization, not a fake callback
end;

destructor TSelfFreeWorker.Destroy;
begin
  SetEvent(C.DestroyEntered);
  AwaitEvent(C.DestroyRelease, 'destructor release');
  inherited;
end;

function AwaitOwnedTermination(C: TWorkerControl;
  ReleaseAfterEmptyPass: THandle = 0): Integer;
var
  Deadline: UInt64;
  Status: DWORD;
begin
  Result := 0;
  Deadline := GetTickCount64 + 10000;
  repeat
    Status := WaitForSingleObject(C.TerminateCompleted, 0);
    if Status = WAIT_OBJECT_0 then Exit;
    Check(Status = WAIT_TIMEOUT, 'owned OnTerminate completion event failed');
    Check(GetTickCount64 < Deadline, 'owned OnTerminate callback deadline');
    // A finished thread signals RTL SyncEvent even with no queued callback.
    // Empty (or unrelated) passes say nothing about this worker's completion.
    if not CheckSynchronize(10) then begin
      Inc(Result);
      if ReleaseAfterEmptyPass <> 0 then begin
        // Regression-only gate: force an empty pass before THIS worker can
        // queue its callback. Ordinary callers leave the gate parameter zero.
        Check(SetEvent(ReleaseAfterEmptyPass), 'owned DoTerminate gate release failed');
        ReleaseAfterEmptyPass := 0;
      end;
    end;
  until False;
end;

procedure DrainOwnedWorker(C: TWorkerControl);
var
  Deadline: UInt64;
begin
  SetEvent(C.ExecuteRelease);
  SetEvent(C.TerminateRelease);
  SetEvent(C.DestroyRelease);
  Deadline := GetTickCount64 + 10000;
  while WaitForSingleObject(C.JoinHandle, 0) = WAIT_TIMEOUT do begin
    Check(GetTickCount64 < Deadline, 'owned worker cleanup deadline; no terminate/free attempted');
    CheckSynchronize(10); // service the owned RTL OnTerminate, never desktop input
  end;
  Check(WaitForSingleObject(C.JoinHandle, 0) = WAIT_OBJECT_0, 'owned join handle failed');
end;

type
  TStateSource = class
    State: TxeReadSetHostState;
    Calls: Integer;
    function Read: TxeReadSetHostState;
  end;

function TStateSource.Read: TxeReadSetHostState;
begin
  Inc(Calls);
  Result := State;
  Result.MessageLockDepth := xeProcessMessagesLockDepth;
  Result.DispatchDepth := xeServePollDepth;
end;

procedure TestActualThreadRetirement;
var
  C: TWorkerControl;
  I: Integer;
begin
  for I := 0 to 1 do begin
  C := TWorkerControl.Create;
  try
    C.Observer.FailDuplicate := I = 1;
    TSelfFreeWorker.Create(C); // never store or dereference the self-free object
    try
      AwaitEvent(C.ExecuteEntered, 'Execute entry');
      Check(not C.Observer.AllRetired, 'Execute pause reported retired');
      SetEvent(C.ExecuteRelease);
      AwaitEvent(C.TerminateEntered, 'DoTerminate entry');
      Check(not C.Observer.AllRetired, 'OnTerminate pending reported retired');
      AwaitOwnedTermination(C);
      Check(C.TerminateObservedBusy, 'OnTerminate callback reported retired');
      AwaitEvent(C.DestroyEntered, 'destructor entry');
      Check(not C.Observer.AllRetired, 'destructor pause reported retired');
      Check(C.Observer.Closes = 0, 'queries closed live duplicate');
      SetEvent(C.DestroyRelease);
      AwaitEvent(C.JoinHandle, 'native thread retirement');
      if I = 0 then Check(C.Observer.AllRetired, 'signaled thread not retired')
      else Check(not C.Observer.AllRetired and C.Observer.Failed,
        'duplicate failure did not remain sticky despite real worker completion');
      Check(C.Observer.Closes = 0, 'query reaped handle');
      C.Observer.ReapRetired;
      C.Observer.ReapRetired;
      Check(C.Observer.Closes = 1 - I, 'native duplicate close count wrong');
    finally
      DrainOwnedWorker(C);
    end;
  finally
    // If teardown fails, the runner reports failure; never free a live worker.
    if (C.JoinHandle = 0) or (WaitForSingleObject(C.JoinHandle, 0) = WAIT_OBJECT_0) then C.Free;
  end;
  end;
end;

procedure TestStaleRtlWakeBeforeOnTerminate;
var
  Current, Previous: TWorkerControl;
  EmptyPasses: Integer;
begin
  Current := nil;
  Previous := nil;
  try
    try
      Current := TWorkerControl.Create;
      Check(ResetEvent(Current.TerminateRelease), 'cannot arm owned DoTerminate gate');
      TSelfFreeWorker.Create(Current);
      AwaitEvent(Current.ExecuteEntered, 'gated current Execute entry');
      SetEvent(Current.ExecuteRelease);
      AwaitEvent(Current.TerminateEntered, 'current paused before inherited DoTerminate');
      Check(not Current.Observer.AllRetired, 'gated current worker reported retired');

      Previous := TWorkerControl.Create;
      SetEvent(Previous.ExecuteRelease);
      SetEvent(Previous.DestroyRelease);
      TSelfFreeWorker.Create(Previous);
      AwaitOwnedTermination(Previous);
      Check(Previous.TerminateObservedBusy, 'previous callback missed live thread');
      AwaitEvent(Previous.JoinHandle, 'previous native retirement');
      Check(Previous.Observer.AllRetired, 'previous worker not retired');
      // ThreadProc signals the real shared RTL SyncEvent AFTER OnTerminate.
      // Native join proves this happened; no synthetic SetEvent/ResetEvent on
      // RTL state, and no CheckSynchronize between join and this assertion.
      Check(WaitForSingleObject(Classes.SyncEvent, 0) = WAIT_OBJECT_0,
        'finished worker did not leave the expected RTL wake');
      Check(WaitForSingleObject(Current.TerminateCompleted, 0) = WAIT_TIMEOUT,
        'current callback ran through its closed gate');

      EmptyPasses := AwaitOwnedTermination(Current, Current.TerminateRelease);
      Check(EmptyPasses > 0, 'regression did not exercise an empty synchronization pass');
      Check(Current.TerminateObservedBusy, 'actual current callback reported retired');
      AwaitEvent(Current.DestroyEntered, 'current destructor pause after callback');
      Check(not Current.Observer.AllRetired, 'current destructor pause reported retired');
      Check(Current.Observer.Closes = 0, 'query closed current duplicate');
      SetEvent(Current.DestroyRelease);
      AwaitEvent(Current.JoinHandle, 'current native retirement');
      Check(Current.Observer.AllRetired, 'current native retirement not observed');
      Current.Observer.ReapRetired;
      Current.Observer.ReapRetired;
      Check(Current.Observer.Closes = 1, 'current duplicate not closed exactly once');
      Previous.Observer.ReapRetired;
      Check(Previous.Observer.Closes = 1, 'previous duplicate not closed exactly once');
    finally
      // Both workers must be released even when an assertion or one drain fails.
      // Release every owned gate before servicing either worker's synchronization.
      if Assigned(Current) then begin
        SetEvent(Current.ExecuteRelease);
        SetEvent(Current.TerminateRelease);
        SetEvent(Current.DestroyRelease);
      end;
      if Assigned(Previous) then begin
        SetEvent(Previous.ExecuteRelease);
        SetEvent(Previous.TerminateRelease);
        SetEvent(Previous.DestroyRelease);
      end;
      try
        if Assigned(Current) and (Current.JoinHandle <> 0) then DrainOwnedWorker(Current);
      finally
        if Assigned(Previous) and (Previous.JoinHandle <> 0) then DrainOwnedWorker(Previous);
      end;
    end;
  finally
    // No self-free TThread object is retained or freed. Control/handle ownership
    // is released only after the OS proves each associated thread has exited.
    if Assigned(Current) then
      if (Current.JoinHandle = 0) or (WaitForSingleObject(Current.JoinHandle, 0) = WAIT_OBJECT_0) then Current.Free;
    if Assigned(Previous) then
      if (Previous.JoinHandle = 0) or (WaitForSingleObject(Previous.JoinHandle, 0) = WAIT_OBJECT_0) then Previous.Free;
  end;
end;

procedure TestAdapterOwnership;
var
  Source: TStateSource;
  A: TxeReadSetHostAdapter;
  Host: IxeReadSetHost;
  Queried: IInterface;
  C: TWorkerControl;
  PreviouslyEnabled: Boolean;
  Reason: string;
  Before: Integer;
begin
  Source := TStateSource.Create;
  C := nil;
  A := nil;
  try
    Source.State := IdleState;
    A := TxeReadSetHostAdapter.Create(Source.Read);
    Host := A;
    Check(Supports(Host, StringToGUID('{BA9F26E6-3696-4B8A-AF28-E1BAE54D2749}'), Queried),
      'shared new private host IID not implemented');
    Queried := nil;
    Check(not Host.CheckQuiescent(0, Reason), 'adapter default admitted');
    Check(not A.DisableForClose, 'disabled adapter previous state wrong');
    A.CancelClose(False);
    Check(not Host.CheckQuiescent(0, Reason), 'cancel close enabled new host');
    C := TWorkerControl.Create;
    C.ProbeHost := Host;
    TSelfFreeWorker.Create(C);
    try
      AwaitEvent(C.ExecuteEntered, 'adapter worker entry');
      Check(C.OffThreadRejected, 'adapter touched source off main thread');
      A.LoaderStarted(C.JoinHandle);
      A.EnterCompletion;
      A.LeaveCompletion(True);
      Check(not Host.CheckQuiescent(0, Reason) and (Reason = 'loader_not_retired'),
        'completion admitted live worker');
    finally DrainOwnedWorker(C); end;
    Check(xeTryEnterServePoll, 'adapter dispatch entry failed');
    try
      Check(Host.CheckQuiescent(0, Reason), 'completed/retired adapter denied: ' + Reason);
      LockProcessMessages;
      try
        Check(Host.CheckQuiescent(1, Reason), 'adapter inner depth denied');
        Check(not Host.CheckQuiescent(0, Reason), 'adapter ignored actual message depth');
      finally UnLockProcessMessages; end;
      PreviouslyEnabled := A.DisableForClose;
      Check(PreviouslyEnabled, 'close lost previous enabled state');
      Before := Source.Calls;
      Check(not Host.CheckQuiescent(0, Reason), 'closing adapter admitted');
      Check(Source.Calls = Before, 'closing adapter read potentially freed controls');
      Source.State.ClientEnabled := False;
      A.CancelClose(PreviouslyEnabled);
      Check(not Host.CheckQuiescent(0, Reason) and (Reason = 'ui_disabled'),
        'cancel restored a cached verdict instead of checking current state');
      Source.State.ClientEnabled := True;
      Check(Host.CheckQuiescent(0, Reason), 'cancel lost provider enable state');
      A.LoaderFailed;
      Check(not Host.CheckQuiescent(0, Reason) and (Reason = 'loader_error'),
        'post-completion worker failure admitted');
    finally xeLeaveServePoll; end;
    A.Invalidate;
    FreeAndNil(Source);
    Check(not Host.CheckQuiescent(0, Reason), 'invalidated adapter admitted');
    Check(Reason = 'host_destroyed', 'invalidated adapter retained source');
    // External Host remains callable after its source/form was freed.
  finally
    if Assigned(A) then A.Invalidate;
    if Assigned(C) then
      if (C.JoinHandle = 0) or (WaitForSingleObject(C.JoinHandle, 0) = WAIT_OBJECT_0) then C.Free;
    Queried := nil;
    Host := nil;
    Source.Free;
  end;
end;

procedure RunCase(const Name: string; Body: TProc);
var
  Foreground: HWND;
begin
  Foreground := GetForegroundWindow;
  try
    Body();
  finally
    Check(GetForegroundWindow = Foreground, 'foreground changed in ' + Name);
  end;
  Writeln('PASS ', Name, ' foreground-unchanged');
end;

procedure RunReadSetHostTests;
begin
  RunCase('pure-admission-matrix', TestClassifier);
  RunCase('pure-completion-all-launches', TestCompletion);
  RunCase('shared-message-pump-and-activity-scopes', TestMessagePumpAndScopes);
  RunCase('actual-job-execution-and-script-guard', TestJobsAndScript);
  RunCase('actual-hidden-controls-no-handle-creation', TestVclControls);
  RunCase('actual-hidden-VT-edit-link-and-injected-pending', TestVclTrees);
  RunCase('OS-double-sticky-failures', TestObserverFailures);
  RunCase('actual-self-free-thread-retirement', TestActualThreadRetirement);
  RunCase('stale-RTL-wake-before-owned-OnTerminate', TestStaleRtlWakeBeforeOnTerminate);
  RunCase('adapter-weak-source-lifetime', TestAdapterOwnership);
end;

end.
