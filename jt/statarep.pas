unit StatARep;

{
  this unit of Statistix plugin dedicated to
    Wadim Kosin, 2:5020/1615@fidonet
    Andrey Repin, 2:5020/877.24@fidonet

  some ideas about generation of area statistix was stolen
  from WKStat program (c) by Wadim Kosin, 2:5020/1615.
  I hope he'll excuse us (us == I'm & my fevered and inflamed brain:).

  sorry for my just horroble English. I know, English is not my Credo ;)

  the following formula:

   "WrittenUDT - ArrivedUDT"

  dedicated to Arrival Project (менты?:)

  see ya [Moby - Porcelain]
}

interface
uses
     Objects,

     Wizard,

     jtMHLcmn,

     StatCmn,
     StatRep,

     PlugAPI,
     PlugUTIL;

const
 awtrNameWidth           = 36;
 awtrUsedWidth           = 6;
 awtrSizeWidth           = 6;
 awtrQPWidth             = 4;

 artrNameWidth           = 36;
 artrUsedWidth           = 6;
 artrSizeWidth           = 6;
 artrQPWidth             = 4;

 astrSubjectWidth        = 36;
 astrUsedWidth           = 6;
 astrSizeWidth           = 6;
 astrQPWidth             = 4;

 asztrNameWidth          = 36;
 asztrUsedWidth          = 6;
 asztrSizeWidth          = 6;
 asztrQPWidth            = 4;

 aqtrNameWidth           = 36;
 aqtrUsedWidth           = 6;
 aqtrSizeWidth           = 6;
 aqtrQPWidth             = 4;

 aatrNameWidth           = 36;
 aatrArrivalWidth        = 7;

 adgDateWidth            = 10;
 adgUsedWidth            = 6;

 adowgNameWidth          = 9;
 adowgUsedWidth          = 6;

 adowgNames: array[0..6] of String[adowgNameWidth] = ('Sunday',
                                                      'Monday',
                                                      'Tuesday',
                                                      'Wednesday',
                                                      'Thursday',
                                                      'Friday',
                                                      'Saturday');

 atgTimeWidth            = 11;
 atgUsedWidth            = 6;

 GraphDecreaseDelta      = 6;

 FilledChar     : Char   = '█';
 SpaceChar      : Char   = '·';

type
 PTopItem = ^TTopItem;
 TTopItem = packed record
  Index: Longint;
  Used, Data1, Data2, Data3: Comp;
 end;

 PTop = ^TTop;
 TTop = object(TSimpleSortedCollection)
  TopSize: Longint;

  function KeyOf(Item: Pointer): Pointer; virtual;
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PTopReport = ^TTopReport;

 PTopSorted = ^TTopSorted;
 TTopSorted = object(TSimpleSortedCollection)
  TopReport: PTopReport;

  constructor Init(const ATopReport: PTopReport; var UsedMax: Comp);
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

 TTopReport = object(TReport)
  Top: PTop;
  UsedMax: Comp;
  NoWidth, GraphWidth: Longint;

  constructor Init(const Linker: Pointer; var Value: String; const AReportName: String);
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
  destructor Done; virtual;
 public
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
  procedure ProduceFooter(var msg: Pointer; const TopSorted: PTopSorted);
 end;

 PAreaWritersTop = ^TAreaWritersTop;
 TAreaWritersTop = object(TTopReport)
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
 end;

 PAreaReadersTop = ^TAreaReadersTop;
 TAreaReadersTop = object(TTopReport)
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
 end;

 PAreaSubjectsTop = ^TAreaSubjectsTop;
 TAreaSubjectsTop = object(TTopReport)
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
 end;

 PAreaSizesTop = ^TAreaSizesTop;
 TAreaSizesTop = object(TTopReport)
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
 end;

 PAreaQuotersTop = ^TAreaQuotersTop;
 TAreaQuotersTop = object(TTopReport)
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
 end;

 PAreaArrivalTop = ^TAreaArrivalTop;
 TAreaArrivalTop = object(TTopReport)
  function GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean; virtual;
  procedure UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp); virtual;
  function CompareItems(const Item1, Item2: PTopItem): xInteger; virtual;
  procedure ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted); virtual;
  procedure ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem); virtual;
 end;

 PDaysItem = ^TDaysItem;
 TDaysItem = packed record
  Julian: Longint;
  Used: Comp;
 end;

 PDays = ^TDays;
 TDays = object(TSortedCollection)
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PAreaDaysGraphic = ^TAreaDaysGraphic;
 TAreaDaysGraphic = object(TReport)
  Days: PDays;
  Max: Comp;

  constructor Init;
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
  destructor Done; virtual;
 end;

 PAreaDayOfWeekGraphic = ^TAreaDayOfWeekGraphic;
 TAreaDayOfWeekGraphic = object(TReport)
  DayOfWeek: array[0..6] of Comp;

  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
 end;

 PAreaTimeGraphic = ^TAreaTimeGraphic;
 TAreaTimeGraphic = object(TReport)
  Time: array[0..23] of Comp;

  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
 end;

 PAreaSummaryReport = ^TAreaSummaryReport;
 TAreaSummaryReport = object(TReport)
  TotalMessages,
  TotalSize,
  TotalQuoteMessages,
  TotalQuotePercent,
  TotalArrivalMessages,
  TotalArrival: Comp;
  Users: PSimpleSortedCollection;
  Days: PSimpleSortedCollection;

  constructor Init;
  procedure Clear; virtual;
  function Gather(var LogRecord: TLogRecord): Boolean; virtual;
  function Produce(var msg: Pointer): Boolean; virtual;
  destructor Done; virtual;
 end;

implementation

{ Graphic }

