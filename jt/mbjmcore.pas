unit mbjmCore;

interface
uses
     mbAPI,
     mbPLUG,

     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     LinkAPI,

     Objects,
     Strings,

     Thunks,

     jtMHLcmn,
     jtMHLstm,

     RStream,

     mbjmCmn,

     Wizard;

const
 JamMapBufferCount = 4096;

type
 PLongint = ^Longint;

 PJamMessageBase = ^TJamMessageBase;

 PJamMapBuffer = ^TJamMapBuffer;
 TJamMapBuffer = array[1..JamMapBufferCount] of TJamMessageIndex;

 PJamMap = ^TJamMap;
 TJamMap = object(TCollection)
  constructor Init(const ABase: PJamMessageBase);
  procedure FreeItem(Item: Pointer); virtual;
  destructor Done; virtual;
 public
  Base: PJamMessageBase;

  procedure Reload;
  function NextNo: Longint;
 end;

 TJamMessageBase = object(TMessageBase)
  constructor Init(const APath: String; const Create: Boolean; const ABaseType: TBaseType; var rc: String);
  destructor Done; virtual;
 public
  Path: PString;
  HeaderStream, DataStream, IndexStream: PDosStreamEx;
  BaseHeader: TJamBaseHeader;
  Map: PJamMap;

  function Add(const Message: Pointer; var rc: String; const Flags: Longint): Boolean; virtual;
  function Count: Longint; virtual;
  function Load(const No: Longint; var Message: Pointer; var rc: String; const Flags: Longint): Boolean; virtual;
  function Store(const No: Longint; const Message: Pointer; var rc: String; const Flags: Longint): Boolean; virtual;
  function Kill(const No: Longint; var rc: String): Boolean; virtual;
  function NoToGlobal(const No: Longint): Longint; virtual;
  function GlobalToNo(const Global: Longint): Longint; virtual;

  function LockBase: Boolean; virtual;
  procedure UnlockBase; virtual;
 private
  Inited: Boolean;

  function ReadBaseHeader(var rc: String): Boolean;
  function WriteBaseHeader(var rc: String): Boolean;

  procedure JTMHLToJam(const msg: Pointer; var MessageHeader: TJamMessageHeader;
   var MessageIndex: TJamMessageIndex; var SubFields: PSubFields; var Body: PRamStream);
  procedure JamToJTMHL(var MessageHeader: TJamMessageHeader; const SubFields: PSubFields; const Body: PRamStream;
   var msg: Pointer);

  procedure DegrowLastreads(const IndexNo: Longint);
 public
  procedure LoadLinkInfo(var Block: TLoadLinkMessageBaseBlock); virtual;
  procedure StoreLinkInfo(var Block: TStoreLinkMessageBaseBlock); virtual;
  function ExtendedOpened(const Operation: Longint; var Data): Boolean; virtual;

  function GetLastRead(var LastRead: Longint): Boolean;
  function SetLastRead(var LastRead: Longint): Boolean;
 end;

procedure AdditionalDisposer(const Additional: Pointer); export;

implementation

{ TJamMap }

constructor TJamMap.Init(const ABase: PJamMessageBase);
 begin
  inherited Init($100, $1000);

  Base:=ABase;

  Reload;
 end;

procedure TJamMap.FreeItem(Item: Pointer);
 begin
 end;

destructor TJamMap.Done;
 begin
  DeleteAll;

  inherited Done;
 end;

{ public methods }

procedure TJamMap.Reload;
 var
  Countdown, ToRead, Rest, K, No: Longint;
  WasError: Boolean;
  Buffer: PJamMapBuffer;
  rc: String;
 begin
  DeleteAll;

  New(Buffer);

  Countdown:=Base^.IndexStream^.GetSize div SizeOf(TJamMessageIndex);

  Base^.IndexStream^.Seek(0);

  if Countdown > 0 then
   SetLimit(Limit or Countdown);

  WasError:=False;

  No:=0;

  while Countdown > 0 do
   begin
    ToRead:=Countdown;

    if ToRead > JamMapBufferCount then
     ToRead:=JamMapBufferCount;

    Rest:=(Base^.IndexStream^.GetSize - Base^.IndexStream^.GetPos) div SizeOf(TJamMessageIndex);

    if ToRead > Rest then
     ToRead:=Rest;

    Base^.IndexStream^.Read(Buffer^, ToRead * SizeOf(TJamMessageIndex));

    if Base^.IndexStream^.Status <> stOk then
     begin
      jt.Report('Failed to buffer index of JAM base ' + Base^.Path^ + ', rc=' + Long2Str(Base^.IndexStream^.Status), True);

      Base^.IndexStream^.Reset;

      WasError:=True;

      Break;
     end;

    if Count + ToRead >= MaxCollectionSize then
     begin
      jt.Report('Too many messages in JAM base ' + Base^.Path^, True);

      WasError:=True;

      Break;
     end;

    for K:=1 to ToRead do
     begin
      if Buffer^[K].HeaderOffset <> $FFFFFFFF then
       AtInsert(Count, Pointer(No));

      Inc(No);
     end;

    Dec(Countdown, ToRead);
   end;

  Dispose(Buffer);

  if not WasError then
   if Count <> Base^.BaseHeader.ActiveMessages then
    if Base^.LockBase then
     begin
      if Base^.ReadBaseHeader(rc) then
       begin
        jt.Report('JAM ActiveMessages fixed in ' + JustFileName(Base^.Path^) +
                                        ': was ' + Long2Str(Base^.BaseHeader.ActiveMessages) +
                                    ', must be ' + Long2Str(Count), True);

        Base^.BaseHeader.ActiveMessages:=Count;

        Base^.WriteBaseHeader(rc);
       end;

      Base^.UnlockBase;
     end;
 end;

function TJamMap.NextNo: Longint;
 begin
  if Count = 0 then
   NextNo:=0
  else
   NextNo:=Longint(At(Count - 1)) + 1;
 end;

{ TJamMessageBase }

