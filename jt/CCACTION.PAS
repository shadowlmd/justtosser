unit ccAction;

interface
uses
     Objects,
     Strings,

     ccAtom,
     ccAPI,
     ccIdent,
     ccCode,
     ccToken,
     ccExpr;

type
 PAction = ^TAction;
 TAction = object(TAtom)
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
 end;

 PActionThunk = ^TActionThunk;
 TActionThunk = object(TAction)
  Parameter: Pointer;
  ThunkExecute: TActionExecute;
  ThunkDone: TActionDone;

  constructor Init(const AName: String; const AOwner, AParameter: Pointer; const AExecute: TActionExecute;
    const ADone: TActionDone);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 PActions = ^TActions;
 TActions = object(TAction)
  Identifiers: PIdentifiers;
  Code: PCode;

  constructor Init(const AName: String; const Tokenizer: PTokenizer; const AOwner: PActions;
    const TokenizerFlags: TTokenizerFlags);
  function ParseStringExpression(const Tokenizer: PTokenizer; const Continuable: Boolean): PStringExpression; virtual;
  function ParseNumberExpression(const Tokenizer: PTokenizer; const Continuable: Boolean;
    const Flags: TParseNumberExpressionFlags): PNumberExpression; virtual;
  function ParseBooleanExpression(const Tokenizer: PTokenizer; const Continuable: Boolean): PBooleanExpression; virtual;
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

implementation
uses
     ccProto,
     ccCmn;

{ TAction }

function TAction.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  Abstract;
 end;

{ TActionThunk }

constructor TActionThunk.Init(const AName: String; const AOwner, AParameter: Pointer; const AExecute: TActionExecute;
  const ADone: TActionDone);
 begin
  inherited Init(AName, AOwner);

  Parameter:=AParameter;

  ThunkExecute:=AExecute;
  ThunkDone:=ADone;
 end;

function TActionThunk.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  Execute:=ThunkExecute(Parameter, Data);
 end;

destructor TActionThunk.Done;
 begin
  ThunkDone(Parameter);

  inherited Done;
 end;

{ TActions }

constructor TActions.Init(const AName: String; const Tokenizer: PTokenizer; const AOwner: PActions;
  const TokenizerFlags: TTokenizerFlags);
 begin
  inherited Init(AName, AOwner);

  if Owner = nil then
   Identifiers:=New(PIdentifiers, Init(nil, @Self))
  else
   Identifiers:=New(PIdentifiers, Init(PActions(Owner)^.Identifiers, @Self));

  Code:=New(PCode, Init(Tokenizer, @Self, TokenizerFlags));
 end;

function TActions.ParseStringExpression(const Tokenizer: PTokenizer; const Continuable: Boolean): PStringExpression;
 var
  Token: PToken;
  Expression: PStringExpression;
  Identifier: PIdentifier;
 begin
  Token:=Tokenizer^.Next([tmOpenBracket, tmToken, tmString]);

  case Token^.Mode of
   tmOpenBracket: Expression:=PStringExpression(New(PBracketExpression, Init(ParseStringExpression(Tokenizer, True), Tokenizer,
     @Self)));
   tmToken: Expression:=PStringExpression(Identifiers^.SeekStringExpressionProto(Tokenizer, Token)^.Create(Tokenizer, @Self));
   tmString: Expression:=New(PConstantStringExpression, Init(Token^.Value^, @Self));
  else
   Tokenizer^.BrainIsDead;
  end;

  if Continuable then
   begin
    Token:=Tokenizer^.NextSoft(StringExpressionTokens);

    if Token <> nil then
     case Token^.Mode of
      tmPlus: Expression:=New(PConcatStringExpression, Init(Expression, ParseStringExpression(Tokenizer, True), @Self));
      tmToken:
       begin
        Identifier:=Identifiers^.SeekIdentifier(Token);

        if (Identifier <> nil) and (Identifier^.Mode = imStringOperatorProto) then
         Expression:=PStringExpression(POperatorProto(Identifier^.Proto)^.CreateEx(Expression, Tokenizer, @Self))
        else
         Tokenizer^.Rewind;
       end;
     else
      Tokenizer^.BrainIsDead;
     end;
   end;

  ParseStringExpression:=Expression;
 end;

