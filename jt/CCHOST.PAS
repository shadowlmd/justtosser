unit ccHost;

interface
uses
     Strings,

     ccAPI,
     ccRoot;

{$IFDEF VIRTUALPASCAL}
{$DEFINE EXPORTHOST}
{$ENDIF}

{$IFDEF DPMI}
{$DEFINE EXPORTHOST}
{$ENDIF}

function RegisterHook(const Name: String): Pointer; {$IFDEF EXPORTHOST}export;{$ENDIF}
function ExecuteHook(const ExecuteData, hp: Pointer): TExecuteResult; {$IFDEF EXPORTHOST}export;{$ENDIF}
function GetHooksCount(const hp: Pointer): Longint; {$IFDEF EXPORTHOST}export;{$ENDIF}
function AddVariable(const hp: Pointer; const Name: String; const VariableType: TExpressionType): Pointer;
 {$IFDEF EXPORTHOST}export;{$ENDIF}
function AddConstant(const hp: Pointer; const Name: String; const VariableType: TExpressionType): Pointer;
 {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure AssignVariable(const Variable: Pointer; const ExecuteData: Pointer; var Value); {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure GetVariable(const Variable: Pointer; const ExecuteData: Pointer; var Value); {$IFDEF EXPORTHOST}export;{$ENDIF}
function CreateExecuteData: Pointer; {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure ResetExecuteData(const ExecuteData: Pointer); {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure DestroyExecuteData(const ExecuteData: Pointer); {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure AddAction(const hp: Pointer; const Name: String; const Creator: TAtomCreator);
 {$IFDEF EXPORTHOST}export;{$ENDIF}
function CreateActionThunk(const Name: String; const Owner, Parameter: Pointer; const AExecute: TActionExecute;
 const ADone: TActionDone): Pointer; {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure DisposeObject(const Obj: Pointer); {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure TokenizerError(const Tokenizer: Pointer; const Message: String); {$IFDEF EXPORTHOST}export;{$ENDIF}
function TokenizerNext(const Tokenizer: Pointer; const Modes: TTokenModes): Pointer; {$IFDEF EXPORTHOST}export;{$ENDIF}
function TokenizerNextSoft(const Tokenizer: Pointer; const Modes: TTokenModes): Pointer; {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure TokenizerRewind(const Tokenizer: Pointer); {$IFDEF EXPORTHOST}export;{$ENDIF}
function ParseStringExpression(const Tokenizer, Actions: Pointer; const Continuable: Boolean): Pointer;
 {$IFDEF EXPORTHOST}export;{$ENDIF}
function ParseNumberExpression(const Tokenizer, Actions: Pointer; const Continuable: Boolean;
 const Flags: TParseNumberExpressionFlags): Pointer; {$IFDEF EXPORTHOST}export;{$ENDIF}
function ParseBooleanExpression(const Tokenizer, Actions: Pointer; const Continuable: Boolean): Pointer;
 {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure ExpressionGet(const Expression, Data: Pointer; var Value); {$IFDEF EXPORTHOST}export;{$ENDIF}
procedure ExpressionAssign(const Expression, Data: Pointer; var Value); {$IFDEF EXPORTHOST}export;{$ENDIF}
function ExpressionAssignable(const Expression: Pointer): Boolean; {$IFDEF EXPORTHOST}export;{$ENDIF}

procedure InitHost;

implementation
uses
     Objects,

     ccHook,
     ccExpr,
     ccIdent,
     ccCmn,
     ccProto,
     ccAction,
     ccToken;

function RegisterHook(const Name: String): Pointer;
 begin
  RegisterHook:=Root^.Identifiers^.AddIdentifier(imHookProto, New(PHookProto, Init(Name, Root)))^.Proto;

  dbgAPI.Log('RegisterHook("' + Name + '")');
 end;

function ExecuteHook(const ExecuteData, hp: Pointer): TExecuteResult;
 var
  HookProto: PHookProto absolute hp;
 begin
  dbgAPI.Log('ExecuteHook("' + HookProto^.Name^ + '")');

  ExecuteHook:=HookProto^.Hooks^.Execute(ExecuteData);
 end;

function GetHooksCount(const hp: Pointer): Longint;
 var
  HookProto: PHookProto absolute hp;
 begin
  dbgAPI.Log('GetHooksCount("' + HookProto^.Name^ + '")');

  GetHooksCount:=HookProto^.Hooks^.Count;
 end;

function AddVariable(const hp: Pointer; const Name: String; const VariableType: TExpressionType): Pointer;
 var
  HookProto: PHookProto absolute hp;
  Expression: PExpression;
 begin
  if dbgAPI.Enabled then
   dbgAPI.Log('AddVariable("' + HookProto^.Name^ + '", "' + Name + '", ' + StrPas(ExpressionTypeName[VariableType]) + ')');

  case VariableType of
   etString: Expression:=New(PVariableStringExpression, Init(Name, HookProto^.AbsoluteOwner));
   etNumber: Expression:=New(PVariableNumberExpression, Init(Name, HookProto^.AbsoluteOwner));
   etBoolean: Expression:=New(PVariableBooleanExpression, Init(Name, HookProto^.AbsoluteOwner));
  end;

  HookProto^.Identifiers^.AddIdentifier(ExpressionTypeToIdentifier[VariableType],
    New(PExpressionProto, Init(Name, Expression)));

  AddVariable:=Expression;
 end;

function AddConstant(const hp: Pointer; const Name: String; const VariableType: TExpressionType): Pointer;
 var
  HookProto: PHookProto absolute hp;
  Expression: PExpression;
 begin
  if dbgAPI.Enabled then
   dbgAPI.Log('AddConstant("' + HookProto^.Name^ + '", "' + Name + '", ' + StrPas(ExpressionTypeName[VariableType]) + ')');

  case VariableType of
   etString: Expression:=New(PStringExpression, Init(Name, HookProto^.AbsoluteOwner));
   etNumber: Expression:=New(PNumberExpression, Init(Name, HookProto^.AbsoluteOwner));
   etBoolean: Expression:=New(PBooleanExpression, Init(Name, HookProto^.AbsoluteOwner));
  end;

  Expression:=New(PConstantExpressionDisposeThunk, Init(HookProto^.AbsoluteOwner, Expression));

  HookProto^.Identifiers^.AddIdentifier(ExpressionTypeToIdentifier[VariableType],
    New(PExpressionProto, Init(Name, Expression)));

  AddConstant:=Expression;
 end;

procedure AssignVariable(const Variable: Pointer; const ExecuteData: Pointer; var Value);
 begin
  PExpression(Variable)^.Assign(ExecuteData, Value);
 end;

procedure GetVariable(const Variable: Pointer; const ExecuteData: Pointer; var Value);
 begin
  PExpression(Variable)^.Get(ExecuteData, Value);
 end;

function CreateExecuteData: Pointer;
 begin
  CreateExecuteData:=nil;
 end;

procedure ResetExecuteData(const ExecuteData: Pointer);
 begin
 end;

procedure DestroyExecuteData(const ExecuteData: Pointer);
 begin
 end;

procedure AddAction(const hp: Pointer; const Name: String; const Creator: TAtomCreator);
 var
  HookProto: PHookProto absolute hp;
 begin
  if HookProto = nil then
   Root^.Identifiers^.AddIdentifier(imActionProto, New(PProtoCreator, Init(Name, Creator)))
  else
   HookProto^.Identifiers^.AddIdentifier(imActionProto, New(PProtoCreator, Init(Name, Creator)));
 end;

function CreateActionThunk(const Name: String; const Owner, Parameter: Pointer; const AExecute: TActionExecute;
  const ADone: TActionDone): Pointer;
 begin
  CreateActionThunk:=New(PActionThunk, Init(Name, Owner, Parameter, AExecute, ADone));
 end;

procedure DisposeObject(const Obj: Pointer);
 begin
  Dispose(PObject(Obj), Done);
 end;

procedure TokenizerError(const Tokenizer: Pointer; const Message: String);
 begin
  PTokenizer(Tokenizer)^.Error(Message);
 end;

function TokenizerNext(const Tokenizer: Pointer; const Modes: TTokenModes): Pointer;
 begin
  TokenizerNext:=PTokenizer(Tokenizer)^.Next(Modes);
 end;

function TokenizerNextSoft(const Tokenizer: Pointer; const Modes: TTokenModes): Pointer;
 begin
  TokenizerNextSoft:=PTokenizer(Tokenizer)^.NextSoft(Modes);
 end;

procedure TokenizerRewind(const Tokenizer: Pointer);
 begin
  PTokenizer(Tokenizer)^.Rewind;
 end;

function ParseStringExpression(const Tokenizer, Actions: Pointer; const Continuable: Boolean): Pointer;
 begin
  ParseStringExpression:=PActions(Actions)^.ParseStringExpression(Tokenizer, Continuable);
 end;

function ParseNumberExpression(const Tokenizer, Actions: Pointer; const Continuable: Boolean;
  const Flags: TParseNumberExpressionFlags): Pointer;
 begin
  ParseNumberExpression:=PActions(Actions)^.ParseNumberExpression(Tokenizer, Continuable, Flags);
 end;

function ParseBooleanExpression(const Tokenizer, Actions: Pointer; const Continuable: Boolean): Pointer;
 begin
  ParseBooleanExpression:=PActions(Actions)^.ParseBooleanExpression(Tokenizer, Continuable);
 end;

procedure ExpressionGet(const Expression, Data: Pointer; var Value);
 begin
  PExpression(Expression)^.Get(Data, Value);
 end;

procedure ExpressionAssign(const Expression, Data: Pointer; var Value);
 begin
  PExpression(Expression)^.Assign(Data, Value);
 end;

function ExpressionAssignable(const Expression: Pointer): Boolean;
 begin
  ExpressionAssignable:=PExpression(Expression)^.Assignable;
 end;

{ InitHost }

procedure InitHost;
 begin
  ccAvailable:=True;

  cc.RegisterHook:=RegisterHook;
  cc.ExecuteHook:=ExecuteHook;
  cc.GetHooksCount:=GetHooksCount;
  cc.AddVariable:=AddVariable;
  cc.AddConstant:=AddConstant;
  cc.AssignVariable:=AssignVariable;
  cc.GetVariable:=GetVariable;
  cc.CreateExecuteData:=CreateExecuteData;
  cc.ResetExecuteData:=ResetExecuteData;
  cc.DestroyExecuteData:=DestroyExecuteData;
  cc.AddAction:=AddAction;
  cc.CreateActionThunk:=CreateActionThunk;
  cc.DisposeObject:=DisposeObject;
  cc.TokenizerError:=TokenizerError;
  cc.TokenizerNext:=TokenizerNext;
  cc.TokenizerNextSoft:=TokenizerNextSoft;
  cc.TokenizerRewind:=TokenizerRewind;
  cc.ParseStringExpression:=ParseStringExpression;
  cc.ParseNumberExpression:=ParseNumberExpression;
  cc.ParseBooleanExpression:=ParseBooleanExpression;
  cc.ExpressionGet:=ExpressionGet;
  cc.ExpressionAssign:=ExpressionAssign;
  cc.ExpressionAssignable:=ExpressionAssignable;
 end;

end.