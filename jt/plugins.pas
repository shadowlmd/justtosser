unit Plugins;

interface
uses
{$IFDEF DPMI}
     WinTypes,
     WinProcs,
{$ENDIF}
{$IFDEF WIN32}
     Windows,
{$ENDIF}
{$IFDEF OS2}
     jtOS2,
{$ENDIF}

     Objects,
     Strings,

     Common,
     Debug,

     PlugAPI,
     PlugSIDE,

     Storage,

     HostAPI,

     Wizard,

     Dos;

type
 PPlugin = ^TPlugin;
 TPlugin = object(TObject)
  Handle: THandle;
  FName: PString;

  PluginSetup: TPluginSetup;
  PluginStartup: TPluginStartup;
  PluginShutdown: TPluginShutdown;
  PluginHandleCmdlineSwitch: TPluginHandleCmdlineSwitch;
  PluginHandleCommand: TPluginHandleCommand;
  PluginHandleConfigSwitch: TPluginHandleConfigSwitch;
  PluginShowHelp: TPluginShowHelp;
  PluginHandleAreaSwitch: TPluginHandleAreaSwitch;
  PluginHandleLinkSwitch: TPluginHandleLinkSwitch;
  PluginExportAreaSwitches: TPluginExportAreaSwitches;
  PluginExportLinkSwitches: TPluginExportLinkSwitches;
  PluginExportAreasHeader: TPluginExportAreasHeader;
  PluginExportLinksHeader: TPluginExportLinksHeader;

  PluginInformation: TPluginInformation;

  Storage: PStorage;

  constructor Init(const AFName: String);
  destructor Done; virtual;
 end;

 PPluginCommand = ^TPluginCommand;
 TPluginCommand = object(TObject)
  Command, Param: Longint;
  When: TCommandWhen;

  constructor Init(const ACommand, AParam: Longint; const AWhen: TCommandWhen);
  function GetPlugin: PPlugin; virtual;
 end;

 PPluginCommandDirect = ^TPluginCommandDirect;
 TPluginCommandDirect = object(TPluginCommand)
  Plugin: PPlugin;

  constructor Init(const APlugin: PPlugin; const ACommand, AParam: Longint; const AWhen: TCommandWhen);
  function GetPlugin: PPlugin; virtual;
 end;

 PPluginCommandIndirect = ^TPluginCommandIndirect;
 TPluginCommandIndirect = object(TPluginCommand)
  Plugin: PString;

  constructor Init(const APlugin: String; const ACommand, AParam: Longint; const AWhen: TCommandWhen);
  function GetPlugin: PPlugin; virtual;
  destructor Done; virtual;
 end;

const
 PluginsPool            : PCollection = nil;
 PluginsCommands        : PCollection = nil;
 PluginsLoadFirst       : PStrings    = nil;
 PluginsLoaded          : PStrings    = nil;

procedure pInit;
procedure pDone;

function pSeek(const Name: String): PPlugin;

procedure pStartup;
procedure pShutdown;

function pHandleCommands(const When: TCommandWhen): Boolean;

implementation
uses
     Reports,

     Dispatch,

     Restrict,
     ResFile,

     jtMTask,
     jtRegExp,

     Linker;

{$I plugins.inc}

{ TPlugin }

