{ Compiled inside wbImplementation only under WB_STABLE_LEAF_TESTS. These are
  native in-memory elements over tiny owned buffers, not loaded plugin fixtures.
  Calls exercise the production export/private guards, not a boolean model. }

type
  TwbLeafTestContainerClass = class of TwbDataContainer;

procedure wbRunStableLeafCoreTests;
var
  Header: TBytes;
  Base, Limit: Pointer;
  Sub: TwbSubRecord;
  SubRef: IwbSubRecord;
  SubPin: IwbContainerElementRef;
  Child: TwbValue;
  ChildRef: IwbElement;
  FloatDef: IwbValueDef;
  UnionDef: IwbValueDef;
  UnionDecider: TwbUnionDecider;
  Snapshot: TwbLeafPayloadSnapshot;
  Value: TwbStaticLeafValue;
  Reason: string;
  CallbackCalls: Integer;
  OriginalSubDef: IwbSubRecordDef;
  Synthetic: IwbElement;
  RejectionCase: Integer;
  CurrentCoreCase: string;
  FixtureReady: Boolean;
  ChildStates: TwbElementStates;
  ChildFlags, SubFlags: TwbDataContainerFlags;
  SubStates: TwbContainerStates;
  ChildBase, ChildLimit: Pointer;
  ChildStorage: TBytes;

  procedure TraceCoreCase(const Name: string);
  begin
    CurrentCoreCase := Name;
    Writeln('CASE core/', Name);
    Flush(Output);
  end;

  procedure Check(Condition: Boolean; const MessageText: string);
  begin
    if not Condition then raise Exception.Create('Core leaf test [' + CurrentCoreCase + ']: ' + MessageText);
  end;

  procedure ResetCounters;
  begin
    LeafTestPointerCalls := 0;
    LeafTestResolveCalls := 0;
    LeafTestRebuildCalls := 0;
    LeafTestSetterCalls := 0;
    LeafTestDisplayCalls := 0;
  end;

  procedure CheckNoGetters;
  begin
    Check(LeafTestPointerCalls = 0, 'pointer getter invoked');
    Check(LeafTestResolveCalls = 0, 'resolver invoked');
    Check(LeafTestRebuildCalls = 0, 'storage rebuilt');
    Check(LeafTestSetterCalls = 0, 'setter invoked');
    Check(LeafTestDisplayCalls = 0, 'display invoked');
    Check(CallbackCalls = 0, 'declaration callback invoked');
  end;

  procedure Reject(const Expected: string; Budget: Integer = 65536);
  begin
    Inc(RejectionCase);
    TraceCoreCase('rejection-' + IntToStr(RejectionCase) + '/' + Expected);
    ResetCounters;
    Check(not wbTryCopyStableLeafPayload(ChildRef, Budget, Snapshot, Reason), Expected);
    Check(Reason = Expected, Expected + ': got ' + Reason);
    Check((Length(Snapshot.Payload) = 0) and not Assigned(Snapshot.ValueDef)
      and (Length(Snapshot.Declarations) = 0), 'failure leaked snapshot');
    CheckNoGetters;
  end;
