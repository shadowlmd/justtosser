unit LinkerEx;

interface
uses
     Objects,
     Strings,

     Wizard,

     jtMTask,

     jtMHLcmn,

     PlugSIDE,

     Common;

type
 TLinkerExMode = (lemSingle, lemMultiple);

 PLinkerEx = ^TLinkerEx;
 TLinkerEx = object(TObject)
  function Eof: Boolean; virtual;
  procedure GetLine(var S: String); virtual;
  procedure PutLine(const S: String); virtual;
  procedure Reset; virtual;

  function GetFName: String; virtual;

  procedure Exchange; virtual;
 end;
{
 PLinkerExHard = ^TLinkerExHard;
 TLinkerExHard = object(TLinkerEx)
  constructor InitSingle(const AFName: String);
  constructor InitMultiple(const AFName, ATempFName, AOldFName: String);
  destructor Done; virtual;

  function Eof: Boolean; virtual;
  procedure GetLine(var S: String); virtual;
  procedure PutLine(const S: String); virtual;
  procedure Reset; virtual;

  function GetFName: String; virtual;

  procedure Exchange; virtual;
 private
  FName, TempFName, OldFName: PString;
  FNameLink: PMessageBaseStream;
  InCache, OutCache: PStrings;
  InLines: Longint;
  Mode: TLinkerExMode;
  NeedExchange: Boolean;

  procedure CacheStream(var Stream, Cache: PMessageBaseStream);
 end;
}
 PLinkerExSimple = ^TLinkerExSimple;
 TLinkerExSimple = object(TLinkerEx)
  constructor InitSingle(const AFName: String);
  constructor InitMultiple(const AFName, ATempFName, AOldFName: String);
  destructor Done; virtual;

  function Eof: Boolean; virtual;
  procedure GetLine(var S: String); virtual;
  procedure PutLine(const S: String); virtual;
  procedure Reset; virtual;

  function GetFName: String; virtual;

  procedure Exchange; virtual;
 private
  FName, TempFName, OldFName: PString;
  FNameLink: Text;
  InCache, OutCache: PStrings;
  InLines: Longint;
  Mode: TLinkerExMode;
  NeedExchange: Boolean;
 end;

implementation

{ TLinkerEx }

function TLinkerEx.Eof: Boolean;
 begin
  Abstract;
 end;

procedure TLinkerEx.GetLine(var S: String);
 begin
  Abstract;
 end;

procedure TLinkerEx.PutLine(const S: String);
 begin
  Abstract;
 end;

function TLinkerEx.GetFName: String;
 begin
  Abstract;
 end;

procedure TLinkerEx.Exchange;
 begin
  Abstract;
 end;

procedure TLinkerEx.Reset;
 begin
  Abstract;
 end;

