unit Config;

{.$DEFINE DUMPAREALOCKUNLOCK}

interface
uses
     Objects,
     Drivers,

     Wizard,

     Storage,
     Compress,
     Plugins,

     PlugAPI,
     PlugSIDE,

     oml,

     jtMHLcmn,

     mb,
     mbAPI;

const
 fnAreas        : String = 'areas.ctl';
 fnAreasTemp    : String = 'areas.!!!';
 fnAreasOld     : String = 'areas.old';

 fnLinks        : String = 'links.ctl';
 fnLinksTemp    : String = 'links.!!!';
 fnLinksOld     : String = 'links.old';

 fnJT           : String = 'jt.ctl';

 laRead         = $00000001; { R }
 laWrite        = $00000002; { W }
 laPassive      = $00000004; { P }
 laUnsubscribed = $00000100; { U }

type
 { areas }

 PAreaLocks = ^TAreaLocks;
 TAreaLocks = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PArea = ^TArea;
 TArea = object(TObject)
  Format: TAreaFormat;
  Uplink: TAddress;

  Name: PString;
  Desc: PString;

  LastAccess: Longint;

  Killed: Boolean;
  KilledAt: Longint;

  Storage: PStorage;

  constructor Init(const AName: String);
  function Valid(var S: String): Boolean; virtual;
  destructor Done; virtual;
 public
  function Lock(var mb: Pointer; var rc: String): Boolean;
  procedure Unlock(var mb: Pointer);

  function Kill(var rc: String): Boolean;

  function Pack(var BeforePack, AfterPack: Longint; const Callback: TPackAreaCallback; const Param: Pointer): Boolean;
 public
  procedure SetName(const AName: String);
  procedure SetDesc(const ADesc: String);
  procedure GetAka(var Address: TAddress);
  function GetBaseType: TBaseType;
  function mbi: PMessageBaseInterface;
  procedure CloseIdle;
 private
  Aka: PAddress;
  Locks: PAreaLocks;
  Idle: Pointer;

  function PluginName(const Plugin: PPlugin): String;
 end;

 PAreas = ^TAreas;
 TAreas = object(TSortedCollection)
  Changed: Longint;

  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Seek(Name: String): PArea; virtual;
 public
  procedure MinimizeHandles(const Force: Boolean);
 end;

 PSortedAreas = ^TSortedAreas;
 TSortedAreas = object(TAreas)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

 PClonedAreas = ^TClonedAreas;
 TClonedAreas = object(TAreas)
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PToCloseAreas = ^TToCloseAreas;
 TToCloseAreas = object(TAreas)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

 { links }

 PLink = ^TLink;

 PLinkArea = ^TLinkArea;
 TLinkArea = object(TObject)
  Area: PArea;
  Owner: PLink;

  constructor Init(const AArea: PArea; const AFlags: Longint; const AOwner: PLink);
  constructor Clone(const ALinkArea: PLinkArea; const AOwner: PLink);
 public
  function IsReadable: Boolean;
  function IsWriteable: Boolean;
  function IsPassive: Boolean;
  function IsSubscribed: Boolean;
  procedure SetReadable(const Enable: Boolean);
  procedure SetWriteable(const Enable: Boolean);
  procedure SetPassive(const Enable: Boolean);
  procedure SetSubscribed(const Enable: Boolean);
  function GetFlags: Longint;
  function Meaningless: Boolean;
  function GetACS: String;
  function GetPureACS: String;
  function PerformCallback(const cbc: PCallbacks; const Command: Longint; const Value: Boolean): Boolean;
 public
  Flags: Longint;
 end;

 TLink = object(TSortedCollection)
  Address, Aka: TAddress;
  Archiver: PArchiver;
  MaxBundleSize: Longint;
  MaxPacketSize: Longint;

  Domain: PString;
  DomainOutbound: PString;
  MainZone: Longint;

  oml: POutboundModeLink;

  Storage: PStorage;

  constructor Init(const AAddress: TAddress);
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Valid(var S: String): Boolean; virtual;
  destructor Done; virtual;
 public
  InPassword, OutPassword: PString;

  function SeekArea(const Area: PArea): PLinkArea;
  function SubscribedTo(const Area: PArea): PLinkArea;

  function GetPassword(const LinkPassword: TLinkPassword; const DoHooks: Boolean): String;
  procedure SetPassword(const LinkPassword: TLinkPassword; const Value: String);

  function GetMaxBundleSize: Longint;
  function GetMaxPacketSize: Longint;
 private
  procedure MapPassword(const LinkPassword: TLinkPassword; var Password: PPString);
 end;

 PSortedLink = ^TSortedLink;
 TSortedLink = object(TLink)
  constructor Init(const Source: PLink);
  procedure FreeItem(Item: Pointer); virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 end;

 PLinks = ^TLinks;
 TLinks = object(TSortedCollection)
  Changed: Longint;

  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Seek(var Address: TAddress): PLink; virtual;
 end;

 PClonedLinks = ^TClonedLinks;
 TClonedLinks = object(TLinks)
  procedure FreeItem(Item: Pointer); virtual;
 end;

