unit StatCmn;

interface
uses
     Objects,

     Wizard,

     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     Thunks,
     RStream,

     jtMHLcmn;

const
 StatName                       = 'Statistix';
 StatVersion                    = 3;

 StatPlugin     : Pointer       = nil;

 StatEnabled    : Boolean       = True;

 DebugQuery     : Boolean       = False;
 DebugLogLink   : Boolean       = False;
 DebugLogArea   : Boolean       = False;

 rf             : Pointer       = nil;

 StatLogHeaderVersion           = $C0ABFEEF;

 msMessageToss                  = $00000001; { TLogRecord.Source }
 msMessageScan                  = $00000002; { TLogRecord.Source }
 msTossLinkIn                   = $00000010; { TLogRecord.Source }
 msTossLinkOut                  = $00000020; { TLogRecord.Source }
 msTossAreaIn                   = $00000100; { TLogRecord.Source }
 msTossAreaOut                  = $00000200; { TLogRecord.Source }

 msMessageIn                    = msMessageToss;
 msMessageOut                   = msMessageScan;
 msMessageInOut                 = msMessageToss or msMessageScan;
 msTossAreaInOut                = msTossAreaIn or msTossAreaOut;

 mstMessage                     = $00000001; { TLogRecord.SourceType }
 mstLink                        = $00000002; { TLogRecord.SourceType }
 mstArea                        = $00000004; { TLogRecord.SourceType }

 mstPeriodable                  = mstMessage;

 StatCatchDetailed      : Pointer               = nil;
 StatCatchQuotePercent  : Pointer               = nil;
 StatInfoAfterToss      : Pointer               = nil;

