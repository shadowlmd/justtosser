{$Q-}
unit Common;

interface
uses
     Drivers,
     Objects,
     Strings,

     Dos,

     Wizard;

{$I BUILD.INC} { Build, BuildNumber, BuildDate }

const
 OS = {$IFDEF MSDOS} 'DOS' {$ENDIF}
      {$IFDEF DPMI}  'DOS' {$ENDIF}
      {$IFDEF WIN32} 'W32' {$ENDIF}
      {$IFDEF OS2}   'OS2' {$ENDIF};

 Version                                = '1.1.' + Build;
 Title                                  = 'JT';
 FullTitle                              = 'JustTosser';
 Copyright                              = '(c) by sk & JTDT, http://justtosser.sf.net, 200x-2003.';

 DebugTitle                             = {$IFDEF DEVELOPING}
                                          ' (*)'
                                          {$ELSE}
                                          ''
                                          {$ENDIF};

 TID                                    = FullTitle + '/' + OS + ' ' + Version;
 PID                                    = TID;
 DefaultOrigin                          = 'пpоспект Ленина, 21';
 DefaultTearline                        = '--- ' + Title + '/' + OS + ' ' + Version + ' ' + Copyright;

 MessageReportFrom                      = FullTitle;

 MaxOpenedAreas               : Longint = {$IFDEF DPMI} 3  {$ELSE}
                                                        50 {$ENDIF};

 CurrentlyOpenedAreas         : Longint = 0;
 PeakOpenedAreas              : Longint = 0;

 DesiredExitCode              : Longint = 0;

procedure WriteFatal(const Ch: Char; const S: String);
procedure Fatal(const Ch: Char; const S: String);

procedure InitErrorHandler;

procedure SetExitCode(const NewExitCode: Longint);

implementation
uses
     Config,
     Reports,

     HostAPI,

     jtMTask,

     jtDrove;

{ SetExitCode }

procedure SetExitCode(const NewExitCode: Longint);
 begin
  if NewExitCode > DesiredExitCode then
   DesiredExitCode:=NewExitCode;
 end;

{ WriteFatal }

procedure WriteFatal(const Ch: Char; const S: String);
 procedure WriteFile(const FName: String);
  var
   F: Text;
  begin
   if IOResult <> 0 then;

   Assign(F, FName);

   Append(F);

   if IOResult <> 0 then
    Rewrite(F);

   if IOResult = 0 then
    begin
     if S = '' then
      WriteLn(F)
     else
      WriteLn(F, Ch, ' ', GetBinkDateTime, ' JUST ', S);

     Close(F);

     if IOResult <> 0 then;
    end;
  end;
 begin
  if ErrorAddr = nil then
   ClearStatus;

  PrintStr(S + #13#10);

  WriteFile('fatal.log');

  if Ch = 'X' then
   WriteFile('traps.log');
 end;

{ Fatal }

procedure Fatal(const Ch: Char; const S: String);
 begin
  ClearStatus;

  if Ch <> #0 then
   WriteFatal(Ch, S);

  PopAllTitles;

  DoneSysError;

  Halt(10);
 end;

{-- ERROR HANDLER --}

const
 OldExitProc: Pointer = nil;

{ ErrorHandler }

procedure ErrorHandler;
 var
  FName: String;
  LineNo: Longint;
 begin
  if ErrorAddr <> nil then
   begin
    PrintStr(#13#10);

    FName:='<unknown>';
    LineNo:=0;

    {$IFDEF VIRTUALPASCAL}
    GetLocationInfo(ErrorAddr, FName, LineNo);
    {$ENDIF}

    WriteFatal('X', Concat(Title + '/' + OS, ' v', Version, ': RTE ', Long2Str(ExitCode), '@',
                    HexL(Longint(ErrorAddr)), ', MA: ', Long2Str(MemAvail),
                    ', SP: ', Long2Str(SPtr)) + ' SRC: ' + FName + '#' + Long2Str(LineNo));

    PrintStr(#13#10'*** ERROR ***'#13#10#13#10);

    ErrorAddr:=nil;
   end;

  ExitProc:=OldExitProc;
 end;

{ InitErrorHandler }

procedure InitErrorHandler;
 begin
  OldExitProc:=ExitProc;

  ExitProc:=@ErrorHandler;
 end;

end.