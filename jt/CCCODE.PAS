unit ccCode;

interface
uses
     Objects,
     Strings,

     ccCmn,
     ccAtom,
     ccIdent,
     ccAPI,
     ccToken,

     Wizard;

type
 PExecuteData = Pointer;

 PCode = ^TCode;
 TCode = object(TCollection)
  Owner: PAtom;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PAtom; const TokenizerFlags: TTokenizerFlags);
  procedure Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags); virtual;
  procedure ParseAction(const Tokenizer: PTokenizer; const Token: PToken); virtual;
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  function IsContinuableExecuteResult(const ExecuteResult: TExecuteResult): Boolean; virtual;
 end;

 PExtendedCode = ^TExtendedCode;
 TExtendedCode = object(TCode)
  procedure Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags); virtual;
 end;

implementation
uses
     ccAction,
     ccOper,
     ccExpr,
     ccProto;

{ TCode }

constructor TCode.Init(const Tokenizer: PTokenizer; const AOwner: PAtom; const TokenizerFlags: TTokenizerFlags);
 begin
  inherited Init($8, $8);

  Owner:=AOwner;

  Parse(Tokenizer, TokenizerFlags);
 end;

procedure TCode.Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags);
 var
  Token: PToken;
 begin
  if tfAllowBreak in TokenizerFlags then
   if PActions(Owner)^.Identifiers^.SeekIdentifierEx('BREAK') = nil then
    PActions(Owner)^.Identifiers^.AddIdentifier(imActionProto, New(PProtoCreator, Init('BREAK', breakCreator)));

  if tfAllowContinue in TokenizerFlags then
   if PActions(Owner)^.Identifiers^.SeekIdentifierEx('CONTINUE') = nil then
    PActions(Owner)^.Identifiers^.AddIdentifier(imActionProto, New(PProtoCreator, Init('CONTINUE', continueCreator)));

  if PActions(Owner)^.Identifiers^.SeekIdentifierEx('EXIT') = nil then
   PActions(Owner)^.Identifiers^.AddIdentifier(imActionProto, New(PProtoCreator, Init('EXIT', exitCreator)));

  if tfRepeatUntil in TokenizerFlags then
   begin
    Token:=Tokenizer^.Next([tmToken]);

    while Token^.Value^ <> 'UNTIL' do
     begin
      ParseAction(Tokenizer, Token);

      Token:=Tokenizer^.Next([tmSemicolon, tmToken]);

      if Token^.Mode = tmSemicolon then
       Token:=Tokenizer^.Next([tmToken]);
     end;
   end
  else
   begin
    Token:=Tokenizer^.Next([tmOpenBrace, tmToken]);

    if Token^.Mode = tmToken then
     ParseAction(Tokenizer, Token)
    else
     repeat
      Token:=Tokenizer^.Next([tmCloseBrace, tmToken]);

      if Token^.Mode = tmToken then
       begin
        ParseAction(Tokenizer, Token);

        Token:=Tokenizer^.Next([tmSemicolon, tmCloseBrace]);
       end;
     until Token^.Mode = tmCloseBrace;

    if tfSemicolonNecessary in TokenizerFlags then
     Tokenizer^.Next([tmSemicolon]);
   end;
 end;

procedure TCode.ParseAction(const Tokenizer: PTokenizer; const Token: PToken);
 var
  Identifier: PIdentifier;
  Atom: PAtom;
 begin
  Identifier:=PActions(Owner)^.Identifiers^.SeekIdentifier(Token);

  if Identifier = nil then
   Tokenizer^.UnknownIdentifier(Token);

  case Identifier^.Mode of
   imStringExpressionProto:
    begin
     if not Identifier^.Proto^.Assignable then
      Tokenizer^.AssignableExpressionExpected(etString);

     Tokenizer^.Next([tmColon]);
     Tokenizer^.Next([tmEqual]);

     Atom:=New(PStringAssigner, Init(PStringExpression(PExpressionProto(Identifier^.Proto)^.Expression), Tokenizer,
      PActions(Owner)));
    end;
   imNumberExpressionProto:
    begin
     if not Identifier^.Proto^.Assignable then
      Tokenizer^.AssignableExpressionExpected(etNumber);

     Tokenizer^.Next([tmColon]);
     Tokenizer^.Next([tmEqual]);

     Atom:=New(PNumberAssigner, Init(PNumberExpression(PExpressionProto(Identifier^.Proto)^.Expression), Tokenizer,
      PActions(Owner)));
    end;
   imBooleanExpressionProto:
    begin
     if not Identifier^.Proto^.Assignable then
      Tokenizer^.AssignableExpressionExpected(etBoolean);

     Tokenizer^.Next([tmColon]);
     Tokenizer^.Next([tmEqual]);

     Atom:=New(PBooleanAssigner, Init(PBooleanExpression(PExpressionProto(Identifier^.Proto)^.Expression), Tokenizer,
      PActions(Owner)));
    end;
   imActionProto: Atom:=PActions(Owner)^.Identifiers^.SeekActionProto(Tokenizer, Token)^.Create(Tokenizer, Owner);
  else
   Tokenizer^.Error('string, number or boolean expression or action expected, but ' +
                    Token^.Value^ + ' ' +
                    StrPas(IdentifierModeName[Identifier^.Mode]) + ' got');
  end;

  if Atom <> nil then
   Insert(Atom);
 end;

function TCode.Execute(const Data: PExecuteData): TExecuteResult;
 function Perform(const Action: PAction): Boolean; far;
  var
   ExecuteResult: TExecuteResult;
  begin
   ExecuteResult:=Action^.Execute(Data);

   if IsContinuableExecuteResult(ExecuteResult) then
    Perform:=False
   else
    begin
     Execute:=ExecuteResult;

     Perform:=True;
    end;
  end;
 begin
  if dbgCodeExecute.Enabled then
   if Owner = nil then
    dbgCodeExecute.Log('started <no name> code (sptr=' + Long2Str(SPtr) + ')')
   else
    dbgCodeExecute.Log('started ' + Owner^.Name^ + ' code (sptr=' + Long2Str(SPtr) + ')');

  Execute:=erOk;

  FirstThat(@Perform);

  if dbgCodeExecute.Enabled then
   if Owner = nil then
    dbgCodeExecute.Log('ended <no name> code (sptr=' + Long2Str(SPtr) + ')')
   else
    dbgCodeExecute.Log('ended ' + Owner^.Name^ + ' code (sptr=' + Long2Str(SPtr) + ')');
 end;

function TCode.IsContinuableExecuteResult(const ExecuteResult: TExecuteResult): Boolean;
 begin
  IsContinuableExecuteResult:=ExecuteResult = erOk;
 end;

{ TExtendedCode }

procedure TExtendedCode.Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags);
 var
  Token: PToken;
 begin
  Token:=Tokenizer^.Next([tmOpenBrace, tmToken]);

  while Token^.Mode <> tmOpenBrace do
   begin
    PActions(Owner)^.Identifiers^.SeekExtendedProto(Tokenizer, Token)^.Create(Tokenizer, Owner);

    Token:=Tokenizer^.Next([tmOpenBrace, tmToken]);
   end;

  Tokenizer^.Rewind;

  inherited Parse(Tokenizer, TokenizerFlags);
 end;

end.