type
 PLogHeader = ^TLogHeader;
 TLogHeader = packed record
  Version: Longint;
  Count: Longint;
  Reserved: array[1..11] of Longint;
 end;

 PLogRecord = ^TLogRecord;
 TLogRecord = packed record
  Source: Longint;                      { message source (ms*) }
  SourceType: Longint;                  { message source type (mst*) }

  case Byte of
   1: (
  AreaIndex: Longint;                   { area name (string) }
  FromNameIndex: Longint;               { from name (string) }
  FromAddressIndex: Longint;            { msgid(2) (string) }
  ToNameIndex: Longint;                 { to name (string) }
  SubjectIndex: Longint;                { subject (string) }
  FromLinkIndex: Longint;               { from link (address) }
  Size: Longint;                        { message size }
  WrittenUDT: Longint;                  { date written (unixdt) }
  ArrivedUDT: Longint;                  { date arrived (unixdt) }
  MSGIDCRC32: Longint;                  { CRC32 of @MSGID kludge }
  QuotePercent: Longint;                { quote percent (or -1 if disabled) }
   );
   2: (
  LinkIndex: Longint;                   { link (address) }
  LastTraffic: Longint;                 { last traffic (unixdt) }
  TotalTraffic: Longint;                { traffic size }
  TotalCount: Longint;                  { traffic messages }
   );
 end;

 PLogger = ^TLogger;
 TLogger = object(TObject)
  rf: Pointer;
  ResourceName: String;
  Changed: Boolean;
  Stream: PRamStream;
  LogHeader: TLogHeader;

  constructor Init(const Arf: Pointer; const AResourceName: String);
  function Count: Longint;
  function At(const Index: Longint; var LogRecord: TLogRecord): Boolean;
  procedure Log(const LogRecord: TLogRecord);
  procedure Flush; virtual;
  destructor Done; virtual;
 end;

 PPool = ^TPool;
 TPool = object(TCollection)
  rf: Pointer;
  ResourceName: String;
  Changed: Boolean;
  LoadedIn: Longint;

  constructor Init(const Arf: Pointer; const AResourceName: String);
  procedure Load(var S: TStream); virtual;
  procedure Store(var S: TStream); virtual;
  function GetItem(var S: TStream): Pointer; virtual;
  procedure PutItem(var S: TStream; Item: Pointer); virtual;
  function Add(Key: Pointer; var FinalKey: Pointer): xInteger; virtual;
  procedure Flush; virtual;
  destructor Done; virtual;
 end;

 PPoolIndex = ^TPoolIndex;
 TPoolIndex = object(TSortedCollection)
  Pool: PPool;

  constructor Init(const APool: PPool);
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  procedure FreeItem(Item: Pointer); virtual;
  function Add(Key: Pointer; var SearchIndex: xInteger): xInteger; virtual;
 end;

 PStringPoolItem = ^TStringPoolItem;
 TStringPoolItem = packed record
  Original, Prepared: PString;
 end;

 PStringPool = ^TStringPool;
 TStringPool = object(TPool)
  function GetItem(var S: TStream): Pointer; virtual;
  procedure PutItem(var S: TStream; Item: Pointer); virtual;
  procedure FreeItem(Item: Pointer); virtual;
  function Add(Key: Pointer; var FinalKey: Pointer): xInteger; virtual;
  procedure PrepareFirst(var S: String); virtual;
  procedure Prepare(var S: String); virtual;
 end;

 PNameStringPool = ^TNameStringPool;
 TNameStringPool = object(TStringPool)
  procedure Prepare(var S: String); virtual;
 end;

 PSubjectStringPool = ^TSubjectStringPool;
 TSubjectStringPool = object(TStringPool)
  procedure PrepareFirst(var S: String); virtual;
  procedure Prepare(var S: String); virtual;
 end;

 PStringPoolIndex = ^TStringPoolIndex;
 TStringPoolIndex = object(TPoolIndex)
  function IndexOfString(Value: String): Longint;
  function GetString(const Index: Longint): String; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

 PAddressPool = ^TAddressPool;
 TAddressPool = object(TPool)
  function GetItem(var S: TStream): Pointer; virtual;
  procedure PutItem(var S: TStream; Item: Pointer); virtual;
  procedure FreeItem(Item: Pointer); virtual;
  function Add(Key: Pointer; var FinalKey: Pointer): xInteger; virtual;
 end;

 PAddressPoolIndex = ^TAddressPoolIndex;
 TAddressPoolIndex = object(TPoolIndex)
  function IndexOfAddress(const Value: TAddress): Longint;
  function GetAddress(const Index: Longint): PAddress;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

 PAreas = ^TAreas;
 TAreas = object(TSimpleCollection)
 end;

 PLinks = ^TLinks;
 TLinks = object(TSimpleCollection)
 end;

const
 AreaPool               : PStringPool           = nil;
 AreaPoolIndex          : PStringPoolIndex      = nil;

 FromNamePool           : PStringPool           = nil;
 FromNamePoolIndex      : PStringPoolIndex      = nil;

 FromAddressPool        : PStringPool           = nil;
 FromAddressPoolIndex   : PStringPoolIndex      = nil;

 ToNamePool             : PStringPool           = nil;
 ToNamePoolIndex        : PStringPoolIndex      = nil;

 SubjectPool            : PStringPool           = nil;
 SubjectPoolIndex       : PStringPoolIndex      = nil;

 FromLinkPool           : PAddressPool          = nil;
 FromLinkPoolIndex      : PAddressPoolIndex     = nil;

function NewStrEx(const S: String): PString;

function lrGetArea(const LogRecord: TLogRecord): String;
function lrGetFromName(const LogRecord: TLogRecord): String;
function lrGetFromAddress(const LogRecord: TLogRecord): String;
function lrGetToName(const LogRecord: TLogRecord): String;
function lrGetSubject(const LogRecord: TLogRecord): String;
function lrGetFromLink(const LogRecord: TLogRecord): PAddress;
function lrGetLink(const LogRecord: TLogRecord): PAddress;
function lrQueryArea(const LogRecord: TLogRecord; var Area, st: Pointer): Boolean;

