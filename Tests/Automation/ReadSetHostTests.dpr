{ Standalone first-party VCL tests. No TfrmMain, game, config, plugin or pipe. }
program ReadSetHostTests;

{$APPTYPE CONSOLE}

uses
  SysUtils,
  Forms,
  xeReadSetHostTests in 'xeReadSetHostTests.pas';

begin
  Application.Initialize;
  Application.ShowMainForm := False;
  try
    RunReadSetHostTests;
    Writeln('PASS all readset host groups');
    ExitCode := 0;
  except
    on E: Exception do begin
      Writeln(ErrOutput, 'FAIL ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
  Flush(Output);
  Flush(ErrOutput);
end.
