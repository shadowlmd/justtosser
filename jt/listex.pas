unit ListEx;

interface
uses
     jtRegExp,

     Common,

     PlugAPI,
     PlugSIDE,

     Objects,
     Strings,
     Wizard;

{.$DEFINE LISTEXDEBUGCHECK}

type
 PListExItem = ^TListExItem;
 TListExItem = record
  Value: PString;
  RegExp: Pointer;
 end;

 PListEx = ^TListEx;
 TListEx = object(TSortedCollection)
  constructor Init(const AFlags: Longint);
  constructor Clone(const Source: PListEx);
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  procedure FreeItem(Item: Pointer); virtual;
  destructor Done; virtual;
 public
  function Add(Mask: String): Boolean;
  function AddRegExp(const Mask: String; const RegExp: Pointer): Boolean;
  function AddWildcard(const Wildcard: String): Boolean;
  function GetError: String;
  function Check(const Value: String): Boolean;
  function CheckPChar(const Value: PChar): Boolean;
  procedure Optimize;
 private
  Level: Integer;
  Flags: Longint;
  AError: PString;
  procedure SetError(const AAError: String);
  function CreateListItem(const Value: String; const RegExp: Pointer): PListExItem;
 end;

implementation

const
 MaxLevel = 10;

{ TListEx }

constructor TListEx.Init(const AFlags: Longint);
 begin
  inherited Init($10, $10);

  Flags:=AFlags;

  Duplicates:=Flags and lefDuplicates <> 0;

  Level:=0;
 end;

constructor TListEx.Clone(const Source: PListEx);
 procedure DoClone(const AItem: PListExItem); far;
  var
   Item: PListExItem;
  begin
   New(Item);

   Item^.Value:=NewStr(GetPString(AItem^.Value));
   Item^.RegExp:=RegExpCreateStr(GetPString(AItem^.Value));

   Insert(Item);
  end;
 begin
  inherited Init(Source^.Count, $10);

  Flags:=Source^.Flags;

  Duplicates:=Source^.Duplicates;

  Level:=Source^.Level;

  Source^.ForEach(@DoClone);
 end;

function TListEx.Compare(Key1, Key2: Pointer): xInteger;
 var
  S1, S2: String;
 begin
  GetPStringEx(PListExItem(Key1)^.Value, S1);
  GetPStringEx(PListExItem(Key2)^.Value, S2);

  if S1 < S2 then Compare:=-1 else
  if S1 > S2 then Compare:=1 else
   Compare:=0;
 end;

procedure TListEx.FreeItem(Item: Pointer);
 begin
  if Item <> nil then
   begin
    if PListExItem(Item)^.RegExp <> nil then
     RegExpDestroy(PListExItem(Item)^.RegExp);

    DisposeStr(PListExItem(Item)^.Value);

    Dispose(PListExItem(Item));
   end;
 end;

destructor TListEx.Done;
 begin
  DisposeStr(AError);

  inherited Done;
 end;

{ public methods }

function TListEx.Add(Mask: String): Boolean;
 var
  Added: Boolean;
  F: Text;
 begin
  if Flags and lefSimple <> 0 then
   begin
    AtInsert(Count, CreateListItem(Mask, nil));

    Add:=True;

    Exit;
   end;
{
  writeln('upc=', Flags and lefUpcase <> 0, ', ',
          'srt=', Flags and lefSort <> 0, ', ',
          'cnt=', Count, ', ',
          'msk=', Mask);
}
  if Mask = '' then
   begin
    Add:=True;

    Exit;
   end;

  Add:=True;

  if (Mask[1] = '@') and (Flags and lefInclude <> 0) then
   begin
    System.Delete(Mask, 1, 1);

    if Level = MaxLevel then
     begin
      SetError('too many includes, last - "' + Mask + '"');

      Add:=False;

      Exit;
     end;

    if IOResult <> 0 then;

    Assign(F, Mask);

    Reset(F);

    if IOResult <> 0 then
     begin
      SetError('unable to open "' + Mask + '"');

      Add:=False;

      Exit;
     end
    else
     begin
      Inc(Level);

      while not Eof(F) do
       begin
        ReadLn(F, Mask);

        TrimEx(Mask);

        if Flags and lefTreatIncludeAsWildcards <> 0 then
         Added:=AddWildcard(Mask)
        else
         Added:=Add(Mask);

        if not Added then
         begin
          Dec(Level);

          Add:=False;

          Exit;
         end;
       end;

      Dec(Level);
     end;
   end
  else
   begin
    if Flags and lefUpcase <> 0 then
     StUpcaseEx(Mask);

    Add:=AddRegExp(Mask, RegExpCreateStr(Mask));
   end;
 end;

