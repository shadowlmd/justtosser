library Stat;

uses
     Objects,
     Wizard,

     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     PiperAPI,

     TossAPI,
     ScanAPI,

     jtMHLcmn,

     StatCmn,
     StatCore,
     StatCond,
     StatRep,
     StatARep,
     StatQue;

const
 scFlush                : Longint       = $1000;
 scInfo                 : Longint       = $1001;
 scQuery                : Longint       = $1002;
 scClear                : Longint       = $1003;

 NeedToExport           : Boolean       = False;

 Query                  : PQuery        = nil;
 Queries                : PQueries      = nil;

{ QueryTime }

function QueryTime: Longint;
 var
  DT: TDateTime;
  UDT: Longint;
 begin
  GetCurrentDateTime(DT);

  DateTimeToUnixDateTime(DT, UDT);

  QueryTime:=UDT;
 end;

{ MessageTossLast }

procedure MessageTossLast(var tmb: TTossMessageBlock);
 var
  Time, Size: Longint;
  st: Pointer;
 begin
  Time:=QueryTime;
  Size:=jt.msg.Size(tmb.msg);

  st:=jt.area.st(tmb.Area);

  jt.st.Add(st, 'LastTraffic.In', Pointer(Time), nil);
  jt.st.Inc(st, 'TotalTraffic.In', Size);
  jt.st.Inc(st, 'TotalCount.In', 1);

  jt.st.Add(st, 'Stx.ThisRun.LastTraffic.In', Pointer(Time), nil);
  jt.st.Inc(st, 'Stx.ThisRun.TotalTraffic.In', Size);
  jt.st.Inc(st, 'Stx.ThisRun.TotalCount.In', 1);

  if AllowDetailedCatch(tmb.Area) then
   CommonStater^.LogMessage(tmb.Area, tmb.msg, tmb.Link, msMessageToss, mstMessage);

  NeedToExport:=True;

  if tmb.Link <> nil then
   begin
    st:=jt.link.st(tmb.Link);

    jt.st.Add(st, 'LastTraffic.In', Pointer(Time), nil);
    jt.st.Inc(st, 'TotalTraffic.In', Size);
    jt.st.Inc(st, 'TotalCount.In', 1);

    jt.st.Add(st, 'Stx.ThisRun.LastTraffic.In', Pointer(Time), nil);
    jt.st.Inc(st, 'Stx.ThisRun.TotalTraffic.In', Size);
    jt.st.Inc(st, 'Stx.ThisRun.TotalCount.In', 1);

    NeedToExport:=True;
   end;
 end;

{ MessageScanLast }

procedure MessageScanLast(var smb: TScanMessageBlock);
 var
  Time, Size: Longint;
  st: Pointer;
 begin
  Time:=QueryTime;
  Size:=jt.msg.Size(smb.msg);

  st:=jt.area.st(smb.Area);

  jt.st.Add(st, 'LastTraffic.Out', Pointer(Time), nil);
  jt.st.Inc(st, 'TotalTraffic.Out', Size);
  jt.st.Inc(st, 'TotalCount.Out', 1);

  jt.st.Add(st, 'Stx.ThisRun.LastTraffic.Out', Pointer(Time), nil);
  jt.st.Inc(st, 'Stx.ThisRun.TotalTraffic.Out', Size);
  jt.st.Inc(st, 'Stx.ThisRun.TotalCount.Out', 1);

  if AllowDetailedCatch(smb.Area) then
   CommonStater^.LogMessage(smb.Area, smb.msg, nil, msMessageScan, mstMessage);

  NeedToExport:=True;
 end;

{ MessageTossToLink }