constructor TPlugin.Init(const AFName: String);
 var
  FNamePChar: PChar;
  LoadTimer, InitTimer, TotalTimer, K: Longint;
 begin
  inherited Init;

  TotalTimer:=Clock;

  LoadTimer:=TotalTimer;

  FName:=NewStr(AFName);

  GetMem(FNamePChar, Length(AFName) + 1);

  StrPCopy(FNamePChar, AFName);

  Handle:=LoadLibrary(FNamePChar);

  FreeMem(FNamePChar, Length(AFName) + 1);

  if Handle < 32 then
   Fatal('!', 'loading ' + AFName + ': error #' + Long2Str(Handle));

  InitTimer:=Clock;

  LoadTimer:=InitTimer - LoadTimer;

  @PluginSetup:=GetProcAddress(Handle, 'PluginSetup');

  if @PluginSetup = nil then
   Fatal('!', 'loading ' + AFName + ': no PluginSetup entrypoint');

  if not PluginSetup(@jt, @PluginInformation, @Self) then
   Fatal('!', 'loading ' + AFName + ': plugin has rejected us');

  if PluginInformation.Name = '' then
   Fatal('!', 'loading ' + AFName + ': invalid plugin name');

  if pSeek(PluginInformation.Name) <> nil then
   Fatal('!', 'loading ' + AFName + ': plugin with the same name already loaded');

  if PluginInformation.KernelVersion > BuildNumber then
   Fatal('!', 'loading ' + AFName + ': too old kernel version for this plugin');

  if PluginInformation.APIVersion <> APIVersion then
   Fatal('!', 'loading ' + AFName + ': API version is incompatible');

  @PluginStartup:=GetProcAddress(Handle, 'PluginStartup');
  @PluginShutdown:=GetProcAddress(Handle, 'PluginShutdown');
  @PluginHandleCmdlineSwitch:=GetProcAddress(Handle, 'PluginHandleCmdlineSwitch');
  @PluginHandleCommand:=GetProcAddress(Handle, 'PluginHandleCommand');
  @PluginHandleConfigSwitch:=GetProcAddress(Handle, 'PluginHandleConfigSwitch');
  @PluginShowHelp:=GetProcAddress(Handle, 'PluginShowHelp');
  @PluginHandleAreaSwitch:=GetProcAddress(Handle, 'PluginHandleAreaSwitch');
  @PluginHandleLinkSwitch:=GetProcAddress(Handle, 'PluginHandleLinkSwitch');
  @PluginExportAreaSwitches:=GetProcAddress(Handle, 'PluginExportAreaSwitches');
  @PluginExportLinkSwitches:=GetProcAddress(Handle, 'PluginExportLinkSwitches');
  @PluginExportAreasHeader:=GetProcAddress(Handle, 'PluginExportAreasHeader');
  @PluginExportLinksHeader:=GetProcAddress(Handle, 'PluginExportLinksHeader');

  K:=Clock;

  InitTimer:=K - InitTimer;

  TotalTimer:=K - TotalTimer;

  dbgStartup('loaded ' + JustFileName(AFName) + ' in ' + FormatTime(TotalTimer) +
                                             ' (load ' + FormatTime(LoadTimer) +
                                             ', init ' + FormatTime(InitTimer) + ')');

  Storage:=New(PStorage, Init($0, $10));
 end;

destructor TPlugin.Done;
 begin
  FreeLibrary(Handle);

  Dispose(Storage, Done);

  DisposeStr(FName);

  inherited Done;
 end;

{ TPluginCommand }

constructor TPluginCommand.Init(const ACommand, AParam: Longint; const AWhen: TCommandWhen);
 begin
  inherited Init;

  Command:=ACommand;
  Param:=AParam;

  When:=AWhen;
 end;

function TPluginCommand.GetPlugin: PPlugin;
 begin
  GetPlugin:=nil;
 end;

{ TPluginCommandDirect }

constructor TPluginCommandDirect.Init(const APlugin: PPlugin; const ACommand, AParam: Longint; const AWhen: TCommandWhen);
 begin
  inherited Init(ACommand, AParam, AWhen);

  Plugin:=APlugin;
 end;

function TPluginCommandDirect.GetPlugin: PPlugin;
 begin
  GetPlugin:=Plugin;
 end;

{ TPluginCommandIndirect }

constructor TPluginCommandIndirect.Init(const APlugin: String; const ACommand, AParam: Longint; const AWhen: TCommandWhen);
 begin
  inherited Init(ACommand, AParam, AWhen);

  Plugin:=NewStr(APlugin);
 end;

function TPluginCommandIndirect.GetPlugin: PPlugin;
 begin
  if Plugin = nil then
   GetPlugin:=nil
  else
   GetPlugin:=pSeek(Plugin^);
 end;

destructor TPluginCommandIndirect.Done;
 begin
  DisposeStr(Plugin);

  inherited Done;
 end;

{ pLoad }

procedure pLoad(const FName: String);
 var
  ShortFName, AFName: String;
  Plugin: PPlugin;
 function AlreadyLoaded(const S: PString): Boolean; far;
  begin
   AlreadyLoaded:=AFName = S^;
  end;
 begin
  AFName:=FExpand(FName);

  StUpcaseEx(AFName);

  if PluginsLoaded^.FirstThat(@AlreadyLoaded) <> nil then
   Exit;

  PluginsLoaded^.Insert(NewStr(AFName));

  ShortFName:=JustFileName(FName);

  SetTitle(ShortFName);

  Plugin:=New(PPlugin, Init(FName));

  if Plugin <> nil then
   begin
    PluginsPool^.Insert(Plugin);

    if @Plugin^.PluginHandleCommand <> nil then
     Plugin^.PluginHandleCommand(jtpcPluginLoaded, 0);
   end;
 end;

{ pInit }

