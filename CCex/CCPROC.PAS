unit ccProc;

interface
uses
     Objects,
     Strings,

     ccCmn,
     ccAPI,
     ccAtom,
     ccAction,
     ccDepend,
     ccExpr,
     ccIdent,
     ccToken,
     ccProto,
     ccCode,

     Wizard;

type
 TPrefixMode = (pmNormal, pmVar, pmConst);

 { procedure name(arg1, arg2, arg3) code; }

 PArgument = ^TArgument;
 TArgument = object(TAtom)
  PrefixMode: TPrefixMode;
  ExpressionType: TExpressionType;
  Identifier: PIdentifier;

  constructor Init(const APrefixMode: TPrefixMode; const AExpressionType: TExpressionType; const AIdentifier: PIdentifier;
    const AOwner: PAtom);
 end;

 PArguments = ^TArguments;
 TArguments = object(TCollection)
 end;

 PProcedure = ^TProcedure;
 TProcedure = object(TActions)
  Arguments: PArguments;

  constructor Init(const AOwner: PActions; const Tokenizer: PTokenizer);
  destructor Done; virtual;
 public
  function CheckArgumentsStart(const Tokenizer: PTokenizer): Boolean; virtual;
  procedure ParseSuffix(const Tokenizer: PTokenizer); virtual;
 end;

 PFunction = ^TFunction;
 TFunction = object(TProcedure)
  ResultType: TExpressionType;
  ResultExpression: PExpression;
 public
  function CheckArgumentsStart(const Tokenizer: PTokenizer): Boolean; virtual;
  procedure ParseSuffix(const Tokenizer: PTokenizer); virtual;
 end;

 PProcedureProto = ^TProcedureProto;
 TProcedureProto = object(TProto)
  Proc: PProcedure;

  constructor Init(const AProc: PProcedure);
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
  destructor Done; virtual;
 end;

 { name(param1, param2, param3); }

 PParametersReserveValue = ^TParametersReserveValue;
 TParametersReserveValue = object(TObject)
  Expression: PExpression;
  Data: Pointer;
  DataSize: xInteger;
  ExecuteData: PExecuteData;

  constructor Init(const AExecuteData: PExecuteData; const AExpression: PExpression);
  destructor Done; virtual;
 end;

 PParametersReserveThunk = ^TParametersReserveThunk;
 TParametersReserveThunk = object(TObject)
  ExpressionThunk: PExpressionThunk;
  Original: PExpression;

  constructor Init(const AExpressionThunk: PExpressionThunk);
  destructor Done; virtual;
 end;

 PParametersReservation = ^TParametersReservation;
 TParametersReservation = object(TCollection)
 end;

 PParameters = ^TParameters;
 TParameters = object(TCollection)
  Proc: PProcedure;
  Arguments: PArguments;

  constructor Init(const Tokenizer: PTokenizer; const Owner: PActions; const AProc: PProcedure);
 public
  function Prepare(const Data: PExecuteData): PParametersReservation;
 end;

 PProcedureAction = ^TProcedureAction;
 TProcedureAction = object(TAction)
  Parameters: PParameters;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions; const Proc: PProcedure);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 PFunctionProto = ^TFunctionProto;
 TFunctionProto = object(TProto)
  Func: PFunction;

  constructor Init(const AFunc: PFunction);
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
  destructor Done; virtual;
 end;

 PFunctionExpression = ^TFunctionExpression;
 TFunctionExpression = object(TExpression)
  Parameters: PParameters;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions; const Func: PProcedure);
  function Size: xInteger; virtual;
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

const
 PrefixModeName: array[TPrefixMode] of PChar = ('',
                                                'var ',
                                                'const ');

implementation

{ TArgument }

constructor TArgument.Init(const APrefixMode: TPrefixMode; const AExpressionType: TExpressionType;
   const AIdentifier: PIdentifier; const AOwner: PAtom);
 begin
  inherited Init('arg ' + StrPas(PrefixModeName[APrefixMode]) +
                          AIdentifier^.Proto^.Name^ + ': ' +
                          StrPas(ExpressionTypeName[AExpressionType]) + ' of ' +
                          AOwner^.Name^, AOwner);

  PrefixMode:=APrefixMode;
  ExpressionType:=AExpressionType;
  Identifier:=AIdentifier;
 end;

{ TProcedure }

