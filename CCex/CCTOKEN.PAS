unit ccToken;

interface
uses
     Objects,
     Strings,

     Wizard,

     ccAPI,
     ccDepend;

type
 PToken = ^TToken;
 TToken = object(TObject)
  Line, Pos: Integer;
  Mode: TTokenMode;
  Value: PString;
  Number: Longint;

  constructor InitSimple(const ALine, APos: Integer; const AMode: TTokenMode);
  constructor InitToken(const ALine, APos: Integer; const AValue: String);
  constructor InitString(const ALine, APos: Integer; const AValue: String);
  constructor InitNumber(const ALine, APos: Integer; const ANumber: Longint);
  destructor Done; virtual;
 end;

 PTokenizer = ^TTokenizer;
 TTokenizer = object(TObject)
  FName: PString;
  Line, Pos, TokenNo: xInteger;
  Tokens: PCollection;

  constructor Init(const AFName: String);
  destructor Done; virtual;
 public
  procedure Error(const Message: String);
  function Next(const Modes: TTokenModes): PToken;
  function NextSoft(const Modes: TTokenModes): PToken;
  procedure Rewind;
 public
  Tokenizing: Boolean;

  procedure Tokenize;
 public
  procedure DuplicateIdentifier(const Token: PToken);
  procedure DuplicateIdentifierEx(const Name: String);
  procedure UnknownIdentifier(const Token: PToken);
  procedure AssignableExpressionExpected(const ExpressionType: TExpressionType);
  procedure UnexpectedCloseBracket;
  procedure BrainIsDead;
 public
  procedure OpenBracket;
  procedure CloseBracket;
 end;

const
 TokenModeName: array[TTokenMode] of PChar =
                                ('tmToken',
                                 'tmComma',
                                 'tmSemicolon',
                                 'tmOpenBrace',
                                 'tmCloseBrace',
                                 'tmOpenBracket',
                                 'tmCloseBracket',
                                 'tmString',
                                 'tmNumber',
                                 'tmColon',
                                 'tmEqualsSign',
                                 'tmPlus',
                                 'tmMinus',
                                 'tmAsterik',
                                 'tmSlash',
                                 'tmSmaller',
                                 'tmLarger',
                                 'tmEnd');

 TokenModeShortName: array[TTokenMode] of PChar =
                                ('token',
                                 ''',''',
                                 ''';''',
                                 '''{''',
                                 '''}''',
                                 '''(''',
                                 ''')''',
                                 'string',
                                 'number',
                                 ''':''',
                                 '''=''',
                                 '''+''',
                                 '''-''',
                                 '''*''',
                                 '''/''',
                                 '''<''',
                                 '''>''',
                                 'EOF');

 ExpressionTypeName: array[TExpressionType] of PChar =
                                ('string',
                                 'number',
                                 'boolean');

 EmptyValue     : String[1] = '';

implementation
uses
     PlugAPI,

     ccCmn,
     ccAction,
     ccExpr;

{ GetTokenModesName }

function GetTokenModesName(const Modes: TTokenModes): String;
 var
  Names: PStringCollection;
  Mode: TTokenMode;
  Name: String;
  K: xInteger;
 begin
  Names:=New(PStringCollection, Init($10, $10));

  for Mode:=Low(TokenModeShortName) to High(TokenModeShortName) do
   if Mode in Modes then
    Names^.Insert(NewStr(StrPas(TokenModeShortName[Mode])));

  if Names^.Count = 0 then
   GetTokenModesName:='cocaine'
  else
   if Names^.Count = 1 then
    GetTokenModesName:=PString(Names^.At(0))^
   else
    begin
     Name:=PString(Names^.At(0))^;

     for K:=1 to Names^.Count - 2 do
      Name:=Name + ', ' + PString(Names^.At(K))^;

     GetTokenModesName:=Name + ' or ' + PString(Names^.At(Names^.Count - 1))^;
    end;

  Dispose(Names, Done);
 end;

{ TToken }

constructor TToken.InitSimple(const ALine, APos: Integer; const AMode: TTokenMode);
 begin
  Line:=ALine;
  Pos:=APos;
  Mode:=AMode;
 end;

constructor TToken.InitToken(const ALine, APos: Integer; const AValue: String);
 begin
  Line:=ALine;
  Pos:=APos;
  Mode:=tmToken;

  if AValue = '' then
   Value:=@EmptyValue
  else
   Value:=NewStr(AValue);
 end;

constructor TToken.InitString(const ALine, APos: Integer; const AValue: String);
 begin
  Line:=ALine;
  Pos:=APos;
  Mode:=tmString;

  if AValue = '' then
   Value:=@EmptyValue
  else
   Value:=NewStr(AValue);
 end;

constructor TToken.InitNumber(const ALine, APos: Integer; const ANumber: Longint);
 begin
  Line:=ALine;
  Pos:=APos;
  Mode:=tmNumber;
  Number:=ANumber;
 end;