function Graphic(const Value, Maximum: Comp; const Width: Longint): String;
 begin
  if Width < 1 then
   Graphic:=''
  else
   if Value > Maximum then
    Graphic:=PadCh('', FilledChar, Width)
   else
    if Value < 0 then
     Graphic:=PadCh('', SpaceChar, Width)
    else
     if Maximum = 0.0 then
      Graphic:=PadCh(PadCh('', FilledChar, 0), SpaceChar, Width)
     else
      Graphic:=PadCh(PadCh('', FilledChar, Trunc(Value / Maximum * Width)), SpaceChar, Width);
 end;

{ DefaultUpdateItem }

procedure DefaultUpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  Item^.Data1:=Item^.Data1 + Data1;

  if Data2 = -1 then
   if Item^.Data2 = 0 then
    begin
     Item^.Data2:=-1;
     Item^.Data3:=-1;
    end
   else
  else
   if Data2 >= 0 then
    begin
     Item^.Data2:=Item^.Data2 + 1;
     Item^.Data3:=Item^.Data3 + Data2;
    end;
 end;

{ TTop }

function TTop.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Pointer(PTopItem(Item)^.Index);
 end;

procedure TTop.FreeItem(Item: Pointer);
 begin
  if Item <> nil then
   Dispose(PTopItem(Item));
 end;

{ TTopSorted }

constructor TTopSorted.Init(const ATopReport: PTopReport; var UsedMax: Comp);
 procedure Perform(const Item: PTopItem); far;
  begin
   if Item^.Used > UsedMax then
    UsedMax:=Item^.Used;

   Insert(Item);
  end;
 begin
  inherited Init(ATopReport^.Top^.Count, $100);

  Duplicates:=True;

  TopReport:=ATopReport;

  UsedMax:=0;

  TopReport^.Top^.ForEach(@Perform);

  if Count > TopReport^.Top^.TopSize then
   Count:=TopReport^.Top^.TopSize;
 end;

function TTopSorted.Compare(Key1, Key2: Pointer): xInteger;
 begin
  Compare:=TopReport^.CompareItems(Key1, Key2);
 end;

{ TTopReport }

constructor TTopReport.Init(const Linker: Pointer; var Value: String; const AReportName: String);
 var
  TopSize: Longint;
  S: String;
 begin
  inherited Init(AReportName);

  S:=jt.linker.ParseWord(Linker, Value);

  if S = '' then
   jt.linker.Error(Linker, 'top size must be specified');

  if not Str2Longint(S, TopSize) then
   jt.linker.Error(Linker, 'failed to parse top size "' + S + '"');

  if TopSize < 1 then
   jt.linker.Error(Linker, 'invalid top size specified');

  Top:=New(PTop, Init(TopSize or $100 + $100, $100));

  Top^.TopSize:=TopSize;
 end;

procedure TTopReport.Clear;
 begin
  Top^.FreeAll;
 end;

function TTopReport.Gather(var LogRecord: TLogRecord): Boolean;
 var
  I: Longint;
  Data1, Data2, Data3: Comp;
  TopItem: PTopItem;
  TopItemIndex: xInteger;
 begin
  if (LogRecord.Source and msMessageInOut = 0) or (LogRecord.SourceType and mstMessage = 0) then
   begin
    Gather:=True;

    Exit;
   end;

  if GatherCheck(LogRecord, I, Data1, Data2, Data3) then
   if Top^.Search(Pointer(I), TopItemIndex) then
    begin
     TopItem:=Top^.At(TopItemIndex);

     TopItem^.Used:=TopItem^.Used + 1;

     UpdateItem(TopItem, Data1, Data2, Data3);
    end
   else
    begin
     New(TopItem);

     TopItem^.Index:=I;
     TopItem^.Used:=1;
     TopItem^.Data1:=0;
     TopItem^.Data2:=0;
     TopItem^.Data3:=0;

     UpdateItem(TopItem, Data1, Data2, Data3);

     Top^.AtInsert(TopItemIndex, TopItem);
    end;

  Gather:=True;
 end;

function TTopReport.Produce(var msg: Pointer): Boolean;
 var
  TopSorted: PTopSorted;
 procedure Perform(const Item: PTopItem); far;
  begin
   ProduceItem(msg, TopSorted, Item);
  end;
 begin
  TopSorted:=New(PTopSorted, Init(@Self, UsedMax));

  ProduceTitle(msg, TopSorted);

  TopSorted^.ForEach(@Perform);

  ProduceFooter(msg, TopSorted);

  Produce:=True;

  Dispose(TopSorted, Done);
 end;

destructor TTopReport.Done;
 begin
  Dispose(Top, Done);

  inherited Done;
 end;

{ public methods }

function TTopReport.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 begin
  Abstract;
 end;

procedure TTopReport.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
 end;

function TTopReport.CompareItems(const Item1, Item2: PTopItem): xInteger;
 begin
  Abstract;
 end;

procedure TTopReport.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 begin
  Abstract;
 end;

procedure TTopReport.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 begin
  Abstract;
 end;

procedure TTopReport.ProduceFooter(var msg: Pointer; const TopSorted: PTopSorted);
 begin
  jt.msg.Add(msg, '');
 end;

{ TAreaWritersTop }

function TAreaWritersTop.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 begin
  I:=LogRecord.FromNameIndex;

  Data1:=LogRecord.Size;
  Data2:=LogRecord.QuotePercent;

  GatherCheck:=True;
 end;

procedure TAreaWritersTop.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  DefaultUpdateItem(Item, Data1, Data2, Data3);
 end;

function TAreaWritersTop.CompareItems(const Item1, Item2: PTopItem): xInteger;
 var
  S1, S2: String;
 begin
  if Item1^.Used < Item2^.Used then CompareItems:=1 else
  if Item1^.Used > Item2^.Used then CompareItems:=-1 else
   begin
    S1:=FromNamePoolIndex^.GetString(Item1^.Index);
    S2:=FromNamePoolIndex^.GetString(Item2^.Index);

    if S1 < S2 then CompareItems:=-1 else
    if S1 > S2 then CompareItems:=1 else
     CompareItems:=0;
   end;
 end;

