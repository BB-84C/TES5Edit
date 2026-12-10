{ Owned standalone production-definition counterexamples. This process registers
  DefineSF1 once; it is NOT the empty-registry ReadSetTests regression process.
  No plugin discovery/load/save, resources-loaded event, GUI or host lifecycle. }
program ReadSetSF1Tests;

{$APPTYPE CONSOLE}
{$IFNDEF WB_READSET_SF1_TESTS}
  {$MESSAGE FATAL 'Build only with ReadSetSF1Tests.dproj test defines'}
{$ENDIF}
{$IFNDEF WB_READSET_HOST_TESTS}
  {$MESSAGE FATAL 'Production-profile cases reuse the native cold fixture helpers'}
{$ENDIF}

uses
  SysUtils,
  wbInterface in '..\..\Core\wbInterface.pas',
  wbImplementation in '..\..\Core\wbImplementation.pas',
  wbDefinitionsSF1 in '..\..\Core\wbDefinitionsSF1.pas';

procedure ReportFailure(const Failure: Exception; Address: Pointer);
begin
  Writeln(ErrOutput, 'FAIL sf1-production case=', wbReadSetSF1CurrentCase,
    ' class=', Failure.ClassName, ' message=', Failure.Message,
    ' exceptionAddress=', IntToHex(NativeUInt(Address), SizeOf(Pointer) * 2));
  Flush(ErrOutput);
end;

var
  Failures: Integer;
  Sidecar: string;
begin
  try
    wbGameMode := gmSF1;
    wbReportMode := False;
    wbComplexFileFileID := False;
    wbAppName := 'ReadSetSF1Tests';
    // DefineSF1 optionally reads this executable-adjacent theme list. Refuse
    // BEFORE registration if present; never rename/delete an existing sidecar.
    // The supervisor must stage this executable alone in an owned empty folder.
    Sidecar := ExtractFilePath(ParamStr(0)) + wbAppName + 'TerminalArtThemes.txt';
    if FileExists(Sidecar) then
      raise Exception.Create('Unqualified SF1 registration: external terminal-theme sidecar exists');
    if Length(wbRecordDefs) <> 0 then
      raise Exception.Create('Production-definition test requires a fresh owned process');
    DefineSF1;
    wbInitRecords;
    Writeln('SF1 production definitions registered=', Length(wbRecordDefs),
      ' mainHeaderBytes=', wbSizeOfMainRecordStruct);
    // Do NOT invoke wbResourcesLoaded: registration installs a handler, but
    // loading game assets is outside this memory-only experiment.
    Failures := wbRunReadSetSF1CoreTests(
      procedure(Failure: Exception; Address: Pointer)
      begin
        ReportFailure(Failure, Address);
      end);
    if Failures = 0 then begin
      Writeln('PASS standalone registered SF1 read-materialization assertions');
      ExitCode := 0;
    end else begin
      Writeln(ErrOutput, 'FAIL sf1-production groupsFailed=', Failures);
      ExitCode := 1;
    end;
  except
    on E: Exception do begin ReportFailure(E, ExceptAddr); ExitCode := 1; end;
  end;
  Flush(Output); Flush(ErrOutput);
end.
