library H;

uses
     PlugAPI,
     PlugSIDE,

     Objects,
     Strings,

     ScanAPI,
     TossAPI,

     Thunks;

type
 TReplace = record
    SearchFor, ReplaceTo:char;
    end;
 PReplace=^TReplace;

 PReplaces = ^TReplaces;
 TReplaces = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 public
  procedure Add(const AItem: TReplace);
 end;

const
 Replaces:PReplaces = nil;
{ ProcessStream }

procedure TReplaces.FreeItem(Item: Pointer);
 begin
  Dispose(PReplace(Item));
 end;

procedure TReplaces.Add(const AItem: TReplace);
 var
  Item: PReplace;
 begin
  New(Item);

  Item^:=AItem;

  Insert(Item);
 end;


procedure ProcessStream(const Stream: PStream);
 const
  BufferSize = $1000;
 var
  Buffer, BufferAnchor, H: PChar;
  Size, Anchor, i: Longint;
  Replaced: Boolean;
  r:TReplace;
 begin
  GetMem(Buffer, BufferSize + 1);

  for i:=0 to Replaces^.Count-1 do
  begin
    r:=TReplace(Replaces^.At(i)^);

    Stream^.Seek(0);

    repeat
    Anchor:=Stream^.GetPos;

    Size:=Stream^.GetSize - Anchor;

    if Size > BufferSize then
        Size:=BufferSize;

    if Size > 0 then
        begin
        Stream^.Read(Buffer[0], Size);

        Buffer[Size]:=#0;

        BufferAnchor:=Buffer;

        Replaced:=False;

        repeat
        H:=StrScan(BufferAnchor, r.SearchFor);

        if H <> nil then
        begin
            H[0]:=r.ReplaceTo;

            BufferAnchor:=H + 1;

            Replaced:=True;
        end;
        until H = nil;

        if Replaced then
        begin
        Stream^.Seek(Anchor);

        Stream^.Write(Buffer[0], Size);

        Stream^.Seek(Anchor + Size);
        end;
        end;
    until Size = 0;
  end;

  FreeMem(Buffer, BufferSize + 1);
 end;

{ ProcessMessageHeader }

procedure ProcessMessageHeader(const msg: Pointer);
 function Fix(const AString: PString): String;
  var
   S: String;
   K: Byte;
   i:longint;
   r:TReplace;
  begin
   if AString = nil then
    Fix:=''
   else
    begin
     S:=AString^;
     for i:=0 to Replaces^.Count-1 do
     begin
        r:=TReplace(Replaces^.At(i)^);

        for K:=1 to Length(S) do
        if S[K] = r.SearchFor then
        S[K]:=r.ReplaceTo;
     end;

     Fix:=S;
    end;
  end;
 begin
  jt.msg.SetFromName(msg, Fix(jt.msg.GetFromName(msg)));
  jt.msg.SetToName(msg, Fix(jt.msg.GetToName(msg)));
  jt.msg.SetSubject(msg, Fix(jt.msg.GetSubject(msg)));
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, 'H', 2);

  Replaces:=New(PReplaces, Init($10, $10));

  PluginSetup:=True;

  RegisterScannerCallback(Plugin, saMessageScanGeneral);
  RegisterTosserCallback(Plugin, taMessageTossGeneral);
 end;

{ TossGeneral }

procedure TossGeneral(const Block: TTossMessageBlock);
 var
  Stream: PStreamThunk;
 begin
  if Longint(jt.st.Get(jt.msg.st(Block.msg), 'Source')) = tsLocalInbound then
   begin
    Stream:=New(PStreamThunk, Init(jt.msg.GetText(Block.msg), jt.StreamLinker, False));

    ProcessStream(Stream);

    ProcessMessageHeader(Block.msg);

    Dispose(Stream, Done);
   end;
 end;

{ ScanGeneral }

procedure ScanGeneral(const Block: TScanMessageBlock);
 var
  Stream: PStreamThunk;
 begin
  Stream:=New(PStreamThunk, Init(jt.msg.GetText(Block.msg), jt.StreamLinker, False));

  ProcessStream(Stream);

  ProcessMessageHeader(Block.msg);

  Dispose(Stream, Done);
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  DisposeTosserCallbacks;
  DisposeScannerCallbacks;
 end;

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
var SearchFor, ReplaceTo:byte;
    tmp:string;
    r:TReplace;
begin
  if (KeyWord = 'REPLACE') then
  begin
     tmp:=jt.linker.ParseWord(Linker, Value);
     r.SearchFor:=chr(jt.linker.ParseNumber(Linker, tmp));

     tmp:=jt.linker.ParseWord(Linker, Value);
     r.ReplaceTo:=chr(jt.linker.ParseNumber(Linker, tmp));

     Replaces^.Add(r);
  end
  else
     jt.linker.Error(Linker, 'syntax error');

end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = tcMessageTossGeneral then TossGeneral(PTossMessageBlock(Param)^) else
  if Command = scMessageScanGeneral then ScanGeneral(PScanMessageBlock(Param)^);
 end;

exports
 PluginSetup,
 PluginShutdown,
 PluginHandleConfigSwitch,
 PluginHandleCommand;

begin
end.