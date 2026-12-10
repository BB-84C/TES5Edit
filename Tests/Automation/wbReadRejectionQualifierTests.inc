{ WB_READSET_REJECTION_CONTEXT_TESTS only, in wbInterface's private scope.
  Each comparison builds independent native declarations; no display getters. }
{$IFOPT R-}{$MESSAGE FATAL 'Rejection qualifier tests require range checking'}{$ENDIF}
{$IFOPT C-}{$MESSAGE FATAL 'Rejection qualifier tests require assertions'}{$ENDIF}
type
  TReadRejectionCustomString = class(TwbStringDef)
  protected
    function GetDefType: TwbDefType; override;
    function GetFullName: string; override;
    function ToEditValue(Base, Limit: Pointer; const Element: IwbElement): string; override;
  end;

var
  ReadRejectionIdentityArmed: Boolean;
  ReadRejectionIdentityCalls: Integer;

function TReadRejectionCustomString.GetDefType: TwbDefType;
begin
  if ReadRejectionIdentityArmed then Inc(ReadRejectionIdentityCalls);
  Result := inherited;
end;

function TReadRejectionCustomString.GetFullName: string;
begin
  if ReadRejectionIdentityArmed then Inc(ReadRejectionIdentityCalls);
  Result := inherited;
end;

function TReadRejectionCustomString.ToEditValue(Base, Limit: Pointer; const Element: IwbElement): string;
begin
  if ReadRejectionIdentityArmed then Inc(ReadRejectionIdentityCalls);
  Result := inherited;
end;

function wbRunReadRejectionQualifierTests(const Report: TProc<Exception, Pointer>): Integer;
var
  Failures, Calls: Integer;

  procedure Check(Value: Boolean; const Message: string);
  begin
    if not Value then raise Exception.Create('Rejection qualifier: ' + Message);
  end;

  function Definition(Kind: Integer): IwbNamedDef;
  var
    Obj: TObject;
    Child: IwbValueDef;
  begin
    case Kind of
      0: Exit(nil);
      1..4: begin
        Result := wbFloat('Not a diagnostic name'); Obj := Result as TObject;
        case Kind of
          1: TwbNamedDef(Obj).ndAfterLoad := procedure(const Element: IwbElement) begin Inc(Calls); end;
          2: TwbNamedDef(Obj).ndToStr := procedure(var Value: string; Base, Limit: Pointer;
            const Element: IwbElement; CallbackType: TwbCallbackType) begin Inc(Calls); end;
          3: Include(TwbNamedDef(Obj).defFlags, dfDontSave);
          4: Include(TwbNamedDef(Obj).defFlags, dfUnionStaticResolve);
        end;
      end;
      5: begin
        Result := wbFloat(StrToSignature('FULL'), 'Multiple signatures');
        SetLength(TwbSubRecordDef(Result as TObject).soSignatures, 2);
      end;
      6: begin
        Result := wbStruct('Sized', [wbFloat('X')]);
        TwbStructDef(Result as TObject).stSizeCallback := function(Base, Limit: Pointer;
          const Element: IwbElement): Cardinal begin Inc(Calls); Result := 4; end;
      end;
      7: begin
        Result := wbFloat('Half'); TwbFloatDef(Result as TObject).fdKind := fkHalf;
      end;
      8: begin
        Result := wbInteger('Overlay', itU32);
        TwbIntegerDef(Result as TObject).inOverlayCallback := function(Value: Int64;
          const Element: IwbElement; CallbackType: TwbCallbackType): Int64
          begin Inc(Calls); Result := Value; end;
      end;
      9: Result := wbInteger('Variable width', itU6to30);
      10: Result := wbInteger('Formatted', itU32, wbEnum(['zero', 'one']));
      11: begin
        Result := wbString('Formatted string');
        TwbStringDef(Result as TObject).bsdFormater := wbStringEnum(['zero', 'one']);
      end;
      12: Result := wbString(True, 'Forward');
      13: Result := TReadRejectionCustomString.Create(cpNormal, False, 'Custom', 0,
        nil, nil, nil, nil, False, False);
      14: begin
        Child := wbFloat('Deep leaf');
        // Assign child links after construction to avoid factory parent cloning.
        for var I := 0 to 64 do begin
          var Parent := wbStruct('Deep', []);
          SetLength(TwbStructDef(Parent as TObject).stMembers, 1);
          TwbStructDef(Parent as TObject).stMembers[0] := Child;
          Child := Parent;
        end;
        Result := Child;
      end;
      15: Result := wbStruct('Valid', [wbFloat('X'), wbInteger('Y', itU32), wbString('Z')]);
      16: begin
        Result := wbFloat(StrToSignature('FULL'), 'Nil value');
        TwbSubRecordDef(Result as TObject).srValue := nil;
      end;
      17: begin
        Result := Definition(1); Obj := Result as TObject;
        TwbNamedDef(Obj).ndToStr := procedure(var Value: string; Base, Limit: Pointer;
          const Element: IwbElement; CallbackType: TwbCallbackType) begin Inc(Calls); end;
        Include(TwbNamedDef(Obj).defFlags, dfDontSave);
      end;
      18: begin
        Result := wbStruct('First failing child', [wbFloat('First'), wbString(True, 'Later')]);
        TwbFloatDef(TwbStructDef(Result as TObject).stMembers[0] as TObject).fdKind := fkHalf;
      end;
    else raise Exception.Create('Unknown qualifier fixture');
    end;
  end;

  procedure Pair(Kind: Integer; const Rule, ClassName: string);
  var
    OldDef, NewDef: IwbNamedDef;
    OldResult, NewResult: Boolean;
    OldReason, NewReason: string;
    Context: TwbReadRejectionContext;
  begin
    OldDef := Definition(Kind); NewDef := Definition(Kind);
    Calls := 0; ReadRejectionIdentityCalls := 0; ReadRejectionIdentityArmed := True;
    try
      OldResult := wbQualifyReadMaterializationValue(OldDef, OldReason);
      Context.Available := True; Context.Rule := 'stale'; Context.HasMemberSignature := True;
      NewResult := wbQualifyReadMaterializationValueWithContext(NewDef, NewReason, Context);
    finally ReadRejectionIdentityArmed := False; end;
    // Preserve same-call observation before assertions, including unexpected output.
    Writeln('QUALIFIER kind=', Kind, ' old=', OldResult, '/', OldReason,
      ' detailed=', NewResult, '/', NewReason, ' available=', Context.Available,
      ' complete=', Context.MetadataComplete, ' rule=', Context.Rule,
      ' class=', Context.DefinitionClass, ' callbacks=', Calls,
      ' identityDisplayCalls=', ReadRejectionIdentityCalls); Flush(Output);
    Check((OldResult = NewResult) and (OldReason = NewReason), 'wrapper result/reason equivalence');
    Check(Calls = 0, 'blocked callbacks never run');
    Check(ReadRejectionIdentityCalls = 0, 'no virtual definition identity/display calls');
    Check(not Context.HasMemberSignature, 'pure qualifier does not invent member identity');
    if Kind = 15 then begin
      Check(NewResult and not Context.Available and (Context.Rule = '')
        and (Context.Stage = '') and (Context.DefinitionClass = ''), 'success clears previous context');
    end else begin
      Check(not NewResult and (NewReason = 'reached_value_definition_unsupported'), 'legacy refusal unchanged');
      Check(Context.Available and (Context.Rule = Rule)
        and (Context.Stage = 'static-value-qualification'), 'first literal refusal');
      Check(Context.DefinitionClass = ClassName, 'concrete failing declaration class, not display/name');
      Check(Context.MetadataComplete = (ClassName <> ''), 'nil identity explicitly incomplete');
    end;
  end;

  procedure Bounds;
  var
    Context: TwbReadRejectionContext;
  begin
    StoreReadRejectionContext(Context, StringOfChar('s', 64), StringOfChar('r', 96), StringOfChar('c', 256), True);
    Check(Context.MetadataComplete and (Length(Context.DefinitionClass) = 256), 'exact byte bounds retained');
    StoreReadRejectionContext(Context, StringOfChar('s', 65), StringOfChar('r', 97), StringOfChar('c', 257), True);
    Check(Context.Available and not Context.MetadataComplete and (Context.Stage = '')
      and (Context.Rule = '') and (Context.DefinitionClass = ''), 'oversized fields omitted, not truncated');
    StoreReadRejectionContext(Context, 'static-value-qualification', 'test-bound', StringOfChar(WideChar($00E9), 128), True);
    Check(Context.MetadataComplete and (Length(UTF8String(Context.DefinitionClass)) = 256), 'UTF8 exact bound');
    StoreReadRejectionContext(Context, 'static-value-qualification', 'test-bound', StringOfChar(WideChar($00E9), 129), True);
    Check(not Context.MetadataComplete and (Context.DefinitionClass = '') and (Context.Rule = 'test-bound'), 'UTF8 oversize omission');
    Writeln('QUALIFIER bounds=64/96/256 UTF8 omission assertions reached'); Flush(Output);
  end;

  procedure Group(const Name: string; Kind: Integer; const Rule, ClassName: string);
  begin
    Writeln('CASE rejection-qualifier/', Name); Flush(Output);
    // Direct nested calls keep their lexical frame. An anonymous method cannot
    // capture Pair (or a Pair delegate which still calls local Definition).
    try
      if Kind = 19 then Bounds else Pair(Kind, Rule, ClassName);
      Writeln('PASS rejection-qualifier/', Name);
    except
      on E: EAccessViolation do raise;
      on E: EInvalidPointer do raise;
      on E: Exception do begin Inc(Failures); Report(E, ExceptAddr); end;
    end;
  end;
