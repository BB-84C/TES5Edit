{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeValueDetailsTests;

interface

uses
  SysUtils;

type
  TxeTestFailureReporter = reference to procedure(const Failure: Exception; Address: Pointer);

function RunValueDetailsTests(const ReportFailure: TxeTestFailureReporter): Integer;
function ValueDetailsCurrentCase: string;

implementation

uses
  JsonDataObjects, wbInterface, wbImplementation,
  xeAutomationTypes, xeAutomationErrors, xeAutomationValueDetails, xeUcrtDoubleTests;

var
  CurrentCase: string;

function ValueDetailsCurrentCase: string;
begin
  Result := CurrentCase;
end;

procedure TraceCase(const Name: string);
begin
  CurrentCase := Name;
  Writeln('CASE ', Name);
  // Redirected stdout must contain the last entered case even on first failure.
  Flush(Output);
end;

type
  TUntrustedEncoding = class(TUTF8Encoding)
  public
    BoundCalls: Integer;
    function GetMaxCharCount(ByteCount: Integer): Integer; override;
  end;

function TUntrustedEncoding.GetMaxCharCount(ByteCount: Integer): Integer;
begin
  Inc(BoundCalls);
  Result := inherited;
end;

procedure Check(Condition: Boolean; const MessageText: string);
begin
  if not Condition then raise Exception.Create(MessageText);
end;

function LittleEndian(Bits: UInt64; Width: Integer): TBytes;
begin
  SetLength(Result, Width);
  for var I := 0 to Width - 1 do Result[I] := Byte(Bits shr (I * 8));
end;

procedure FloatCase(Bits: UInt64; Width: Integer; const Classification: string);
var
  Locator: TxeAutomationLocator;
  Kind: TwbStaticLeafKind;
  Details: TJsonObject;
  ExpectedHex: string;
begin
  Locator := Default(TxeAutomationLocator);
  if Width = 4 then Kind := slkFloat32 else Kind := slkFloat64;
  TraceCase('numeric/f' + IntToStr(Width * 8) + '/bits=' + IntToHex(Bits, Width * 2)
    + '/expected=' + Classification);
  if (Classification = 'nan') or (Classification = 'infinity') then
    Writeln('CONVERSION nonfinite integer-classification only; JSON null text')
  else if Width = 4 then
    Writeln('CONVERSION finite format9 -> parse Double -> cast Single -> compare bits')
  else
    Writeln('CONVERSION finite system UCRT %.17g -> local-C _strtod_l -> compare bits');
  Writeln('RTL ExtendedBytes=', SizeOf(Extended));
  {$IFDEF CPUX64}Writeln('RTL MXCSR=', IntToHex(GetMXCSR, 8));{$ENDIF}
  Flush(Output);
  Details := xeAutomationFloatPayloadDetails(LittleEndian(Bits, Width), Kind, Locator);
  try
    if Details.Values['roundTripText'].IsNull then
      Writeln('RESULT bits=', Details.S['bitsHex'], ' text=null')
    else
      Writeln('RESULT bits=', Details.S['bitsHex'], ' text=', Details.S['roundTripText']);
    Flush(Output);
    Check(Details.S['bitsHex'] = IntToHex(Bits, Width * 2), 'word bits');
    ExpectedHex := '';
    for var I := 0 to Width - 1 do ExpectedHex := ExpectedHex + IntToHex(Byte(Bits shr (I * 8)), 2);
    Check(Details.S['payloadHex'] = ExpectedHex, 'byte hex differs from word hex');
    Check(Details.S['classification'] = Classification, 'classification');
    Check(Details.I['signBit'] = Integer(Bits shr (Width * 8 - 1)), 'sign bit');
    Check(Details.I['payloadByteCount'] = Width, 'width');
    Check(not Details.B['originalFileBytesClaim'], 'current is not original');
    if (Classification = 'nan') or (Classification = 'infinity') then
      Check(Details.Values['roundTripText'].IsNull, 'nonfinite text must be JSON null')
    else begin
      Check(Details.Types['roundTripText'] = jdtString, 'finite text must not be JSON number');
      if Classification = 'zero' then begin
        if Bits shr (Width * 8 - 1) = 0 then
          Check(Details.S['roundTripText'] = '0', 'positive zero')
        else
          Check(Details.S['roundTripText'] = '-0', 'negative zero');
      end;
    end;
    Check(Pos('NaN', Details.ToJSON) = 0, 'no raw NaN');
  finally
    Details.Free;
  end;
end;

procedure TestFloats;
var
  Locator: TxeAutomationLocator;
  Details: TJsonObject;
  Snapshot: TwbLeafPayloadSnapshot;
  Value: TwbStaticLeafValue;
  Reason: string;
begin
  FloatCase($3F800001, 4, 'normal');
  FloatCase($BF800000, 4, 'normal');
  FloatCase($7F7FFFFF, 4, 'normal');
  FloatCase($FF7FFFFF, 4, 'normal');
  FloatCase(1, 4, 'subnormal');
  FloatCase($007FFFFF, 4, 'subnormal');
  FloatCase(0, 4, 'zero');
  FloatCase($80000000, 4, 'zero');
  FloatCase($7F800000, 4, 'infinity');
  FloatCase($FF800000, 4, 'infinity');
  FloatCase($7FC12345, 4, 'nan');
  FloatCase($7F812345, 4, 'nan'); // signaling payload: must never enter FP
  FloatCase($3FF0000000000001, 8, 'normal'); // fails a 15-digit-only path
  FloatCase($BFF0000000000000, 8, 'normal');
  FloatCase($7FEFFFFFFFFFFFFF, 8, 'normal');
  FloatCase(UInt64($FFEFFFFFFFFFFFFF), 8, 'normal');
  FloatCase($0010000000000000, 8, 'normal');
  FloatCase(UInt64($8010000000000000), 8, 'normal');
  FloatCase($0010000000000001, 8, 'normal');
  FloatCase(UInt64($8010000000000001), 8, 'normal');
  FloatCase(1, 8, 'subnormal');
  FloatCase(UInt64($8000000000000001), 8, 'subnormal');
  FloatCase($000FFFFFFFFFFFFF, 8, 'subnormal');
  FloatCase(UInt64($800FFFFFFFFFFFFF), 8, 'subnormal');
  FloatCase(0, 8, 'zero');
  FloatCase(UInt64($8000000000000000), 8, 'zero');
  FloatCase($7FF0000000000000, 8, 'infinity');
  FloatCase(UInt64($FFF0000000000000), 8, 'infinity');
  FloatCase($7FF8123456789ABC, 8, 'nan');
  FloatCase($7FF0123456789ABC, 8, 'nan');
  TraceCase('numeric/angle-static-kind/bits=4096CBE4');
  Snapshot.Payload := LittleEndian($4096CBE4, 4);
  Snapshot.ValueDef := wbFloatAngle('StoredAngle');
  SetLength(Snapshot.Declarations, 1);
  Snapshot.Declarations[0] := Snapshot.ValueDef;
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 262144, Value, Reason), 'angle normalizer is not a rejection');
  Check(Value.Kind = slkFloat32, 'angle retains stored f32 kind');
  Locator := Default(TxeAutomationLocator);
  TraceCase('numeric/f32/wrong-width=3/expect-invalid-payload');
  try
    Details := xeAutomationFloatPayloadDetails(TBytes.Create(0, 0, 0), slkFloat32, Locator);
    Details.Free;
    raise Exception.Create('wrong float width accepted');
  except
    on E: ExeAutomationError do Check(E.Code = 'value_details_invalid_payload', 'width code');
  end;
