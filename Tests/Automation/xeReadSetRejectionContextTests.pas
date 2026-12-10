{ Isolated SOURCE-only suite. Core factories are compile-time test seams;
  this unit does not load plugins, instantiate MainForm or change host policy. }
unit xeReadSetRejectionContextTests;

interface

uses SysUtils;

function RunReadSetRejectionContextTests(const Report: TProc<Exception, Pointer>): Integer;

implementation

uses wbInterface, wbImplementation;

{$IFNDEF WB_READSET_REJECTION_CONTEXT_TESTS}
  {$MESSAGE FATAL 'Use the isolated ReadSetRejectionContextTests project'}
{$ENDIF}

function RunReadSetRejectionContextTests(const Report: TProc<Exception, Pointer>): Integer;
begin
  Result := wbRunReadRejectionQualifierTests(Report);
  Inc(Result, wbRunReadRejectionNativeTests(Report));
end;

end.