begin
  wbReportMode := False;
  CallbackCalls := 0;
  RejectionCase := 0;
  FixtureReady := False;
  TraceCoreCase('construct-native-elements');
  TraceCoreCase('setup/define-float');
  FloatDef := wbFloat('X');
  TraceCoreCase('setup/allocate-native-header');
  SetLength(Header, TwbSubRecordHeaderStruct.SizeOf + 4);
  PwbSubRecordHeaderStruct(@Header[0]).srsSignature := 'DATA';
  PwbSubRecordHeaderStruct(@Header[0]).srsDataSize := 4;
  Header[Length(Header) - 2] := $80;
  Header[Length(Header) - 1] := $3F;
  Base := @Header[0];
  Limit := PByte(Base) + Length(Header);
  // The inherited storage constructor avoids editor-facing new-record defaults.
  TraceCoreCase('setup/construct-subrecord');
  Sub := TwbSubRecord(TwbLeafTestContainerClass(TwbSubRecord).Create(nil, Base, Limit, nil));
  TraceCoreCase('setup/retain-subrecord');
  SubRef := Sub;
  TraceCoreCase('setup/pin-subrecord-elements');
  // An ordinary IwbSubRecord reference does NOT pin its initialized elements.
  // ElementRelease may reset the parent when the child's constructor releases
  // its temporary parent ref. Retain the real element-ref interface throughout.
  SubPin := SubRef as IwbContainerElementRef;
  try
    Check(Sub.cntElementRefs > 0, 'native element-ref pin must be retained');
    TraceCoreCase('setup/define-static-subrecord');
    Sub.srDef := wbInterface.wbStruct(StrToSignature('DATA'), 'Data', [FloatDef]);
    OriginalSubDef := Sub.srDef;
    TraceCoreCase('setup/native-parent-init');
    // Let native Init/StructDoInit create the actual TwbValue and assign its
    // original sort order/state. Never manufacture csInit/csInitDone for setup.
    Sub.DoInit(False);
    TraceCoreCase('setup/fetch-native-child');
    Check(Length(Sub.cntElements) = 1, 'native static struct must have one member');
    ChildRef := Sub.cntElements[0] as IwbElement;
    Child := (ChildRef as TObject) as TwbValue;
    Check(Child.eSortOrder = 0, 'native original member index');
    FloatDef := Child.vbValueDef;
    ChildStates := Child.eStates;
    ChildFlags := Child.dcFlags;
    SubFlags := Sub.dcFlags;
    SubStates := Sub.cntStates;
    ChildBase := Child.dcDataBasePtr;
    ChildLimit := Child.dcDataEndPtr;
    ChildStorage := Child.dcDataStorage;
    FixtureReady := True;
    TraceCoreCase('static-nested-f32/bits=3F800000');
    ResetCounters;
    Check(wbTryCopyStableLeafPayload(ChildRef, 4, Snapshot, Reason), 'static nested float: ' + Reason);
    Check((Length(Snapshot.Payload) = 4) and (Snapshot.Payload[3] = $3F), 'copied bytes');
    Check(wbTryDecodeStaticLeafPayload(ChildRef, Snapshot, 262144, Value, Reason), 'qualify float');
    Check(Value.Kind = slkFloat32, 'float kind');
    CheckNoGetters;
    TraceCoreCase('unsaved-static-f32/bits=3F800000');
    Include(Child.eStates, esUnsaved);
    Check(wbTryCopyStableLeafPayload(ChildRef, 4, Snapshot, Reason), 'unsaved alone is not invalid');
    Exclude(Child.eStates, esUnsaved);
    Reject('payload_budget:4', 3);
    Child.vIsFlags := True;
    Reject('flag_leaf');
    Child.vIsFlags := False;
    Child.vResolvedDef := wbDouble('Retyped');
    Reject('retyped_leaf');
    Child.vResolvedDef := nil;
    Exclude(Child.eStates, esConstructionComplete);
    Reject('unstable_storage');
    Include(Child.eStates, esConstructionComplete);
    Include(Child.dcFlags, dcfStorageInvalid);
    Reject('unstable_storage');
    Exclude(Child.dcFlags, dcfStorageInvalid);
    Include(Child.dcFlags, dcfBasePtrInvalid);
    Reject('unstable_storage');
    Exclude(Child.dcFlags, dcfBasePtrInvalid);
    Include(Child.dcFlags, dcfDontSave);
    Reject('unstable_storage');
    Exclude(Child.dcFlags, dcfDontSave);
    Include(Child.eStates, esOptionalAndMissing);
    Reject('unstable_storage');
    Exclude(Child.eStates, esOptionalAndMissing);
    Include(Sub.cntStates, csInitializing);
    Reject('unstable_ancestor');
    Exclude(Sub.cntStates, csInitializing);
    Include(Sub.dcFlags, dcfStorageInvalid);
    Reject('unstable_ancestor');
    Exclude(Sub.dcFlags, dcfStorageInvalid);
    Sub.srResolvedDef := wbFloat('RetypedSubrecord');
    Reject('retyped_subrecord');
    Sub.srResolvedDef := nil;
    Child.eSortOrder := 1;
    Reject('declaration_index');
    Child.eSortOrder := 0;
    Child.dcDataBasePtr := nil;
    Reject('invalid_span');
    Child.dcDataBasePtr := Sub.dcDataBasePtr;
    Child.dcDataEndPtr := PByte(Child.dcDataBasePtr) - 1;
    Reject('invalid_span');
    Child.dcDataEndPtr := PByte(Child.dcDataBasePtr) + 5;
    Reject('outside_subrecord_payload');
    Child.dcDataEndPtr := PByte(Child.dcDataBasePtr) + 3;
    Reject('float_width');
    Child.dcDataEndPtr := PByte(Child.dcDataBasePtr) + 4;
    Child.dcDataStorage := TBytes.Create(0, 0, $80, $3F);
    // Declaring owned storage does not authorize an unrelated borrowed pointer.
    Reject('invalid_span');
    Child.dcDataStorage := nil;
    // Visible child is FloatDef; ORIGINAL declaration is a union. A child.Def-
    // only implementation falsely accepts it, making this a counterfactual test.
    // Bind the anonymous callback to its declared type before overload selection.
    UnionDecider :=
      function(aBasePtr, aEndPtr: Pointer; const aElement: IwbElement): Integer
      begin
        Inc(CallbackCalls);
        Result := 0;
      end;
    UnionDef := wbInterface.wbUnion('Dynamic', UnionDecider, [FloatDef]);
    Sub.srDef := wbInterface.wbStruct(StrToSignature('DATA'), 'Data', [UnionDef]);
    Reject('declaration_mismatch');
    Sub.srDef := OriginalSubDef;
    Sub.srDef := Sub.srDef.SetAfterLoad(
      procedure(const aElement: IwbElement)
      begin
        Inc(CallbackCalls);
      end) as IwbSubRecordDef;
    TraceCoreCase('afterload-qualifier-no-callback');
    ResetCounters;
    Check(wbTryCopyStableLeafPayload(ChildRef, 4, Snapshot, Reason), 'copy skips afterload');
    Check(not wbTryDecodeStaticLeafPayload(ChildRef, Snapshot, 262144, Value, Reason), 'callback declaration rejected');
    Check((Reason = 'declaration_callback') and (Value.Kind = slkUnsupported), 'decode failure cleared');
    CheckNoGetters;
    Sub.srDef := Sub.srDef.SetAfterLoad(nil) as IwbSubRecordDef;
    TraceCoreCase('container-rejection');
    ResetCounters;
    Check(not wbTryCopyStableLeafPayload(SubRef, 4, Snapshot, Reason), 'container rejected');
    Check(Reason = 'unsupported_leaf_definition', 'container reason');
    TraceCoreCase('synthetic-rejection');
    Synthetic := TwbTemplateElement.Create(FloatDef);
    Check(not wbTryCopyStableLeafPayload(Synthetic, 4, Snapshot, Reason), 'synthetic rejected');
    Check(Reason = 'not_physical_leaf', 'synthetic reason');
    Synthetic := nil;
    CheckNoGetters;
    ResetCounters;
    TraceCoreCase('nil-rejection');
    Check(not wbTryCopyStableLeafPayload(nil, 4, Snapshot, Reason), 'nil rejected');
    Check(Reason = 'missing_element', 'nil reason');
    CheckNoGetters;
  finally
    // Restore deliberately invalid fixture fields even if an assertion failed;
    // this is cleanup, not a retry/reset of the already-failed assertion.
    if FixtureReady then begin
      Child.eStates := ChildStates;
      Child.dcFlags := ChildFlags;
      Child.dcDataBasePtr := ChildBase;
      Child.dcDataEndPtr := ChildLimit;
      Child.dcDataStorage := ChildStorage;
      Child.vIsFlags := False;
      Child.vResolvedDef := nil;
      Child.eSortOrder := 0;
      Sub.dcFlags := SubFlags;
      Sub.cntStates := SubStates;
      Sub.srDef := OriginalSubDef;
      Sub.srResolvedDef := nil;
    end;
    // No refcount fields are patched. Normal native references release in this
    // order; the Header remains alive until after the entire tree is released.
    Synthetic := nil;
    ChildRef := nil;
    SubPin := nil;
    SubRef := nil;
  end;
end;
