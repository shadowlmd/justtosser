unit CityCmn;

interface
uses
     Objects,

     Wizard;

const
 CityCatName                                    = 'CityCat';

 CityCatTVArea                                  = 'RU.LIST.CITYCAT.TV.ALL';
 CityCatTVRun                   : Boolean       = False;
 CityCatTVTarget                : String        = '';

 Channels                       : PCollection   = nil;

 ProduceAnyway                  : Boolean       = False;

type
 PChannel = ^TChannel;
 TChannel = object(TObject)
  Enabled: Boolean;
  ID, Name, ShortName: PString;

  constructor Init(const AEnabled: Boolean; const AID, AName, AShortName: String);
  destructor Done; virtual;
 end;

implementation

{ TChannel }

constructor TChannel.Init(const AEnabled: Boolean; const AID, AName, AShortName: String);
 begin
  inherited Init;

  Enabled:=AEnabled;
  ID:=NewStr(AID);
  Name:=NewStr(Trim(AName));
  ShortName:=NewStr(AShortName);
 end;

destructor TChannel.Done;
 begin
  DisposeStr(ShortName);
  DisposeStr(Name);
  DisposeStr(ID);

  inherited Done;
 end;

end.
