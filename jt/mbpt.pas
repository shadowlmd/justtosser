unit mbPT;

interface
uses
     mbAPI;

const
 mbptFullName: String[11] = 'Passthrough';
 mbptFullNameUp: String[11] = 'PASSTHROUGH';
 mbptShortName: String[2] = 'PT';
 mbptShortNameUp: String[2] = 'PT';
 mbptName: String[11] = 'PASSTHROUGH';

function pmbKillBase(const Path: String; var rc: String): Boolean; export;
function pmbIsBaseExists(const Path: String): Boolean; export;

const
 PassthroughMessageBaseInterface: TMessageBaseInterface = (
  FullName: @mbptFullName;
  ShortName: @mbptShortName;
  FullNameUp: @mbptFullNameUp;
  ShortNameUp: @mbptShortNameUp;
  Name: @mbptName;
  id: 0;
  AreaType: atPassthrough;
  mbo: nil;
  Reserved: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

  Init: nil;
  Done: nil;
  Netmail: nil;
  Add: nil;
  Count: nil;
  Load: nil;
  Store: nil;
  Kill: nil;
  NoToGlobal: nil;
  GlobalToNo: nil;
  Lock: nil;
  Unlock: nil;

  LoadLinkInfo: nil;
  StoreLinkInfo: nil;

  ExtendedOpened: nil;
  Extended: nil;

  Pack: nil;
  KillBase: pmbKillBase;
  IsBaseExists: pmbIsBaseExists);

implementation

{ pmbKillBase }

function pmbKillBase(const Path: String; var rc: String): Boolean;
 begin
  pmbKillBase:=True;
  rc:='';
 end;

{ pmbIsBaseExists }

function pmbIsBaseExists(const Path: String): Boolean;
 begin
  pmbIsBaseExists:=False;
 end;

end.