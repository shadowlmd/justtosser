unit oml;

interface
uses
     Objects,

     Wizard,

     Storage,
     Debug,

     jtMHLcmn,
     jtMSG,

     PlugSIDE,
     Plugins,

     Formats;

type
 POutboundMode = ^TOutboundMode;
 TOutboundMode = object(TObject)
  Name: PString;
  Plugin: PPlugin;
  Storage: PStorage;

  constructor Init(const AName: String; const APlugin: Pointer);
  destructor Done; virtual;
 end;

 POutboundModes = ^TOutboundModes;
 TOutboundModes = object(TSortedCollection)
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 public
  function Register(const Name: String; const Plugin: Pointer): Pointer;
  function Lookup(const Name: String): POutboundMode;
 end;

 POutboundModeSession = ^TOutboundModeSession;

 POutboundModeLink = ^TOutboundModeLink;
 TOutboundModeLink = object(TObject)
  om: POutboundMode;
  id: PString;
  Hash: System.Integer;
  Storage: PStorage;

  constructor Init(const Aid: String; var rc: String);
  destructor DoneNormal; virtual;
  destructor Done; virtual;
 public
  function CreateSession(const FromAddress, ToAddress: TAddress; const Password: String): POutboundModeSession;
 private
  function Parse(const Aid: String; var rc: String): Boolean;
 end;

 POutboundModeLinks = ^TOutboundModeLinks;
 TOutboundModeLinks = object(TSortedCollection)
  constructor Init;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  procedure FreeItem(Item: Pointer); virtual;
 end;

 POutboundModeLinkHash = ^TOutboundModeLinkHash;
 TOutboundModeLinkHash = object(TObject)
  Hash: System.Integer;
  id: PString;

  constructor Init(const AHash: System.Integer; const Aid: String);
  constructor Load(var S: TStream);
  procedure Store(var S: TStream); virtual;
  destructor Done; virtual;
 end;

 POutboundModeLinkHashes = ^TOutboundModeLinkHashes;
 TOutboundModeLinkHashes = object(TSortedCollection)
  constructor Load(var S: TStream);
  procedure Store(var S: TStream); virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Key: Pointer): Pointer; virtual;
  function LookupHash(const id: String): System.Integer;
 end;

 TOutboundModeSession = object(TObject)
  oml: POutboundModeLink;
  Storage: PStorage;
  Session: Pointer;
  FromAddress, ToAddress: TAddress;
  Password: String;

  constructor Init(const Aoml: POutboundModeLink; const AFromAddress, AToAddress: TAddress; const APassword: String);
  destructor Done; virtual;
 public
  function GetBusy: Boolean; virtual;
  function SetBusy(const Busy: Boolean): Boolean; virtual;
  function ExportMessage(const msg: PMessage): Boolean; virtual;
 end;

 PSeenby = ^TSeenby;
 TSeenby = object(TSortedCollection)
  constructor Clone(const Source: PSeenby);
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  procedure FreeItem(Item: Pointer); virtual;
  function Lookup(const TechInfo: TTechInfo): PTechInfo;
  function GetSize: Longint;
 end;

 PPath = ^TPath;
 TPath = object(TCollection)
  constructor Clone(const Source: PPath);
  procedure FreeItem(Item: Pointer); virtual;
  function Lookup(const TechInfo: TTechInfo): PTechInfo;
  function GetSize: Longint;
 end;

const
 OutboundModes                  : POutboundModes                = nil;
 OutboundModeLinks              : POutboundModeLinks            = nil;
 OutboundModeLinkHashes         : POutboundModeLinkHashes       = nil;

 OutboundModeLinkHashesResource = 'OutboundModeLinkHashes';

procedure omlInit;
procedure omlInitSecond;
procedure omlDone;

implementation
uses
     HostAPI,

     Cfg,

     RStream;

{ TOutboundMode }

constructor TOutboundMode.Init(const AName: String; const APlugin: Pointer);
 begin
  inherited Init;

  Name:=NewStr(AName);
  Plugin:=APlugin;
  Storage:=New(PStorage, Init($0, $10));
 end;

destructor TOutboundMode.Done;
 begin
  Dispose(Storage, Done);
  DisposeStr(Name);

  inherited Done;
 end;

{ TOutboundModes }

function TOutboundModes.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PString absolute Key1;
  K2: PString absolute Key2;
 begin
  if K1^ < K2^ then Compare:=-1 else
  if K1^ > K2^ then Compare:=1 else
   Compare:=0;
 end;

function TOutboundModes.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=POutboundMode(Item)^.Name;
 end;

{ public methods }

