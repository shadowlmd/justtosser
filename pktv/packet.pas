unit Packet;

{ base packet interface for JT

  (q) by sk // [rAN], 1999-2000.
}

interface
uses
     Objects,

     Wizard,

     RStream,

     skCommon;

const
 spOk                = $00000000;
 spStreamError       = $00000001;
 spUnknownID         = $00000002;
 spStringError       = $00000003;
 spBodyError         = $00000004;
 spOutOfMemory       = $00000005;
 spInvalidFormat     = $00000006;
 spY2kPossible       = $00000007;

 PacketStreamBuffer  = $4000;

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
 faFRq               = $0800;
 faRRq               = $1000;
 faRRc               = $2000;
 faARq               = $4000;
 faURq               = $8000;

 AttributesMap: array[1..15, 1..2] of Longint = (
                       (faPrivate,  maPrivate),
                       (faCrash,    maCrash),
                       (faReceived, maReceived),
                       (faSent,     maSent),
                       (faAttach,   maAttach),
                       (faTransit,  maTransit),
                       (faOrphan,   maOrphan),
                       (faKill,     maKill),
                       (faLocal,    maLocal),
                       (faHold,     maHold),
                       (faFRq,      maFRq),
                       (faRRq,      maRRq),
                       (faRRc,      maRRc),
                       (faARq,      maARq),
                       (faURq,      maURq));

type
 PMessage = ^TMessage;
 TMessage = object(TObject)
  MessageText: PRamStream;
  MessageDate: TMessageBaseDateTime;
  MessageTo, MessageFrom, MessageSubject, MessageArea: PString;
  OrigNode, DestNode, OrigNet, DestNet, Attribute, Cost: System.Word;
  constructor Init;
  function GetDescription: String; virtual;
  destructor Done; virtual;
 end;

 PPacket = ^TPacket;
 TPacket = object(TObject)
  Stream: PStream;
  Mode: (pmOpen, pmCreate, pmAppend);

  constructor Open(const AStream: PStream; var rc: Longint);
  constructor Create(const AStream: PStream; var rc: Longint);
  constructor Append(const AStream: PStream; var rc: Longint);
  function GetMessage(var rc: Longint): PMessage; virtual;
  procedure PutMessage(const msg: PMessage; var rc: Longint); virtual;

  procedure GetFromAddress(var Address: TAddress); virtual;
  procedure GetToAddress(var Address: TAddress); virtual;
  procedure GetPassword(var Password: String); virtual;
  function GetFlags: Longint; virtual;
 end;

function PacketError(const rc: Longint; const Stream: PStream): String;

implementation

{ TMessage }

constructor TMessage.Init;
 begin
  inherited Init;

  MessageText:=New(PRamStream, Init);

  MessageTo:=nil;
  MessageFrom:=nil;
  MessageSubject:=nil;
  MessageArea:=nil;
 end;

function TMessage.GetDescription: String;
 var
  S: String;
 begin
  if MessageArea = nil then
   S:='NETMAIL'
  else
   S:=MessageArea^;

  GetDescription:=Concat(S, ', "', GetPString(MessageFrom), '" -> "', GetPString(MessageTo), '"');
 end;

destructor TMessage.Done;
 begin
  DisposeStr(MessageArea);
  DisposeStr(MessageSubject);
  DisposeStr(MessageFrom);
  DisposeStr(MessageTo);

  Dispose(MessageText, Done);

  inherited Done;
 end;

{ TPacket }

constructor TPacket.Open(const AStream: PStream; var rc: Longint);
 begin
  inherited Init;

  Stream:=AStream;

  Mode:=pmOpen;

  rc:=spOk;
 end;

constructor TPacket.Create(const AStream: PStream; var rc: Longint);
 begin
  inherited Init;

  Stream:=AStream;

  Mode:=pmCreate;

  rc:=spOk;
 end;

constructor TPacket.Append(const AStream: PStream; var rc: Longint);
 begin
  inherited Init;

  Stream:=AStream;

  Mode:=pmAppend;

  rc:=spOk;
 end;

function TPacket.GetMessage(var rc: Longint): PMessage;
 begin
  Abstract;
 end;

procedure TPacket.PutMessage(const msg: PMessage; var rc: Longint);
 begin
  Abstract;
 end;

procedure TPacket.GetFromAddress(var Address: TAddress);
 begin
 end;

procedure TPacket.GetToAddress(var Address: TAddress);
 begin
 end;

procedure TPacket.GetPassword(var Password: String);
 begin
 end;

function TPacket.GetFlags: Longint;
 begin
 end;

{ PacketError }

function PacketError(const rc: Longint; const Stream: PStream): String;
 function StreamGetPos: Longint;
  begin
   Stream^.Reset;

   StreamGetPos:=Stream^.GetPos;
  end;
 begin
  case rc of
   spStreamError: PacketError:='stream error ' + Long2Str(Stream^.Status) + ' near offset ' + Long2Str(StreamGetPos);
   spUnknownID: PacketError:='unknown id near offset ' + Long2Str(StreamGetPos) + ' (probably grunged packet?)';
   spStringError: PacketError:='string error near offset ' + Long2Str(StreamGetPos) + ' (probably grunged packet?)';
   spBodyError: PacketError:='unable to locate end of msgbody near offset ' + Long2Str(StreamGetPos);
   spOutOfMemory: PacketError:='out of memory appeared near offset ' + Long2Str(StreamGetPos);
   spInvalidFormat: PacketError:='invalid format of packet near offset ' + Long2Str(StreamGetPos);
   spY2kPossible: PacketError:='grunged packet, possible Y2k incompatibility near offset ' + Long2Str(StreamGetPos);
  else
   if Stream^.Status <> stOk then
    PacketError:='stream error ' + Long2Str(Stream^.Status) + ' near offset ' + Long2Str(StreamGetPos)
   else
    PacketError:='no error';
  end;
 end;

end.
