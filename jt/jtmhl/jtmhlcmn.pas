unit jtMHLcmn;

interface
uses
     Dos,
     Strings,

     Wizard;

type
 TDosDateTime = packed record
  Time, Date: System.Word;
 end;

 PAddress = ^TAddress;
 TAddress = packed record
  Zone, Net, Node, Point: System.Integer;
 end;

 PDateTime = ^TDateTime;
 TDateTime = packed record
  Hour, Min, Sec, Sec100, Day, Month, Year: Word;
 end;

const
 DefaultZone    : System.Integer = 2;
 AddressCharSet : TCharset       = [':', '/', '.'];

 paZone                          = $01;
 paNet                           = $02;
 paNode                          = $04;
 paPoint                         = $08;

 paZoneNetNode                   = paZone or paNet or paNode;
 paAll                           = paZone or paNet or paNode or paPoint;

 MaxLineSize    : Longint        = $4000;
 MaxMessageSize : Longint        = $10000;

 NullAddress    : TAddress       = (Zone: 0; Net: 0; Node: 0; Point: 0);

 maNone                          = $00000000;
 maPrivate                       = $00000001;
 maCrash                         = $00000002;
 maReceived                      = $00000004;
 maSent                          = $00000008;
 maAttach                        = $00000010;
 maTransit                       = $00000020;
 maOrphan                        = $00000040;
 maKill                          = $00000080;
 maLocal                         = $00000100;
 maHold                          = $00000200;
 maFRq                           = $00000400;
 maRRq                           = $00000800;
 maRRc                           = $00001000;
 maARq                           = $00002000;
 maURq                           = $00004000;
 maScanned                       = $00008000;
 maRead                          = $00010000;

 mfNone                          = $0000;
 mfNoText                        = $0001;

type
 TAttributeName = packed record
  Attribute: Longint;
  ShortName, FullName: PChar;
 end;

const
 AttributeNames: array[1..17] of TAttributeName = (
  (Attribute: maPrivate;  ShortName: 'Pvt'; FullName: 'Private'),
  (Attribute: maCrash;    ShortName: 'Cra'; FullName: 'Crash'),
  (Attribute: maReceived; ShortName: 'Rcv'; FullName: 'Received'),
  (Attribute: maSent;     ShortName: 'Snt'; FullName: 'Sent'),
  (Attribute: maAttach;   ShortName: 'Att'; FullName: 'Attach'),
  (Attribute: maTransit;  ShortName: 'Trs'; FullName: 'Transit'),
  (Attribute: maOrphan;   ShortName: 'Orp'; FullName: 'Orphan'),
  (Attribute: maKill;     ShortName: 'K/s'; FullName: 'Kill/sent'),
  (Attribute: maLocal;    ShortName: 'Loc'; FullName: 'Local'),
  (Attribute: maHold;     ShortName: 'Hld'; FullName: 'Hold'),
  (Attribute: maFRq;      ShortName: 'FRq'; FullName: 'FRQ'),
  (Attribute: maRRq;      ShortName: 'RRq'; FullName: 'RRQ'),
  (Attribute: maRRc;      ShortName: 'RRc'; FullName: 'RRC'),
  (Attribute: maARq;      ShortName: 'ARq'; FullName: 'ARQ'),
  (Attribute: maURq;      ShortName: 'URq'; FullName: 'URQ'),
  (Attribute: maScanned;  ShortName: 'Scn'; FullName: 'Scanned'),
  (Attribute: maRead;     ShortName: 'Rdd'; FullName: 'Read'));

function AddressToStr(const Address: TAddress): String; {*}
function AddressToStrPointless(const Address: TAddress): String; {*}
function AddressToStrEx(const Address: TAddress): String; {*}
function StrToAddress(Source: String; var Address: TAddress): Boolean; {*}
procedure ClearAddress(var Address: TAddress); {*}
function IsCleanAddress(var Address: TAddress): Boolean; {*}
function AddressCompare(const First, Second: TAddress): Longint; {*}
function AddressEqu(const First, Second: TAddress): Boolean; {*}
procedure PatchAddress(const Flags: Longint; const Valid: TAddress; var Partial: TAddress); {*}

