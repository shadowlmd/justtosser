unit PacketV2;

{ packet V2 interface for JT

  (q) by sk // [rAN], 1999-2000.
}

interface
uses
     Objects,
     Strings,

     Wizard,

     skCommon,

     Packet;

type
 PMessageV2Header = ^TMessageV2Header;
 TMessageV2Header = packed record
  OrigNode     : System.Word;
  DestNode     : System.Word;
  OrigNet      : System.Word;
  DestNet      : System.Word;
  Attribute    : System.Word;
  Cost         : System.Word;
 end;

 PPacketV2Header = ^TPacketV2Header;
 TPacketV2Header = packed record
  OrigNode     : System.Word;
  DestNode     : System.Word;
  Year         : System.Word;
  Month        : System.Word;
  Day          : System.Word;
  Hour         : System.Word;
  Minute       : System.Word;
  Second       : System.Word;
  Rate         : System.Word;
  Version      : System.Word;
  OrigNet      : System.Word;
  DestNet      : System.Word;
  PCodeLo      : System.Byte;
  PRevMajor    : System.Byte;
  Password     : array[1..8] of System.Char;
  QMOrigZone   : System.Word;
  QMDestZone   : System.Word;
  AuxNet       : System.Word;
  CWValidate   : System.Word;
  PCodeHi      : System.Byte;
  PRevMinor    : System.Byte;
  CWCapWord    : System.Word;
  OrigZone     : System.Word;
  DestZone     : System.Word;
  OrigPoint    : System.Word;
  DestPoint    : System.Word;
  Flags        : System.Longint;
 end;

 PPacketV2 = ^TPacketV2;
 TPacketV2 = object(TPacket)
  constructor Open(const AStream: PStream; var rc: Longint);
  constructor Create(const AStream: PStream; var rc: Longint; const AFrom, ATo: TAddress; const Password: String;
    const AFlags: Longint);
  constructor Append(const AStream: PStream; var rc: Longint);
  destructor Done; virtual;
  function GetMessage(var rc: Longint): PMessage; virtual;
  procedure PutMessage(const msg: PMessage; var rc: Longint); virtual;

  procedure GetFromAddress(var Address: TAddress); virtual;
  procedure GetToAddress(var Address: TAddress); virtual;
  procedure GetPassword(var Password: String); virtual;
  function GetFlags: Longint; virtual;
 public
  Header: TPacketV2Header;

  procedure GetString(var S: String; var rc: Longint);
  procedure GetStringCR(var S: String; var rc: Longint);
  procedure PutString(const S: PString; var rc: Longint);
  procedure PutStringCR(const S: PString; var rc: Longint);
  procedure SearchZero(var B: Longint; var rc: Longint);
 end;

implementation

{ TPacketV2 }

constructor TPacketV2.Open(const AStream: PStream; var rc: Longint);
 var
  id: System.Word;
 begin
  inherited Open(AStream, rc);

  Stream^.Seek(0);

  Stream^.Read(Header, SizeOf(Header));

  if Stream^.Status <> stOk then
   begin
    rc:=spStreamError;

    Fail;
   end;

  if Header.Version <> $02 then
   begin
    rc:=spInvalidFormat;

    Fail;
   end;

  Inc(Header.Month);
 end;

