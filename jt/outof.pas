library OutOf;

{
  dedicated to Prodigy "Out Of Space" theme.

  "I'll take your brain to another dimension!"
}

uses
     PlugAPI,
     PlugSIDE,

     Objects,

     Dos,

     Wizard;

type
 PDriveChecker = ^TDriveChecker;
 TDriveChecker = object(TObject)
  Drive: Char;
  MinFree: Longint;

  constructor Init(const ADrive: Char; const AMinFree: Longint);
  function Ok(var rc: String): Boolean;
 end;

const
 OutOfSpacePlugin                       : Pointer               = nil;

 CheckingInterval                       : Longint               = 10;
 CheckingTimer                          : Longint               = 0;

 DriveCheckers                          : PCollection           = nil;

{ TDriveChecker }

constructor TDriveChecker.Init(const ADrive: Char; const AMinFree: Longint);
 begin
  inherited Init;

  Drive:=ADrive;
  MinFree:=AMinFree;
 end;

function TDriveChecker.Ok(var rc: String): Boolean;
 var
  FreeSize: Longint;
 begin
  FreeSize:=DiskFree(Byte(Drive) - Byte('@'));

  if (FreeSize > 0) and (FreeSize < MinFree) then
   begin
    rc:='drive ' + Drive + ': out of space: ' + Size2KB(FreeSize) + ' free, ' +
                                                Size2KB(MinFree) + ' required';

    Ok:=False;
   end
  else
   Ok:=True;
 end;

{ Cancelled }

procedure Cancelled(var Block: TCancelledBlock);
 const
  Busy: Boolean = False;
 var
  rc: String;
 function Perform(const DriveChecker: PDriveChecker): Boolean; far;
  begin
   Perform:=not DriveChecker^.Ok(rc);
  end;
 var
  DriveChecker: PDriveChecker;
 begin
  if not Block.Cancelled and not Busy and (Clock - CheckingTimer > CheckingInterval * 1000) then
   begin
    Busy:=True;

    DriveChecker:=DriveCheckers^.FirstThat(@Perform);

    if DriveChecker <> nil then
     begin
{
      jt.LogWrite('O', rc);
}

      jt.SetError(rc);
     end;

    CheckingTimer:=Clock;

    Busy:=False;
   end;
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, 'OutOfSpace', 2);

  OutOfSpacePlugin:=Plugin;

  PluginSetup:=True;

  DriveCheckers:=New(PCollection, Init($10, $10));
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
  if DriveCheckers^.Count > 0 then
   jt.core.ScreenHook(OutOfSpacePlugin, True);
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  if DriveCheckers^.Count > 0 then
   jt.core.ScreenHook(OutOfSpacePlugin, False);

  Dispose(DriveCheckers, Done);
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = jtpcCancelled then Cancelled(PCancelledBlock(Param)^);
 end;

{ PluginHandleConfigSwitch }

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
 var
  Drive: String;
  MinFree: Longint;
 begin
  if Keyword = 'DRIVE' then
   begin
    Drive:=jt.linker.ParseWord(Linker, Value);

    StUpcaseEx(Drive);

    if (Length(Drive) <> 2) or (Drive[2] <> ':') then
     jt.linker.Error(Linker, 'invalid syntax of DRIVE switch');

    if not (Drive[1] in ['A'..'Z']) then
     jt.linker.Error(Linker, 'invalid drive specified');

    TrimEx(Value);

    MinFree:=jt.linker.ParseSize(Linker, Value);

    if MinFree < 0 then
     jt.linker.Error(Linker, 'invalid minimal free space specified');

    DriveCheckers^.Insert(New(PDriveChecker, Init(Drive[1], MinFree)));
   end else
  if Keyword = 'INTERVAL' then
   begin
    CheckingInterval:=jt.linker.ParseNumber(Linker, Value);

    if CheckingInterval < 1 then
     jt.linker.Error(Linker, 'at least 1 second must be specified');
   end
  else
   jt.linker.Error(Linker, 'syntax error');
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleConfigSwitch;

begin
end.