procedure ClearDateTime(var DateTime: TDateTime); {*}
function IsRealDateTime(var DateTime: TDateTime): Boolean; {*}
function IsValidDateTime(var DateTime: TDateTime): Boolean; {*}
procedure GetDateTime(const DateTime: TDateTime; var Hour, Min, Sec, Sec100, Day, Month, Year: Word); {*}
procedure SetDateTime(var DateTime: TDateTime; const Hour, Min, Sec, Sec100, Day, Month, Year: Word); {*}
procedure GetCurrentDateTime(var DateTime: TDateTime); {*}
procedure DateTimeToDosDateTime(var DateTime: TDateTime; var DosDateTime: Longint); {*}
procedure DosDateTimeToDateTime(var DosDateTime: Longint; var DateTime: TDateTime); {*}
function GregorianToJulian(DateTime: TDateTime): Longint; {*}
procedure JulianToGregorian(JulianDN: Longint; var Year, Month, Day: Word); {*}
procedure UnixDateTimeToDateTime(SecsPast: Longint; var DateTime: TDateTime); {*}
procedure DateTimeToUnixDateTime(const DateTime: TDateTime; var SecsPast: Longint); {*}
procedure DateTimeToMSGDateTime(const DT: TDateTime; var L: Longint); {*}
procedure MSGDateTimeToDateTime(const A: Longint; var DT: TDateTime); {*}
function DateTimeCompare(const First, Second: TDateTime): Integer; {*}
function JulianToStr(const JulianDN: Longint): String; {*}

procedure MonthStringToMonthNumber(S: String; var Month: Word); {*}
function MonthNumberToMonthString(const Month: Word): String; {*}

function GenerateMSGID: String; {*}
function GenerateUnixTimeMSGID: String; {*}

function LoCase(Ch: Char): Char;

function CreateDirectory(Directory: String): Boolean;

function UpdateCRC32(Octet: Byte; Crc: Longint): Longint; {*}
function StringCRC32(const S: String; Crc: Longint): Longint; {*}
function PCharCRC32(S: PChar; Crc: Longint): Longint; {*}

function Y2ToDouble(const Year: Longint): Longint;
function DoubleToY2(const Year: Longint): Longint;

function GetAttributesShortNames(const Attributes: Longint): String; {*}

function WrapLine(var Line: PChar; var S: String; const Margin: Longint): Boolean;

implementation

const
 mfdDay        = $001F;
 mfdMonth      = $01E0;
 mfdYear       = $FE00;
 mftTwoSecs    = $001F;
 mftMinutes    = $07E0;
 mftHours      = $F800;
 sfdDay        = 0;
 sfdMonth      = 5;
 sfdYear       = 9;
 sftTwoSecs    = 0;
 sftMinutes    = 5;
 sftHours      = 11;

 C1970         = 2440588;
 D0            = 1461;
 D1            = 146097;
 D2            = 1721119;

{ AddressToStr }

function AddressToStr(const Address: TAddress): String;
 begin
  AddressToStr:=
    Long2Str(Address.Zone) + ':' +
    Long2Str(Address.Net) + '/' +
    Long2Str(Address.Node) + '.' +
    Long2Str(Address.Point);
 end;

function AddressToStrPointless(const Address: TAddress): String;
 begin
  AddressToStrPointless:=
    Long2Str(Address.Zone) + ':' +
    Long2Str(Address.Net) + '/' +
    Long2Str(Address.Node);
 end;

function AddressToStrEx(const Address: TAddress): String;
 begin
  if Address.Point = 0 then
   AddressToStrEx:=AddressToStrPointless(Address)
  else
   AddressToStrEx:=AddressToStr(Address);
 end;