{ TLinkerExHard }
{
constructor TLinkerExHard.InitSingle(const AFName: String);
 var
  Cache: PMessageBaseStream;
  vmb: PVirtualMessageBase;
  Buffer: array[0..255] of Char;
 begin
  inherited Init;

  FName:=NewStr(AFName);

  FNameLink:=CreateMessageBaseFileStream(FName^, smOpen or smDenyWrite);

  if FNameLink^.Status <> smOk then
   Fatal('!', 'Unable to open ' + FName^ + ', rc=#' + Long2Str(FNameLink^.Status));

  CacheStream(FNameLink, Cache);

  vmb:=New(PVirtualMessageBase, InitDirect(
      CreateRemoteMessageBaseStreamThunk(@skmhlapiGatewayMHL,
                                         Cache,
                                         @DefaultGatewayMHL,
                                         True)));

  InCache:=New(PStrings, Init($0, $1000));

  while not vmb^.EndOfMessage do
   begin
    vmb^.GetStringPChar(Buffer, SizeOf(Buffer));

    InCache^.Insert(NewStr(StrPas(Buffer)));
   end;

  Dispose(vmb, Done);

  Mode:=lemSingle;
 end;

constructor TLinkerExHard.InitMultiple(const AFName, ATempFName, AOldFName: String);
 begin
  InitSingle(AFName);

  TempFName:=NewStr(ATempFName);
  OldFName:=NewStr(AOldFName);

  OutCache:=New(PStrings, Init($0, $1000));

  Mode:=lemMultiple;
 end;

destructor TLinkerExHard.Done;
 var
  TempFNameLink, Stream: PMessageBaseStream;
 procedure WriteOutCache(const S: PString); far;
  const
   CRLF: packed array[1..2] of Char = (#13, #10);
  begin
   if S <> nil then
    Stream^.Write(S^[1], Length(S^));

   Stream^.Write(CRLF, SizeOf(CRLF));
  end;
 var
  F: Text;
 begin
  Dispose(InCache, Done);

  Dispose(FNameLink, done);

  if Mode = lemMultiple then
   begin
    if NeedExchange then
     begin
      TempFNameLink:=CreateMessageBaseFileStream(TempFName^, smCreate or smDenyWrite);

      if TempFNameLink^.Status <> smOk then
       Fatal('!', 'Unable to create ' + FName^ + ', rc=#' + Long2Str(TempFNameLink^.Status) + ', some data lost?');

      Stream:=CreateMessageBaseMemoryStream(64 * 1024);

      OutCache^.ForEach(@WriteOutCache);

      Stream^.Seek(0);

      TempFNameLink^.CopyFrom(Stream^, Stream^.GetSize);

      Dispose(Stream, Done);

      Dispose(TempFNameLink, Done);


      EraseFile(OldFName^);

      if IOResult <> 0 then;

      Assign(F, FName^);

      Rename(F, OldFName^);

      if IOResult <> 0 then
       WriteFatal('?', 'failed to rename ' + FName^ + ' to ' + OldFName^);

      Assign(F, TempFName^);

      Rename(F, FName^);

      if IOResult <> 0 then
       WriteFatal('?', 'failed to rename ' + TempFName^ + ' to ' + FName^);
     end;

    Dispose(OutCache, Done);

    DisposeStr(TempFName);
    DisposeStr(OldFName);
   end;

  DisposeStr(FName);

  inherited Done;
 end;

function TLinkerExHard.Eof: Boolean;
 begin
  Eof:=InLines >= InCache^.Count;
 end;

procedure TLinkerExHard.GetLine(var S: String);
 begin
  GetPStringEx(InCache^.At(InLines), S);

  Inc(InLines);
 end;

procedure TLinkerExHard.PutLine(const S: String);
 begin
  OutCache^.Insert(NewStr(S));
 end;

procedure TLinkerExHard.Reset;
 begin
  InLines:=0;
 end;

function TLinkerExHard.GetFName: String;
 begin
  GetFName:=FName^;
 end;

procedure TLinkerExHard.Exchange;
 begin
  NeedExchange:=True;
 end;
}
{ private methods }
{
procedure TLinkerExHard.CacheStream(var Stream, Cache: PMessageBaseStream);
 begin
  Cache:=CreateMessageBaseMemoryStream(Stream^.GetSize);

  Cache^.CopyFrom(Stream^, Stream^.GetSize);

  Cache^.Seek(0);
 end;
}
{ TLinkerExSimple }

constructor TLinkerExSimple.InitSingle(const AFName: String);
 var
  S: String;
 begin
  inherited Init;

  FName:=NewStr(AFName);

  if IOResult <> 0 then;

  Assign(FNameLink, AFName);

  System.Reset(FNameLink);

  if InOutRes <> 0 then
   Fatal('!', 'Unable to open ' + FName^ + ', rc=#' + Long2Str(IOResult));

  InCache:=New(PStrings, Init($1000, $1000));

  while not System.Eof(FNameLink) do
   begin
    ReadLn(FNameLink, S);

    InCache^.Insert(NewStr(S));
   end;

  Mode:=lemSingle;
 end;

constructor TLinkerExSimple.InitMultiple(const AFName, ATempFName, AOldFName: String);
 begin
  InitSingle(AFName);

  TempFName:=NewStr(ATempFName);
  OldFName:=NewStr(AOldFName);

  OutCache:=New(PStrings, Init($1000, $1000));

  Mode:=lemMultiple;
 end;

destructor TLinkerExSimple.Done;
 var
  F: Text;
 procedure WriteOutCache(const S: PString); far;
  begin
   if S = nil then
    WriteLn(F)
   else
    WriteLn(F, S^);
  end;
 begin
  Dispose(InCache, Done);

  Close(FNameLink);

  if Mode = lemMultiple then
   begin
    if NeedExchange then
     begin
      if IOResult <> 0 then;

      Assign(F, TempFName^);
      Rewrite(F);

      if InOutRes <> 0 then
       Fatal('!', 'Unable to create ' + TempFName^ + ', rc=#' + Long2Str(IOResult));

      OutCache^.ForEach(@WriteOutCache);

      if InOutRes <> 0 then
       Fatal('!', 'Unable to write ' + TempFName^ + ', rc=#' + Long2Str(IOResult));

      Close(F);

      if IOResult <> 0 then;

      EraseFile(OldFName^);

      if IOResult <> 0 then;

      Assign(F, FName^);

      Rename(F, OldFName^);

      if IOResult <> 0 then
       WriteFatal('?', 'failed to rename ' + FName^ + ' to ' + OldFName^);

      Assign(F, TempFName^);

      Rename(F, FName^);

      if IOResult <> 0 then
       WriteFatal('?', 'failed to rename ' + TempFName^ + ' to ' + FName^);
     end;

    Dispose(OutCache, Done);

    DisposeStr(TempFName);
    DisposeStr(OldFName);
   end;

  DisposeStr(FName);

  inherited Done;
 end;

function TLinkerExSimple.Eof: Boolean;
 begin
  Eof:=InLines >= InCache^.Count;
 end;

procedure TLinkerExSimple.Reset;
 begin
  InLines:=0;
 end;

procedure TLinkerExSimple.GetLine(var S: String);
 begin
  GetPStringEx(InCache^.At(InLines), S);

  Inc(InLines);
 end;

procedure TLinkerExSimple.PutLine(const S: String);
 begin
  OutCache^.Insert(NewStr(S));
 end;

function TLinkerExSimple.GetFName: String;
 begin
  GetFName:=FName^;
 end;

procedure TLinkerExSimple.Exchange;
 begin
  NeedExchange:=True;
 end;

end.