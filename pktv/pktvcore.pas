unit PKTVcore;

interface
uses
     Packet,
     PacketV2,

     Dos,

     Views,

     skCommon,
     skMHL,

     RStream,

     Drivers,
     Objects,

     Wizard;

type
 TSettings = record
  AutoZoom: Boolean;
  Kludges: Boolean;
  Brief: Boolean;
  Messages: Boolean;
  UseSingle: Boolean;
 end;

const
 Settings: TSettings = (
  AutoZoom: False;
  Kludges: False;
  Brief: True;
  Messages: True;
  UseSingle: True
 );

 OutOfMemory: Boolean = False;
 SingleMode: Boolean = False;
 OpenedBundles: Integer = 0;

const
 Version        = '1.02';

 VersionIDchar  : array[1..4] of Char = 'RAN]';

 cmDisabled                             = 100;
 cmMessagesAdd                          = 110;
 cmMessagesPopup                        = 111;
 cmMessagesReplace                      = 112;
 cmQueryNumber                          = 120;
 cmQueryFName                           = 121;
 cmListFocused                          = 130;
 cmSwitchList                           = 131;
 cmSwitchViewer                         = 132;
 cmSwitchEditor                         = 133;
 cmToggleKludges                        = 134;
 cmPrevMessage                          = 135;
 cmNextMessage                          = 136;
 cmSeekMessage                          = 137;
 cmExitEditor                           = 138;
 cmExitEditorAndSave                    = 139;
 cmEditMessageHeader                    = 140;
 cmExitMessageHeaderEditor              = 141;
 cmExitMessageHeaderEditorAndSave       = 142;
 cmMessageHeaderRespondMe               = 143;
 cmMessageHeaderStore                   = 144;
 cmMessageHeaderCheckValidity           = 145;
 cmPacketHeaderEditor                   = 146;
 cmPacketHeaderEditItem                 = 147;
 cmSaveBundle                           = 148;
 cmToggleMessage                        = 149;
 cmKillMessages                         = 150;
 cmCreateMessage                        = 151;
 cmCopyMessages                         = 152;
 cmMoveMessages                         = 153;
 cmTransferMessage                      = 154;
 cmTransferComplete                     = 155;
 cmOutOfMemoryStateChanged              = 156;
 cmQueryRect                            = 157;
 cmStoreOptions                         = 158;
 cmQueryOptionsFName                    = 159;
 cmASCIIChart                           = 160;
 cmChartUpdate                          = 161;
 cmOptions                              = 162;
 cmHelpAbout                            = 163;
 cmCheckSingleMode                      = 164;
 cmCloseSingle                          = 165;
 cmColors                               = 166;
 cmApplyOptions                         = 167;
 cmToggleMessages                       = 168;
 cmWindowList                           = 169;
 cmHelpPKTVHistory                      = 170;
 cmSetPrefix                            = 171;

var
 VersionID: Longint absolute VersionIDchar;

const
 faPrivate           = $0001;
 faCrash             = $0002;
 faReceived          = $0004;
 faSent              = $0008;
 faAttach            = $0010;
 faTransit           = $0020;
 faOrphan            = $0040;
 faKill              = $0080;
 faLocal             = $0100;
 faHold              = $0200;
 faUnused            = $0400;
 faFRq               = $0800;
 faRRq               = $1000;
 faRRc               = $2000;
 faARq               = $4000;
 faURq               = $8000;

