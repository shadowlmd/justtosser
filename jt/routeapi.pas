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

type TRouteBlock=record
  msg:pointer;
  RouteResult:integer;
 end;
     PRouterBlock=^TRouteBlock;

procedure Route(Block:PRouterBlock);

implementation

{ acrAvailable }

function routeAvailable: Boolean;
 begin
  routeAvailable:=jt.plugs.Seek('Router') <> nil;
 end;

{ acrPrepareAreaFormat }

procedure Route(Block:PRouterBlock);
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

    //PluginHandleCommand(cmdRoute, Longint(Block));
   end;
 end;
end.
