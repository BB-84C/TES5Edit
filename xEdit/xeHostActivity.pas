{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeHostActivity;

interface

function xeTryEnterServePoll: Boolean;
procedure xeLeaveServePoll;
function xeServePollDepth: Integer;
procedure xeEnterExecutingJob;
procedure xeLeaveExecutingJob;
function xeExecutingJobDepth: Integer;
procedure xeEnterWaitLifetime;
procedure xeLeaveWaitLifetime;
function xeWaitLifetimeCount: Integer;

implementation

uses Windows;

threadvar
  PollDepth, JobDepth: Integer;
var
  WaitCount: Integer;

function xeTryEnterServePoll: Boolean;
begin
  Result := PollDepth = 0;
  if Result then
    Inc(PollDepth);
end;

procedure xeLeaveServePoll;
begin
  Assert(PollDepth = 1);
  Dec(PollDepth);
end;

function xeServePollDepth: Integer;
begin
  Result := PollDepth;
end;

procedure xeEnterExecutingJob;
begin
  Inc(JobDepth);
end;

procedure xeLeaveExecutingJob;
begin
  Assert(JobDepth > 0);
  Dec(JobDepth);
end;

function xeExecutingJobDepth: Integer;
begin
  Result := JobDepth;
end;

procedure xeEnterWaitLifetime;
begin
  InterlockedIncrement(WaitCount);
end;

procedure xeLeaveWaitLifetime;
begin
  Assert(xeWaitLifetimeCount > 0);
  InterlockedDecrement(WaitCount);
end;

function xeWaitLifetimeCount: Integer;
begin
  Result := InterlockedCompareExchange(WaitCount, 0, 0);
end;

end.