constructor TJamMessageBase.Init(const APath: String; const Create: Boolean; const ABaseType: TBaseType; var rc: String);
 var
  Wrong: Byte;
  DT: TDateTime;
 begin
  inherited Init(APath, Create, ABaseType, rc);

  Path:=NewStr(ForceExtension(APath, ''));

  if Path = nil then
   begin
    rc:='invalid path';

    Done;

    Fail;
   end;

  HeaderStream:=New(PDosStreamEx, Init(Path^ + 'jhr', stOpen or stDenyNone));
  DataStream:=New(PDosStreamEx, Init(Path^ + 'jdt', stOpen or stDenyNone));
  IndexStream:=New(PDosStreamEx, Init(Path^ + 'jdx', stOpen or stDenyNone));

  Wrong:=0;

  if HeaderStream^.Status <> stOk then
   Inc(Wrong);

  if IndexStream^.Status <> stOk then
   Inc(Wrong);

  if DataStream^.Status <> stOk then
   if Wrong = 0 then
    begin
     Dispose(DataStream, Done);

     DataStream:=New(PDosStreamEx, Init(Path^ + 'jdt', stCreate or stDenyNone));

     if DataStream^.Status <> stOk then
      Inc(Wrong);
    end
   else
    Inc(Wrong);

  case Wrong of
   0:
    begin
     HeaderStream^.Read(BaseHeader, SizeOf(BaseHeader));

     if HeaderStream^.Status <> stOk then
      begin
       rc:='unable to read header of ' + Path^ + 'jhr: rc=' + Long2Str(HeaderStream^.Status);

       Done;

       Fail;
      end;

     Map:=New(PJamMap, Init(@Self));

     Inited:=True;

     Exit;
    end;
   3:
    begin
     if ExistFile(Path^ + 'jhr') or ExistFile(Path^ + 'jdt') or ExistFile(Path^ + 'jdx') then
      begin
       rc:='unable to open ' + Path^ + ' jam base (used by another process or grunged?)';

       Done;

       Fail;
      end;

     if not Create then
      begin
       rc:='jam base ' + Path^ + ' absent';

       Done;

       Fail;
      end;

     if not CreateDirectory(JustPathName(Path^)) then
      begin
       rc:='failed to create directory ' + JustPathName(Path^);

       Done;

       Fail;
      end;

     Dispose(HeaderStream, Done);
     Dispose(DataStream, Done);
     Dispose(IndexStream, Done);

     HeaderStream:=New(PDosStreamEx, Init(Path^ + 'jhr', stCreate or stDenyNone));
     DataStream:=New(PDosStreamEx, Init(Path^ + 'jdt', stCreate or stDenyNone));
     IndexStream:=New(PDosStreamEx, Init(Path^ + 'jdx', stCreate or stDenyNone));

     if HeaderStream^.Status <> stOk then
      begin
       rc:='unable to create ' + Path^ + 'jhr: rc=' + Long2Str(HeaderStream^.Status);

       Done;

       Fail;
      end;

     if DataStream^.Status <> stOk then
      begin
       rc:='unable to create ' + Path^ + 'jdt: rc=' + Long2Str(DataStream^.Status);

       Done;

       Fail;
      end;

     if IndexStream^.Status <> stOk then
      begin
       rc:='unable to create ' + Path^ + 'jdx: rc=' + Long2Str(IndexStream^.Status);

       Done;

       Fail;
      end;

     with BaseHeader do
      begin
       StrPCopy(Signature, 'JAM');

       GetCurrentDateTime(DT);
       DateTimeToUnixDateTime(DT, CreatedAt);

       ModifyCounter:=1;
       ActiveMessages:=0;
       PasswordCRC32:=-1;
       BaseMessageNumber:=1;
       HighWater:=0;

       FillChar(Extra, SizeOf(Extra), 0);
      end;

     HeaderStream^.Write(BaseHeader, SizeOf(BaseHeader));

     if HeaderStream^.Status <> stOk then
      begin
       rc:='unable to write header of ' + Path^ + 'jhr: rc=' + Long2Str(HeaderStream^.Status);

       Done;

       Fail;
      end;

     HeaderStream^.Flush;

     Map:=New(PJamMap, Init(@Self));

     Inited:=True;
    end;
  else
   if HeaderStream^.Status <> stOk then
    rc:='unable to open ' + Path^ + 'jhr: rc=' + Long2Str(HeaderStream^.Status)
   else
    if DataStream^.Status <> stOk then
     rc:='unable to open ' + Path^ + 'jdt: rc=' + Long2Str(DataStream^.Status)
    else
     if IndexStream^.Status <> stOk then
      rc:='unable to open ' + Path^ + 'jdx: rc=' + Long2Str(IndexStream^.Status);

   Done;

   Fail;
  end;
 end;

destructor TJamMessageBase.Done;
 begin
  if Map <> nil then
   Dispose(Map, Done);

  DisposeStr(Path);

  Dispose(IndexStream, Done);

  Dispose(DataStream, Done);

  Dispose(HeaderStream, Done);

  inherited Done;
 end;

{ public methods }

function TJamMessageBase.Add(const Message: Pointer; var rc: String; const Flags: Longint): Boolean;
 var
  MessageHeader: TJamMessageHeader;
  MessageIndex: TJamMessageIndex;
  SubFields: PSubFields;
  Body: PRamStream;
 begin
  Add:=False;

  if Lock then
   begin
    if ReadBaseHeader(rc) then
     begin
      JTMHLToJam(Message, MessageHeader, MessageIndex, SubFields, Body);

      MessageHeader.MessageNumber:=BaseHeader.BaseMessageNumber + BaseHeader.ActiveMessages;
      MessageHeader.TextOffset:=DataStream^.GetSize;

      MessageIndex.HeaderOffset:=HeaderStream^.GetSize;

      Inc(BaseHeader.ActiveMessages);
      Inc(BaseHeader.ModifyCounter);

      HeaderStream^.Seek(MessageIndex.HeaderOffset);
      HeaderStream^.Write(MessageHeader, SizeOf(MessageHeader));

      if HeaderStream^.Status = stOk then
       SubFields^.Write(HeaderStream);

      if HeaderStream^.Status = stOk then
       begin
        Body^.Seek(0);
        DataStream^.Seek(MessageHeader.TextOffset);
        DataStream^.CopyFrom(Body^, Body^.GetSize);

        if DataStream^.Status = stOk then
         begin
          IndexStream^.Seek(IndexStream^.GetSize);
          IndexStream^.Write(MessageIndex, SizeOf(MessageIndex));

          Map^.AtInsert(Map^.Count, Pointer(Map^.NextNo));

          if IndexStream^.Status = stOk then
           if WriteBaseHeader(rc) then
            Add:=True
           else
          else
           begin
            rc:='failed to write message index: rc=' + Long2Str(IndexStream^.Status);

            IndexStream^.Reset;
           end;
         end
        else
         begin
          rc:='failed to write message body: rc=' + Long2Str(DataStream^.Status);

          DataStream^.Reset;
         end;
       end
      else
       begin
        rc:='failed to write message header: rc=' + Long2Str(HeaderStream^.Status);

        HeaderStream^.Reset;
       end;

      Dispose(SubFields, Done);
      Dispose(Body, Done);
     end;

    Unlock;
   end
  else
   rc:='unable to lock base';

  if FlushAfterAdd then
   begin
    HeaderStream^.Flush;
    DataStream^.Flush;
    IndexStream^.Flush;
   end;
 end;

