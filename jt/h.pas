library H;

uses
     PlugAPI,
     PlugSIDE,

     Objects,
     Strings,

     ScanAPI,
     TossAPI,

     Thunks;

const
 SearchFor      = #141; { // russian H }
 ReplaceTo      = #72;  { // english H }

{ ProcessStream }

procedure ProcessStream(const Stream: PStream);
 const
  BufferSize = $1000;
 var
  Buffer, BufferAnchor, H: PChar;
  Size, Anchor: Longint;
  Replaced: Boolean;
 begin
  GetMem(Buffer, BufferSize + 1);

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
      H:=StrScan(BufferAnchor, SearchFor);

      if H <> nil then
       begin
        H[0]:=ReplaceTo;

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

  FreeMem(Buffer, BufferSize + 1);
 end;

{ ProcessMessageHeader }

procedure ProcessMessageHeader(const msg: Pointer);
 function Fix(const AString: PString): String;
  var
   S: String;
   K: Byte;
  begin
   if AString = nil then
    Fix:=''
   else
    begin
     S:=AString^;

     for K:=1 to Length(S) do
      if S[K] = SearchFor then
       S[K]:=ReplaceTo;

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

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = tcMessageTossGeneral then TossGeneral(PTossMessageBlock(Param)^) else
  if Command = scMessageScanGeneral then ScanGeneral(PScanMessageBlock(Param)^);
 end;

exports
 PluginSetup,
 PluginShutdown,
 PluginHandleCommand;

begin
end.