function StrToAddress(Source: String; var Address: TAddress): Boolean;
 begin
  StrToAddress:=False;

  ClearAddress(Address);

  if Source = '' then
   Exit;

  if Source[1] in ['/', ':'] then
   Delete(Source, 1, 1);

  if Pos('@', Source) <> 0 then
   Source:=Copy(Source, 1, Pos('@', Source) - 1);

  if Source = '' then
   Exit;

  if Pos(':', Source) = 0 then
   if Pos('/', Source) = 0 then
    if Pos('.', Source) = 1 then
     begin
      Delete(Source, 1, 1);

      StrToAddress:=Str2Integer(Source, Address.Point);
     end
    else
     begin
      StrToAddress:=Str2Integer(ExtractWord(1, Source, ['.']), Address.Node) and
                    Str2Integer(ExtractWord(2, Source, ['.']), Address.Point);
     end
   else
    begin
     StrToAddress:=Str2Integer(ExtractWord(1, Source, ['/']), Address.Net) and
                   Str2Integer(ExtractWord(2, Source, ['/', '.']), Address.Node) and
                   Str2Integer(ExtractWord(3, Source, ['/', '.']), Address.Point);
    end
   else
  if Pos('/', Source) <> 0 then
   begin
    StrToAddress:=Str2Integer(ExtractWord(1, Source, AddressCharSet), Address.Zone) and
                  Str2Integer(ExtractWord(2, Source, AddressCharSet), Address.Net) and
                  Str2Integer(ExtractWord(3, Source, AddressCharSet), Address.Node) and
                  Str2Integer(ExtractWord(4, Source, AddressCharSet), Address.Point);
   end
  else
   StrToAddress:=Str2Integer(ExtractWord(1, Source, AddressCharSet), Address.Zone) and
                 Str2Integer(ExtractWord(2, Source, AddressCharSet), Address.Net);
 end;

procedure ClearAddress(var Address: TAddress);
 begin
  FillChar(Address, SizeOf(Address), 0);
 end;

function IsCleanAddress(var Address: TAddress): Boolean;
 begin
  IsCleanAddress:=(Address.Zone = 0) and (Address.Net = 0) and (Address.Node = 0) and (Address.Point = 0);
 end;

function AddressCompare(const First, Second: TAddress): Longint;
 begin
  if First.Zone < Second.Zone then AddressCompare:=-1 else
  if First.Zone > Second.Zone then AddressCompare:=1 else
   if First.Net < Second.Net then AddressCompare:=-1 else
   if First.Net > Second.Net then AddressCompare:=1 else
    if First.Node < Second.Node then AddressCompare:=-1 else
    if First.Node > Second.Node then AddressCompare:=1 else
     if First.Point < Second.Point then AddressCompare:=-1 else
     if First.Point > Second.Point then AddressCompare:=1 else
      AddressCompare:=0;
 end;

function AddressEqu(const First, Second: TAddress): Boolean;
 begin
  AddressEqu:=(First.Zone = Second.Zone) and
              (First.Net = Second.Net) and
              (First.Node = Second.Node) and
              (First.Point = Second.Point);
 end;

procedure PatchAddress(const Flags: Longint; const Valid: TAddress; var Partial: TAddress);
 begin
  if (Flags and paZone = paZone) and (Partial.Zone = 0) then Partial.Zone:=Valid.Zone;
  if (Flags and paNet = paNet) and (Partial.Net = 0) then Partial.Net:=Valid.Net;
  if (Flags and paNode = paNode) and (Partial.Node = 0) then Partial.Node:=Valid.Node;
  if (Flags and paPoint = paPoint) and (Partial.Point = 0) then Partial.Point:=Valid.Point;
 end;

procedure ClearDateTime(var DateTime: TDateTime);
 begin
  FillChar(DateTime, SizeOf(DateTime), 0);
 end;

function IsRealDateTime(var DateTime: TDateTime): Boolean;
 begin
  IsRealDateTime:=DateTime.Year >= 1980;
 end;

function IsValidDateTime(var DateTime: TDateTime): Boolean;
 begin
  with DateTime do
   IsValidDateTime:=(Year >= 1980) and
                               (Month >= 1) and (Month <= 12) and
                               (Day >= 1) and (Day <= 31) and
                               (Hour >= 0) and (Hour <= 23) and
                               (Min >= 0) and (Min <= 59) and
                               (Sec >= 0) and (Sec <= 59);
 end;

procedure GetDateTime(const DateTime: TDateTime; var Hour, Min, Sec, Sec100, Day, Month, Year: Word);
 begin
  Hour:=DateTime.Hour;
  Min:=DateTime.Min;
  Sec:=DateTime.Sec;
  Sec100:=DateTime.Sec100;
  Day:=DateTime.Day;
  Month:=DateTime.Month;
  Year:=DateTime.Year;
 end;

