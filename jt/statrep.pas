unit StatRep;

interface
uses
     Objects,

     Wizard,

     jtMHLcmn,

     StatCmn,

     PlugAPI,
     PlugUTIL;

const
 colMaxWidth                    = 79;

 colieAreaWidth                 = 51;
 colieLinkWidth                 = 23;
 colieImportCountWidth          = 6;
 colieImportPercentWidth        = 5;
 colieExportCountWidth          = 6;
 colieExportPercentWidth        = 5;

 colntAreaWidth                 = 53;
 colntLastImportWidth           = 11;
 colntLastExportWidth           = 11;

type
 PReport = ^TReport;
 TReport = object(TObject)
  ReportName: PString;
  Hash: String[8];
  Areas: PAreas;
  Links: PLinks;
  Query: Pointer;

  constructor Init(const AReportName: String);
  procedure Prepare(const AAreas: PAreas; const ALinks: PLinks; const AQuery: Pointer); virtual;
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
  procedure Unprepare; virtual;
  function GetDate(var LogRecord: TLogRecord): Longint; virtual;
  destructor Done; virtual;
 public
  function PeriodTitle: String;
 end;

 PAreasImportExportReport = ^TAreasImportExportReport;
 TAreasImportExportReport = object(TReport)
  Mode: (aieMessages, aieBytes);

  constructor Init(const Linker: Pointer; var Value: String);
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
 end;

 PAreasNoTrafficReport = ^TAreasNoTrafficReport;
 TAreasNoTrafficReport = object(TReport)
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
 end;

 PLinksImportExportReport = ^TLinksImportExportReport;
 TLinksImportExportReport = object(TReport)
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
 end;

 PSetSubjectReport = ^TSetSubjectReport;
 TSetSubjectReport = object(TReport)
  NewSubject: PString;

  constructor Init(const Linker: Pointer; var Value: String);
  function Produce(var msg: Pointer): Boolean; virtual;
  destructor Done; virtual;
 end;

 PEjectReport = ^TEjectReport;
 TEjectReport = object(TReport)
  function Produce(var msg: Pointer): Boolean; virtual;
 end;

 PReports = ^TReports;
 TReports = object(TCollection)
  procedure Prepare(const AAreas: PAreas; const ALinks: PLinks; const AQuery: Pointer); virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
  procedure Unprepare; virtual;
 end;

implementation
uses
     StatQue;

{ TReport }

constructor TReport.Init(const AReportName: String);
 begin
  inherited Init;

  ReportName:=NewStr(AReportName);
  Hash:=HexL(Clock);
 end;

procedure TReport.Prepare(const AAreas: PAreas; const ALinks: PLinks; const AQuery: Pointer);
 begin
  Areas:=AAreas;
  Links:=ALinks;
  Query:=AQuery;
 end;

procedure TReport.Clear;
 begin
 end;

function TReport.Gather(var LogRecord: TLogRecord): Boolean;
 begin
  Gather:=True;
 end;

function TReport.Produce(var msg: Pointer): Boolean;
 begin
  Abstract;
 end;

procedure TReport.Unprepare;
 begin
  Clear;
 end;

function TReport.GetDate(var LogRecord: TLogRecord): Longint;
 begin
  case PQuery(Query)^.PeriodUseDate of
   pudWritten: GetDate:=LogRecord.WrittenUDT;
   pudArrived: GetDate:=LogRecord.ArrivedUDT;
  end;
 end;

destructor TReport.Done;
 begin
  DisposeStr(ReportName);

  inherited Done;
 end;

{ public methods }

function TReport.PeriodTitle: String;
 begin
  if PQuery(Query)^.PeriodStart = PQuery(Query)^.PeriodEnd then
   PeriodTitle:=JulianToStr(PQuery(Query)^.PeriodStart)
  else
   PeriodTitle:=JulianToStr(PQuery(Query)^.PeriodStart) + ' till ' + JulianToStr(PQuery(Query)^.PeriodEnd);
 end;

{ TAreasImportExportReport }

