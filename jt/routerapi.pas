unit routerAPI;

interface
uses
     PlugAPI,
     PlugSIDE,

     Objects,

     jtMHLcmn;

const
 cmdRoute            : Longint       = $00200000;

function routeAvailable: Boolean;
procedure Route(const RBlock: Pointer);

implementation

{ acrAvailable }

function routeAvailable: Boolean;
 begin
  routeAvailable:=jt.plugs.Seek('Router') <> nil;
 end;

{ acrPrepareAreaFormat }

procedure Route(const RBlock: Pointer);
 var
  Plugin: Pointer;
  PluginHandleCommand: TPluginHandleCommand;
 begin
  Plugin:=jt.plugs.Seek('Router');

  if Plugin = nil then
   jt.LogWrite('?', 'no Router loaded, Route failed')
  else
   begin
    jt.plugs.GetPluginHandleCommand(Plugin, PluginHandleCommand);

    PluginHandleCommand(cmdRoute, Longint(RBlock));
   end;
 end;

end.