procedure TAreaWritersTop.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 var
  S: String;
 begin
  if TopSorted^.Count = 0 then
   begin
    S:='Writers top ' + Long2Str(Top^.TopSize);

    jt.msg.Add(msg, ' ' + S);
    jt.msg.Add(msg, ' ' + PadCh('', '-', Length(S)));

    jt.msg.Add(msg, ' No writers detected in selected period.');
   end
  else
   begin
    NoWidth:=NumberWidth(TopSorted^.Count) + 1;
    GraphWidth:=71 - NoWidth - awtrNameWidth - awtrUsedWidth - awtrSizeWidth - awtrQPWidth - GraphDecreaseDelta;

    jt.msg.Add(msg, ' ' + Pad('Writers top ' + Long2Str(Top^.TopSize), NoWidth + 2 + awtrNameWidth) +
                    ' ' + LeftPad('msgs', awtrUsedWidth) +
                    ' ' + LeftPad('size', awtrSizeWidth) +
                    ' ' + LeftPad('QP%', awtrQPWidth) +
                    ' ' + Center('graph', GraphWidth));

    jt.msg.Add(msg, ' ' + PadCh('', '-', NoWidth + 2 + awtrNameWidth) +
                    ' ' + PadCh('', '-', awtrUsedWidth) +
                    ' ' + PadCh('', '-', awtrSizeWidth) +
                    ' ' + PadCh('', '-', awtrQPWidth) +
                    ' ' + PadCh('', '-', GraphWidth));
   end;
 end;

procedure TAreaWritersTop.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 var
  Name: String[awtrNameWidth];
  Used: String[awtrUsedWidth];
  Size: String[awtrSizeWidth];
  QP: String[awtrQPWidth];
 begin
  Name:=Pad(Copy(FromNamePoolIndex^.GetString(Item^.Index), 1, awtrNameWidth), awtrNameWidth);
  Used:=LeftPad(Copy(Comp2Str(Item^.Used), 1, awtrUsedWidth), awtrUsedWidth);
  Size:=LeftPad(SizeToStr(Item^.Data1, awtrSizeWidth), awtrSizeWidth);

  if Item^.Data2 >= 0 then
   QP:=LeftPad(Real2Str(Item^.Data3 / Item^.Data2, 2, 0) + '%', awtrQPWidth)
  else
   QP:=' n/a';

  jt.msg.Add(msg, ' ' + LeftPad(Long2Str(TopSorted^.IndexOf(Item) + 1), NoWidth) + '.' +
                  ' ' + Name +
                  ' ' + Used +
                  ' ' + Size +
                  ' ' + QP +
                  ' ' + Graphic(Item^.Used, UsedMax, GraphWidth));
 end;

{ TAreaReadersTop }

function TAreaReadersTop.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 begin
  I:=LogRecord.ToNameIndex;

  Data1:=LogRecord.Size;
  Data2:=LogRecord.QuotePercent;

  GatherCheck:=True;
 end;

procedure TAreaReadersTop.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  DefaultUpdateItem(Item, Data1, Data2, Data3);
 end;

function TAreaReadersTop.CompareItems(const Item1, Item2: PTopItem): xInteger;
 var
  S1, S2: String;
 begin
  if Item1^.Used < Item2^.Used then CompareItems:=1 else
  if Item1^.Used > Item2^.Used then CompareItems:=-1 else
   begin
    S1:=ToNamePoolIndex^.GetString(Item1^.Index);
    S2:=ToNamePoolIndex^.GetString(Item2^.Index);

    if S1 < S2 then CompareItems:=-1 else
    if S1 > S2 then CompareItems:=1 else
     CompareItems:=0;
   end;
 end;

procedure TAreaReadersTop.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 var
  S: String;
 begin
  if TopSorted^.Count = 0 then
   begin
    S:='Readers top ' + Long2Str(Top^.TopSize);

    jt.msg.Add(msg, ' ' + S);
    jt.msg.Add(msg, ' ' + PadCh('', '-', Length(S)));

    jt.msg.Add(msg, ' No readers detected in selected period.');
   end
  else
   begin
    NoWidth:=NumberWidth(TopSorted^.Count) + 1;
    GraphWidth:=71 - NoWidth - artrNameWidth - artrUsedWidth - artrSizeWidth - artrQPWidth - GraphDecreaseDelta;

    jt.msg.Add(msg, ' ' + Pad('Readers top ' + Long2Str(Top^.TopSize), NoWidth + 2 + artrNameWidth) +
                    ' ' + LeftPad('msgs', artrUsedWidth) +
                    ' ' + LeftPad('size', artrSizeWidth) +
                    ' ' + LeftPad('QP%', artrQPWidth) +
                    ' ' + Center('graph', GraphWidth));

    jt.msg.Add(msg, ' ' + PadCh('', '-', NoWidth + 2 + artrNameWidth) +
                    ' ' + PadCh('', '-', artrUsedWidth) +
                    ' ' + PadCh('', '-', artrSizeWidth) +
                    ' ' + PadCh('', '-', artrQPWidth) +
                    ' ' + PadCh('', '-', GraphWidth));
   end;
 end;