end;

function StringSnapshot(const Bytes: TBytes; Encoding: TEncoding;
  Translatable: Boolean = False; Size: Integer = 0): TwbLeafPayloadSnapshot;
var
  Def: IwbStringDef;
begin
  Def := wbString('Text', Size);
  if Assigned(Encoding) then Def.OverrideEncoding(Encoding);
  if Translatable then Def.IncludeFlag(dfTranslatable);
  Result.Payload := Bytes;
  Result.ValueDef := Def;
  SetLength(Result.Declarations, 1);
  Result.Declarations[0] := Def;
end;

procedure TestStrings;
var
  Snapshot: TwbLeafPayloadSnapshot;
  Value: TwbStaticLeafValue;
  Reason: string;
  Custom: TUntrustedEncoding;
  AfterLoadCalls: Integer;
  StructDef: IwbStructDef;
begin
  TraceCase('inline/ascii-whitespace');
  Snapshot := StringSnapshot(TBytes.Create(32, 65, 32, 0, 0), TEncoding.ASCII);
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'ASCII decode: ' + Reason);
  Check((Value.DecodedText = ' A ') and (Value.DecodedUtf8ByteCount = 3), 'no Trim or trailing NUL');
  TraceCase('inline/empty');
  Snapshot := StringSnapshot(TBytes.Create(0), TEncoding.ASCII);
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'empty inline string');
  Check(Value.DecodedText = '', 'empty content');
  TraceCase('inline/native-utf8-autodetect');
  Snapshot := StringSnapshot(TBytes.Create($E5, $89, $91, 0), nil, True);
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'native UTF8 autodetect');
  Check((Value.DecodedText = #$5251) and (Value.DecodedUtf8ByteCount = 3), 'UTF8 text/count');
  TraceCase('inline/native-utf8-bom');
  Snapshot := StringSnapshot(TBytes.Create($EF, $BB, $BF, 65, 0), nil, True);
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'native BOM');
  Check(Value.DecodedText = 'A', 'native BOM stripping');
  // Test-only explicit codepage pin verifies native override precedence.
  TraceCase('inline/explicit-codepage-override');
  Snapshot := StringSnapshot(TBytes.Create($E5, $89, $91, 0), wbMBCSEncoding(1252), True);
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'native explicit override');
  Check(Value.DecodedText <> #$5251, 'per-def override suppresses autodetect');
  TraceCase('inline/malformed-explicit-utf8');
  Snapshot := StringSnapshot(TBytes.Create($C0, $AF, 0), TEncoding.UTF8);
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'malformed explicit UTF8');
  Check((Reason = 'native_decode_failed') and (Value.Kind = slkUnsupported), 'typed decode failure');
  TraceCase('inline/unterminated');
  Snapshot := StringSnapshot(TBytes.Create(65), TEncoding.ASCII);
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'unterminated');
  Check(Reason = 'unterminated_string', 'unterminated reason');
  TraceCase('inline/trailing-garbage');
  Snapshot := StringSnapshot(TBytes.Create(65, 0, 66, 0), TEncoding.ASCII);
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'trailing garbage');
  Check(Reason = 'string_trailing_garbage', 'garbage reason');
  TraceCase('inline/fixed-size-unsupported');
  Snapshot := StringSnapshot(TBytes.Create(65, 0), TEncoding.ASCII, False, 2);
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'fixed string');
  Check(Reason = 'unsupported_string_definition', 'fixed string reason');
  TraceCase('inline/forward-unsupported');
  Snapshot.ValueDef := wbString(True, 'Forward');
  Snapshot.Declarations[0] := Snapshot.ValueDef;
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'forward string rejected');
  Check(Reason = 'unsupported_string_definition', 'forward string reason');
  TraceCase('inline/localized-id-unsupported');
  Snapshot.ValueDef := wbLString('Localized');
  Snapshot.Declarations[0] := Snapshot.ValueDef;
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'localized ID is not inline text');
  Check(Reason = 'unsupported_declaration', 'localized reason');
  TraceCase('inline/preflight-budget');
  Snapshot := StringSnapshot(TBytes.Create(65, 66, 0), TEncoding.ASCII);
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 1, Value, Reason), 'preflight budget');
  Check(Pos('decoded_preflight_budget:', Reason) = 1, 'preflight reason');
  Check((Value.DecodedText = '') and (Value.DecodedUtf8ByteCount = 0), 'failed output cleared');
  // Long text is a real native decoder call; no old 160-character summary path.
  TraceCase('inline/long-native-text-1000');
  Snapshot := StringSnapshot(TEncoding.ASCII.GetBytes(StringOfChar('x', 1000) + #0), TEncoding.ASCII);
  Check(wbTryDecodeStaticLeafPayload(nil, Snapshot, 262144, Value, Reason), 'long native text');
  Check(Length(Value.DecodedText) = 1000, 'not truncated');
  TraceCase('inline/afterload-callback-rejected');
  AfterLoadCalls := 0;
  Snapshot.ValueDef := Snapshot.ValueDef.SetAfterLoad(
    procedure(const Element: IwbElement)
    begin
      Inc(AfterLoadCalls);
    end) as IwbValueDef;
  Snapshot.Declarations[0] := Snapshot.ValueDef;
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 262144, Value, Reason), 'callback rejected');
  Check((Reason = 'declaration_callback') and (AfterLoadCalls = 0), 'callback not invoked');
  TraceCase('inline/struct-size-callback-rejected');
  Snapshot := StringSnapshot(TBytes.Create(65, 0), TEncoding.ASCII);
  StructDef := wbStruct('Parent', [Snapshot.ValueDef]).SetSizeCallback(
    function(aBasePtr, aEndPtr: Pointer; const aElement: IwbElement): Cardinal
    begin
      Inc(AfterLoadCalls);
      Result := 2;
    end);
  SetLength(Snapshot.Declarations, 2);
  Snapshot.Declarations[1] := StructDef;
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'struct callback rejected');
  Check((Reason = 'struct_size_callback') and (AfterLoadCalls = 0), 'size callback not invoked');
  TraceCase('inline/half-unsupported');
  Snapshot.Payload := TBytes.Create(0, 0);
  Snapshot.ValueDef := wbHalf('Half');
  SetLength(Snapshot.Declarations, 1);
  Snapshot.Declarations[0] := Snapshot.ValueDef;
  Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'half rejected');
  Check(Reason = 'unsupported_float_kind', 'half reason');
  TraceCase('inline/custom-encoding-before-virtual-bound');
  Custom := TUntrustedEncoding.Create;
  try
    Snapshot := StringSnapshot(TBytes.Create(65, 0), Custom);
    Check(not wbTryDecodeStaticLeafPayload(nil, Snapshot, 100, Value, Reason), 'custom encoding rejected');
    Check((Reason = 'unsupported_encoding') and (Custom.BoundCalls = 0), 'no unknown virtual bound');
  finally
    Snapshot := Default(TwbLeafPayloadSnapshot);
    Custom.Free;
  end;