function AllowDetailedCatch(const Area: Pointer): Boolean;
function AllowQuotePercentCatch(const Area: Pointer): Boolean;

implementation

{ TLogger }

constructor TLogger.Init(const Arf: Pointer; const AResourceName: String);
 var
  MustBe: Longint;
 begin
  inherited Init;

  rf:=Arf;
  ResourceName:=AResourceName;

  Stream:=New(PRamStream, Init);

  if StatEnabled then
   if jt.rf.Get(rf, ResourceName, Stream, StreamLinker) then
    begin
     Stream^.Seek(0);

     Stream^.Read(LogHeader, SizeOf(TLogHeader));

     if LogHeader.Version <> StatLogHeaderVersion then
      begin
       jt.Report('Unknown version of ' + ResourceName + ' resource of ' + StatName + ': ' +
        'must be ' + HexL(StatLogHeaderVersion) + ', real ' + HexL(LogHeader.Version), True);

       FillChar(LogHeader, SizeOf(LogHeader), 0);

       LogHeader.Version:=StatLogHeaderVersion;
       LogHeader.Count:=0;

       Stream^.Seek(0);

       Stream^.Truncate;

       Changed:=True;
      end;

     MustBe:=SizeOf(TLogHeader) + LogHeader.Count * SizeOf(TLogRecord);

     if MustBe <> Stream^.GetSize then
      begin
       jt.Report('Size mismatch of ' + ResourceName + ' resource of ' + StatName + ': ' +
        'must be ' + Long2Str(MustBe) + ', real ' + Long2Str(Stream^.GetSize), True);

       LogHeader.Count:=(Stream^.GetSize - SizeOf(TLogHeader)) div SizeOf(TLogRecord);

       MustBe:=SizeOf(TLogHeader) + LogHeader.Count * SizeOf(TLogRecord);

       Stream^.Seek(MustBe);

       Stream^.Truncate;

       Changed:=True;
      end;
    end
   else
    begin
     FillChar(LogHeader, SizeOf(LogHeader), 0);

     LogHeader.Version:=StatLogHeaderVersion;
     LogHeader.Count:=0;

     Changed:=True;
    end;
 end;

function TLogger.Count: Longint;
 begin
  Count:=LogHeader.Count;
 end;

function TLogger.At(const Index: Longint; var LogRecord: TLogRecord): Boolean;
 var
  Position: Longint;
 begin
  Position:=SizeOf(TLogHeader) + Index * SizeOf(TLogRecord);

  if (Position < 0) or (Position + SizeOf(TLogRecord) > Stream^.GetSize) then
   At:=False
  else
   begin
    Stream^.Seek(Position);

    Stream^.Read(LogRecord, SizeOf(TLogRecord));

    At:=True;
   end;
 end;

procedure TLogger.Log(const LogRecord: TLogRecord);
 begin
  if StatEnabled then
   begin
    Stream^.Seek(SizeOf(TLogHeader) + LogHeader.Count * SizeOf(TLogRecord));

    Stream^.Write((@LogRecord)^, SizeOf(TLogRecord));

    Inc(LogHeader.Count);

    Changed:=True;
   end;
 end;

procedure TLogger.Flush;
 begin
  if Changed and StatEnabled then
   if LogHeader.Count = 0 then
    jt.rf.Remove(rf, ResourceName)
   else
    begin
     Stream^.Seek(0);

     Stream^.Write(LogHeader, SizeOf(TLogHeader));

     if not jt.rf.Add(rf, ResourceName, Stream, StreamLinker) then
      jt.Report('Failed to store ' + ResourceName + ' resource of ' + StatName, True);

     Changed:=False;
    end;
 end;

destructor TLogger.Done;
 begin
  Flush;

  Dispose(Stream, Done);

  inherited Done;
 end;

{ TPool }

