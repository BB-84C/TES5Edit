{******************************************************************************

  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.

*******************************************************************************}

unit xeAutomationServeLoop;

interface

function xeAutomationServeLoopPipeName: string;
function xeAutomationServeLoopExitRequested: Boolean;
function xeAutomationServeLoopDispatchDepth: Integer;
procedure xeAutomationServeLoopStart;
procedure xeAutomationServeLoopStop;
procedure xeAutomationServeLoopPoll;
procedure xeAutomationServeLoopRequestExit;

implementation

uses
  xeHostActivity,
  JsonDataObjects,
  xeAutomationCommandsCleaning,
  xeAutomationCommandsFileHygiene,
  xeAutomationCommandsJobs,
  xeAutomationCommandsPluginAnalysis,
  xeAutomationCommandsValidation,
  xeAutomationCommandsSession,
  xeAutomationCommandsSessionNavigation,
  Windows,
  Messages,
  Classes,
  Forms,
  SysUtils,
  xeAutomationCommandsElements,
  xeAutomationCommandsFiles,
  xeAutomationCommandsRecords,
  xeAutomationCommandsTerrain,
  xeAutomationCommandsCells,
  xeAutomationCommandsActors,
  xeAutomationCommandsScripts,
  xeAutomationHostCli,
  xeAutomationTransportPipe;

const
  // ChildGroup element walks can legitimately return hundreds of flat record
  // stubs. Keep the message-pipe buffer above those response sizes so large
  // read-only enumerations do not get misreported as broken-pipe daemon failures.
  xeAutomationServeBufferSize = 4 * 1024 * 1024;
  // A message-mode pipe refuses a message larger than its output buffer, and the
  // raising WriteFile used to escape into the 50 ms serve timer, which then disabled
  // the listener for good (one huge reply killed the whole daemon). Leave room for the
  // error envelope below the buffer and answer oversized results explicitly; a reply is
  // never truncated onto the wire.
  // XE_AUTOMATION_SMALL_SERVE_LIMIT exists only so the oversize path can be exercised
  // with an ordinary small reply in a throwaway build; it is never defined for a
  // shipped binary (same convention as the WB_*_TESTS defines in Core).
{$IFDEF XE_AUTOMATION_SMALL_SERVE_LIMIT}
  xeAutomationServeResponseLimitBytes = 1024;
{$ELSE}
  xeAutomationServeResponseLimitBytes = xeAutomationServeBufferSize - (64 * 1024);
{$ENDIF}
  xeAutomationServeOversizeErrorCode = 'response_too_large';

var
  xeAutomationServeActive: Boolean;
  xeAutomationServeCommandsRegistered: Boolean;
  xeAutomationServeExitRequested: Boolean;
  xeAutomationServePipeNameValue: string;
  xeAutomationServePipeHandle: THandle = INVALID_HANDLE_VALUE;

function xeAutomationServeLoopPipeName: string;
begin
  Result := xeAutomationServePipeNameValue;
end;

function xeAutomationServeLoopExitRequested: Boolean;
begin
  Result := xeAutomationServeExitRequested;
end;

procedure xeAutomationServeLoopRequestExit;
begin
  // The current request is allowed to finish; subsequent timer polls are barred
  // until its response bytes are flushed and WM_CLOSE is posted below.
  xeAutomationServeExitRequested := True;
end;

procedure xeAutomationServeLoopResetPipe;
begin
  if xeAutomationPipeHandleIsOpen(xeAutomationServePipeHandle) then
    DisconnectNamedPipe(xeAutomationServePipeHandle);
  xeAutomationResetPipeHandle(xeAutomationServePipeHandle);
end;

procedure xeAutomationServeLoopEnsurePipe;
begin
  if xeAutomationPipeHandleIsOpen(xeAutomationServePipeHandle) then
    Exit;

  xeAutomationServePipeHandle := CreateNamedPipe(
    PChar(xeAutomationServePipeNameValue),
    PIPE_ACCESS_DUPLEX,
    PIPE_TYPE_MESSAGE or PIPE_READMODE_MESSAGE or PIPE_NOWAIT,
    1,
    xeAutomationServeBufferSize,
    xeAutomationServeBufferSize,
    0,
    nil
  );
  if not xeAutomationPipeHandleIsOpen(xeAutomationServePipeHandle) then
    RaiseLastOSError;
end;

function xeAutomationServeLoopTryConnectClient: Boolean;
var
  lError: Cardinal;
begin
  Result := ConnectNamedPipe(xeAutomationServePipeHandle, nil);
  if Result then
    Exit;

  lError := GetLastError;
  case lError of
    ERROR_PIPE_CONNECTED:
      Result := True;
    ERROR_PIPE_LISTENING:
      Result := False;
    ERROR_NO_DATA:
      begin
        // A previous client dropped its end before the server disconnected this
        // pipe instance. Reset now so the next poll can create a fresh listener.
        xeAutomationServeLoopResetPipe;
        Result := False;
      end;
  else
    RaiseLastOSError(lError);
  end;