constructor TPacketV2.Create(const AStream: PStream; var rc: Longint; const AFrom, ATo: TAddress; const Password: String;
  const AFlags: Longint);
 var
  DateTime: TMessageBaseDateTime;
  Pwd: String[8];
 begin
  inherited Create(AStream, rc);

  GetCurrentMessageBaseDateTime(DateTime);

  Pwd:=Copy(Password, 1, 8);

  while Length(Pwd) < 8 do
   Pwd:=Concat(Pwd, #0);

  with Header do
   begin
    OrigNode:=AFrom.Node;
    DestNode:=ATo.Node;

    Day:=DateTime.Day;
    Month:=Pred(DateTime.Month);
    Year:=DateTime.Year;
    Hour:=DateTime.Hour;
    Minute:=DateTime.Min;
    Second:=DateTime.Sec;

    Rate:=0;
    Version:=2;

    OrigNet:=AFrom.Net;
    DestNet:=ATo.Net;

    PCodeLo:=0;
    PRevMajor:=0;

    Move(Pwd[1], Password, 8);

    QMOrigZone:=AFrom.Zone;
    QMDestZone:=ATo.Zone;

    AuxNet:=0;
    CWValidate:=$100;
    PCodeHi:=0;
    PRevMinor:=0;
    CWCapWord:=1;

    OrigZone:=AFrom.Zone;
    DestZone:=ATo.Zone;
    OrigPoint:=AFrom.Point;
    DestPoint:=ATo.Point;

    Flags:=AFlags;
   end;

  Stream^.Seek(0);

  Stream^.Truncate;

  Stream^.Write(Header, SizeOf(Header));

  if Stream^.Status <> stOk then
   begin
    rc:=spStreamError;

    Fail;
   end;
 end;

constructor TPacketV2.Append(const AStream: PStream; var rc: Longint);
 var
  id: System.Word;
 begin
  inherited Append(AStream, rc);

  if rc = spOk then
   begin
    Stream^.Seek(Stream^.GetSize - 2);

    Stream^.Read(id, SizeOf(id));

    if id <> $00 then
     Stream^.Seek(Stream^.GetSize)
    else
     Stream^.Seek(Stream^.GetSize - 2);
   end;
 end;

destructor TPacketV2.Done;
 var
  id: System.Word;
 begin
  if (Mode = pmCreate) or (Mode = pmAppend) then
   begin
    id:=$00;

    Stream^.Write(id, SizeOf(id));
   end;

  inherited Done;
 end;

function TPacketV2.GetMessage(var rc: Longint): PMessage;
 var
  MessageHeader: TMessageV2Header;
  A, B: Longint;
  msg: PMessage;
  id: System.Word;
  S: String;
 begin
  rc:=spOk;

  Stream^.Read(id, SizeOf(id));

  if id = $00 then
   begin
    GetMessage:=nil;

    Exit;
   end;

  if id <> $02 then
   begin
    GetMessage:=nil;

    rc:=spUnknownID;

    Exit;
   end;

  GetMessage:=nil;

  msg:=New(PMessage, Init);

  Stream^.Read(MessageHeader, SizeOf(MessageHeader));

  msg^.OrigNode:=MessageHeader.OrigNode;
  msg^.DestNode:=MessageHeader.DestNode;
  msg^.OrigNet:=MessageHeader.OrigNet;
  msg^.DestNet:=MessageHeader.DestNet;
  msg^.Attribute:=MessageHeader.Attribute;
  msg^.Cost:=MessageHeader.Cost;

  GetString(S, rc);

  if Length(S) <> 19 then
   begin
    rc:=spY2kPossible;

    Exit;
   end;

  if rc <> spOk then
   Exit;

  StrToWord(ExtractWord(1, S, [' ']), msg^.MessageDate.Day);

  MonthStringToMonthNumber(ExtractWord(2, S, [' ']), msg^.MessageDate.Month);

  StrToWord(ExtractWord(3, S, [' ']), msg^.MessageDate.Year);

  Delete(S, 1, 11);

  StrToWord(ExtractWord(1, S, [':']), msg^.MessageDate.Hour);
  StrToWord(ExtractWord(2, S, [':']), msg^.MessageDate.Min);
  StrToWord(ExtractWord(3, S, [':', ' ']), msg^.MessageDate.Sec);

  msg^.MessageDate.Year:=DoubleToY2(msg^.MessageDate.Year);

  GetString(S, rc);

  if rc <> spOk then
   Exit;

  msg^.MessageTo:=NewStr(S);

  GetString(S, rc);

  if rc <> spOk then
   Exit;

  msg^.MessageFrom:=NewStr(S);

  GetString(S, rc);

  if rc <> spOk then
   Exit;

  msg^.MessageSubject:=NewStr(S);

  A:=Stream^.GetPos;

  GetStringCR(S, rc);

  if rc <> spOk then
   Exit;

  if Copy(S, 1, 5) = 'AREA:' then
   begin
    msg^.MessageArea:=NewStr(Trim(StUpcase(Copy(S, 6, 255))));

    A:=Stream^.GetPos;
   end
  else
   msg^.MessageArea:=nil;

  SearchZero(B, rc);

  if rc <> spOk then
   Exit;

  if MemAvail < (B - A) * 2 then
   begin
    rc:=spOutOfMemory;

    Exit;
   end;

  Stream^.Seek(A);

  msg^.MessageText^.CopyFrom(Stream^, B - A - 1);

  Stream^.Seek(B);

  GetMessage:=msg;
 end;

procedure TPacketV2.PutMessage(const msg: PMessage; var rc: Longint);
 var
  MessageHeader: TMessageV2Header;
  id: System.Word;
  S: String;
 begin
  rc:=spOk;

  id:=$02;

  Stream^.Write(id, SizeOf(id));

{
  MessageHeader.OrigNode:=msg^.OrigNode;
  MessageHeader.DestNode:=msg^.DestNode;
  MessageHeader.OrigNet:=msg^.OrigNet;
  MessageHeader.DestNet:=msg^.DestNet;
}

  MessageHeader.OrigNode:=Header.OrigNode;
  MessageHeader.DestNode:=Header.DestNode;
  MessageHeader.OrigNet:=Header.OrigNet;
  MessageHeader.DestNet:=Header.DestNet;

  MessageHeader.Attribute:=msg^.Attribute;
  MessageHeader.Cost:=msg^.Cost;

  Stream^.Write(MessageHeader, SizeOf(MessageHeader));

  if Stream^.Status <> stOk then
   begin
    rc:=spStreamError;

    Exit;
   end;

  with msg^.MessageDate do
   S:=lz(Day) + ' ' +
      MonthNumberToMonthString(Month) + ' ' +
      lz(Y2ToDouble(Year)) + '  ' +
      lz(Hour) + ':' +
      lz(Min) + ':' +
      lz(Sec);

  PutString(@S, rc);

  if rc <> spOk then
   Exit;

  PutString(msg^.MessageTo, rc);

  if rc <> spOk then
   Exit;

  PutString(msg^.MessageFrom, rc);

  if rc <> spOk then
   Exit;

  PutString(msg^.MessageSubject, rc);

  if rc <> spOk then
   Exit;

  PutStringCR(msg^.MessageArea, rc);

  msg^.MessageText^.Seek(0);

  Stream^.CopyFrom(msg^.MessageText^, msg^.MessageText^.GetSize);

  id:=$00;

  Stream^.Write(id, 1);

  if Stream^.Status <> stOk then
   rc:=spStreamError;
 end;

{ private methods }

procedure TPacketV2.GetString(var S: String; var rc: Longint);
 var
  Size: Longint;
  Finish: PChar;
 const
  BufferSize = 254;
 begin
  Size:=Stream^.GetSize - Stream^.GetPos;

  if Size > BufferSize then
   Size:=BufferSize;

  Stream^.Read(S[1], Size);

  S[BufferSize + 1]:=#0;

  Finish:=StrEnd(@S[1]);

  if Finish = @S[BufferSize + 1] then
   rc:=spStringError
  else
   begin
    S[0]:=Chr(Finish - @S[1]);

    Stream^.Seek(Stream^.GetPos - Size + (Finish - @S[1]) + 1);
   end;
 end;

procedure TPacketV2.GetStringCR(var S: String; var rc: Longint);
 var
  Size: Longint;
  Finish: PChar;
 const
  BufferSize = 254;
 begin
  Size:=Stream^.GetSize - Stream^.GetPos;

  if Size > BufferSize then
   Size:=BufferSize;

  Stream^.Read(S[1], Size);

  S[BufferSize + 1]:=#13;

  Finish:=StrScan(@S[1], #13);

  if Finish = nil then
   begin
    Stream^.Seek(Stream^.GetPos - Size);

    S:='';
   end
  else
   if Finish = @S[BufferSize + 1] then
    rc:=spStringError
   else
    begin
     S[0]:=Chr(Finish - @S[1]);

     Stream^.Seek(Stream^.GetPos - Size + (Finish - @S[1]) + 1);
    end;
 end;

procedure TPacketV2.PutString(const S: PString; var rc: Longint);
 var
  id: Byte;
 begin
  if S <> nil then
   Stream^.Write(S^[1], Length(S^));

  id:=$00;

  Stream^.Write(id, SizeOf(id));
 end;

procedure TPacketV2.PutStringCR(const S: PString; var rc: Longint);
 var
  id: Byte;
 const
  Area: String[5] = 'AREA:';
 begin
  if S <> nil then
   begin
    Stream^.Write(Area[1], Length(Area));

    Stream^.Write(S^[1], Length(S^));

    id:=$0D;

    Stream^.Write(id, SizeOf(id));
   end;
 end;

procedure TPacketV2.SearchZero(var B: Longint; var rc: Longint);
 var
  Buffer, Finish: PChar;
  Size: Longint;
 const
  BufferSize = $400;
 begin
  GetMem(Buffer, BufferSize + 1);

  repeat
   Size:=Stream^.GetSize - Stream^.GetPos;

   if Size > BufferSize then
    Size:=BufferSize;

   if Size <= 0 then
    begin
     rc:=spBodyError;

     Break;
    end;

   Buffer[Size]:=#0;

   Stream^.Read(Buffer^, Size);

   Finish:=StrEnd(Buffer);

   if Finish <> @Buffer[Size] then
    begin
     B:=Stream^.GetPos - Size + (Finish - Buffer) + 1;

     Break;
    end;
  until False;

  FreeMem(Buffer, BufferSize + 1);
 end;

procedure TPacketV2.GetFromAddress(var Address: TAddress);
 begin
  Address.Zone:=Header.OrigZone;
  Address.Net:=Header.OrigNet;
  Address.Node:=Header.OrigNode;
  Address.Point:=Header.OrigPoint;

  if Address.Zone = 0 then
   Address.Zone:=Header.QMOrigZone;

  if Address.Net = -1 then
   Address.Net:=Header.AuxNet;
 end;

procedure TPacketV2.GetToAddress(var Address: TAddress);
 begin
  Address.Zone:=Header.DestZone;
  Address.Net:=Header.DestNet;
  Address.Node:=Header.DestNode;
  Address.Point:=Header.DestPoint;

  if Address.Zone = 0 then
   Address.Zone:=Header.QMDestZone;
 end;

procedure TPacketV2.GetPassword(var Password: String);
 var
  K: Byte;
 begin
  Move(Header.Password, Password[1], 8);

  Password[0]:=#8;

  K:=Pos(#0, Password);

  if K <> 0 then
   Password[0]:=Chr(K - 1);
 end;

function TPacketV2.GetFlags: Longint;
 begin
  GetFlags:=Header.Flags;
 end;

end.