function TJamMessageBase.Count: Longint;
 begin
  Count:=Map^.Count;
 end;

function TJamMessageBase.Load(const No: Longint; var Message: Pointer; var rc: String; const Flags: Longint): Boolean;
 var
  IndexNo: Longint;
  MessageHeader: TJamMessageHeader;
  MessageIndex: TJamMessageIndex;
  SubFields: PSubFields;
  Body: PRamStream;
 begin
  Load:=False;

  if (No < 0) or (No >= Map^.Count) then
   begin
    rc:='message ' + Long2Str(No) + ' isn''t exist';

    Exit;
   end;

  IndexNo:=Longint(Map^.At(No));

  IndexStream^.Seek(IndexNo * SizeOf(TJamMessageIndex));
  IndexStream^.Read(MessageIndex, SizeOf(MessageIndex));

  if IndexStream^.Status <> stOk then
   begin
    rc:='unable to load index record at offset ' + HexL(IndexNo * SizeOf(TJamMessageIndex)) + ': rc=' + Long2Str(IndexStream^.Status);

    IndexStream^.Reset;

    Exit;
   end;

  if MessageIndex.HeaderOffset = -1 then
   begin
    rc:='message ' + Long2Str(No) + ' was deleted by another process';

    Exit;
   end;

  HeaderStream^.Seek(MessageIndex.HeaderOffset);
  HeaderStream^.Read(MessageHeader, SizeOf(MessageHeader));

  if HeaderStream^.Status <> stOk then
   begin
    rc:='unable to load message header at ' + HexL(MessageIndex.HeaderOffset) + ': rc=' + Long2Str(HeaderStream^.Status);

    HeaderStream^.Reset;

    Exit;
   end;

  if MessageHeader.Attributes and jamaDeleted <> 0 then
   begin
    rc:='unable to load deleted message ' + Long2Str(No) + ' at ' + HexL(MessageIndex.HeaderOffset) + ' (brain is dead?)';

    Exit;
   end;

  if MessageHeader.Attributes and jamaLocked <> 0 then
   begin
    rc:='message is locked';

    Exit;
   end;

  SubFields:=New(PSubFields, Init($10, $10));

  if not SubFields^.Read(HeaderStream, MessageHeader.SubFieldsLength, rc) then
   begin
    Dispose(SubFields, Done);

    Exit;
   end;

  Body:=New(PRamStream, Init);

  if Flags and mfNoText = 0 then
   begin
    DataStream^.Seek(MessageHeader.TextOffset);
    Body^.CopyFrom(DataStream^, MessageHeader.TextLength);

    if DataStream^.Status <> stOk then
     begin
      rc:='failed to load body at ' + HexL(MessageHeader.TextOffset) + ': rc=' + Long2Str(DataStream^.Status);

      DataStream^.Reset;

      Exit;
     end;
   end;

  JamToJTMHL(MessageHeader, SubFields, Body, Message);

  Dispose(SubFields, Done);
  Dispose(Body, Done);

  Load:=True;
 end;

