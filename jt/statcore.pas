unit StatCore;

interface
uses
     Objects,

     Wizard,

     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     jtMHLcmn,

     StatCmn;

type
 PStater = ^TStater;
 TStater = object(TObject)
  rf: Pointer;
  ResourceName: String;

  Logger: PLogger;

  constructor Init(const Arf: Pointer; const AResourceName: String);
  procedure LogMessage(const Area, msg, Link: Pointer; const Source, SourceType: Longint);
  procedure LogLink(const Link: Pointer; const LastTraffic, TotalTraffic, TotalCount, Source, SourceType: Longint);
  procedure LogArea(const Area: Pointer; const LastTraffic, TotalTraffic, TotalCount, Source, SourceType: Longint);
  procedure Flush;
  destructor Done; virtual;
 end;

const
 CommonStater           : PStater               = nil;

function CreateKeyName: String;

function ParseKeyName(Name: String; var DT: TDateTime; var Suffix: String): Boolean;

implementation

{ TStater }

constructor TStater.Init(const Arf: Pointer; const AResourceName: String);
 begin
  inherited Init;

  rf:=Arf;
  ResourceName:=AResourceName;

  Logger:=New(PLogger, Init(rf, ResourceName + '.Log'));
 end;

procedure TStater.LogMessage(const Area, msg, Link: Pointer; const Source, SourceType: Longint);
 var
  Lines, Quoted: Longint;
  LogRecord: TLogRecord;
  Address: TAddress;
  msgp: Pointer;
  DT: TDateTime;
  B: Byte;
  S: String;
 begin
  if (Area <> nil) and (msg <> nil) then
   begin
    { // area }

    LogRecord.AreaIndex:=AreaPoolIndex^.IndexOfString(jt.area.GetName(Area)^);

    { // fromname }

    GetPStringEx(jt.msg.GetFromName(msg), S);

    LogRecord.FromNameIndex:=FromNamePoolIndex^.IndexOfString(S);

    { // fromaddress }

    msgp:=jt.msg.CreateParser(msg, True);

    if jt.msg.p.GetKludge(msgp, #1'MSGID:', S) then
     begin
      LogRecord.FromAddressIndex:=FromAddressPoolIndex^.IndexOfString(ExtractWord(2, S, [' ']));

      LogRecord.MSGIDCRC32:=StringCRC32(S, -1);
     end
    else
     begin
      LogRecord.FromAddressIndex:=-1;

      LogRecord.MSGIDCRC32:=-1;
     end;

    { // toname }

    GetPStringEx(jt.msg.GetToName(msg), S);

    LogRecord.ToNameIndex:=ToNamePoolIndex^.IndexOfString(S);

    { // subject }

    GetPStringEx(jt.msg.GetSubject(msg), S);

    LogRecord.SubjectIndex:=SubjectPoolIndex^.IndexOfString(S);

    { // written udt }

    jt.msg.GetWritten(msg, DT);

    DateTimeToUnixDateTime(DT, LogRecord.WrittenUDT);

    { // arrived udt }

    jt.msg.GetArrived(msg, DT);

    DateTimeToUnixDateTime(DT, LogRecord.ArrivedUDT);

    { // fromlink }

    if Link = nil then
     LogRecord.FromLinkIndex:=-1
    else
     begin
      jt.link.GetAddress(Link, Address);

      LogRecord.FromLinkIndex:=FromLinkPoolIndex^.IndexOfAddress(Address);
     end;

    { // source }

    LogRecord.Source:=Source;
    LogRecord.SourceType:=SourceType;

    { // size }

    LogRecord.Size:=jt.msg.Size(msg);

    { // quote percent }

    if AllowQuotePercentCatch(Area) then
     begin
      Lines:=0;
      Quoted:=0;

      jt.msg.p.SetTextPos(msgp, 0);

      while not jt.msg.p.EndOfMessage(msgp) do
       begin
        jt.msg.p.GetString(msgp, S);

        if (S <> '') and (S[1] = #1) then
         Continue;

        Inc(Lines);

        B:=Pos('>', S);

        if (B > 0) and (B <= 5) then
         Inc(Quoted);
       end;

      if (Lines = 0) or (Quoted = 0) then
       LogRecord.QuotePercent:=0
      else
       LogRecord.QuotePercent:=Trunc(Quoted * 100 / Lines);
     end
    else
     LogRecord.QuotePercent:=-1;

    jt.msg.DestroyParser(msgp);

    { // do the blues... }

    Logger^.Log(LogRecord);
   end;
 end;

procedure TStater.LogLink(const Link: Pointer; const LastTraffic, TotalTraffic, TotalCount, Source,
  SourceType: Longint);
 var
  LogRecord: TLogRecord;
  Address: TAddress;
 begin
  FillChar(LogRecord, SizeOf(LogRecord), 0);

  LogRecord.Source:=Source;
  LogRecord.SourceType:=SourceType;

  if DebugLogLink then
   jt.LogWrite('~', 'StatCore/LL: link "' + AddressOfLink(Link) + '"; ' +
                    'last=' + HexL(LastTraffic) + ', ' +
                    'traffic=' + Long2Str(TotalTraffic) + ', ' +
                    'count=' + Long2Str(TotalCount) + '; ' +
                    'src=' + Long2Str(Source) + ', ' +
                    'srct=' + Long2Str(SourceType));

  if Link = nil then
   LogRecord.LinkIndex:=-1
  else
   begin
    jt.link.GetAddress(Link, Address);

    LogRecord.LinkIndex:=FromLinkPoolIndex^.IndexOfAddress(Address);
   end;

  LogRecord.LastTraffic:=LastTraffic;
  LogRecord.TotalTraffic:=TotalTraffic;
  LogRecord.TotalCount:=TotalCount;

  Logger^.Log(LogRecord);
 end;

procedure TStater.LogArea(const Area: Pointer; const LastTraffic, TotalTraffic, TotalCount, Source,
  SourceType: Longint);
 var
  LogRecord: TLogRecord;
  Address: TAddress;
 begin
  FillChar(LogRecord, SizeOf(LogRecord), 0);

  LogRecord.Source:=Source;
  LogRecord.SourceType:=SourceType;

  if DebugLogArea then
   jt.LogWrite('~', 'StatCore/LA: area "' + NameOfArea(Area) + '"; ' +
                    'last=' + HexL(LastTraffic) + ', ' +
                    'traffic=' + Long2Str(TotalTraffic) + ', ' +
                    'count=' + Long2Str(TotalCount) + '; ' +
                    'src=' + Long2Str(Source) + ', ' +
                    'srct=' + Long2Str(SourceType));

  if Area = nil then
   LogRecord.AreaIndex:=-1
  else
   LogRecord.AreaIndex:=AreaPoolIndex^.IndexOfString(jt.area.GetName(Area)^);

  LogRecord.LastTraffic:=LastTraffic;
  LogRecord.TotalTraffic:=TotalTraffic;
  LogRecord.TotalCount:=TotalCount;

  Logger^.Log(LogRecord);
 end;

procedure TStater.Flush;
 begin
  Logger^.Flush;
 end;

destructor TStater.Done;
 begin
  Dispose(Logger, Done);

  inherited Done;
 end;

{ CreateKeyName }

function CreateKeyName: String;
 var
  DT: TDateTime;
 begin
  GetCurrentDateTime(DT);

  CreateKeyName:='Stx.' + Long2Str(DT.Year) + '/' +
                          lz(DT.Month) + '/' +
                          lz(DT.Day) + '.' +
                          lz(DT.Hour) + ':' +
                          lz(DT.Min) + ':' +
                          lz(DT.Sec);
 end;

{ ParseKeyName }

function ParseKeyName(Name: String; var DT: TDateTime; var Suffix: String): Boolean;
 function GetToken(const Divider: Char): String;
  var
   K: Byte;
  begin
   K:=Pos(Divider, Name);

   if K = 0 then
    begin
     GetToken:=Name;

     Name:='';
    end
   else
    begin
     GetToken:=Copy(Name, 1, K - 1);

     Delete(Name, 1, K);
    end;
  end;
 begin
  ParseKeyName:=False;

  if Copy(Name, 1, 4) <> 'Stx.' then
   Exit;

  Delete(Name, 1, 4);

  if not (Str2Word(GetToken('/'), DT.Year) and
          Str2Word(GetToken('/'), DT.Month) and
          Str2Word(GetToken('.'), DT.Day) and
          Str2Word(GetToken(':'), DT.Hour) and
          Str2Word(GetToken(':'), DT.Min) and
          Str2Word(GetToken('.'), DT.Sec)) then Exit;

  ParseKeyName:=IsValidDateTime(DT);

  Suffix:=Name;
 end;

end.
