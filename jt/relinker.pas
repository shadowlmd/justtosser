library Relinker;

uses
     PlugAPI,
     PlugSIDE,

     rlopapi,

     jtMHLcmn,

     Wizard;

const
 PluginName = 'Relinker';
 PluginVersion = 5;

 RelinkPlugin : Pointer = nil;
 Relink = $1000;

 Uplink1 : PAddress = nil;
 Uplink2 : PAddress = nil;

Procedure DoRelink;
Var
 I : Longint;
 Area, Link1, Link2, LinkArea : pointer;
 Changed: Boolean;
 AreaName: String;
begin
 jt.PushTitle;
 jt.SetTitle('relinking');

 Changed:=False;

 Link1:=jt.link.Seek(Uplink1^);

 if Link1 = nil then
  begin
   jt.logwrite('r', 'address '+AddressToStrEx(Uplink1^)+' not defined in links.ctl');

   Dispose(Uplink1);

   Exit;
  end;

 if Uplink2 <> nil then
  begin
   Link2:=jt.link.Seek(Uplink2^);

   if Link2 = nil then
    begin
     jt.Logwrite('r', 'address '+AddressToStrEx(Uplink2^)+' not defined in links.ctl');

     Dispose(Uplink2);
     Dispose(Uplink1);

     Exit;
    end;
  end;

 if jt.link.area.Count(Link1) = 0 then jt.Logwrite('r', 'nothing to relink');

 for I:=0 to jt.link.area.Count(Link1) - 1 do
  begin
   LinkArea:=jt.link.area.At(Link1, I);

   Area:=jt.link.area.GetArea(LinkArea);

   if not jt.link.area.IsSubscribed(LinkArea) then continue;

   AreaName:=jt.area.GetName(Area)^;

   if Uplink2 = nil then
    rlopSendAreaSubscribe(Link1, AreaName)
   else
    begin
     rlopSendAreaUnSubscribe(Link1, AreaName);

     rlopSendAreaSubscribe(Link2, AreaName);

     jt.link.area.SetSubscribed(LinkArea, False);

     jt.area.SetUplink(Area, Uplink2^);

     LinkArea:=jt.link.SeekArea(Link2, Area);

     if LinkArea = nil then
      LinkArea:=jt.link.CreateLinkArea(Link2, Area);

     jt.link.area.SetReadable(LinkArea, True);
     jt.link.area.SetWriteable(LinkArea, True);
     jt.link.area.SetSubscribed(LinkArea, True);

     Changed:=True;
    end;
  end;

 if Changed then
  begin
   jt.link.setChanged(lcfChanged, 'relinked');
   jt.area.setChanged(acfChanged, 'relinked');
  end;

 Dispose(Uplink1);
 Dispose(Uplink2);

 jt.PopTitle;
end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, PluginName, PluginVersion);

  RelinkPlugin:=Plugin;

  PluginSetup:=True;
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = Relink then DoRelink;
 end;

{ PluginHandleCmdlineSwitch }

function PluginHandleCmdlineSwitch(Switch: String): Boolean; export;
var
 Addr: String;
 Address: PAddress;
 begin
  StUpcaseEx(Switch);

  PluginHandleCmdlineSwitch:=True;

  if Copy(Switch, 1, 7) = 'RELINK:' then
   begin
    Delete(Switch, 1, 7);

    if not (WordCount(Switch, [',']) in [1..2]) then
     jt.linker.Error(jt.linker.Stub, 'Invalid command line "' + Switch + '"');

    if WordCount(Switch, [',']) = 2 then
     begin
      New(Uplink2);

      if not StrToAddress(ExtractWord(2, Switch, [',']), Uplink2^) then
       begin
        Dispose(Uplink2);

        jt.linker.Error(jt.linker.Stub, 'Invalid address "' + ExtractWord(2, Switch, [',']) + '"');
       end;
     end;
    
    New(Uplink1);

    if not StrToAddress(ExtractWord(1, Switch, [',']), Uplink1^) then
     begin
      Dispose(Uplink1);

      jt.linker.Error(jt.linker.Stub, 'Invalid address "' + Switch + '"');
     end;

    jt.EnqueueCommand(RelinkPlugin, Relink, 0, cwLatest);
   end
  else
   PluginHandleCmdlineSwitch:=False;  
 end;

{ PluginShowHelp }

procedure PluginShowHelp; export;
 begin
  jt.PrintStr(' RELINK:<Uplink>[,<Uplink2>]        relink echoes'#13#10);
 end;

exports
 PluginSetup,
 PluginHandleCmdlineSwitch,
 PluginShowHelp,
 PluginHandleCommand;

begin
 Assign(Output, '');
 Rewrite(Output);
end.
