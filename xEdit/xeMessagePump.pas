{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeMessagePump;

interface

function LockProcessMessages: Integer;
function UnLockProcessMessages: Integer;
procedure DoProcessMessages;
function xeProcessMessagesLockDepth: Integer;

implementation

uses Forms;

threadvar
  ProcessMessagesLockCount: Integer;

// Moved verbatim from xeMainForm: return the PREVIOUS depth, including the
// legacy negative-depth behaviour. There is only one counter, not a mirror.
function LockProcessMessages: Integer;
begin
  Result := ProcessMessagesLockCount;
  Inc(ProcessMessagesLockCount);
end;

function UnLockProcessMessages: Integer;
begin
  Result := ProcessMessagesLockCount;
  Dec(ProcessMessagesLockCount);
end;

procedure DoProcessMessages;
begin
  if ProcessMessagesLockCount < 1 then begin
    LockProcessMessages;
    try
      Application.ProcessMessages;
    finally
      UnLockProcessMessages;
    end;
  end;
end;

function xeProcessMessagesLockDepth: Integer;
begin
  Result := ProcessMessagesLockCount;
end;

end.
