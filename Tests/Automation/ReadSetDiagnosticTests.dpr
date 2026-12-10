program ReadSetDiagnosticTests;

{$APPTYPE CONSOLE}
{$IFNDEF WB_READSET_DIAGNOSTIC_TESTS}
  {$MESSAGE FATAL 'Use ReadSetDiagnosticTests.dproj; not a shipping entrypoint'}
{$ENDIF}

uses
  SysUtils,
  xeAutomationReadSetDiagnostics in '..\..\xEdit\xeAutomationReadSetDiagnostics.pas',
  xeReadSetDiagnosticTests in 'xeReadSetDiagnosticTests.pas';

procedure ReportFailure(const Failure: Exception; Address: Pointer);
begin
  Writeln(ErrOutput, 'FAIL pure diagnostics class=', Failure.ClassName,
    ' message=', Failure.Message);
  Flush(ErrOutput);
end;

begin
  try
    if RunReadSetDiagnosticTests(
      procedure(Failure: Exception; Address: Pointer)
      begin
        ReportFailure(Failure, Address);
      end) = 0 then begin
      Writeln('PASS isolated pure diagnostic assertions');
      ExitCode := 0;
    end else ExitCode := 1;
  except
    on E: Exception do begin ReportFailure(E, ExceptAddr); ExitCode := 1; end;
  end;
  Flush(Output);
  Flush(ErrOutput);
end.