end;

procedure TestPipelineGuards;
var
  Locator: TxeAutomationLocator;
  CopyCalls, DecodeCalls: Integer;
  CopyPayload: TxeLeafCopy;
  DecodePayload: TxeLeafDecode;
  Details: TJsonObject;
  Failure, IterationReason: string;
begin
  Locator.FileName := 'fixture.esm';
  Locator.FormID := '00000001';
  Locator.Path := 'DATA\X';
  CopyCalls := 0;
  DecodeCalls := 0;
  DecodePayload := function(const E: IwbElement; const S: TwbLeafPayloadSnapshot;
    MaxBytes: Integer; out V: TwbStaticLeafValue; out R: string): Boolean
    begin
      Inc(DecodeCalls);
      V := Default(TwbStaticLeafValue);
      R := '';
      Result := True;
    end;
  for IterationReason in TArray<string>.Create('dynamic_declaration', 'unstable_storage', 'payload_budget:65537') do begin
    Failure := IterationReason;
    TraceCase('pipeline/copy-rejection/' + Failure);
    CopyPayload := function(const E: IwbElement; MaxBytes: Integer;
      out S: TwbLeafPayloadSnapshot; out R: string): Boolean
      begin
        Inc(CopyCalls);
        Check(MaxBytes = 65536, 'production copy budget');
        S := Default(TwbLeafPayloadSnapshot);
        R := Failure;
        Result := False;
      end;
    try
      Details := xeAutomationReadValueDetails(nil, Locator, CopyPayload, DecodePayload);
      Details.Free;
      raise Exception.Create('rejected copy accepted');
    except
      on E: ExeAutomationError do begin
        Check(E.Details.S['feature'] = 'elements.get.valueDetails', 'feature error');
        Check(E.Details.O['locator'].S['path'] = Locator.Path, 'original locator');
        if Failure = 'payload_budget:65537' then begin
          Check(E.Code = 'value_details_budget_exceeded', 'budget error code');
          Check((E.Details.L['limitBytes'] = 65536) and (E.Details.L['observedBytes'] = 65537), 'budget numbers');
        end else Check(E.Code = 'value_details_unsupported', 'unsupported code');
      end;
    end;
    Check(DecodeCalls = 0, 'rejected copy must not decode');
  end;
  Check(CopyCalls = 3, 'one copy per request');
  TraceCase('pipeline/real-native-inline-decoder');
  CopyPayload := function(const E: IwbElement; MaxBytes: Integer;
    out S: TwbLeafPayloadSnapshot; out R: string): Boolean
    begin
      S := StringSnapshot(TBytes.Create(32, 65, 32, 0), TEncoding.ASCII);
      R := '';
      Result := True;
    end;
  DecodePayload := function(const E: IwbElement; const S: TwbLeafPayloadSnapshot;
    MaxBytes: Integer; out V: TwbStaticLeafValue; out R: string): Boolean
    begin
      Check(MaxBytes = 262144, 'production decode budget');
      Result := wbTryDecodeStaticLeafPayload(E, S, MaxBytes, V, R);
    end;
  Details := xeAutomationReadValueDetails(nil, Locator, CopyPayload, DecodePayload);
  try
    Check(Details.S['valueType'] = 'inline-string', 'inline value type');
    Check(Details.S['payloadHex'] = '20412000', 'raw inline bytes');
    Check(Details.O['string'].S['decodedText'] = ' A ', 'published untrimmed text');
    Check(Details.O['string'].S['decodedTextAuthority'] = 'xedit-native-inline-decoder', 'decode authority');
    Check(Details.O['string'].I['decodedUtf8ByteCount'] = 3, 'published UTF8 count');
  finally
    Details.Free;
  end;
  for IterationReason in TArray<string>.Create('native_decode_failed', 'unterminated_string', 'decoded_preflight_budget:262145') do begin
    Failure := IterationReason;
    TraceCase('pipeline/decode-rejection/' + Failure);
    DecodePayload := function(const E: IwbElement; const S: TwbLeafPayloadSnapshot;
      MaxBytes: Integer; out V: TwbStaticLeafValue; out R: string): Boolean
      begin
        V := Default(TwbStaticLeafValue);
        R := Failure;
        Result := False;
      end;
    try
      Details := xeAutomationReadValueDetails(nil, Locator, CopyPayload, DecodePayload);
      Details.Free;
      raise Exception.Create('decode failure accepted');
    except
      on E: ExeAutomationError do begin
        if Failure = 'native_decode_failed' then
          Check(E.Code = 'value_details_decode_failed', 'decode error code')
        else if Failure = 'unterminated_string' then
          Check(E.Code = 'value_details_invalid_payload', 'invalid string code')
        else begin
          Check(E.Code = 'value_details_budget_exceeded', 'decode budget code');
          Check((E.Details.L['limitBytes'] = 262144) and
            (E.Details.L['observedBytes'] = 262145), 'decode bound metadata');
        end;
      end;
    end;
  end;
  TraceCase('pipeline/escaped-result-budget');
  Details := TJsonObject.Create;
  try
    Details.S['text'] := StringOfChar(#1, 400000);
    Check(Length(Details.S['text']) < xeValueDetailsMaxResultBytes, 'raw text fits');
    try
      xeAutomationCheckValueDetailsResult(Details, Locator);
      raise Exception.Create('JSON escaping must count against result budget');
    except
      on E: ExeAutomationError do begin
        Check(E.Code = 'value_details_budget_exceeded', 'result budget code');
        Check(E.Details.S['reason'] = 'result_budget', 'result budget reason');
      end;
    end;
  finally
    Details.Free;
  end;
end;

function RunValueDetailsTests(const ReportFailure: TxeTestFailureReporter): Integer;
var
  Failures, Passed, NotRun: Integer;
  UnsafeFailure: Boolean;

  procedure RunGroup(const Name: string; const Action: TProc);
  var
    FaultAddress: Pointer;
  begin
    if UnsafeFailure then begin
      Inc(NotRun);
      Writeln('NOT-RUN group=', Name, ' reason=unsafe-prior-failure');
      Flush(Output);
      Exit;
    end;
    TraceCase('group/' + Name);
    try
      Action();
      Writeln('PASS group=', Name);
      Flush(Output);
      Inc(Passed);
    except
      on E: Exception do begin
        FaultAddress := ExceptAddr;
        Inc(Failures); // record before logging; no failure can become a PASS
        Writeln(ErrOutput, 'GROUP-FAIL group=', Name);
        Flush(ErrOutput);
        ReportFailure(E, FaultAddress); // synchronous: E/case/RVA remain valid
        // Ordinary assertions/range/math/typed failures abort this group only.
        // A corrupt heap/stack or exhausted memory is not honest group isolation.
        UnsafeFailure := (E is EAccessViolation) or (E is EInvalidPointer)
          or (E is EStackOverflow) or (E is EOutOfMemory);
        if UnsafeFailure then begin
          Writeln(ErrOutput, 'ABORT remaining groups: unsafe exception ', E.ClassName);
          Flush(ErrOutput);
        end;
      end;
    end;
  end;
begin
  Failures := 0;
  Passed := 0;
  NotRun := 0;
  UnsafeFailure := False;
  // Local fixtures and their existing finally blocks separate these groups.
  // Keep UCRT last: its deliberate FP/export-hook experiments need not be a
  // precondition for exercising the original numeric/decoder/pipeline/Core sets.
  RunGroup('numeric-production-helper', TestFloats);
  RunGroup('native-static-decoder', TestStrings);
  RunGroup('pipeline-guard-doubles', TestPipelineGuards);
  RunGroup('native-core-guards', wbRunStableLeafCoreTests);
  RunGroup('system-ucrt-f64-backend',
    procedure
    begin
      RunUcrtDoubleTests(TraceCase);
    end);
  Writeln('SUMMARY groupsPassed=', Passed, ' groupsFailed=', Failures, ' groupsNotRun=', NotRun);
  Flush(Output);
  Result := Failures;
end;

end.