function TJamMessageBase.Store(const No: Longint; const Message: Pointer; var rc: String; const Flags: Longint): Boolean;
 var
  IndexNo: Longint;
  MessageHeader, AMessageHeader: TJamMessageHeader;
  MessageIndex: TJamMessageIndex;
  SubFields: PSubFields;
  Body: PRamStream;
 begin
  Store:=False;

  if (No < 0) or (No >= Map^.Count) then
   begin
    rc:='message ' + Long2Str(No) + ' isn''t exist';

    Exit;
   end;

  IndexNo:=Longint(Map^.At(No));

  if Lock then
   begin
    IndexStream^.Seek(IndexNo * SizeOf(TJamMessageIndex));
    IndexStream^.Read(MessageIndex, SizeOf(TJamMessageIndex));

    if IndexStream^.Status = stOk then
     if ReadBaseHeader(rc) then
      begin
       JTMHLToJam(Message, MessageHeader, MessageIndex, SubFields, Body);

       HeaderStream^.Seek(MessageIndex.HeaderOffset);
       HeaderStream^.Read(AMessageHeader, SizeOf(AMessageHeader));

       if HeaderStream^.Status = stOk then
        if (AMessageHeader.TextLength >= Body^.GetSize) and
           (AMessageHeader.SubFieldsLength >= MessageHeader.SubFieldsLength) then
         begin
          MessageHeader.MessageNumber:=AMessageHeader.MessageNumber;
          MessageHeader.TextOffset:=AMessageHeader.TextOffset;

          if Flags and mfNoText = 0 then
           MessageHeader.TextLength:=Body^.GetSize
          else
           MessageHeader.TextLength:=AMessageHeader.TextLength;

          Inc(BaseHeader.ModifyCounter);

          HeaderStream^.Seek(MessageIndex.HeaderOffset);
          HeaderStream^.Write(MessageHeader, SizeOf(MessageHeader));

          if HeaderStream^.Status = stOk then
           SubFields^.Write(HeaderStream);

          if HeaderStream^.Status = stOk then
           begin
            if Flags and mfNoText = 0 then
             begin
              Body^.Seek(0);

              DataStream^.Seek(MessageHeader.TextOffset);
              DataStream^.CopyFrom(Body^, Body^.GetSize);
             end;

            if DataStream^.Status = stOk then
             begin
              IndexStream^.Seek(IndexNo * SizeOf(MessageIndex));
              IndexStream^.Write(MessageIndex, SizeOf(MessageIndex));

              Inc(BaseHeader.ModifyCounter);

              if IndexStream^.Status = stOk then
               if WriteBaseHeader(rc) then
                Store:=True
               else
              else
               begin
                rc:='failed to write message index: rc=' + Long2Str(IndexStream^.Status);

                IndexStream^.Reset;
               end;
             end
            else
             begin
              rc:='failed to write message body: rc=' + Long2Str(DataStream^.Status);

              DataStream^.Reset;
             end;
           end
          else
           begin
            rc:='failed to write message header: rc=' + Long2Str(HeaderStream^.Status);

            HeaderStream^.Reset;
           end;
         end
        else
         begin
          MessageHeader.MessageNumber:=AMessageHeader.MessageNumber;

          if Flags and mfNoText = 0 then
           begin
            AMessageHeader.TextLength:=0;
            AMessageHeader.TextOffset:=-1;

            MessageHeader.TextLength:=Body^.GetSize;
            MessageHeader.TextOffset:=DataStream^.GetSize;
           end
          else
           begin
            MessageHeader.TextLength:=AMessageHeader.TextLength;
            MessageHeader.TextOffset:=AMessageHeader.TextOffset;

            AMessageHeader.TextLength:=0;
            AMessageHeader.TextOffset:=-1;
           end;

          AMessageHeader.Attributes:=AMessageHeader.Attributes or jamaDeleted;
          AMessageHeader.MessageNumber:=-1;

          HeaderStream^.Seek(MessageIndex.HeaderOffset);
          HeaderStream^.Write(AMessageHeader, SizeOf(AMessageHeader));

          if HeaderStream^.Status <> stOk then
           HeaderStream^.Reset;

          MessageIndex.HeaderOffset:=HeaderStream^.GetSize;

          HeaderStream^.Seek(MessageIndex.HeaderOffset);
          HeaderStream^.Write(MessageHeader, SizeOf(MessageHeader));

          if HeaderStream^.Status = stOk then
           SubFields^.Write(HeaderStream);

          if HeaderStream^.Status = stOk then
           begin
            Body^.Seek(0);
            DataStream^.Seek(MessageHeader.TextOffset);
            DataStream^.CopyFrom(Body^, Body^.GetSize);

            if DataStream^.Status = stOk then
             begin
              IndexStream^.Seek(IndexNo * SizeOf(MessageIndex));
              IndexStream^.Write(MessageIndex, SizeOf(MessageIndex));

              Inc(BaseHeader.ModifyCounter);

              if IndexStream^.Status = stOk then
               if WriteBaseHeader(rc) then
                Store:=True
               else
              else
               begin
                rc:='failed to write message index: rc=' + Long2Str(IndexStream^.Status);

                IndexStream^.Reset;
               end;
             end
            else
             begin
              rc:='failed to write message body: rc=' + Long2Str(DataStream^.Status);

              DataStream^.Reset;
             end;
           end
          else
           begin
            rc:='failed to write message header: rc=' + Long2Str(HeaderStream^.Status);

            HeaderStream^.Reset;
           end;
         end
       else
        rc:='failed to read message header at ' + HexL(MessageIndex.HeaderOffset) + ': rc=' + Long2Str(HeaderStream^.Status);

       Dispose(SubFields, Done);
       Dispose(Body, Done);
      end
     else
    else
     rc:='failed to read index at ' + HexL(IndexNo * SizeOf(MessageIndex));

    Unlock;
   end
  else
   rc:='unable to lock base';

  if FlushAfterStore then
   begin
    HeaderStream^.Flush;
    DataStream^.Flush;
    IndexStream^.Flush;
   end;
 end;

function TJamMessageBase.Kill(const No: Longint; var rc: String): Boolean;
 var
  MessageIndex: TJamMessageIndex;
  MessageHeader: TJamMessageHeader;
  TempStream: PRamStream;
  IndexNo: Longint;
 begin
  Kill:=False;

  if (No < 0) or (No >= Map^.Count) then
   begin
    rc:='message ' + Long2Str(No) + ' isn''t exist';

    Exit;
   end;

  IndexNo:=Longint(Map^.At(No));

  if not Lock then
   begin
    rc:='failed to lock base';

    Exit;
   end;

  if not ReadBaseHeader(rc) then
   begin
    Unlock;

    Exit;
   end;

  IndexStream^.Seek(IndexNo * SizeOf(MessageIndex));
  IndexStream^.Read(MessageIndex, SizeOf(MessageIndex));

  if HardDelete then
   begin
    HeaderStream^.Seek(MessageIndex.HeaderOffset);
    HeaderStream^.Read(MessageHeader, SizeOf(MessageHeader));

    if HeaderStream^.Status = stOk then
     begin
      MessageHeader.Attributes:=MessageHeader.Attributes or jamaDeleted;

      HeaderStream^.Seek(MessageIndex.HeaderOffset);
      HeaderStream^.Write(MessageHeader, SizeOf(MessageHeader));
     end;

    if HeaderStream^.Status = stOk then
     begin
      MessageIndex.MSGTOCRC:=-1;
      MessageIndex.HeaderOffset:=-1;

      IndexStream^.Seek(IndexNo * SizeOf(MessageIndex));
      IndexStream^.Write(MessageIndex, SizeOf(MessageIndex));

      if IndexStream^.Status = stOk then
       begin
        Dec(BaseHeader.ActiveMessages);
        Inc(BaseHeader.ModifyCounter);

        Kill:=WriteBaseHeader(rc);

        Map^.AtDelete(No);
       end
      else
       begin
        rc:='failed to update index at ' + HexL(IndexNo * SizeOf(MessageIndex)) + ': rc=' + Long2Str(IndexStream^.Status);

        IndexStream^.Reset;
       end;
     end
    else
     begin
      rc:='unable to update header at ' + HexL(MessageIndex.HeaderOffset) + ': rc=' + Long2Str(HeaderStream^.Status);

      HeaderStream^.Reset;
     end;
   end
  else
   begin
    HeaderStream^.Seek(MessageIndex.HeaderOffset);
    HeaderStream^.Read(MessageHeader, SizeOf(MessageHeader));

    if HeaderStream^.Status = stOk then
     begin
      MessageHeader.Attributes:=MessageHeader.Attributes or jamaDeleted;

      HeaderStream^.Seek(MessageIndex.HeaderOffset);
      HeaderStream^.Write(MessageHeader, SizeOf(MessageHeader));
     end;

    if HeaderStream^.Status = stOk then
     begin
      Dec(BaseHeader.ActiveMessages);
      Inc(BaseHeader.ModifyCounter);

      Kill:=WriteBaseHeader(rc);

      Map^.AtDelete(No);
     end
    else
     begin
      rc:='unable to update header at ' + HexL(MessageIndex.HeaderOffset) + ': rc=' + Long2Str(HeaderStream^.Status);

      HeaderStream^.Reset;
     end;
   end;

  Unlock;
 end;

