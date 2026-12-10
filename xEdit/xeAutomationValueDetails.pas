{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeAutomationValueDetails;

interface

uses
  SysUtils, JsonDataObjects, wbInterface, xeAutomationTypes;

const
  xeValueDetailsMaxPayloadBytes = 64 * 1024;
  xeValueDetailsMaxDecodedUtf8Bytes = 256 * 1024;
  xeValueDetailsMaxResultBytes = 2 * 1024 * 1024;

type
  // Injection seam for counter tests. The normal overload below binds only the
  // two native Core exports; no client argument can replace these operations.
  TxeLeafCopy = reference to function(const Element: IwbElement; MaxBytes: Integer;
    out Snapshot: TwbLeafPayloadSnapshot; out Reason: string): Boolean;
  TxeLeafDecode = reference to function(const Element: IwbElement;
    const Snapshot: TwbLeafPayloadSnapshot; MaxBytes: Integer;
    out Value: TwbStaticLeafValue; out Reason: string): Boolean;

function xeAutomationFloatPayloadDetails(const Payload: TBytes;
  Kind: TwbStaticLeafKind; const Locator: TxeAutomationLocator): TJsonObject;
function xeAutomationReadValueDetails(const Element: IwbElement;
  const Locator: TxeAutomationLocator): TJsonObject; overload;
function xeAutomationReadValueDetails(const Element: IwbElement;
  const Locator: TxeAutomationLocator; const CopyPayload: TxeLeafCopy;
  const DecodePayload: TxeLeafDecode): TJsonObject; overload;
procedure xeAutomationCheckValueDetailsResult(const Response: TJsonObject;
  const Locator: TxeAutomationLocator);
procedure xeAutomationWriteValueDetailsCapabilities(const Target: TJsonObject);

implementation

uses
  Variants, wbImplementation, xeAutomationErrors, xeAutomationUcrtDouble;

procedure RaiseDetailsError(const Code, Reason: string;
  const Locator: TxeAutomationLocator; LimitBytes: Int64 = -1;
  ObservedBytes: Int64 = -1; const NumericContext: TJsonObject = nil);
var
  Details: TJsonObject;
begin
  Details := TJsonObject.Create;
  try
    Details.S['feature'] := 'elements.get.valueDetails';
    Details.S['reason'] := Reason;
    Details.O['locator'].S['file'] := Locator.FileName;
    Details.O['locator'].S['formId'] := Locator.FormID;
    Details.O['locator'].S['path'] := Locator.Path;
    if LimitBytes >= 0 then Details.L['limitBytes'] := LimitBytes;
    if ObservedBytes >= 0 then Details.L['observedBytes'] := ObservedBytes;
    if Assigned(NumericContext) then Details.O['numeric'].Assign(NumericContext);
    raise xeAutomationNewError(Code, 'Exact leaf payload is unavailable: ' + Reason, Details);
  finally
    Details.Free;
  end;
end;

procedure RaiseCoreFailure(const Failure: string; const Locator: TxeAutomationLocator);
var
  Reason: string;
  Separator: Integer;
  Observed, Limit: Int64;
begin
  Reason := Failure;
  Separator := Pos(':', Reason);
  Observed := -1;
  if Separator > 0 then begin
    if not TryStrToInt64(Copy(Reason, Separator + 1, MaxInt), Observed) then
      Observed := -1;
    Reason := Copy(Reason, 1, Separator - 1);
  end;
  if (Reason = 'payload_budget') or (Reason = 'decoded_preflight_budget')
    or (Reason = 'decoded_budget') then begin
    Limit := xeValueDetailsMaxDecodedUtf8Bytes;
    if Reason = 'payload_budget' then Limit := xeValueDetailsMaxPayloadBytes;
    RaiseDetailsError('value_details_budget_exceeded', Reason, Locator, Limit, Observed);
  end;
  if (Reason = 'invalid_span') or (Reason = 'float_width')
    or (Reason = 'invalid_subrecord_backing') or (Reason = 'outside_subrecord_payload')
    or (Reason = 'unterminated_string') or (Reason = 'string_trailing_garbage') then
    RaiseDetailsError('value_details_invalid_payload', Reason, Locator);
  if Reason = 'native_decode_failed' then
    RaiseDetailsError('value_details_decode_failed', Reason, Locator);
  RaiseDetailsError('value_details_unsupported', Reason, Locator);
end;

function PayloadHex(const Payload: TBytes): string;
const
  Digits: array[0..15] of Char = '0123456789ABCDEF';
var
  I: Integer;
begin
  SetLength(Result, Length(Payload) * 2);
  for I := 0 to High(Payload) do begin
    Result[2 * I + 1] := Digits[Payload[I] shr 4];
    Result[2 * I + 2] := Digits[Payload[I] and $F];
  end;
end;

function NewPayloadDetails(const Payload: TBytes; const ValueType: string): TJsonObject;
begin
  Result := TJsonObject.Create;
  Result.I['schemaVersion'] := 1;
  Result.S['authority'] := 'current-element-payload';
  Result.B['originalFileBytesClaim'] := False;
  Result.S['valueType'] := ValueType;
  Result.I['payloadByteCount'] := Length(Payload);
  Result.S['payloadHex'] := PayloadHex(Payload);
end;

function xeAutomationFloatPayloadDetails(const Payload: TBytes;
  Kind: TwbStaticLeafKind; const Locator: TxeAutomationLocator): TJsonObject;
var
  Bits, Mantissa, Exponent, ExponentMask, CheckBits: UInt64;
  I, Width, Digits, MantissaBits, ExponentBits: Integer;
  ValueType, Classification, Text: string;
  SingleValue, ParsedSingle: Single;
  ParsedDouble: Double;
  Settings: TFormatSettings;
  Stage: string;
  ParseSucceeded, ParsedBitsReady: Boolean;
  Codec: IxeUcrtDoubleCodec;
  BackendReason: string;

  procedure FailRoundTrip(const NativeClass, NativeMessage: string);
  var
    Context: TJsonObject;
    ParsedDoubleBits: UInt64;
  begin
    Context := TJsonObject.Create;
    try
      Context.S['valueType'] := ValueType;
      Context.S['bitsHex'] := IntToHex(Bits, Width * 2);
      Context.S['classification'] := Classification;
      Context.I['precision'] := Digits;
      Context.S['stage'] := Stage;
      Context.S['formattedText'] := Text;
      if Width = 8 then Context.S['backend'] := 'system-ucrt-amd64';
      if BackendReason <> '' then Context.S['backendReason'] := BackendReason;
      Context.B['parseSucceeded'] := ParseSucceeded;
      Context.B['parsedBitsAvailable'] := ParsedBitsReady;
      if ParseSucceeded then begin
        if Width = 4 then Move(ParsedDouble, ParsedDoubleBits, 8)
        else ParsedDoubleBits := CheckBits;
        Context.S['parsedDoubleBitsHex'] := IntToHex(ParsedDoubleBits, 16);
      end;
      if ParsedBitsReady then Context.S['parsedBitsHex'] := IntToHex(CheckBits, Width * 2);
      if NativeClass <> '' then Context.S['nativeExceptionClass'] := NativeClass;
      if NativeMessage <> '' then Context.S['nativeExceptionMessage'] := NativeMessage;
      RaiseDetailsError('value_details_invalid_payload', 'float_roundtrip', Locator,
        -1, -1, Context);
    finally
      Context.Free;
    end;
  end;
begin
  Text := '';
  Stage := 'classify';
  ParseSucceeded := False;
  ParsedBitsReady := False;
  if Kind = slkFloat32 then begin
    Width := 4; Digits := 9; MantissaBits := 23; ExponentBits := 8;
    ValueType := 'f32';
  end else if Kind = slkFloat64 then begin
    Width := 8; Digits := 17; MantissaBits := 52; ExponentBits := 11;
    ValueType := 'f64';
  end else begin
    RaiseDetailsError('value_details_unsupported', 'unsupported_float_kind', Locator);
    Exit(nil);
  end;
  if Length(Payload) <> Width then
    RaiseDetailsError('value_details_invalid_payload', 'float_width', Locator);
  Bits := 0;
  for I := 0 to Width - 1 do
    Bits := Bits or (UInt64(Payload[I]) shl (I * 8));
  Mantissa := Bits and ((UInt64(1) shl MantissaBits) - 1);
  ExponentMask := (UInt64(1) shl ExponentBits) - 1;
  Exponent := (Bits shr MantissaBits) and ExponentMask;
  Classification := 'normal';
  if Exponent = 0 then begin
    if Mantissa = 0 then Classification := 'zero'
    else Classification := 'subnormal';
  end else if Exponent = ExponentMask then begin
    if Mantissa = 0 then Classification := 'infinity'
    else Classification := 'nan';
  end;
  Result := NewPayloadDetails(Payload, ValueType);
  try
    Result.S['bitsHex'] := IntToHex(Bits, Width * 2);
    Result.S['classification'] := Classification;
    Result.I['signBit'] := Integer(Bits shr (Width * 8 - 1));
    // Classify with integers BEFORE touching FP, so signaling NaNs retain their
    // payload without an FPU exception, normalization or JSON number conversion.
    if Exponent = ExponentMask then begin
      Result.Values['roundTripText'] := Null;
      Exit;
    end;
    if Width = 8 then begin
      Stage := 'create-ucrt-f64-codec';
      if not xeTryCreateUcrtDoubleCodec(Codec, BackendReason) then
        RaiseDetailsError('value_details_unsupported', BackendReason, Locator);
    end;
    Settings := TFormatSettings.Create('en-US');
    if Classification = 'zero' then begin
      Stage := 'format-signed-zero';
      if Bits shr (Width * 8 - 1) = 0 then Text := '0' else Text := '-0';
    end else begin
      if Width = 4 then begin
        Stage := 'format-f32-9';
        Move(Payload[0], SingleValue, 4);
        Text := FloatToStrF(SingleValue, ffGeneral, Digits, 0, Settings);
      end else begin
        Stage := 'format-ucrt-f64-17';
        if not Codec.TryFormat(Bits, xeUcrtDoubleBufferBytes, Text, BackendReason) then
          FailRoundTrip('', '');
      end;
    end;
    // Check the actual width after parsing, including signed zero. Text is never
    // advertised as round-trip evidence merely because formatting succeeded.
    CheckBits := 0;
    if Width = 4 then begin
      // Nine-digit Single.MaxValue text can lie just above its exact binary
      // value. Parse in Double range first, then round to Single: the Single
      // parser rejects that text before it gets the required rounding step.
      Stage := 'parse-double-for-f32';
      ParseSucceeded := TryStrToFloat(Text, ParsedDouble, Settings);
      if not ParseSucceeded then FailRoundTrip('', '');
      Stage := 'cast-double-to-single';
      ParsedSingle := Single(ParsedDouble);
      Move(ParsedSingle, CheckBits, 4);
    end else begin
      Stage := 'parse-ucrt-f64';
      ParseSucceeded := Codec.TryParse(Text, CheckBits, BackendReason);
      if not ParseSucceeded then FailRoundTrip('', '');
    end;
    ParsedBitsReady := True;
    Stage := 'compare-bits';
    if Bits <> CheckBits then
      FailRoundTrip('', '');
    Result.S['roundTripText'] := Text;
  except
    on E: EMathError do begin
      Result.Free;
      FailRoundTrip(E.ClassName, E.Message);
    end;
    on E: Exception do begin
      Result.Free;
      raise;
    end;
  end;
end;

function xeAutomationReadValueDetails(const Element: IwbElement;
  const Locator: TxeAutomationLocator; const CopyPayload: TxeLeafCopy;
  const DecodePayload: TxeLeafDecode): TJsonObject;
var
  Snapshot: TwbLeafPayloadSnapshot;
  Value: TwbStaticLeafValue;
  Reason: string;
begin
  // Failure returns before any metadata or legacy summary allocation. Copy and
  // decode receive the SAME resolved element, never a second locator lookup.
  if not CopyPayload(Element, xeValueDetailsMaxPayloadBytes, Snapshot, Reason) then
    RaiseCoreFailure(Reason, Locator);
  if Length(Snapshot.Payload) > xeValueDetailsMaxPayloadBytes then
    RaiseCoreFailure('payload_budget:' + IntToStr(Length(Snapshot.Payload)), Locator);
  if not DecodePayload(Element, Snapshot, xeValueDetailsMaxDecodedUtf8Bytes, Value, Reason) then
    RaiseCoreFailure(Reason, Locator);
  case Value.Kind of
    slkFloat32, slkFloat64:
      Result := xeAutomationFloatPayloadDetails(Snapshot.Payload, Value.Kind, Locator);
    slkInlineString: begin
      Result := NewPayloadDetails(Snapshot.Payload, 'inline-string');
      try
        Result.O['string'].S['decodedText'] := Value.DecodedText;
        Result.O['string'].S['decodedTextAuthority'] := 'xedit-native-inline-decoder';
        Result.O['string'].I['decodedUtf8ByteCount'] := Value.DecodedUtf8ByteCount;
      except
        Result.Free;
        raise;
      end;
    end;
  else
    RaiseDetailsError('value_details_unsupported', 'unsupported_leaf_definition', Locator);
    Result := nil;
  end;
end;

function xeAutomationReadValueDetails(const Element: IwbElement;
  const Locator: TxeAutomationLocator): TJsonObject;
begin
  Result := xeAutomationReadValueDetails(Element, Locator,
    function(const E: IwbElement; MaxBytes: Integer;
      out Snapshot: TwbLeafPayloadSnapshot; out Reason: string): Boolean
    begin
      Result := wbTryCopyStableLeafPayload(E, MaxBytes, Snapshot, Reason);
    end,
    function(const E: IwbElement; const Snapshot: TwbLeafPayloadSnapshot;
      MaxBytes: Integer; out Value: TwbStaticLeafValue; out Reason: string): Boolean
    begin
      Result := wbTryDecodeStaticLeafPayload(E, Snapshot, MaxBytes, Value, Reason);
    end);
end;

procedure xeAutomationCheckValueDetailsResult(const Response: TJsonObject;
  const Locator: TxeAutomationLocator);
var
  Size: Integer;
begin
  // Measure serialized JSON, including escapes and identity/relations, not just
  // decoded text. This sits below the pipe's separate 4 MiB transport ceiling.
  Size := TEncoding.UTF8.GetByteCount(Response.ToJSON);
  if Size > xeValueDetailsMaxResultBytes then
    RaiseDetailsError('value_details_budget_exceeded', 'result_budget', Locator,
      xeValueDetailsMaxResultBytes, Size);
end;

procedure xeAutomationWriteValueDetailsCapabilities(const Target: TJsonObject);
begin
  Target.S['command'] := 'elements.get';
  Target.S['optInArg'] := 'includeValueDetails';
  Target.B['default'] := False;
  Target.I['schemaVersion'] := 1;
  Target.A['valueTypes'].Add('f32');
  Target.A['valueTypes'].Add('f64');
  Target.A['valueTypes'].Add('inline-string');
  Target.S['authority'] := 'current-element-payload';
  Target.B['originalFileBytesClaim'] := False;
  Target.B['dynamicDefinitions'] := False;
  Target.B['localizedText'] := False;
  Target.S['stringDefinitionMode'] := 'plain-variable-byte-nul';
  Target.A['encodingClasses'].Add('TMBCSEncoding');
  Target.A['encodingClasses'].Add('TUTF8Encoding');
  Target.S['floatTextFormat'] := '9/17 significant digits; same-width bit round-trip checked';
  Target.S['f64FiniteTextBackend'] := 'system-ucrt-amd64; local C numeric locale; no RTL fallback';
  {$IF Defined(WIN64) and Defined(CPUX64)}
  Target.B['f64FiniteTextAvailable'] := True;
  {$ELSE}
  Target.B['f64FiniteTextAvailable'] := False;
  {$ENDIF}
  Target.I['maxPayloadBytes'] := xeValueDetailsMaxPayloadBytes;
  Target.I['maxDecodedUtf8Bytes'] := xeValueDetailsMaxDecodedUtf8Bytes;
  Target.I['maxResultUtf8Bytes'] := xeValueDetailsMaxResultBytes;
  Target.B['resultBudgetIncludesJsonEscaping'] := True;
  Target.S['locatorScope'] := 'existing resolver may initialize containers; payload helper never rebuilds';
  Target.S['summaryMode'] := 'metadata-only';
  Target.A['omittedOptionalFields'].Add('shortName');
  Target.A['omittedOptionalFields'].Add('value');
  Target.A['omittedOptionalFields'].Add('summary');
  Target.A['omittedOptionalFields'].Add('editValue');
  Target.S['parentsMode'] := 'identity-only; native containment, no linked-field fallback';
end;

end.