var
 Areas          : PAreas;
 Links          : PLinks;

 KilledAreas    : PAreas;

implementation
uses
     Linker,
     LinkerEx,

     Cfg,
     Common,
     Dispatch,

     Restrict,

     Callback,

     HostAPI,

     jtMTask;

{ mbiNew }

function mbiNew(const mbiSource: PMessageBaseInterface; const mbo: Pointer): Pointer;
 var
  Ambi: PMessageBaseInterface;
 begin
  New(Ambi);

  Ambi^:=mbiSource^;

  Ambi^.mbo:=mbo;

  mbiNew:=Ambi;
 end;

{ mbiDispose }

procedure mbiDispose(const mbi: PMessageBaseInterface);
 begin
  mbi^.Done(mbi^.mbo);

  Dispose(mbi);
 end;

{ TAreaLocks }

procedure TAreaLocks.FreeItem(Item: Pointer);
 begin
  mbiDispose(Item);
 end;

{ TArea }

constructor TArea.Init(const AName: String);
 begin
  inherited Init;

  Storage:=New(PStorage, Init($0, $10));

  Name:=NewStr(AName);

  Locks:=New(PAreaLocks, Init($10, $10));

  Idle:=nil;
 end;

function TArea.Valid(var S: String): Boolean;
 begin
  Valid:=False;

  if Name = nil then
   S:='undefined name'
  else
   if Killed then
    if KilledAt = 0 then
     S:='undefined killed udt'
    else
   else
    if Format.Style = asUndefined then
     S:='undefined style'
    else
     if (Format.Format <> afPassthrough) and (Format.Path = '') then
      S:='undefined path and not passthrough'
     else
      Valid:=True;
 end;

destructor TArea.Done;
 begin
  if Aka <> nil then
   Dispose(Aka);

  DisposeStr(Name);
  DisposeStr(Desc);

  Locks^.Delete(Idle);

  Dispose(Locks, Done);
  Dispose(Storage, Done);

  CloseIdle;

  inherited Done;
 end;

{ public methods }

function TArea.Lock(var mb: Pointer; var rc: String): Boolean;
 var
  Mode: (lmFirst, lmLast);
  mbo: Pointer;
 begin
  LastAccess:=Clock;

  if Killed then
   begin
    rc:='zed''s dead, baby';

    Lock:=False;

    Exit;
   end;

  if Idle <> nil then
   begin
    mb:=Idle;

    Locks^.Insert(mb);

    Idle:=nil;

    Lock:=True;

    {$IFDEF DUMPAREALOCKUNLOCK}
    LogWrite('~', 'areaLock(' + Name^ + '): idle ' + HexPtr(mb) + ', nl=' + Long2Str(Locks^.Count));
    {$ENDIF}

    Exit;
   end;

  Areas^.MinimizeHandles(False);

  Mode:=lmFirst;

  repeat
   if Format.Format = afPassthrough then
    begin
     rc:='passthrough bases could not be opened';

     Lock:=False;

     Exit;
    end
   else
    begin
     if mbi = nil then
      begin
       rc:='unknown area format';

       Lock:=False;

       Exit;
      end;

     mbo:=mbi^.Init(AddDot(Format.Path), True, GetBaseType, rc);
    end;

   if (mbo = nil) and (Mode = lmFirst) then
    begin
     MinimizeHandles;

     Mode:=lmLast;
    end;
  until (mbo <> nil) or (Mode = lmLast);

  if mbo = nil then
   begin
    Lock:=False;

    Exit;
   end;

  Inc(CurrentlyOpenedAreas);

  if CurrentlyOpenedAreas > PeakOpenedAreas then
   PeakOpenedAreas:=CurrentlyOpenedAreas;

  mb:=mbiNew(mbi, mbo);

  Locks^.Insert(mb);

  Lock:=True;

  {$IFDEF DUMPAREALOCKUNLOCK}
  LogWrite('~', 'areaLock(' + Name^ + '): new ' + HexPtr(mb) + ', nl=' + Long2Str(Locks^.Count));
  {$ENDIF}
 end;

