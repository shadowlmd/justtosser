unit ccExtend;

interface
uses
     Objects,

     ccAtom,
     ccProto;

type
 PExtendedProto = ^TExtendedProto;
 TExtendedProto = object(TProto)
 end;

 PStringExtendedProto = ^TStringExtendedProto;
 TStringExtendedProto = object(TExtendedProto)
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

 PNumberExtendedProto = ^TNumberExtendedProto;
 TNumberExtendedProto = object(TExtendedProto)
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

 PBooleanExtendedProto = ^TBooleanExtendedProto;
 TBooleanExtendedProto = object(TExtendedProto)
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

 PProcedureExtendedProto = ^TProcedureExtendedProto;
 TProcedureExtendedProto = object(TExtendedProto)
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

 PFunctionExtendedProto = ^TFunctionExtendedProto;
 TFunctionExtendedProto = object(TExtendedProto)
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

implementation
uses
     ccAPI,
     ccToken,
     ccAction,
     ccExpr,
     ccIdent,
     ccProc;

{ TExtendedProto }

{ TStringExtendedProto }

function TStringExtendedProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 var
  Tokenizer: PTokenizer absolute ATokenizer;
  Actions: PActions absolute AActions;
  Expression: PStringExpression;
  Token: PToken;
 begin
  repeat
   Token:=Tokenizer^.Next([tmToken]);

   if Actions^.Identifiers^.SeekIdentifier(Token) <> nil then
    Tokenizer^.DuplicateIdentifier(Token);

   Actions^.Identifiers^.AddIdentifier(imStringExpressionProto,
     New(PExpressionProto, Init(Token^.Value^,
       New(PVariableStringExpression, Init(Token^.Value^, AActions)))));

   Token:=Tokenizer^.Next([tmComma, tmSemicolon]);
  until Token^.Mode = tmSemicolon;
 end;

{ TNumberExtendedProto }

function TNumberExtendedProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 var
  Tokenizer: PTokenizer absolute ATokenizer;
  Actions: PActions absolute AActions;
  Expression: PNumberExpression;
  Token: PToken;
 begin
  repeat
   Token:=Tokenizer^.Next([tmToken]);

   if Actions^.Identifiers^.SeekIdentifier(Token) <> nil then
    Tokenizer^.DuplicateIdentifier(Token);

   Actions^.Identifiers^.AddIdentifier(imNumberExpressionProto,
     New(PExpressionProto, Init(Token^.Value^,
       New(PVariableNumberExpression, Init(Token^.Value^, AActions)))));

   Token:=Tokenizer^.Next([tmComma, tmSemicolon]);
  until Token^.Mode = tmSemicolon;
 end;

{ TBooleanExtendedProto }

function TBooleanExtendedProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 var
  Tokenizer: PTokenizer absolute ATokenizer;
  Actions: PActions absolute AActions;
  Expression: PBooleanExpression;
  Token: PToken;
 begin
  repeat
   Token:=Tokenizer^.Next([tmToken]);

   if Actions^.Identifiers^.SeekIdentifier(Token) <> nil then
    Tokenizer^.DuplicateIdentifier(Token);

   Actions^.Identifiers^.AddIdentifier(imBooleanExpressionProto,
     New(PExpressionProto, Init(Token^.Value^,
       New(PVariableBooleanExpression, Init(Token^.Value^, AActions)))));

   Token:=Tokenizer^.Next([tmComma, tmSemicolon]);
  until Token^.Mode = tmSemicolon;
 end;

{ TProcedureExtendedProto }

function TProcedureExtendedProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 var
  Proc: PProcedure;
 begin
  Proc:=New(PProcedure, Init(AActions, ATokenizer));
 end;

{ TFunctionExtendedProto }

function TFunctionExtendedProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 var
  Proc: PFunction;
 begin
  Proc:=New(PFunction, Init(AActions, ATokenizer));
 end;

end.