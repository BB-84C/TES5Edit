{ First-party console tests. No GUI host, plugin load, save, or shipping verb. }
program ValueDetailsTests;

{$APPTYPE CONSOLE}
{$IFNDEF WB_STABLE_LEAF_TESTS}
  {$MESSAGE FATAL 'Build with the ValueDetailsTests.dproj test-only define'}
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
  xeUcrtDoubleTests in 'xeUcrtDoubleTests.pas',
  xeValueDetailsTests in 'xeValueDetailsTests.pas';

procedure LogTestExceptionLocation(Address: Pointer);
var
  Memory: TMemoryBasicInformation;
  ModuleName: array[0..MAX_PATH] of WideChar;
  Count: DWORD;
  Base, Fault: NativeUInt;
  Name: string;
begin
  // Standalone test diagnostics ONLY. Do not add addresses to production JSON.
  // No symbol engine/dependency: report the real allocation/module RVA, not a
  // guessed source line or an assumed executable base under ASLR.
  try
    Fault := NativeUInt(Address);
    Writeln(ErrOutput, 'TEST-LOCATION exceptionAddress=', IntToHex(Fault, SizeOf(Pointer) * 2));
    if Assigned(Address) and (VirtualQuery(Address, Memory, SizeOf(Memory)) <> 0) then begin
      Base := NativeUInt(Memory.AllocationBase);
      Count := GetModuleFileNameW(HMODULE(Memory.AllocationBase), @ModuleName[0], Length(ModuleName));
      if (Count > 0) and (Count < DWORD(Length(ModuleName))) and (Fault >= Base) then begin
        SetString(Name, PWideChar(@ModuleName[0]), Count);
        Writeln(ErrOutput, 'TEST-LOCATION module=', ExtractFileName(Name),
          ' moduleBase=', IntToHex(Base, SizeOf(Pointer) * 2),
          ' moduleOffset=', IntToHex(Fault - Base, SizeOf(Pointer) * 2));
      end else
        Writeln(ErrOutput, 'TEST-LOCATION module/RVA unavailable');
    end else
      Writeln(ErrOutput, 'TEST-LOCATION allocation unavailable');
    Flush(ErrOutput);
  except
    // Auxiliary logging must not replace the original failing test exception.
    on Info: Exception do begin
      Writeln(ErrOutput, 'TEST-LOCATION unavailable: ', Info.ClassName);
      Flush(ErrOutput);
    end;
  end;
end;

procedure ReportTestFailure(const Failure: Exception; Address: Pointer);
var
  CodeSuffix: string;
begin
  LogTestExceptionLocation(Address);
  CodeSuffix := '';
  if Failure is ExeAutomationError then CodeSuffix := ' code=' + ExeAutomationError(Failure).Code;
  Writeln(ErrOutput, 'FAIL case=', ValueDetailsCurrentCase, ' class=', Failure.ClassName,
    CodeSuffix, ' message=', Failure.Message);
  if Failure is ExeAutomationError then begin
    if Assigned(ExeAutomationError(Failure).Details) then
      Writeln(ErrOutput, 'DETAILS ', ExeAutomationError(Failure).Details.ToJSON);
  end;
  Flush(ErrOutput);
end;

var
  Failures: Integer;

begin
  wbReportMode := False;
  try
    Failures := RunValueDetailsTests(ReportTestFailure);
    if Failures = 0 then begin
      Writeln('PASS all standalone value-details assertions');
      ExitCode := 0;
    end else begin
      Writeln(ErrOutput, 'FAIL standalone groupsFailed=', Failures);
      ExitCode := 1;
    end;
    Flush(Output);
    Flush(ErrOutput);
  except
    on E: Exception do begin
      // Runner/logging failures also stay nonzero; never report an all-green
      // summary merely because execution could not finish aggregating groups.
      ReportTestFailure(E, ExceptAddr);
      ExitCode := 1;
    end;
  end;
end.