procedure TArea.Unlock(var mb: Pointer);
 begin
  Locks^.Delete(mb);

  {$IFDEF DUMPAREALOCKUNLOCK}
  LogWrite('~', 'areaUnlock(' + Name^ + '): close ' + HexPtr(mb) + ', nl=' + Long2Str(Locks^.Count));
  {$ENDIF}

  if Locks^.Count = 0 then
   Idle:=mb
  else
   begin
    mbiDispose(mb);

    Dec(CurrentlyOpenedAreas);
   end;
 end;

function TArea.Kill(var rc: String): Boolean;
 var
  DateTime: TDateTime;
 procedure Unsubscribe(const Link: PLink); far;
  var
   LinkArea: Pointer;
  begin
   LinkArea:=Link^.SeekArea(@Self);

   if LinkArea <> nil then
    begin
     Link^.Free(LinkArea);

     jt.link.SetChanged(lcfChanged, 'kernel/areakill/unsub');
    end;
  end;
 var
  Used: Longint;
 begin
  Used:=Longint(Storage^.GetData('Used'));

  if Used <> 0 then
   begin
    rc:='area used ' + Long2Str(Used) + ' time' + _s(Used);

    Kill:=False;
   end
  else
   if not Killed then
    begin
     if Storage^.GetData('NoDestroyNotify') = nil then
      areaNotifyAreaDestroyed(@Self);

     CloseIdle;

     Killed:=True;

     GetCurrentDateTime(DateTime);

     DateTimeToUnixDateTime(DateTime, KilledAt);

     Links^.ForEach(@Unsubscribe);

     Areas^.Delete(@Self);

     KilledAreas^.Insert(@Self);

     if @mbi^.KillBase <> nil then
      mbi^.KillBase(Format.Path, rc);

     Kill:=True;
    end
   else
    begin
     rc:='area is already dead';

     Kill:=False;
    end;
 end;

function TArea.Pack(var BeforePack, AfterPack: Longint; const Callback: TPackAreaCallback; const Param: Pointer): Boolean;
 var
  Block: TPackMessageBaseBlock;
 begin
  if Locks^.Count <> 0 then
   Pack:=Callback(@Self, Param, paLocked)
  else
   begin
    Block.Area:=@Self;
    Block.Callback:=Callback;
    Block.Param:=Param;
    Block.BeforePack:=BeforePack;
    Block.AfterPack:=AfterPack;

    if Callback(@Self, Param, paStarting) then
     begin
      CloseIdle;

      mbi^.Pack(Format.Path, Block);

      Callback(@Self, Param, paFinishing);

      if not Block.Supported then
       Callback(@Self, Param, paUnsupported)
      else
       begin
        BeforePack:=Block.BeforePack;
        AfterPack:=Block.AfterPack;
       end;

      Pack:=Block.Did;
     end
    else
     Pack:=False
   end;
 end;


procedure TArea.SetName(const AName: String);
 var
  Owner: PAreas;
 begin
  if AName = '' then
   jt.LogWrite('?', 'areaSetName: called with empty name (brain is dead?)')
  else
   begin
    if Areas^.IndexOf(@Self) <> -1 then Owner:=Areas else
    if KilledAreas^.IndexOf(@Self) <> -1 then Owner:=KilledAreas else
     begin
      jt.LogWrite('?', 'areaSetName: I''m looser, baby, so why don''t you kill me? (brain is dead)');

      Exit;
     end;

    Owner^.Delete(@Self);

    DisposeStr(Name);

    Name:=NewStr(AName);

    Owner^.Insert(@Self);
   end;
 end;

procedure TArea.SetDesc(const ADesc: String);
 begin
  DisposeStr(Desc);

  Desc:=NewStr(ADesc);
 end;

procedure TArea.GetAka(var Address: TAddress);
 var
  Link: PLink;
  st: PStorage;
 begin
  if Aka = nil then
   begin
    restsGetst(restEchoAka, nil, Name, Pointer(st));

    if st = nil then
     Aka:=nil
    else
     Aka:=st^.GetData('Aka');

    if Aka = nil then
     begin
      Link:=Links^.Seek(Uplink);

      if Link <> nil then
       Address:=Link^.Aka
      else
       Configuration.GetMainAddress(Address);

      Aka:=NewAddress(Address);
     end
    else
     begin
      Aka:=NewAddress(Aka^);

      Address:=Aka^;
     end;
   end
  else
   Address:=Aka^;
 end;

