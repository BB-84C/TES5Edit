program ReadSetRejectionContextTests;

{$APPTYPE CONSOLE}
{$IFNDEF WB_READSET_REJECTION_CONTEXT_TESTS}
  {$MESSAGE FATAL 'Use ReadSetRejectionContextTests.dproj; not a shipping entrypoint'}
{$ENDIF}

uses
  SysUtils,
  wbInterface in '..\..\Core\wbInterface.pas',
  wbImplementation in '..\..\Core\wbImplementation.pas',
  xeReadSetRejectionContextTests in 'xeReadSetRejectionContextTests.pas';

procedure ReportFailure(const Failure: Exception; Address: Pointer);
begin
  Writeln(ErrOutput, 'FAIL rejection-context class=', Failure.ClassName,
    ' message=', Failure.Message);
  Flush(ErrOutput);
end;

begin
  try
    wbReportMode := False;
    if RunReadSetRejectionContextTests(
      procedure(Failure: Exception; Address: Pointer)
      begin
        ReportFailure(Failure, Address);
      end) = 0 then begin
      Writeln('PASS isolated rejection-context assertions'); ExitCode := 0;
    end else ExitCode := 1;
  except
    on E: Exception do begin ReportFailure(E, ExceptAddr); ExitCode := 1; end;
  end;
  Flush(Output); Flush(ErrOutput);
end.