function TJamMessageBase.NoToGlobal(const No: Longint): Longint;
 var
  MessageIndex: TJamMessageIndex;
  MessageHeader: TJamMessageHeader;
  IndexNo: Longint;
  rc: String;
 begin
  if (No < 0) or (No >= Map^.Count) then
   NoToGlobal:=-1
  else
   begin
    IndexNo:=Longint(Map^.At(No));

    IndexStream^.Seek(IndexNo * SizeOf(MessageIndex));
    IndexStream^.Read(MessageIndex, SizeOf(MessageIndex));

    if IndexStream^.Status = stOk then
     begin
      HeaderStream^.Seek(MessageIndex.HeaderOffset);
      HeaderStream^.Read(MessageHeader, SizeOf(MessageHeader));

      if HeaderStream^.Status = stOk then
       NoToGlobal:=MessageHeader.MessageNumber
      else
       begin
        NoToGlobal:=-1;

        HeaderStream^.Reset;
       end;
     end
   end;
 end;

function TJamMessageBase.GlobalToNo(const Global: Longint): Longint;
 var
  Countdown, ToRead, Rest, No, K: Longint;
  MessageHeader: TJamMessageHeader;
  Buffer: PJamMapBuffer;
 begin
  New(Buffer);

  IndexStream^.Seek(0);

  Countdown:=IndexStream^.GetSize div SizeOf(TJamMessageIndex);

  No:=0;

  while Countdown > 0 do
   begin
    ToRead:=Countdown;

    if ToRead > JamMapBufferCount then
     ToRead:=JamMapBufferCount;

    Rest:=(IndexStream^.GetSize - IndexStream^.GetPos) div SizeOf(TJamMessageIndex);

    if ToRead > Rest then
     ToRead:=Rest;

    IndexStream^.Read(Buffer^, ToRead * SizeOf(TJamMessageIndex));

    if IndexStream^.Status <> stOk then
     begin
      GlobalToNo:=-1;

      IndexStream^.Reset;

      Exit;
     end;

    for K:=1 to ToRead do
     if Buffer^[K].HeaderOffset <> -1 then
      begin
       HeaderStream^.Seek(Buffer^[K].HeaderOffset);
       HeaderStream^.Read(MessageHeader, SizeOf(MessageHeader));

       if HeaderStream^.Status = stOk then
        if MessageHeader.MessageNumber = Global then
         begin
          GlobalToNo:=No;

          Dispose(Buffer);

          Exit;
         end
        else
       else
        HeaderStream^.Reset;

       Inc(No);
      end;

    Dec(Countdown, ToRead);
   end;

  Dispose(Buffer);

  GlobalToNo:=-1;
 end;


function TJamMessageBase.LockBase: Boolean;
 begin
  LockBase:=HeaderStream^.Lock(0, 1) = 0;
 end;

procedure TJamMessageBase.UnlockBase;
 begin
  HeaderStream^.Unlock(0, 1);
 end;

{ private methods }

function TJamMessageBase.ReadBaseHeader(var rc: String): Boolean;
 begin
  HeaderStream^.Seek(0);
  HeaderStream^.Read(BaseHeader, SizeOf(BaseHeader));

  if HeaderStream^.Status = stOk then
   ReadBaseHeader:=True
  else
   begin
    rc:='unable to read base header, rc=' + Long2Str(HeaderStream^.Status);

    HeaderStream^.Reset;

    ReadBaseHeader:=False;
   end;
 end;

function TJamMessageBase.WriteBaseHeader(var rc: String): Boolean;
 begin
  if BaseHeader.ActiveMessages < 0 then
   BaseHeader.ActiveMessages:=0;

  if BaseHeader.BaseMessageNumber < 0 then
   BaseHeader.BaseMessageNumber:=0;

  HeaderStream^.Seek(0);
  HeaderStream^.Write(BaseHeader, SizeOf(BaseHeader));

  if HeaderStream^.Status = stOk then
   WriteBaseHeader:=True
  else
   begin
    rc:='unable to write base header, rc=' + Long2Str(HeaderStream^.Status);

    HeaderStream^.Reset;

    WriteBaseHeader:=False;
   end;
 end;