procedure pInit;
 var
  PluginsDir: String;
 procedure PerformLoad(const S: PString); far;
  begin
   if Pos('\', S^) = 0 then
    pLoad(PluginsDir + S^)
   else
    pLoad(S^);
  end;
 var
  SR: SearchRec;
 begin
  PluginsPool:=New(PCollection, Init($10, $10));
  PluginsCommands:=New(PCollection, Init($10, $10));

  {$IFDEF DEVELOPING}
  PluginsDir:='E:\ENGINE\JT\OUT.' + OS + '\';
  {$ELSE}
  JTBase:=AddBackSlash(JustPathName(FExpand(ParamStr(0))));

  if GetEnv('JTPLUGINS') = '' then
   PluginsDir:=AddBackSlash(FExpand(JTBase)) + 'PLUGINS.' + OS + '\'
  else
   PluginsDir:=AddBackSlash(FExpand(GetEnv('JTPLUGINS')));
  {$ENDIF}

  InitStubLinkers;

  SetupJTAPI;

  PushTitle;

  PluginsLoadFirst^.ForEach(@PerformLoad);

  FindFirst(PluginsDir + '*.DLL', AnyFile xor Directory xor VolumeID, SR);

  while DosError = 0 do
   begin
    if SR.Attr and (Directory or VolumeID or Hidden) = 0 then
     pLoad(PluginsDir + SR.Name);

    FindNext(SR);
   end;

  FindClose(SR);

  PopTitle;

  ClearStatus;

  Dispose(PluginsLoaded, Done);
  Dispose(PluginsLoadFirst, Done);
 end;

{ pDone }

procedure pDone;
 begin
  Dispose(PluginsCommands, Done);
  Dispose(PluginsPool, Done);

  DoneStubLinkers;
 end;

{ pSeek }

function pSeek(const Name: String): PPlugin;
 function Seek(const Plugin: PPlugin): Boolean; far;
  begin
   Seek:=Plugin^.PluginInformation.Name = Name;
  end;
 begin
  pSeek:=PluginsPool^.FirstThat(@Seek);
 end;

{ pStartup }

procedure pStartup;
 procedure Perform(const Plugin: PPlugin); far;
  var
   Timer: Longint;
  begin
   if @Plugin^.PluginStartup <> nil then
    begin
     if DebugStartup then
      Timer:=Clock;

     Plugin^.PluginStartup;

     if DebugStartup then
      dbgStartup('started ' + Plugin^.PluginInformation.Name + ' in ' + FormatTime(Clock - Timer));
    end;
  end;
 begin
  dbgStartup('starting plugins');

  PluginsPool^.ForEach(@Perform);

  pHandleCommands(cwPluginsLoaded);
 end;

{ pShutdown }

procedure pShutdown;
 function Perform(const Plugin: PPlugin): Boolean; far;
  var
   Timer: Longint;
  begin
   Perform:=False;

   if @Plugin^.PluginShutdown <> nil then
    begin
     if DebugShutdown then
      Timer:=Clock;

     Plugin^.PluginShutdown;

     if DebugShutdown then
      dbgShutdown('shutted ' + Plugin^.PluginInformation.Name + ' in ' + FormatTime(Clock - Timer));
    end;
  end;
 begin
  dbgShutdown('shutting plugins');

  PluginsPool^.LastThat(@Perform);
 end;

{ HandleCommands }

function pHandleCommands(const When: TCommandWhen): Boolean;
 var
  HandledCommands: PCollection;
  First: Boolean;
 procedure HandleCommand(const Command: PPluginCommand); far;
  var
   Plugin: PPlugin;
   Time: Longint;
  begin
   if Command^.When = When then
    begin
     Plugin:=Command^.GetPlugin;

     if Plugin <> nil then
      begin
       if DebugDispatch then
        begin
         if First then
          begin
           if DebugDispatch then
            dbgDispatch(GetCommandWhenName(When));

           First:=False;
          end;

         dbgDispatch(Plugin^.PluginInformation.Name + ' - ' + HexL(Command^.Command) + ' (' + HexL(Command^.Param) + ')');

         Time:=Clock;
        end;

       if @Plugin^.PluginHandleCommand <> nil then
        Plugin^.PluginHandleCommand(Command^.Command, Command^.Param);

       if DebugDispatch then
        dbgDispatch(Plugin^.PluginInformation.Name + ' - ' + HexL(Command^.Command) + ' did in ' +
          Long2Str(Clock - Time) + 'ms');

       HandledCommands^.Insert(Command);
      end;
    end;
  end;
 procedure Hide(const Command: PPluginCommand); far;
  begin
   PluginsCommands^.Delete(Command);
  end;
 begin
  First:=True;

  HandledCommands:=New(PCollection, Init($10, $10));

  PluginsCommands^.ForEach(@HandleCommand);

  pHandleCommands:=HandledCommands^.Count <> 0;

  HandledCommands^.ForEach(@Hide);

  Dispose(HandledCommands, Done);
 end;

end.
