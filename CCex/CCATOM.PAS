unit ccAtom;

interface
uses
     Objects;

type
 PAtom = ^TAtom;
 TAtom = object(TObject)
  Name: PString;
  Owner: PAtom;

  constructor Init(const AName: String; const AOwner: PAtom);
  destructor Done; virtual;
 public
  procedure SetName(const AName: String);
 end;

implementation
uses
     ccCmn;

{ TAtom }

constructor TAtom.Init(const AName: String; const AOwner: PAtom);
 begin
  inherited Init;

  Name:=NewStr(AName);

  Owner:=AOwner;

  if dbgAtomCreate.Enabled then
   if Owner = nil then
    dbgAtomCreate.Log('created ' + AName + ' (no owner)')
   else
    dbgAtomCreate.Log('created ' + AName + ' (owned by ' + Owner^.Name^ + ')');
 end;

destructor TAtom.Done;
 begin
  DisposeStr(Name);

  inherited Done;
 end;

{ public methods }

procedure TAtom.SetName(const AName: String);
 begin
  DisposeStr(Name);

  Name:=NewStr(AName);
 end;

end.