constructor TAreasImportExportReport.Init(const Linker: Pointer; var Value: String);
 var
  Keyword: String;
 begin
  inherited Init('AreasImportExport');

  Keyword:=jt.linker.ParseWord(Linker, Value);

  StUpcaseEx(Keyword);

  if Keyword = 'MESSAGES' then Mode:=aieMessages else
  if Keyword = 'BYTES' then Mode:=aieBytes else
   jt.linker.Error(Linker, 'MESSAGES or BYTES expected');
 end;

procedure TAreasImportExportReport.Clear;
 procedure Perform(const Area: Pointer); far;
  var
   st: Pointer;
  begin
   st:=jt.area.st(Area);

   case Mode of
    aieMessages:
     begin
      jt.st.Remove(st, Hash + '.In.Count');
      jt.st.Remove(st, Hash + '.Out.Count');
     end;
    aieBytes:
     begin
      jt.st.Remove(st, Hash + '.Out.Size');
      jt.st.Remove(st, Hash + '.In.Size');
     end;
   end;
  end;
 begin
  Areas^.ForEach(@Perform);
 end;

function TAreasImportExportReport.Gather(var LogRecord: TLogRecord): Boolean;
 var
  Area, st: Pointer;
 begin
  if (LogRecord.Source and (msTossAreaIn or msTossAreaOut) <> 0) and lrQueryArea(LogRecord, Area, st) then
   if LogRecord.Source and msTossAreaIn <> 0 then
    if Mode = aieMessages then
     jt.st.Inc(st, Hash + '.In.Count', LogRecord.TotalCount)
    else
     jt.st.Inc(st, Hash + '.In.Size', LogRecord.TotalTraffic)
   else
    if Mode = aieMessages then
     jt.st.Inc(st, Hash + '.Out.Count', LogRecord.TotalCount)
    else
     jt.st.Inc(st, Hash + '.Out.Size', LogRecord.TotalTraffic);

  Gather:=True;
 end;

