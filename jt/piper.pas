library Piper;

{
  pаз, два, тpи, четыpе...

  все эти pазговоpчики: "ну как там дела?"
  вчеpа, мол, погода хоpошая была
  а новый пpезидент самбо обожает
  по телеку сказали - свет подоpожает

  а я вот день pождения не буду спpавлять,
  [you know]

  [you know]

  песни о том, как повезло невесте
  по ушам мне ездили pаз эдак двести
  а еще какая-то Земфиpа тpахает мне мозги
  с ночи до утpа

  я вот день pождения не буду спpавлять,
  [you know]
}

uses
     Objects,
     Wizard,

     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     jtMHLcmn,

     PiperCmn,
     PiperPst,
     PiperTxt,
     PiperAPI;

const
 PiperName                              = 'Piper';
 PiperVersion                           = 1;

 PiperPlugin            : Pointer       = nil;

 CurrentPiper           : PPiper        = nil;

{ CheckName }

procedure CheckName(var Block: TPipeCheckNameBlock);
 var
  Index: xInteger;
 begin
  StUpcaseEx(Block.Name^);

  if not Pipers^.Search(Block.Name, Index) then
   jt.linker.Error(Block.Linker, 'reference to undefined piper "' + Block.Name^ + '"');
 end;

{ CreateMessage }

procedure CreateMessage(var Block: TPipeCreateMessageBlock);
 var
  Index: xInteger;
 begin
  Block.Ok:=Pipers^.Search(Block.Name, Index);

  if Block.Ok then
   Block.msg:=PPiper(Pipers^.At(Index))^.Create;
 end;

{ ThrowOutMessage }

procedure ThrowOutMessage(var Block: TPipeThrowOutMessageBlock);
 var
  Index: xInteger;
 begin
  if Pipers^.Search(Block.Name, Index) then
   PPiper(Pipers^.At(Index))^.ThrowOut(Block.msg);

  jt.msg.Destroy(Block.msg);
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, PiperName, PiperVersion);

  PiperPlugin:=Plugin;

  PluginSetup:=True;

  Pipers:=New(PPipers, Init($10, $10));
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  Dispose(Pipers, Done);
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = pipecCreateMessage then CreateMessage(PPipeCreateMessageBlock(Param)^) else
  if Command = pipecThrowOutMessage then ThrowOutMessage(PPipeThrowOutMessageBlock(Param)^) else
  if Command = pipecCheckName then CheckName(PPipeCheckNameBlock(Param)^) else
  if Command = jtpcPluginSectionEnd then
   if CurrentPiper <> nil then
    CurrentPiper^.Valid(Pointer(Param));
 end;

{ PluginHandleConfigSwitch }

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
 var
  S, Name: String;
  Index: xInteger;
 begin
  if Keyword = 'PIPER' then
   begin
    if CurrentPiper <> nil then
     CurrentPiper^.Valid(Linker);

    S:=jt.linker.ParseWord(Linker, Value);

    Name:=jt.linker.ParseStringToken(Linker, Value);

    if Name = '' then
     jt.linker.Error(Linker, 'so strange to use empty name, yea?');

    StUpcaseEx(Name);

    if Pipers^.Search(@Name, Index) then
     jt.linker.Error(Linker, 'duplicate piper "' + Name + '"');

    StUpcaseEx(S);

    if S = 'NULL' then CurrentPiper:=New(PNullPiper, Init(Name)) else
    if S = 'POST' then CurrentPiper:=New(PPostPiper, Init(Name)) else
    if S = 'TEXT' then CurrentPiper:=New(PTextPiper, Init(Name)) else
     jt.linker.Error(Linker, 'unknown piper type "' + S + '" specified');

    Pipers^.AtInsert(Index, CurrentPiper);
   end
  else
   if CurrentPiper = nil then
    jt.linker.Error(Linker, 'PIPER switch expected')
   else
    CurrentPiper^.HandleConfigSwitch(Keyword, Value, Linker);
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleConfigSwitch;

begin
 Assign(Output, '');
 Rewrite(Output);
end.