function TOutboundModes.Register(const Name: String; const Plugin: Pointer): Pointer;
 var
  Index: xInteger;
  Mode: POutboundMode;
 begin
  if (Name = '') or Search(@Name, Index) then
   Register:=nil
  else
   begin
    Mode:=New(POutboundMode, Init(Name, Plugin));

    Insert(Mode);

    Register:=Mode;
   end;
 end;

function TOutboundModes.Lookup(const Name: String): POutboundMode;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Lookup:=At(Index)
  else
   Lookup:=nil;
 end;

{ TOutboundModeLink }

constructor TOutboundModeLink.Init(const Aid: String; var rc: String);
 begin
  inherited Init;

  id:=NewStr(Aid);
  Hash:=OutboundModeLinkHashes^.LookupHash(Aid);

  Storage:=New(PStorage, Init($0, $10));

  if not Parse(Aid, rc) then
   begin
    Done;

    Fail;
   end;

  OutboundModeLinks^.Insert(@Self);
 end;

destructor TOutboundModeLink.DoneNormal;
 begin
  Dispose(Storage, Done);
  DisposeStr(id);

  inherited Done;
 end;

destructor TOutboundModeLink.Done;
 begin
  OutboundModeLinks^.Delete(@Self);

  DoneNormal;
 end;

{ public methods }

function TOutboundModeLink.CreateSession(const FromAddress, ToAddress: TAddress; const Password: String): POutboundModeSession;
 begin
  CreateSession:=New(POutboundModeSession, Init(@Self, FromAddress, ToAddress, Password));
 end;

{ private methods }

function TOutboundModeLink.Parse(const Aid: String; var rc: String): Boolean;
 var
  Block: TomlParseBlock;
  Anchor: Byte;
 begin
  Anchor:=Pos(':', Aid);

  if Anchor = 0 then
   Anchor:=Length(Aid) + 1;

  om:=OutboundModes^.Lookup(Copy(Aid, 1, Anchor - 1));

  if om = nil then
   begin
    rc:='unknown outbound mode "' + Copy(Aid, 1, Anchor - 1) + '"';

    Parse:=False;

    Exit;
   end;

  Block.Done:=False;
  Block.om:=om;
  Block.oml:=@Self;
  Block.id:=Copy(Aid, Anchor + 1, 255);
  Block.rc:='unhandled jtpcomlParse';
  Block.st:=Storage;

  om^.Plugin^.PluginHandleCommand(jtpcomlParse, Longint(@Block));

  if Block.Done then
   Parse:=True
  else
   begin
    rc:=Block.rc;

    Parse:=False;
   end;
 end;

{ TOutboundModeLinks }

constructor TOutboundModeLinks.Init;
 begin
  inherited Init($10, $10);

  Duplicates:=True;
 end;

function TOutboundModeLinks.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: Longint absolute Key1;
  K2: Longint absolute Key2;
 begin
  Compare:=CompareLongint(K1, K2);
 
{
  if K1 < K2 then Compare:=-1 else
  if K1 > K2 then Compare:=1 else
   Compare:=0;
}
 end;

function TOutboundModeLinks.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Pointer(POutboundModeLink(Item)^.Hash);
 end;

procedure TOutboundModeLinks.FreeItem(Item: Pointer);
 begin
  Dispose(POutboundModeLink(Item), DoneNormal);
 end;

{ TOutboundModeLinkHash }

constructor TOutboundModeLinkHash.Init(const AHash: System.Integer; const Aid: String);
 begin
  inherited Init;

  Hash:=AHash;
  id:=NewStr(Aid);
 end;

constructor TOutboundModeLinkHash.Load(var S: TStream);
 begin
  S.Read(Hash, SizeOf(Hash));

  id:=S.ReadStr;
 end;

procedure TOutboundModeLinkHash.Store(var S: TStream);
 begin
  S.Write(Hash, SizeOf(Hash));

  S.WriteStr(id);
 end;

destructor TOutboundModeLinkHash.Done;
 begin
  DisposeStr(id);

  inherited Done;
 end;

{ TOutboundModeLinkHashes }

constructor TOutboundModeLinkHashes.Load(var S: TStream);
 var
  Countdown: Longint;
 begin
  S.Read(Countdown, SizeOf(Countdown));

  inherited Init(Countdown or $10, $10);

  while Countdown <> 0 do
   begin
    Insert(New(POutboundModeLinkHash, Load(S)));

    Dec(Countdown);
   end;
 end;

procedure TOutboundModeLinkHashes.Store(var S: TStream);
 var
  Countup: Longint;
 procedure StoreHash(const Hash: POutboundModeLinkHash); far;
  begin
   Hash^.Store(S);
  end;
 begin
  Countup:=Count;

  S.Write(Countup, SizeOf(Countup));

  ForEach(@StoreHash);
 end;

