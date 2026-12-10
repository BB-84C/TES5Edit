{ Isolated memory-only command integration. No MainForm, plugin load, process,
  pipe, application initialization or old accepted test source modification. }
program ReadSetMeasurementTests;
{$APPTYPE CONSOLE}
{$C+}
{$R+}
{$IFNDEF WB_READSET_HOST_TESTS}
  {$MESSAGE FATAL 'Use ReadSetMeasurementTests.dproj: native memory fixtures required'}
{$ENDIF}
uses
  SysUtils,
  xeAutomationCommandsSystem in 'MeasurementRegistryDoubles\xeAutomationCommandsSystem.pas',
  xeAutomationConflictSnapshot in 'MeasurementRegistryDoubles\xeAutomationConflictSnapshot.pas',
  wbInterface in '..\..\Core\wbInterface.pas',
  wbImplementation in '..\..\Core\wbImplementation.pas',
  xeAutomationReadSet in '..\..\xEdit\xeAutomationReadSet.pas',
  xeAutomationReadSetEncoding in '..\..\xEdit\xeAutomationReadSetEncoding.pas',
  xeAutomationReadSetMeasurement in '..\..\xEdit\xeAutomationReadSetMeasurement.pas',
  xeAutomationCommandsRecords in '..\..\xEdit\xeAutomationCommandsRecords.pas',
  xeAutomationHostCli in '..\..\xEdit\xeAutomationHostCli.pas',
  xeReadSetMeasurementTests in 'xeReadSetMeasurementTests.pas';
begin
  try
    wbGameMode := gmSF1;
    wbReportMode := False;
    wbComplexFileFileID := False;
    wbDataPath := ''; // wbLoadModules then builds ONLY an empty in-memory index
    RunReadSetMeasurementTests;
    Writeln('PASS measurement production parser/handler/collector/encoder/envelope assertions');
    ExitCode := 0;
  except
    on E: Exception do begin
      Writeln(ErrOutput, 'FAIL measurement case=', ReadSetMeasurementCurrentCase,
        ' class=', E.ClassName, ' message=', E.Message);
      ExitCode := 1;
    end;
  end;
  Flush(Output); Flush(ErrOutput);
end.
