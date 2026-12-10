{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeAutomationUcrtDouble;

interface

const
  xeUcrtDoubleBufferBytes = 64;

type
  // One owned C numeric locale is shared by formatting and verification. No
  // setlocale/process-global locale, Delphi variadic bridge or RTL fallback.
  IxeUcrtDoubleCodec = interface
    ['{30111A92-87F0-4D63-B836-570EC3B566D0}']
    function TryFormat(Bits: UInt64; BufferBytes: Integer;
      out Text, Reason: string): Boolean;
    function TryParse(const Text: string; out Bits: UInt64;
      out Reason: string): Boolean;
  end;

function xeTryCreateUcrtDoubleCodec(out Codec: IxeUcrtDoubleCodec;
  out Reason: string): Boolean;

{$IFDEF WB_STABLE_LEAF_TESTS}
type
  TxeUcrtDoubleTestStats = record
    ModuleLoads, ModuleFrees, LocaleCreates, LocaleFrees, LiveLocales: Integer;
    LastPrintfOptions, LastArgumentBits: UInt64;
    LastBufferBytes: NativeUInt;
  end;
function xeUcrtDoubleTestStats: TxeUcrtDoubleTestStats;
procedure xeUcrtDoubleResetTestStats;
procedure xeUcrtDoubleTestMissingExport(const Name: AnsiString);
procedure xeUcrtDoubleTestSetMXCSRExact(Value: Cardinal);
{$ENDIF}

implementation

uses
  SysUtils, Windows;

type
  TUcrtCreateLocale = function(Category: Integer; Name: PAnsiChar): Pointer; cdecl;
  TUcrtFreeLocale = procedure(Locale: Pointer); cdecl;
  TUcrtPrintf = function(Options: UInt64; Buffer: PAnsiChar; BufferBytes: NativeUInt;
    Format: PAnsiChar; Locale, Arguments: Pointer): Integer; cdecl;
  TUcrtStrtod = function(Text: PAnsiChar; var EndText: PAnsiChar;
    Locale: Pointer): Double; cdecl;

  TxeUcrtDoubleCodec = class(TInterfacedObject, IxeUcrtDoubleCodec)
  private
    FModule: HMODULE;
    FLocale: Pointer;
    FCreateLocale: TUcrtCreateLocale;
    FFreeLocale: TUcrtFreeLocale;
    FPrintf: TUcrtPrintf;
    FStrtod: TUcrtStrtod;
    function FindExport(const Name: AnsiString): Pointer;
    function Initialize(out Reason: string): Boolean;
  public
    destructor Destroy; override;
    function TryFormat(Bits: UInt64; BufferBytes: Integer;
      out Text, Reason: string): Boolean;
    function TryParse(const Text: string; out Bits: UInt64;
      out Reason: string): Boolean;
  end;

{$IFDEF WB_STABLE_LEAF_TESTS}
var
  TestStats: TxeUcrtDoubleTestStats;
  MissingExport: AnsiString;

function xeUcrtDoubleTestStats: TxeUcrtDoubleTestStats;
begin
  Result := TestStats;
end;

procedure xeUcrtDoubleResetTestStats;
begin
  if TestStats.LiveLocales <> 0 then
    raise Exception.Create('UCRT test reset with live locales');
  TestStats := Default(TxeUcrtDoubleTestStats);
end;

procedure xeUcrtDoubleTestMissingExport(const Name: AnsiString);
begin
  if TestStats.LiveLocales <> 0 then
    raise Exception.Create('UCRT test export override with live locales');
  MissingExport := Name;
end;
{$ENDIF}

{$IF Defined(WIN64) and Defined(CPUX64)}
procedure WriteMXCSRExact(Value: Cardinal);
asm
  // System.SetMXCSR strips status bits and writes process-global DefaultMXCSR.
  // This leaf has no calls: one stack slot lets LDMXCSR restore the full saved
  // hardware state without touching that RTL global (System.GetMXCSR is pure).
  PUSH RCX
  LDMXCSR [RSP].DWord
  POP RCX
end;
{$ENDIF}

{$IFDEF WB_STABLE_LEAF_TESTS}
procedure xeUcrtDoubleTestSetMXCSRExact(Value: Cardinal);
begin
  {$IF Defined(WIN64) and Defined(CPUX64)}
  WriteMXCSRExact(Value);
  {$ELSE}
  raise Exception.Create('Exact MXCSR test hook requires Windows AMD64');
  {$ENDIF}
end;
{$ENDIF}

function EnterNumericScope: Cardinal;
begin
  {$IF Defined(WIN64) and Defined(CPUX64)}
  Result := GetMXCSR;
  // Win64 uses SSE for double arithmetic: nearest/even, no DAZ/FTZ, masked
  // traps and cleared temporary flags. Restore ALL original bits in finally.
  WriteMXCSRExact((Result and not Cardinal($E07F)) or Cardinal($1F80));
  {$ELSE}
  Result := 0;
  {$ENDIF}
end;

procedure LeaveNumericScope(Saved: Cardinal);
begin
  {$IF Defined(WIN64) and Defined(CPUX64)}
  WriteMXCSRExact(Saved);
  {$ENDIF}
end;

function IsFiniteBits(Bits: UInt64): Boolean;
begin
  Result := (Bits and UInt64($7FF0000000000000)) <> UInt64($7FF0000000000000);
end;

function TxeUcrtDoubleCodec.FindExport(const Name: AnsiString): Pointer;
begin
  {$IFDEF WB_STABLE_LEAF_TESTS}
  if Name = MissingExport then Exit(nil);
  {$ENDIF}
  Result := Pointer(GetProcAddress(FModule, PAnsiChar(Name)));
end;

function TxeUcrtDoubleCodec.Initialize(out Reason: string): Boolean;
const
  NumericCategory = 4; // SDK locale.h LC_NUMERIC
  LocaleName: array[0..1] of AnsiChar = ('C', #0);
var
  Directory: array[0..MAX_PATH] of WideChar;
  Count: UINT;
  Path: string;
  Saved: Cardinal;
begin
  Result := False;
  Reason := '';
  {$IF not (Defined(WIN64) and Defined(CPUX64))}
  Reason := 'ucrt_double_abi_unsupported';
  Exit;
  {$ENDIF}
  Saved := EnterNumericScope;
  try
    Count := GetSystemDirectoryW(@Directory[0], Length(Directory));
    if (Count = 0) or (Count >= UINT(Length(Directory))) then begin
      Reason := 'ucrt_system_directory_unavailable';
      Exit;
    end;
    SetString(Path, PWideChar(@Directory[0]), Count);
    Path := IncludeTrailingPathDelimiter(Path) + 'ucrtbase.dll';
    // Absolute system path; do not resolve a same-named DLL from cwd/PATH.
    FModule := LoadLibraryExW(PWideChar(Path), 0, 0);
    if FModule = 0 then begin Reason := 'ucrt_unavailable'; Exit; end;
    {$IFDEF WB_STABLE_LEAF_TESTS}Inc(TestStats.ModuleLoads);{$ENDIF}
    FCreateLocale := TUcrtCreateLocale(FindExport('_create_locale'));
    if not Assigned(FCreateLocale) then begin Reason := 'ucrt_missing_create_locale'; Exit; end;
    FFreeLocale := TUcrtFreeLocale(FindExport('_free_locale'));
    if not Assigned(FFreeLocale) then begin Reason := 'ucrt_missing_free_locale'; Exit; end;
    FPrintf := TUcrtPrintf(FindExport('__stdio_common_vsprintf'));
    if not Assigned(FPrintf) then begin Reason := 'ucrt_missing_stdio_common_vsprintf'; Exit; end;
    FStrtod := TUcrtStrtod(FindExport('_strtod_l'));
    if not Assigned(FStrtod) then begin Reason := 'ucrt_missing_strtod_l'; Exit; end;
    FLocale := FCreateLocale(NumericCategory, @LocaleName[0]);
    if not Assigned(FLocale) then begin Reason := 'ucrt_locale_unavailable'; Exit; end;
    {$IFDEF WB_STABLE_LEAF_TESTS}
    Inc(TestStats.LocaleCreates);
    Inc(TestStats.LiveLocales);
    {$ENDIF}
    Result := True;
  finally
    LeaveNumericScope(Saved);
  end;
end;

destructor TxeUcrtDoubleCodec.Destroy;
var
  Saved: Cardinal;
begin
  Saved := EnterNumericScope;
  try
    try
      if Assigned(FLocale) then begin
        FFreeLocale(FLocale);
        FLocale := nil;
        {$IFDEF WB_STABLE_LEAF_TESTS}
        Inc(TestStats.LocaleFrees);
        Dec(TestStats.LiveLocales);
        {$ENDIF}
      end;
    finally
      if FModule <> 0 then begin
        FreeLibrary(FModule);
        FModule := 0;
        {$IFDEF WB_STABLE_LEAF_TESTS}Inc(TestStats.ModuleFrees);{$ENDIF}
      end;
    end;
  finally
    LeaveNumericScope(Saved);
    inherited;
  end;
end;

function xeTryCreateUcrtDoubleCodec(out Codec: IxeUcrtDoubleCodec;
  out Reason: string): Boolean;
var
  Instance: TxeUcrtDoubleCodec;
begin
  Codec := nil;
  Instance := TxeUcrtDoubleCodec.Create;
  try
    Result := Instance.Initialize(Reason);
    if Result then begin
      Codec := Instance;
      Instance := nil;
    end;
  finally
    Instance.Free; // includes missing-export/locale failures; no retained module
  end;
end;

function TxeUcrtDoubleCodec.TryFormat(Bits: UInt64; BufferBytes: Integer;
  out Text, Reason: string): Boolean;
const
  Options: UInt64 = $22; // standard snprintf behavior + standard rounding
  Format: array[0..5] of AnsiChar = ('%', '.', '1', '7', 'g', #0);
var
  Buffer: array[0..xeUcrtDoubleBufferBytes - 1] of AnsiChar;
  Argument: Double;
  Count, I: Integer;
  Saved: Cardinal;
begin
  Text := '';
  Reason := '';
  Result := False;
  if not IsFiniteBits(Bits) then begin Reason := 'ucrt_nonfinite_input'; Exit; end;
  if (BufferBytes < 1) or (BufferBytes > Length(Buffer)) then begin
    Reason := 'ucrt_invalid_buffer_size'; Exit;
  end;
  Saved := EnterNumericScope;
  try
    FillChar(Buffer, SizeOf(Buffer), $A5);
    Move(Bits, Argument, 8);
    {$IFDEF WB_STABLE_LEAF_TESTS}
    TestStats.LastPrintfOptions := Options;
    TestStats.LastBufferBytes := BufferBytes;
    Move(Argument, TestStats.LastArgumentBits, 8);
    {$ENDIF}
    // MSVC x64 va_list is a pointer to 8-byte slots. Exactly one promoted
    // Double is addressable here; never pass a Delphi array of const/varargs.
    Count := FPrintf(Options, @Buffer[0], BufferBytes, @Format[0], FLocale, @Argument);
    if Count <= 0 then begin Reason := 'ucrt_format_failed'; Exit; end;
    if Count >= BufferBytes then begin Reason := 'ucrt_format_buffer_exceeded'; Exit; end;
    if Buffer[Count] <> #0 then begin Reason := 'ucrt_format_unterminated'; Exit; end;
    for I := 0 to Count - 1 do
      if not (Buffer[I] in ['0'..'9', '-', '+', '.', 'e', 'E']) then begin
        Reason := 'ucrt_format_invalid_text'; Exit;
      end;
    SetLength(Text, Count);
    for I := 0 to Count - 1 do Text[I + 1] := Char(Byte(Buffer[I]));
    Result := True;
  finally
    LeaveNumericScope(Saved);
  end;
end;

function TxeUcrtDoubleCodec.TryParse(const Text: string; out Bits: UInt64;
  out Reason: string): Boolean;
var
  Buffer: array[0..xeUcrtDoubleBufferBytes - 1] of AnsiChar;
  EndText: PAnsiChar;
  Value: Double;
  ParsedBits: UInt64;
  I, Count: Integer;
  Saved: Cardinal;
begin
  Bits := 0;
  Reason := '';
  Result := False;
  Count := Length(Text);
  if (Count = 0) or (Count >= Length(Buffer)) then begin
    Reason := 'ucrt_parse_text_budget'; Exit;
  end;
  for I := 1 to Count do begin
    if (Ord(Text[I]) = 0) or (Ord(Text[I]) > 127) then begin
      Reason := 'ucrt_parse_invalid_text'; Exit;
    end;
    Buffer[I - 1] := AnsiChar(Ord(Text[I]));
  end;
  Buffer[Count] := #0;
  EndText := nil;
  Saved := EnterNumericScope;
  try
    Value := FStrtod(@Buffer[0], EndText, FLocale);
    if EndText <> @Buffer[Count] then begin Reason := 'ucrt_parse_incomplete'; Exit; end;
    Move(Value, ParsedBits, 8);
    if not IsFiniteBits(ParsedBits) then begin Reason := 'ucrt_parse_nonfinite'; Exit; end;
    // ERANGE may accompany a correctly rounded subnormal. Complete consumption
    // and the caller's exact bit comparison decide acceptance, not errno.
    Bits := ParsedBits;
    Result := True;
  finally
    LeaveNumericScope(Saved);
  end;
end;

end.
