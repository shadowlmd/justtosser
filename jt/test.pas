library Test;

uses
     PlugAPI,
     PlugSIDE,

     Wizard,

     jtMHLcmn;

{ Perform }

procedure Perform;
 var
  msg, msgp: Pointer;
  S: String;
 begin
  msg:=jt.msg.Create;

  jt.msg.AddRaw(msg, 'line 1'#10);
  jt.msg.AddRaw(msg, 'line 2'#13);
  jt.msg.AddRaw(msg, 'line 3'#13);
  jt.msg.AddRaw(msg, 'line 4'#13);
  jt.msg.AddRaw(msg, 'line 5'#13);

  msgp:=jt.msg.CreateParser(msg, False);

  jt.msg.p.SetTextPos(msgp, 0);

  while not jt.msg.p.EndOfMessage(msgp) do
   begin
    jt.msg.p.GetString(msgp, S);

    WriteLn(S, '*');
   end;

  jt.msg.p.Destroy(msgp);

  jt.msg.Destroy(msg);
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, 'test', 1);

  PluginSetup:=True;

  jt.EnqueueCommand(Plugin, $1000, 0, cwEarliest);
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = $1000 then
   begin
    jt.Report('qwe', True);
   end;
 end;

exports
 PluginSetup,
 PluginHandleCommand;

begin
 Assign(Output, '');
 Rewrite(Output);
end.