unit ccProto;

interface
uses
     Objects,

     ccAtom,

     ccAPI;

type
 PProto = ^TProto;
 TProto = object(TObject)
  Name: PString;

  constructor Init(const AName: String);
  function Assignable: Boolean; virtual;
  function Create(const ATokenizer, AActions: Pointer): PAtom; virtual;
  destructor Done; virtual;
 end;

 PProtoCreator = ^TProtoCreator;
 TProtoCreator = object(TProto)
  Creator: TAtomCreator;

  constructor Init(const AName: String; const ACreator: TAtomCreator);
  function Create(const Tokenizer, Owner: Pointer): PAtom; virtual;
 end;

 POperatorProto = ^TOperatorProto;
 TOperatorProto = object(TProto)
  function CreateEx(const AExpression, ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

 POperatorProtoCreator = ^TOperatorProtoCreator;
 TOperatorProtoCreator = object(TOperatorProto)
  Creator: TOperatorCreator;

  constructor Init(const AName: String; const ACreator: TOperatorCreator);
  function CreateEx(const AExpression, ATokenizer, AActions: Pointer): PAtom; virtual;
 end;

implementation

{ TProto }

constructor TProto.Init(const AName: String);
 begin
  inherited Init;

  Name:=NewStr(AName);
 end;

function TProto.Assignable: Boolean;
 begin
  Assignable:=False;
 end;

function TProto.Create(const ATokenizer, AActions: Pointer): PAtom;
 begin
  Abstract;
 end;

destructor TProto.Done;
 begin
  DisposeStr(Name);

  inherited Done;
 end;

{ TProtoCreator }

constructor TProtoCreator.Init(const AName: String; const ACreator: TAtomCreator);
 begin
  inherited Init(AName);

  Creator:=ACreator;
 end;

function TProtoCreator.Create(const Tokenizer, Owner: Pointer): PAtom;
 begin
  Create:=Creator(Tokenizer, Owner);
 end;

{ TOperatorProto }

function TOperatorProto.CreateEx(const AExpression, ATokenizer, AActions: Pointer): PAtom;
 begin
  Abstract;
 end;

{ TOperatorProtoCreator }

constructor TOperatorProtoCreator.Init(const AName: String; const ACreator: TOperatorCreator);
 begin
  inherited Init(AName);

  Creator:=ACreator;
 end;

function TOperatorProtoCreator.CreateEx(const AExpression, ATokenizer, AActions: Pointer): PAtom;
 begin
  CreateEx:=Creator(AExpression, ATokenizer, AActions);
 end;

end.