procedure SetDateTime(var DateTime: TDateTime; const Hour, Min, Sec, Sec100, Day, Month, Year: Word);
 begin
  DateTime.Hour:=Hour;
  DateTime.Min:=Min;
  DateTime.Sec:=Sec;
  DateTime.Sec100:=Sec100;
  DateTime.Day:=Day;
  DateTime.Month:=Month;
  DateTime.Year:=Year;
 end;

procedure GetCurrentDateTime(var DateTime: TDateTime);
 var
{$IFDEF VIRTUALPASCAL}
  Year, Month, Day, Dow, Hour, Min, Sec, Sec100: Longint;
{$ELSE}
  Year, Month, Day, {$IFNDEF DELPHI}Dow,{$ENDIF} Hour, Min, Sec, Sec100: Word;
{$ENDIF}
 begin
  {$IFDEF DELPHI}
  DecodeDate(Date, Year, Month, Day);
  DecodeTime(Time, Hour, Min, Sec, Sec100);
  {$ELSE}
  Dos.GetDate(Year, Month, Day, Dow);
  Dos.GetTime(Hour, Min, Sec, Sec100);
  {$ENDIF}

  DateTime.Year:=Year;
  DateTime.Month:=Month;
  DateTime.Day:=Day;
  DateTime.Hour:=Hour;
  DateTime.Min:=Min;
  DateTime.Sec:=Sec;
  DateTime.Sec100:=Sec100;
 end;

procedure DateTimeToDosDateTime(var DateTime: TDateTime; var DosDateTime: Longint);
 var
  DT: TDosDateTime absolute DosDateTime;
 begin
  with DateTime, DT do
   begin
    Date:=(Year - 1980) shl sfdYear + Month shl sfdMonth + Day shl sfdDay;
    Time:=Hour shl sftHours + Min shl sftMinutes + (Sec div 2) shl sftTwoSecs;
   end;
 end;

procedure DosDateTimeToDateTime(var DosDateTime: Longint; var DateTime: TDateTime);
 var
  DT: TDosDateTime absolute DosDateTime;
 begin
  with DateTime, Dt do
   begin
    Year:=(Date and mfdYear) shr sfdYear + 1980;
    Month:=(Date and mfdMonth) shr sfdMonth;
    Day:=(Date and mfdDay) shr sfdDay;
    Hour:=(Time and mftHours) shr sftHours;
    Min:=(Time and mftMinutes) shr sftMinutes;
    Sec:=((Time and mftTwoSecs) shr sftTwoSecs) * 2;
   end;
 end;

function GregorianToJulian(DateTime: TDateTime): Longint;
 var
  Century: Longint;
  XYear: Longint;
  Month: Longint;
 begin
  Month:=DateTime.Month;
  if Month <= 2 then
   begin
    Dec(DateTime.Year);
    Inc(Month, 12);
   end;
  Dec(Month, 3);
  Century:=DateTime.Year Div 100;
  XYear:=DateTime.Year Mod 100;
  Century:=(Century * D1) shr 2;
  XYear:=(XYear * D0) shr 2;
  GregorianToJulian:=((((Month * 153) + 2) div 5) + DateTime.Day) + D2 + XYear + Century;
 end;

procedure JulianToGregorian(JulianDN: Longint; var Year, Month, Day: Word);
 var
  Temp, XYear: Longint;
  YYear, YMonth, YDay: Integer;
 begin
  Temp:=(((JulianDN - D2) shl 2) - 1);
  XYear:=(Temp mod D1) or 3;
  JulianDN:=Temp div D1;
  YYear:=(XYear div D0);
  Temp:=((((XYear mod D0) + 4) shr 2) * 5) - 3;
  YMonth:=Temp div 153;

  if YMonth >= 10 then
   begin
    YYear:=YYear + 1;
    YMonth:=YMonth - 12;
   end;

  YMonth:=YMonth + 3;
  YDay:=Temp mod 153;
  YDay:=(YDay + 5) div 5;
  Year:=YYear + (JulianDN * 100);
  Month:=YMonth;
  Day:=YDay;
 end;

