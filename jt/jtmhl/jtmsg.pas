unit jtMSG;

interface
uses
     Objects,
     Strings,

     jtMHLcmn,

     Storage,

     PlugAPI,
     PlugSIDE,

     RStream,

     Wizard;

const
 SkipDepth       = 6;

 BufferSize      = 256;

type
 PStreamParser = ^TStreamParser;

 PMessage = ^TMessage;
 TMessage = object(TObject)
  FromName: PString;
  ToName: PString;
  Subject: PString;
  Area: PString;
  Attributes: Longint;
  Text: PRamStream;
  Written, Arrived: TDateTime;

  Global: Longint;                      { used internally by mhl }

  Storage: PStorage;

  constructor Init;
  constructor Clone(const Amsg: PMessage; const Flags: Longint);
  destructor Done; virtual;
 public
  function CreateParser(const Netmail: Boolean): PStreamParser;
  procedure DestroyParser(const StreamParser: PStreamParser);
  function Size: Longint;
  procedure Add(const S: String);
  procedure AddRaw(const S: String);
  procedure AddHeader(const S: String);
  procedure AddAfterKludges(const S: String);
 end;

 TStreamParser = object(TObject)
  Stream: PStream;
  Destroy, Netmail: Boolean;

  constructor Init(const AStream: PStream; const ANetmail: Boolean);
  constructor InitEx(const AStream: PStream; const ADestroy, ANetmail: Boolean);
  destructor Done; virtual;
  procedure GetStringPChar(Line: PChar; MaxSize: Word);
  function GetStringPCharEx: PChar;
  procedure GetString(var Line: String);
  procedure PutStringPChar(Line: PChar);
  procedure PutString(Line: String);
  function GetPChar: PChar;
  function GetTextPos: Longint;
  function GetTextSize: Longint;
  procedure SetTextPos(const NewPos: Longint);
  function EndOfMessage: Boolean;
  procedure TruncateText;
  procedure GetFromAddress(var Address: TAddress);
  procedure GetToAddress(var Address: TAddress);
  procedure GetFromAndToAddress(var FromAddress, ToAddress: TAddress);
  procedure SetFromAddress(var Address: TAddress; const FreshMSGID: Boolean);
  procedure SetToAddress(var Address: TAddress);
  procedure SetFromAndToAddress(var FromAddress, ToAddress: TAddress; const FreshMSGID: Boolean);
  procedure CheckFromAddress(const S: String; var Address: TAddress; var Temp: String);
  procedure CheckToAddress(const S: String; var Address: TAddress);
  procedure CheckFromAddressFinal(var Address: TAddress; var Temp: String);
  function GetKludgePChar(const Name, Destination: PChar; const MaxLen: Word): Boolean;
  function GetKludge(const Name: String; var Destination: String): Boolean;
  procedure SetKludgePChar(const Name, Value: PChar);
  procedure SetKludge(const Name, Value: String);
  procedure DeleteKludgePChar(const Name: PChar);
  procedure DeleteKludge(const Name: String);
  procedure AddKludgePChar(const Value: PChar);
  procedure AddKludge(const Value: String);
  function AfterLastKludge: Longint;
  procedure ReadText(var Buffer; const Size: Longint);
  procedure WriteText(var Buffer; const Size: Longint);
 private
  KludgeStart, KludgeEnd: Longint;
 end;

implementation
uses
     oml;

{ TMessage }

constructor TMessage.Init;
 begin
  inherited Init;

  Text:=New(PRamStream, Init);

  Storage:=New(PStorage, Init($0, $10));

  GetCurrentDateTime(Written);

  Arrived:=Written;

  Global:=-1;
 end;