constructor TProcedure.Init(const AOwner: PActions; const Tokenizer: PTokenizer);
 var
  ExpressionType: TExpressionType;
  PrefixMode: TPrefixMode;
  Expression: PExpression;
  Identifier: PIdentifier;
  Token: PToken;
 begin
  Token:=Tokenizer^.Next([tmToken]);

  if AOwner^.Identifiers^.SeekIdentifier(Token) <> nil then
   Tokenizer^.DuplicateIdentifier(Token);

  TAction.Init(Token^.Value^, AOwner);

  Identifiers:=New(PIdentifiers, Init(PActions(Owner)^.Identifiers, @Self));

  Arguments:=New(PArguments, Init($2, $2));

  if CheckArgumentsStart(Tokenizer) then
   begin
    Token:=Tokenizer^.Next([tmToken]);

    repeat
     if Token^.Mode = tmSemicolon then
      Token:=Tokenizer^.Next([tmToken]);

     if Token^.Value^ = 'STRING' then ExpressionType:=etString else
     if Token^.Value^ = 'NUMBER' then ExpressionType:=etNumber else
     if Token^.Value^ = 'BOOLEAN' then ExpressionType:=etBoolean else
      Tokenizer^.Error('STRING, NUMBER or BOOLEAN expected');

     Token:=Tokenizer^.Next([tmToken]);

     if Token^.Value^ = 'VAR' then
      begin
       PrefixMode:=pmVar;

       Token:=Tokenizer^.Next([tmToken]);
      end else
     if Token^.Value^ = 'CONST' then
      begin
       PrefixMode:=pmConst;

       Token:=Tokenizer^.Next([tmToken]);
      end
     else
      PrefixMode:=pmNormal;

     repeat
      if Token^.Mode = tmComma then
       Token:=Tokenizer^.Next([tmToken]);

      if Identifiers^.SeekIdentifier(Token) <> nil then
       Tokenizer^.DuplicateIdentifier(Token);

      case PrefixMode of
       pmNormal:
        begin
         case ExpressionType of
          etString: Expression:=New(PVariableStringExpression, Init(Token^.Value^, @Self));
          etNumber: Expression:=New(PVariableNumberExpression, Init(Token^.Value^, @Self));
          etBoolean: Expression:=New(PVariableBooleanExpression, Init(Token^.Value^, @Self));
         end;

         Expression^.SetName(Token^.Value^ + ' (' + Expression^.Name^ + ')');
        end;
       pmConst:
        begin
         Expression:=New(PConstantExpressionThunk, Init(@Self, nil));

         Expression^.SetName('const ' + Token^.Value^ + ' (' + Expression^.Name^ + ')');
        end;
       pmVar:
        begin
         Expression:=New(PExpressionThunk, Init(@Self, nil));

         Expression^.SetName('var ' + Token^.Value^ + ' (' + Expression^.Name^ + ')');
        end;
      end;

      case ExpressionType of
       etString: Identifier:=Identifiers^.AddIdentifier(imStringExpressionProto, New(PExpressionProto, Init(Token^.Value^,
         Expression)));
       etNumber: Identifier:=Identifiers^.AddIdentifier(imNumberExpressionProto, New(PExpressionProto, Init(Token^.Value^,
         Expression)));
       etBoolean: Identifier:=Identifiers^.AddIdentifier(imBooleanExpressionProto, New(PExpressionProto, Init(Token^.Value^,
         Expression)));
      end;

      Arguments^.Insert(New(PArgument, Init(PrefixMode, ExpressionType, Identifier, @Self)));

      Token:=Tokenizer^.Next([tmSemicolon, tmComma, tmCloseBracket]);
     until Token^.Mode <> tmComma;
    until Token^.Mode = tmCloseBracket;
   end
  else
   Tokenizer^.Rewind;

  ParseSuffix(Tokenizer);

  Code:=New(PExtendedCode, Init(Tokenizer, @Self, [tfSemicolonNecessary]));
 end;

destructor TProcedure.Done;
 begin
  Dispose(Arguments, Done);

  inherited Done;
 end;

{ public methods }

function TProcedure.CheckArgumentsStart(const Tokenizer: PTokenizer): Boolean;
 begin
  CheckArgumentsStart:=Tokenizer^.Next([tmToken, tmOpenBracket, tmOpenBrace])^.Mode = tmOpenBracket;
 end;