procedure TJamMessageBase.JTMHLToJam(const msg: Pointer; var MessageHeader: TJamMessageHeader;
  var MessageIndex: TJamMessageIndex; var SubFields: PSubFields; var Body: PRamStream);
 var
  FromAddress, ToAddress: TAddress;
  Line: PChar;
  msgp, st: Pointer;
  DT: TDateTime;
  K: Longint;
 const
  CR: Char = #13;
 begin
  FillChar(MessageHeader, SizeOf(MessageHeader), 0);

  with MessageHeader do
   begin
    MSGIDCRC32:=-1;
    REPLYCRC32:=-1;
    PasswordCRC32:=-1;
   end;

  if jt.msg.GetToName(msg) = nil then
   MessageIndex.MSGTOCRC:=-1
  else
   MessageIndex.MSGTOCRC:=StringCRC32(StLocase(jt.msg.GetToName(msg)^), -1);

  SubFields:=New(PSubFields, Init($10, $10));

  Body:=New(PRamStream, Init);

  msgp:=jt.msg.CreateParser(msg, Netmail);

  Body^.SetSize(jt.msg.p.GetTextSize(msgp));

  jt.msg.p.GetFromAndToAddress(msgp, FromAddress, ToAddress);

  SubFields^.Insert(New(PSubField, InitStr(jamSource, AddressToStrEx(FromAddress))));

  if IsCleanAddress(ToAddress) then
   SubFields^.Insert(New(PSubField, InitStr(jamDestination, AddressToStrEx(FromAddress))))
  else
   SubFields^.Insert(New(PSubField, InitStr(jamDestination, AddressToStrEx(ToAddress))));

  SubFields^.Insert(New(PSubField, InitPStr(jamFrom, jt.msg.GetFromName(msg))));
  SubFields^.Insert(New(PSubField, InitPStr(jamTo, jt.msg.GetToName(msg))));

  if jt.msg.GetSubject(msg) <> nil then
   if jt.msg.GetAttributes(msg) and maAttach <> 0 then
    SubFields^.Insert(New(PSubField, InitPStr(jamAttach, jt.msg.GetSubject(msg))))
   else
    if jt.msg.GetAttributes(msg) and maFRQ <> 0 then
     SubFields^.Insert(New(PSubField, InitPStr(jamFRQ, jt.msg.GetSubject(msg))))
    else
     SubFields^.Insert(New(PSubField, InitPStr(jamSubject, jt.msg.GetSubject(msg))));

  MessageHeader.Attributes:=jamaNone;

  for K:=Low(AttributesMap) to High(AttributesMap) do
   if jt.msg.GetAttributes(msg) and AttributesMap[K, amtJTMHL] <> 0 then
    MessageHeader.Attributes:=MessageHeader.Attributes or AttributesMap[K, amtJam];

  jt.msg.p.SetTextPos(msgp, 0);

  while not jt.msg.p.EndOfMessage(msgp) do
   begin
    Line:=jt.msg.p.GetStringPCharEx(msgp);

    if Line[0] = #1 then
     if StrLComp(@Line[1], 'MSGID: ', 7) = 0 then
      begin
       SubFields^.Insert(New(PSubField, Init(jamMSGID, StrNew(@Line[8]))));

       MessageHeader.MSGIDCRC32:=StringCRC32(Trim(StrPas(@Line[8])), -1);
      end else
     if StrLComp(@Line[1], 'REPLY: ', 7) = 0 then
      begin
       SubFields^.Insert(New(PSubField, Init(jamREPLY, StrNew(@Line[8]))));

       MessageHeader.REPLYCRC32:=StringCRC32(Trim(StrPas(@Line[8])), -1);
      end else
     if StrLComp(@Line[1], 'PID: ', 5) = 0 then SubFields^.Insert(New(PSubField, Init(jamPID, StrNew(@Line[6])))) else
     if StrLComp(@Line[1], 'FLAGS: ', 7) = 0 then SubFields^.Insert(New(PSubField, Init(jamFLAGS, StrNew(@Line[8])))) else
     if StrLComp(@Line[1], 'Via ', 4) = 0 then SubFields^.Insert(New(PSubField, Init(jamVia, StrNew(@Line[5])))) else
     if StrLComp(@Line[1], 'PATH: ', 6) = 0 then SubFields^.Insert(New(PSubField, Init(jamPATH, StrNew(@Line[7])))) else
     if StrLComp(@Line[1], 'INTL', 4) = 0 then else
     if StrLComp(@Line[1], 'FMPT', 4) = 0 then else
     if StrLComp(@Line[1], 'TOPT', 4) = 0 then else
      SubFields^.Insert(New(PSubField, Init(jamUnknown, StrNew(@Line[1]))))
    else
     if StrLComp(Line, 'SEEN-BY: ', 9) = 0 then
      SubFields^.Insert(New(PSubField, Init(jamSEENBY, StrNew(@Line[9]))))
     else
      begin
       Body^.Write(Line[0], StrLen(Line));
       Body^.Write(CR, SizeOf(CR));
      end;

    jt.StrDispose(Line);
   end;

  jt.msg.DestroyParser(msgp);

  with MessageHeader do
   begin
    StrPCopy(Signature, 'JAM');

    Revision:=1;

    SubFieldsLength:=SubFields^.CountSize;

    if jt.msg.GetAttributes(msg) and maRead <> 0 then
     TimesRead:=1
    else
     TimesRead:=0;

    st:=jt.msg.st(msg);

    DateReceived:=Longint(jt.st.Get(st, 'Jam.DateRcvd'));
    ReplyTo:=Longint(jt.st.Get(st, 'Jam.ReplyTo'));
    ReplyFirst:=Longint(jt.st.Get(st, 'Jam.ReplyFirst'));
    ReplyNext:=Longint(jt.st.Get(st, 'Jam.ReplyNext'));

    jt.msg.GetWritten(msg, DT);

    DateTimeToUnixDateTime(DT, DateWritten);

    jt.msg.GetArrived(msg, DT);

    DateTimeToUnixDateTime(DT, DateReceived);
{
    GetCurrentDateTime(DT);
}
    DateTimeToUnixDateTime(DT, DateProcessed);

    TextLength:=Body^.GetSize;
   end;
 end;

