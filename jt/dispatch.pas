unit Dispatch;

interface
uses
     Common,
     Drivers,

     Debug,

     Wizard,

     PlugAPI,
     Plugins;

const
 DispatchExport         : Boolean                       = False;

 DefaultJTBase                                          = '';
 JTBase                 : String                        = DefaultJTBase;

 DispatchLockedPlugin   : PPlugin                       = nil;

procedure PreparseCommandline;
procedure ParseCommandline;

implementation
uses
     {$IFDEF WIN32}
     Windows,
     {$ENDIF}

     Config,
     Cfg,
     HostAPI,

     jtMTask,
     jtRegExp,

     Lists,
     ListEx,

     ResFile,

     jtDrove;

const
 Codepage: (cp866, cp1251) = cp866;

{ SetfnAreas }

procedure SetfnAreas(const FName: String);
 begin
  fnAreas:=FName;
  fnAreasTemp:=ForceExtension(FName, '!!!');
  fnAreasOld:=ForceExtension(FName, 'old');
 end;

{ SetfnLinks }

procedure SetfnLinks(const FName: String);
 begin
  fnLinks:=FName;
  fnLinksTemp:=ForceExtension(FName, '!!!');
  fnLinksOld:=ForceExtension(FName, 'old');
 end;

{ SetfnJT }

procedure SetfnJT(const FName: String);
 begin
  fnJT:=FName;
 end;

{ SetfnBase }

procedure SetfnBase(Base: String);
 begin
  if JTBase = DefaultJTBase then
   begin
    Base:=AddBackSlash(FExpand(Base));

    JTBase:=Base;

    SetfnAreas(Base + JustFileName(fnAreas));
    SetfnLinks(Base + JustFileName(fnLinks));
    SetfnJT(Base + JustFileName(fnJT));
   end;
 end;

{ cmdlineLoadSwitchesFrom }

procedure ParseSwitch(Switch: String); forward;
function ParseDebugSwitch(Switch: String): Boolean; forward;

procedure cmdlineLoadSwitchesFrom(const FName: String);
 var
  F: Text;
  S: String;
 const
  Level: Integer = 0;
 begin
  Inc(Level);

  if Level > 4 then
   Fatal('!', 'Too many includes (last - ' + FName + ')');

  if IOResult <> 0 then;

  Assign(F, FName);
  Reset(F);

  if IOResult <> 0 then
   Fatal('!', 'Unable to open ' + FName);

  while not Eof(F) do
   begin
    ReadLn(F, S);

    TrimEx(S);

    if (S = '') or (S[1] = ';') then
     Continue;

    ParseSwitch(S);
   end;

  Close(F);

  if IOResult <> 0 then;

  Dec(Level);
 end;

{ cmdlineHelp }

