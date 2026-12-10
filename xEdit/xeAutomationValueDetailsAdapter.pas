{******************************************************************************
  This Source Code Form is subject to the terms of the Mozilla Public License,
  v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain
  one at https://mozilla.org/MPL/2.0/.
*******************************************************************************}
unit xeAutomationValueDetailsAdapter;

interface

uses
  JsonDataObjects, wbInterface, xeAutomationObjectModel;

function xeAutomationNewValueDetailsResponse(const Owner: IwbMainRecord;
  const Element: IwbElement; const Locator: TxeAutomationLocator;
  IncludeParents: Boolean): TJsonObject;

implementation

uses
  SysUtils, TypInfo, xeAutomationValueDetails;

function xeAutomationNewValueDetailsResponse(const Owner: IwbMainRecord;
  const Element: IwbElement; const Locator: TxeAutomationLocator;
  IncludeParents: Boolean): TJsonObject;
var
  Details: TJsonObject;
  Container: IwbContainer;
  Parent: IwbMainRecord;
  Group: IwbGroupRecord;
  Entry: TJsonObject;
  Seen: TArray<IwbMainRecord>;
  I: Integer;
  Duplicate: Boolean;
begin
  // Fail before allocating the legacy response or evaluating its display fields.
  Details := xeAutomationReadValueDetails(Element, Locator);
  try
    Result := xeAutomationNewObjectResponse(Owner._File.FileName,
      Owner.LoadOrderFormID.ToString(False), Locator.Path);
    try
      Result.O['valueDetails'].Assign(Details);
      Result.O['object'].S['kind'] := 'element';
      Result.O['object'].S['elementType'] := GetEnumName(TypeInfo(TwbElementType), Ord(Element.ElementType));
      // Def.Name is a local static name after qualification. DisplayName,
      // ShortName, Value, Summary and EditValue can invoke arbitrary callbacks.
      Result.O['object'].S['name'] := xeAutomationBoundedText(Element.Def.Name);
      Result.O['object'].S['path'] := Locator.Path;
      if IncludeParents then begin
        Result.O['relations'].A['parents'];
        Container := Owner.Container;
        for I := 0 to 63 do begin
          if not Assigned(Container) or (Length(Seen) >= 16) then Break;
          Parent := nil;
          if not Supports(Container, IwbMainRecord, Parent) then
            if Supports(Container, IwbGroupRecord, Group) then Parent := Group.ChildrenOf;
          if Assigned(Parent) then begin
            Duplicate := False;
            for var Previous in Seen do
              if Previous = Parent then Duplicate := True;
            if not Duplicate then begin
              SetLength(Seen, Length(Seen) + 1);
              Seen[High(Seen)] := Parent;
              Entry := Result.O['relations'].A['parents'].AddObject;
              Entry.O['locator'].S['file'] := Parent._File.FileName;
              Entry.O['locator'].S['formId'] := Parent.LoadOrderFormID.ToString(False);
              Entry.O['locator'].S['path'] := '';
              Entry.O['object'].S['kind'] := 'record';
              Entry.O['object'].S['signature'] := Parent.Signature;
              Entry.O['object'].S['formId'] := Parent.LoadOrderFormID.ToString(False);
            end;
          end;
          // No CELL Worldspace LinksTo fallback: it may resolve/retype data.
          Container := Container.Container;
        end;
      end;
      xeAutomationCheckValueDetailsResult(Result, Locator);
    except
      Result.Free;
      raise;
    end;
  finally
    Details.Free;
  end;
end;

end.