constructor TMessage.Clone(const Amsg: PMessage; const Flags: Longint);
 begin
  inherited Init;

  Text:=New(PRamStream, Init);

  if Flags and mcfCloneFromToEtc <> 0 then
   begin
    FromName:=NewStr(GetPString(Amsg^.FromName));
    ToName:=NewStr(GetPString(Amsg^.ToName));
    Subject:=NewStr(GetPString(Amsg^.Subject));

    Attributes:=Amsg^.Attributes;

    Written:=Amsg^.Written;
    Arrived:=Amsg^.Arrived;

    Global:=Amsg^.Global;
   end;

  if Flags and mcfCloneArea <> 0 then
   Area:=NewStr(GetPString(Amsg^.Area));

  if Flags and mcfCloneText <> 0 then
   begin
    Amsg^.Text^.Seek(0);

    Text^.CopyFrom(Amsg^.Text^, Amsg^.Text^.GetSize);
   end;

  if Flags and mcfCloneStorage <> 0 then
   Storage:=New(PStorage, Clone(Amsg^.Storage))
  else
   Storage:=New(PStorage, Init($0, $10));
 end;

destructor TMessage.Done;
 begin
  Dispose(Storage, Done);

  DisposeStr(FromName);
  DisposeStr(ToName);
  DisposeStr(Subject);
  DisposeStr(Area);

  Dispose(Text, Done);

  inherited Done;
 end;

{ public methods }

function TMessage.CreateParser(const Netmail: Boolean): PStreamParser;
 begin
  CreateParser:=New(PStreamParser, Init(Text, Netmail));
 end;

procedure TMessage.DestroyParser(const StreamParser: PStreamParser);
 begin
  Dispose(StreamParser, Done);
 end;

procedure TMessage.Add(const S: String);
 const
  CR: Char = #13;
 begin
  Text^.Seek(Text^.GetSize);

  Text^.Write(PChar(@S[1])^, Length(S));
  Text^.Write(CR, SizeOf(CR));
 end;

procedure TMessage.AddRaw(const S: String);
 begin
  Text^.Seek(Text^.GetSize);

  Text^.Write(PChar(@S[1])^, Length(S));
 end;

function TMessage.Size: Longint;
 function StringSize(const S: PString): Longint;
  begin
   if S = nil then
    StringSize:=1
   else
    StringSize:=Length(S^) + 1;
  end;
 begin
  Size:=Longint(Storage^.GetData('Packet.FixedSize')) +
        Text^.GetSize +
        StringSize(FromName) +
        StringSize(ToName) +
        StringSize(Subject) +
        StringSize(Area) +
        Longint(Storage^.GetData('Seenby.Size')) +
        Longint(Storage^.GetData('Path.Size'));
 end;

procedure TMessage.AddHeader(const S: String);
 const
  CR: Char = #13;
 var
  TempStream: PRamStream;
 begin
  TempStream:=New(PRamStream, Init);

  TempStream^.Write(PChar(@S[1])^, Length(S));
  TempStream^.Write(CR, SizeOf(CR));

  Text^.Seek(0);

  TempStream^.CopyFrom(Text^, Text^.GetSize);

  Dispose(Text, Done);

  Text:=TempStream;
 end;

procedure TMessage.AddAfterKludges(const S: String);
 var
  p: PStreamParser;
 begin
  p:=CreateParser(False);

  p^.AddKludge(S);

  DestroyParser(p);
 end;

{ TStreamParser }

constructor TStreamParser.Init(const AStream: PStream; const ANetmail: Boolean);
 begin
  inherited Init;

  Stream:=AStream;

  Netmail:=ANetmail;
 end;

constructor TStreamParser.InitEx(const AStream: PStream; const ADestroy, ANetmail: Boolean);
 begin
  Init(AStream, ANetmail);

  Destroy:=ADestroy;
 end;

destructor TStreamParser.Done;
 begin
  if Destroy then
   Dispose(Stream, Done);

  inherited Done;
 end;

