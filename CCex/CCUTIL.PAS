unit ccUtil;

interface
uses
     ccToken,
     ccAction,
     ccExpr,
     ccCode,

     Wizard;

type
 Pnil = ^Tnil;
 Tnil = object(TExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PTrue = ^TTrue;
 TTrue = object(TExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PFalse = ^TFalse;
 TFalse = object(TExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PNot = ^TNot;
 TNot = object(TBooleanExpression)
  Expression: PBooleanExpression;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PAnd = ^TAnd;
 TAnd = object(TBooleanExpression)
  A, B: PBooleanExpression;

  constructor Init(const AA: PBooleanExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 POr = ^TOr;
 TOr = object(TBooleanExpression)
  A, B: PBooleanExpression;

  constructor Init(const AA: PBooleanExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PXor = ^TXor;
 TXor = object(TBooleanExpression)
  A, B: PBooleanExpression;

  constructor Init(const AA: PBooleanExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PNNot = ^TNNot;
 TNNot = object(TNumberExpression)
  Expression: PNumberExpression;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PNAnd = ^TNAnd;
 TNAnd = object(TNumberExpression)
  A, B: PNumberExpression;

  constructor Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PNOr = ^TNOr;
 TNOr = object(TNumberExpression)
  A, B: PNumberExpression;

  constructor Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PNXor = ^TNXor;
 TNXor = object(TNumberExpression)
  A, B: PNumberExpression;

  constructor Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PMod = ^TMod;
 TMod = object(TNumberExpression)
  A, B: PNumberExpression;

  constructor Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 Pston = ^Tston;
 Tston = object(TNumberExpression)
  Expression: PStringExpression;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 Pntos = ^Tntos;
 Tntos = object(TStringExpression)
  Expression: PNumberExpression;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 Pbtos = ^Tbtos;
 Tbtos = object(TStringExpression)
  Expression: PBooleanExpression;

  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

function nilCreator(const ATokenizer, AActions: Pointer): Pointer;

function trueCreator(const ATokenizer, AActions: Pointer): Pointer;
function falseCreator(const ATokenizer, AActions: Pointer): Pointer;
function notCreator(const ATokenizer, AActions: Pointer): Pointer;

function andCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
function orCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
function xorCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;

function nnotCreator(const ATokenizer, AActions: Pointer): Pointer;
function nandCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
function norCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
function nxorCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;

function modCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;

function stonCreator(const ATokenizer, AActions: Pointer): Pointer;
function ntosCreator(const ATokenizer, AActions: Pointer): Pointer;
function btosCreator(const ATokenizer, AActions: Pointer): Pointer;

implementation

{ Tnil }

procedure Tnil.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Longint(Value):=0;
 end;

{ TTrue }

procedure TTrue.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Boolean(Value):=True;
 end;

{ TFalse }

procedure TFalse.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Boolean(Value):=False;
 end;

{ TNot }

constructor TNot.Init(const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AExpression: PBooleanExpression;
 begin
  AExpression:=AOwner^.ParseBooleanExpression(Tokenizer, True);

  inherited Init('not ' + AExpression^.Name^, AOwner);

  Expression:=AExpression;
 end;

procedure TNot.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Expression^.Get(ExecuteData, Value);

  Boolean(Value):=not Boolean(Value);
 end;

destructor TNot.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ TAnd }

constructor TAnd.Init(const AA: PBooleanExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PBooleanExpression;
 begin
  AB:=AOwner^.ParseBooleanExpression(Tokenizer, True);

  inherited Init(AA^.Name^ + ' and ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TAnd.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Boolean;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Boolean(Value):=AA and BB;
 end;

destructor TAnd.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TOr }

constructor TOr.Init(const AA: PBooleanExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PBooleanExpression;
 begin
  AB:=AOwner^.ParseBooleanExpression(Tokenizer, True);

  inherited Init(AA^.Name^ + ' or ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TOr.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Boolean;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Boolean(Value):=AA or BB;
 end;

destructor TOr.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TXor }

constructor TXor.Init(const AA: PBooleanExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PBooleanExpression;
 begin
  AB:=AOwner^.ParseBooleanExpression(Tokenizer, True);

  inherited Init(AA^.Name^ + ' xor ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TXor.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Boolean;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Boolean(Value):=AA xor BB;
 end;

destructor TXor.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TNNNot }

constructor TNNot.Init(const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AExpression: PNumberExpression;
 begin
  AExpression:=AOwner^.ParseNumberExpression(Tokenizer, True, []);

  inherited Init('nnot ' + AExpression^.Name^, AOwner);

  Expression:=AExpression;
 end;

procedure TNNot.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Expression^.Get(ExecuteData, Value);

  Longint(Value):=not Longint(Value);
 end;

destructor TNNot.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ TNNAnd }

constructor TNAnd.Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PNumberExpression;
 begin
  AB:=AOwner^.ParseNumberExpression(Tokenizer, True, []);

  inherited Init(AA^.Name^ + ' nand ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TNAnd.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Longint;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Longint(Value):=AA and BB;
 end;

destructor TNAnd.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TNNOr }

constructor TNOr.Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PNumberExpression;
 begin
  AB:=AOwner^.ParseNumberExpression(Tokenizer, True, []);

  inherited Init(AA^.Name^ + ' nor ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TNOr.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Longint;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Longint(Value):=AA or BB;
 end;

destructor TNOr.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TNNXor }

constructor TNXor.Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PNumberExpression;
 begin
  AB:=AOwner^.ParseNumberExpression(Tokenizer, True, []);

  inherited Init(AA^.Name^ + ' nxor ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TNXor.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Longint;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Longint(Value):=AA xor BB;
 end;

destructor TNXor.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TMod }

constructor TMod.Init(const AA: PNumberExpression; const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AB: PNumberExpression;
 begin
  AB:=AOwner^.ParseNumberExpression(Tokenizer, True, []);

  inherited Init(AA^.Name^ + ' mod ' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TMod.Get(const ExecuteData: PExecuteData; var Value);
 var
  AA, BB: Longint;
 begin
  A^.Get(ExecuteData, AA);
  B^.Get(ExecuteData, BB);

  Longint(Value):=AA mod BB;
 end;

destructor TMod.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ Tston }

constructor Tston.Init(const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AExpression: PStringExpression;
 begin
  Tokenizer^.OpenBracket;

  AExpression:=AOwner^.ParseStringExpression(Tokenizer, True);

  inherited Init('ston ' + AExpression^.Name^, AOwner);

  Expression:=AExpression;

  Tokenizer^.CloseBracket;
 end;

procedure Tston.Get(const ExecuteData: PExecuteData; var Value);
 var
  L: Longint absolute Value;
  S: String;
 begin
  Expression^.Get(ExecuteData, S);

  if not Str2Longint(S, L) then
   L:=0;
 end;

destructor Tston.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ Tntos }

constructor Tntos.Init(const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AExpression: PNumberExpression;
 begin
  Tokenizer^.OpenBracket;

  AExpression:=AOwner^.ParseNumberExpression(Tokenizer, True, []);

  inherited Init('ntos ' + AExpression^.Name^, AOwner);

  Expression:=AExpression;

  Tokenizer^.CloseBracket;
 end;

procedure Tntos.Get(const ExecuteData: PExecuteData; var Value);
 var
  L: Longint;
  S: String absolute Value;
 begin
  Expression^.Get(ExecuteData, L);

  Str(L, S);
 end;

destructor Tntos.Done;
 begin
  Dispose(Expression, DOne);

  inherited Done;
 end;

{ Tbtos }

constructor Tbtos.Init(const Tokenizer: PTokenizer; const AOwner: PActions);
 var
  AExpression: PBooleanExpression;
 begin
  Tokenizer^.OpenBracket;

  AExpression:=AOwner^.ParseBooleanExpression(Tokenizer, True);

  inherited Init('btos ' + AExpression^.Name^, AOwner);

  Expression:=AExpression;

  Tokenizer^.CloseBracket;
 end;

procedure Tbtos.Get(const ExecuteData: PExecuteData; var Value);
 var
  B: Boolean;
 begin
  Expression^.Get(ExecuteData, B);

  if B then
   String(Value):='TRUE'
  else
   String(Value):='FALSE';
 end;

destructor Tbtos.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ creators }

function nilCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  nilCreator:=New(Pnil, Init('nil', AActions));
 end;

function trueCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  trueCreator:=New(PTrue, Init('TRUE', AActions));
 end;

function falseCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  falseCreator:=New(PFalse, Init('FALSE', AActions));
 end;

function notCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  notCreator:=New(PNot, Init(ATokenizer, AActions));
 end;

function andCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  andCreator:=New(PAnd, Init(AExpression, ATokenizer, AActions));
 end;

function orCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  orCreator:=New(POr, Init(AExpression, ATokenizer, AActions));
 end;

function xorCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  xorCreator:=New(PXor, Init(AExpression, ATokenizer, AActions));
 end;

function nnotCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  nnotCreator:=New(PNNot, Init(ATokenizer, AActions));
 end;

function nandCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  nandCreator:=New(PNAnd, Init(AExpression, ATokenizer, AActions));
 end;

function norCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  norCreator:=New(PNOr, Init(AExpression, ATokenizer, AActions));
 end;

function nxorCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  nxorCreator:=New(PNXor, Init(AExpression, ATokenizer, AActions));
 end;

function modCreator(const AExpression, ATokenizer, AActions: Pointer): Pointer;
 begin
  modCreator:=New(PMod, Init(AExpression, ATokenizer, AActions));
 end;

function stonCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  stonCreator:=New(Pston, Init(ATokenizer, AActions));
 end;

function ntosCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  ntosCreator:=New(Pntos, Init(ATokenizer, AActions));
 end;

function btosCreator(const ATokenizer, AActions: Pointer): Pointer;
 begin
  btosCreator:=New(Pbtos, Init(ATokenizer, AActions));
 end;

end.