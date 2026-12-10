{ This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. https://mozilla.org/MPL/2.0/. }
unit xeReadSetVclProbe;

interface

uses VirtualTrees, Controls, xeReadSetHostState;

function xeReadSetProbeTree(Tree: TBaseVirtualTree): TxeReadSetTreeState;
procedure xeReadSetProbeControls(Main, Client: TWinControl; var State: TxeReadSetHostState);

implementation

uses Classes, Windows;

type
  TTreeAccess = class(TBaseVirtualTree);

procedure xeReadSetProbeControls(Main, Client: TWinControl; var State: TxeReadSetHostState);
begin
  State.MainHandleAllocated := False;
  State.MainEnabled := False;
  State.ClientEnabled := False;
  if not Assigned(Main) or not Assigned(Client) then Exit;
  if (csDestroying in Main.ComponentState) or (csDestroying in Client.ComponentState) then Exit;
  State.MainHandleAllocated := Main.HandleAllocated;
  // Handle is read only behind HandleAllocated. Native modal disabling can
  // differ from the VCL Enabled property; require both, without allocating HWND.
  if State.MainHandleAllocated then
    State.MainEnabled := Main.Enabled and IsWindowEnabled(Main.Handle);
  State.ClientEnabled := Client.Enabled;
end;

function xeReadSetProbeTree(Tree: TBaseVirtualTree): TxeReadSetTreeState;
begin
  Result := Default(TxeReadSetTreeState);
  if not Assigned(Tree) then Exit;
  if csDestroying in Tree.ComponentState then Exit;
  Result.Present := True;
  // Native getters only. Do not create handles, finish editing, move selection,
  // pump messages or ask the edit link to validate/commit/cancel its text.
  Result.Editing := Tree.IsEditing;
  Result.EditPending := tsEditPending in TTreeAccess(Tree).TreeStates;
  Result.HasEditLink := Assigned(TTreeAccess(Tree).EditLink);
  Result.UpdateCount := TTreeAccess(Tree).UpdateCount;
end;

end.