procedure MessageTossToLink(var tmtlb: TTossMessageToLinkBlock);
 var
  Time, Size: Longint;
  st: Pointer;
 begin
  if tmtlb.Link <> nil then
   begin
    Time:=QueryTime;
    Size:=jt.msg.Size(tmtlb.msg);

    st:=jt.link.st(tmtlb.Link);

    jt.st.Add(st, 'LastTraffic.Out', Pointer(Time), nil);
    jt.st.Inc(st, 'TotalTraffic.Out', Size);
    jt.st.Inc(st, 'TotalCount.Out', 1);

    jt.st.Add(st, 'Stx.ThisRun.LastTraffic.Out', Pointer(Time), nil);
    jt.st.Inc(st, 'Stx.ThisRun.TotalTraffic.Out', Size);
    jt.st.Inc(st, 'Stx.ThisRun.TotalCount.Out', 1);

    NeedToExport:=True;
   end;
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, StatName, StatVersion);

  StatPlugin:=Plugin;

  PluginSetup:=True;

  Queries:=New(PQueries, Init($10, $10));

  StatCatchDetailed:=jt.rests.Add('StatCatchDetailed', rsMinus);
  StatCatchQuotePercent:=jt.rests.Add('StatCatchQuotePercent', rsMinus);
  StatInfoAfterToss:=jt.rests.Add('StatInfoAfterToss', rsMinus);
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
  RegisterTosserCallback(StatPlugin, taMessageTossLast);
  RegisterTosserCallback(StatPlugin, taMessageTossToLinkNoClone);
  RegisterScannerCallback(StatPlugin, saMessageScanLast);

  jt.EnqueueCommand(StatPlugin, scFlush, 0, cwFlush);

  AreaPool:=New(PStringPool, Init(rf, 'Stx.AreaPool'));
  AreaPoolIndex:=New(PStringPoolIndex, Init(AreaPool));

  FromNamePool:=New(PNameStringPool, Init(rf, 'Stx.FromNamePool'));
  FromNamePoolIndex:=New(PStringPoolIndex, Init(FromNamePool));

  FromAddressPool:=New(PStringPool, Init(rf, 'Stx.FromAddressPool'));
  FromAddressPoolIndex:=New(PStringPoolIndex, Init(FromAddressPool));

  ToNamePool:=New(PNameStringPool, Init(rf, 'Stx.ToNamePool'));
  ToNamePoolIndex:=New(PStringPoolIndex, Init(ToNamePool));

  SubjectPool:=New(PSubjectStringPool, Init(rf, 'Stx.SubjectPool'));
  SubjectPoolIndex:=New(PStringPoolIndex, Init(SubjectPool));

  FromLinkPool:=New(PAddressPool, Init(rf, 'Stx.FromLinkPool'));
  FromLinkPoolIndex:=New(PAddressPoolIndex, Init(FromLinkPool));

  CommonStater:=New(PStater, Init(rf, CreateKeyName));
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  Dispose(CommonStater, Done);

  Dispose(AreaPool, Done);
  Dispose(AreaPoolIndex, Done);

  Dispose(FromNamePool, Done);
  Dispose(FromNamePoolIndex, Done);

  Dispose(FromAddressPool, Done);
  Dispose(FromAddressPoolIndex, Done);

  Dispose(ToNamePool, Done);
  Dispose(ToNamePoolIndex, Done);

  Dispose(SubjectPool, Done);
  Dispose(SubjectPoolIndex, Done);

  Dispose(FromLinkPool, Done);
  Dispose(FromLinkPoolIndex, Done);

  DisposeTosserCallbacks;
  DisposeScannerCallbacks;

  Dispose(Queries, Done);

  jt.rf.Destroy(rf);
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 procedure Info;
  procedure PoolInfo(const PoolName: String; const Pool: PPool);
   begin
    if Pool^.Count = 0 then
     jt.LogWrite('i', PoolName + 'empty (while ;)')
    else
     jt.LogWrite('i', PoolName + LeftPad(Long2StrFmt(Pool^.Count), 10) +
                                 ' (' + Real2Str(Pool^.Count / MaxCollectionSize * 100, 1, 2) + '%),' +
                                 ' loaded in ' + Long2StrFmt(Pool^.LoadedIn) + 'ms');
   end;
  begin
   jt.LogWrite('i', StatName + ' information follows:');

   PoolInfo('Areas         ', AreaPool);
   PoolInfo('FromNames     ', FromNamePool);
   PoolInfo('FromAddresses ', FromAddressPool);
   PoolInfo('ToNames       ', ToNamePool);
   PoolInfo('Subjects      ', SubjectPool);
   PoolInfo('FromLinks     ', FromLinkPool);
  end;
 procedure DoQuery(const Name: PString);
  var
   Query: PQuery;
   Index: xInteger;
  begin
   if Name = nil then
    begin
     jt.LogWrite('?', 'Invalid STAT switch specified');

     Exit;
    end;

   if Queries^.Search(Name, Index) then
    begin
     Query:=Queries^.At(Index);

     Query^.Perform;
    end
   else
    jt.LogWrite('?', 'No statistics query "' + Name^ + '" found');

   DisposeStr(Name);
  end;
 procedure Clear;
  procedure ClearStorage(const st: Pointer);
   begin
    jt.st.Remove(st, 'LastTraffic.In');
    jt.st.Remove(st, 'LastTraffic.Out');
    jt.st.Remove(st, 'TotalTraffic.In');
    jt.st.Remove(st, 'TotalTraffic.Out');
    jt.st.Remove(st, 'TotalCount.In');
    jt.st.Remove(st, 'TotalCount.Out');
   end;
  var
   K: Longint;
  begin
   for K:=0 to jt.area.Count - 1 do
    ClearStorage(jt.area.st(jt.area.At(K)));

   for K:=0 to jt.link.Count - 1 do
    ClearStorage(jt.link.st(jt.link.At(K)));

   jt.area.SetChanged(acfChanged, 'stat/clear');
   jt.link.SetChanged(lcfChanged, 'stat/clear');

   jt.LogWrite('S', 'Permanent counters of ' + StatName + ' plugin cleared.');
  end;
 procedure FlushArea(const Area: Pointer);
  var
   LastTrafficIn, LastTrafficOut, InSize, InCount, OutSize, OutCount: Longint;
   st: Pointer;
   S: String;
  begin
   st:=jt.area.st(Area);

   LastTrafficIn:=Longint(jt.st.Get(st, 'Stx.ThisRun.LastTraffic.In'));

   if LastTrafficIn <> 0 then
    begin
     InSize:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalTraffic.In'));
     InCount:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalCount.In'));

     CommonStater^.LogArea(Area,
       LastTrafficIn,
       InSize,
       InCount,
       msTossAreaIn,
       mstArea);

     jt.st.Remove(st, 'Stx.ThisRun.LastTraffic.In');
     jt.st.Remove(st, 'Stx.ThisRun.TotalTraffic.In');
     jt.st.Remove(st, 'Stx.ThisRun.TotalCount.In');
    end
   else
    begin
     InSize:=0;
     InCount:=0;
    end;

   LastTrafficOut:=Longint(jt.st.Get(st, 'Stx.ThisRun.LastTraffic.Out'));

   if LastTrafficOut <> 0 then
    begin
     OutSize:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalTraffic.Out'));
     OutCount:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalCount.Out'));

     CommonStater^.LogArea(Area,
       LastTrafficOut,
       OutSize,
       OutCount,
       msTossAreaOut,
       mstArea);

     jt.st.Remove(st, 'Stx.ThisRun.LastTraffic.Out');
     jt.st.Remove(st, 'Stx.ThisRun.TotalTraffic.Out');
     jt.st.Remove(st, 'Stx.ThisRun.TotalCount.Out');
    end
   else
    begin
     OutSize:=0;
     OutCount:=0;
    end;

   if jt.rests.Check(StatInfoAfterToss, nil, jt.area.GetName(Area)) and ((LastTrafficIn <> 0) or (LastTrafficOut <> 0)) then
    begin
     if InCount > 0 then
      S:=Long2Str(InCount) + ' msg' + _s(InCount) + ', ' + Size2KB(InSize) + ' in'
     else
      S:='';

     if OutCount > 0 then
      begin
       if S <> '' then
        S:=S + ', ';

       S:=S + Long2Str(OutCount) + ' msg' + _s(OutCount) + ', ' + Size2KB(OutSize) + ' out'
      end;

     jt.LogWrite('@', jt.area.GetName(Area)^ + ': ' + S);
    end;
  end;
 procedure FlushLink(const Link: Pointer);
  var
   LastTrafficIn, LastTrafficOut, InSize, InCount, OutSize, OutCount: Longint;
   Address: TAddress;
   st: Pointer;
   S: String;
  begin
   st:=jt.link.st(Link);

   LastTrafficIn:=Longint(jt.st.Get(st, 'Stx.ThisRun.LastTraffic.In'));

   if LastTrafficIn <> 0 then
    begin
     InSize:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalTraffic.In'));
     InCount:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalCount.In'));

     CommonStater^.LogLink(Link,
       LastTrafficIn,
       InSize,
       InCount,
       msTossLinkIn,
       mstLink);

     jt.st.Remove(st, 'Stx.ThisRun.LastTraffic.In');
     jt.st.Remove(st, 'Stx.ThisRun.TotalTraffic.In');
     jt.st.Remove(st, 'Stx.ThisRun.TotalCount.In');
    end
   else
    begin
     InSize:=0;
     InCount:=0;
    end;

   LastTrafficOut:=Longint(jt.st.Get(st, 'Stx.ThisRun.LastTraffic.Out'));

   if LastTrafficOut <> 0 then
    begin
     OutSize:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalTraffic.Out'));
     OutCount:=Longint(jt.st.Get(st, 'Stx.ThisRun.TotalCount.Out'));

     CommonStater^.LogLink(Link,
       LastTrafficOut,
       OutSize,
       OutCount,
       msTossLinkOut,
       mstLink);

     jt.st.Remove(st, 'Stx.ThisRun.LastTraffic.Out');
     jt.st.Remove(st, 'Stx.ThisRun.TotalTraffic.Out');
     jt.st.Remove(st, 'Stx.ThisRun.TotalCount.Out');
    end
   else
    begin
     OutSize:=0;
     OutCount:=0;
    end;

   jt.link.GetAddress(Link, Address);

   if jt.rests.Check(StatInfoAfterToss, @Address, nil) and ((LastTrafficIn <> 0) or (LastTrafficOut <> 0)) then
    begin
     if InCount > 0 then
      S:=Long2Str(InCount) + ' msg' + _s(InCount) + ', ' + Size2KB(InSize) + ' in'
     else
      S:='';

     if OutCount > 0 then
      begin
       if S <> '' then
        S:=S + ', ';

       S:=S + Long2Str(OutCount) + ' msg' + _s(OutCount) + ', ' + Size2KB(OutSize) + ' out'
      end;

     jt.LogWrite('#', AddressToStrEx(Address) + ': ' + S);
    end;
  end;
 var
  K: Longint;
 begin
  if Command = tcMessageTossLast then MessageTossLast(PTossMessageBlock(Param)^) else
  if Command = tcMessageTossToLinkNoClone then MessageTossToLink(PTossMessageToLinkBlock(Param)^) else
  if Command = scMessageScanLast then MessageScanLast(PScanMessageBlock(Param)^) else
  if Command = scInfo then Info else
  if Command = scQuery then DoQuery(Pointer(Param)) else
  if Command = scClear then Clear else
  if Command = scFlush then
   begin
    if NeedToExport then
     begin
      jt.area.SetChanged(acfChanged, 'stat/update');
      jt.link.SetChanged(lcfChanged, 'stat/update');

      for K:=0 to jt.area.Count - 1 do
       FlushArea(jt.area.At(K));

      for K:=0 to jt.link.Count - 1 do
       FlushLink(jt.link.At(K));

      AreaPool^.Flush;
      FromNamePool^.Flush;
      FromAddressPool^.Flush;
      ToNamePool^.Flush;
      SubjectPool^.Flush;
      FromLinkPool^.Flush;
      CommonStater^.Flush;
     end;
   end else
  if Command = jtpcPluginSectionEnd then
   begin
    if rf = nil then
     jt.linker.Error(Pointer(Param), 'DATAFILE was not defined correctly');

    if Query <> nil then
     Query^.Check(Pointer(Param));
   end else
 end;