procedure TProcedure.ParseSuffix(const Tokenizer: PTokenizer);
 begin
  if PActions(Owner)^.Identifiers^.SeekIdentifierEx(Name^) <> nil then
   Tokenizer^.Error('duplicate identifier "' + Name^ + '"');

  PActions(Owner)^.Identifiers^.AddIdentifier(imActionProto, New(PProcedureProto, Init(@Self)));
 end;

{ TFunction }

function TFunction.CheckArgumentsStart(const Tokenizer: PTokenizer): Boolean;
 begin
  CheckArgumentsStart:=Tokenizer^.Next([tmToken, tmOpenBracket, tmOpenBrace, tmColon])^.Mode = tmOpenBracket;
 end;

procedure TFunction.ParseSuffix(const Tokenizer: PTokenizer);
 const
  ResultName: String[6] = 'RESULT';
 var
  Token: PToken;
  Index: xInteger;
 begin
  if Identifiers^.Search(@ResultName, Index) then
   Tokenizer^.DuplicateIdentifierEx(ResultName);

  Tokenizer^.Next([tmColon]);

  Token:=Tokenizer^.Next([tmToken]);

  if Token^.Value^ = 'STRING' then ResultType:=etString else
  if Token^.Value^ = 'NUMBER' then ResultType:=etNumber else
  if Token^.Value^ = 'BOOLEAN' then ResultType:=etBoolean else
   Tokenizer^.Error('STRING, NUMBER or BOOLEAN expected');

  case ResultType of
   etString: ResultExpression:=New(PVariableStringExpression, Init(ResultName, @Self));
   etNumber: ResultExpression:=New(PVariableNumberExpression, Init(ResultName, @Self));
   etBoolean: ResultExpression:=New(PVariableBooleanExpression, Init(ResultName, @Self));
  else
   Tokenizer^.BrainIsDead;
  end;

  PActions(Owner)^.Identifiers^.AddIdentifier(ExpressionTypeToIdentifier[ResultType], New(PFunctionProto, Init(@Self)));

  Identifiers^.AddIdentifier(ExpressionTypeToIdentifier[ResultType], New(PExpressionProto, Init(ResultName,
    ResultExpression)));
 end;

{ TProcedureProto }

constructor TProcedureProto.Init(const AProc: PProcedure);
 begin
  inherited Init(AProc^.Name^);

  Proc:=AProc;
 end;

function TProcedureProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 begin
  Create:=New(PProcedureAction, Init(ATokenizer, AActions, Proc));
 end;

destructor TProcedureProto.Done;
 begin
  Dispose(Proc, Done);

  inherited Done;
 end;

{ TParametersReserveValue }

constructor TParametersReserveValue.Init(const AExecuteData: PExecuteData; const AExpression: PExpression);
 begin
  inherited Init;

  Expression:=AExpression;

  DataSize:=Expression^.Size;

  ExecuteData:=AExecuteData;

  GetMem(Data, DataSize);

  Expression^.Get(ExecuteData, Data^);
 end;

destructor TParametersReserveValue.Done;
 begin
  Expression^.Assign(ExecuteData, Data^);

  FreeMem(Data, DataSize);

  inherited Done;
 end;

{ TParametersReserveThunk }

constructor TParametersReserveThunk.Init(const AExpressionThunk: PExpressionThunk);
 begin
  inherited Init;

  ExpressionThunk:=AExpressionThunk;

  Original:=ExpressionThunk^.Original;
 end;

destructor TParametersReserveThunk.Done;
 begin
  ExpressionThunk^.Original:=Original;

  inherited Done;
 end;

{ TParametersReservation }

{ TParameters }

constructor TParameters.Init(const Tokenizer: PTokenizer; const Owner: PActions; const AProc: PProcedure);
 var
  Expression: PExpression;
  Argument: PArgument;
  K: Longint;
 begin
  inherited Init(AProc^.Arguments^.Count, $2);

  Proc:=AProc;

  Arguments:=Proc^.Arguments;

  if Arguments^.Count = 0 then
   Exit;

  Tokenizer^.Next([tmOpenBracket]);

  for K:=0 to Arguments^.Count - 1 do
   begin
    Argument:=Arguments^.At(K);

    case Argument^.ExpressionType of
     etString: Expression:=Owner^.ParseStringExpression(Tokenizer, True);
     etNumber: Expression:=Owner^.ParseNumberExpression(Tokenizer, True, []);
     etBoolean: Expression:=Owner^.ParseBooleanExpression(Tokenizer, True);
    end;

    if (Argument^.PrefixMode = pmVar) and not Expression^.Assignable then
     Tokenizer^.AssignableExpressionExpected(Argument^.ExpressionType);

    Insert(Expression);

    if K <> Arguments^.Count - 1 then
     Tokenizer^.Next([tmComma]);
   end;

  Tokenizer^.Next([tmCloseBracket]);
 end;

