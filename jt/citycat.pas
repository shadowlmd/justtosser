library CityCat;

uses
     Objects,

     PlugAPI,
     PlugSIDE,

     TossAPI,

     Wizard,

     jtMHLcmn,

     CityCmn,
     CityTV;

const
 CityCatVersion                                 = 1;

 CityCatPlugin                  : Pointer       = nil;

 cccPerform                                     = $1000;

{ TossBase }

procedure TossBase(var tmb: TTossMessageBlock);
 begin
  if jt.area.GetName(tmb.Area)^ = CityCatTVArea then
   CityCatTVRun:=True;
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, CityCatName, CityCatVersion);

  CityCatPlugin:=Plugin;

  PluginSetup:=True;

  Channels:=New(PCollection, Init($10, $10));
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
  RegisterTosserCallback(CityCatPlugin, taMessageTossBaseLast);

  jt.EnqueueCommand(CityCatPlugin, cccPerform, 0, cwAfterToss);
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  Dispose(Channels, Done);

  DisposeTosserCallbacks;
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = tcMessageTossBaseLast then TossBase(PTossMessageBlock(Param)^) else
  if Command = cccPerform then
   if CityCatTVRun then
    ScanTV
   else else
  if Command = jtpcPluginSectionEnd then
   if CityCatTVTarget = '' then
    jt.linker.Error(Pointer(Param), 'TARGET switch must be specified')
   else
    if Channels^.Count = 0 then
     jt.linker.Error(Pointer(Param), 'at least one CHANNEL must be defined');
 end;

{ PluginHandleConfigSwitch }

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
 procedure ParseChannel;
  var
   Enabled: Boolean;
   ID, Name, ShortName: String;
  function CheckDupe(const Channel: PChannel): Boolean; far;
   begin
    CheckDupe:=StUpcase(Channel^.ID^) = StUpcase(ID);
   end;
  begin
   if not (Value[1] in ['+', '-']) then
    jt.linker.Error(Linker, '+/- expected');

   Enabled:=Value[1] = '+';

   Delete(Value, 1, 1);

   TrimEx(Value);

   ID:=jt.linker.ParseStringToken(Linker, Value);
   Name:=jt.linker.ParseStringToken(Linker, Value);
   ShortName:=jt.linker.ParseStringToken(Linker, Value);

   if (ID = '') or (Name = '') or (ShortName = '') then
    jt.linker.Error(Linker, 'syntax error');

   if Channels^.FirstThat(@CheckDupe) <> nil then
    jt.linker.Error(Linker, 'duplicate id');

   Channels^.Insert(New(PChannel, Init(Enabled, ID, Name, ShortName)));
  end;
 begin
  if Keyword = 'TARGET' then CityCatTVTarget:=jt.linker.ParseStringToken(Linker, Value) else
  if Keyword = 'CHANNEL' then ParseChannel else
  if Keyword = 'DIVIDER' then else
  if Keyword = 'PRODUCEANYWAY' then ProduceAnyway:=jt.linker.ParseBoolean(Linker, Value) else
   jt.linker.Error(Linker, 'syntax error');
 end;

{ PluginHandleCmdlineSwitch }

function PluginHandleCmdlineSwitch(Switch: String): Boolean; export;
 begin
  StUpcaseEx(Switch);

  PluginHandleCmdlineSwitch:=True;

  if Switch = 'CITYCATSCANTV' then CityCatTVRun:=True else
   PluginHandleCmdlineSwitch:=False;
 end;

{ PluginShowHelp }

procedure PluginShowHelp; export;
 begin
  jt.PrintStr(' CITYCATSCANTV    force ru.list.citycat.tv.all scanning'#13#10);
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleConfigSwitch,
 PluginHandleCmdlineSwitch,
 PluginShowHelp;

begin
 Assign(Output, '');
 Rewrite(Output);
end.
