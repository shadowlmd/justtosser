unit routeAPI;

interface
uses
     PlugAPI,
     PlugSIDE,

     Objects,

     jtMHLcmn;

const
 cmdRoute            : Longint       = $00200000;

function routeAvailable: Boolean;
procedure Route(msg:Pointer);

implementation

{ acrAvailable }

function routeAvailable: Boolean;
 begin
  routeAvailable:=jt.plugs.Seek('Router') <> nil;
 end;

{ acrPrepareAreaFormat }

procedure Route(msg:Pointer);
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

    PluginHandleCommand(cmdRoute, Longint(msg));
   end;
 end;

end.