procedure TAreaReadersTop.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 var
  Name: String[artrNameWidth];
  Used: String[artrUsedWidth];
  Size: String[artrSizeWidth];
  QP: String[artrQPWidth];
 begin
  Name:=Pad(Copy(ToNamePoolIndex^.GetString(Item^.Index), 1, artrNameWidth), artrNameWidth);
  Used:=LeftPad(Copy(Comp2Str(Item^.Used), 1, artrUsedWidth), artrUsedWidth);
  Size:=LeftPad(SizeToStr(Item^.Data1, artrSizeWidth), artrSizeWidth);

  if Item^.Data2 >= 0 then
   QP:=LeftPad(Real2Str(Item^.Data3 / Item^.Data2, 2, 0) + '%', artrQPWidth)
  else
   QP:=' n/a';

  jt.msg.Add(msg, ' ' + LeftPad(Long2Str(TopSorted^.IndexOf(Item) + 1), NoWidth) + '.' +
                  ' ' + Name +
                  ' ' + Used +
                  ' ' + Size +
                  ' ' + QP +
                  ' ' + Graphic(Item^.Used, UsedMax, GraphWidth));
 end;

{ TAreaSubjectsTop }

function TAreaSubjectsTop.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 begin
  I:=LogRecord.SubjectIndex;

  Data1:=LogRecord.Size;
  Data2:=LogRecord.QuotePercent;

  GatherCheck:=True;
 end;

procedure TAreaSubjectsTop.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  DefaultUpdateItem(Item, Data1, Data2, Data3);
 end;

function TAreaSubjectsTop.CompareItems(const Item1, Item2: PTopItem): xInteger;
 var
  S1, S2: String;
 begin
  if Item1^.Used < Item2^.Used then CompareItems:=1 else
  if Item1^.Used > Item2^.Used then CompareItems:=-1 else
   begin
    S1:=SubjectPoolIndex^.GetString(Item1^.Index);
    S2:=SubjectPoolIndex^.GetString(Item2^.Index);

    if S1 < S2 then CompareItems:=-1 else
    if S1 > S2 then CompareItems:=1 else
     CompareItems:=0;
   end;
 end;

procedure TAreaSubjectsTop.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 var
  S: String;
 begin
  if TopSorted^.Count = 0 then
   begin
    S:='Subjects top ' + Long2Str(Top^.TopSize);

    jt.msg.Add(msg, ' ' + S);
    jt.msg.Add(msg, ' ' + PadCh('', '-', Length(S)));

    jt.msg.Add(msg, ' No subjects detected in selected period.');
   end
  else
   begin
    NoWidth:=NumberWidth(TopSorted^.Count) + 1;
    GraphWidth:=71 - NoWidth - astrSubjectWidth - astrUsedWidth - astrSizeWidth - astrQPWidth - GraphDecreaseDelta;

    jt.msg.Add(msg, ' ' + Pad('Subjects top ' + Long2Str(Top^.TopSize), NoWidth + 2 + astrSubjectWidth) +
                    ' ' + LeftPad('msgs', astrUsedWidth) +
                    ' ' + LeftPad('size', astrSizeWidth) +
                    ' ' + LeftPad('QP%', astrQPWidth) +
                    ' ' + Center('graph', GraphWidth));

    jt.msg.Add(msg, ' ' + PadCh('', '-', NoWidth + 2 + astrSubjectWidth) +
                    ' ' + PadCh('', '-', astrUsedWidth) +
                    ' ' + PadCh('', '-', astrSizeWidth) +
                    ' ' + PadCh('', '-', astrQPWidth) +
                    ' ' + PadCh('', '-', GraphWidth));
   end;
 end;

procedure TAreaSubjectsTop.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 var
  Subject: String[astrSubjectWidth];
  Used: String[astrUsedWidth];
  Size: String[astrSizeWidth];
  QP: String[astrQPWidth];
 begin
  Subject:=Pad(Copy(SubjectPoolIndex^.GetString(Item^.Index), 1, astrSubjectWidth), astrSubjectWidth);
  Used:=LeftPad(Copy(Comp2Str(Item^.Used), 1, astrUsedWidth), astrUsedWidth);
  Size:=LeftPad(SizeToStr(Item^.Data1, astrSizeWidth), astrSizeWidth);

  if Item^.Data2 >= 0 then
   QP:=LeftPad(Real2Str(Item^.Data3 / Item^.Data2, 2, 0) + '%', astrQPWidth)
  else
   QP:=' n/a';

  jt.msg.Add(msg, ' ' + LeftPad(Long2Str(TopSorted^.IndexOf(Item) + 1), NoWidth) + '.' +
                  ' ' + Subject +
                  ' ' + Used +
                  ' ' + Size +
                  ' ' + QP +
                  ' ' + Graphic(Item^.Used, UsedMax, GraphWidth));
 end;

{ TAreaSizesTop }

function TAreaSizesTop.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 begin
  I:=LogRecord.FromNameIndex;

  Data1:=LogRecord.Size;
  Data2:=LogRecord.QuotePercent;

  GatherCheck:=True;
 end;

procedure TAreaSizesTop.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  DefaultUpdateItem(Item, Data1, Data2, Data3);
 end;

function TAreaSizesTop.CompareItems(const Item1, Item2: PTopItem): xInteger;
 var
  S1, S2: String;
 begin
  if Item1^.Data1 < Item2^.Data1 then CompareItems:=1 else
  if Item1^.Data1 > Item2^.Data1 then CompareItems:=-1 else
   begin
    S1:=FromNamePoolIndex^.GetString(Item1^.Index);
    S2:=FromNamePoolIndex^.GetString(Item2^.Index);

    if S1 < S2 then CompareItems:=-1 else
    if S1 > S2 then CompareItems:=1 else
     CompareItems:=0;
   end;
 end;