end;

procedure xeAutomationServeLoopReadPipeBytes(out aBytes: TBytes);
var
  lBuffer: TBytes;
  lBytesRead: Cardinal;
  lError: Cardinal;
  lStream: TBytesStream;
begin
  SetLength(lBuffer, 4096);
  lStream := TBytesStream.Create;
  try
    repeat
      if ReadFile(xeAutomationServePipeHandle, lBuffer[0], Length(lBuffer), lBytesRead, nil) then begin
        if lBytesRead > 0 then
          lStream.WriteBuffer(lBuffer[0], lBytesRead);
        Break;
      end;

      lError := GetLastError;
      if lError <> ERROR_MORE_DATA then
        RaiseLastOSError(lError);

      if lBytesRead > 0 then
        lStream.WriteBuffer(lBuffer[0], lBytesRead);
    until False;

    aBytes := Copy(lStream.Bytes, 0, lStream.Size);
  finally
    lStream.Free;
  end;
end;

procedure xeAutomationServeLoopWritePipeBytes(const aBytes: TBytes);
var
  lError: Cardinal;
  lWritten: Cardinal;
begin
  if Length(aBytes) = 0 then
    Exit;

  // This procedure must never raise: it runs inside the 50 ms serve timer, and an
  // escaping exception used to disable the listener and shut the daemon down. Pipe
  // write problems are connection-local — reset the pipe and let the next poll create
  // a fresh instance.
  try
    if not WriteFile(xeAutomationServePipeHandle, aBytes[0], Length(aBytes), lWritten, nil) then begin
      lError := GetLastError;
      // ERROR_BROKEN_PIPE / ERROR_PIPE_NOT_CONNECTED / ERROR_NO_DATA: a client that
      // disconnected mid-exchange. Any other error (including a message that exceeds
      // the pipe buffer) also only costs this one exchange.
      if lError <> 0 then
        xeAutomationServeLoopResetPipe;
      Exit;
    end;

    if lWritten <> Cardinal(Length(aBytes)) then begin
      // External pipe clients can race close/read timing on the nonblocking
      // message pipe; treat peer loss as connection-local, not daemon-fatal.
      xeAutomationServeLoopResetPipe;
      Exit;
    end;
  except
    on E: Exception do
      xeAutomationServeLoopResetPipe;
  end;
end;

function xeAutomationServeLoopTryReadRequest(out aRequestBytes: TBytes): Boolean;
var
  lBytesAvailable: Cardinal;
  lError: Cardinal;
begin
  Result := False;
  SetLength(aRequestBytes, 0);

  if not PeekNamedPipe(xeAutomationServePipeHandle, nil, 0, nil, @lBytesAvailable, nil) then begin
    lError := GetLastError;
    if lError in [ERROR_BROKEN_PIPE, ERROR_PIPE_NOT_CONNECTED] then begin
      xeAutomationServeLoopResetPipe;
      Exit(False);
    end;
    RaiseLastOSError(lError);
  end;

  if lBytesAvailable = 0 then
    Exit(False);

  xeAutomationServeLoopReadPipeBytes(aRequestBytes);
  Result := True;
end;

procedure xeAutomationServeLoopStart;
begin
  xeAutomationServeLoopStop;
  // Serve mode owns the loaded-data command surface. Register it exactly once
  // here, after xEdit finishes loading the real session, so one-shot CLI stays
  // stateless and duplicate registration mistakes still fail loudly.
  if not xeAutomationServeCommandsRegistered then begin
    xeAutomationRegisterSessionCommands;
    // Navigation is loaded-session-only because it drives the live main form
    // through xEdit's native JumpTo seam instead of a headless data lookup.
    xeAutomationRegisterSessionNavigationCommands;
    xeAutomationRegisterFilesCommands;
    // Loaded-data daemon sessions must expose file hygiene before any capabilities
    // probe, because direct callers may invoke these commands immediately by PID.
    xeAutomationRegisterFileHygieneCommands;
    // Plugin analysis is read-only but depends on loaded files, so daemon startup
    // wires it beside file hygiene before job commands/capabilities are queried.
    xeAutomationRegisterPluginAnalysisCommands;
    // Validation jobs are loaded-data read-only checks. Register them before the
    // job command facade so daemon capabilities and jobs.start agree immediately.
    xeAutomationRegisterValidationCommands;
    // 6D cleaning jobs share loaded xEdit state and must be registered before the
    // job facade so jobs.start and capabilities observe the same implemented set.
    xeAutomationRegisterCleaningCommands;
    xeAutomationRegisterRecordsCommands;
    xeAutomationRegisterTerrainCommands;
    xeAutomationRegisterCellCommands;
    xeAutomationRegisterActorCommands;
    xeAutomationRegisterElementsCommands;
    // Scripts run against loaded data and locator resolution, so expose them only
    // after the session/files/records/elements command surface has been wired.
    xeAutomationRegisterScriptsCommands;
    // Job commands are registered after file hygiene so the batch job kind is
    // visible to both lifecycle commands and the capabilities response.
    xeAutomationRegisterJobsCommands;
    xeAutomationServeCommandsRegistered := True;
  end;
  xeAutomationServeExitRequested := False;
  xeAutomationServeActive := True;
  xeAutomationServePipeNameValue := xeAutomationPipeNameForPid(GetCurrentProcessId);
  xeAutomationServeLoopEnsurePipe;