function TAreasImportExportReport.Produce(var msg: Pointer): Boolean;
 var
  TotalCount, TotalIn, TotalOut: Longint;
 procedure Before(const Area: Pointer); far;
  var
   st: Pointer;
  begin
   st:=jt.area.st(Area);

   case Mode of
    aieMessages:
     if (jt.st.Get(st, Hash + '.In.Count') <> nil) or (jt.st.Get(st, Hash + '.Out.Count') <> nil) then
      begin
       Inc(TotalCount);

       Inc(TotalIn, Longint(jt.st.Get(st, Hash + '.In.Count')));
       Inc(TotalOut, Longint(jt.st.Get(st, Hash + '.Out.Count')));
      end;
    aieBytes:
     if (jt.st.Get(st, Hash + '.In.Size') <> nil) or (jt.st.Get(st, Hash + '.Out.Size') <> nil) then
      begin
       Inc(TotalCount);

       Inc(TotalIn, Longint(jt.st.Get(st, Hash + '.In.Size')));
       Inc(TotalOut, Longint(jt.st.Get(st, Hash + '.Out.Size')));
      end;
   end;
  end;
 procedure Perform(const Area: Pointer); far;
  function Fix(const Value: Longint): Longint;
   begin
    if Value = 0 then
     Fix:=1
    else
     Fix:=Value;
   end;
  var
   st: Pointer;
   CountIn, CountOut: Longint;
  begin
   st:=jt.area.st(Area);

   case Mode of
    aieMessages:
     if (jt.st.Get(st, Hash + '.In.Count') <> nil) or (jt.st.Get(st, Hash + '.Out.Count') <> nil) then
      begin
       CountIn:=Longint(jt.st.Get(st, Hash + '.In.Count'));
       CountOut:=Longint(jt.st.Get(st, Hash + '.Out.Count'));

       jt.msg.Add(msg, ' ' + Pad(jt.area.GetName(Area)^, 51) +
                       ' ' + LeftPad(Long2Str(CountIn), 6) +
                       ' ' + LeftPad(Real2Str(CountIn / Fix(TotalIn) * 100, 3, 1), 5) +
                       ' ' + LeftPad(Long2Str(CountOut), 6) +
                       ' ' + LeftPad(Real2Str(CountOut / Fix(TotalOut) * 100, 3, 1), 5));
      end;
    aieBytes:
     if (jt.st.Get(st, Hash + '.In.Size') <> nil) or (jt.st.Get(st, Hash + '.Out.Size') <> nil) then
      begin
       CountIn:=Longint(jt.st.Get(st, Hash + '.In.Size'));
       CountOut:=Longint(jt.st.Get(st, Hash + '.Out.Size'));

       jt.msg.Add(msg, ' ' + Pad(jt.area.GetName(Area)^, 51) +
                       ' ' + LeftPad(SizeToStr(CountIn, 6), 6) +
                       ' ' + LeftPad(Real2Str(CountIn / Fix(TotalIn) * 100, 3, 1), 5) +
                       ' ' + LeftPad(SizeToStr(CountOut, 6), 6) +
                       ' ' + LeftPad(Real2Str(CountOut / Fix(TotalOut) * 100, 3, 1), 5));
      end;
   end;
  end;
 begin
  case Mode of
   aieMessages: jt.msg.Add(msg, 'Areas import/export information (messages) for ' + PeriodTitle + ':');
   aieBytes: jt.msg.Add(msg, 'Areas import/export information (bytes) for ' + PeriodTitle + ':');
  end;

  jt.msg.Add(msg, '');

  jt.msg.Add(msg, ' ' + Pad('Area name', 51) +
                  ' ' + LeftPad('Import', 6) +
                  ' ' + LeftPad('% ', 5) +
                  ' ' + LeftPad('Export', 6) +
                  ' ' + LeftPad('% ', 5));

  jt.msg.Add(msg, ' ' + PadCh('', '-', 51) +
                  ' ' + LeftPadCh('', '-', 6) +
                  ' ' + LeftPadCh('', '-', 5) +
                  ' ' + LeftPadCh('', '-', 6) +
                  ' ' + LeftPadCh('', '-', 5));

  TotalCount:=0;
  TotalIn:=0;
  TotalOut:=0;

  Areas^.ForEach(@Before);
  Areas^.ForEach(@Perform);

  if TotalCount = 0 then
   jt.msg.Add(msg, Center('*** No information for this period available ***', colMaxWidth));

  jt.msg.Add(msg, ' ' + PadCh('', '-', 51) +
                  ' ' + LeftPadCh('', '-', 6) +
                  ' ' + LeftPadCh('', '-', 5) +
                  ' ' + LeftPadCh('', '-', 6) +
                  ' ' + LeftPadCh('', '-', 5));

  case Mode of
   aieMessages:
    jt.msg.Add(msg, ' ' + Pad('Total ' + Long2Str(TotalCount) + ' area' + _s(TotalCount), 51) +
                    ' ' + LeftPad(Long2Str(TotalIn), 6) +
                    ' ' + LeftPad(Real2Str(100, 3, 1), 5) +
                    ' ' + LeftPad(Long2Str(TotalOut), 6) +
                    ' ' + LeftPad(Real2Str(100, 3, 1), 5));
   aieBytes:
    jt.msg.Add(msg, ' ' + Pad('Total ' + Long2Str(TotalCount) + ' area' + _s(TotalCount), 51) +
                    ' ' + LeftPad(SizeToStr(TotalIn, 6), 6) +
                    ' ' + LeftPad(Real2Str(100, 3, 1), 5) +
                    ' ' + LeftPad(SizeToStr(TotalOut, 6), 6) +
                    ' ' + LeftPad(Real2Str(100, 3, 1), 5));
  end;

  jt.msg.Add(msg, '');

  Produce:=True;
 end;

{ TAreasNoTrafficReport }

procedure TAreasNoTrafficReport.Clear;
 procedure Perform(const Area: Pointer); far;
  begin
   jt.st.Remove(jt.area.st(Area), Hash + '.WasTraffic');
  end;
 begin
  Areas^.ForEach(@Perform);
 end;

function TAreasNoTrafficReport.Gather(var LogRecord: TLogRecord): Boolean;
 var
  Area, st: Pointer;
 begin
  if ((LogRecord.SourceType and mstMessage <> 0) and (LogRecord.Source and msMessageInOut <> 0)) or
     ((LogRecord.SourceType and mstArea <> 0) and (LogRecord.Source and msTossAreaInOut <> 0)) then
   if lrQueryArea(LogRecord, Area, st) then
    jt.st.Inc(st, Hash + '.WasTraffic', 1);

  Gather:=True;
 end;

