unit ccIdent;

interface
uses
     Objects,
     Strings,

     ccAPI,
     ccAtom,
     ccProto,
     ccToken,

     Wizard;

type
 PIdentifier = ^TIdentifier;
 TIdentifier = packed record
  Mode: TIdentifierMode;
  Proto: PProto;
 end;

 PIdentifiers = ^TIdentifiers;
 TIdentifiers = object(TStringCollection)
  Owner: PIdentifiers;
  AbsoluteOwner: PAtom;

  constructor Init(const AOwner: PIdentifiers; const AAbsoluteOwner: PAtom);
  constructor InitCustom(const AOwner: PIdentifiers; const AAbsoluteOwner: PAtom; const ALimit, ADelta: xInteger);
  function KeyOf(Item: Pointer): Pointer; virtual;
  procedure FreeItem(Item: Pointer); virtual;
 public
  function AddIdentifier(const Mode: TIdentifierMode; const Proto: PProto): PIdentifier;
  function SeekIdentifier(const Token: PToken): PIdentifier;
  function SeekIdentifierEx(const Name: String): PIdentifier;
  function SeekProto(const Tokenizer: PTokenizer; const Token: PToken; const Mode: TIdentifierMode): PProto;
  function SeekActionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
  function SeekStringExpressionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
  function SeekNumberExpressionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
  function SeekBooleanExpressionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
  function SeekHookProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
  function SeekExtendedProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
  function SeekStringOperatorProto(const Tokenizer: PTokenizer; const Token: PToken): POperatorProto;
  function SeekNumberOperatorProto(const Tokenizer: PTokenizer; const Token: PToken): POperatorProto;
  function SeekBooleanOperatorProto(const Tokenizer: PTokenizer; const Token: PToken): POperatorProto;
 end;

implementation
uses
     ccHook,
     ccExtend;

{ TIdentifiers }

constructor TIdentifiers.Init(const AOwner: PIdentifiers; const AAbsoluteOwner: PAtom);
 begin
  InitCustom(AOwner, AbsoluteOwner, 0, 4);
 end;

constructor TIdentifiers.InitCustom(const AOwner: PIdentifiers; const AAbsoluteOwner: PAtom; const ALimit, ADelta: xInteger);
 begin
  inherited Init(ALimit, ADelta);

  AbsoluteOwner:=AAbsoluteOwner;

  Owner:=AOwner;
 end;

function TIdentifiers.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PIdentifier(Item)^.Proto^.Name;
 end;

procedure TIdentifiers.FreeItem(Item: Pointer);
 begin
  Dispose(PIdentifier(Item)^.Proto, Done);

  Dispose(PIdentifier(Item));
 end;

{ public methods }

function TIdentifiers.AddIdentifier(const Mode: TIdentifierMode; const Proto: PProto): PIdentifier;
 var
  Identifier: PIdentifier;
 begin
  New(Identifier);

  AddIdentifier:=Identifier;

  Identifier^.Mode:=Mode;
  Identifier^.Proto:=Proto;

  Insert(Identifier);
 end;

function TIdentifiers.SeekIdentifier(const Token: PToken): PIdentifier;
 var
  Index: xInteger;
 begin
  if Search(Token^.Value, Index) then
   SeekIdentifier:=At(Index)
  else
   if Owner <> nil then
    SeekIdentifier:=Owner^.SeekIdentifier(Token)
   else
    SeekIdentifier:=nil;
 end;

function TIdentifiers.SeekIdentifierEx(const Name: String): PIdentifier;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   SeekIdentifierEx:=At(Index)
  else
   if Owner <> nil then
    SeekIdentifierEx:=Owner^.SeekIdentifierEx(Name)
   else
    SeekIdentifierEx:=nil;
 end;

function TIdentifiers.SeekProto(const Tokenizer: PTokenizer; const Token: PToken; const Mode: TIdentifierMode): PProto;
 var
  Index: xInteger;
  Identifier: PIdentifier;
 begin
  if Search(Token^.Value, Index) then
   begin
    Identifier:=At(Index);

    if Identifier^.Mode = Mode then
     SeekProto:=Identifier^.Proto
    else
     Tokenizer^.Error(StrPas(IdentifierModeName[Mode]) + ' expected, but ' +
                      StrPas(IdentifierModeName[Identifier^.Mode]) + ' "' +
                      Token^.Value^ + '" got');
   end
  else
   if Owner <> nil then
    SeekProto:=Owner^.SeekProto(Tokenizer, Token, Mode)
   else
    Tokenizer^.Error('unknown identifier "' + Token^.Value^ + '"');
 end;

function TIdentifiers.SeekActionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
 begin
  SeekActionProto:=SeekProto(Tokenizer, Token, imActionProto);
 end;

function TIdentifiers.SeekStringExpressionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
 begin
  SeekStringExpressionProto:=SeekProto(Tokenizer, Token, imStringExpressionProto);
 end;

function TIdentifiers.SeekNumberExpressionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
 begin
  SeekNumberExpressionProto:=SeekProto(Tokenizer, Token, imNumberExpressionProto);
 end;

function TIdentifiers.SeekBooleanExpressionProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
 begin
  SeekBooleanExpressionProto:=SeekProto(Tokenizer, Token, imBooleanExpressionProto);
 end;

function TIdentifiers.SeekHookProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
 begin
  SeekHookProto:=SeekProto(Tokenizer, Token, imHookProto);
 end;

function TIdentifiers.SeekExtendedProto(const Tokenizer: PTokenizer; const Token: PToken): PProto;
 begin
  SeekExtendedProto:=SeekProto(Tokenizer, Token, imExtendedProto);
 end;

function TIdentifiers.SeekStringOperatorProto(const Tokenizer: PTokenizer; const Token: PToken): POperatorProto;
 begin
  SeekStringOperatorProto:=POperatorProto(SeekProto(Tokenizer, Token, imStringOperatorProto));
 end;

function TIdentifiers.SeekNumberOperatorProto(const Tokenizer: PTokenizer; const Token: PToken): POperatorProto;
 begin
  SeekNumberOperatorProto:=POperatorProto(SeekProto(Tokenizer, Token, imNumberOperatorProto));
 end;

function TIdentifiers.SeekBooleanOperatorProto(const Tokenizer: PTokenizer; const Token: PToken): POperatorProto;
 begin
  SeekBooleanOperatorProto:=POperatorProto(SeekProto(Tokenizer, Token, imBooleanOperatorProto));
 end;

end.