procedure TAreaSizesTop.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 var
  S: String;
 begin
  if TopSorted^.Count = 0 then
   begin
    S:='Sizes top ' + Long2Str(Top^.TopSize);

    jt.msg.Add(msg, ' ' + S);
    jt.msg.Add(msg, ' ' + PadCh('', '-', Length(S)));

    jt.msg.Add(msg, ' No writers detected in selected period.');
   end
  else
   begin
    NoWidth:=NumberWidth(TopSorted^.Count) + 1;
    GraphWidth:=71 - NoWidth - asztrNameWidth - asztrUsedWidth - asztrSizeWidth - asztrQPWidth - GraphDecreaseDelta;

    jt.msg.Add(msg, ' ' + Pad('Sizes top ' + Long2Str(Top^.TopSize), NoWidth + 2 + asztrNameWidth) +
                    ' ' + LeftPad('msgs', asztrUsedWidth) +
                    ' ' + LeftPad('size', asztrSizeWidth) +
                    ' ' + LeftPad('QP%', asztrQPWidth) +
                    ' ' + Center('graph', GraphWidth));

    jt.msg.Add(msg, ' ' + PadCh('', '-', NoWidth + 2 + asztrNameWidth) +
                    ' ' + PadCh('', '-', asztrUsedWidth) +
                    ' ' + PadCh('', '-', asztrSizeWidth) +
                    ' ' + PadCh('', '-', asztrQPWidth) +
                    ' ' + PadCh('', '-', GraphWidth));
   end;
 end;

procedure TAreaSizesTop.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 var
  Name: String[asztrNameWidth];
  Used: String[asztrUsedWidth];
  Size: String[asztrSizeWidth];
  QP: String[asztrQPWidth];
 begin
  Name:=Pad(Copy(FromNamePoolIndex^.GetString(Item^.Index), 1, asztrNameWidth), asztrNameWidth);
  Used:=LeftPad(Copy(Comp2Str(Item^.Used), 1, asztrUsedWidth), asztrUsedWidth);
  Size:=LeftPad(SizeToStr(Item^.Data1, asztrSizeWidth), asztrSizeWidth);

  if Item^.Data2 >= 0 then
   QP:=LeftPad(Real2Str(Item^.Data3 / Item^.Data2, 2, 0) + '%', asztrQPWidth)
  else
   QP:=' n/a';

  jt.msg.Add(msg, ' ' + LeftPad(Long2Str(TopSorted^.IndexOf(Item) + 1), NoWidth) + '.' +
                  ' ' + Name +
                  ' ' + Used +
                  ' ' + Size +
                  ' ' + QP +
                  ' ' + Graphic(Item^.Data1, PTopItem(TopSorted^.At(0))^.Data1, GraphWidth));
 end;

{ TAreaQuotersTop }

function TAreaQuotersTop.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 begin
  if (LogRecord.Size > 0) and (LogRecord.QuotePercent > 0) then
   begin
    I:=LogRecord.FromNameIndex;

    Data1:=LogRecord.Size;
    Data2:=LogRecord.QuotePercent;

    GatherCheck:=True;
   end
  else
   GatherCheck:=False;
 end;

procedure TAreaQuotersTop.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  Item^.Data1:=Item^.Data1 + Data1;
  Item^.Data2:=Item^.Data2 + 1;
  Item^.Data3:=Item^.Data3 + Data2;
 end;

function TAreaQuotersTop.CompareItems(const Item1, Item2: PTopItem): xInteger;
 var
  S1, S2: String;
 begin
  if Item1^.Data3 / Item1^.Data2 < Item2^.Data3 / Item2^.Data2 then CompareItems:=1 else
  if Item1^.Data3 / Item1^.Data2 > Item2^.Data3 / Item2^.Data2 then CompareItems:=-1 else
   begin
    S1:=FromNamePoolIndex^.GetString(Item1^.Index);
    S2:=FromNamePoolIndex^.GetString(Item2^.Index);

    if S1 < S2 then CompareItems:=-1 else
    if S1 > S2 then CompareItems:=1 else
     CompareItems:=0;
   end;
 end;

procedure TAreaQuotersTop.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 var
  S: String;
 begin
  if TopSorted^.Count = 0 then
   begin
    S:='Quoters top ' + Long2Str(Top^.TopSize);

    jt.msg.Add(msg, ' ' + S);
    jt.msg.Add(msg, ' ' + PadCh('', '-', Length(S)));

    jt.msg.Add(msg, ' No writers detected in selected period or quote percent catching turned off.');
   end
  else
   begin
    NoWidth:=NumberWidth(TopSorted^.Count) + 1;
    GraphWidth:=71 - NoWidth - aqtrNameWidth - aqtrUsedWidth - aqtrSizeWidth - aqtrQPWidth - GraphDecreaseDelta;

    jt.msg.Add(msg, ' ' + Pad('Quoters top ' + Long2Str(Top^.TopSize), NoWidth + 2 + aqtrNameWidth) +
                    ' ' + LeftPad('msgs', aqtrUsedWidth) +
                    ' ' + LeftPad('size', aqtrSizeWidth) +
                    ' ' + LeftPad('QP%', aqtrQPWidth) +
                    ' ' + Center('graph', GraphWidth));

    jt.msg.Add(msg, ' ' + PadCh('', '-', NoWidth + 2 + aqtrNameWidth) +
                    ' ' + PadCh('', '-', aqtrUsedWidth) +
                    ' ' + PadCh('', '-', aqtrSizeWidth) +
                    ' ' + PadCh('', '-', aqtrQPWidth) +
                    ' ' + PadCh('', '-', GraphWidth));
   end;
 end;

procedure TAreaQuotersTop.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 var
  Name: String[aqtrNameWidth];
  Used: String[aqtrUsedWidth];
  Size: String[aqtrSizeWidth];
  QP: String[aqtrQPWidth];
 begin
  Name:=Pad(Copy(FromNamePoolIndex^.GetString(Item^.Index), 1, aqtrNameWidth), aqtrNameWidth);
  Used:=LeftPad(Copy(Comp2Str(Item^.Used), 1, aqtrUsedWidth), aqtrUsedWidth);
  Size:=LeftPad(SizeToStr(Item^.Data1, aqtrSizeWidth), aqtrSizeWidth);
  QP:=LeftPad(Real2Str(Item^.Data3 / Item^.Data2, 2, 0) + '%', aqtrQPWidth);

  jt.msg.Add(msg, ' ' + LeftPad(Long2Str(TopSorted^.IndexOf(Item) + 1), NoWidth) + '.' +
                  ' ' + Name +
                  ' ' + Used +
                  ' ' + Size +
                  ' ' + QP +
                  ' ' + Graphic(Trunc(Item^.Data3 / Item^.Data2),
                                Trunc(PTopItem(TopSorted^.At(0))^.Data3 / PTopItem(TopSorted^.At(0))^.Data2), GraphWidth));
 end;

