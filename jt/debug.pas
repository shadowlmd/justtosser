unit Debug;

interface
uses
     Drivers;

const
 DebugStartup           : Boolean       = False;
 DebugDispatch          : Boolean       = False;
 DebugChanged           : Boolean       = False;
 DebugExec              : Boolean       = False;
 DebugShutdown          : Boolean       = False;

procedure dbgStartup(const msg: String);
procedure dbgDispatch(const msg: String);
procedure dbgChanged(const msg: String);
procedure dbgExec(const msg: String);
procedure dbgShutdown(const msg: String);

implementation
uses
     HostAPI;

{ dbgStartup }

procedure dbgStartup(const msg: String);
 begin
  if DebugStartup then
   LogWrite('~', 'dbgStartup: ' + msg);
 end;

{ dbgDispatch }

procedure dbgDispatch(const msg: String);
 begin
  if DebugDispatch then
   LogWrite('~', 'dbgDispatch: ' + msg);
 end;

{ dbgChanged }

procedure dbgChanged(const msg: String);
 begin
  if DebugChanged then
   LogWrite('~', 'dbgChanged: ' + msg);
 end;

{ dbgExec }

procedure dbgExec(const msg: String);
 begin
  if DebugExec then
   LogWrite('~', 'dbgExec: ' + msg);
 end;

{ dbgShutdown }

procedure dbgShutdown(const msg: String);
 begin
  if DebugShutdown then
   LogWrite('~', 'dbgShutdown: ' + msg);
 end;

end.