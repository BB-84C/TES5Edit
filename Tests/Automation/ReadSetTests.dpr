{ First-party console experiment. No GUI host, plugin load/save or shipping verb.
  Executes accepted 3B regressions before the new owned-readset test groups. }
program ReadSetTests;

{$APPTYPE CONSOLE}
{$IFNDEF WB_READSET_TESTS}
  {$MESSAGE FATAL 'Build with the ReadSetTests.dproj test-only defines'}
{$ENDIF}
{$IFNDEF WB_STABLE_LEAF_TESTS}
  {$MESSAGE FATAL 'The accepted 3B regression groups must remain enabled'}
{$ENDIF}

uses
  SysUtils,
  Windows,
  wbInterface in '..\..\Core\wbInterface.pas',
  wbImplementation in '..\..\Core\wbImplementation.pas',
  xeAutomationTypes in '..\..\xEdit\xeAutomationTypes.pas',
  xeAutomationErrors in '..\..\xEdit\xeAutomationErrors.pas',
  xeAutomationValueDetails in '..\..\xEdit\xeAutomationValueDetails.pas',
  xeAutomationUcrtDouble in '..\..\xEdit\xeAutomationUcrtDouble.pas',
  xeAutomationReadSet in '..\..\xEdit\xeAutomationReadSet.pas',
  xeUcrtDoubleTests in 'xeUcrtDoubleTests.pas',
  xeValueDetailsTests in 'xeValueDetailsTests.pas',
  xeReadSetTests in 'xeReadSetTests.pas',
  xeReadSetColdTests in 'xeReadSetColdTests.pas';

var
  Phase: string;

procedure ReportFailure(const Failure: Exception; Address: Pointer);
var
  Memory: TMemoryBasicInformation;
  CaseName: string;
begin
  if Phase = '3B regression' then CaseName := ValueDetailsCurrentCase
  else if Phase = 'cold readset' then CaseName := ReadSetColdCurrentCase
  else CaseName := ReadSetCurrentCase;
  Writeln(ErrOutput, 'FAIL phase=', Phase, ' case=', CaseName,
    ' class=', Failure.ClassName, ' message=', Failure.Message);
  // Exact module-relative fault coordinates are standalone-test evidence only.
  // They never become fields on an automation result or public protocol.
  Writeln(ErrOutput, 'TEST-LOCATION exceptionAddress=',
    IntToHex(NativeUInt(Address), SizeOf(Pointer) * 2));
  if Assigned(Address) and (VirtualQuery(Address, Memory, SizeOf(Memory)) <> 0) then
    Writeln(ErrOutput, 'TEST-LOCATION allocationBase=',
      IntToHex(NativeUInt(Memory.AllocationBase), SizeOf(Pointer) * 2),
      ' allocationOffset=', IntToHex(NativeUInt(Address) - NativeUInt(Memory.AllocationBase), SizeOf(Pointer) * 2));
  Flush(ErrOutput);
end;

var
  Failures: Integer;
begin
  wbReportMode := False;
  try
    Phase := '3B regression';
    Failures := RunValueDetailsTests(ReportFailure);
    Phase := 'owned readset';
    Inc(Failures, RunReadSetTests(ReportFailure));
    Phase := 'cold readset';
    Inc(Failures, RunReadSetColdTests(ReportFailure));
    if Failures = 0 then begin
      Writeln('PASS all standalone 3B-regression and owned-readset assertions');
      ExitCode := 0;
    end else begin
      Writeln(ErrOutput, 'FAIL standalone groupsFailed=', Failures);
      ExitCode := 1;
    end;
  except
    on E: Exception do begin
      // A failed runner or native fault cannot turn an incomplete run green.
      ReportFailure(E, ExceptAddr);
      ExitCode := 1;
    end;
  end;
  Flush(Output); Flush(ErrOutput);
end.