procedure UnixDateTimeToDateTime(SecsPast: Longint; var DateTime: TDateTime);
 var
  DateNum: Longint;
  Year, Month, Day: Word;
 begin
  Datenum:=(SecsPast div 86400) + c1970;

  JulianToGregorian(DateNum, Year, Month, Day);

  DateTime.Year:=Year;
  DateTime.Month:=Month;
  DateTime.Day:=Day;

  SecsPast:=SecsPast mod 86400;
  DateTime.Hour:=SecsPast div 3600;
  SecsPast:=SecsPast mod 3600;
  DateTime.Min:=SecsPast div 60;
  DateTime.Sec:=SecsPast mod 60;
 end;

procedure DateTimeToUnixDateTime(const DateTime: TDateTime; var SecsPast: Longint);
 var
  DaysPast: Longint;
 begin
  DaysPast:=GregorianToJulian(DateTime) - c1970;
  SecsPast:=DaysPast * 86400;
  SecsPast:=SecsPast + (Longint(DateTime.Hour) * 3600) + (DateTime.Min * 60) + (DateTime.Sec);
 end;

procedure MonthStringToMonthNumber(S: String; var Month: Word);
 var
  K: Byte;
 const
  MonthStrings: Array[1..12] Of String[3] = ('JAN', 'FEB', 'MAR', 'APR',
   'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC');
 begin
  for K:=1 to Length(S) do
   S[K]:=UpCase(S[K]);

  for K:=1 to 12 do
   if MonthStrings[K] = S then
    begin
     Month:=K;
     Exit;
    end;

  Month:=0;
 end;

function MonthNumberToMonthString(const Month: Word): String;
 const
  MonthStrings: Array[1..12] Of String[3] = ('Jan', 'Feb', 'Mar', 'Apr',
   'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec');
 begin
  if (Month > 0) and (Month < 13) then
   MonthNumberToMonthString:=MonthStrings[Month]
  else
   MonthNumberToMonthString:='???';
 end;

function LongintToHex(const Stamp: Longint): String;
 const
  Digits: array[$0..$F] of Char = '0123456789abcdef';
 var
  StampW: packed record L, H: System.Word end absolute Stamp;
 begin
  LongintToHex:=Digits[Hi(StampW.H) shr 4] +
                Digits[Hi(StampW.H) and $F] +
                Digits[Lo(StampW.H) shr 4] +
                Digits[Lo(StampW.H) and $F] +
                Digits[Hi(StampW.L) shr 4] +
                Digits[Hi(StampW.L) and $F] +
                Digits[Lo(StampW.L) shr 4] +
                Digits[Lo(StampW.L) and $F];
 end;

function GenerateMSGID: String;
 const
  OldMSGID: Longint = $00000000;
 var
  Stamp: Longint;
  {$IFNDEF DELPHI}
  Dow,
  {$ENDIF}
  Year, Month, Day, Hour, Min, Sec, Sec100:
  {$IFDEF VIRTUALPASCAL}
   Longint;
  {$ELSE}
   Word;
  {$ENDIF}
 begin
  repeat
   {$IFDEF DELPHI}
    DecodeDate(Date, Year, Month, Day);
    DecodeTime(Time, Hour, Min, Sec, Sec100);
   {$ELSE}
    Dos.GetDate(Year, Month, Day, Dow);
    Dos.GetTime(Hour, Min, Sec, Sec100);
   {$ENDIF}

   Stamp:=Longint(Year + 10) * 355 * 24 * 60 * 60;
   Stamp:=Stamp + Longint(Month) * 30 * 24 * 60 * 60;
   Stamp:=Stamp + Longint(Day) * 24 * 60 * 60;
   Stamp:=Stamp + Longint(Hour) * 60 * 60;
   Stamp:=Stamp + Longint(Min) * 60;
   Stamp:=Stamp + Longint(Sec);
   Stamp:=(Stamp shl 7) or (Sec100 and $7F);
  until OldMSGID <> Stamp;

  OldMSGID:=Stamp;

  GenerateMSGID:=LongintToHex(Stamp);
 end;

function GenerateUnixTimeMSGID: String;
 const
  OldMSGID: Longint = $00000000;
 var
  MSGID: Longint;
  DT: TDateTime;
 begin
  repeat
   GetCurrentDateTime(DT);

   DateTimeToUnixDateTime(DT, MSGID);
  until MSGID <> OldMSGID;

  OldMSGID:=MSGID;

  GenerateUnixTimeMSGID:=LongintToHex(MSGID);
 end;