{ PluginHandleConfigSwitch }

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
 procedure ParseQuery;
  var
   Index: xInteger;
   Name: String;
  begin
   if Query <> nil then
    Query^.Check(Linker);

   Name:=StUpcase(jt.linker.ParseStringToken(Linker, Value));

   if Queries^.Search(@Name, Index) then
    jt.linker.Error(Linker, 'query named "' + Name + '" defined above');

   if Name = '' then
    jt.linker.Error(Linker, 'empty name cannot be specified');

   Query:=New(PQuery, Init(Name));

   Queries^.Insert(Query);
  end;
 function ParsePeriod: Longint;
  var
   Keyword: String;
   DT: TDateTime;
  function ParseValue(const Skip: Byte): Longint;
   var
    Value: Longint;
   begin
    Delete(Keyword, 1, Skip);

    if not Str2Longint(Keyword, Value) then
     jt.linker.Error(Linker, 'unable to parse number "' + Keyword + '"');

    ParseValue:=Value;
   end;
  begin
   Keyword:=jt.linker.ParseWord(Linker, Value);

   StUpcaseEx(Keyword);

   GetCurrentDateTime(DT);

   if Keyword = 'TODAY' then ParsePeriod:=GregorianToJulian(DT) else
   if Keyword = 'YESTERDAY' then ParsePeriod:=GregorianToJulian(DT) - 1 else
   if Keyword = 'LASTDAY' then ParsePeriod:=GregorianToJulian(DT) - 1 else
   if Keyword = 'LASTMONTH' then ParsePeriod:=GregorianToJulian(DT) - 31 else
   if Keyword = 'LASTYEAR' then ParsePeriod:=GregorianToJulian(DT) - 365 else
   if Copy(Keyword, 1, 9) = 'LASTDAYS:' then ParsePeriod:=GregorianToJulian(DT) - ParseValue(9) else
   if Copy(Keyword, 1, 11) = 'LASTMONTHS:' then ParsePeriod:=GregorianToJulian(DT) - ParseValue(11) * 31 else
   if Copy(Keyword, 1, 10) = 'LASTYEARS:' then ParsePeriod:=GregorianToJulian(DT) - ParseValue(10) * 365 else
    begin
     if not (Str2Word(ExtractWord(1, Keyword, ['/']), DT.Day) and
             Str2Word(ExtractWord(2, Keyword, ['/']), DT.Month) and
             Str2Word(ExtractWord(3, Keyword, ['/']), DT.Year)) then
      jt.linker.Error(Linker, 'failed to parse date "' + Keyword + '"');

     if not IsValidDateTime(DT) then
      jt.linker.Error(Linker, 'invalid date "' + Keyword + '"');

     ParsePeriod:=GregorianToJulian(DT);
    end;
  end;
 procedure ParseQueryPeriod;
  begin
   if (Query^.PeriodStart <> -1) or (Query^.PeriodEnd <> -1) then
    jt.linker.Error(Linker, 'PERIOD already defined for this query');

   Query^.PeriodStart:=ParsePeriod;

   if StUpcase(jt.linker.ParseWord(Linker, Value)) <> 'TILL' then
    jt.linker.Error(Linker, 'TILL expected');

   Query^.PeriodEnd:=ParsePeriod;

   if Query^.PeriodStart > Query^.PeriodEnd then
    jt.linker.Error(Linker, 'start point of period must not be later of end point');
  end;
 procedure ParseQueryPeriodUseDate;
  var
   Keyword: String;
  begin
   Keyword:=jt.linker.ParseWord(Linker, Value);

   StUpcaseEx(Keyword);

   if Keyword = 'WRITTEN' then Query^.PeriodUseDate:=pudWritten else
   if Keyword = 'ARRIVED' then Query^.PeriodUseDate:=pudArrived else
    jt.linker.Error(Linker, 'ARRIVED or WRITTEN expected');
  end;
 function ParseCondition: PCondition;
  var
   Keyword: String;
  begin
   Keyword:=jt.linker.ParseWord(Linker, Value);

   StUpcaseEx(Keyword);

   if Keyword = 'ANY' then ParseCondition:=New(PAnyCondition, Init) else
   if Keyword = 'AREA' then ParseCondition:=New(PAreaCondition, Init(Linker, Value)) else
   if Keyword = 'FROMNAME' then ParseCondition:=New(PFromNameCondition, Init(Linker, Value)) else
   if Keyword = 'TONAME' then ParseCondition:=New(PToNameCondition, Init(Linker, Value)) else
   if Keyword = 'FROMADDRESS' then ParseCondition:=New(PFromAddressCondition, Init(Linker, Value)) else
   if Keyword = 'SUBJECT' then ParseCondition:=New(PSubjectCondition, Init(Linker, Value)) else
   if Keyword = 'FROMLINK' then ParseCondition:=New(PFromLinkCondition, Init(Linker, Value)) else
   if Keyword = 'LINK' then ParseCondition:=New(PLinkCondition, Init(Linker, Value)) else
    jt.linker.Error(Linker, 'unknown condition keyword "' + Keyword + '"');
  end;
 procedure ParseQueryInclude;
  begin
   Query^.Conditions^.Insert(ParseCondition);
  end;
 procedure ParseQueryExclude;
  begin
   Query^.Conditions^.Insert(New(PNotCondition, Init(ParseCondition)));
  end;
 procedure ParseQueryReport;
  var
   Keyword: String;
  begin
   Keyword:=jt.linker.ParseWord(Linker, Value);

   StUpcaseEx(Keyword);

   if Keyword = 'AREASIMPORTEXPORT' then Query^.Reports^.Insert(New(PAreasImportExportReport, Init(Linker, Value))) else
   if Keyword = 'AREASNOTRAFFIC' then Query^.Reports^.Insert(New(PAreasNoTrafficReport, Init('AreasNoTrafficReport'))) else
   if Keyword = 'LINKSIMPORTEXPORT' then Query^.Reports^.Insert(New(PLinksImportExportReport,
    Init('LinksImportExportReport'))) else
   if Keyword = 'SETSUBJECT' then Query^.Reports^.Insert(New(PSetSubjectReport, Init(Linker, Value))) else
   if Keyword = 'EJECT' then Query^.Reports^.Insert(New(PEjectReport, Init('Eject'))) else
   if Keyword = 'AREASUMMARY' then Query^.Reports^.Insert(New(PAreaSummaryReport, Init)) else
   if Keyword = 'AREAWRITERSTOP' then Query^.Reports^.Insert(New(PAreaWritersTop, Init(Linker, Value, 'AreaWritersTop'))) else
   if Keyword = 'AREAREADERSTOP' then Query^.Reports^.Insert(New(PAreaReadersTop, Init(Linker, Value, 'AreaReadersTop'))) else
   if Keyword = 'AREASUBJECTSTOP' then Query^.Reports^.Insert(New(PAreaSubjectsTop,
    Init(Linker, Value, 'AreaSubjectsTop'))) else
   if Keyword = 'AREASIZESTOP' then Query^.Reports^.Insert(New(PAreaSizesTop, Init(Linker, Value, 'AreaSizesTop'))) else
   if Keyword = 'AREAQUOTERSTOP' then Query^.Reports^.Insert(New(PAreaQuotersTop, Init(Linker, Value, 'AreaQuotersTop'))) else
   if Keyword = 'AREAARRIVALTOP' then Query^.Reports^.Insert(New(PAreaArrivalTop, Init(Linker, Value, 'AreaArrivalTop'))) else
   if Keyword = 'AREADAYSGRAPHIC' then Query^.Reports^.Insert(New(PAreaDaysGraphic, Init)) else
   if Keyword = 'AREADAYOFWEEKGRAPHIC' then Query^.Reports^.Insert(New(PAreaDayOfWeekGraphic,
    Init('AreaDayOfWeekGraphic'))) else
   if Keyword = 'AREATIMEGRAPHIC' then Query^.Reports^.Insert(New(PAreaTimeGraphic, Init('AreaTimeGraphic'))) else
    jt.linker.Error(Linker, 'unknown report "' + Keyword + '"');
  end;
 procedure ParseQueryPiper;
  var
   S: String;
  begin
   S:=jt.linker.ParseStringToken(Linker, Value);

   if S = '' then
    jt.linker.Error(Linker, 'well.. now I know that you''re really crazy. never use empty piper name.');

   pipeCheckName(S, Linker);

   if Query^.Piper <> nil then
    jt.linker.Error(Linker, 'PIPER was already defined');

   Query^.Piper:=NewStr(S);
  end;
 function ParseChar: Char;
  var
   S: String;
  begin
   S:=jt.linker.ParseStringToken(Linker, Value);

   if Length(S) <> 1 then
    jt.linker.Error(Linker, 'single char expression expected');

   ParseChar:=S[1];
  end;
 begin
  if Keyword = 'GRAPHFILLEDCHAR' then FilledChar:=ParseChar else
  if Keyword = 'GRAPHSPACECHAR' then SpaceChar:=ParseChar else
  if Keyword = 'DATAFILE' then
   if rf = nil then
    begin
     //rf:=jt.rf.Create(jt.linker.ParseStringToken(Linker, Value), rffNone);
     //from todo
     rf:=jt.rf.Create(jt.linker.ParseStringToken(Linker, Value), rffForcedPack);

     if rf = nil then
      jt.linker.Error(Linker, 'failed to create resourcefile object');
    end
   else
    jt.linker.Error(Linker, 'redefinition of DATAFILE') else
  if Keyword = 'QUERY' then ParseQuery else
   if Query = nil then jt.linker.Error(Linker, 'QUERY must be specified before') else
    if Keyword = 'PERIOD' then ParseQueryPeriod else
    if Keyword = 'USEDATE' then ParseQueryPeriodUseDate else
    if Keyword = 'INCLUDECONDITION' then ParseQueryInclude else
    if Keyword = 'EXCLUDECONDITION' then ParseQueryExclude else
    if Keyword = 'REPORT' then ParseQueryReport else
    if Keyword = 'PIPER' then ParseQueryPiper else
     jt.linker.Error(Linker, 'unknown keyword');
 end;

