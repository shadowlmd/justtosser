library TrapFix;

uses
     PlugAPI,
     PlugSIDE,

     Dos,

     Wizard,

     jtMHLcmn;

const
 Marker                 : String                = '';

 TrapFixMarkUp                                  = $1000;
 TrapFixMarkDown                                = $1001;

{ MarkUp }

procedure MarkUp;
 var
  Time: Longint;
  DT: DateTime;
  F: Text;
 begin
  if Marker <> '' then
   begin
    if IOResult <> 0 then;

    Assign(F, Marker);
    Reset(F);

    if IOResult = 0 then
     begin
      GetFTime(F, Time);

      UnpackTime(Time, DT);

      jt.Report('Possible trap near ' + lz(DT.Hour) + ':' +
                                        lz(DT.Min) + ':' +
                                        lz(DT.Sec) + ', ' +
                                        lz(DT.Day) + '/' +
                                        lz(DT.Month) + '/' +
                                        Long2Str(DT.Year) + ', check logs!', True);

      Close(F);
     end;

    Rewrite(F);

    if IOResult <> 0 then
     jt.SetError('failed to set up trap marker "' + Marker + '"')
    else
     Close(F);
   end;
 end;

{ MarkDown }

procedure MarkDown;
 var
  F: Text;
 begin
  if Marker <> '' then
   begin
    if IOResult <> 0 then;

    Assign(F, Marker);
    Erase(F);

    if InOutRes <> 0 then
     jt.Report('Failed to destroy trap marker "' + Marker + '", rc=' + Long2Str(IOResult), True);
   end;
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, 'TrapFixer', 1);

  PluginSetup:=True;

  jt.EnqueueCommand(Plugin, TrapFixMarkUp, 0, cwPluginsLoaded);
  jt.EnqueueCommand(Plugin, TrapFixMarkDown, 0, cwAfterShutdown);
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = TrapFixMarkUp then MarkUp else
  if Command = TrapFixMarkDown then MarkDown;
 end;

{ PluginHandleConfigSwitch }

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
 begin
  if Keyword = 'MARKER' then
   begin
    Marker:=jt.linker.ParseStringToken(Linker, Value);

    if Marker = '' then
     jt.linker.Error(Linker, 'invalid trap marker filename specified');
   end else
   jt.linker.Error(Linker, 'syntax error');
 end;

exports
 PluginSetup,
 PluginHandleCommand,
 PluginHandleConfigSwitch;

begin
 Assign(Output, '');
 Rewrite(Output);
end.