{ public methods }

function TParameters.Prepare(const Data: PExecuteData): PParametersReservation;
 var
  Reservation: PParametersReservation;
  Parameter: PExpression;
  Argument: PArgument;
  Value: array[1..ValueSizeMax] of Byte;
  K: Longint;
 begin
  Reservation:=New(PParametersReservation, Init($0, $4));

  for K:=0 to Count - 1 do
   begin
    Argument:=Arguments^.At(K);
    Parameter:=At(K);

    case Argument^.PrefixMode of
     pmNormal:
      begin
       Reservation^.Insert(New(PParametersReserveValue,
         Init(Data, PExpressionProto(Argument^.Identifier^.Proto)^.Expression)));

       Parameter^.Get(Data, Value);

       PExpressionProto(Argument^.Identifier^.Proto)^.Expression^.Assign(Data, Value);
      end;
     pmConst, pmVar:
      begin
       Reservation^.Insert(New(PParametersReserveThunk,
         Init(PExpressionThunk(PExpressionProto(Argument^.Identifier^.Proto)^.Expression))));

       if dbgRecursion.Enabled then
        dbgRecursion.Log(Argument^.Name^ + ': ' +
                         StrPas(ExpressionTypeName[Argument^.ExpressionType]));

       PExpressionThunk(PExpressionProto(Argument^.Identifier^.Proto)^.Expression)^.Original:=Parameter^.GetOriginal;
      end;
    end;
   end;

  Prepare:=Reservation;
 end;

{ TProcedureAction }

constructor TProcedureAction.Init(const Tokenizer: PTokenizer; const AOwner: PActions; const Proc: PProcedure);
 begin
  inherited Init(Proc^.Name^ + '-caller', AOwner);

  Parameters:=New(PParameters, Init(Tokenizer, AOwner, Proc));
 end;

function TProcedureAction.Execute(const Data: PExecuteData): TExecuteResult;
 var
  Reservation: PParametersReservation;
 begin
  if depStackOverflow then
   Execute:=erStackOverflow
  else
   begin
    Reservation:=Parameters^.Prepare(Data);

    Execute:=Parameters^.Proc^.Execute(Data);

    Dispose(Reservation, Done);
   end;
 end;

destructor TProcedureAction.Done;
 begin
  Dispose(Parameters, Done);

  inherited Done;
 end;

{ TFunctionProto }

constructor TFunctionProto.Init(const AFunc: PFunction);
 begin
  inherited Init(AFunc^.Name^);

  Func:=AFunc;
 end;

function TFunctionProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 begin
  Create:=New(PFunctionExpression, Init(ATokenizer, AActions, Func));
 end;

destructor TFunctionProto.Done;
 begin
  Dispose(Func, Done);

  inherited Done;
 end;

{ TFunctionExpression }

constructor TFunctionExpression.Init(const Tokenizer: PTokenizer; const AOwner: PActions; const Func: PProcedure);
 begin
  inherited Init(Func^.Name^ + '-caller', AOwner);

  Parameters:=New(PParameters, Init(Tokenizer, AOwner, Func));
 end;

function TFunctionExpression.Size: xInteger;
 begin
  case PFunction(Parameters^.Proc)^.ResultType of
   etString: Size:=ValueSizeString;
   etNumber: Size:=ValueSizeNumber;
   etBoolean: Size:=ValueSizeBoolean;
  end;
 end;

procedure TFunctionExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  Reservation: PParametersReservation;
 begin
  if not depStackOverflow then
   begin
    Reservation:=Parameters^.Prepare(nil);

    Parameters^.Proc^.Execute(nil);

    PFunction(Parameters^.Proc)^.ResultExpression^.Get(ExecuteData, Value);

    Dispose(Reservation, Done);
   end;
 end;

destructor TFunctionExpression.Done;
 begin
  Dispose(Parameters, Done);

  inherited Done;
 end;

end.