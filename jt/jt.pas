{
 JT: my first tosser :)

 (q) by sergey korowkin aka sk // [rAN], 2:6033/27@fidonet, 2000-2.

 dedicated to Tatyana Medvedeva, ex-2:6033/28@fidonet (26/12/1999-21/08/2000).
}

{$I global.inc}

uses
     {$IFDEF DEVELOPING}
     jtLeaks,
     {$ENDIF}

     {$IFDEF VIRTUALPASCAL}
     vpUtils,
     vpSysLow,

     jtHM,
     {$ENDIF}

     {$IFDEF WIN32}
     Windows,
     {$ENDIF}

     Dos,

     Drivers,

     Cfg,
     Config,
     ConfigEx,
     Common,
     Compress,
     Reports,
     Lists,
     Callback,
     Formats,
     Debug,
     ResFile,

     Dispatch,
     Restrict,

     oml,
     mb,

     Plugins,
     PlugAPI,
     PlugSIDE,
     HostAPI,

     jtMTask,
     jtRegExp,

     Wizard,

     Storage,

     jtDrove;

{ CtrlHandler }

var
 RC: Word;
 cfg_path:string;
 {$IFDEF VIRTUALPASCAL}
 Total, TotalFree, TotalUsed, BlocksFree, BlocksUsed: Longint;
 {$ENDIF}
begin
 {$IFDEF WIN32}
 SetFileApisToOem;
 {$ENDIF}

 DroveInit;

 Randomize;

 FailSysErrors:=True;

 jthmEnabled:=True;

 {$IFNDEF DPMI}
 if jthmEnabled then
  InitHeapManager(jthmHeapSize);
 {$ENDIF}

 InitSysError;

 PrintStr(FullTitle + OSid + ' v' + Version + ', ' + Copyright + DebugTitle + #13#10#13#10);

 { Startup }

 {$IFDEF DPMI}
 asm
  mov RC, 0

  mov ah, 67h
  mov bx, 120
  int 21h
  jnc @@1

  mov RC, ax

  @@1:
 end;

 if RC <> 0 then
  PrintStr('Warning! Unable to increase number of file handles, rc=#' + Long2Str(RC) + #13#10);
 {$ENDIF}

 {$IFDEF OS2}
 RC:=SysFileIncHandleCount(100);

 if RC <> 0 then
  PrintStr('Warning! Unable to increase number of file handles, rc=#' + Long2Str(RC) + #13#10);
 {$ENDIF}

 InitErrorHandler;

 if GetEnv('JTCFG') <> '' then
 begin
   cfg_path:=AddBackSlash(FExpand(GetEnv('JTCFG')));
   SetfnBase(cfg_path);
 end;

 PreparseCommandline;

 GlobalStorage:=New(PStorage, Init($10, $10));

 mtInit;
 mbInit;
 RegExpInit;
 rfInit;
 frInit;
 omlInit;
 cbcInit;
 restsInit;
 cInit;
 pInit;
 ParseCommandline;
 cParseJT;
 omlInitSecond;
 aInit;
 rInit;
 cParseOther;
 liInit;

 {$IFDEF DEVELOPING}
{
 linkSetChanged(lcfFull, '');
 areaSetChanged(acfFull, '');
}
 {$ENDIF}

 if PrintStrCalled then
  PrintStr(#13#10);

 Configuration.Awake;

 pStartup;

 pHandleCommands(cwBeforeStartup);
 pHandleCommands(cwStartup);
 pHandleCommands(cwAfterStartup);

 { // main processing }

 SetTitle('working');

 pHandleCommands(cwEarliest);

 pHandleCommands(cwBeforeToss);
 pHandleCommands(cwToss);
 pHandleCommands(cwScan);
 pHandleCommands(cwAfterToss);

 pHandleCommands(cwPurge);
 pHandleCommands(cwLink);

 pHandleCommands(cwLatest);

 SetTitle('flushing');

 rFlush;

 pHandleCommands(cwBeforeFlush);
 pHandleCommands(cwFlush);

 { // shutdown }

 if Error then
  LogWrite('!', GetError)
 else
  if Cancelled then
   LogWrite('!', 'Cancelled.');

 {$IFDEF NOCHANGED}
 Areas^.Changed:=0;
 Links^.Changed:=0;
 {$ENDIF}

 if DispatchExport then
  begin
   LogWrite('E', 'Configuration export was forced by commandline.');

   linkSetChanged(lcfFull, '/export');
   areaSetChanged(acfFull, '/export');
  end;

 SetTitle('shutting down');

 dbgShutdown('*cExport');        cExport;

 pHandleCommands(cwBeforeShutdown);
 pHandleCommands(cwShutdown);
 pHandleCommands(cwAfterShutdown);

 dbgShutdown('*frDone');         frDone;
 dbgShutdown('*pShutdown');      pShutdown;

 dbgShutdown('*rDone');          rDone;
 dbgShutdown('*restsDone');      restsDone;
 dbgShutdown('*aDone');          aDone;
 dbgShutdown('*cDone');          cDone;
 dbgShutdown('*omlDone');        omlDone;
 dbgShutdown('*liDone');         liDone;
 dbgShutdown('*cbcDone');        cbcDone;
 dbgShutdown('*globalst');       Dispose(GlobalStorage, Done);
 dbgShutdown('*pDone');          pDone;
 dbgShutdown('*RegExpDone');     RegExpDone;

 LogWrite(#255, '');

 dbgShutdown('*cfgDone');        Configuration.Done;
 dbgShutdown('*rfDone');         rfDone;
 dbgShutdown('*mbDone');         mbDone;
 dbgShutdown('*mtDone');         mtDone;

 ClearStatus;

 {$IFDEF DEVELOPING}
 if CurrentlyOpenedAreas <> 0 then
  WriteLn('COA: ', CurrentlyOpenedAreas);

 if PeakOpenedAreas <> 0 then
  WriteLn('POA: ', PeakOpenedAreas);
 {$ENDIF}

 DoneSysError;

 {$IFNDEF DPMI}
 if jthmEnabled then
  begin
   if jthmStatistix then
    begin
     WriteLn('hm: blocks: now ', Long2StrFmt(CurrentUsedBlocks):10,
                       ' peak ', Long2StrFmt(PeakUsedBlocks):10);

     WriteLn('hm: memory: now ', Long2StrFmt(CurrentUsedSize):10,
                       ' peak ', Long2StrFmt(PeakUsedSize):10);

     WriteLn('hm: ', ErrorOverloads, ' overloads, ',
                     ErrorLimitBreaks, ' limit breaks, ',
                     ErrorTooManyBlocks, ' too many blocks, ',
                     ErrorOurButNotFound, ' our!found, ',
                     ErrorDoubleDisposing, ' dd');
    end;

   DoneHeapManager;
  end;
 {$ENDIF}

 Halt(DesiredExitCode);
end.