function TOutboundModeLinkHashes.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PString absolute Key1;
  K2: PString absolute Key2;
 begin
  if K1^ < K2^ then Compare:=-1 else
  if K1^ > K2^ then Compare:=1 else
   Compare:=0;
 end;

function TOutboundModeLinkHashes.KeyOf(Key: Pointer): Pointer;
 begin
  KeyOf:=POutboundModeLinkHash(Key)^.id;
 end;

function TOutboundModeLinkHashes.LookupHash(const id: String): System.Integer;
 var
  Index, NewHash: xInteger;
 procedure CountNewHash(const Hash: POutboundModeLinkHash); far;
  begin
   if Hash^.Hash > NewHash then
    NewHash:=Hash^.Hash;
  end;
 begin
  if Search(@id, Index) then
   LookupHash:=POutboundModeLinkHash(At(Index))^.Hash
  else
   begin
    NewHash:=0;

    ForEach(@CountNewHash);

    Inc(NewHash);

    LookupHash:=NewHash;

    Insert(New(POutboundModeLinkHash, Init(NewHash, id)));
   end;
 end;

{ TOutboundModeSession }

constructor TOutboundModeSession.Init(const Aoml: POutboundModeLink; const AFromAddress, AToAddress: TAddress;
  const APassword: String);
 var
  Block: TomsInitBlock;
 begin
  inherited Init;

  oml:=Aoml;
  Storage:=New(PStorage, Init($10, $10));
  FromAddress:=AFromAddress;
  ToAddress:=AToAddress;
  Password:=APassword;

  Block.oml:=oml;
  Block.st:=Storage;
  Block.Session:=nil;
  Block.FromAddress:=FromAddress;
  Block.ToAddress:=ToAddress;
  Block.Password:=Password;
  Block.Done:=False;

  oml^.om^.Plugin^.PluginHandleCommand(jtpcomsInit, Longint(@Block));

  if not Block.Done then
   begin
    Dispose(Storage, Done);

    inherited Done;

    Fail;
   end;

  Session:=Block.Session;
 end;

destructor TOutboundModeSession.Done;
 var
  Block: TomsDoneBlock;
 begin
  Block.oml:=oml;
  Block.st:=Storage;
  Block.Session:=Session;

  oml^.om^.Plugin^.PluginHandleCommand(jtpcomsDone, Longint(@Block));

  Dispose(Storage, Done);

  inherited Done;
 end;

{ public methods }

function TOutboundModeSession.GetBusy: Boolean;
 var
  Block: TomsGetBusyBlock;
 begin
  Block.oml:=oml;
  Block.st:=Storage;
  Block.Session:=Session;
  Block.Busy:=False;

  oml^.om^.Plugin^.PluginHandleCommand(jtpcomsGetBusy, Longint(@Block));

  GetBusy:=Block.Busy;
 end;

function TOutboundModeSession.SetBusy(const Busy: Boolean): Boolean;
 var
  Block: TomsSetBusyBlock;
 begin
  Block.oml:=oml;
  Block.st:=Storage;
  Block.Session:=Session;
  Block.Busy:=Busy;
  Block.Done:=False;

  oml^.om^.Plugin^.PluginHandleCommand(jtpcomsSetBusy, Longint(@Block));

  SetBusy:=Block.Done;
 end;

function TOutboundModeSession.ExportMessage(const msg: PMessage): Boolean;
 var
  Block: TomsExportMessageBlock;
 begin
  Block.oml:=oml;
  Block.st:=Storage;
  Block.Session:=Session;
  Block.msg:=msg;
  Block.Done:=False;

  oml^.om^.Plugin^.PluginHandleCommand(jtpcomsExportMessage, Longint(@Block));

  ExportMessage:=Block.Done;
 end;

{ TSeenby }

constructor TSeenby.Clone(const Source: PSeenby);
 procedure Perform(const ATechInfo: PTechInfo); far;
  var
   BTechInfo: PTechInfo;
  begin
   New(BTechInfo);

   BTechInfo^:=ATechInfo^;

   Insert(BTechInfo);
  end;
 begin
  inherited Init(Source^.Count, $10);

  Source^.ForEach(@Perform);
 end;

function TSeenby.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PTechInfo absolute Key1;
  K2: PTechInfo absolute Key2;
 begin
  if K1^.Net < K2^.Net then Compare:=-1 else
  if K1^.Net > K2^.Net then Compare:=1 else
   if K1^.Node < K2^.Node then Compare:=-1 else
   if K1^.Node > K2^.Node then Compare:=1 else
    Compare:=0;
 end;