function TAreasNoTrafficReport.Produce(var msg: Pointer): Boolean;
 var
  TotalCount: Longint;
 function Check(const Area: Pointer): Boolean; far;
  begin
   Check:=jt.st.Get(jt.area.st(Area), Hash + '.WasTraffic') = nil;
  end;
 procedure Perform(const Area: Pointer); far;
  function DateTimeToStr(const DateTime: Longint): String;
   var
    DT: TDateTime;
   begin
    if DateTime = 0 then
     DateTimeToStr:='    n/a    '
    else
     begin
      UnixDateTimeToDateTime(DateTime, DT);

      DateTimeToStr:=lz(DT.Day) + ' ' + MonthNumberToMonthString(DT.Month) + ' ' + Long2Str(DT.Year);
     end;
   end;
  var
   LastImport, LastExport: Longint;
   st: Pointer;
  begin
   st:=jt.area.st(Area);

   if jt.st.Get(st, Hash + '.WasTraffic') = nil then
    begin
     LastImport:=Longint(jt.st.Get(st, 'LastTraffic.In'));
     LastExport:=Longint(jt.st.Get(st, 'LastTraffic.Out'));

     jt.msg.Add(msg, ' ' + Pad(jt.area.GetName(Area)^, colntAreaWidth) +
                     ' ' + DateTimeToStr(LastImport) +
                     ' ' + DateTimeToStr(LastExport));

     Inc(TotalCount);
    end;
  end;
 begin
  if Areas^.FirstThat(@Check) = nil then
   begin
    jt.msg.Add(msg, 'There was traffic in all areas for ' + PeriodTitle + '.');
    jt.msg.Add(msg, '');

    Produce:=True;

    Exit;
   end;

  jt.msg.Add(msg, 'The following areas has no traffic for ' + PeriodTitle + ':');
  jt.msg.Add(msg, '');

  jt.msg.Add(msg, ' ' + Pad('Areas with no traffic', colntAreaWidth) +
                  ' ' + Center('Last import', colntLastImportWidth) +
                  ' ' + Center('Last export', colntLastExportWidth));

  jt.msg.Add(msg, ' ' + PadCh('', '-', colntAreaWidth) +
                  ' ' + PadCh('', '-', colntLastImportWidth) +
                  ' ' + PadCh('', '-', colntLastExportWidth));

  TotalCount:=0;

  Areas^.ForEach(@Perform);

  jt.msg.Add(msg, ' ' + PadCh('', '-', colntAreaWidth) +
                  ' ' + PadCh('', '-', colntLastImportWidth) +
                  ' ' + PadCh('', '-', colntLastExportWidth));

  jt.msg.Add(msg, ' Total ' + Long2Str(TotalCount) + ' area' + _s(TotalCount));
  jt.msg.Add(msg, '');

  Produce:=True;
 end;

{ TLinksImportExportReport }

procedure TLinksImportExportReport.Clear;
 procedure Perform(const Link: Pointer); far;
  var
   st: Pointer;
  begin
   st:=jt.link.st(Link);

   jt.st.Remove(st, Hash + '.In.Count');
   jt.st.Remove(st, Hash + '.Out.Count');
   jt.st.Remove(st, Hash + '.In.Size');
   jt.st.Remove(st, Hash + '.Out.Size');
  end;
 begin
  Links^.ForEach(@Perform);
 end;

function TLinksImportExportReport.Gather(var LogRecord: TLogRecord): Boolean;
 var
  Link, st: Pointer;
 begin
  if (LogRecord.Source and msTossLinkIn <> 0) and (LogRecord.SourceType and mstLink <> 0) then
   begin
    Link:=jt.link.Seek(lrGetLink(LogRecord)^);

    if Link <> nil then
     begin
      st:=jt.link.st(Link);

      jt.st.Inc(st, Hash + '.In.Count', LogRecord.TotalCount);
      jt.st.Inc(st, Hash + '.In.Size', LogRecord.TotalTraffic);
     end;
   end else
  if (LogRecord.Source and msTossLinkOut <> 0) and (LogRecord.SourceType and mstLink <> 0) then
   begin
    Link:=jt.link.Seek(lrGetLink(LogRecord)^);

    if Link <> nil then
     begin
      st:=jt.link.st(Link);

      jt.st.Inc(st, Hash + '.Out.Count', LogRecord.TotalCount);
      jt.st.Inc(st, Hash + '.Out.Size', LogRecord.TotalTraffic);
     end;
   end;

  Gather:=True;
 end;