procedure cmdlineHelp;
 procedure ShowPluginHelp(const P: PPlugin); far;
  begin
   if @P^.PluginShowHelp = nil then
    Exit;

   PrintStr(P^.PluginInformation.Name + ' (' + JustFileName(P^.FName^) + '):'#13#10);

   P^.PluginShowHelp;

   PrintStr(#13#10);
  end;
 begin
  PrintStr('syntax: JT [switch1 [switch2 [switch3 ..]]]'#13#10#13#10);

  PrintStr('switches are:'#13#10);
  PrintStr(' /EXPORT           export (refresh) all configuration files'#13#10);
  PrintStr(' /NOSECURITY       any password will be valid (be careful!)'#13#10);
  PrintStr(' /FORCERFPACK      force all resourcefiles to pack on shutdown'#13#10);
  PrintStr(' /CJT:<file>       use <file> instead of JT.CTL in current directory'#13#10);
  PrintStr(' /CA:<file>        use <file> instead of AREAS.CTL'#13#10);
  PrintStr(' /CL:<file>        use <file> instead of LINKS.CTL'#13#10);
  PrintStr(' /CD:directory\    specifies path to JT.CTL, AREAS.CTL, LINKS.CTL'#13#10);

  {$IFDEF VIRTUALPASCAL}
  PrintStr(' /GMN:mutexname    specifies global mutex name'#13#10);
  {$ENDIF}

  {$IFDEF WIN32}
  PrintStr(' /êìëëäàâ          use this switch if kernel couldn''t determine codepage right'#13#10);
  {$ENDIF}

  PrintStr(' @filename         forces JT to read commandline switches from file'#13#10);

  PrintStr(#13#10);

  PluginsPool^.ForEach(@ShowPluginHelp);

  PopAllTitles;

  DoneSysError;

  Halt(0);
 end;

{ cmdlineInvalidSwitch }

procedure cmdlineInvalidSwitch(const Switch: String);
 begin
  if not PrintStrCalled then
   Fatal('!', 'Invalid switch "' + Switch + '"')
  else
   Fatal(#0, '');
 end;

{ cmdlineCheckPluginsSwitch }

function cmdlineCheckPluginsSwitch(const Switch: String): Boolean;
 function CheckPluginsSwitch(const Plugin: PPlugin): Boolean; far;
  begin
   if @Plugin^.PluginHandleCmdlineSwitch = nil then
    CheckPluginsSwitch:=False
   else
    CheckPluginsSwitch:=Plugin^.PluginHandleCmdlineSwitch(Switch);
  end;
 begin
  PrintStrCalled:=False;

  cmdlineCheckPluginsSwitch:=PluginsPool^.FirstThat(@CheckPluginsSwitch) <> nil;
 end;

{ ParseSwitch }

procedure ParseSwitch(Switch: String);
 var
  SwitchU: String;
 begin
  if DispatchLockedPlugin <> nil then
   begin
    if @DispatchLockedPlugin^.PluginHandleCmdlineSwitch <> nil then
     if not DispatchLockedPlugin^.PluginHandleCmdlineSwitch(Switch) then
      cmdlineInvalidSwitch(Switch);

    Exit;
   end;

  if Switch[1] in ['/', '-'] then
   Delete(Switch, 1, 1);

  if Switch = '' then
   Exit;

  if Switch = 'êìëëäàâ' then Codepage:=cp866 else
  if Switch = '–”—— »…' then Codepage:=cp1251 else
   begin
    {$IFDEF WIN32}
    if Codepage = cp1251 then
     AnsiToOemBuff(@Switch[1], @Switch[1], Length(Switch));
    {$ENDIF}

    SwitchU:=StUpcase(Switch);

    if Switch = '?' then cmdlineHelp else
    if ParseDebugSwitch(SwitchU) then else
    if SwitchU = 'EXPORT' then DispatchExport:=True else
    if SwitchU = 'NOSECURITY' then NoSecurity:=True else
    if SwitchU = 'FORCERFPACK' then ResFilesForcePack:=True else
    if Switch[1] = '@' then cmdlineLoadSwitchesFrom(Copy(Switch, 2, 255)) else
     if not cmdlineCheckPluginsSwitch(Switch) then
      cmdlineInvalidSwitch(Switch);
   end;
 end;

{ ParseDebugSwitch }

function ParseDebugSwitch(Switch: String): Boolean;
 var
  SwitchU: String;
 begin
  ParseDebugSwitch:=True;

  if (Switch <> '') and (Switch[1] in ['/', '-']) then
   Delete(Switch, 1, 1);

  if Switch = '' then
   Exit;

  {$IFDEF WIN32}
  repeat
   if Switch = 'êìëëäàâ' then Codepage:=cp866 else
   if Switch = '–”—— »…' then Codepage:=cp1251 else
    Break;

   Exit;
  until False;

  if Codepage = cp1251 then
   AnsiToOemBuff(@Switch[1], @Switch[1], Length(Switch));
  {$ENDIF}

  SwitchU:=StUpcase(Switch);

  if SwitchU = 'DEBUGSTARTUP'  then DebugStartup:=True else
  if SwitchU = 'DEBUGDISPATCH' then DebugDispatch:=True else
  if SwitchU = 'DEBUGCHANGED' then DebugChanged:=True else
  if SwitchU = 'DEBUGEXEC' then DebugExec:=True else
  if SwitchU = 'DEBUGSHUTDOWN' then DebugShutdown:=True else
  if Copy(SwitchU, 1, 7) = 'REGEXP:' then RegExpSetPrefix(Copy(Switch, 8, 255)) else
  if Copy(SwitchU, 1, 4) = 'CJT:' then SetfnJT(Copy(Switch, 5, 255)) else
  if Copy(SwitchU, 1, 3) = 'CA:' then SetfnAreas(Copy(Switch, 4, 255)) else
  if Copy(SwitchU, 1, 3) = 'CL:' then SetfnLinks(Copy(Switch, 4, 255)) else
  if Copy(SwitchU, 1, 3) = 'CD:' then SetfnBase(Copy(Switch, 4, 255)) else
  if Copy(SwitchU, 1, 4) = 'GMN:' then GlobalMutexName:=Copy(Switch, 5, 255) else
   ParseDebugSwitch:=False;
 end;

{ PreparseCommandline }

procedure PreparseCommandline;
 var
  K: Integer;
 begin
  for K:=1 to ParamCount do
   ParseDebugSwitch(ParamStr(K));
 end;

{ ParseCommandline }

procedure ParseCommandline;
 var
  K: Longint;
 begin
  for K:=1 to ParamCount do
   ParseSwitch(ParamStr(K));

  cmdlineCheckPluginsSwitch('');
 end;

end.