end;

procedure xeAutomationServeLoopStop;
begin
  xeAutomationServeActive := False;
  xeAutomationServeLoopResetPipe;
  xeAutomationServePipeNameValue := '';
end;

function xeAutomationServeLoopRequestCommand(const aRequestText: string): string;
var
  lRequest: TJsonObject;
begin
  Result := '';
  lRequest := nil;
  try
    try
      lRequest := TJsonObject.Parse(aRequestText) as TJsonObject;
      if Assigned(lRequest) and (lRequest.Types['command'] = jdtString) then
        Result := lRequest.S['command'];
    except
      Result := '';
    end;
  finally
    lRequest.Free;
  end;
end;

function xeAutomationServeLoopOversizeResponse(const aCommand: string; aBytes: Integer): string;
var
  lCommand: string;
begin
  lCommand := aCommand;
  if lCommand = '' then
    lCommand := 'unknown';
  Result := Format(
    '{"ok":false,"command":"%s","error":{"code":"%s","message":"Automation response is %d bytes, ' +
    'over the %d byte serve limit; narrow the request (limit/offset) or split it",' +
    '"details":{"bytes":%d,"limit":%d}}}',
    [lCommand, xeAutomationServeOversizeErrorCode, aBytes, xeAutomationServeResponseLimitBytes,
     aBytes, xeAutomationServeResponseLimitBytes]
  );
end;

procedure xeAutomationServeLoopPollBody;
var
  lRequestBytes: TBytes;
  lRequestText: string;
  lResponseText: string;
  lResponseBytes: TBytes;
begin
  if not xeAutomationServeActive or xeAutomationServeExitRequested then
    Exit;

  xeAutomationServeLoopEnsurePipe;
  if not xeAutomationServeLoopTryConnectClient then
    Exit;

  if not xeAutomationServeLoopTryReadRequest(lRequestBytes) then
    Exit;

  try
    // Serve mode reuses the host request executor so CLI, call, and daemon paths
    // all share one request/response and error-envelope implementation.
    lRequestText := TEncoding.UTF8.GetString(lRequestBytes);
    lResponseText := xeAutomationExecuteRequestText(lRequestText);
    lResponseBytes := TEncoding.UTF8.GetBytes(lResponseText);
    if Length(lResponseBytes) > xeAutomationServeResponseLimitBytes then
      // Never put a truncated frame on the wire: a short reply would deserialize as a
      // broken daemon to the client. Answer with a deterministic error envelope so the
      // caller can narrow the request, and keep the listener polling.
      lResponseBytes := TEncoding.UTF8.GetBytes(
        xeAutomationServeLoopOversizeResponse(
          xeAutomationServeLoopRequestCommand(lRequestText),
          Length(lResponseBytes)
        )
      );
    xeAutomationServeLoopWritePipeBytes(lResponseBytes);
    FlushFileBuffers(xeAutomationServePipeHandle);
    if xeAutomationServeExitRequested then begin
      // session.flush promises that its complete response reaches the pipe before
      // normal VCL shutdown releases Application.Run to the trailing DoRename.
      // If no main form can receive WM_CLOSE, Terminate still unwinds Run cleanly.
      if Assigned(Application.MainForm) then begin
        if not PostMessage(Application.MainForm.Handle, WM_CLOSE, 0, 0) then
          Application.Terminate;
      end else
        Application.Terminate;
    end;
  finally
    xeAutomationServeLoopResetPipe;
  end;
end;

function xeAutomationServeLoopDispatchDepth: Integer;
begin
  Result := xeServePollDepth;
end;

procedure xeAutomationServeLoopPoll;
begin
  // Guard before even probing/consuming the pipe: a handler's progress pump
  // must not consume another pending request or reset the outer request's pipe.
  if not xeTryEnterServePoll then Exit;
  try
    xeAutomationServeLoopPollBody;
  finally
    xeLeaveServePoll;
  end;
end;

initialization
  xeAutomationServePipeHandle := INVALID_HANDLE_VALUE;
  xeAutomationServeExitRequested := False;

finalization
  xeAutomationServeLoopStop;
end.

