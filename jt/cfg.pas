unit Cfg;

interface
uses
     Objects,

     Wizard,

     Common,
     Config,

     PlugSIDE,

     ResFile,
     Formats,
     oml,

     jtMHLcmn;

type
 PConfiguration = ^TConfiguration;
 TConfiguration = object(TObject)
  Address: PAddresses;
  Sysop: PStrings;
  Log: PString;
  CompressCfg,
  ArchiversPath,
  ScriptsPath: PString;
  ImportList, ExportList: PString;
  Origins: PStrings;
  Tearlines: PStrings;
  MaxDupeBaseSize: Longint;
  PluginsConfiguration: PString;
  KillRWU: Boolean;
  SortAreasBy: (sabName, sabType, sabNone);
  SortLinksBy: (slbAddress, slbNone);
  SortAreaLinksBy: (salbName, salbACS, salbNone);
  TempAttaches: PString;
  Quiet: Boolean;
  UTC: Longint;

  MaxBundleSize: Longint;
  MaxPacketSize: Longint;

  RememberDead: Longint;

  Inbounds: PStrings;
  BadInbound: PString;
  TempInbound: PString;
  BaseInbound: PString;
  LocalInbound: PString;

  Netmail: PArea;
  Badmail: PArea;

  CommonResources: PResFile;

  DefaultFormatWriter: PFormatWriter;
  DefaultFormatOutprocessor: PFormatOutprocessor;

  { // internal caches }

  OriginalAreasOrder: PStrings;
  OriginalLinksOrder: PAddresses;

  { // hooks }

  ScreenHooks: PCallbacks;

  constructor Init;
  destructor Done; virtual;
  procedure CheckValid(const Linker: Pointer);
  procedure CheckForwards(const Linker: Pointer);
  procedure Awake;
 public
  procedure GetMainAddress(var A: TAddress);
  procedure GetMainSysop(var S: String);
  function IsOurAddress(var AAddress: TAddress): Boolean;
  function IsOurName(AName: String): Boolean;
  function GetOrigin: String;
  function GetTearline: String;
 private
  MainAddress: PAddress;
 end;

var
 Configuration: TConfiguration;

implementation
uses
     Linker,

     Debug,

     HostAPI;

{ TConfiguration }

constructor TConfiguration.Init;
 begin
  inherited Init;

  Address:=New(PAddresses, Init($10, $10));
  Sysop:=New(PStrings, Init($10, $10));
  Origins:=New(PStrings, Init($10, $10));
  Tearlines:=New(PStrings, Init($10, $10));
  MaxDupeBaseSize:=1024;
  MaxBundleSize:=-1;
  MaxPacketSize:=-1;
  SortAreasBy:=sabNone;
  SortLinksBy:=slbNone;
  SortAreaLinksBy:=salbNone;
  Quiet:=False;
  Inbounds:=New(PStrings, Init($10, $10));
  MainAddress:=nil;

  OriginalAreasOrder:=New(PStrings, Init($10, $10));
  OriginalLinksOrder:=New(PAddresses, Init($10, $10));

  ScreenHooks:=New(PCallbacks, Init('coreScreenHooks'));
 end;

destructor TConfiguration.Done;
 procedure DisposeStr(var S: PString);
  begin
   Objects.DisposeStr(S);

   S:=nil;
  end;
 begin
  Dispose(ScreenHooks, Done);

  ScreenHooks:=nil;

  Dispose(OriginalLinksOrder, Done);
  Dispose(OriginalAreasOrder, Done);

  rfDestroy(CommonResources);

  DisposeStr(LocalInbound);
  DisposeStr(BaseInbound);
  DisposeStr(TempInbound);
  DisposeStr(BadInbound);
  Dispose(Inbounds, Done);

  DisposeStr(TempAttaches);
  DisposeStr(PluginsConfiguration);
  Dispose(Tearlines, Done);
  Dispose(Origins, Done);
  DisposeStr(ExportList);
  DisposeStr(ImportList);
  DisposeStr(CompressCfg);
  DisposeStr(ArchiversPath);
  DisposeStr(ScriptsPath);
  DisposeStr(Log);
  Dispose(Sysop, Done);
  Dispose(Address, Done);

  inherited Done;
 end;

procedure TConfiguration.CheckValid(const Linker: Pointer);
 procedure Error(const S: String);
  begin
   PLinker(Linker)^.Error(S);
  end;
 function CheckMainAddressDomain(const Address: PAddress): Boolean; far;
  var
   Domain, DomainOutbound: String;
   MainZone: Longint;
  begin
   if not GetDomainInfo(Address^, Domain, DomainOutbound, MainZone) then
    Error('domain must be defined for ' + AddressToStrEx(Address^));

   CheckMainAddressDomain:=False;
  end;
 begin
  if Address^.Count = 0 then Error('no ADDRESSes defined') else
  if Sysop^.Count = 0 then Error('no SYSOPs defined') else
  if CompressCfg = nil then Error('COMPRESSCFG is not defined') else
  if TempAttaches = nil then Error('TEMPATTACHES is not defined') else
  if Inbounds^.Count = 0 then Error('at least one INBOUND must be defined') else
  if TempInbound = nil then Error('TEMPINBOUND is not defined') else
  if BadInbound = nil then Error('BADINBOUND is not defined') else
  if BaseInbound = nil then Error('BASEINBOUND is not defined') else
  if LocalInbound = nil then Error('LOCALINBOUND is not defined') else
  if PluginsConfiguration = nil then Error('PLUGINSCONFIGURATION is not defined') else
  if Address^.FirstThat(@CheckMainAddressDomain) = nil then
  if CommonResources = nil then Error('COMMONRESOURCES is not defined') else
  if RememberDead = 0 then Error('REMEMBERDEAD is not defined') else
  if DefaultFormatWriter = nil then Error('DEFAULTFORMATWRITER is not defined') else
  if DefaultFormatOutprocessor = nil then Error('DEFAULTFORMATOUTPROCESSOR is not defined');
 end;

procedure TConfiguration.CheckForwards(const Linker: Pointer);
 procedure Error(const S: String);
  begin
   PLinker(Linker)^.Error(S);
  end;
 function CheckForward(const Forward: PForward): Boolean; far;
  var
   S: String;
  begin
   if not Forward^.Valid(S) then
    Error(S);
  end;
 begin
  LinkersForwards^.ForEach(@CheckForward);

  if Netmail = nil then Error('NETMAIL is not defined') else
  if Badmail = nil then Error('BADMAIL is not defined');
 end;

procedure TConfiguration.Awake;
 procedure Create(const Path: PString); far;
  begin
   CreateDirectory(Path^);
  end;
 begin
  dbgStartup('creating dirs');

  Inbounds^.ForEach(@Create);

  Create(TempAttaches);
  Create(TempInbound);
  Create(BadInbound);
  Create(BaseInbound);
  Create(LocalInbound);
 end;

{ public methods }

procedure TConfiguration.GetMainAddress(var A: TAddress);
 begin
  if MainAddress = nil then
   begin
    MainAddress:=Address^.At(0);

    if MainAddress = nil then
     begin
      ClearAddress(A);

      Exit;
     end;
   end;

  A:=MainAddress^;
 end;

procedure TConfiguration.GetMainSysop(var S: String);
 begin
  GetPStringEx(Sysop^.At(0), S);
 end;

function TConfiguration.IsOurAddress(var AAddress: TAddress): Boolean;
 function DoCheck(const AAAddress: PAddress): Boolean;
  begin
   DoCheck:=AddressEqu(AAddress, AAAddress^);
  end;
 begin
  IsOurAddress:=Address^.FirstThat(@DoCheck) <> nil;
 end;

function TConfiguration.GetOrigin: String;
 begin
  if Origins^.Count = 0 then
   GetOrigin:=DefaultOrigin
  else
   GetOrigin:=GetPString(Origins^.At(Random(Origins^.Count)));
 end;

function TConfiguration.GetTearline: String;
 begin
  if Tearlines^.Count = 0 then
   GetTearline:=DefaultTearline
  else
   GetTearline:=GetPString(Tearlines^.At(Random(Tearlines^.Count)));
 end;

function TConfiguration.IsOurName(AName: String): Boolean;
 function DoCheck(const AAName:PString): Boolean;
  begin
   DoCheck:=AName=AAName^;
  end;
 begin
  IsOurName:=Sysop^.FirstThat(@DoCheck) <> nil;
 end;

end.
