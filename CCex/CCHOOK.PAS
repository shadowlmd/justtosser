unit ccHook;

interface
uses
     Objects,

     ccAPI,
     ccAtom,
     ccProto,
     ccAction,
     ccIdent,
     ccCode,
     ccToken;

type
 PHooks = ^THooks;

 PHookProto = ^THookProto;
 THookProto = object(TProto)
  Identifiers: PIdentifiers;
  Hooks: PHooks;
  AbsoluteOwner: PActions;

  constructor Init(const AName: String; const AAbsoluteOwner: PActions);
  function Create(const Tokenizer, Owner: Pointer): PAtom; virtual;
  destructor Done; virtual;
 end;

 PHook = ^THook;
 THook = object(TActions)
  constructor Init(const Tokenizer: PTokenizer; const AOwner: PActions; const Proto: PHookProto);
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
 end;

 THooks = object(TCode)
  procedure Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags); virtual;
  function Execute(const Data: PExecuteData): TExecuteResult; virtual;
 end;

implementation
uses
     ccRoot,
     ccDepend;

{ THookProto }

constructor THookProto.Init(const AName: String; const AAbsoluteOwner: PActions);
 begin
  inherited Init(AName);

  AbsoluteOwner:=AAbsoluteOwner;

  Identifiers:=New(PIdentifiers, Init(Root^.Identifiers, @Self));
  Hooks:=New(PHooks, Init(nil, nil, []));
 end;

function THookProto.Create(const Tokenizer, Owner: Pointer): PAtom;
 var
  Hook: PHook;
 begin
  Hook:=New(PHook, Init(Tokenizer, Owner, @Self));

  Hooks^.Insert(Hook);

  Create:=Hook;
 end;

destructor THookProto.Done;
 begin
  Dispose(Hooks, Done);
  Dispose(Identifiers, Done);

  inherited Done;
 end;

{ THook }

constructor THook.Init(const Tokenizer: PTokenizer; const AOwner: PActions; const Proto: PHookProto);
 begin
  TAction.Init(Proto^.Name^ + ' hook', AOwner);

  Identifiers:=New(PIdentifiers, Init(Proto^.Identifiers, @Self));

  Code:=New(PExtendedCode, Init(Tokenizer, @Self, [tfSemicolonNecessary]));
 end;

{ THook }

function THook.Execute(const Data: PExecuteData): TExecuteResult;
 var
  ExecuteResult: TExecuteResult;
 begin
  ExecuteResult:=inherited Execute(Data);

  if ExecuteResult = erExit then
   ExecuteResult:=erOk;

  Execute:=ExecuteResult;
 end;

{ THooks }

procedure THooks.Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags);
 begin
 end;

function THooks.Execute(const Data: PExecuteData): TExecuteResult;
 begin
  depReset;

  Execute:=inherited Execute(Data);
 end;

end.