function TLinksImportExportReport.Produce(var msg: Pointer): Boolean;
 var
  TotalCount: Longint;
  TotalCountIn, TotalCountOut: Longint;
  TotalSizeIn, TotalSizeOut: Longint;
 procedure Before(const Link: Pointer); far;
  var
   CountIn, CountOut: Longint;
   SizeIn, SizeOut: Longint;
   st: Pointer;
  begin
   st:=jt.link.st(Link);

   CountIn:=Longint(jt.st.Get(st, Hash + '.In.Count'));
   CountOut:=Longint(jt.st.Get(st, Hash + '.Out.Count'));
   SizeIn:=Longint(jt.st.Get(st, Hash + '.In.Size'));
   SizeOut:=Longint(jt.st.Get(st, Hash + '.Out.Size'));

   if (CountIn <> 0) or (CountOut <> 0) then
    begin
     Inc(TotalCount);

     Inc(TotalCountIn, CountIn);
     Inc(TotalCountOut, CountOut);
     Inc(TotalSizeIn, SizeIn);
     Inc(TotalSizeOut, SizeOut);
    end;
  end;
 procedure Perform(const Link: Pointer); far;
  function Fix(const Value: Longint): Longint;
   begin
    if Value = 0 then
     Fix:=1
    else
     Fix:=Value;
   end;
  var
   Address: TAddress;
   CountIn, CountOut: Longint;
   SizeIn, SizeOut: Longint;
   st: Pointer;
  begin
   st:=jt.link.st(Link);

   jt.link.GetAddress(Link, Address);

   CountIn:=Longint(jt.st.Get(st, Hash + '.In.Count'));
   CountOut:=Longint(jt.st.Get(st, Hash + '.Out.Count'));
   SizeIn:=Longint(jt.st.Get(st, Hash + '.In.Size'));
   SizeOut:=Longint(jt.st.Get(st, Hash + '.Out.Size'));

   if (CountIn <> 0) or (CountOut <> 0) then
    begin
     jt.msg.Add(msg, ' ' + Pad(AddressToStrEx(Address), colieLinkWidth) +

                    '  ' + LeftPad(Long2Str(CountIn), 6) +
                     ' ' + LeftPad(Real2Str(CountIn / Fix(TotalCountIn) * 100, 3, 1), 5) +
                     ' ' + LeftPad(Long2Str(CountOut), 6) +
                     ' ' + LeftPad(Real2Str(CountOut / Fix(TotalCountOut) * 100, 3, 1), 5) +

                    '  ' + LeftPad(SizeToStr(SizeIn, 6), 6) +
                     ' ' + LeftPad(Real2Str(SizeIn / Fix(TotalSizeIn) * 100, 3, 1), 5) +
                     ' ' + LeftPad(SizeToStr(SizeOut, 6), 6) +
                     ' ' + LeftPad(Real2Str(SizeOut / Fix(TotalSizeOut) * 100, 3, 1), 5));
    end;
  end;
 begin
  TotalCount:=0;
  TotalCountIn:=0;
  TotalCountOut:=0;
  TotalSizeIn:=0;
  TotalSizeOut:=0;

  jt.msg.Add(msg, 'Links import/export information for ' + PeriodTitle + ':');
  jt.msg.Add(msg, '');

  jt.msg.Add(msg, ' ' + Pad('', colieLinkWidth) +

                 '  ' + Center('Messages', colieImportCountWidth + colieImportPercentWidth + colieExportCountWidth +
                                           colieImportPercentWidth + 3) +
                 '  ' + Center('Bytes', colieImportCountWidth + colieImportPercentWidth + colieExportCountWidth +
                                        colieImportPercentWidth + 3));

  jt.msg.Add(msg, ' ' + Pad('Link address', colieLinkWidth) +
                 '  ' + Pad('Import', colieImportCountWidth) +
                  ' ' + LeftPad('% ', colieImportPercentWidth) +
                  ' ' + Pad('Export', colieExportCountWidth) +
                  ' ' + LeftPad('% ', colieImportPercentWidth) +
                 '  ' + Pad('Import', colieImportCountWidth) +
                  ' ' + LeftPad('% ', colieImportPercentWidth) +
                  ' ' + Pad('Export', colieExportCountWidth) +
                  ' ' + LeftPad('% ', colieImportPercentWidth));

  jt.msg.Add(msg, ' ' + PadCh('', '-', colieLinkWidth) +
                 '  ' + PadCh('', '-', colieImportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth) +
                  ' ' + PadCh('', '-', colieExportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth) +
                 '  ' + PadCh('', '-', colieImportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth) +
                  ' ' + PadCh('', '-', colieExportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth));

  TotalCount:=0;

  Links^.ForEach(@Before);

  if TotalCount = 0 then
   jt.msg.Add(msg, Center('*** No information for this period available ***', colMaxWidth))
  else
   Links^.ForEach(@Perform);

  jt.msg.Add(msg, ' ' + PadCh('', '-', colieLinkWidth) +
                 '  ' + PadCh('', '-', colieImportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth) +
                  ' ' + PadCh('', '-', colieExportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth) +
                 '  ' + PadCh('', '-', colieImportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth) +
                  ' ' + PadCh('', '-', colieExportCountWidth) +
                  ' ' + PadCh('', '-', colieImportPercentWidth));

  jt.msg.Add(msg, ' ' + Pad('Total ' + Long2Str(TotalCount) + ' link' + _s(TotalCount), colieLinkWidth) +

                 '  ' + LeftPad(Long2Str(TotalCountIn), 6) +
                  ' ' + LeftPad(Real2Str(100, 3, 1), 5) +
                  ' ' + LeftPad(Long2Str(TotalCountOut), 6) +
                  ' ' + LeftPad(Real2Str(100, 3, 1), 5) +

                 '  ' + LeftPad(SizeToStr(TotalSizeIn, 6), 6) +
                  ' ' + LeftPad(Real2Str(100, 3, 1), 5) +
                  ' ' + LeftPad(SizeToStr(TotalSizeOut, 6), 6) +
                  ' ' + LeftPad(Real2Str(100, 3, 1), 5));

  jt.msg.Add(msg, '');

  Produce:=True;
 end;