procedure TJamMessageBase.JamToJTMHL(var MessageHeader: TJamMessageHeader; const SubFields: PSubFields;
  const Body: PRamStream; var msg: Pointer);
 var
  msgBody: PStreamThunk;
  FromAddress, ToAddress: TAddress;
 procedure PutSubField(const SubField: PSubField; const Prefix: String);
  const
   CR: Char = #13;
  begin
   msgBody^.Write((@Prefix[1])^, Length(Prefix));

   if SubField^.Data <> nil then
    msgBody^.Write(SubField^.Data[0], StrLen(SubField^.Data));

   msgBody^.Write(CR, SizeOf(CR));
  end;
 procedure Prepare(const SubField: PSubField); far;
  function S: String;
   var
    Data: String;
   begin
    if SubField^.Data = nil then
     S:=''
    else
     if StrLen(SubField^.Data) > 255 then
      begin
       SetLength(Data, 255);

       Move(SubField^.Data[0], Data[1], 255);

       S:=Data;
      end
     else
      S:=StrPas(SubField^.Data);
   end;
  begin
   case SubField^.ID of
    jamSource: StrToAddress(S, FromAddress);
    jamDestination: StrToAddress(S, ToAddress);
    jamFrom: jt.msg.SetFromName(msg, S);
    jamTo: jt.msg.SetToName(msg, S);
    jamSubject: jt.msg.SetSubject(msg, S);
    jamAttach:
     if jt.msg.GetAttributes(msg) and maAttach = 0 then
      jt.msg.SetSubject(msg, S);
    jamFRQ:
     if jt.msg.GetAttributes(msg) and maFRQ = 0 then
      jt.msg.SetSubject(msg, S);
   end;
  end;
 procedure AddBeforeKludges(const SubField: PSubField); far;
  begin
   case SubField^.ID of
    jamMSGID: PutSubField(SubField, #1'MSGID: ');
    jamREPLY: PutSubField(SubField, #1'REPLY: ');
    jamPID: PutSubField(SubField, #1'PID: ');
    jamFLAGS: PutSubField(SubField, #1'FLAGS: ');
    jamUnknown: PutSubField(SubField, #1);
   end;
  end;
 procedure AddAfterKludges(const SubField: PSubField); far;
  begin
   case SubField^.ID of
    jamVia: PutSubField(SubField, #1'Via ');
    jamSEENBY: PutSubField(SubField, 'SEEN-BY: ');
    jamPATH: PutSubField(SubField, #1'PATH: ');
   end;
  end;
 var
  Attributes, K: Longint;
  DT: TDateTime;
  st: Pointer;
 begin
  msg:=jt.msg.Create;

  Attributes:=maNone;

  for K:=Low(AttributesMap) to High(AttributesMap) do
   if MessageHeader.Attributes and AttributesMap[K, amtJam] <> 0 then
    Attributes:=Attributes or AttributesMap[K, amtJTMHL];

  if MessageHeader.TimesRead <> 0 then
   Attributes:=Attributes or maRead;

  jt.msg.SetAttributes(msg, Attributes);

  UnixDateTimeToDateTime(MessageHeader.DateWritten, DT);

  jt.msg.SetWritten(msg, DT);

  UnixDateTimeToDateTime(MessageHeader.DateReceived, DT);

  jt.msg.SetArrived(msg, DT);

  ClearAddress(FromAddress);
  ClearAddress(ToAddress);

  SubFields^.ForEach(@Prepare);

  if Netmail then
   begin
    jt.msg.Add(msg, #1'INTL ' + AddressToStrPointless(ToAddress) + ' ' + AddressToStrPointless(FromAddress));

    if FromAddress.Point <> 0 then
     jt.msg.Add(msg, #1'FMPT ' + Long2Str(FromAddress.Point));

    if ToAddress.Point <> 0 then
     jt.msg.Add(msg, #1'TOPT ' + Long2Str(ToAddress.Point));
   end;

  msgBody:=New(PStreamThunk, Init(jt.msg.GetText(msg), jt.StreamLinker, False));

  SubFields^.ForEach(@AddBeforeKludges);

  Body^.Seek(0);

  msgBody^.CopyFrom(Body^, Body^.GetSize);

  SubFields^.ForEach(@AddAfterKludges);

  Dispose(msgBody, Done);

  st:=jt.msg.st(msg);

  jt.st.Add(st, 'Jam.DateRcvd', Pointer(MessageHeader.DateReceived), nil);
  jt.st.Add(st, 'Jam.ReplyTo', Pointer(MessageHeader.ReplyTo), nil);
  jt.st.Add(st, 'Jam.ReplyFirst', Pointer(MessageHeader.ReplyFirst), nil);
  jt.st.Add(st, 'Jam.ReplyNext', Pointer(MessageHeader.ReplyNext), nil);

  jt.msg.SetGlobal(msg, MessageHeader.MessageNumber);
 end;

procedure TJamMessageBase.DegrowLastreads(const IndexNo: Longint);
 var
  LastReadStream: PDosStreamEx;
  LastRead: TJamLastRead;
  K: Longint;
 begin
  LastReadStream:=New(PDosStreamEx, Init(Path^ + 'jlr', stOpen));

  if LastReadStream^.Status = stOk then
   for K:=0 to LastReadStream^.GetSize div SizeOf(LastRead) - 1 do
    begin
     LastReadStream^.Seek(K * SizeOf(LastRead));
     LastReadStream^.Read(LastRead, SizeOf(LastRead));

     if LastReadStream^.Status <> stOk then
      Break;

     if IndexNo <= LastRead.LastRead then
      begin
       Dec(LastRead.LastRead);

       if LastRead.LastRead < 1 then
        LastRead.LastRead:=1;
      end;

     LastReadStream^.Seek(K * SizeOf(LastRead));
     LastReadStream^.Write(LastRead, SizeOf(LastRead));

     if LastReadStream^.Status <> stOk then
      Break;
    end;

  Dispose(LastReadStream, Done);
 end;

type
 PAdditionalBlock = ^TAdditionalBlock;
 TAdditionalBlock = packed record
  ReplyTo: Longint;
  ReplyFirst: Longint;
  ReplyNext: Longint;
 end;

{ AdditionalDisposer }

procedure AdditionalDisposer(const Additional: Pointer);
 begin
  Dispose(PAdditionalBlock(Additional));
 end;

{ public methods }

procedure TJamMessageBase.LoadLinkInfo(var Block: TLoadLinkMessageBaseBlock);
 var
  Errors: Longint;
 procedure Error(const Message: String);
  begin
   jt.LogWrite('?', Message + ' (' + Path^ + ')');

   Inc(Errors);
  end;
 var
  No, BufferSize: Longint;
  Index: TJamMessageIndex;
  Header: TJamMessageHeader;
  Additional: PAdditionalBlock;
 begin
  Block.Supported:=True;
  Block.Did:=True;
  Block.Dispose:=AdditionalDisposer;
  Block.Flags:=llmbbfNone;

  Errors:=0;

  IndexStream^.Seek(0);

  for No:=0 to IndexStream^.GetSize div SizeOf(Index) - 1 do
   begin
    IndexStream^.Read(Index, SizeOf(Index));

    if IndexStream^.Status = stOk then
     if Index.HeaderOffset <> -1 then
      begin
       HeaderStream^.Seek(Index.HeaderOffset + 16);
       HeaderStream^.Read(Header.MSGIDCRC32, SizeOf(Longint) * 10);

       if HeaderStream^.Status = stOk then
        if Header.Attributes and jamaDeleted = 0 then
         begin
          New(Additional);

          Additional^.ReplyTo:=Header.ReplyTo;
          Additional^.ReplyFirst:=Header.ReplyFirst;
          Additional^.ReplyNext:=Header.ReplyNext;

          if not Block.Add(Block.Param, No, No + 1, Header.MSGIDCRC32, Header.REPLYCRC32, Additional) then
           begin
            Block.Did:=False;

            Break;
           end;

          Errors:=0;
         end
        else
       else
        begin
         Error('unable to load message header at ' + HexL(Index.HeaderOffset) + ', rc=' + Long2Str(HeaderStream^.Status));

         HeaderStream^.Reset;
        end;
      end
     else
    else
     begin
      Error('unable to read index entry #' + Long2Str(No) + ' at ' + HexL(No * SizeOf(Index)) +
        ', rc=' + Long2Str(IndexStream^.Status));

      IndexStream^.Reset;
     end;

    if Errors > 10 then
     begin
      Block.Did:=False;

      Break;
     end;
   end;
 end;

procedure TJamMessageBase.StoreLinkInfo(var Block: TStoreLinkMessageBaseBlock);
 var
  K, L, Errors: Longint;
  Message, M: PLinkerMessage;
  NewAdditional: TAdditionalBlock;
  Update: Boolean;
  Index: TJamMessageIndex;
  Header: TJamMessageHeader;
  rc: String;
 procedure Error(const Message: String);
  begin
   jt.LogWrite('?', Message + ' (' + Path^ + ')');

   Inc(Errors);
  end;
 begin
  Block.Supported:=True;
  Block.Did:=ReadBaseHeader(rc);

  if not Block.Did then
   begin
    Error(rc);

    Exit;
   end;

  Errors:=0;

  for K:=0 to Block.Count - 1 do
   begin
    if not Block.Callback(Block.Param) then
     begin
      Block.Did:=False;

      Break;
     end;

    Message:=Block.Items^[K];

    if Message^.Owner^.Global = -1 then
     NewAdditional.ReplyTo:=0
    else
     NewAdditional.ReplyTo:=Message^.Owner^.Global;

    Update:=NewAdditional.ReplyTo <> PAdditionalBlock(Message^.Additional)^.ReplyTo;

    if Message^.ChildFirst = nil then
     NewAdditional.ReplyFirst:=0
    else
     NewAdditional.ReplyFirst:=Message^.ChildFirst^.Global;

    Update:=Update or (NewAdditional.ReplyFirst <> PAdditionalBlock(Message^.Additional)^.ReplyFirst);

    if (Message^.Next = nil) or (Message^.Owner^.Global = -1) then
     NewAdditional.ReplyNext:=0
    else
     NewAdditional.ReplyNext:=Message^.Next^.Global;

    Update:=Update or (NewAdditional.ReplyNext <> PAdditionalBlock(Message^.Additional)^.ReplyNext);

    if Update then
     begin
      IndexStream^.Seek(Message^.No * SizeOf(Index));
      IndexStream^.Read(Index, SizeOf(Index));

      if IndexStream^.Status = stOk then
       begin
        HeaderStream^.Seek(Index.HeaderOffset + 24);
        HeaderStream^.Write(NewAdditional, SizeOf(NewAdditional));

        if HeaderStream^.Status <> stOk then
         begin
          Error('unable to set replyinfo at ' + HexL(Index.HeaderOffset) + ', rc=' + Long2Str(HeaderStream^.Status));

          HeaderStream^.Reset;
         end
        else
         Errors:=0;
       end
      else
       begin
        Error('unable to read index entry #' + Long2Str(Message^.No) + ' at ' + HexL(Message^.No * SizeOf(Index)) +
         ', rc=' + Long2Str(IndexStream^.Status));

        IndexStream^.Reset;
       end;
     end;

    if Errors > 10 then
     begin
      Block.Did:=False;

      Break;
     end;
   end;

  Inc(BaseHeader.ModifyCounter);

  if not WriteBaseHeader(rc) then
   Error(rc);
 end;

function TJamMessageBase.ExtendedOpened(const Operation: Longint; var Data): Boolean;
 var
  HighWater: Longint absolute Data;
  Attributes: Longint absolute Data;
  LastRead: Longint absolute Data;
  rc: String;
 begin
  if Operation = eooGetHighWater then
   begin
    HighWater:=BaseHeader.HighWater;

    ExtendedOpened:=True;
   end else
  if Operation = eooSetHighWater then
   if Lock then
    begin
     if ReadBaseHeader(rc) then
      begin
       BaseHeader.Highwater:=HighWater;

       ExtendedOpened:=WriteBaseHeader(rc);
      end
     else
      ExtendedOpened:=False;

     Unlock;
    end
   else
    ExtendedOpened:=False else
  if Operation = eooGetLastRead then ExtendedOpened:=GetLastRead(LastRead) else
  if Operation = eooSetLastRead then ExtendedOpened:=SetLastRead(LastRead) else
   ExtendedOpened:=inherited ExtendedOpened(Operation, Data);
 end;

function TJamMessageBase.GetLastRead(var LastRead: Longint): Boolean;
 var
  UserName: String;
  NAMECRC, Countdown: Longint;
  Data: TJamLastRead;
  Stream: PStream;
 begin
  jt.core.GetMainSysop(UserName);

  StLocaseEx(UserName);

  NAMECRC:=StringCRC32(UserName, -1);

  GetLastRead:=False;

  Stream:=New(PDosStreamEx, Init(Path^ + 'jlr', stOpen));

  if Stream^.Status = stOk then
   begin
    Countdown:=Stream^.GetSize div SizeOf(Data);

    while Countdown > 0 do
     begin
      Stream^.Read(Data, SizeOf(Data));

      if Data.NAMECRC = NAMECRC then
       begin
        LastRead:=Data.LastRead;

        GetLastRead:=True;

        Break;
       end;

      Dec(Countdown);
     end;
   end;

  Dispose(Stream, Done);
 end;

function TJamMessageBase.SetLastRead(var LastRead: Longint): Boolean;
 var
  UserName: String;
  NAMECRC, Countdown, MaxUserNumber: Longint;
  Data: TJamLastRead;
  Stream: PDosStreamEx;
  Found: Boolean;
 begin
  jt.core.GetMainSysop(UserName);

  StLocaseEx(UserName);

  NAMECRC:=StringCRC32(UserName, -1);

  Stream:=New(PDosStreamEx, Init(Path^ + 'jlr', stOpen or stDenyAll));

  if Stream^.Status <> stOk then
   begin
    Dispose(Stream, Done);

    Stream:=New(PDosStreamEx, Init(Path^ + 'jlr', stCreate or stDenyAll));
   end;

  if Stream^.Status = stOk then
   begin
    Found:=False;

    MaxUserNumber:=-1;

    Countdown:=Stream^.GetSize div SizeOf(Data);

    while Countdown > 0 do
     begin
      Stream^.Read(Data, SizeOf(Data));

      if Data.UserNumber > MaxUserNumber then
       MaxUserNumber:=Data.UserNumber;

      if Data.NAMECRC = NAMECRC then
       begin
        Data.LastRead:=LastRead;

        Stream^.Seek(Stream^.GetPos - SizeOf(Data));

        Found:=True;

        Break;
       end;

      Dec(Countdown);
     end;

    if not Found then
     begin
      Data.NAMECRC:=NAMECRC;
      Data.UserNumber:=MaxUserNumber + 1;
      Data.LastRead:=LastRead;
      Data.HighRead:=LastRead;
     end;

    Stream^.Write(Data, SizeOf(Data));
   end;

  SetLastRead:=Stream^.Status = stOk;

  Dispose(Stream, Done);
 end;

end.