constructor TPool.Init(const Arf: Pointer; const AResourceName: String);
 var
  Stream: PRamStream;
 begin
  inherited Init($100, $100);

  rf:=Arf;
  ResourceName:=AResourceName;
  Changed:=False;
  LoadedIn:=0;

  if StatEnabled then
   begin
    Stream:=New(PRamStream, Init);

    if jt.rf.Get(rf, ResourceName, Stream, StreamLinker) then
     Load(Stream^)
    else
     Changed:=True;

    Dispose(Stream, Done);
   end;
 end;

procedure TPool.Load(var S: TStream);
 var
  Countdown, Index: Longint;
  Item: Pointer;
 begin
  LoadedIn:=Clock;

  S.Seek(0);
  S.Read(Countdown, SizeOf(Countdown));

  if Countdown >= MaxCollectionSize then
   begin
    StatEnabled:=False;

    jt.Report('Maximum size of one statistics pool reached (' + Long2Str(MaxCollectionSize) + ').', True);

    LoadedIn:=0;

    Exit;
   end;

  if Countdown > Limit then
   SetLimit(Countdown or $100);

  if Countdown > 0 then
   Count:=Countdown;

  Index:=0;

  while Countdown > 0 do
   begin
    Item:=GetItem(S);

    if Item <> nil then
     begin
      AtPut(Index, Item);

      Inc(Index);
     end;

    Dec(Countdown);
   end;

  Count:=Index;

  LoadedIn:=Clock - LoadedIn;
 end;

procedure TPool.Store(var S: TStream);
 var
  Countdown: Longint;
 procedure Perform(Item: Pointer); far;
  begin
   PutItem(S, Item);
  end;
 begin
  Countdown:=Count;

  S.Write(Countdown, SizeOf(Countdown));

  ForEach(@Perform);
 end;

function TPool.GetItem(var S: TStream): Pointer;
 begin
  Abstract;
 end;

procedure TPool.PutItem(var S: TStream; Item: Pointer);
 begin
  Abstract;
 end;

function TPool.Add(Key: Pointer; var FinalKey: Pointer): xInteger;
 begin
  Abstract;
 end;

procedure TPool.Flush;
 var
  Stream: PRamStream;
 begin
  if Changed and StatEnabled then
   begin
    Stream:=New(PRamStream, Init);

    Store(Stream^);

    if not jt.rf.Add(rf, ResourceName, Stream, StreamLinker) then
     jt.Report('Failed to store ' + ResourceName + ' resource of ' + StatName, True);

    Dispose(Stream, Done);

    Changed:=False;
   end;
 end;

destructor TPool.Done;
 begin
  Flush;

  inherited Done;
 end;

{ TPoolIndex }

constructor TPoolIndex.Init(const APool: PPool);
 procedure Transmit(Item: Pointer); far;
  begin
   Insert(Item);
  end;
 begin
  inherited Init(APool^.Count, $100);

  Pool:=APool;

  Pool^.ForEach(@Transmit);
 end;

function TPoolIndex.Compare(Key1, Key2: Pointer): xInteger;
 begin
  Abstract;
 end;

procedure TPoolIndex.FreeItem(Item: Pointer);
 begin
 end;

function TPoolIndex.Add(Key: Pointer; var SearchIndex: xInteger): xInteger;
 var
  Index: xInteger;
  FinalKey: Pointer;
 begin
  Index:=Pool^.Add(Key, FinalKey);

  if Index <> -1 then
   if SearchIndex <> -1 then
    AtInsert(SearchIndex, FinalKey)
   else
    Insert(FinalKey);

  Add:=Index;
 end;

{ TStringPool }

function TStringPool.GetItem(var S: TStream): Pointer;
 var
  I: PStringPoolItem;
  L: Byte;
 begin
  New(I);

  GetItem:=I;

  { read original }

  S.Read(L, 1);

  GetMem(I^.Original, L + 1);

  I^.Original^[0]:=Char(L);

  S.Read(I^.Original^[1], L);

  { read prepared }

  S.Read(L, 1);

  if L = 0 then
   I^.Prepared:=NewStrEx(I^.Original^)
  else
   begin
    GetMem(I^.Prepared, L + 1);

    I^.Prepared^[0]:=Char(L);

    S.Read(I^.Prepared^[1], L);
   end;
 end;

