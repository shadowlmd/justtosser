unit PiperCmn;

interface
uses
     Objects,
     Wizard,

     PlugAPI,
     PlugSIDE,
     PlugUTIL;

type
 PPiper = ^TPiper;
 TPiper = object(TObject)
  Name: PString;
  RelatedPipers: PSimpleCollection;
  Header, Footer: PStrings;

  constructor Init(const AName: String);
  procedure Valid(const Linker: Pointer); virtual;
  procedure HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); virtual;
  function Create: Pointer; virtual;
  procedure ThrowOut(const msg: Pointer); virtual;
  destructor Done; virtual;
 end;

 PNullPiper = ^TNullPiper;
 TNullPiper = object(TPiper)
  procedure HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); virtual;
  procedure ThrowOut(const msg: Pointer); virtual;
 end;

 PPipers = ^TPipers;
 TPipers = object(TStringCollection)
  function KeyOf(Item: Pointer): Pointer; virtual;
  procedure FreeItem(Item: Pointer); virtual;
 end;

const
 Pipers                 : PPipers       = nil;

implementation

{ TPiper }

constructor TPiper.Init(const AName: String);
 begin
  inherited Init;

  Name:=NewStr(AName);
  RelatedPipers:=New(PSimpleCollection, Init($0, $4));
  Header:=New(PStrings, Init($0, $4));
  Footer:=New(PStrings, Init($0, $4));
 end;

procedure TPiper.Valid(const Linker: Pointer);
 begin
 end;

procedure TPiper.HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer);
 var
  Index: xInteger;
  S: String;
 begin
  if Keyword = 'INCLUDEPIPER' then
   begin
    S:=jt.linker.ParseStringToken(Linker, Value);

    StUpcaseEx(S);

    if not Pipers^.Search(@S, Index) then
     jt.linker.Error(Linker, 'reference to undeclared piper "' + S + '"');

    if Pipers^.At(Index) = @Self then
     jt.linker.Error(Linker, 'kazhdiy sam sebe zlobny buratina!');

    RelatedPipers^.Insert(Pipers^.At(Index));
   end else
  if Keyword = 'HEADER' then Header^.Insert(NewStr(jt.linker.ParseStringToken(Linker, Value))) else
  if Keyword = 'FOOTER' then Footer^.Insert(NewStr(jt.linker.ParseStringToken(Linker, Value))) else
   jt.linker.Error(Linker, 'invalid piper switch "' + Keyword + '"');
 end;

function TPiper.Create: Pointer;
 begin
  Create:=jt.msg.Create;
 end;

procedure TPiper.ThrowOut(const msg: Pointer);
 procedure Perform(const Piper: PPiper); far;
  begin
   Piper^.ThrowOut(jt.msg.Clone(msg, mcfCloneAll));
  end;
 begin
  RelatedPipers^.ForEach(@Perform);
 end;

destructor TPiper.Done;
 begin
  Dispose(Footer, Done);
  Dispose(Header, Done);
  Dispose(RelatedPipers, Done);
  DisposeStr(Name);

  inherited Done;
 end;

{ TNullPiper }

procedure TNullPiper.HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer);
 begin
{
  jt.linker.Error(Linker, 'my doctor said me that I''m crazy. but I''m not crazy!');
}
 end;

procedure TNullPiper.ThrowOut(const msg: Pointer);
 begin
 end;

{ TPipers }

function TPipers.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PPiper(Item)^.Name;
 end;

procedure TPipers.FreeItem(Item: Pointer);
 begin
  Dispose(PObject(Item), Done);
 end;

end.