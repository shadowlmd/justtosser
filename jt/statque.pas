unit StatQue;

interface
uses
     Objects,

     Wizard,

     PlugAPI,
     PlugSIDE,

     PiperAPI,

     jtMHLcmn,

     StatCmn,
     StatCore,
     StatCond,
     StatRep;

const
 MaxQueryBufferSize             = {$IFDEF DPMI} 65520 {$ELSE}
                                                512000 {$ENDIF};

type
 PQueryBuffer = ^TQueryBuffer;
 TQueryBuffer = packed array[1..MaxQueryBufferSize div SizeOf(TLogRecord)] of TLogRecord;

 PQuery = ^TQuery;
 TQuery = object(TObject)
  QueryName: PString;
  PeriodStart, PeriodEnd: Longint;
  PeriodUseDate: (pudWritten, pudArrived);
  Conditions: PConditions;
  Reports: PReports;
  Piper: PString;

  constructor Init(const AQueryName: String);
  procedure Check(const Linker: Pointer);
  function Perform: Boolean; virtual;
  function Produce: Boolean; virtual;
  function ProcessLogRecord(var LogRecord: TLogRecord): Boolean; virtual;
  function CreateMessage: Pointer;
  procedure ProcessMessage(var msg: Pointer);
  destructor Done; virtual;
 end;

 PQueries = ^TQueries;
 TQueries = object(TSortedCollection)
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

implementation

{ TQuery }

constructor TQuery.Init(const AQueryName: String);
 begin
  inherited Init;

  QueryName:=NewStr(AQueryName);

  PeriodStart:=-1;
  PeriodEnd:=-1;
  PeriodUseDate:=pudWritten;

  Conditions:=New(PConditions, Init($10, $10));
  Reports:=New(PReports, Init($10, $10));

  Piper:=nil;
 end;

procedure TQuery.Check(const Linker: Pointer);
 begin
  if (PeriodStart = -1) or (PeriodEnd = -1) then
   jt.linker.Error(Linker, 'invalid PERIOD or unspecified');

  if Conditions^.Count = 0 then
   jt.linker.Error(Linker, 'no conditions specified');

  if Reports^.Count = 0 then
   jt.linker.Error(Linker, 'no reports specified');

  if Piper = nil then
   jt.linker.Error(Linker, 'no piper specified');
 end;

function TQuery.Perform: Boolean;
 var
  K, L, Countdown, ToRead, Size, Timer: Longint;
  ProcessedTime: Longint;
  ProcessedCount: Longint;
  ProcessedLogs: Longint;
  Area, Link: Pointer;
  Buffer: PQueryBuffer;
  Logger: PLogger;
  Suffix: String;
  Areas: PAreas;
  Links: PLinks;
  Name: PString;
  Junk: Boolean;
  DT: TDateTime;
 begin
  Areas:=New(PAreas, Init(jt.area.Count, $10));
  Links:=New(PLinks, Init(jt.link.Count, $10));

  if DebugQuery then
   jt.LogWrite('~', 'StatQuery: preparing ' + QueryName^);

  for K:=0 to jt.area.Count - 1 do
   begin
    Area:=jt.area.At(K);

    if Conditions^.CheckArea(Area) then
     Areas^.Insert(Area);
   end;

  for K:=0 to jt.link.Count - 1 do
   begin
    Link:=jt.link.At(K);

    if Conditions^.CheckLink(Link) then
     Links^.Insert(Link);
   end;

  ProcessedTime:=0;
  ProcessedCount:=0;
  ProcessedLogs:=0;

  Reports^.Prepare(Areas, Links, @Self);

  if DebugQuery then
   jt.LogWrite('~', 'StatQuery: gathering ' + QueryName^);

  GetMem(Buffer, SizeOf(TQueryBuffer));

  for K:=0 to jt.rf.Count(rf) - 1 do
   begin
    Name:=jt.rf.At(rf, K, Junk, Size);

    if (Name = nil) or Junk or not ParseKeyName(Name^, DT, Suffix) then
     Continue;

    if Suffix = 'Log' then
     begin
      Logger:=New(PLogger, Init(rf, Name^));

      if Logger <> nil then
       begin
        if DebugQuery then
         jt.LogWrite('~', 'StatQuery: log ' + Name^ + ' (' + Long2Str(Logger^.Count) + ' records)');

        Timer:=Clock;

        Countdown:=Logger^.LogHeader.Count;

        Logger^.Stream^.Seek(SizeOf(TLogHeader));

        while Countdown > 0 do
         begin
          ToRead:=SizeOf(TQueryBuffer) div SizeOf(TLogRecord);

          if ToRead > Countdown then
           ToRead:=Countdown;

          Logger^.Stream^.Read(Buffer^, ToRead * SizeOf(TLogRecord));

          for L:=1 to ToRead do
           if not ProcessLogRecord(Buffer^[L]) then
            begin
             Timer:=Clock - Timer;

             Inc(ProcessedTime, Timer);
             Inc(ProcessedCount, L);
             Inc(ProcessedLogs);

             if DebugQuery then
              jt.LogWrite('~', 'StatQuery: ' + QueryName^ + ' FAILED in ' +
                   Long2StrFmt(ProcessedTime) + 'ms, ' +
                   Long2StrFmt(ProcessedCount) + ' records, ' +
                   Real2Str(ProcessedCount / (ProcessedTime / 1000 + 0.00001), 1, 1) + ' recs/s, ' +
                   Long2Str(ProcessedLogS) + ' logs');

             Dispose(Logger, Done);

             Reports^.Unprepare;

             Perform:=False;

             FreeMem(Buffer, SizeOf(TQueryBuffer));

             Dispose(Links, Done);
             Dispose(Areas, Done);

             Exit;
            end;

          Dec(Countdown, ToRead);
         end;

        Timer:=Clock - Timer;

        Inc(ProcessedTime, Timer);
        Inc(ProcessedCount, Logger^.Count);
        Inc(ProcessedLogs);

        Dispose(Logger, Done);
       end
      else
       if DebugQuery then
        jt.LogWrite('~', 'StatQuery: failed to load log ' + Name^);
     end;
   end;

  FreeMem(Buffer, SizeOf(TQueryBuffer));

  if DebugQuery then
   jt.LogWrite('~', 'StatQuery: ' + QueryName^ + ' gather did in ' +
        Long2StrFmt(ProcessedTime) + 'ms, ' +
        Long2StrFmt(ProcessedCount) + ' records, ' +
        Real2Str(ProcessedCount / (ProcessedTime / 1000 + 0.00001), 1, 1) + ' recs/s, ' +
        Long2Str(ProcessedLogS) + ' logs');

  Perform:=Produce;

  Reports^.Unprepare;

  Dispose(Links, Done);
  Dispose(Areas, Done);
 end;