procedure TStringPool.PutItem(var S: TStream; Item: Pointer);
 var
  I: PStringPoolItem absolute Item;
 begin
  if I^.Original^ = I^.Prepared^ then
   begin
    S.WriteStr(I^.Original);
    S.WriteStr(nil);
   end
  else
   begin
    S.WriteStr(I^.Original);
    S.WriteStr(I^.Prepared);
   end;
 end;

procedure TStringPool.FreeItem(Item: Pointer);
 var
  I: PStringPoolItem absolute Item;
 begin
  DisposeStr(I^.Original);
  DisposeStr(I^.Prepared);

  Dispose(I);
 end;

function TStringPool.Add(Key: Pointer; var FinalKey: Pointer): xInteger;
 begin
  Add:=Count;

  Insert(Key);

  FinalKey:=Key;

  Changed:=True;
 end;

procedure TStringPool.PrepareFirst(var S: String);
 begin
 end;

procedure TStringPool.Prepare(var S: String);
 begin
 end;

{ TNameStringPool }

procedure TNameStringPool.Prepare(var S: String);
 var
  K: Byte;
 begin
  for K:=Length(S) downto 1 do
   if S[K] in ['.', '_'] then
    System.Delete(S, K, 1);

  StUpcaseEx(S);
 end;

{ TSubjectStringPool }

procedure TSubjectStringPool.PrepareFirst(var S: String);
 var
  K: Byte;
 begin
  while StUpcase(Copy(S, 1, 2)) = 'RE' do
   begin
    K:=Pos(':', S);

    if (K > 0) and (K < 8)  then
     begin
      System.Delete(S, 1, K);

      S:=LTrim(S);
     end
    else
     Break;
   end;

  if StUpcase(S) = '<NONE>' then
   S:='';
 end;

procedure TSubjectStringPool.Prepare(var S: String);
 begin
  StUpcaseEx(S);
 end;

{ TStringPoolIndex }

function TStringPoolIndex.IndexOfString(Value: String): Longint;
 var
  Index: xInteger;
  Item: PStringPoolItem;
  S: String;
 begin
  PStringPool(Pool)^.PrepareFirst(Value);

  S:=Value;

  PStringPool(Pool)^.Prepare(S);

  if Search(@S, Index) then
   IndexOfString:=Pool^.IndexOf(At(Index))
  else
   begin
    New(Item);

    Item^.Original:=NewStrEx(Value);
    Item^.Prepared:=NewStrEx(S);

    IndexOfString:=Add(Item, Index);
   end;
 end;

function TStringPoolIndex.GetString(const Index: Longint): String;
 var
  P: PString;
 begin
  P:=PStringPoolItem(Pool^.At(Index))^.Original;

  if P = nil then
   GetString:=''
  else
   GetString:=P^;
 end;

function TStringPoolIndex.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PStringPoolItem(Item)^.Prepared;
 end;

function TStringPoolIndex.Compare(Key1, Key2: Pointer): xInteger;
 begin
  if PString(Key1)^ < PString(Key2)^ then Compare:=-1 else
  if PString(Key1)^ > PString(Key2)^ then Compare:=1 else
   Compare:=0;
 end;

{ TAddressPool }

function TAddressPool.GetItem(var S: TStream): Pointer;
 var
  Address: PAddress;
 begin
  New(Address);

  S.Read(Address^, SizeOf(TAddress));

  GetItem:=Address;
 end;

procedure TAddressPool.PutItem(var S: TStream; Item: Pointer);
 begin
  S.Write(PAddress(Item)^, SizeOf(TAddress));
 end;

procedure TAddressPool.FreeItem(Item: Pointer);
 begin
  Dispose(PAddress(Item));
 end;