{ TAreaArrivalTop }

function TAreaArrivalTop.GatherCheck(var LogRecord: TLogRecord; var I: Longint; var Data1, Data2, Data3: Comp): Boolean;
 var
  Written, Arrived, Delta: Comp;
 begin
  Written:=LogRecord.WrittenUDT;
  Arrived:=LogRecord.ArrivedUDT;

  Delta:=Arrived - Written;

  if Delta >= 0 then
   begin
    I:=LogRecord.FromNameIndex;

    Data2:=Delta;

    GatherCheck:=True;
   end
  else
   begin
    Data2:=0;

    GatherCheck:=False;
   end;
 end;

procedure TAreaArrivalTop.UpdateItem(const Item: PTopItem; const Data1, Data2, Data3: Comp);
 begin
  Item^.Data1:=Item^.Data1 + 1;
  Item^.Data2:=Item^.Data2 + Data2;
 end;

function TAreaArrivalTop.CompareItems(const Item1, Item2: PTopItem): xInteger;
 var
  S1, S2: String;
 begin
  if Item1^.Data2 / Item1^.Data1 > Item2^.Data2 / Item2^.Data1 then CompareItems:=1 else
  if Item1^.Data2 / Item1^.Data1 < Item2^.Data2 / Item2^.Data1 then CompareItems:=-1 else
   begin
    S1:=FromNamePoolIndex^.GetString(Item1^.Index);
    S2:=FromNamePoolIndex^.GetString(Item2^.Index);

    if S1 < S2 then CompareItems:=-1 else
    if S1 > S2 then CompareItems:=1 else
     CompareItems:=0;
   end;
 end;

procedure TAreaArrivalTop.ProduceTitle(var msg: Pointer; const TopSorted: PTopSorted);
 var
  S: String;
 begin
  if TopSorted^.Count = 0 then
   begin
    S:='Arrival top ' + Long2Str(Top^.TopSize);

    jt.msg.Add(msg, ' ' + S);
    jt.msg.Add(msg, ' ' + PadCh('', '-', Length(S)));

    jt.msg.Add(msg, ' No writers detected in selected period or arrival is so long.');
   end
  else
   begin
    NoWidth:=NumberWidth(TopSorted^.Count) + 1;
    GraphWidth:=73 - NoWidth - aatrNameWidth - aatrArrivalWidth - GraphDecreaseDelta;

    jt.msg.Add(msg, ' ' + Pad('Arrival top ' + Long2Str(Top^.TopSize), NoWidth + 2 + aatrNameWidth) +
                    ' ' + LeftPad('arrival', aatrArrivalWidth) +
                    ' ' + Center('arrival graphic', GraphWidth));

    jt.msg.Add(msg, ' ' + PadCh('', '-', NoWidth + 2 + aatrNameWidth) +
                    ' ' + PadCh('', '-', aatrArrivalWidth) +
                    ' ' + PadCh('', '-', GraphWidth));
   end;
 end;

procedure TAreaArrivalTop.ProduceItem(var msg: Pointer; const TopSorted: PTopSorted; const Item: PTopItem);
 var
  Name: String[aatrNameWidth];
  Arrival: String[aatrArrivalWidth];
  Max: Comp;
 begin
  Name:=Pad(Copy(FromNamePoolIndex^.GetString(Item^.Index), 1, aatrNameWidth), aatrNameWidth);

  if (Item^.Data1 = 0) or (Item^.Data2 = 0) then
   Arrival:=LeftPad('cool', aatrArrivalWidth)
  else
   Arrival:=LeftPad(Long2Str(Trunc(Item^.Data2 / Item^.Data1) div 3600) +
                    ':' + lz(Trunc(Item^.Data2 / Item^.Data1) mod 3600 div 60), aatrArrivalWidth);

  Max:=Trunc(PTopItem(TopSorted^.At(TopSorted^.Count - 1))^.Data2 /
             PTopItem(TopSorted^.At(TopSorted^.Count - 1))^.Data1);

  jt.msg.Add(msg, ' ' + LeftPad(Long2Str(TopSorted^.IndexOf(Item) + 1), NoWidth) + '.' +
                  ' ' + Name +
                  ' ' + Arrival +
                  ' ' + Graphic(Trunc(Max - (Item^.Data2 / Item^.Data1)), Max, GraphWidth));
 end;

{ TDays }

function TDays.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Pointer(PDaysItem(Item)^.Julian);
 end;

function TDays.Compare(Key1, Key2: Pointer): xInteger;
 begin
  if Longint(Key1) < Longint(Key2) then Compare:=-1 else
  if Longint(Key1) > Longint(Key2) then Compare:=1 else
   Compare:=0;
 end;

procedure TDays.FreeItem(Item: Pointer);
 begin
  Dispose(PDaysItem(Item));
 end;

{ TAreaDaysGraphic }

constructor TAreaDaysGraphic.Init;
 begin
  inherited Init('AreaDaysGraphic');

  Days:=New(PDays, Init(0, $10));
 end;

procedure TAreaDaysGraphic.Clear;
 begin
  Days^.FreeAll;

  Max:=0;
 end;

