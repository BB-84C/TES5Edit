{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeUcrtDoubleTests;

interface

uses
  SysUtils;

type
  TxeUcrtTestTrace = reference to procedure(const Name: string);

procedure RunUcrtDoubleTests(const Trace: TxeUcrtTestTrace);

implementation

uses
  JsonDataObjects, wbInterface, xeAutomationTypes,
  xeAutomationValueDetails, xeAutomationUcrtDouble;

procedure Check(Condition: Boolean; const MessageText: string);
begin
  if not Condition then raise Exception.Create('UCRT double test: ' + MessageText);
end;

procedure RunUcrtDoubleTests(const Trace: TxeUcrtTestTrace);
const
  SignMask: UInt64 = $8000000000000000;
  // Keep both bitwise operands UInt64. R+ rejects the mixed signed-literal
  // expression at the caller before the negative edge can enter FormatCase.
  SmallestSubnormalBits: UInt64 = $0000000000000001;
  LargestSubnormalBits: UInt64 = $000FFFFFFFFFFFFF;
  MinimumNormalBits: UInt64 = $0010000000000000;
var
  Codec: IxeUcrtDoubleCodec;
  Reason, Text: string;
  Bits, State, Input: UInt64;
  Stats: TxeUcrtDoubleTestStats;
  BeforeStats: TxeUcrtDoubleTestStats;
  Details: TJsonObject;
  Locator: TxeAutomationLocator;
  Bytes: TBytes;
  SavedMXCSR, OddMXCSR: Cardinal;
  SavedDefaultMXCSR: Cardinal;
  SavedCW: Word;

  procedure FormatCase(InputBits: UInt64; const Expected: string);
  var
    Prefix: string;
  begin
    Prefix := 'ucrt/formatter/bits=' + IntToHex(InputBits, 16);
    Trace(Prefix);
    if not Codec.TryFormat(InputBits, 64, Text, Reason) then Check(False, 'formatter: ' + Reason);
    Writeln('UCRT FORMAT text=', Text);
    Flush(Output);
    Trace(Prefix + '/before-string-check');
    Check(Text = Expected, 'formatter expected ' + Expected + ', got ' + Text);
    Trace(Prefix + '/after-string-check');
    Trace(Prefix + '/before-stats-read');
    Stats := xeUcrtDoubleTestStats;
    Trace(Prefix + '/after-stats-read');
    Check(Stats.LastPrintfOptions = $22, 'native call options');
    Trace(Prefix + '/after-options-check');
    Check(Stats.LastBufferBytes = 64, 'native call buffer size');
    Trace(Prefix + '/after-buffer-check');
    Check(Stats.LastArgumentBits = InputBits, 'native Double slot bits');
    Trace(Prefix + '/after-native-argument-check');
    Trace(Prefix + '/complete');
  end;

  procedure ParseCase(const InputText: string; ExpectedBits: UInt64);
  begin
    Trace('ucrt/parser/text=' + InputText + '/expected=' + IntToHex(ExpectedBits, 16));
    if not Codec.TryParse(InputText, Bits, Reason) then Check(False, 'parser: ' + Reason);
    Check(Bits = ExpectedBits, 'parser got ' + IntToHex(Bits, 16));
  end;

  procedure RoundTripCase(InputBits: UInt64);
  begin
    Trace('ucrt/corpus/bits=' + IntToHex(InputBits, 16));
    if not Codec.TryFormat(InputBits, 64, Text, Reason) then Check(False, 'corpus format: ' + Reason);
    if not Codec.TryParse(Text, Bits, Reason) then Check(False, 'corpus parse: ' + Reason);
    Check(Bits = InputBits, 'corpus parse bits=' + IntToHex(Bits, 16) + ' text=' + Text);
    SetLength(Bytes, 8);
    for var J := 0 to 7 do Bytes[J] := Byte(InputBits shr (8 * J));
    // Also exercise the production JSON helper, not just the backend in isolation.
    Details := xeAutomationFloatPayloadDetails(Bytes, slkFloat64, Locator);
    try
      Check(Details.S['bitsHex'] = IntToHex(InputBits, 16), 'production corpus bits');
      Check(Details.S['roundTripText'] = Text, 'production corpus verified text');
    finally
      Details.Free;
    end;
  end;
begin
  {$IF not (Defined(WIN64) and Defined(CPUX64))}
  raise Exception.Create('UCRT ABI tests require the explicitly selected Win64 AMD64 target');
  {$ENDIF}
  Locator := Default(TxeAutomationLocator);
  Trace('group/ucrt-independent-formatter-and-parser');
  if not xeTryCreateUcrtDoubleCodec(Codec, Reason) then Check(False, 'create actual system codec: ' + Reason);
  try
    // Pinned formatter expectations are independent of parser agreement.
    FormatCase($7FEFFFFFFFFFFFFF, '1.7976931348623157e+308');
    Trace('ucrt/caller/before-negative-max-format/bits=FFEFFFFFFFFFFFFF');
    FormatCase(UInt64($FFEFFFFFFFFFFFFF), '-1.7976931348623157e+308');
    FormatCase(1, '4.9406564584124654e-324');
    Trace('ucrt/caller/before-negative-min-subnormal-format/bits=8000000000000001');
    FormatCase(SignMask or SmallestSubnormalBits, '-4.9406564584124654e-324');
    FormatCase(LargestSubnormalBits, '2.2250738585072009e-308');
    // This literal marker is emitted BEFORE evaluating the next argument's OR.
    // Do not compute that argument inside the diagnostic itself.
    Trace('ucrt/caller/before-negative-max-subnormal-format/bits=800FFFFFFFFFFFFF');
    FormatCase(SignMask or LargestSubnormalBits, '-2.2250738585072009e-308');
    FormatCase(MinimumNormalBits, '2.2250738585072014e-308');
    Trace('ucrt/caller/before-negative-min-normal-format/bits=8010000000000000');
    FormatCase(SignMask or MinimumNormalBits, '-2.2250738585072014e-308');
    FormatCase($3FF0000000000001, '1.0000000000000002');
    FormatCase(0, '0');
    Trace('ucrt/caller/before-negative-zero-format/bits=8000000000000000');
    FormatCase(SignMask, '-0');
    // Pinned parser inputs do not come from the formatter under test.
    ParseCase('1.7976931348623157e+308', $7FEFFFFFFFFFFFFF);
    Trace('ucrt/caller/before-negative-max-parse/bits=FFEFFFFFFFFFFFFF');
    ParseCase('-1.7976931348623157e+308', UInt64($FFEFFFFFFFFFFFFF));
    ParseCase('4.9406564584124654e-324', 1);
    Trace('ucrt/caller/before-negative-min-subnormal-parse/bits=8000000000000001');
    ParseCase('-4.9406564584124654e-324', SignMask or SmallestSubnormalBits);
    ParseCase('2.2250738585072009e-308', LargestSubnormalBits);
    Trace('ucrt/caller/before-negative-max-subnormal-parse/bits=800FFFFFFFFFFFFF');
    ParseCase('-2.2250738585072009e-308', SignMask or LargestSubnormalBits);
    ParseCase('2.2250738585072014e-308', MinimumNormalBits);
    Trace('ucrt/caller/before-negative-min-normal-parse/bits=8010000000000000');
    ParseCase('-2.2250738585072014e-308', SignMask or MinimumNormalBits);
    ParseCase('0', 0);
    Trace('ucrt/caller/before-negative-zero-parse/bits=8000000000000000');
    ParseCase('-0', SignMask);
    // Exact decimal midpoints: even endpoints, including negative counterparts.
    ParseCase('1.00000000000000011102230246251565404236316680908203125', $3FF0000000000000);
    ParseCase('1.00000000000000033306690738754696212708950042724609375', $3FF0000000000002);
    Trace('ucrt/caller/before-negative-halfway-even-one/bits=BFF0000000000000');
    ParseCase('-1.00000000000000011102230246251565404236316680908203125', UInt64($BFF0000000000000));
    Trace('ucrt/caller/before-negative-halfway-even-next/bits=BFF0000000000002');
    ParseCase('-1.00000000000000033306690738754696212708950042724609375', UInt64($BFF0000000000002));

    Trace('ucrt/tiny-and-invalid-buffer');
    Check(not Codec.TryFormat($7FEFFFFFFFFFFFFF, 2, Text, Reason), 'tiny buffer accepted');
    Check((Text = '') and (Reason = 'ucrt_format_buffer_exceeded'), 'tiny buffer result');
    Check(not Codec.TryFormat(0, 0, Text, Reason), 'zero buffer accepted');
    Check(Reason = 'ucrt_invalid_buffer_size', 'zero buffer reason');
    Check(not Codec.TryFormat(0, 65, Text, Reason), 'oversized buffer accepted');
    Check(Reason = 'ucrt_invalid_buffer_size', 'oversized buffer reason');
    Trace('ucrt/strict-complete-consumption');
    Check(not Codec.TryParse('1.0junk', Bits, Reason), 'partial parse accepted');
    Check((Bits = 0) and (Reason = 'ucrt_parse_incomplete'), 'partial parse result');
    Check(not Codec.TryParse('1.0 ', Bits, Reason), 'trailing whitespace accepted');
    Check(Reason = 'ucrt_parse_incomplete', 'whitespace reason');
    Check(not Codec.TryParse('1' + #0 + '2', Bits, Reason), 'embedded NUL accepted');
    Check(Reason = 'ucrt_parse_invalid_text', 'embedded NUL reason');
    Check(not Codec.TryParse(StringOfChar('1', 64), Bits, Reason), 'long input accepted');
    Check(Reason = 'ucrt_parse_text_budget', 'long input reason');
    Check(not Codec.TryParse('1e999', Bits, Reason), 'overflow accepted');
    Check((Bits = 0) and (Reason = 'ucrt_parse_nonfinite'), 'overflow result');
    Check(not Codec.TryParse('nan', Bits, Reason), 'NaN text accepted');
    Check(Reason = 'ucrt_parse_nonfinite', 'NaN text reason');
    Check(not Codec.TryFormat($7FF0000000000001, 64, Text, Reason), 'signaling NaN formatted');
    Check(Reason = 'ucrt_nonfinite_input', 'nonfinite format reason');

    Trace('group/ucrt-deterministic-finite-corpus');
    for var Edge in TArray<UInt64>.Create(1, 2, $000FFFFFFFFFFFFE, $000FFFFFFFFFFFFF,
      $0010000000000000, $0010000000000001, $3FEFFFFFFFFFFFFF,
      $3FF0000000000000, $3FF0000000000001, $7FEFFFFFFFFFFFFE, $7FEFFFFFFFFFFFFF) do begin
      RoundTripCase(Edge);
      Trace('ucrt/caller/before-negative-corpus/positive-bits=' + IntToHex(Edge, 16));
      RoundTripCase(Edge or SignMask);
    end;
    State := $243F6A8885A308D3; // frozen deterministic test seed, not a runtime RNG
    for var I := 0 to 255 do begin
      State := State xor (State shl 13);
      State := State xor (State shr 7);
      State := State xor (State shl 17);
      Input := State;
      if (Input and UInt64($7FF0000000000000)) = UInt64($7FF0000000000000) then
        Input := Input and not (UInt64(1) shl 52);
      RoundTripCase(Input);
    end;
  finally
    Codec := nil;
  end;

  Trace('group/nonfinite-production-bypasses-ucrt');
  for var Raw in TArray<UInt64>.Create($7FF0000000000000, UInt64($FFF0000000000000),
    $7FF0000000000001, $7FF8123456789ABC) do begin
    Trace('ucrt/nonfinite-bypass/bits=' + IntToHex(Raw, 16));
    BeforeStats := xeUcrtDoubleTestStats;
    SetLength(Bytes, 8);
    for var J := 0 to 7 do Bytes[J] := Byte(Raw shr (8 * J));
    Details := xeAutomationFloatPayloadDetails(Bytes, slkFloat64, Locator);
    try
      Check(Details.Values['roundTripText'].IsNull, 'nonfinite production text');
      Check(Details.S['bitsHex'] = IntToHex(Raw, 16), 'nonfinite production payload');
      Stats := xeUcrtDoubleTestStats;
      Check((Stats.ModuleLoads = BeforeStats.ModuleLoads)
        and (Stats.LocaleCreates = BeforeStats.LocaleCreates), 'nonfinite called UCRT');
    finally
      Details.Free;
    end;
  end;

  Trace('group/ucrt-owned-locale-lifetime');
  xeUcrtDoubleResetTestStats;
  for var I := 0 to 63 do begin
    Trace('ucrt/locale-lifetime/' + IntToStr(I));
    if not xeTryCreateUcrtDoubleCodec(Codec, Reason) then Check(False, 'repeated locale create: ' + Reason);
    try
      Check(Codec.TryFormat($3FF0000000000000, 64, Text, Reason), 'lifetime formatter');
      Check(Codec.TryParse(Text, Bits, Reason) and (Bits = $3FF0000000000000), 'lifetime parser');
    finally
      Codec := nil;
    end;
  end;
  Stats := xeUcrtDoubleTestStats;
  Check((Stats.LocaleCreates = 64) and (Stats.LocaleFrees = 64)
    and (Stats.LiveLocales = 0) and (Stats.ModuleLoads = Stats.ModuleFrees), 'locale/module leak');

  Trace('group/ucrt-missing-export-fail-closed');
  xeUcrtDoubleResetTestStats;
  try
    for var Name in TArray<AnsiString>.Create('_create_locale', '_free_locale',
      '__stdio_common_vsprintf', '_strtod_l') do begin
      Trace('ucrt/missing-export/' + string(Name));
      xeUcrtDoubleTestMissingExport(Name);
      Check(not xeTryCreateUcrtDoubleCodec(Codec, Reason), 'missing export accepted');
      Check(not Assigned(Codec) and (Pos('ucrt_missing_', Reason) = 1), 'missing-export result');
      Stats := xeUcrtDoubleTestStats;
      Check((Stats.LocaleCreates = 0) and (Stats.LiveLocales = 0)
        and (Stats.ModuleLoads = Stats.ModuleFrees), 'failed init leaked ownership');
    end;
  finally
    xeUcrtDoubleTestMissingExport('');
  end;

  {$IF Defined(WIN64) and Defined(CPUX64)}
  Trace('group/ucrt-exact-thread-fp-state-restoration');
  SavedMXCSR := GetMXCSR;
  SavedDefaultMXCSR := DefaultMXCSR;
  SavedCW := Get8087CW;
  // Deliberately use upward rounding + DAZ/FTZ + a sticky precision flag in
  // this OWNED test process. Every native scope must undo exactly its changes.
  OddMXCSR := ((SavedMXCSR or Cardinal($9FE0)) and not Cardinal($6000)) or Cardinal($4000);
  try
    xeUcrtDoubleTestSetMXCSRExact(OddMXCSR);
    if not xeTryCreateUcrtDoubleCodec(Codec, Reason) then Check(False, 'FP-state create: ' + Reason);
    Check(GetMXCSR = OddMXCSR, 'create changed MXCSR');
    try
      FormatCase($7FEFFFFFFFFFFFFF, '1.7976931348623157e+308');
      Check(GetMXCSR = OddMXCSR, 'format changed MXCSR');
      ParseCase('1.00000000000000011102230246251565404236316680908203125', $3FF0000000000000);
      Check(GetMXCSR = OddMXCSR, 'parse changed MXCSR');
      ParseCase('4.9406564584124654e-324', 1);
      Check(GetMXCSR = OddMXCSR, 'subnormal parse changed MXCSR');
      RoundTripCase(1);
      Check(GetMXCSR = OddMXCSR, 'production subnormal helper changed MXCSR');
      RoundTripCase(SignMask);
      Check(GetMXCSR = OddMXCSR, 'production signed-zero helper changed MXCSR');
      Check(not Codec.TryFormat($7FEFFFFFFFFFFFFF, 1, Text, Reason), 'tiny FP-state buffer accepted');
      Check(GetMXCSR = OddMXCSR, 'format failure changed MXCSR');
      Check(not Codec.TryParse('1.0junk', Bits, Reason), 'partial FP-state parse accepted');
      Check(GetMXCSR = OddMXCSR, 'parse failure changed MXCSR');
    finally
      Codec := nil;
    end;
    Check(GetMXCSR = OddMXCSR, 'locale/module destruction changed MXCSR');
    try
      xeUcrtDoubleTestMissingExport('_strtod_l');
      Check(not xeTryCreateUcrtDoubleCodec(Codec, Reason), 'FP-state missing export accepted');
      Check((Reason = 'ucrt_missing_strtod_l') and not Assigned(Codec), 'FP-state missing export result');
      Check(GetMXCSR = OddMXCSR, 'failed initialization changed MXCSR');
    finally
      xeUcrtDoubleTestMissingExport('');
    end;
    Check(Get8087CW = SavedCW, 'x87 control changed');
    Check(DefaultMXCSR = SavedDefaultMXCSR, 'RTL global DefaultMXCSR changed');
  finally
    Codec := nil;
    xeUcrtDoubleTestSetMXCSRExact(SavedMXCSR);
  end;
  {$ENDIF}
end;

end.