function TAddressPool.Add(Key: Pointer; var FinalKey: Pointer): xInteger;
 begin
  Add:=Count;

  New(PAddress(FinalKey));

  PAddress(FinalKey)^:=PAddress(Key)^;

  Insert(FinalKey);

  Changed:=True;
 end;

{ TAddressPoolIndex }

function TAddressPoolIndex.IndexOfAddress(const Value: TAddress): Longint;
 var
  Index: xInteger;
 begin
  if Search(@Value, Index) then
   IndexOfAddress:=Pool^.IndexOf(At(Index))
  else
   IndexOfAddress:=Add(@Value, Index);
 end;

function TAddressPoolIndex.GetAddress(const Index: Longint): PAddress;
 var
  Address: PAddress;
 begin
  Address:=Pool^.At(Index);

  if Address = nil then
   GetAddress:=@NullAddress
  else
   GetAddress:=Address;
 end;

function TAddressPoolIndex.Compare(Key1, Key2: Pointer): xInteger;
 begin
  Compare:=AddressCompare(PAddress(Key1)^, PAddress(Key2)^);
 end;

{ NewStrEx }

function NewStrEx(const S: String): PString;
 var
  P: PString;
 begin
  GetMem(P, Length(S) + 1);

  P^:=S;

  NewStrEx:=P;
 end;

{ lrGetArea }

function lrGetArea(const LogRecord: TLogRecord): String;
 begin
  lrGetArea:=AreaPoolIndex^.GetString(LogRecord.AreaIndex);
 end;

{ lrGetFromName }

function lrGetFromName(const LogRecord: TLogRecord): String;
 begin
  lrGetFromName:=FromNamePoolIndex^.GetString(LogRecord.FromNameIndex);
 end;

{ lrGetFromAddress }

function lrGetFromAddress(const LogRecord: TLogRecord): String;
 begin
  lrGetFromAddress:=FromAddressPoolIndex^.GetString(LogRecord.FromAddressIndex);
 end;

{ lrGetToName }

function lrGetToName(const LogRecord: TLogRecord): String;
 begin
  lrGetToName:=ToNamePoolIndex^.GetString(LogRecord.ToNameIndex);
 end;

{ lrGetSubject }

function lrGetSubject(const LogRecord: TLogRecord): String;
 begin
  lrGetSubject:=SubjectPoolIndex^.GetString(LogRecord.SubjectIndex);
 end;

{ lrGetFromLink }

function lrGetFromLink(const LogRecord: TLogRecord): PAddress;
 var
  Address: PAddress;
 begin
  Address:=FromLinkPool^.At(LogRecord.FromLinkIndex);

  if Address = nil then
   lrGetFromLink:=@NullAddress
  else
   lrGetFromLink:=Address;
 end;

{ lrGetLink }

function lrGetLink(const LogRecord: TLogRecord): PAddress;
 var
  Address: PAddress;
 begin
  Address:=FromLinkPool^.At(LogRecord.LinkIndex);

  if Address = nil then
   lrGetLink:=@NullAddress
  else
   lrGetLink:=Address;
 end;

{ lrQueryArea }

function lrQueryArea(const LogRecord: TLogRecord; var Area, st: Pointer): Boolean;
 begin
  Area:=jt.area.Seek(AreaPoolIndex^.GetString(LogRecord.AreaIndex));

  if Area <> nil then
   begin
    st:=jt.area.st(Area);

    lrQueryArea:=True;
   end
  else
   lrQueryArea:=False;
 end;

{ AllowDetailedCatch }

function AllowDetailedCatch(const Area: Pointer): Boolean;
 begin
  AllowDetailedCatch:=jt.rests.Check(StatCatchDetailed, nil, jt.area.GetName(Area));
 end;

{ AllowQuotePercentCatch }

function AllowQuotePercentCatch(const Area: Pointer): Boolean;
 begin
  AllowQuotePercentCatch:=jt.rests.Check(StatCatchQuotePercent, nil, jt.area.GetName(Area));
 end;

end.