function TQuery.Produce: Boolean;
 var
  msg: Pointer;
 begin
  if DebugQuery then
   jt.LogWrite('~', 'StatQuery: ' + QueryName^ + ' producing start');

  msg:=CreateMessage;

  if msg = nil then
   jt.Report('Failed to create message using piper "' + Piper^ + '" for producing query "' + QueryName^ + '"', True)
  else
   begin
    Produce:=Reports^.Produce(msg);

    ProcessMessage(msg);
   end;

  if DebugQuery then
   jt.LogWrite('~', 'StatQuery: ' + QueryName^ + ' producing end');
 end;

function TQuery.ProcessLogRecord(var LogRecord: TLogRecord): Boolean;
 var
  JulianDT: Longint;
  DT: TDateTime;
 begin
  if LogRecord.SourceType and mstPeriodable <> 0 then
   begin
    if PeriodUseDate = pudArrived then
     UnixDateTimeToDateTime(LogRecord.ArrivedUDT, DT)
    else
     UnixDateTimeToDateTime(LogRecord.WrittenUDT, DT);

    JulianDT:=GregorianToJulian(DT);

    if (JulianDT >= PeriodStart) and (JulianDT <= PeriodEnd) then
     if Conditions^.Check(LogRecord) then
      ProcessLogRecord:=Reports^.Gather(LogRecord)
     else
      ProcessLogRecord:=True
    else
     ProcessLogRecord:=True;
   end
  else
   if Conditions^.Check(LogRecord) then
    ProcessLogRecord:=Reports^.Gather(LogRecord)
   else
    ProcessLogRecord:=True
 end;

function TQuery.CreateMessage: Pointer;
 var
  msg: Pointer;
 begin
  if pipeCreateMessage(Piper^, msg) then
   CreateMessage:=msg
  else
   CreateMessage:=nil;
 end;

procedure TQuery.ProcessMessage(var msg: Pointer);
 begin
  pipeThrowOutMessage(Piper^, msg);
 end;

destructor TQuery.Done;
 begin
  DisposeStr(Piper);

  Dispose(Reports, Done);
  Dispose(Conditions, Done);

  DisposeStr(QueryName);

  inherited Done;
 end;

{ TQueries }

function TQueries.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PQuery(Item)^.QueryName;
 end;

function TQueries.Compare(Key1, Key2: Pointer): xInteger;
 begin
  if PString(Key1)^ < PString(Key2)^ then Compare:=-1 else
  if PString(Key1)^ > PString(Key2)^ then Compare:=1 else
   Compare:=0;
 end;

end.