function TAreaDaysGraphic.Gather(var LogRecord: TLogRecord): Boolean;
 var
  Julian: Longint;
  Index: xInteger;
  Day: PDaysItem;
  DT: TDateTime;
 begin
  if (LogRecord.Source and msMessageInOut = 0) or (LogRecord.SourceType and mstMessage = 0) then
   begin
    Gather:=True;

    Exit;
   end;

  UnixDateTimeToDateTime(LogRecord.WrittenUDT, DT);

  Julian:=GregorianToJulian(DT);

  if Days^.Search(Pointer(Julian), Index) then
   begin
    Day:=Days^.At(Index);

    Day^.Used:=Day^.Used + 1;
   end
  else
   begin
    New(Day);

    Day^.Julian:=Julian;
    Day^.Used:=1;

    Days^.AtInsert(Index, Day);
   end;

  if Day^.Used > Max then
   Max:=Day^.Used;

  Gather:=True;
 end;

function TAreaDaysGraphic.Produce(var msg: Pointer): Boolean;
 var
  GraphWidth: Byte;
 procedure Perform(const DaysItem: PDaysItem); far;
  var
   Year, Month, Day: Word;
  begin
   JulianToGregorian(DaysItem^.Julian, Year, Month, Day);

   jt.msg.Add(msg, ' ' + lz(Day) + '.' + lz(Month) + '.' + Long2Str(Year) +
                   ' ' + LeftPad(Comp2Str(DaysItem^.Used), adgUsedWidth) +
                   ' ' + Graphic(DaysItem^.Used, Max, GraphWidth));
  end;
 begin
  GraphWidth:=75 - adgDateWidth - adgUsedWidth - GraphDecreaseDelta;

  jt.msg.Add(msg, ' ' + Center('Days graph', adgDateWidth) +
                  ' ' + LeftPad('msgs', adgUsedWidth) +
                  ' ' + Center('messages graphic', GraphWidth));

  jt.msg.Add(msg, ' ' + PadCh('', '-', adgDateWidth) +
                  ' ' + PadCh('', '-', adgUsedWidth) +
                  ' ' + PadCh('', '-', GraphWidth));

  if Days^.Count = 0 then
   jt.msg.Add(msg, ' There was no active days in this period.')
  else
   Days^.ForEach(@Perform);

  jt.msg.Add(msg, '');

  Produce:=True;
 end;

destructor TAreaDaysGraphic.Done;
 begin
  Dispose(Days, Done);

  inherited Done;
 end;

{ TAreaDayOfWeekGraphic }

procedure TAreaDayOfWeekGraphic.Clear;
 begin
  FillChar(DayOfWeek, SizeOf(DayOfWeek), 0);
 end;

function TAreaDayOfWeekGraphic.Gather(var LogRecord: TLogRecord): Boolean;
 var
  DT: TDateTime;
  Dow: Word;
 begin
  if (LogRecord.Source and msMessageInOut = 0) or (LogRecord.SourceType and mstMessage = 0) then
   begin
    Gather:=True;

    Exit;
   end;

  UnixDateTimeToDateTime(LogRecord.WrittenUDT, DT);

  Dow:=Wizard.DayOfWeek(DT.Year, DT.Month, DT.Day);

  if (Dow >= Low(DayOfWeek)) and (Dow <= High(DayOfWeek)) then
   DayOfWeek[Dow]:=DayOfWeek[Dow] + 1;

  Gather:=True;
 end;

function TAreaDayOfWeekGraphic.Produce(var msg: Pointer): Boolean;
 var
  GraphWidth, K: Byte;
  Max: Comp;
 procedure Perform(const K: Byte);
  begin
   jt.msg.Add(msg, ' ' + Pad(adowgNames[K], adowgNameWidth) +
                   ' ' + LeftPad(Comp2Str(DayOfWeek[K]), adowgUsedWidth) +
                   ' ' + Graphic(DayOfWeek[K], Max, GraphWidth));
  end;
 begin
  GraphWidth:=75 - adowgNameWidth - adowgUsedWidth - GraphDecreaseDelta;

  jt.msg.Add(msg, ' ' + Pad('D/w graph', adowgNameWidth) +
                  ' ' + LeftPad('msgs', adowgUsedWidth) +
                  ' ' + Center('messages graphic', GraphWidth));

  jt.msg.Add(msg, ' ' + PadCh('', '-', adowgNameWidth) +
                  ' ' + PadCh('', '-', adowgUsedWidth) +
                  ' ' + PadCh('', '-', GraphWidth));

  Max:=0;

  for K:=Low(DayOfWeek) to High(DayOfWeek) do
   if DayOfWeek[K] > Max then
    Max:=DayOfWeek[K];

  if Max = 0 then
   jt.msg.Add(msg, ' There was no active days in this period.')
  else
   begin
    for K:=Low(DayOfWeek) + 1 to High(DayOfWeek) do
     Perform(K);

    Perform(Low(DayOfWeek));
   end;

  jt.msg.Add(msg, '');

  Produce:=True;
 end;

{ TAreaTimeGraphic }

procedure TAreaTimeGraphic.Clear;
 begin
  FillChar(Time, SizeOf(Time), 0);
 end;

function TAreaTimeGraphic.Gather(var LogRecord: TLogRecord): Boolean;
 var
  DT: TDateTime;
  Dow: Word;
 begin
  if (LogRecord.Source and msMessageInOut = 0) or (LogRecord.SourceType and mstMessage = 0) then
   begin
    Gather:=True;

    Exit;
   end;

  UnixDateTimeToDateTime(LogRecord.WrittenUDT, DT);

  Time[DT.Hour]:=Time[DT.Hour] + 1;

  Gather:=True;
 end;