destructor TToken.Done;
 begin
  if (Mode in [tmString, tmToken]) and (Value <> @EmptyValue) then
   DisposeStr(Value);
 end;

{ TTokenizer }

constructor TTokenizer.Init(const AFName: String);
 begin
  inherited Init;

  FName:=NewStr(AFName);

  Tokens:=New(PCollection, Init($1000, $1000));

  TokenNo:=0;
 end;

destructor TTokenizer.Done;
 begin
  Dispose(Tokens, Done);

  DisposeStr(FName);

  inherited Done;
 end;

{ public methods }

procedure TTokenizer.Error(const Message: String);
 var
  Token: PToken;
 begin
  if Tokenizing then
   depError(FName^ + '(' + Long2Str(Line) +
                     ',' + Long2Str(Pos) +
                     '): ' + Message)
  else
   begin
    Token:=Tokens^.At(TokenNo);

    depError(FName^ + '(' + Long2Str(Token^.Line) +
                      ',' + Long2Str(Token^.Pos) +
                      '): ' + Message)
   end;
 end;

function TTokenizer.Next(const Modes: TTokenModes): PToken;
 var
  Token: PToken;
 begin
  Token:=Tokens^.At(TokenNo);

  if dbgTokenizer.Enabled then
   case Token^.Mode of
    tmToken, tmString: dbgTokenizer.Log('Next(' + Long2Str(TokenNo) + '): ' + StrPas(TokenModeName[Token^.Mode]) + ' "' +
     Token^.Value^ + '" (' + Long2Str(Token^.Line) + ',' + Long2Str(Token^.Pos) + ')');
    tmNumber: dbgTokenizer.Log('Next(' + Long2Str(TokenNo) + '): ' + StrPas(TokenModeName[Token^.Mode]) + ' ' +
     Long2Str(Token^.Number) + ' (' + Long2Str(Token^.Line) + ',' + Long2Str(Token^.Pos) + ')');
   else
    dbgTokenizer.Log('Next(' + Long2Str(TokenNo) + '): ' + StrPas(TokenModeName[Token^.Mode]) + ' (' +
     Long2Str(Token^.Line) + ',' + Long2Str(Token^.Pos) + ')');
   end;

  if not (Token^.Mode in Modes) then
   Error(StrPas(TokenModeShortName[Token^.Mode]) + ' got, but ' + GetTokenModesName(Modes) + ' expected');

  Next:=Token;

  Inc(TokenNo);

  if TokenNo > Tokens^.Count - 1 then
   TokenNo:=Tokens^.Count - 1;
 end;

function TTokenizer.NextSoft(const Modes: TTokenModes): PToken;
 var
  Token: PToken;
 begin
  Token:=Tokens^.At(TokenNo);

  if dbgTokenizer.Enabled then
   case Token^.Mode of
    tmToken, tmString: dbgTokenizer.Log('NextSoft(' + Long2Str(TokenNo) + '): ' + StrPas(TokenModeName[Token^.Mode]) + ' "' +
     Token^.Value^ + '"');
    tmNumber: dbgTokenizer.Log('NextSoft(' + Long2Str(TokenNo) + '): ' + StrPas(TokenModeName[Token^.Mode]) + ' ' +
     Long2Str(Token^.Number));
   else
    dbgTokenizer.Log('NextSoft(' + Long2Str(TokenNo) + '): ' + StrPas(TokenModeName[Token^.Mode]));
   end;

  if not (Token^.Mode in Modes) then
   NextSoft:=nil
  else
   begin
    NextSoft:=Token;

    Inc(TokenNo);

    if TokenNo > Tokens^.Count - 1 then
     TokenNo:=Tokens^.Count - 1;
   end;
 end;

procedure TTokenizer.Rewind;
 begin
  Dec(TokenNo);

  if dbgTokenizer.Enabled then
   dbgTokenizer.Log('Rewind(' + Long2Str(TokenNo) + ')');

  if TokenNo < 0 then
   dbgTokenizer.Log('invalid rewind');
 end;

{ public methods }

