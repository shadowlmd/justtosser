unit ccOper;

{$I cc.inc}

interface
uses
     ccAPI,
     ccToken,
     ccAction,
     ccExpr,
     ccCode;

type
 PStringAssigner = ^TStringAssigner;
 TStringAssigner = object(TAction)
  Target, Expression: PStringExpression;

  constructor Init(const ATarget: PStringExpression; const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 PNumberAssigner = ^TNumberAssigner;
 TNumberAssigner = object(TAction)
  Target, Expression: PNumberExpression;

  constructor Init(const ATarget: PNumberExpression; const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 PBooleanAssigner = ^TBooleanAssigner;
 TBooleanAssigner = object(TAction)
  Target, Expression: PBooleanExpression;

  constructor Init(const ATarget: PBooleanExpression; const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 Pif = ^Tif;
 Tif = object(TAction)
  Expression: PBooleanExpression;
  TrueActions, FalseActions: PActions;

  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 Pfor = ^Tfor;
 Tfor = object(TAction)
  ControlExpression: PNumberExpression;
  StartExpression: PNumberExpression;
  EndExpression: PNumberExpression;
  Mode: (fmTo, fmDownto);
  ForActions: PActions;

  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 Pwhile = ^Twhile;
 Twhile = object(TAction)
  Expression: PBooleanExpression;
  WhileActions: PActions;

  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 Prepeat = ^Trepeat;
 Trepeat = object(TAction)
  RepeatActions: PActions;
  Expression: PBooleanExpression;

  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 Pbreak = ^Tbreak;
 Tbreak = object(TAction)
  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
 end;

 Pcontinue = ^Tcontinue;
 Tcontinue = object(TAction)
  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
 end;

 Pexit = ^Texit;
 Texit = object(TAction)
  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
 end;

 {$IFDEF WRITELN}
 PWriteLn = ^TWriteLn;
 TWriteLn = object(TAction)
  Expression: PStringExpression;

  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
  destructor Done; virtual;
 end;
 {$ENDIF}

function ifCreator(const ATokenizer, AActions: Pointer): Pointer;
function forCreator(const ATokenizer, AActions: Pointer): Pointer;
function whileCreator(const ATokenizer, AActions: Pointer): Pointer;
function repeatCreator(const ATokenizer, AActions: Pointer): Pointer;

function breakCreator(const ATokenizer, AActions: Pointer): Pointer;
function continueCreator(const ATokenizer, AActions: Pointer): Pointer;
function exitCreator(const ATokenizer, AActions: Pointer): Pointer;

{$IFDEF WRITELN}
function WriteLnCreator(const ATokenizer, AActions: Pointer): Pointer;
{$ENDIF}

implementation

{ TStringAssigner }

constructor TStringAssigner.Init(const ATarget: PStringExpression; const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init(ATarget^.Name^ + ':=string', Actions);

  Target:=ATarget;

  Expression:=Actions^.ParseStringExpression(Tokenizer, True);
 end;

function TStringAssigner.Execute(const Data: PExecuteData): TExecuteResult;
 var
  S: String;
 begin
  Expression^.Get(Data, S);

  Target^.Assign(Data, S);

  Execute:=erOk;
 end;

destructor TStringAssigner.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ TNumberAssigner }

constructor TNumberAssigner.Init(const ATarget: PNumberExpression; const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init(ATarget^.Name^ + ':=number', Actions);

  Target:=ATarget;

  Expression:=Actions^.ParseNumberExpression(Tokenizer, True, []);
 end;

function TNumberAssigner.Execute(const Data: PExecuteData): TExecuteResult;
 var
  S: Longint;
 begin
  Expression^.Get(Data, S);

  Target^.Assign(Data, S);

  Execute:=erOk;
 end;

destructor TNumberAssigner.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ TBooleanAssigner }

constructor TBooleanAssigner.Init(const ATarget: PBooleanExpression; const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init(ATarget^.Name^ + ':=boolean', Actions);

  Target:=ATarget;

  Expression:=Actions^.ParseBooleanExpression(Tokenizer, True);
 end;

function TBooleanAssigner.Execute(const Data: PExecuteData): TExecuteResult;
 var
  S: Boolean;
 begin
  Expression^.Get(Data, S);

  Target^.Assign(Data, S);

  Execute:=erOk;
 end;

destructor TBooleanAssigner.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ Tif }

constructor Tif.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 var
  Token: PToken;
 begin
  inherited Init('if', Actions);

  Expression:=Actions^.ParseBooleanExpression(Tokenizer, True);

  Token:=Tokenizer^.Next([tmToken]);

  if Token^.Value^ <> 'THEN' then
   Tokenizer^.Error('"THEN" expected, but "' + Token^.Value^ + '" got');

  TrueActions:=New(PActions, Init('if-true', Tokenizer, Actions, []));

  Token:=Tokenizer^.NextSoft([tmSemicolon, tmToken]);

  if (Token^.Mode = tmToken) and (Token^.Value^ = 'ELSE') then
   FalseActions:=New(PActions, Init('if-false', Tokenizer, Actions, []))
  else
   begin
    FalseActions:=nil;

    Tokenizer^.Rewind;
   end;
 end;

function Tif.Execute(const Data: PExecuteData): TExecuteResult;
 var
  Perform: Boolean;
 begin
  Expression^.Get(Data, Perform);

  if Perform then
   Execute:=TrueActions^.Execute(Data)
  else
   if FalseActions <> nil then
    Execute:=FalseActions^.Execute(Data)
   else
    Execute:=erOk;
 end;

destructor Tif.Done;
 begin
  if FalseActions <> nil then
   Dispose(FalseActions, Done);

  Dispose(TrueActions, Done);

  Dispose(Expression, Done);

  inherited Done;
 end;

function ifCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  ifCreator:=New(Pif, Init(ATokenizer, AActions));
 end;

{ Tfor }

constructor Tfor.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 var
  Token: PToken;
 begin
  inherited Init('for', Actions);

  ControlExpression:=Actions^.ParseNumberExpression(Tokenizer, True, []);

  if not ControlExpression^.Assignable then
   Tokenizer^.AssignableExpressionExpected(etNumber);

  Tokenizer^.Next([tmColon]);
  Tokenizer^.Next([tmEqual]);

  StartExpression:=Actions^.ParseNumberExpression(Tokenizer, True, []);

  Token:=Tokenizer^.Next([tmToken]);

  if Token^.Value^ = 'TO' then Mode:=fmTo else
  if Token^.Value^ = 'DOWNTO' then Mode:=fmDownTo else
   Tokenizer^.Error('TO or DOWNTO expected');

  EndExpression:=Actions^.ParseNumberExpression(Tokenizer, True, []);

  if Tokenizer^.Next([tmToken])^.Value^ <> 'DO' then
   Tokenizer^.Error('DO expected');

  ForActions:=New(PActions, Init('for-actions', Tokenizer, Actions, [tfAllowBreak, tfAllowContinue]));
 end;

function Tfor.Execute(const Data: PExecuteData): TExecuteResult;
 var
  K: Longint;
 function Perform: Boolean;
  var
   ExecuteResult: TExecuteResult;
  begin
   ControlExpression^.Assign(Data, K);

   ExecuteResult:=ForActions^.Execute(Data);

   case ExecuteResult of
    erOk, erContinue: Perform:=False;
    erBreak:
     begin
      Execute:=erOk;

      Perform:=True;
     end;
   else
    Execute:=ExecuteResult;

    Perform:=True;
   end;
  end;
 var
  Finish: Longint;
 begin
  StartExpression^.Get(Data, K);
  EndExpression^.Get(Data, Finish);

  Execute:=erOk;

  if Mode = fmTo then
   for K:=K to Finish do
    if Perform then
     Break
    else
  else
   for K:=K downto Finish do
    if Perform then
     Break;
 end;

destructor Tfor.Done;
 begin
  Dispose(ForActions, Done);

  Dispose(EndExpression, Done);
  Dispose(StartExpression, Done);
  Dispose(ControlExpression, Done);

  inherited Done;
 end;

function forCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  forCreator:=New(Pfor, Init(ATokenizer, AActions));
 end;

{ Twhile }

constructor Twhile.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init('while', Actions);

  Expression:=Actions^.ParseBooleanExpression(Tokenizer, True);

  if Tokenizer^.Next([tmToken])^.Value^ <> 'DO' then
   Tokenizer^.Error('DO expected');

  WhileActions:=New(PActions, Init('while-actions', Tokenizer, Actions, [tfAllowBreak, tfAllowContinue]));
 end;

function Twhile.Execute(const Data: PExecuteData): TExecuteResult;
 var
  Value: Boolean;
  ExecuteResult: TExecuteResult;
 begin
  Execute:=erOk;

  Expression^.Get(Data, Value);

  while Value do
   begin
    ExecuteResult:=WhileActions^.Execute(Data);

    case ExecuteResult of
     erOk, erContinue:;
     erBreak:
      begin
       Execute:=erOk;

       Break;
      end;
    else
     Execute:=ExecuteResult;

     Break;
    end;

    Expression^.Get(Data, Value);
   end;
 end;

destructor Twhile.Done;
 begin
  Dispose(WhileActions, Done);

  Dispose(Expression, Done);

  inherited Done;
 end;

function whileCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  whileCreator:=New(Pwhile, Init(ATokenizer, AActions));
 end;

{ Trepeat }

constructor Trepeat.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init('repeat', Actions);

  RepeatActions:=New(PActions, Init('repeat-actions', Tokenizer, Actions, [tfAllowBreak, tfAllowContinue, tfRepeatUntil]));

  Expression:=Actions^.ParseBooleanExpression(Tokenizer, True);
 end;

function Trepeat.Execute(const Data: PExecuteData): TExecuteResult;
 var
  Value: Boolean;
  ExecuteResult: TExecuteResult;
 begin
  Execute:=erOk;

  repeat
   ExecuteResult:=RepeatActions^.Execute(Data);

   case ExecuteResult of
    erOk, erContinue:;
    erBreak:
     begin
      Execute:=erOk;

      Break;
     end;
   else
    Execute:=ExecuteResult;

    Break;
   end;

   Expression^.Get(Data, Value);
  until Value;
 end;

destructor Trepeat.Done;
 begin
  Dispose(Expression, Done);

  Dispose(RepeatActions, Done);

  inherited Done;
 end;

function repeatCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  repeatCreator:=New(Prepeat, Init(ATokenizer, AActions));
 end;

{ Tbreak }

constructor Tbreak.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init('break', Actions);
 end;

function Tbreak.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  Execute:=erBreak;
 end;

function breakCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  breakCreator:=New(Pbreak, Init(ATokenizer, AActions));
 end;

{ Tcontinue }

constructor Tcontinue.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init('continue', Actions);
 end;

function Tcontinue.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  Execute:=erContinue;
 end;

function continueCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  continueCreator:=New(Pcontinue, Init(ATokenizer, AActions));
 end;

{ Texit }

constructor Texit.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init('exit', Actions);
 end;

function Texit.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  Execute:=erExit;
 end;

function exitCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  exitCreator:=New(Pexit, Init(ATokenizer, AActions));
 end;

{ TWriteLn }

{$IFDEF WRITELN}
constructor TWriteLn.Init(const Tokenizer: PTokenizer; const Actions: PActions);
 begin
  inherited Init('WriteLn', Actions);

  Tokenizer^.OpenBracket;

  Expression:=Actions^.ParseStringExpression(Tokenizer, True);

  Tokenizer^.CloseBracket;
 end;

function TWriteLn.Execute(const Data: PExecuteData): TExecuteResult;
 var
  S: String;
 begin
  Expression^.Get(Data, S);

  WriteLn(S);

  Execute:=erOk;
 end;

destructor TWriteLn.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

function WriteLnCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  WriteLnCreator:=New(PWriteLn, Init(ATokenizer, AActions));
 end;
{$ENDIF}

end.