function TAreaTimeGraphic.Produce(var msg: Pointer): Boolean;
 var
  GraphWidth, K: Byte;
  Max: Comp;
 begin
  GraphWidth:=75 - atgTimeWidth - atgUsedWidth - GraphDecreaseDelta;

  jt.msg.Add(msg, ' ' + Pad('Time graph', atgTimeWidth) +
                  ' ' + LeftPad('msgs', atgUsedWidth) +
                  ' ' + Center('messages graphic', GraphWidth));

  jt.msg.Add(msg, ' ' + PadCh('', '-', atgTimeWidth) +
                  ' ' + PadCh('', '-', atgUsedWidth) +
                  ' ' + PadCh('', '-', GraphWidth));

  Max:=0;

  for K:=Low(Time) to High(Time) do
   if Time[K] > Max then
    Max:=Time[K];

  if Max = 0 then
   jt.msg.Add(msg, ' There was no active times in this period.')
  else
   for K:=Low(Time) to High(Time) do
   jt.msg.Add(msg, ' ' + lz(K) + ':00-' + lz(K) + ':59' +
                   ' ' + LeftPad(Comp2Str(Time[K]), atgUsedWidth) +
                   ' ' + Graphic(Time[K], Max, GraphWidth));

  jt.msg.Add(msg, '');

  Produce:=True;
 end;

{ TAreaSummaryReport }

constructor TAreaSummaryReport.Init;
 begin
  inherited Init('AreaSummaryReport');

  Users:=New(PSimpleSortedCollection, Init($100, $100));
  Days:=New(PSimpleSortedCollection, Init($100, $100));
 end;

procedure TAreaSummaryReport.Clear;
 begin
  TotalMessages:=0;
  TotalSize:=0;
  TotalQuoteMessages:=0;
  TotalQuotePercent:=0;
  TotalArrivalMessages:=0;
  TotalArrival:=0;

  Users^.FreeAll;
  Days^.FreeAll;
 end;

function TAreaSummaryReport.Gather(var LogRecord: TLogRecord): Boolean;
 var
  Index: xInteger;
  Day, Delta: Longint;
  DT: TDateTime;
 begin
  if (LogRecord.Source and msMessageInOut = 0) or (LogRecord.SourceType and mstMessage = 0) then
   begin
    Gather:=True;

    Exit;
   end;

  { catch overall information }

  TotalMessages:=TotalMessages + 1;

  TotalSize:=TotalSize + LogRecord.Size;

  { catch quote information }

  if LogRecord.QuotePercent > 0 then
   begin
    TotalQuoteMessages:=TotalQuoteMessages + 1;

    TotalQuotePercent:=TotalQuotePercent + LogRecord.QuotePercent;
   end;

  { catch arrival information }

  Delta:=LogRecord.ArrivedUDT - LogRecord.WrittenUDT;

  if Delta >= 0 then
   begin
    TotalArrivalMessages:=TotalArrivalMessages + 1;
    TotalArrival:=TotalArrival + Delta;
   end;

  { catch days information }

  UnixDateTimeToDateTime(GetDate(LogRecord), DT);

  Day:=GregorianToJulian(DT);

  if not Days^.Search(Pointer(Day), Index) then
   Days^.AtInsert(Index, Pointer(Day));

  { catch users information }

  if not Users^.Search(Pointer(LogRecord.FromNameIndex), Index) then
   Users^.AtInsert(Index, Pointer(LogRecord.FromNameIndex));

  if not Users^.Search(Pointer(LogRecord.ToNameIndex), Index) then
   Users^.AtInsert(Index, Pointer(LogRecord.ToNameIndex));

  Gather:=True;
 end;

function TAreaSummaryReport.Produce(var msg: Pointer): Boolean;
 var
  S: String;
  K, Average: Longint;
 begin
  jt.msg.Add(msg, ' Summary for ' + PeriodTitle);
  jt.msg.Add(msg, ' ------------' + PadCh('', '-', Length(PeriodTitle)));

  if Days^.Count = 0 then
   jt.msg.Add(msg, ' There was no messages in this period.')
  else
   begin
    jt.msg.Add(msg, ' Days with traffic ........... ' + Long2StrFmt(Days^.Count));
    jt.msg.Add(msg, ' Total users ................. ' + Long2StrFmt(Users^.Count));
    jt.msg.Add(msg, ' Total messages .............. ' + Comp2StrFmt(TotalMessages));
    jt.msg.Add(msg, ' Traffic ..................... ' + Size2KBComp(TotalSize));
    jt.msg.Add(msg, ' Messages per day ............ ' + Long2StrFmt(Round(TotalMessages / Days^.Count)));
    jt.msg.Add(msg, ' Traffic per day ............. ' + Long2StrFmt(Round(TotalSize / Days^.Count)));

    if TotalQuoteMessages > 0 then
     begin
      jt.msg.Add(msg, ' Messages with quote ......... ' + Comp2StrFmt(TotalQuoteMessages));
      jt.msg.Add(msg, ' Average quote percent ....... ' + Real2Str(TotalQuotePercent / TotalQuoteMessages, 1, 2) + '%');
     end;

    if TotalArrivalMessages > 0 then
     begin
      Average:=Trunc(TotalArrival / TotalArrivalMessages);

      K:=Average div 3600;

      if K > 0 then
       S:=Long2StrFmt(K) + ' hour' + _s(K) + ' '
      else
       S:='';

      K:=(Average mod 3600) div 60;

      if K > 0 then
       S:=S + Long2Str(K) + ' minute' + _s(K) + ' ';
{
      K:=(Average mod 3600) mod 60;

      if K > 0 then
       S:=S + Long2Str(K) + ' second' + _s(K);
}
      if S <> '' then
       jt.msg.Add(msg, ' Average arrival time ........ ' + Trim(S));
     end;
   end;

  jt.msg.Add(msg, '');

  Produce:=True;
 end;

destructor TAreaSummaryReport.Done;
 begin
  Dispose(Users, Done);
  Dispose(Days, Done);

  inherited Done;
 end;

end.