function TActions.ParseNumberExpression(const Tokenizer: PTokenizer; const Continuable: Boolean;
  const Flags: TParseNumberExpressionFlags): PNumberExpression;
 var
  Inverted: Boolean;
  Token: PToken;
  Expression: PNumberExpression;
  Identifier: PIdentifier;
 begin
  Inverted:=Tokenizer^.NextSoft([tmMinus]) <> nil;

  Token:=Tokenizer^.Next([tmOpenBracket, tmToken, tmNumber]);

  case Token^.Mode of
   tmOpenBracket: Expression:=PNumberExpression(New(PBracketExpression, Init(ParseNumberExpression(Tokenizer, True,
     Flags - [pnefInvertSign]), Tokenizer, @Self)));
   tmToken: Expression:=PNumberExpression(Identifiers^.SeekNumberExpressionProto(Tokenizer, Token)^.Create(Tokenizer, @Self));
  else
   Expression:=New(PConstantNumberExpression, Init(Token^.Number, @Self));
  end;

  if Inverted then
   Expression:=New(PInvertedNumberExpression, Init(Expression, @Self));

  if Continuable then
   repeat
    Token:=Tokenizer^.NextSoft(NumberExpressionTokens);

    if Token <> nil then
     case Token^.Mode of
      tmPlus:
       if pnefInvertSign in Flags then
        Expression:=New(PMinusNumberExpression, Init(Expression, ParseNumberExpression(Tokenizer, True,
          Flags - [pnefInvertSign]), '-', @Self))
       else
        Expression:=New(PPlusNumberExpression, Init(Expression, ParseNumberExpression(Tokenizer, True,
          Flags), '+', @Self));
      tmMinus:
       if pnefInvertSign in Flags then
        Expression:=New(PPlusNumberExpression, Init(Expression, ParseNumberExpression(Tokenizer, True,
          Flags), '+', @Self))
       else
        Expression:=New(PMinusNumberExpression, Init(Expression, ParseNumberExpression(Tokenizer, True,
          Flags + [pnefInvertSign]), '-', @Self));
      tmAsterik:
       begin
        Expression:=New(PMultiplyNumberExpression, Init(Expression, ParseNumberExpression(Tokenizer, False,
          Flags), '*', @Self));

        Continue;
       end;
      tmSlash:
       begin
        Expression:=New(PDivideNumberExpression, Init(Expression, ParseNumberExpression(Tokenizer, False,
          Flags), '/', @Self));

        Continue;
       end;
      tmToken:
       begin
        Identifier:=Identifiers^.SeekIdentifier(Token);

        if (Identifier <> nil) and (Identifier^.Mode = imNumberOperatorProto) then
         Expression:=PNumberExpression(POperatorProto(Identifier^.Proto)^.CreateEx(Expression, Tokenizer, @Self))
        else
         Tokenizer^.Rewind;
       end;
     end;

    Break;
   until False;

  ParseNumberExpression:=Expression;
 end;