procedure TStreamParser.GetStringPChar(Line: PChar; MaxSize: Word);
 var
  Buffer, Finish: PChar;
  Pos, Size, StreamSize, Skip: Longint;
 procedure Flush;
  begin
   Size:=StrLen(Buffer);

   if Size > MaxSize then
    begin
     Buffer[MaxSize]:=#0;

     Size:=MaxSize;
    end;

   if Size > 0 then
    begin
     StrCat(Line, Buffer);

     Dec(MaxSize, Size);
    end;
  end;
 begin
  StreamSize:=Stream^.GetSize;

  GetMem(Buffer, BufferSize + 1);

  Line[0]:=#0;

  Dec(MaxSize);

  repeat
   Pos:=Stream^.GetPos;

   Size:=BufferSize;

   if Pos + Size > StreamSize then
    Size:=StreamSize - Pos;

   if Size <= 0 then
    Break;

   Stream^.Read(Buffer[0], Size);

   Buffer[Size]:=#0;

   Finish:=StrScan(Buffer, #13);

   if Finish <> nil then
    begin
     Finish[0]:=#0;

     Flush;

     if Finish[1] = #10 then
      Stream^.Seek(Pos + (Finish - Buffer) + 2)
     else
      Stream^.Seek(Pos + (Finish - Buffer) + 1);
    end
   else
    Flush;
  until Finish <> nil;

  if Line[0] = #10 then
   begin
    Skip:=0;

    while Line[Skip] = #10 do
     Inc(Skip);

    Move(Line[Skip], Line[0], StrLen(Line) - Skip);
   end;

  FreeMem(Buffer, BufferSize + 1);
 end;

function TStreamParser.GetStringPCharEx: PChar;
 var
  OldBuffer, Buffer, Finish, Line: PChar;
  Pos, Size, StreamSize, Anchor, AnchorSize, TargetPos: Longint;
 begin
  StreamSize:=Stream^.GetSize;

  Anchor:=Stream^.GetPos;
  AnchorSize:=0;

  GetMem(Buffer, BufferSize + 1);

  repeat
   Pos:=Stream^.GetPos;

   Size:=BufferSize;

   if Pos + Size > StreamSize then
    Size:=StreamSize - Pos;

   if Size <= 0 then
    begin
     TargetPos:=StreamSize;

     Break;
    end;

   Stream^.Read(Buffer[0], Size);

   Buffer[Size]:=#0;

   Finish:=StrScan(Buffer, #13);

   if Finish <> nil then
    begin
     Finish[0]:=#0;

     Inc(AnchorSize, Finish - Buffer);

     if Finish[1] = #10 then
      TargetPos:=Pos + (Finish - Buffer) + 2
     else
      TargetPos:=Pos + (Finish - Buffer) + 1;
    end
   else
    Inc(AnchorSize, Size);
  until Finish <> nil;

  OldBuffer:=Buffer;

  while (Buffer[0] = #10) and (Buffer[0] <> #0) do
   begin
    Inc(Buffer);
    Inc(Anchor);
    Dec(AnchorSize);
   end;

  FreeMem(OldBuffer, BufferSize + 1);

  if AnchorSize <= 0 then
   begin
    GetMem(Line, 1);

    Line[0]:=#0;
   end
  else
   begin
    {$IFDEF DPMI}
    if AnchorSize > 65520 then
     AnchorSize:=65520;
    {$ENDIF}

    GetMem(Line, AnchorSize + 1);

    Stream^.Seek(Anchor);

    Stream^.Read(Line[0], AnchorSize);

    Line[AnchorSize]:=#0;
   end;

  Stream^.Seek(TargetPos);

  GetStringPCharEx:=Line;
 end;

procedure TStreamParser.GetString(var Line: String);
 var
  Buffer, Finish: PChar;
  Pos, Size, StreamSize, Skip: Longint;
 begin
  StreamSize:=Stream^.GetSize;

  GetMem(Buffer, BufferSize + 1);

  Line:='';

  repeat
   Pos:=Stream^.GetPos;

   Size:=BufferSize;

   if Pos + Size > StreamSize then
    Size:=StreamSize - Pos;

   if Size <= 0 then
    Break;

   Stream^.Read(Buffer[0], Size);

   Buffer[Size]:=#0;

   Finish:=StrScan(Buffer, #13);

   if Finish <> nil then
    begin
     Finish[0]:=#0;

     Line:=Line + StrPas(Buffer);

     if Finish[1] = #10 then
      Stream^.Seek(Pos + (Finish - Buffer) + 2)
     else
      Stream^.Seek(Pos + (Finish - Buffer) + 1);
    end
   else
    begin
     Finish:=StrScan(Buffer, #10);

     if Finish <> nil then
      begin
       Finish[0]:=#0;

       Line:=Line + StrPas(Buffer);

       Stream^.Seek(Pos + (Finish - Buffer) + 1);
      end
     else
      Line:=Line + StrPas(Buffer);
    end;
  until Finish <> nil;

  if (Length(Line) > 0) and (Line[1] = #10) then
   begin
    Skip:=1;

    while (Line[Skip] = #10) and (Skip <= Length(Line)) do
     Inc(Skip);

    Line:=Copy(Line, Skip, Length(Line) - Skip + 1);
   end;

  FreeMem(Buffer, BufferSize + 1);
 end;

procedure TStreamParser.PutStringPChar(Line: PChar);
 const
  CR: System.Byte = 13;
 begin
  Stream^.Write(Line[0], StrLen(Line));
  Stream^.Write(CR, SizeOf(CR));
 end;

procedure TStreamParser.PutString(Line: String);
 const
  CR: System.Byte = 13;
 begin
  Stream^.Write(Line[1], Length(Line));
  Stream^.Write(CR, SizeOf(CR));
 end;

function TStreamParser.GetPChar: PChar;
 var
  StreamSize, Anchor, AnchorSize, Pos, Size, TargetPos: Longint;
  Buffer, Finish: PChar;
 begin
  StreamSize:=Stream^.GetSize;

  Anchor:=Stream^.GetPos;
  AnchorSize:=0;

  GetMem(Buffer, BufferSize + 1);

  repeat
   Pos:=Stream^.GetPos;

   Size:=BufferSize;

   if Pos + Size > StreamSize then
    Size:=StreamSize - Pos;

   if Size <= 0 then
    begin
     TargetPos:=StreamSize;

     Break;
    end;

   Stream^.Read(Buffer[0], Size);

   Buffer[Size]:=#0;

   Finish:=StrEnd(Buffer);

   if @Finish[0] <> @Buffer[Size] then
    begin
     Inc(AnchorSize, Finish - Buffer);

     TargetPos:=Pos + (Finish - Buffer) + 1;

     Break;
    end
   else
    Inc(AnchorSize, Size);
  until False;

  FreeMem(Buffer, BufferSize + 1);

  if AnchorSize = 0 then
   begin
    GetMem(Buffer, 1);

    Buffer[0]:=#0;
   end
  else
   begin
    {$IFDEF DPMI}
    if AnchorSize > 65520 then
     AnchorSize:=65520;
    {$ENDIF}

    GetMem(Buffer, AnchorSize + 1);

    Stream^.Seek(Anchor);

    Stream^.Read(Buffer[0], AnchorSize);

    Buffer[AnchorSize]:=#0;
   end;

  Stream^.Seek(TargetPos);

  GetPChar:=Buffer;
 end;

function TStreamParser.GetTextPos: Longint;
 begin
  GetTextPos:=Stream^.GetPos;
 end;

function TStreamParser.GetTextSize: Longint;
 begin
  GetTextSize:=Stream^.GetSize;
 end;

procedure TStreamParser.SetTextPos(const NewPos: Longint);
 begin
  Stream^.Seek(NewPos);
 end;

function TStreamParser.EndOfMessage: Boolean;
 begin
  EndOfMessage:=Stream^.GetPos >= Stream^.GetSize;
 end;

procedure TStreamParser.TruncateText;
 begin
  Stream^.Truncate;
 end;

procedure TStreamParser.GetFromAddress(var Address: TAddress);
 var
  Skipped: Integer;
  First: Boolean;
  S, Temp: String;
 begin
  ClearAddress(Address);

  Stream^.Seek(0);

  Skipped:=0;

  First:=True;

  Temp:='';

  while not EndOfMessage do
   begin
    GetString(S);

    if ((Length(S) = 0) or (S[1] <> #1)) and not First then
     begin
      Inc(Skipped);

      if Skipped > SkipDepth then
       Break;

      Continue;
     end;

    First:=False;

    CheckFromAddress(S, Address, Temp);
   end;

  CheckFromAddressFinal(Address, Temp);
 end;

procedure TStreamParser.GetToAddress(var Address: TAddress);
 var
  Skipped: Integer;
  First: Boolean;
  S: String;
 begin
  ClearAddress(Address);

  Stream^.Seek(0);

  Skipped:=0;

  First:=True;

  while not EndOfMessage do
   begin
    GetString(S);

    if ((Length(S) = 0) or (S[1] <> #1)) and not First then
     begin
      Inc(Skipped);

      if Skipped > SkipDepth then
       Break;

      Continue;
     end;

    First:=False;

    CheckToAddress(S, Address);
   end;
 end;

procedure TStreamParser.GetFromAndToAddress(var FromAddress, ToAddress: TAddress);
 var
  Skipped: Integer;
  First: Boolean;
  S, Temp: String;
 begin
  ClearAddress(FromAddress);
  ClearAddress(ToAddress);

  Stream^.Seek(0);

  Skipped:=0;

  First:=True;

  Temp:='';

  while not EndOfMessage do
   begin
    GetString(S);

    if ((Length(S) = 0) or (S[1] <> #1)) and not First then
     begin
      Inc(Skipped);

      if Skipped > SkipDepth then
       Break;

      Continue;
     end;

    First:=False;

    CheckFromAddress(S, FromAddress, Temp);
    CheckToAddress(S, ToAddress);
   end;

  CheckFromAddressFinal(FromAddress, Temp);
 end;

procedure TStreamParser.SetFromAddress(var Address: TAddress; const FreshMSGID: Boolean);
 var
  ToAddress: TAddress;
  S: String;
 begin
  if (not FreshMSGID) and GetKludge('MSGID:', S) then
   SetKludge('MSGID:', 'MSGID: ' + AddressToStrEx(Address) + ' ' + ExtractWord(3, S, [' ']))
  else
   SetKludge('MSGID:', 'MSGID: ' + AddressToStrEx(Address) + ' ' + GenerateMSGID);

  if Netmail then
   begin
    GetToAddress(ToAddress);

    SetKludge('INTL', 'INTL ' + AddressToStrPointless(ToAddress) + ' ' + AddressToStrPointless(Address));

    if Address.Point = 0 then
     DeleteKludge('FMPT')
    else
     SetKludge('FMPT', 'FMPT ' + Long2Str(Address.Point));
   end;
 end;

procedure TStreamParser.SetToAddress(var Address: TAddress);
 var
  FromAddress: TAddress;
 begin
  if Netmail then
   begin
    GetFromAddress(FromAddress);

    SetKludge('INTL', 'INTL ' + AddressToStrPointless(Address) + ' ' + AddressToStrPointless(FromAddress));

    if Address.Point = 0 then
     DeleteKludge('TOPT')
    else
     SetKludge('TOPT', 'TOPT ' + Long2Str(Address.Point));
   end;
 end;

procedure TStreamParser.SetFromAndToAddress(var FromAddress, ToAddress: TAddress; const FreshMSGID: Boolean);
 begin
  SetFromAddress(FromAddress, FreshMSGID);
  SetToAddress(ToAddress);
 end;

procedure TStreamParser.CheckFromAddress(const S: String; var Address: TAddress; var Temp: String);
 var
  Point: System.Integer;
 begin
  if Copy(S, 1, 7) = 'MSGID:' then Temp:=ExtractWord(2, S, [' ']) else
  if Copy(S, 1, 5) = 'INTL'   then
   begin
    Point:=Address.Point;

    StrToAddress(ExtractWord(3, S, [' ']), Address);

    Address.Point:=Point;
   end else
  if Copy(S, 1, 5) = 'FMPT'   then Str2Integer(ExtractWord(2, S, [' ']), Address.Point);
 end;

procedure TStreamParser.CheckToAddress(const S: String; var Address: TAddress);
 var
  Point: System.Integer;
 begin
  if Copy(S, 1, 5) = 'INTL' then
   begin
    Point:=Address.Point;

    StrToAddress(ExtractWord(2, S, [' ']), Address);

    Address.Point:=Point;
   end else
  if Copy(S, 1, 5) = 'TOPT' then Str2Integer(ExtractWord(2, S, [' ']), Address.Point);
 end;

procedure TStreamParser.CheckFromAddressFinal(var Address: TAddress; var Temp: String);
 var
  TempAddress: TAddress;
 begin
  if (Temp <> '') and ((Address.Zone = 0) or (Address.Net = 0)) then
   begin
    TempAddress:=Address;

    if StrToAddress(Temp, TempAddress) then
     Address:=TempAddress;
   end;
 end;

function TStreamParser.GetKludgePChar(const Name, Destination: PChar; const MaxLen: Word): Boolean;
 var
  NameL, Skipped: Integer;
 begin
  NameL:=StrLen(Name);

  Stream^.Seek(0);

  Skipped:=0;

  while not EndOfMessage do
   begin
    KludgeStart:=Stream^.GetPos;

    GetStringPChar(Destination, MaxLen);

    if Destination[0] <> #1 then
     begin
      Inc(Skipped);

      if Skipped > SkipDepth then
       Break;
     end;

    if StrLComp(Name, Destination, NameL) = 0 then
     begin
      KludgeEnd:=Stream^.GetPos;

      GetKludgePChar:=True;

      Exit;
     end;
   end;

  GetKludgePChar:=False;
 end;

function TStreamParser.GetKludge(const Name: String; var Destination: String): Boolean;
 var
  Skipped: Integer;
 begin
  Stream^.Seek(0);

  Skipped:=0;

  while not EndOfMessage do
   begin
    KludgeStart:=Stream^.GetPos;

    GetString(Destination);

    if (Destination <> '') and (Destination[1] <> #1) then
     begin
      Inc(Skipped);

      if Skipped > SkipDepth then
       Break;
     end;

    if Name = Copy(Destination, 1, Length(Name)) then
     begin
      KludgeEnd:=Stream^.GetPos;

      GetKludge:=True;

      Exit;
     end;
   end;

  GetKludge:=False;
 end;

procedure TStreamParser.SetKludgePChar(const Name, Value: PChar);
 var
  TempStream: PStream;
  Temp: PChar;
 begin
  GetMem(Temp, MaxLineSize);

  if GetKludgePChar(Name, Temp, MaxLineSize) then
   begin
    TempStream:=New(PRamStream, Init);

    Stream^.Seek(KludgeEnd);

    TempStream^.CopyFrom(Stream^, Stream^.GetSize - KludgeEnd);

    Stream^.Seek(KludgeStart);

    PutStringPChar(Value);

    TempStream^.Seek(0);

    Stream^.CopyFrom(TempStream^, TempStream^.GetSize);

    Stream^.Truncate;

    Dispose(TempStream, Done);
   end
  else
   AddKludgePChar(Value);

  FreeMem(Temp, MaxLineSize);
 end;

procedure TStreamParser.SetKludge(const Name, Value: String);
 var
  TempStream: PStream;
  Temp: String;
 begin
  if GetKludge(Name, Temp) then
   begin
    TempStream:=New(PRamStream, Init);

    Stream^.Seek(KludgeEnd);

    TempStream^.CopyFrom(Stream^, Stream^.GetSize - KludgeEnd);

    Stream^.Seek(KludgeStart);

    PutString(Value);

    TempStream^.Seek(0);

    Stream^.CopyFrom(TempStream^, TempStream^.GetSize);

    Stream^.Truncate;

    Dispose(TempStream, Done);
   end
  else
   AddKludge(Value);
 end;

procedure TStreamParser.DeleteKludgePChar(const Name: PChar);
 var
  TempStream: PRamStream;
  Temp: PChar;
 begin
  GetMem(Temp, MaxLineSize);

  if GetKludgePChar(Name, Temp, MaxLineSize) then
   begin
    TempStream:=New(PRamStream, Init);

    Stream^.Seek(KludgeEnd);

    TempStream^.CopyFrom(Stream^, Stream^.GetSize - KludgeEnd);

    Stream^.Seek(KludgeStart);

    TempStream^.Seek(0);

    Stream^.CopyFrom(TempStream^, TempStream^.GetSize);

    Stream^.Truncate;

    Dispose(TempStream, Done);
   end;

  FreeMem(Temp, MaxLineSize);
 end;

procedure TStreamParser.DeleteKludge(const Name: String);
 var
  TempStream: PRamStream;
  Temp: String;
 begin
  if GetKludge(Name, Temp) then
   begin
    TempStream:=New(PRamStream, Init);

    Stream^.Seek(KludgeEnd);

    TempStream^.CopyFrom(Stream^, Stream^.GetSize - KludgeEnd);

    Stream^.Seek(KludgeStart);

    TempStream^.Seek(0);

    Stream^.CopyFrom(TempStream^, TempStream^.GetSize);

    Stream^.Truncate;

    Dispose(TempStream, Done);
   end;
 end;

procedure TStreamParser.AddKludgePChar(const Value: PChar);
 var
  TempStream: PRamStream;
  Pos: Longint;
 begin
  Pos:=AfterLastKludge;

  if Pos = Stream^.GetSize then
   begin
    Stream^.Seek(Pos);

    PutStringPChar(Value);
   end
  else
   begin
    TempStream:=New(PRamStream, Init);

    Stream^.Seek(Pos);

    TempStream^.CopyFrom(Stream^, Stream^.GetSize - Pos);

    Stream^.Seek(Pos);

    PutStringPChar(Value);

    TempStream^.Seek(0);

    Stream^.CopyFrom(TempStream^, TempStream^.GetSize);

    Stream^.Truncate;

    Dispose(TempStream, Done);
   end;
 end;

procedure TStreamParser.AddKludge(const Value: String);
 var
  TempStream: PRamStream;
  Pos: Longint;
 begin
  Pos:=AfterLastKludge;

  if Pos = Stream^.GetSize then
   begin
    Stream^.Seek(Pos);

    PutString(Value);
   end
  else
   begin
    TempStream:=New(PRamStream, Init);

    Stream^.Seek(Pos);

    TempStream^.CopyFrom(Stream^, Stream^.GetSize - Pos);

    Stream^.Seek(Pos);

    PutString(Value);

    TempStream^.Seek(0);

    Stream^.CopyFrom(TempStream^, TempStream^.GetSize);

    Stream^.Truncate;

    Dispose(TempStream, Done);
   end;
 end;

function TStreamParser.AfterLastKludge: Longint;
 var
  Line: PChar;
  Mode: (mKludge, mText);
  Pos, Lines: Longint;
 begin
  GetMem(Line, MaxLineSize);

  Mode:=mText;

  AfterLastKludge:=Stream^.GetSize;

  Stream^.Seek(0);

  Lines:=0;

  while not EndOfMessage do
   begin
    Pos:=Stream^.GetPos;

    GetStringPChar(Line, MaxLineSize);

    if Line[0] = #1 then Mode:=mKludge else
    if Mode = mKludge then
     begin
      AfterLastKludge:=Pos;

      Break;
     end
    else
     begin
      Inc(Lines);

      if Lines > 1 then
       Break;
     end;
   end;

  if Mode <> mKludge then
   AfterLastKludge:=0;

  FreeMem(Line, MaxLineSize);
 end;

procedure TStreamParser.ReadText(var Buffer; const Size: Longint);
 begin
  Stream^.Read(Buffer, Size);
 end;

procedure TStreamParser.WriteText(var Buffer; const Size: Longint);
 begin
  Stream^.Write(Buffer, Size);
 end;

end.
