unit ccExpr;

interface
uses
     Objects,

     ccAtom,
     ccProto,
     ccToken,
     ccCode,

     Wizard;

type
 PExpression = ^TExpression;
 TExpression = object(TAtom)
  function Assignable: Boolean; virtual;
  function Size: xInteger; virtual;
  procedure Assign(const ExecuteData: PExecuteData; var Value); virtual;
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  function GetOriginal: PExpression; virtual;
 end;

 PExpressionProto = ^TExpressionProto;
 TExpressionProto = object(TProto)
  Expression: PExpression;

  constructor Init(const AName: String; const AExpression: PExpression);
  function Assignable: Boolean; virtual;
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
  destructor Done; virtual;
 end;

 PExpressionThunk = ^TExpressionThunk;
 TExpressionThunk = object(TExpression)
  Original: PExpression;

  constructor Init(const AOwner: PAtom; const AOriginal: PExpression);
  function Assignable: Boolean; virtual;
  function Size: xInteger; virtual;
  procedure Assign(const ExecuteData: PExecuteData; var Value); virtual;
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  function GetOriginal: PExpression; virtual;
 end;

 PExpressionDisposeThunk = ^TExpressionDisposeThunk;
 TExpressionDisposeThunk = object(TExpressionThunk)
  destructor Done; virtual;
 end;

 PConstantExpressionThunk = ^TConstantExpressionThunk;
 TConstantExpressionThunk = object(TExpressionThunk)
  function Assignable: Boolean; virtual;
 end;

 PConstantExpressionDisposeThunk = ^TConstantExpressionDisposeThunk;
 TConstantExpressionDisposeThunk = object(TConstantExpressionThunk)
  destructor Done; virtual;
 end;

 PSoftBracketExpression = ^TSoftBracketExpression;
 TSoftBracketExpression = object(TExpressionThunk)
  constructor Init(const AOriginal: PExpression; const AOwner: PAtom);
  destructor Done; virtual;
 end;

 PBracketExpression = ^TBracketExpression;
 TBracketExpression = object(TSoftBracketExpression)
  constructor Init(const AOriginal: PExpression; const Tokenizer: PTokenizer; const AOwner: PAtom);
 end;

 PStringExpression = ^TStringExpression;
 TStringExpression = object(TExpression)
  Data: PString;

  function Size: xInteger; virtual;
  procedure Assign(const ExecuteData: PExecuteData; var Value); virtual;
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PConstantStringExpression = ^TConstantStringExpression;
 TConstantStringExpression = object(TStringExpression)
  constructor Init(const AData: String; const AOwner: PAtom);
 end;

 PVariableStringExpression = ^TVariableStringExpression;
 TVariableStringExpression = object(TStringExpression)
  function Assignable: Boolean; virtual;
 end;

 PConcatStringExpression = ^TConcatStringExpression;
 TConcatStringExpression = object(TStringExpression)
  A, B: PStringExpression;

  constructor Init(const AA, AB: PStringExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PNumberExpression = ^TNumberExpression;
 TNumberExpression = object(TExpression)
  Data: Longint;

  function Size: xInteger; virtual;
  procedure Assign(const ExecuteData: PExecuteData; var Value); virtual;
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PConstantNumberExpression = ^TConstantNumberExpression;
 TConstantNumberExpression = object(TNumberExpression)
  constructor Init(const AData: Longint; const AOwner: PAtom);
 end;

 PVariableNumberExpression = ^TVariableNumberExpression;
 TVariableNumberExpression = object(TNumberExpression)
  function Assignable: Boolean; virtual;
 end;

 PDoubleNumberExpression = ^TDoubleNumberExpression;
 TDoubleNumberExpression = object(TNumberExpression)
  A, B: PNumberExpression;

  constructor Init(const AA, AB: PExpression; const AName: String; const AOwner: PAtom);
  destructor Done; virtual;
 end;

 PPlusNumberExpression = ^TPlusNumberExpression;
 TPlusNumberExpression = object(TDoubleNumberExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PMinusNumberExpression = ^TMinusNumberExpression;
 TMinusNumberExpression = object(TDoubleNumberExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PMultiplyNumberExpression = ^TMultiplyNumberExpression;
 TMultiplyNumberExpression = object(TDoubleNumberExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PDivideNumberExpression = ^TDivideNumberExpression;
 TDivideNumberExpression = object(TDoubleNumberExpression)
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PInvertedNumberExpression = ^TInvertedNumberExpression;
 TInvertedNumberExpression = object(TNumberExpression)
  Original: PExpression;

  constructor Init(const AOriginal: PExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PBooleanExpression = ^TNumberExpression;
 TBooleanExpression = object(TExpression)
  Data: Boolean;

  function Size: xInteger; virtual;
  procedure Assign(const ExecuteData: PExecuteData; var Value); virtual;
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PConstantBooleanExpression = ^TConstantBooleanExpression;
 TConstantBooleanExpression = object(TBooleanExpression)
  constructor Init(const AData: Boolean; const AOwner: PAtom);
 end;

 PVariableBooleanExpression = ^TVariableBooleanExpression;
 TVariableBooleanExpression = object(TBooleanExpression)
  function Assignable: Boolean; virtual;
 end;

 PSmallerStringBooleanExpression = ^TSmallerStringBooleanExpression;
 TSmallerStringBooleanExpression = object(TBooleanExpression)
  A, B: PStringExpression;
  OrEqual: Boolean;

  constructor Init(const AA: PStringExpression; const AOrEqual: Boolean; const AB: PStringExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PEqualStringBooleanExpression = ^TEqualStringBooleanExpression;
 TEqualStringBooleanExpression = object(TBooleanExpression)
  A, B: PStringExpression;
  XorEqual: Boolean;

  constructor Init(const AA: PStringExpression; const AXorEqual: Boolean; const AB: PStringExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PLargerStringBooleanExpression = ^TLargerStringBooleanExpression;
 TLargerStringBooleanExpression = object(TSmallerStringBooleanExpression)
  constructor Init(const AA: PStringExpression; const AOrEqual: Boolean; const AB: PStringExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PSmallerNumberBooleanExpression = ^TSmallerNumberBooleanExpression;
 TSmallerNumberBooleanExpression = object(TBooleanExpression)
  A, B: PNumberExpression;
  OrEqual: Boolean;

  constructor Init(const AA: PNumberExpression; const AOrEqual: Boolean; const AB: PNumberExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PEqualNumberBooleanExpression = ^TEqualNumberBooleanExpression;
 TEqualNumberBooleanExpression = object(TBooleanExpression)
  A, B: PNumberExpression;
  XorEqual: Boolean;

  constructor Init(const AA: PNumberExpression; const AXorEqual: Boolean; const AB: PNumberExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

 PLargerNumberBooleanExpression = ^TLargerNumberBooleanExpression;
 TLargerNumberBooleanExpression = object(TSmallerNumberBooleanExpression)
  constructor Init(const AA: PNumberExpression; const AOrEqual: Boolean; const AB: PNumberExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
 end;

 PEqualBooleanBooleanExpression = ^TEqualBooleanBooleanExpression;
 TEqualBooleanBooleanExpression = object(TBooleanExpression)
  A, B: PBooleanExpression;
  XorEqual: Boolean;

  constructor Init(const AA: PBooleanExpression; const AXorEqual: Boolean; const AB: PBooleanExpression; const AOwner: PAtom);
  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;
  destructor Done; virtual;
 end;

implementation
uses
     ccAPI,
     ccDepend,
     ccCmn;

{ TExpression }

function TExpression.Assignable: Boolean;
 begin
  Assignable:=False;
 end;

function TExpression.Size: xInteger;
 begin
  Abstract;
 end;

procedure TExpression.Assign(const ExecuteData: PExecuteData; var Value);
 begin
 end;

procedure TExpression.Get(const ExecuteData: PExecuteData; var Value);
 begin
  FillChar(Value, SizeOf(Value), 0);
 end;

function TExpression.GetOriginal: PExpression;
 begin
  GetOriginal:=@Self;
 end;

{ TExpressionProto }

constructor TExpressionProto.Init(const AName: String; const AExpression: PExpression);
 begin
  inherited Init(AName);

  Expression:=AExpression;
 end;

function TExpressionProto.Assignable: Boolean;
 begin
  Assignable:=Expression^.Assignable;
 end;

function TExpressionProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 begin
  Create:=New(PExpressionThunk, Init(AActions, Expression));
 end;

destructor TExpressionProto.Done;
 begin
  Dispose(Expression, Done);

  inherited Done;
 end;

{ TExpressionThunk }

constructor TExpressionThunk.Init(const AOwner: PAtom; const AOriginal: PExpression);
 begin
  if AOriginal = nil then
   inherited Init('? thunk', AOwner)
  else
   inherited Init(AOriginal^.Name^ + ' thunk', AOwner);

  Original:=AOriginal;
 end;

function TExpressionThunk.Assignable: Boolean;
 begin
  if Original = nil then
   Assignable:=True
  else
   Assignable:=Original^.Assignable;
 end;

function TExpressionThunk.Size: xInteger;
 begin
  if Original = nil then
   Size:=ValueSizeMax
  else
   Size:=Original^.Size;
 end;

procedure TExpressionThunk.Assign(const ExecuteData: PExecuteData; var Value);
 begin
  Original^.Assign(ExecuteData, Value);
 end;

procedure TExpressionThunk.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Original^.Get(ExecuteData, Value);
 end;

function TExpressionThunk.GetOriginal: PExpression;
 begin
  GetOriginal:=Original^.GetOriginal;
 end;

{ TExpressionDisposeThunk }

destructor TExpressionDisposeThunk.Done;
 begin
  Dispose(Original, Done);

  inherited Done;
 end;

{ TConstantExpressionThunk }

function TConstantExpressionThunk.Assignable: Boolean;
 begin
  Assignable:=False;
 end;

{ TConstantExpressionDisposeThunk }

destructor TConstantExpressionDisposeThunk.Done;
 begin
  Dispose(Original, Done);

  inherited Done;
 end;

{ TSoftBracketExpression }

constructor TSoftBracketExpression.Init(const AOriginal: PExpression; const AOwner: PAtom);
 begin
  TExpression.Init('(' + AOriginal^.Name^ + ')', AOwner);

  Original:=AOriginal;
 end;

destructor TSoftBracketExpression.Done;
 begin
  Dispose(Original, Done);

  inherited Done;
 end;

{ TBracketExpression }

constructor TBracketExpression.Init(const AOriginal: PExpression; const Tokenizer: PTokenizer; const AOwner: PAtom);
 begin
  inherited Init(AOriginal, AOwner);

  Tokenizer^.Next([tmCloseBracket]);
 end;

{ TStringExpression }

function TStringExpression.Size: xInteger;
 begin
  Size:=ValueSizeString;
 end;

procedure TStringExpression.Assign(const ExecuteData: PExecuteData; var Value);
 var
  S: String absolute Value;
 begin
  DisposeStr(Data);

  Data:=NewStr(S);
 end;

procedure TStringExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S: String absolute Value;
 begin
  if Data = nil then
   S:=''
  else
   S:=Data^;
 end;

destructor TStringExpression.Done;
 begin
  DisposeStr(Data);

  inherited Done;
 end;

{ TConstantStringExpression }

constructor TConstantStringExpression.Init(const AData: String; const AOwner: PAtom);
 begin
  inherited Init('const "' + AData + '"', AOwner);

  Data:=NewStr(AData);
 end;

{ TVariableStringExpression }

function TVariableStringExpression.Assignable: Boolean;
 begin
  Assignable:=True;
 end;

{ TConcatStringExpression }

constructor TConcatStringExpression.Init(const AA, AB: PStringExpression; const AOwner: PAtom);
 begin
  inherited Init(AA^.Name^ + '+' + AB^.Name^, AOwner);

  A:=AA;
  B:=AB;
 end;

procedure TConcatStringExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S: String absolute Value;
  SB: PString;
 begin
  A^.Get(ExecuteData, S);

  New(SB);

  B^.Get(ExecuteData, SB^);

  S:=S + SB^;

  Dispose(SB);
 end;

destructor TConcatStringExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TNumberExpression }

function TNumberExpression.Size: xInteger;
 begin
  Size:=ValueSizeNumber;
 end;

procedure TNumberExpression.Assign(const ExecuteData: PExecuteData; var Value);
 begin
  Data:=Longint(Value);
 end;

procedure TNumberExpression.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Longint(Value):=Data;
 end;

{ TConstantNumberExpression }

constructor TConstantNumberExpression.Init(const AData: Longint; const AOwner: PAtom);
 begin
  inherited Init('const ' + Long2Str(AData), AOwner);

  Data:=AData;
 end;

{ TVariableNumberExpression }

function TVariableNumberExpression.Assignable: Boolean;
 begin
  Assignable:=True;
 end;

{ TDoubleNumberExpression }

constructor TDoubleNumberExpression.Init(const AA, AB: PExpression; const AName: String; const AOwner: PAtom);
 begin
  inherited Init(AA^.Name^ + AName + AB^.Name^, AOwner);

  A:=PNumberExpression(AA);
  B:=PNumberExpression(AB);
 end;

destructor TDoubleNumberExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TPlusNumberExpression }

procedure TPlusNumberExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  L1, L2: Longint;
 begin
  A^.Get(ExecuteData, L1);
  B^.Get(ExecuteData, L2);

  Longint(Value):=L1 + L2;
 end;

{ TMinusNumberExpression }

procedure TMinusNumberExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  L1, L2: Longint;
 begin
  A^.Get(ExecuteData, L1);
  B^.Get(ExecuteData, L2);

  Longint(Value):=L1 - L2;
 end;

{ TMultiplyNumberExpression }

procedure TMultiplyNumberExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  L1, L2: Longint;
 begin
  A^.Get(ExecuteData, L1);
  B^.Get(ExecuteData, L2);

  Longint(Value):=L1 * L2;
 end;

{ TDivideNumberExpression }

procedure TDivideNumberExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  L1, L2: Longint;
 begin
  A^.Get(ExecuteData, L1);
  B^.Get(ExecuteData, L2);

  if L2 = 0 then
   begin
    depWarning('divide by zero in <' + Name^ + '>');

    Longint(Value):=0;
   end
  else
   Longint(Value):=L1 div L2;
 end;

{ TInvertedNumberExpression }

constructor TInvertedNumberExpression.Init(const AOriginal: PExpression; const AOwner: PAtom);
 begin
  inherited Init('-' + AOriginal^.Name^, AOwner);

  Original:=AOriginal;
 end;

procedure TInvertedNumberExpression.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Original^.Get(ExecuteData, Value);

  Longint(Value):=-Longint(Value);
 end;

destructor TInvertedNumberExpression.Done;
 begin
  Dispose(Original, Done);

  inherited Done;
 end;

{ TBooleanExpression }

function TBooleanExpression.Size: xInteger;
 begin
  Size:=ValueSizeBoolean;
 end;

procedure TBooleanExpression.Assign(const ExecuteData: PExecuteData; var Value);
 begin
  Data:=Boolean(Value);
 end;

procedure TBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 begin
  Boolean(Value):=Data;
 end;

{ TConstantBooleanExpression }

constructor TConstantBooleanExpression.Init(const AData: Boolean; const AOwner: PAtom);
 begin
  if AData then
   inherited Init('const TRUE', AOwner)
  else
   inherited Init('const FALSE', AOwner);

  Data:=AData;
 end;

{ TVariableBooleanExpression }

function TVariableBooleanExpression.Assignable: Boolean;
 begin
  Assignable:=True;
 end;

{ TSmallerStringBooleanExpression }

constructor TSmallerStringBooleanExpression.Init(const AA: PStringExpression; const AOrEqual: Boolean;
  const AB: PStringExpression; const AOwner: PAtom);
 begin
  if AOrEqual then
   inherited Init(AA^.Name^ + '<=' + AB^.Name^, AOwner)
  else
   inherited Init(AA^.Name^ + '<' + AB^.Name^, AOwner);

  A:=AA;

  OrEqual:=AOrEqual;

  B:=AB;
 end;

procedure TSmallerStringBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: String;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  if OrEqual then
   Boolean(Value):=S1 <= S2
  else
   Boolean(Value):=S1 < S2;
 end;

destructor TSmallerStringBooleanExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TEqualStringBooleanExpression }

constructor TEqualStringBooleanExpression.Init(const AA: PStringExpression; const AXorEqual: Boolean;
  const AB: PStringExpression; const AOwner: PAtom);
 begin
  if AXorEqual then
   inherited Init(AA^.Name^ + '<>' + AB^.Name^, AOwner)
  else
   inherited Init(AA^.Name^ + '=' + AB^.Name^, AOwner);

  A:=AA;

  XorEqual:=AXorEqual;

  B:=AB;
 end;

procedure TEqualStringBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: String;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  Boolean(Value):=(S1 = S2) xor XorEqual;
 end;

destructor TEqualStringBooleanExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TLargerStringBooleanExpression }

constructor TLargerStringBooleanExpression.Init(const AA: PStringExpression; const AOrEqual: Boolean;
  const AB: PStringExpression; const AOwner: PAtom);
 begin
  if AOrEqual then
   TBooleanExpression.Init(AA^.Name^ + '>=' + AB^.Name^, AOwner)
  else
   TBooleanExpression.Init(AA^.Name^ + '>' + AB^.Name^, AOwner);

  A:=AA;

  OrEqual:=AOrEqual;

  B:=AB;
 end;

procedure TLargerStringBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: String;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  if OrEqual then
   Boolean(Value):=S1 >= S2
  else
   Boolean(Value):=S1 > S2;
 end;

{ TSmallerNumberBooleanExpression }

constructor TSmallerNumberBooleanExpression.Init(const AA: PNumberExpression; const AOrEqual: Boolean;
  const AB: PNumberExpression; const AOwner: PAtom);
 begin
  if AOrEqual then
   inherited Init(AA^.Name^ + '<=' + AB^.Name^, AOwner)
  else
   inherited Init(AA^.Name^ + '<' + AB^.Name^, AOwner);

  A:=AA;

  OrEqual:=AOrEqual;

  B:=AB;
 end;

procedure TSmallerNumberBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: Longint;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  if OrEqual then
   Boolean(Value):=S1 <= S2
  else
   Boolean(Value):=S1 < S2;
 end;

destructor TSmallerNumberBooleanExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TEqualNumberBooleanExpression }

constructor TEqualNumberBooleanExpression.Init(const AA: PNumberExpression; const AXorEqual: Boolean;
  const AB: PNumberExpression; const AOwner: PAtom);
 begin
  if AXorEqual then
   inherited Init(AA^.Name^ + '<>' + AB^.Name^, AOwner)
  else
   inherited Init(AA^.Name^ + '=' + AB^.Name^, AOwner);

  A:=AA;

  XorEqual:=AXorEqual;

  B:=AB;
 end;

procedure TEqualNumberBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: Longint;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  Boolean(Value):=(S1 = S2) xor XorEqual;
 end;

destructor TEqualNumberBooleanExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

{ TLargerNumberBooleanExpression }

constructor TLargerNumberBooleanExpression.Init(const AA: PNumberExpression; const AOrEqual: Boolean;
  const AB: PNumberExpression; const AOwner: PAtom);
 begin
  if AOrEqual then
   TBooleanExpression.Init(AA^.Name^ + '>=' + AB^.Name^, AOwner)
  else
   TBooleanExpression.Init(AA^.Name^ + '>' + AB^.Name^, AOwner);

  A:=AA;

  OrEqual:=AOrEqual;

  B:=AB;
 end;

procedure TLargerNumberBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: Longint;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  if OrEqual then
   Boolean(Value):=S1 >= S2
  else
   Boolean(Value):=S1 > S2;
 end;

{ TEqualBooleanBooleanExpression }

constructor TEqualBooleanBooleanExpression.Init(const AA: PBooleanExpression; const AXorEqual: Boolean;
  const AB: PBooleanExpression; const AOwner: PAtom);
 begin
  if AXorEqual then
   inherited Init(AA^.Name^ + '<>' + AB^.Name^, AOwner)
  else
   inherited Init(AA^.Name^ + '=' + AB^.Name^, AOwner);

  A:=AA;

  XorEqual:=AXorEqual;

  B:=AB;
 end;

procedure TEqualBooleanBooleanExpression.Get(const ExecuteData: PExecuteData; var Value);
 var
  S1, S2: Boolean;
 begin
  A^.Get(ExecuteData, S1);
  B^.Get(ExecuteData, S2);

  Boolean(Value):=(S1 = S2) xor XorEqual;
 end;

destructor TEqualBooleanBooleanExpression.Done;
 begin
  Dispose(B, Done);
  Dispose(A, Done);

  inherited Done;
 end;

end.