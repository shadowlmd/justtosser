library Recoder;

uses
     Objects,

     PlugAPI,
     PlugSIDE,

     RStream,

     Strings,

     Thunks,

     Dos,

     ccAPI,

     Wizard;

const
 RecoderPlugin         : Pointer           = nil;

 Tables                : PSortedCollection = nil;

 flForce                                   = $0001;
 flHeader                                  = $0002;

type
 PByte = ^Byte;

 PRecode = ^TRecode;
 TRecode = object(TccAction)
  msg_, TableName_, Flags_: Pointer;

  constructor Init(const Tokenizer, Actions: Pointer; var Atom: Pointer);
  function Execute(const Data: Pointer): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 PTableRecord = ^TTableRecord;
 TTableRecord = object(TObject)
  Source, Replace: PByte;

  constructor Init(const ASource, AReplace: Byte);
  destructor Done; virtual;
 end;

 PTable = ^TTable;
 TTable = object(TSortedCollection)
  Name: PString;

  constructor Init(const AName: String);
  destructor  Done; virtual;

  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 end;

 PTables = ^TTables;
 TTables = object(TSortedCollection)

  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 end;

{ LoadTable }

function LoadTable(const TableName: String; var Table: PTable; var rc: String): Boolean;
 function StrToByte(const S: String; var B: Byte): Boolean;
  var
   Code: Longint;
  begin
   Val(S, B, Code);

   StrToByte:=(Code = 0);
  end;
 var
  F: Text;
  S: String;
  TableRecord: PTableRecord;
  Source, Replace: String;
  lSource, lReplace: Byte;
  Line, Count: Longint;
 begin
  LoadTable:=False;

  InOutRes:=0;

  Table:=New(PTable, Init(TableName));

  Assign(F, TableName);
  Reset(F);

  if IOResult <> 0 then
   begin
    rc:='Cannot open table "' + TableName + '"';

    Exit;
   end;

  Line:=0;

  while not EOF(F) do
   begin
    Inc(Line);

    readln(F, S);

    if Pos(';', S) > 0 then Delete(S, Pos(';', S), Length(S));
    if Pos('#', S) > 0 then Delete(S, Pos('#', S), Length(S));

    TrimEx(S);

    if Length(S) = 0 then continue;

    ReplaceEx(S, '0X', '$');

    Source:=ExtractWord(1, S, [' ']);

    if Length(Source) in [1..3] then else
     begin
      rc:='Don''t know how to interpret "SourceChar" in line ' + Long2Str(Line);

      Exit;
     end;

    if not StrToByte(Source, lSource) then
     begin
      rc:='Don''t know how to interpret "SourceChar" in line ' + Long2Str(Line);

      Exit;
     end;

    Replace:=ExtractWord(2, S, [' ']);

    if Length(Replace) in [1..3] then else
     begin
      rc:='Don''t know how to interpret "ReplaceChar" in line ' + Long2Str(Line);

      Exit;
     end;

    if not StrToByte(Replace, lReplace) then
     begin
      rc:='Don''t know how to interpret "ReplaceChar" in line ' + Long2Str(Line);

      Exit;
     end;

    TableRecord:=New(PTableRecord, Init(lSource, lReplace));
    if Table^.IndexOf(TableRecord) = -1 then
     Table^.Insert(TableRecord)
    else
    begin
     rc:='Duplicate char in line ' + Long2Str(Line);

     Dispose(TableRecord, Done);

     Exit;
    end;
   end;

  Close(F);

  LoadTable:=True;

  Tables^.Insert(Table);
 end;

{ TTableRecord }

constructor TTableRecord.Init(const ASource, AReplace: Byte);
 begin
  inherited Init;

  New(Source);
  New(Replace);

  Source^:=ASource;
  Replace^:=AReplace;
 end;

destructor TTableRecord.Done;
 begin
  Dispose(Source);
  Dispose(Replace);

  inherited Done;
 end;

{ TTable }

constructor TTable.Init(const AName: String);
 begin
  inherited Init($10, $10);

  Name:=NewStr(AName);
 end;

destructor TTable.Done;
 begin
  DisposeStr(Name);

  inherited Done;
 end;

function TTable.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PByte absolute Key1;
  K2: PByte absolute Key2;
 begin
  if K1^ < K2^ then Compare:=-1 else
   if K1^ > K2^ then Compare:=1 else
    Compare:=0;
 end;

function TTable.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PTableRecord(Item)^.Source;
 end;

{ TTables }

function TTables.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PString absolute Key1;
  K2: PString absolute Key2;
 begin
  if K1^ < K2^ then Compare:=-1 else
   if K1^ > K2^ then Compare:=1 else
    Compare:=0;
 end;

function TTables.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PTable(Item)^.Name;
 end;

{ TRecode }

