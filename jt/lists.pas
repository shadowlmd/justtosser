unit Lists;

interface
uses
     Objects,

     Wizard,

     Cfg,

     ListEx,

     PlugSIDE,

     HostAPI;

type
 PList = ^TList;
 TList = object(TStringCollection)
  FName: PString;

  constructor Init(const AFName: String);
  destructor Done; virtual;
 public
  procedure Add(S: String);
  procedure Remove(S: String);
  function Lookup(const S: String): PString;
  procedure Expand;
  procedure Flush;
 private
  procedure TransformString(var S: String);
 end;

var
 ExportList     : PList;
 ImportList     : PList;

procedure liInit;
procedure liDone;

implementation
uses
     PlugAPI,
     Restrict,

     Config;

{ TList }

constructor TList.Init(const AFName: String);
 var
  F: Text;
  S: String;
 begin
  inherited Init($10, $10);

  FName:=NewStr(AFName);

  if FName <> nil then
   begin
    if IOResult <> 0 then;

    Assign(F, FName^);

    Reset(F);

    if IOResult = 0 then
     begin
      while not Eof(F) do
       begin
        ReadLn(F, S);

        TransformString(S);

        if (S <> '') and (Lookup(S) = nil) then
         Insert(NewStr(S));
       end;

      Close(F);
      if IOResult <> 0 then;

      Erase(F);
      if IOResult <> 0 then;
     end;
   end;
 end;

destructor TList.Done;
 begin
  Flush;

  DisposeStr(FName);

  inherited Done;
 end;

{ public methods }

procedure TList.Add(S: String);
 var
  Index: xInteger;
 begin
  TransformString(S);

  if not Search(@S, Index) then
   AtInsert(Index, NewStr(S));
 end;

procedure TList.Remove(S: String);
 var
  Index: xInteger;
 begin
  TransformString(S);

  if Search(@S, Index) then
   AtFree(Index);
 end;

function TList.Lookup(const S: String): PString;
 var
  Index: xInteger;
 begin
  if Search(@S, Index) then
   Lookup:=At(Index)
  else
   Lookup:=nil;
 end;

procedure TList.Expand;
 function LookupWildcard(const S: PString): Boolean; far;
  begin
   LookupWildcard:=(S <> nil) and IsWildcard(S^);
  end;
 var
  Wildcard: PString;
 procedure AddWildcardArea(const Area: PArea); far;
  begin
   if CheckWildcard(Area^.Name^, Wildcard^) then
    Add(Area^.Name^);
  end;
 begin
  Wildcard:=FirstThat(@LookupWildcard);

  while Wildcard <> nil do
   begin
    Areas^.ForEach(@AddWildcardArea);

    Free(Wildcard);

    Wildcard:=FirstThat(@LookupWildcard);
   end;
 end;

procedure TList.Flush;
 var
  F: Text;
 procedure WriteItem(const Item: PString); far;
  begin
   if Item <> nil then
    WriteLn(F, Item^);
  end;
 begin
  if FName <> nil then
   begin
    Assign(F, FName^);

    if Count > 0 then
     begin
      Append(F);

      if IOResult<>0 then
         ReWrite(F)
      else
         WriteLn(F);

      if IOResult=0 then
       begin
        ForEach(@WriteItem);

        Close(F);
        if IOResult <> 0 then;
       end;
     end;
   end;
 end;

{ private methods }

procedure TList.TransformString(var S: String);
 var
  K: Byte;
 begin
  if Pos(#9, S) > 0 then
   ReplaceChar(S, #9, ' ');

  TrimEx(S);

  K:=Pos(' ', S);

  if K <> 0 then
   S:=Copy(S, 1, K - 1);

  StUpcaseEx(S);
 end;

{ liInit }

procedure liInit;
 begin
  ImportList:=New(PList, Init(GetPString(Configuration.ImportList)));
  ExportList:=New(PList, Init(GetPString(Configuration.ExportList)));

  ImportList^.Expand;
  ExportList^.Expand;
 end;

{ liDone }

procedure liDone;
 begin
  Dispose(ExportList, Done);
  Dispose(ImportList, Done);
 end;

end.