procedure TTokenizer.Tokenize;
 var
  F: Text;
  S, Token: String;
  Mode: (pmNormal, pmText, pmNumber);
 procedure AddSimpleToken(const TokenMode: TTokenMode);
  begin
   Tokens^.Insert(New(PToken, InitSimple(Line, Pos, TokenMode)));

   Token:='';
  end;
 procedure AddTokenToken;
  var
   Number: Longint;
  begin
   case Mode of
    pmNormal: Tokens^.Insert(New(PToken, InitToken(Line, Pos, Token)));
    pmNumber:
     if not Str2Longint(Token, Number) then
      Error('invalid number')
     else
      begin
       Tokens^.Insert(New(PToken, InitNumber(Line, Pos, Number)));

       Mode:=pmNormal;
      end;
   end;

   Token:='';
  end;
 procedure AddStringToken;
  begin
   Tokens^.Insert(New(PToken, InitString(Line, Pos, Token)));

   Token:='';
  end;
 begin
  Line:=0;

  Tokenizing:=True;

  if IOResult <> 0 then;

  Assign(F, GetPString(ScriptsPath) + FName^);
  Reset(F);

  if InOutRes <> 0 then
   Error('unable to open, rc=' + Long2Str(IOResult));

  while not Eof(F) do
   begin
    Inc(Line);

    ReadLn(F, S);

    if S = '' then
     Continue;

    Pos:=1;

    Mode:=pmNormal;

    Token:='';

    while Pos <= Length(S) do
     begin
      case S[Pos] of
       '$':
        case Mode of
         pmNormal:
          if Token = '' then
           begin
            Token:='$';

            Mode:=pmNumber;
           end
          else
           Error('invalid character "$"');
         pmText: Token:=Token + '$';
         pmNumber: Error('invalid character "$"');
        end;
       '0'..'9':
        case Mode of
         pmNormal:
          if Token = '' then
           begin
            Token:=S[Pos];

            Mode:=pmNumber;
           end
          else
           Token:=Token + S[Pos];
         pmText, pmNumber: Token:=Token + S[Pos];
        end;
       '''':
        case Mode of
         pmNormal:
          if Token = '' then
           Mode:=pmText
          else
           Error('token divider expected');
         pmText:
          if (Pos < Length(S)) and (S[Pos + 1] = '''') then
           begin
            Token:=Token + '''';

            Inc(Pos);
           end
          else
           begin
            AddStringToken;

            Mode:=pmNormal;
           end;
        end;
      else
       case Mode of
        pmText: Token:=Token + S[Pos];
        pmNormal, pmNumber:
         case S[Pos] of
          '/':
           if (Pos <> Length(S)) and (S[Pos + 1] = '/') then
            Break
           else
            begin
             if Token <> '' then
              AddTokenToken;

             AddSimpleToken(tmSlash);
            end;
          ' ', ',', ';', '{', '}', '(', ')', ':', '=', '+', '-', '*', '<', '>':
           begin
            if Token <> '' then
             AddTokenToken;

            case S[Pos] of
             ',': AddSimpleToken(tmComma);
             ';': AddSimpleToken(tmSemicolon);
             '{': AddSimpleToken(tmOpenBrace);
             '}': AddSimpleToken(tmCloseBrace);
             '(': AddSimpleToken(tmOpenBracket);
             ')': AddSimpleToken(tmCloseBracket);
             ':': AddSimpleToken(tmColon);
             '=': AddSimpleToken(tmEqual);
             '+': AddSimpleToken(tmPlus);
             '-': AddSimpleToken(tmMinus);
             '*': AddSimpleToken(tmAsterik);
             '<': AddSimpleToken(tmSmaller);
             '>': AddSimpleToken(tmLarger);
            end;
           end;
         else
          case Mode of
           pmNumber:
            begin
             S[Pos]:=Upcase(S[Pos]);

             if (Token[1] <> '$') or not (S[Pos] in ['A'..'F']) then
              Error('invalid character "' + S[Pos] + '"')
             else
              Token:=Token + S[Pos];
            end;
          else
           S[Pos]:=Upcase(S[Pos]);

           if not (S[Pos] in ['_', 'A'..'Z', '0'..'9']) then
            Error('invalid character "' + S[Pos] + '"')
           else
            Token:=Token + S[Pos];
          end;
         end;
       end;
      end;

      Inc(Pos);
     end;

    if Mode = pmText then
     Error('string constant exceeds line')
    else
     if Token <> '' then
      AddTokenToken;
   end;

  Close(F);

  AddSimpleToken(tmEnd);

  if IOResult <> 0 then;

  Tokenizing:=False;
 end;

{ public methods }

procedure TTokenizer.DuplicateIdentifier(const Token: PToken);
 begin
  DuplicateIdentifierEx(Token^.Value^);
 end;

procedure TTokenizer.DuplicateIdentifierEx(const Name: String);
 begin
  Error('duplicate identifier "' + Name + '"');
 end;

procedure TTokenizer.UnknownIdentifier(const Token: PToken);
 begin
  Error('unknown identifier "' + Token^.Value^ + '"');
 end;

procedure TTokenizer.AssignableExpressionExpected(const ExpressionType: TExpressionType);
 begin
  Error('assignable ' + StrPas(ExpressionTypeName[ExpressionType]) + ' expression expected');
 end;

procedure TTokenizer.UnexpectedCloseBracket;
 begin
  Error('unexpected '')''');
 end;

procedure TTokenizer.BrainIsDead;
 begin
  Error('brain is dead');
 end;

{ public methods }

procedure TTokenizer.OpenBracket;
 begin
  Next([tmOpenBracket]);
 end;

procedure TTokenizer.CloseBracket;
 begin
  Next([tmCloseBracket]);
 end;

end.