{ PluginHandleAreaSwitch }

function PluginHandleAreaSwitch(const Area: Pointer; const Keyword: String; Value: String; const Linker: Pointer): Boolean;
  export;
 var
  st: Pointer;
 begin
  st:=jt.area.st(Area);

  PluginHandleAreaSwitch:=True;

  if Keyword = 'LASTTRAFFICIN' then jt.st.Add(st, 'LastTraffic.In', Pointer(ParseUnixDateTime(Linker, Value)), nil) else
  if Keyword = 'LASTTRAFFICOUT' then jt.st.Add(st, 'LastTraffic.Out', Pointer(ParseUnixDateTime(Linker, Value)), nil) else
  if Keyword = 'TOTALTRAFFICIN' then jt.st.Add(st, 'TotalTraffic.In', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
  if Keyword = 'TOTALTRAFFICOUT' then
   jt.st.Add(st, 'TotalTraffic.Out', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
  if Keyword = 'TOTALCOUNTIN' then jt.st.Add(st, 'TotalCount.In', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
  if Keyword = 'TOTALCOUNTOUT' then jt.st.Add(st, 'TotalCount.Out', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
   PluginHandleAreaSwitch:=False;
 end;

{ PluginExportAreaSwitches }

procedure PluginExportAreaSwitches(const Area, Linker: Pointer); export;
 var
  st: Pointer;
  UDT, Traffic, Count: Longint;
 begin
  st:=jt.area.st(Area);


  UDT:=Longint(jt.st.Get(st, 'LastTraffic.In'));

  if UDT <> 0 then
   jt.linker.ExportLine(Linker, ' LastTrafficIn ' + UnparseUnixDateTime(Linker, UDT));


  UDT:=Longint(jt.st.Get(st, 'LastTraffic.Out'));

  if UDT <> 0 then
   jt.linker.ExportLine(Linker, ' LastTrafficOut ' + UnparseUnixDateTime(Linker, UDT));


  Traffic:=Longint(jt.st.Get(st, 'TotalTraffic.In'));

  if Traffic > 0 then
   jt.linker.ExportLine(Linker, ' TotalTrafficIn ' + jt.linker.UnparseNumber(Linker, Traffic));


  Traffic:=Longint(jt.st.Get(st, 'TotalTraffic.Out'));

  if Traffic > 0 then
   jt.linker.ExportLine(Linker, ' TotalTrafficOut ' + jt.linker.UnparseNumber(Linker, Traffic));


  Count:=Longint(jt.st.Get(st, 'TotalCount.In'));

  if Count > 0 then
   jt.linker.ExportLine(Linker, ' TotalCountIn ' + jt.linker.UnparseNumber(Linker, Count));


  Count:=Longint(jt.st.Get(st, 'TotalCount.Out'));

  if Count > 0 then
   jt.linker.ExportLine(Linker, ' TotalCountOut ' + jt.linker.UnparseNumber(Linker, Count));
 end;

{ PluginHandleLinkSwitch }

function PluginHandleLinkSwitch(const Link: Pointer; const Keyword: String; Value: String; const Linker: Pointer): Boolean;
 export;
 var
  st: Pointer;
 begin
  st:=jt.link.st(Link);

  PluginHandleLinkSwitch:=True;

  if Keyword = 'LASTTRAFFICIN' then jt.st.Add(st, 'LastTraffic.In', Pointer(ParseUnixDateTime(Linker, Value)), nil) else
  if Keyword = 'LASTTRAFFICOUT' then jt.st.Add(st, 'LastTraffic.Out', Pointer(ParseUnixDateTime(Linker, Value)), nil) else
  if Keyword = 'TOTALTRAFFICIN' then jt.st.Add(st, 'TotalTraffic.In', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
  if Keyword = 'TOTALTRAFFICOUT' then
   jt.st.Add(st, 'TotalTraffic.Out', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
  if Keyword = 'TOTALCOUNTIN' then jt.st.Add(st, 'TotalCount.In', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
  if Keyword = 'TOTALCOUNTOUT' then jt.st.Add(st, 'TotalCount.Out', Pointer(jt.linker.ParseNumber(Linker, Value)), nil) else
   PluginHandleLinkSwitch:=False;
 end;

{ PluginExportLinkSwitches }

procedure PluginExportLinkSwitches(const Link, Linker: Pointer); export;
 var
  st: Pointer;
  UDT, Traffic, Count: Longint;
 begin
  st:=jt.link.st(Link);

  UDT:=Longint(jt.st.Get(st, 'LastTraffic.In'));

  if UDT <> 0 then
   jt.linker.ExportLine(Linker, ' LastTrafficIn ' + UnparseUnixDateTime(Linker, UDT));


  UDT:=Longint(jt.st.Get(st, 'LastTraffic.Out'));

  if UDT <> 0 then
   jt.linker.ExportLine(Linker, ' LastTrafficOut ' + UnparseUnixDateTime(Linker, UDT));


  Traffic:=Longint(jt.st.Get(st, 'TotalTraffic.In'));

  if Traffic > 0 then
   jt.linker.ExportLine(Linker, ' TotalTrafficIn ' + jt.linker.UnparseNumber(Linker, Traffic));


  Traffic:=Longint(jt.st.Get(st, 'TotalTraffic.Out'));

  if Traffic > 0 then
   jt.linker.ExportLine(Linker, ' TotalTrafficOut ' + jt.linker.UnparseNumber(Linker, Traffic));


  Count:=Longint(jt.st.Get(st, 'TotalCount.In'));

  if Count > 0 then
   jt.linker.ExportLine(Linker, ' TotalCountIn ' + jt.linker.UnparseNumber(Linker, Count));


  Count:=Longint(jt.st.Get(st, 'TotalCount.Out'));

  if Count > 0 then
   jt.linker.ExportLine(Linker, ' TotalCountOut ' + jt.linker.UnparseNumber(Linker, Count));
 end;

{ PluginHandleCmdlineSwitch }

function PluginHandleCmdlineSwitch(Switch: String): Boolean; export;
 function ParseDebugSwitches: Boolean;
  begin
   ParseDebugSwitches:=True;

   if Switch = 'STATDEBUGQUERY' then DebugQuery:=True else
   if Switch = 'STATDEBUGLOGLINK' then DebugLogLink:=True else
   if Switch = 'STATDEBUGLOGAREA' then DebugLogArea:=True else
    ParseDebugSwitches:=False;
  end;
 begin
  StUpcaseEx(Switch);

  if Copy(Switch, 1, 4) = 'STAT' then
   PluginHandleCmdlineSwitch:=
     ParsePipeSwitch(Switch, 'STATINFO', StatPlugin, scInfo, cwEarliest, False) or
     ParsePipeSwitch(Switch, 'STATCLEAR', StatPlugin, scClear, cwEarliest, False) or
     ParsePipeSwitch(Switch, 'STAT', StatPlugin, scQuery, cwLatest, True) or
     ParseDebugSwitches
  else
   PluginHandleCmdlineSwitch:=False;
 end;

{ PluginExportAreasHeader }

procedure PluginExportAreasHeader(const Linker: Pointer); export;
 begin
  jt.linker.ExportLine(Linker, '; ' + StatName + ' switches:');
  jt.linker.ExportLine(Linker, ';  LastTrafficIn UDT');
  jt.linker.ExportLine(Linker, ';  LastTrafficOut UDT');
  jt.linker.ExportLine(Linker, ';  TotalTrafficIn number');
  jt.linker.ExportLine(Linker, ';  TotalTrafficOut number');
  jt.linker.ExportLine(Linker, ';');
 end;

{ PluginExportLinksHeader }

procedure PluginExportLinksHeader(const Linker: Pointer); export;
 begin
  jt.linker.ExportLine(Linker, '; ' + StatName + ' switches:');
  jt.linker.ExportLine(Linker, ';  LastTrafficIn UDT');
  jt.linker.ExportLine(Linker, ';  LastTrafficOut UDT');
  jt.linker.ExportLine(Linker, ';  TotalTrafficIn number');
  jt.linker.ExportLine(Linker, ';  TotalTrafficOut number');
  jt.linker.ExportLine(Linker, ';');
 end;

{ PluginShowHelp }

procedure PluginShowHelp; export;
 begin
  jt.PrintStr(' STAT:queryname   execute query "queryname"'#13#10);
  jt.PrintStr(' STATCLEAR        clear permanent counters (in areas.ctl)'#13#10);
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleConfigSwitch,
 PluginHandleAreaSwitch,
 PluginExportAreaSwitches,
 PluginHandleLinkSwitch,
 PluginExportLinkSwitches,
 PluginHandleCmdlineSwitch,
 PluginExportAreasHeader,
 PluginExportLinksHeader,
 PluginShowHelp;

begin
 Assign(Output, '');
 Rewrite(Output);
end.