function TListEx.AddRegExp(const Mask: String; const RegExp: Pointer): Boolean;
 begin
  AddRegExp:=False;

  if RegExp = nil then
   begin
    SetError('regexp compiler returned nil');

    Exit;
   end;

  if not RegExpIsValid(RegExp) then
   begin
{
    lWrite('!', 'RegExp compiler says: ' + RegExpGetErrorMsg(RegExp) + ' on expression "' + Mask + '"');
}
    SetError(RegExpGetErrorMsg(RegExp) + ' on expression "' + Mask + '"');

    RegExpDestroy(RegExp);

    Exit;
   end;

  if Flags and lefSort = 0 then
   AtInsert(Count, CreateListItem(Mask, RegExp))
  else
   Insert(CreateListItem(Mask, RegExp));

  AddRegExp:=True;
 end;

function TListEx.AddWildcard(const Wildcard: String): Boolean;
 begin
  if Flags and lefSimple <> 0 then
   AddWildcard:=Add(Wildcard)
  else
   if @RegExpPreprocessWildcard <> nil then
    AddWildcard:=Add(RegExpPreprocessWildcard(Wildcard))
   else
    AddWildcard:=Add(Wildcard);
 end;

function TListEx.GetError: String;
 begin
  GetError:=GetPString(AError);
 end;

function TListEx.Check(const Value: String): Boolean;
 function Lookup(const Item: PListExItem): Boolean; far;
  begin
   if Item^.RegExp = nil then
    if Item^.Value = nil then
     Lookup:=Value = ''
    else
     Lookup:=Item^.Value^ = Value
   else
    Lookup:=RegExpMaskMatchStr(Item^.RegExp, Value, True);
  end;
 {$IFDEF LISTEXDEBUGCHECK}
 var
  Ok: Boolean;
 begin
  Ok:=FirstThat(@Lookup) <> nil;

  lWrite('~', 'listex.Check ' + Value + ' (' + Long2Str(Byte(Ok)) + ')');

  Check:=Ok;
 end;
 {$ELSE}
 begin
  Check:=FirstThat(@Lookup) <> nil;
 end;
 {$ENDIF}

function TListEx.CheckPChar(const Value: PChar): Boolean;
 function Lookup(const Item: PListExItem): Boolean; far;
  var
   P: PChar;
  begin
   if Item^.RegExp = nil then
    if Item^.Value = nil then
     Lookup:=(Value = nil) or (Value[0] = #0)
    else
     begin
      P:=StrAlloc(Item^.Value^);

      Lookup:=StrComp(P, Value) = 0;

      StrDispose(P);
     end
   else
    Lookup:=RegExpMaskMatch(Item^.RegExp, Value, True);
  end;
 begin
  CheckPChar:=FirstThat(@Lookup) <> nil;
 end;

procedure TListEx.Optimize;
 begin
 end;

{ private methods }

procedure TListEx.SetError(const AAError: String);
 begin
  DisposeStr(AError);

  AError:=NewStr(AAError);
 end;

function TListEx.CreateListItem(const Value: String; const RegExp: Pointer): PListExItem;
 var
  Item: PListExItem;
 begin
  New(Item);

  Item^.Value:=NewStr(Value);
  Item^.RegExp:=RegExp;

  CreateListItem:=Item;
 end;

end.