type
 PBundleMessages = ^TBundleMessages;
 TBundleMessages = object(TObject)
  procedure Display(const S: String); virtual;
  procedure Popup; virtual;
 end;

 PBundleMessage = ^TBundleMessage;
 TBundleMessage = object(TObject)
  MessageDate: TMessageBaseDateTime;
  MessageTo, MessageFrom, MessageSubject, MessageArea: PString;
  MessageFromAddress, MessageToAddress: TAddress;
  MessageText: PRamStream;
  OrigNet, OrigNode, DestNet, DestNode, Attribute, Cost: System.Word;

  constructor Init;
  constructor Import(const AMessage: PMessage);
  constructor Clone(const Source: PBundleMessage);
  destructor Done; virtual;
 public
  function GetMessageArea: String;
  function Export: PMessage;
 end;

 PBundle = ^TBundle;
 TBundle = object(TCollection)
  FName: String;
  Messages: PBundleMessages;
  Stream: PStream;
  Packet: PPacketV2;
  Partially, Changed: Boolean;

  constructor Init(const AFName: String; const AMessages: PBundleMessages; const Create: Boolean);
  function Save(var RC: String): Boolean;
  destructor Done; virtual;
 end;

implementation
uses
     PKTVterm;

{ TBundleMessages }

procedure TBundleMessages.Display(const S: String);
 begin
  PrintStr(S + #13#10);
 end;

procedure TBundleMessages.Popup;
 begin
 end;

{ TBundleMessage }

constructor TBundleMessage.Init;
 begin
  inherited Init;

  MessageText:=New(PRamStream, Init);

  GetCurrentMessageBaseDateTime(MessageDate);

  MessageFrom:=NewStr('Sysop');
  MessageTo:=NewStr('Another Sysop');
  MessageSubject:=NewStr('new message');
 end;

constructor TBundleMessage.Import(const AMessage: PMessage);
 procedure MapAttribute(const pkt, mhl: Longint);
  begin
   if AMessage^.Attribute and pkt <> 0 then
    Attribute:=Attribute or mhl;
  end;
 begin
  inherited Init;

  Attribute:=0;

  MapAttribute(faPrivate, maPrivate);
  MapAttribute(faCrash, maCrash);
  MapAttribute(faReceived, maReceived);
  MapAttribute(faAttach, maAttach);
  MapAttribute(faTransit, maTransit);
  MapAttribute(faOrphan, maOrphan);
  MapAttribute(faKill, maKill);
  MapAttribute(faHold, maHold);
  MapAttribute(faFRq, maFRq);
  MapAttribute(faRRq, maRRq);
  MapAttribute(faRRc, maRRc);
  MapAttribute(faARq, maARq);
  MapAttribute(faURq, maURq);
  MapAttribute(faSent, maSent);
  MapAttribute(faLocal, maLocal);

  MessageDate:=AMessage^.MessageDate;

  MessageTo:=NewStr(GetPString(AMessage^.MessageTo));
  MessageFrom:=NewStr(GetPString(AMessage^.MessageFrom));
  MessageSubject:=NewStr(GetPString(AMessage^.MessageSubject));
  MessageArea:=NewStr(GetPString(AMessage^.MessageArea));

  MessageText:=AMessage^.MessageText;

  OrigNode:=AMessage^.OrigNode;
  OrigNet:=AMessage^.OrigNet;
  DestNode:=AMessage^.DestNode;
  DestNet:=AMessage^.DestNet;
  Cost:=AMessage^.Cost;

  AMessage^.MessageText:=New(PRamStream, Init);
 end;

constructor TBundleMessage.Clone(const Source: PBundleMessage);
 begin
  inherited Init;

  MessageDate:=Source^.MessageDate;

  MessageTo:=NewStr(GetPString(Source^.MessageTo));
  MessageFrom:=NewStr(GetPString(Source^.MessageFrom));
  MessageSubject:=NewStr(GetPString(Source^.MessageSubject));
  MessageArea:=NewStr(GetPString(Source^.MessageArea));

  MessageFromAddress:=Source^.MessageFromAddress;
  MessageToAddress:=Source^.MessageToAddress;

  MessageText:=New(PRamStream, Init);

  Source^.MessageText^.Seek(0);

  MessageText^.CopyFrom(Source^.MessageText^, Source^.MessageText^.GetSize);

  OrigNet:=Source^.OrigNet;
  OrigNode:=Source^.OrigNode;
  DestNet:=Source^.DestNet;
  DestNode:=Source^.DestNode;
  Attribute:=Source^.Attribute;
  Cost:=Source^.Cost;
 end;

destructor TBundleMessage.Done;
 begin
  Dispose(MessageText, Done);

  DisposeStr(MessageArea);
  DisposeStr(MessageSubject);
  DisposeStr(MessageFrom);
  DisposeStr(MessageTo);

  inherited Done;
 end;

{ private methods }

function TBundleMessage.GetMessageArea: String;
 begin
  if MessageArea = nil then
   GetMessageArea:='NETMAIL'
  else
   GetMessageArea:=MessageArea^;
 end;

function TBundleMessage.Export: PMessage;
 var
  msg: PMessage;
 procedure MapAttribute(const pkt, mhl: Longint);
  begin
   if Attribute and mhl <> 0 then
    msg^.Attribute:=msg^.Attribute or pkt;
  end;
 begin
  msg:=New(PMessage, Init);

  MapAttribute(faPrivate, maPrivate);
  MapAttribute(faCrash, maCrash);
  MapAttribute(faReceived, maReceived);
  MapAttribute(faAttach, maAttach);
  MapAttribute(faTransit, maTransit);
  MapAttribute(faOrphan, maOrphan);
  MapAttribute(faKill, maKill);
  MapAttribute(faHold, maHold);
  MapAttribute(faFRq, maFRq);
  MapAttribute(faRRq, maRRq);
  MapAttribute(faRRc, maRRc);
  MapAttribute(faARq, maARq);
  MapAttribute(faURq, maURq);
  MapAttribute(faSent, maSent);
  MapAttribute(faLocal, maLocal);

  msg^.MessageDate:=MessageDate;

  msg^.MessageTo:=NewStr(GetPString(MessageTo));
  msg^.MessageFrom:=NewStr(GetPString(MessageFrom));
  msg^.MessageSubject:=NewStr(GetPString(MessageSubject));
  msg^.MessageArea:=NewStr(GetPString(MessageArea));

  msg^.OrigNode:=OrigNode;
  msg^.OrigNet:=OrigNet;
  msg^.DestNode:=DestNode;
  msg^.DestNet:=DestNet;
  msg^.Cost:=Cost;

  MessageText^.Seek(0);

  msg^.MessageText^.CopyFrom(MessageText^, MessageText^.GetSize);

  Export:=msg;
 end;

{ TBundle }

constructor TBundle.Init(const AFName: String; const AMessages: PBundleMessages; const Create: Boolean);
 var
  rc, Offset: Longint;
  Message: PMessage;
  FromAddress, ToAddress: TAddress;
  Password: String;
 const
  Zero: TAddress = (Zone: 0; Net: 0; Node: 0; Point: 0);
 begin
  inherited Init($0, $10);

  FName:=AFName;

  Messages:=AMessages;

  Messages^.Display('');

  Messages^.Display(AFName);

  if Create then
   Stream:=New(PBufStream, Init(AFName, stCreate, 2048))
  else
   Stream:=New(PBufStream, Init(AFName, stOpen, 2048));

  if Stream = nil then
   begin
    Messages^.Display('Unable to create stream.');

    Messages^.Popup;

    Fail;
   end;

  if MemAvail < Round(Stream^.GetSize * 1.5) then
   begin
    Messages^.Display('Not enough memory to load ' + JustFileName(AFName));

    Messages^.Popup;

    Fail;
   end;

  if Stream^.Status <> stOk then
   begin
    Messages^.Display('Unable to open ' + AFName + ', code ' + Long2Str(Stream^.Status));

    Dispose(Stream, Done);

    Messages^.Popup;

    Fail;
   end;

  if Create then
   Packet:=New(PPacketV2, Create(Stream, rc, Zero, Zero, '', 0))
  else
   Packet:=New(PPacketV2, Open(Stream, rc));

  if Packet = nil then
   begin
    Messages^.Display(PacketError(rc, Stream));

    Dispose(Stream, Done);

    Messages^.Popup;

    Fail;
   end;

  if rc <> spOk then
   begin
    Messages^.Display(PacketError(rc, Stream));

    Dispose(Packet, Done);
    Dispose(Stream, Done);

    Messages^.Popup;

    Fail;
   end;

  Partially:=False;

  Changed:=Create;

  if Create then
   Messages^.Display('created new packet')
  else
   begin
    repeat
     Offset:=Stream^.GetPos;

     Message:=Packet^.GetMessage(rc);

     if Message <> nil then
      Messages^.Display(' ..msg#' + Long2Str(Count + 1) + ' at ' + HexL(Offset) + 'h');

     if rc <> spOk then
      begin
       Messages^.Display('Unable to read msg#' + Long2Str(Count + 1) + ': ' + PacketError(rc, Stream));

       Messages^.Display('Loaded partially.');

       Messages^.Popup;

       Partially:=True;

       Break;
      end;

     if Message = nil then
      Break;

     Insert(New(PBundleMessage, Import(Message)));

     Dispose(Message, Done);
    until False;

    if Count = 0 then
     Messages^.Display('empty packet')
    else
     Messages^.Display(Long2Str(Count) + ' msg(s) read');

    Packet^.GetFromAddress(FromAddress);
    Packet^.GetToAddress(ToAddress);
    Packet^.GetPassword(Password);

    Messages^.Display(JustFileName(FName) + ': ' + AddressToStrEx(FromAddress) +
                      ' -> ' + AddressToStrEx(ToAddress) + ', "' + Password + '"');
   end;
 end;

function TBundle.Save(var RC: String): Boolean;
 var
  prc: Longint;
 function WriteMessage(const Message: PBundleMessage): Boolean; far;
  var
   msg: PMessage;
  begin
   WriteMessage:=False;

   msg:=Message^.Export;

   Messages^.Display(' >>msg#' + Long2Str(IndexOf(Message) + 1) + ' at ' + HexL(Stream^.GetPos) + 'h');

   Packet^.PutMessage(msg, prc);

   Dispose(msg, Done);

   if prc <> spOk then
    begin
     WriteMessage:=True;

     RC:=PacketError(prc, Stream);

     Messages^.Display(RC);

     Messages^.Popup;
    end;
  end;
 const
  Jersey: TAddress = (Zone: 666; Net: 666; Node: 666; Point: 666);
 var
  Header: TPacketV2Header;
 begin
  Save:=False;

  Messages^.Display('Applying changes to ' + FName);

  Header:=Packet^.Header;

  Dispose(Packet, Done);
  Dispose(Stream, Done);

  Stream:=New(PBufStream, Init(FName, stCreate, 2048));
  Packet:=New(PPacketV2, Create(Stream, prc, Jersey, Jersey, '$NPD2000', 0));

  if prc <> spOk then
   begin
    RC:=PacketError(prc, Stream);

    Messages^.Display(RC);

    Messages^.Popup;

    Exit;
   end;

  Stream^.Seek(0);

  Stream^.Write(Header, SizeOf(Header));

  Packet^.Header:=Header;

  Stream^.Seek(Stream^.GetSize);

  if FirstThat(@WriteMessage) = nil then
   begin
    Save:=True;

    Changed:=False;

    Messages^.Display('Well done, ' + Long2StrFmt(Count) + ' message(s), ' +
     Long2StrFmt(Stream^.GetSize + 2) + ' bytes');
   end
  else
   Save:=False;

  Stream^.Flush;
 end;

destructor TBundle.Done;
 begin
  Dispose(Packet, Done);
  Dispose(Stream, Done);

  inherited Done;
 end;

end.