const
{$IFDEF DELPHI}
 CRC32_Table: array[0..255] of ULong = (
{$ELSE}
 CRC32_Table: array[0..255] of Longint = (
{$ENDIF}
   $00000000, $77073096, $ee0e612c, $990951ba, $076dc419, $706af48f, $e963a535, $9e6495a3,
   $0edb8832, $79dcb8a4, $e0d5e91e, $97d2d988, $09b64c2b, $7eb17cbd, $e7b82d07, $90bf1d91,
   $1db71064, $6ab020f2, $f3b97148, $84be41de, $1adad47d, $6ddde4eb, $f4d4b551, $83d385c7,
   $136c9856, $646ba8c0, $fd62f97a, $8a65c9ec, $14015c4f, $63066cd9, $fa0f3d63, $8d080df5,
   $3b6e20c8, $4c69105e, $d56041e4, $a2677172, $3c03e4d1, $4b04d447, $d20d85fd, $a50ab56b,
   $35b5a8fa, $42b2986c, $dbbbc9d6, $acbcf940, $32d86ce3, $45df5c75, $dcd60dcf, $abd13d59,
   $26d930ac, $51de003a, $c8d75180, $bfd06116, $21b4f4b5, $56b3c423, $cfba9599, $b8bda50f,
   $2802b89e, $5f058808, $c60cd9b2, $b10be924, $2f6f7c87, $58684c11, $c1611dab, $b6662d3d,
   $76dc4190, $01db7106, $98d220bc, $efd5102a, $71b18589, $06b6b51f, $9fbfe4a5, $e8b8d433,
   $7807c9a2, $0f00f934, $9609a88e, $e10e9818, $7f6a0dbb, $086d3d2d, $91646c97, $e6635c01,
   $6b6b51f4, $1c6c6162, $856530d8, $f262004e, $6c0695ed, $1b01a57b, $8208f4c1, $f50fc457,
   $65b0d9c6, $12b7e950, $8bbeb8ea, $fcb9887c, $62dd1ddf, $15da2d49, $8cd37cf3, $fbd44c65,
   $4db26158, $3ab551ce, $a3bc0074, $d4bb30e2, $4adfa541, $3dd895d7, $a4d1c46d, $d3d6f4fb,
   $4369e96a, $346ed9fc, $ad678846, $da60b8d0, $44042d73, $33031de5, $aa0a4c5f, $dd0d7cc9,
   $5005713c, $270241aa, $be0b1010, $c90c2086, $5768b525, $206f85b3, $b966d409, $ce61e49f,
   $5edef90e, $29d9c998, $b0d09822, $c7d7a8b4, $59b33d17, $2eb40d81, $b7bd5c3b, $c0ba6cad,
   $edb88320, $9abfb3b6, $03b6e20c, $74b1d29a, $ead54739, $9dd277af, $04db2615, $73dc1683,
   $e3630b12, $94643b84, $0d6d6a3e, $7a6a5aa8, $e40ecf0b, $9309ff9d, $0a00ae27, $7d079eb1,
   $f00f9344, $8708a3d2, $1e01f268, $6906c2fe, $f762575d, $806567cb, $196c3671, $6e6b06e7,
   $fed41b76, $89d32be0, $10da7a5a, $67dd4acc, $f9b9df6f, $8ebeeff9, $17b7be43, $60b08ed5,
   $d6d6a3e8, $a1d1937e, $38d8c2c4, $4fdff252, $d1bb67f1, $a6bc5767, $3fb506dd, $48b2364b,
   $d80d2bda, $af0a1b4c, $36034af6, $41047a60, $df60efc3, $a867df55, $316e8eef, $4669be79,
   $cb61b38c, $bc66831a, $256fd2a0, $5268e236, $cc0c7795, $bb0b4703, $220216b9, $5505262f,
   $c5ba3bbe, $b2bd0b28, $2bb45a92, $5cb36a04, $c2d7ffa7, $b5d0cf31, $2cd99e8b, $5bdeae1d,
   $9b64c2b0, $ec63f226, $756aa39c, $026d930a, $9c0906a9, $eb0e363f, $72076785, $05005713,
   $95bf4a82, $e2b87a14, $7bb12bae, $0cb61b38, $92d28e9b, $e5d5be0d, $7cdcefb7, $0bdbdf21,
   $86d3d2d4, $f1d4e242, $68ddb3f8, $1fda836e, $81be16cd, $f6b9265b, $6fb077e1, $18b74777,
   $88085ae6, $ff0f6a70, $66063bca, $11010b5c, $8f659eff, $f862ae69, $616bffd3, $166ccf45,
   $a00ae278, $d70dd2ee, $4e048354, $3903b3c2, $a7672661, $d06016f7, $4969474d, $3e6e77db,
   $aed16a4a, $d9d65adc, $40df0b66, $37d83bf0, $a9bcae53, $debb9ec5, $47b2cf7f, $30b5ffe9,
   $bdbdf21c, $cabac28a, $53b39330, $24b4a3a6, $bad03605, $cdd70693, $54de5729, $23d967bf,
   $b3667a2e, $c4614ab8, $5d681b02, $2a6f2b94, $b40bbe37, $c30c8ea1, $5a05df1b, $2d02ef8d
  );

function UpdateCRC32(Octet: Byte; Crc: Longint): Longint;
 begin
  UpdateCRC32:=CRC32_Table[Byte(Crc xor Longint(Octet))] xor ((Crc shr 8) and $00FFFFFF)
 end;

function StringCRC32(const S: String; Crc: Longint): Longint;
 var
  K: Longint;
 begin
  for K:=1 to Length(S) do
   Crc:=CRC32_Table[Byte(Crc xor Longint(S[K]))] xor ((Crc shr 8) and $00FFFFFF);

  StringCRC32:=Crc;
 end;

function PCharCRC32(S: PChar; Crc: Longint): Longint;
 begin
  while S^ <> #0 do
   begin
    Crc:=CRC32_Table[Byte(Crc xor Longint(S^))] xor ((Crc shr 8) and $00FFFFFF);

    Inc(S);
   end;

  PCharCRC32:=Crc;
 end;

function LoCase(Ch: Char): Char;
 begin
  if Ch in ['A'..'Z'] then
   LoCase:=Chr(Ord(Ch) + 32)
  else
   LoCase:=Ch;
 end;

function CreateDirectoryA(Directory: String): Boolean;
 begin
  if IOResult <> 0 then;

  if (Length(Directory) <> 3) and (Directory[Length(Directory)] = '\') then
   Delete(Directory, Length(Directory), 1);

  MkDir(Directory);

  if IOResult <> 0 then;

  CreateDirectoryA:=True;
 end;

function CreateDirectory(Directory: String): Boolean;
 var
  K: Integer;
  S: String;
 begin
  CreateDirectory:=True;

  Directory:=FExpand(Directory);

  if Length(Directory) = 3 then
   Exit;

  if Directory[Length(Directory)] = '\' then
   Delete(Directory, Length(Directory), 1);

  S:='';

  for K:=1 to Length(Directory) do
   if Directory[K] = '\' then
    begin
     CreateDirectoryA(S);

     S:=Concat(S, '\');
    end
   else
    S:=Concat(S, Directory[K]);

  CreateDirectoryA(S);
 end;

function Y2ToDouble(const Year: Longint): Longint;
 begin
  if Year >= 2000 then
   Y2ToDouble:=Year - 2000
  else
   Y2ToDouble:=Year - 1900;
 end;

function DoubleToY2(const Year: Longint): Longint;
 begin
  if Year <= 70 then
   DoubleToY2:=Year + 2000
  else
   DoubleToY2:=Year + 1900;
 end;

{ MSGDateTimeToDateTime & MessageDateTimeToMSGDateTime was written
  by Andrey Novikoff, 345:817/10. thanx. :) }

{ MSGDateTimeToDateTime }

procedure MSGDateTimeToDateTime(const A: Longint; var DT: TDateTime);
 var
  AX: System.Word;
begin
  AX:=A SHR 16;
  AX:=Lo(AX);
  AX:=AX AND $1F;
  AX:=AX SHL 1;

  DT.Sec:=AX;

  AX:=A SHR 16;
  AX:=AX SHR 5;
  AX:=AX AND $3F;

  DT.Min:=AX;

  AX:=A SHR 16;
  AX:=Hi(AX);
  AX:=AX SHR 3;
  AX:=AX AND $1F;

  DT.Hour:=AX;

  AX:=A;
  AX:=Lo(AX);
  AX:=AX AND $1F;

  DT.Day:=AX;

  AX:=A;
  AX:=AX SHR 5;
  AX:=AX AND $0F;

  DT.Month:=AX;

  AX:=A;
  AX:=Hi(AX);
  AX:=AX SHR 1;
  AX:=AX AND $7F;

  INC(AX, $7BC);

  DT.Year:=AX;
 end;

{ DateTimeToMSGDateTime }

procedure DateTimeToMSGDateTime(const DT: TDateTime; var L: Longint);
 var
  AX, BX, DX: System.Word;
  AL: Byte;
 begin
  DX:=DT.Sec;
  DX:=DX SHR 1;
  DX:=DX AND $1F;
  BX:=DT.Min;
  BX:=BX AND $3F;
  BX:=BX SHL 5;

  INC(DX, BX);

  BX:=DT.Hour;
  BX:=BX AND $1F;
  BX:=BX SHL 11;

  INC(DX, BX);

  L:=DX;
  AL:=DT.Day;
  AL:=AL AND $1F;
  BX:=DT.Month;
  BX:=BX SHL 5;
  AX:=AL;

  INC(AX, BX);

  BX:=DT.Year;

  DEC(BX, $7BC);

  BX:=BX AND $7F;
  BX:=BX SHL 9;

  INC(AX, BX);

  L:=L SHL 16;

  INC(L, AX);
 end;

{ DateTimeCompare }

function DateTimeCompare(const First, Second: TDateTime): Integer;
 begin
  if First.Year < Second.Year then DateTimeCompare:=-1 else
  if First.Year > Second.Year then DateTimeCompare:=1 else
   if First.Month < Second.Month then DateTimeCompare:=-1 else
   if First.Month > Second.Month then DateTimeCompare:=1 else
    if First.Day < Second.Day then DateTimeCompare:=-1 else
    if First.Day > Second.Day then DateTimeCompare:=1 else
     if First.Hour < Second.Hour then DateTimeCompare:=-1 else
     if First.Hour > Second.Hour then DateTimeCompare:=1 else
      if First.Min < Second.Min then DateTimeCompare:=-1 else
      if First.Min > Second.Min then DateTimeCompare:=1 else
       if First.Sec < Second.Sec then DateTimeCompare:=-1 else
       if First.Sec > Second.Sec then DateTimeCompare:=1 else
        DateTimeCompare:=0;
 end;

{ JulianToStr }

function JulianToStr(const JulianDN: Longint): String;
 var
  Year, Month, Day: Word;
 begin
  JulianToGregorian(JulianDN, Year, Month, Day);

  JulianToStr:=lz(Day) + ' ' + MonthNumberToMonthString(Month) + ' ' + Long2Str(Year);
 end;

{ GetAttributesShortNames }

function GetAttributesShortNames(const Attributes: Longint): String;
 var
  S: String;
  K: Longint;
 begin
  S:='';

  for K:=Low(AttributeNames) to High(AttributeNames) do
   if Attributes and AttributeNames[K].Attribute <> 0 then
    S:=S + ' ' + StrPas(AttributeNames[K].ShortName);

  TrimEx(S);

  GetAttributesShortNames:=S;
 end;

{ WrapLine }

function WrapLine(var Line: PChar; var S: String; const Margin: Longint): Boolean;
 var
  Over: Boolean;
 procedure Add;
  begin
   S:=Concat(S, StrPas(Line), ' ');

   Over:=Length(S) > Margin;
  end;
 var
  NewLine: PChar;
  K: Longint;
  C: Char;
 begin
  S:='';

  Over:=False;

  while not Over do
   begin
    NewLine:=StrScan(Line, ' ');

    if NewLine = Nil then
     begin
      NewLine:=StrEnd(Line);

      if (S <> '') and (Length(S) + (NewLine - Line) > Margin) then
       Break;

      Add;

      Line:=NewLine;

      WrapLine:=False;

      Exit;
     end;

    if (S <> '') and (Length(S) + (NewLine - Line) > Margin) then
     Break;

    NewLine[0]:=#0;

    Add;

    Line:=NewLine + 1;
   end;

  WrapLine:=True;
 end;

end.
