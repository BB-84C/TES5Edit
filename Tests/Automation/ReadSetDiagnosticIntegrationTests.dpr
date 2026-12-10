program ReadSetDiagnosticIntegrationTests;
{$APPTYPE CONSOLE}
{$R+}
{$C+}
{$IFNDEF WB_READSET_DIAGNOSTIC_INTEGRATION_TESTS}
  {$MESSAGE FATAL 'Use ReadSetDiagnosticIntegrationTests.dproj'}
{$ENDIF}
uses
  SysUtils,
  { Explicit read-only reuse of existing unused-registry link doubles. Neither
    full system.capabilities nor conflict commands are validated by this suite. }
  xeAutomationCommandsSystem in 'MeasurementRegistryDoubles\xeAutomationCommandsSystem.pas',
  xeAutomationConflictSnapshot in 'MeasurementRegistryDoubles\xeAutomationConflictSnapshot.pas',
  wbInterface in '..\..\Core\wbInterface.pas',
  wbImplementation in '..\..\Core\wbImplementation.pas',
  xeAutomationReadSet in '..\..\xEdit\xeAutomationReadSet.pas',
  xeAutomationReadSetDiagnostics in '..\..\xEdit\xeAutomationReadSetDiagnostics.pas',
  xeAutomationReadSetEncoding in '..\..\xEdit\xeAutomationReadSetEncoding.pas',
  xeAutomationReadSetMeasurement in '..\..\xEdit\xeAutomationReadSetMeasurement.pas',
  xeAutomationCommandsRecords in '..\..\xEdit\xeAutomationCommandsRecords.pas',
  xeAutomationHostCli in '..\..\xEdit\xeAutomationHostCli.pas',
  xeReadSetDiagnosticIntegrationTests in 'xeReadSetDiagnosticIntegrationTests.pas';

procedure ReportFailure(const Failure: Exception; Address: Pointer);
begin
  Writeln(ErrOutput, 'FAIL diagnostic integration class=', Failure.ClassName,
    ' message=', Failure.Message);
  Flush(ErrOutput);
end;

begin
  try
    wbGameMode := gmSF1; wbReportMode := False; wbComplexFileFileID := False;
    wbDataPath := ''; // Existing empty in-memory wbLoadModules setup only.
    if RunReadSetDiagnosticIntegrationTests(
      procedure(Failure: Exception; Address: Pointer)
      begin
        ReportFailure(Failure, Address);
      end) = 0 then begin
      Writeln('PASS isolated diagnostic integration assertions'); ExitCode := 0;
    end else ExitCode := 1;
  except
    on E: Exception do begin ReportFailure(E, ExceptAddr); ExitCode := 1; end;
  end;
  Flush(Output); Flush(ErrOutput);
end.
