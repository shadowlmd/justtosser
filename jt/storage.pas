unit Storage;

interface
uses
     Objects,

     PlugAPI,
     PlugSIDE,

     HostAPI,

     jtMHLcmn,

     Wizard;

type
 PStorageItem = ^TStorageItem;
 TStorageItem = record
  Name: PString;
  Data: Pointer;
  Service: TStorageService;
 end;

 PStorage = ^TStorage;
 TStorage = object(TStringCollection)
  constructor Clone(const Source: PStorage);
  function KeyOf(Item: Pointer): Pointer; virtual;
  procedure FreeItem(Item: Pointer); virtual;
  destructor Done; virtual;
 public
  function Add(const Name: String; const Data: Pointer; const Service: TStorageService): Boolean;
  function Lookup(const Name: String): PStorageItem;
  procedure Remove(const Name: String);
  function GetData(const Name: String): Pointer;
  procedure IncData(const Name: String; const IncDelta: Longint);
  procedure Dump;
 end;

var
 GlobalStorage: PStorage;

implementation

{ TStorage }

constructor TStorage.Clone(const Source: PStorage);
 procedure DoClone(const Item: PStorageItem); far;
  var
   Data: Pointer;
  begin
   if @Item^.Service = nil then
    Add(Item^.Name^, Item^.Data, nil)
   else
    begin
     Data:=Item^.Service(saClone, Item^.Data);

     if Data <> nil then
      Add(Item^.Name^, Data, Item^.Service);
    end;
  end;
 begin
  inherited Init(Source^.Count, $10);

  Source^.ForEach(@DoClone);
 end;

function TStorage.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PStorageItem(Item)^.Name;
 end;

procedure TStorage.FreeItem(Item: Pointer);
 var
  I: PStorageItem absolute Item;
 begin
  if I <> nil then
   begin
    {$IFDEF DEBUGSTORAGE}
    Write(#13, 'st.FreeItem: ', I^.Name^, ' - ', HexPtr(I^.Data), ' - ', HexPtr(@I^.Service), ':');
    {$ENDIF}

    if @I^.Service <> nil then
     I^.Service(saDestroy, I^.Data);

    {$IFDEF DEBUGSTORAGE}
    WriteLn(' done');
    {$ENDIF}

    DisposeStr(I^.Name);

    Dispose(I);
   end;
 end;

destructor TStorage.Done;
 begin
  inherited Done;
 end;

{ public methods }

function TStorage.Add(const Name: String; const Data: Pointer; const Service: TStorageService): Boolean;
 var
  Index: xInteger;
  Item: PStorageItem;
 begin
  if Name = '' then
   Add:=False
  else
   begin
    if Search(@Name, Index) then
     begin
      Item:=At(Index);

      if @Item^.Service <> nil then
       Item^.Service(saDestroy, Item^.Data);

      Item^.Data:=Data;
      Item^.Service:=Service;
     end
    else
     begin
      New(Item);

      Item^.Name:=NewStr(Name);
      Item^.Data:=Data;
      Item^.Service:=Service;

      AtInsert(Index, Item);
     end;

    Add:=True;
   end;
 end;

function TStorage.Lookup(const Name: String): PStorageItem;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Lookup:=At(Index)
  else
   Lookup:=nil;
 end;

procedure TStorage.Remove(const Name: String);
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   AtFree(Index);
 end;

function TStorage.GetData(const Name: String): Pointer;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   GetData:=PStorageItem(At(Index))^.Data
  else
   GetData:=nil;
 end;

procedure TStorage.IncData(const Name: String; const IncDelta: Longint);
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Inc(Longint(PStorageItem(At(Index))^.Data), IncDelta)
  else
   Add(Name, Pointer(IncDelta), nil);
 end;

procedure TStorage.Dump;
 procedure DoDump(const Item: PStorageItem); far;
  var
   S: String;
   P: PString;
  begin
   S:=Item^.Name^ + ': ';

   if @Item^.Service = nil then
    S:=S + Long2Str(Longint(Item^.Data))
   else
    begin
     P:=Item^.Service(saInfo, Item^.Data);

     if P = nil then
      S:=S + Long2Str(Longint(Item^.Data)) + ' <no info>'
     else
      begin
       S:=S + P^;

       DisposeStr(P);
      end;
    end;

   LogWrite('~', S);
  end;
 begin
  ForEach(@DoDump);
 end;

end.