function TActions.ParseBooleanExpression(const Tokenizer: PTokenizer; const Continuable: Boolean): PBooleanExpression;
 var
  OpenedBrackets: Longint;
 procedure CheckOpenBrackets;
  begin
   repeat
    if Tokenizer^.NextSoft([tmOpenBracket]) = nil then
     Break
    else
     Inc(OpenedBrackets);
   until False;
  end;
 procedure CheckCloseBrackets(var Expression: PExpression; const Hard: Boolean);
  begin
   while OpenedBrackets <> 0 do
    begin
     if Hard then
      Expression:=New(PBracketExpression, Init(Expression, Tokenizer, @Self))
     else
      if Tokenizer^.NextSoft([tmCloseBracket]) = nil then
       Break
      else
       Expression:=New(PSoftBracketExpression, Init(Expression, @Self));

     Dec(OpenedBrackets);
    end;
  end;
 procedure DoStringExpression(var Expression: PExpression);
  var
   TempExpression: PStringExpression;
   Token: PToken;
  begin
   TempExpression:=ParseStringExpression(Tokenizer, True);

   CheckCloseBrackets(PExpression(TempExpression), False);

   Token:=Tokenizer^.Next([tmSmaller, tmLarger, tmEqual]);

   case Token^.Mode of
    tmSmaller:
     begin
      Token:=Tokenizer^.NextSoft([tmEqual, tmLarger]);

      if Token = nil then
       Expression:=New(PSmallerStringBooleanExpression, Init(TempExpression,
          False,
          ParseStringExpression(Tokenizer, True), @Self))
      else
       case Token^.Mode of
        tmEqual: Expression:=New(PSmallerStringBooleanExpression, Init(TempExpression,
                    True,
                    ParseStringExpression(Tokenizer, True), @Self));
        tmLarger: Expression:=New(PEqualStringBooleanExpression, Init(TempExpression,
                     True,
                     ParseStringExpression(Tokenizer, True), @Self));
       else
        Tokenizer^.BrainIsDead;
       end;
     end;
    tmLarger: Expression:=New(PLargerStringBooleanExpression, Init(TempExpression,
                 Tokenizer^.NextSoft([tmEqual]) <> nil,
                 ParseStringExpression(Tokenizer, True), @Self));
    tmEqual: Expression:=New(PEqualStringBooleanExpression, Init(TempExpression,
                 False,
                 ParseStringExpression(Tokenizer, True), @Self));
   else
    Tokenizer^.BrainIsDead;
   end;

   CheckCloseBrackets(Expression, False);
  end;
 procedure DoNumberExpression(var Expression: PExpression);
  var
   TempExpression: PNumberExpression;
   Token: PToken;
  begin
   TempExpression:=ParseNumberExpression(Tokenizer, True, []);

   CheckCloseBrackets(PExpression(TempExpression), False);

   Token:=Tokenizer^.Next([tmSmaller, tmLarger, tmEqual]);

   case Token^.Mode of
    tmSmaller:
     begin
      Token:=Tokenizer^.NextSoft([tmEqual, tmLarger]);

      if Token = nil then
       Expression:=New(PSmallerNumberBooleanExpression, Init(TempExpression,
          False,
          ParseNumberExpression(Tokenizer, True, []), @Self))
      else
       case Token^.Mode of
        tmEqual: Expression:=New(PSmallerNumberBooleanExpression, Init(TempExpression,
                    True,
                    ParseNumberExpression(Tokenizer, True, []), @Self));
        tmLarger: Expression:=New(PEqualNumberBooleanExpression, Init(TempExpression,
                     True,
                     ParseNumberExpression(Tokenizer, True, []), @Self));
       else
        Tokenizer^.BrainIsDead;
       end;
     end;
    tmLarger: Expression:=New(PLargerNumberBooleanExpression, Init(TempExpression,
                 Tokenizer^.NextSoft([tmEqual]) <> nil,
                 ParseNumberExpression(Tokenizer, True, []), @Self));
    tmEqual: Expression:=New(PEqualNumberBooleanExpression, Init(TempExpression,
                 False,
                 ParseNumberExpression(Tokenizer, True, []), @Self));
   else
    Tokenizer^.BrainIsDead;
   end;

   CheckCloseBrackets(Expression, False);
  end;
 procedure DoBooleanExpression(var Expression: PExpression);
  begin
   Expression:=PBooleanExpression(Identifiers^.SeekBooleanExpressionProto(Tokenizer,
     Tokenizer^.Next([tmToken]))^.Create(Tokenizer, @Self));

   CheckCloseBrackets(Expression, False);
  end;
 procedure ContinueBooleanExpression(var Expression: PExpression);
  var
   Identifier: PIdentifier;
   Token: PToken;
  begin
   repeat
    Token:=Tokenizer^.NextSoft(BooleanExpressionTokens);

    if Token <> nil then
     case Token^.Mode of
      tmToken:
       begin
        Identifier:=Identifiers^.SeekIdentifier(Token);

        if (Identifier <> nil) and (Identifier^.Mode = imBooleanOperatorProto) then
         Expression:=PBooleanExpression(POperatorProto(Identifier^.Proto)^.CreateEx(Expression, Tokenizer, @Self))
        else
         Tokenizer^.Rewind;
       end;
     else
      Tokenizer^.BrainIsDead;
     end;

    CheckCloseBrackets(Expression, False);

    Token:=Tokenizer^.NextSoft([tmSmaller, tmEqual]);

    if Token = nil then
     Break
    else
     case Token^.Mode of
      tmSmaller:
       begin
        Tokenizer^.Next([tmLarger]);

        Expression:=New(PEqualBooleanBooleanExpression, Init(PBooleanExpression(Expression),
           True,
           ParseBooleanExpression(Tokenizer, True), @Self));
       end;
      tmEqual:
       begin
        Expression:=New(PEqualBooleanBooleanExpression, Init(PBooleanExpression(Expression),
                  False,
                  ParseBooleanExpression(Tokenizer, True), @Self));
       end;
     else
      Tokenizer^.BrainIsDead;
     end;

    CheckCloseBrackets(Expression, False);
   until False;
  end;
 var
  Identifier: PIdentifier;
  Expression: PExpression;
  Token: PToken;
 begin
  OpenedBrackets:=0;

  CheckOpenBrackets;

  Token:=Tokenizer^.Next([tmToken, tmMinus, tmNumber, tmString]);

  case Token^.Mode of
   tmString:
    begin
     Tokenizer^.Rewind;

     DoStringExpression(Expression);
    end;
   tmMinus, tmNumber:
    begin
     Tokenizer^.Rewind;

     DoNumberExpression(Expression);
    end;
   tmToken:
    begin
     Identifier:=Identifiers^.SeekIdentifier(Token);

     if Identifier = nil then
      Tokenizer^.UnknownIdentifier(Token)
     else
      Tokenizer^.Rewind;

     case Identifier^.Mode of
      imStringExpressionProto: DoStringExpression(Expression);
      imNumberExpressionProto: DoNumberExpression(Expression);
      imBooleanExpressionProto: DoBooleanExpression(Expression);
     else
      Tokenizer^.Error('boolean, string or number token expected, ' +
                       Token^.Value^ + ' ' +
                       StrPas(IdentifierModeName[Identifier^.Mode]) + ' got');
     end;
    end;
  else
   Tokenizer^.BrainIsDead;
  end;

  ContinueBooleanExpression(Expression);

  CheckCloseBrackets(Expression, False);

  ContinueBooleanExpression(Expression);

  ParseBooleanExpression:=PBooleanExpression(Expression);
 end;

function TActions.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  Execute:=Code^.Execute(Data);
 end;

destructor TActions.Done;
 begin
  Dispose(Code, Done);
  Dispose(Identifiers, Done);

  inherited Done;
 end;

end.