constructor TRecode.Init(const Tokenizer, Actions: Pointer; var Atom: Pointer);
 begin
  inherited Init('RECODE', Actions, Atom);

  cc.TokenizerNext(Tokenizer, [tmOpenBracket]);

  msg_:=cc.ParseNumberExpression(Tokenizer, Actions, True, []);

  cc.TokenizerNext(Tokenizer, [tmComma]);

  TableName_:=cc.ParseStringExpression(Tokenizer, Actions, True);

  cc.TokenizerNext(Tokenizer, [tmComma]);

  Flags_:=cc.ParseNumberExpression(Tokenizer, Actions, True, []);

  cc.TokenizerNext(Tokenizer, [tmCloseBracket]);
 end;

function TRecode.Execute(const Data: Pointer): TExecuteResult;
 const
  BufferSize = 16384;
 var
  msg: Pointer;
  TableName: String;
  Table: PTable;
  rc: String;
  Buffer: PChar;
  Size, I, Index, Anchor, Flags: Longint;
  Stream: PStreamThunk;
  Recoded: Boolean;
 procedure RecodeHeader;
  function RecodeStr(var S: String): Boolean;
   var
    I: Longint;
   begin
    for I:=1 to Length(S) do
     if Table^.Search(@Char(S[I]), Index) then
      begin
       S[I]:=Char(PTableRecord(Table^.At(Index))^.Replace^);
       RecodeStr:=True;
      end;
   end;
  var
   FromName, ToName, Subject: String;
  begin
   with jt.msg do
    begin
     GetPStringEx(GetFromName(msg), FromName);
     GetPStringEx(GetToName(msg), ToName);
     GetPStringEx(GetSubject(msg), Subject);

     if RecodeStr(FromName) then SetFromName(msg, FromName);
     if RecodeStr(ToName) then SetFromName(msg, ToName);
     if RecodeStr(Subject) then SetFromName(msg, Subject);
    end;
  end;
 begin
  Execute:=erOk;

  cc.ExpressionGet(msg_, Data, msg);

  cc.ExpressionGet(Flags_, Data, Flags);

  if LongBool(jt.st.Get(jt.msg.st(msg), 'Recoded')) and (Flags and flForce = 0) then
   Exit;

  cc.ExpressionGet(TableName_, Data, TableName);

  TableName:=stUpcase(FExpand(TableName));

  if Tables^.Search(NewStr(TableName), Index) then Table:=Tables^.At(Index) else
   if not LoadTable(TableName, Table, rc) then
    begin
     Dispose(Table, Done);

     jt.Logwrite('R', rc);

     Exit;
    end;

  if Flags and flHeader <> 0 then
   RecodeHeader;

  GetMem(Buffer, BufferSize + 1);

  Stream:=New(PStreamThunk, Init(jt.msg.GetText(msg), jt.StreamLinker, False));

  Stream^.Seek(0);

  repeat
   Recoded:=False;

   Anchor:=Stream^.GetPos;

   Size:=Stream^.GetSize - Stream^.GetPos;

   if Size > BufferSize then Size:=BufferSize;

   if Size = 0 then break;

   Stream^.Read(Buffer[0], Size);

   for I:=0 to Size - 1 do
    if Table^.Search(PChar(@Buffer[I]), Index) then
     begin
      Buffer[I]:=Char(PTableRecord(Table^.At(Index))^.Replace^);
      Recoded:=True;
     end;

   if Recoded then
    begin
     Stream^.Seek(Anchor);

     Stream^.Write(Buffer[0], Size);

     Stream^.Seek(Anchor + Size);
    end;
  until Size = 0;

  jt.st.Add(jt.msg.st(msg), 'Recoded', Pointer(1), nil);

  Dispose(Stream, Done);

  FreeMem(Buffer, BufferSize + 1);
 end;

destructor TRecode.Done;
 begin
  cc.DisposeObject(msg_);
  cc.DisposeObject(TableName_);
  cc.DisposeObject(Flags_);

  inherited Done;
 end;

{ Recode }

function RecodeCreator(const ATokenizer, AActions: Pointer): Pointer; export;
 var
  Atom: Pointer;
  Recode: PRecode;
 begin
  New(Recode, Init(ATokenizer, AActions, Atom));

  RecodeCreator:=Atom;
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, 'Recoder', 2);

  RecoderPlugin:=Plugin;

  PluginSetup:=True;

  InitCCAPI;

  if not ccAvailable then
   jt.linker.Error(jt.linker.Stub, 'recoder.dll requires cc.dll loaded');

  cc.AddAction(nil, 'RECODE', RecodeCreator);
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
  Tables:=New(PTables, Init($10, $10));
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  Dispose(Tables, Done);
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown;

begin
 Assign(Output, '');
 Rewrite(Output);
end.