procedure TSeenby.FreeItem(Item: Pointer);
 begin
  Dispose(PTechInfo(Item));
 end;

function TSeenby.Lookup(const TechInfo: TTechInfo): PTechInfo;
 var
  Index: xInteger;
 begin
  if Search(@TechInfo, Index) then
   Lookup:=At(Index)
  else
   Lookup:=nil;
 end;

function TSeenby.GetSize: Longint;
 var
  Size, LineSize: Longint;
  PreviousNet: System.Integer;
 procedure Perform(const ti: PTechInfo); far;
  var
   tiSize: Byte;
  begin
   if ti^.Net = PreviousNet then
    tiSize:=1 + NumberWidth(ti^.Node)
   else
    begin
     tiSize:=2 + NumberWidth(ti^.Net) + NumberWidth(ti^.Node);

     PreviousNet:=ti^.Net;
    end;

   if LineSize + tiSize > 70 then
    begin
     Inc(Size, LineSize);

     LineSize:=8 + tiSize;
    end
   else
    if LineSize = 0 then
     Inc(LineSize, 8 + tiSize)
    else
     Inc(LineSize, tiSize);
  end;
 begin
  Size:=0;
  LineSize:=0;
  PreviousNet:=-1;

  ForEach(@Perform);

  Inc(Size, LineSize);

  GetSize:=Size;
 end;

{ TPath }

constructor TPath.Clone(const Source: PPath);
 procedure Perform(const ATechInfo: PTechInfo); far;
  var
   BTechInfo: PTechInfo;
  begin
   New(BTechInfo);

   BTechInfo^:=ATechInfo^;

   Insert(BTechInfo);
  end;
 begin
  inherited Init(Source^.Count, $10);

  Source^.ForEach(@Perform);
 end;

procedure TPath.FreeItem(Item: Pointer);
 begin
  Dispose(PTechInfo(Item));
 end;

function TPath.Lookup(const TechInfo: TTechInfo): PTechInfo;
 function DoLookup(const TI: PTechInfo): Boolean; far;
  begin
   DoLookup:=(TechInfo.Net = TI^.Net) and (TechInfo.Node = TI^.Node);
  end;
 begin
  Lookup:=FirstThat(@DoLookup);
 end;

function TPath.GetSize: Longint;
 var
  Size, LineSize: Longint;
  PreviousNet: System.Integer;
 procedure Perform(const ti: PTechInfo); far;
  var
   tiSize: Byte;
  begin
   if ti^.Net = PreviousNet then
    tiSize:=1 + NumberWidth(ti^.Node)
   else
    begin
     tiSize:=2 + NumberWidth(ti^.Net) + NumberWidth(ti^.Node);

     PreviousNet:=ti^.Net;
    end;

   if LineSize + tiSize > 70 then
    begin
     Inc(Size, LineSize);

     LineSize:=6 + tiSize;
    end
   else
    if LineSize = 0 then
     Inc(LineSize, 6 + tiSize)
    else
     Inc(LineSize, tiSize);
  end;
 begin
  Size:=0;
  LineSize:=0;
  PreviousNet:=-1;

  ForEach(@Perform);

  Inc(Size, LineSize);

  GetSize:=Size;
 end;

{ omlInit }

procedure omlInit;
 begin
  OutboundModes:=New(POutboundModes, Init($10, $10));
  OutboundModeLinks:=New(POutboundModeLinks, Init);
 end;

{ omlInitSecond }

procedure omlInitSecond;
 var
  Stream: PStream;
 begin
  dbgStartup('omlinitsecond');

  Stream:=New(PRamStream, Init);

  if Configuration.CommonResources^.Get(OutboundModeLinkHashesResource, Stream) then
   begin
    Stream^.Seek(0);

    OutboundModeLinkHashes:=New(POutboundModeLinkHashes, Load(Stream^));

    if OutboundModeLinkHashes = nil then
     OutboundModeLinkHashes:=New(POutboundModeLinkHashes, Init($10, $10));
   end
  else
   OutboundModeLinkHashes:=New(POutboundModeLinkHashes, Init($10, $10));

  Dispose(Stream, Done);
 end;

{ omlDone }

procedure omlDone;
 var
  Stream: PStream;
 begin
  Stream:=New(PRamStream, Init);

  OutboundModeLinkHashes^.Store(Stream^);

  Configuration.CommonResources^.Add(OutboundModeLinkHashesResource, Stream);

  Dispose(Stream, Done);

  Dispose(OutboundModeLinkHashes, Done);

  Dispose(OutboundModeLinks, Done);
  Dispose(OutboundModes, Done);
 end;

end.