function TArea.GetBaseType: TBaseType;
 begin
  case Format.Style of
   asNetmail: GetBaseType:=btNetmail;
   asEchomail: GetBaseType:=btEchomail;
   asLocal: GetBaseType:=btLocal;
  else
   GetBaseType:=btEchomail;
  end;
 end;

function TArea.mbi: PMessageBaseInterface;
 begin
  mbi:=mbis^.At(Format.Format);
 end;

procedure TArea.CloseIdle;
 begin
  if Idle <> nil then
   begin
    mbiDispose(Idle);

    Dec(CurrentlyOpenedAreas);

    Idle:=nil;
   end;
 end;

{ private methods }

function TArea.PluginName(const Plugin: PPlugin): String;
 begin
  if Plugin = nil then
   PluginName:='kernel'
  else
   PluginName:=Plugin^.PluginInformation.Name;
 end;

{ TAreas }

function TAreas.Compare(Key1, Key2: Pointer): xInteger;
 begin
  if PString(Key1)^ < PString(Key2)^ then Compare:=-1 else
  if PString(Key1)^ > PString(Key2)^ then Compare:=1 else
   Compare:=0;
 end;

function TAreas.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PArea(Item)^.Name;
 end;

function TAreas.Seek(Name: String): PArea;
 var
  Index: xInteger;
 begin
  StUpcaseEx(Name);

  if Search(@Name, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

{ public methods }

procedure TAreas.MinimizeHandles(const Force: Boolean);
 var
  ToClose: PToCloseAreas;
 procedure AddToClose(const Area: PArea); far;
  begin
   if Area^.Idle <> nil then
    ToClose^.Insert(Area);
  end;
 procedure CloseIdle(const Area: PArea); far;
  begin
   Area^.CloseIdle;
  end;
 begin
  if Force then
   Areas^.ForEach(@CloseIdle)
  else
   if CurrentlyOpenedAreas > MaxOpenedAreas then
    begin
     ToClose:=New(PToCloseAreas, Init(CurrentlyOpenedAreas, $10));

     Areas^.ForEach(@AddToClose);

     while ToClose^.Count > MaxOpenedAreas do
      ToClose^.AtFree(ToClose^.Count - 1);

     ToClose^.DeleteAll;

     Dispose(ToClose, Done);
    end;
 end;

{ TSortedAreas }

procedure TSortedAreas.FreeItem(Item: Pointer);
 begin
 end;

function TSortedAreas.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Item;
 end;

function TSortedAreas.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: Longint;
  K2: Longint;
 begin
  K1:=PArea(Key1)^.Format.Style;
  K2:=PArea(Key2)^.Format.Style;

  if K1 < K2 then Compare:=-1 else
  if K1 > K2 then Compare:=1 else
   Compare:=inherited Compare(TAreas.KeyOf(Key1), TAreas.KeyOf(Key2));
 end;

{ TClonedAreas }

procedure TClonedAreas.FreeItem(Item: Pointer);
 begin
 end;

{ TToCloseAreas }

procedure TToCloseAreas.FreeItem(Item: Pointer);
 begin
  PArea(Item)^.CloseIdle;
 end;

function TToCloseAreas.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Pointer(PArea(Item)^.LastAccess);
 end;

function TToCloseAreas.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: Longint absolute Key1;
  K2: Longint absolute Key2;
 begin
  Compare:=-CompareLongint(K1, K2);
  
{
  if K1 > K2 then Compare:=-1 else
  if K1 < K2 then Compare:=1 else
   Compare:=0;
}
 end;

{ TLinkArea }

constructor TLinkArea.Init(const AArea: PArea; const AFlags: Longint; const AOwner: PLink);
 begin
  inherited Init;

  Area:=AArea;
  Flags:=AFlags;
  Owner:=AOwner;
 end;

constructor TLinkArea.Clone(const ALinkArea: PLinkArea; const AOwner: PLink);
 begin
  inherited Init;

  Area:=ALinkArea^.Area;
  Flags:=ALinkArea^.Flags;
  Owner:=AOwner;
 end;

{ public methods }

function TLinkArea.IsReadable: Boolean;
 begin
  IsReadable:=PerformCallback(cbcIsReadableCallback, jtpcIsReadable, Flags and laRead = laRead);
 end;

function TLinkArea.IsWriteable: Boolean;
 begin
  IsWriteable:=PerformCallback(cbcIsWriteableCallback, jtpcIsWriteable, Flags and laWrite = laWrite);
 end;

function TLinkArea.IsPassive: Boolean;
 begin
  IsPassive:=PerformCallback(cbcIsPassiveCallback, jtpcIsPassive, Flags and laPassive = laPassive);
 end;

function TLinkArea.IsSubscribed: Boolean;
 begin
  IsSubscribed:=PerformCallback(cbcIsSubscribedCallback, jtpcIsSubscribed, Flags and laUnsubscribed = 0);
 end;

procedure TLinkArea.SetReadable(const Enable: Boolean);
 begin
  if Enable then
   Flags:=Flags or laRead
  else
   Flags:=Flags and not laRead;
 end;

procedure TLinkArea.SetWriteable(const Enable: Boolean);
 begin
  if Enable then
   Flags:=Flags or laWrite
  else
   Flags:=Flags and not laWrite;
 end;

procedure TLinkArea.SetPassive(const Enable: Boolean);
 begin
  if Enable then
   Flags:=Flags or laPassive
  else
   Flags:=Flags and not laPassive;
 end;

procedure TLinkArea.SetSubscribed(const Enable: Boolean);
 begin
  if Enable then
   Flags:=Flags and not laUnsubscribed
  else
   Flags:=Flags or laUnsubscribed;
 end;

function TLinkArea.GetFlags: Longint;
 begin
  GetFlags:=Flags;
 end;

function TLinkArea.Meaningless: Boolean;
 begin
  Meaningless:=(Flags and (laRead or laWrite) = 0) or
               (Configuration.KillRWU and (Flags = laRead or laWrite or laUnsubscribed));
 end;

function TLinkArea.GetACS: String;
 var
  ACS: String[acsMaxLength];
 procedure Add(const Ch: Char);
  begin
   Inc(ACS[0]);

   ACS[Byte(ACS[0])]:=Ch;
  end;
 begin
  if IsReadable then
   ACS:='R'
  else
   ACS:='';

  if IsWriteable then Add('W');
  if IsPassive then Add('P');
  if not IsSubscribed then Add('U');

  GetACS:=ACS;
 end;

function TLinkArea.GetPureACS: String;
 var
  ACS: String[acsMaxLength];
 procedure Add(const Ch: Char);
  begin
   Inc(ACS[0]);

   ACS[Byte(ACS[0])]:=Ch;
  end;
 begin
  if Flags and laRead <> 0 then
   ACS:='R'
  else
   ACS:='';

  if Flags and laWrite <> 0 then Add('W');
  if Flags and laPassive <> 0 then Add('P');
  if Flags and laUnsubscribed <> 0 then Add('U');

  GetPureACS:=ACS;
 end;

function TLinkArea.PerformCallback(const cbc: PCallbacks; const Command: Longint; const Value: Boolean): Boolean;
 var
  CallbackData: TLinkAreaCallbackBlock;
 begin
  CallbackData.Value:=Value;
  CallbackData.linkarea:=@Self;
  CallbackData.link:=Owner;
  CallbackData.area:=Area;

  cbc^.Simple(Command, Longint(@CallbackData));

  PerformCallback:=CallbackData.Value;
 end;

{ TLink }

constructor TLink.Init(const AAddress: TAddress);
 begin
  inherited Init($10, $100);

  Duplicates:=True;

  Address:=AAddress;

  MaxBundleSize:=-1;
  MaxPacketSize:=-1;

  Storage:=New(PStorage, Init($0, $10));
 end;

function TLink.Compare(Key1, Key2: Pointer): xInteger;
 begin
  Compare:=CompareLongint(Longint(Key1), Longint(Key2));

{
  if Longint(Key1) < Longint(Key2) then Compare:=-1 else
  if Longint(Key1) > Longint(Key2) then Compare:=1 else
   Compare:=0;
}
 end;

function TLink.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PLinkArea(Item)^.Area;
 end;

function TLink.Valid(var S: String): Boolean;
 begin
  Valid:=False;

  if IsCleanAddress(Address) then S:='zero address' else
  if IsCleanAddress(Aka) then S:='aka must be defined for each link' else
  if Archiver = nil then S:='archiver must be defined' else
  if oml = nil then S:='outbound mode link must be defined' else
   begin
    restsGetValue(restDomain, @Address, nil, S);

    if S = '' then
     begin
      S:='restriction "Domain" must be defined';

      Exit;
     end;

    Domain:=NewStr(S);

    restsGetValue(restDomainOutbound, @Address, nil, S);

    if S = '' then S:=Domain^;

    DomainOutbound:=NewStr(S);

    if restsCheck(restMainZone, @Address, nil) then
     MainZone:=Address.Zone
    else
     MainZone:=0;

    Valid:=True;
   end;
 end;

destructor TLink.Done;
 begin
  if Storage <> nil then
   begin
    DisposeStr(DomainOutbound);
    DisposeStr(Domain);

    Dispose(oml, Done);

    DisposeStr(OutPassword);
    DisposeStr(InPassword);

    Dispose(Storage, Done);
   end;

  inherited Done;
 end;

{ public methods }

function TLink.SeekArea(const Area: PArea): PLinkArea;
 var
  Index: xInteger;
 begin
  if Search(Area, Index) then
   SeekArea:=At(Index)
  else
   SeekArea:=nil;
 end;

function TLink.SubscribedTo(const Area: PArea): PLinkArea;
 var
  LinkArea: PLinkArea;
 begin
  LinkArea:=SeekArea(Area);

  if LinkArea = nil then
   SubscribedTo:=nil
  else
   if LinkArea^.IsSubscribed then
    SubscribedTo:=LinkArea
   else
    SubscribedTo:=nil;
 end;

function TLink.GetPassword(const LinkPassword: TLinkPassword; const DoHooks: Boolean): String;
 var
  Password: PPString;
 begin
  MapPassword(LinkPassword, Password);

  if (Password = nil) or (Password^ = nil) then
   GetPassword:=''
  else
   GetPassword:=Password^^;
 end;

procedure TLink.SetPassword(const LinkPassword: TLinkPassword; const Value: String);
 var
  Password: PPString;
 begin
  MapPassword(LinkPassword, Password);

  if Password <> nil then
   begin
    DisposeStr(Password^);

    Password^:=NewStr(Value);
   end;
 end;

function TLink.GetMaxBundleSize: Longint;
 begin
  if MaxBundleSize = -1 then
   GetMaxBundleSize:=Configuration.MaxBundleSize
  else
   GetMaxBundleSize:=MaxBundleSize;
 end;

function TLink.GetMaxPacketSize: Longint;
 begin
  if MaxPacketSize = -1 then
   GetMaxPacketSize:=Configuration.MaxPacketSize
  else
   GetMaxPacketSize:=MaxPacketSize;
 end;

{ private methods }

procedure TLink.MapPassword(const LinkPassword: TLinkPassword; var Password: PPString);
 begin
  case LinkPassword of
   lpIn: Password:=@InPassword;
   lpOut: Password:=@OutPassword;
  else
   Password:=nil;
  end;
 end;

{ TSortedLink }

constructor TSortedLink.Init(const Source: PLink);
 begin
  TSortedCollection.Init(Source^.Count, $100);

  Duplicates:=True;
 end;

procedure TSortedLink.FreeItem(Item: Pointer);
 begin
 end;

function TSortedLink.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PLinkArea absolute Key1;
  K2: PLinkArea absolute Key2;
 function CompareByName: Integer;
  begin
   if K1^.Area^.Name^ < K2^.Area^.Name^ then CompareByName:=-1 else
   if K1^.Area^.Name^ > K2^.Area^.Name^ then CompareByName:=1 else
    CompareByName:=inherited Compare(Key1, Key2);
  end;
 begin
  case Configuration.SortAreaLinksBy of
   salbName: Compare:=CompareByName;
   salbACS:
    begin
     if K1^.Flags < K2^.Flags then Compare:=-1 else
     if K1^.Flags > K2^.Flags then Compare:=1 else
      Compare:=CompareByName;
    end;
  end;
 end;

function TSortedLink.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Item;
 end;

{ TLinks }

function TLinks.Compare(Key1, Key2: Pointer): xInteger;
 begin
  Compare:=AddressCompare(PAddress(Key1)^, PAddress(Key2)^);
 end;

function TLinks.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=@PLink(Item)^.Address;
 end;

function TLinks.Seek(var Address: TAddress): PLink;
 var
  Index: xInteger;
 begin
  if Search(@Address, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

{ TClonedLinks }

procedure TClonedLinks.FreeItem(Item: Pointer);
 begin
 end;

end.