begin
  Failures := 0;
  Group('nil', 0, 'nil_definition', '');
  Group('after-load', 1, 'after_load_callback', 'TwbFloatDef');
  Group('to-string', 2, 'to_string_callback', 'TwbFloatDef');
  Group('dont-save', 3, 'dont_save_flag', 'TwbFloatDef');
  Group('static-resolve', 4, 'union_static_resolve_flag', 'TwbFloatDef');
  Group('signature-count', 5, 'subrecord_signature_count', 'TwbSubRecordDef');
  Group('size-callback', 6, 'struct_size_callback', 'TwbStructDef');
  Group('float-kind', 7, 'float_kind', 'TwbFloatDef');
  Group('overlay', 8, 'integer_overlay_callback', 'TwbIntegerDef');
  Group('integer-width', 9, 'integer_variable_width', 'TwbIntegerDef');
  Group('integer-formatter', 10, 'integer_formatter_class', 'TwbIntegerDef');
  Group('string-formatter', 11, 'string_formatter', 'TwbStringDef');
  Group('forward-string', 12, 'string_forward', 'TwbStringDef');
  Group('custom-class', 13, 'custom_definition_class', 'TReadRejectionCustomString');
  Group('depth', 14, 'definition_depth', '');
  Group('success-clears', 15, '', '');
  Group('nil-nested-value', 16, 'nil_definition', '');
  Group('first-callback-wins', 17, 'after_load_callback', 'TwbFloatDef');
  Group('first-child-wins', 18, 'float_kind', 'TwbFloatDef');
  Group('UTF8-bounds', 19, '', '');
  Result := Failures;
end;