{ TSetSubjectReport }

constructor TSetSubjectReport.Init(const Linker: Pointer; var Value: String);
 begin
  inherited Init('SetSubject');

  NewSubject:=NewStr(jt.linker.ParseStringToken(Linker, Value));
 end;

function TSetSubjectReport.Produce(var msg: Pointer): Boolean;
 begin
  jt.msg.SetSubject(msg, GetPString(NewSubject));

  Produce:=True;
 end;

destructor TSetSubjectReport.Done;
 begin
  DisposeStr(NewSubject);

  inherited Done;
 end;

{ TEjectReport }

function TEjectReport.Produce(var msg: Pointer): Boolean;
 begin
  PQuery(Query)^.ProcessMessage(msg);

  msg:=PQuery(Query)^.CreateMessage;

  Produce:=True;
 end;

{ TReports }

procedure TReports.Prepare(const AAreas: PAreas; const ALinks: PLinks; const AQuery: Pointer);
 procedure Perform(const Report: PReport); far;
  begin
   Report^.Prepare(AAreas, ALinks, AQuery);
  end;
 begin
  ForEach(@Perform);
 end;

function TReports.Gather(var LogRecord: TLogRecord): Boolean;
 function Perform(const Report: PReport): Boolean; far;
  begin
   Perform:=not Report^.Gather(LogRecord);
  end;
 begin
  Gather:=FirstThat(@Perform) = nil;
 end;

function TReports.Produce(var msg: Pointer): Boolean;
 function Perform(const Report: PReport): Boolean; far;
  begin
   if DebugQuery then
    jt.LogWrite('~', 'StatQuery: producing report ' + Report^.ReportName^);

   Perform:=not Report^.Produce(msg);
  end;
 begin
  Produce:=FirstThat(@Perform) = nil;
 end;

procedure TReports.Unprepare;
 procedure Perform(const Report: PReport); far;
  begin
   Report^.Unprepare;
  end;
 begin
  ForEach(@Perform);
 end;

end.
