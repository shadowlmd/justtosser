unit ccRoot;

{ CarbonCopierEx "CCEx" scripting host supplement plugin for JustTosser
  (c) by sergey korowkin // [sk], 2001.

  contact information:
   - 2:6033/27@fidonet
   - sk@fido.irk.ru
   - +7(81153)50643

  тебя бы вот в эти стены. пpидумай, что надо делать?

  dedicated to Svetlana L. Kiseleva // [slk], 14/03/2001-today.
}

interface
uses
{$IFDEF VIRTUALPASCAL}
     vpUtils,
{$ENDIF}

     Objects,

     ccAPI,
     ccAction,
     ccCode,
     ccToken,
     ccIdent,

     Wizard;

{$I cc.inc}

type
 PRoot = ^TRoot;
 TRoot = object(TActions)
  constructor Init;
  destructor Done; virtual;
 public
  procedure Compile(const FName: String; var CompiledTime, CompiledLines, CompiledMemory: Longint);
 end;

 PRootCode = ^TRootCode;
 TRootCode = object(TExtendedCode)
  constructor Init(const AOwner: PRoot);
  procedure Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags); virtual;
 end;

const
 Root                   : PRoot                 = nil;

implementation
uses
     ccCmn,

     ccProto,
     ccExtend,
     ccHook,

     ccOper,
     ccUtil;

{ TRoot }

constructor TRoot.Init;
 begin
  TAction.Init('root', nil);

  Root:=@Self;

  Identifiers:=New(PIdentifiers, InitCustom(nil, @Self, $100, $100));

  with Identifiers^ do
   begin
    AddIdentifier(imExtendedProto, New(PStringExtendedProto, Init('STRING')));
    AddIdentifier(imExtendedProto, New(PNumberExtendedProto, Init('NUMBER')));
    AddIdentifier(imExtendedProto, New(PBooleanExtendedProto, Init('BOOLEAN')));
    AddIdentifier(imExtendedProto, New(PProcedureExtendedProto, Init('PROCEDURE')));
    AddIdentifier(imExtendedProto, New(PFunctionExtendedProto, Init('FUNCTION')));

    AddIdentifier(imActionProto, New(PProtoCreator, Init('IF', ifCreator)));
    AddIdentifier(imActionProto, New(PProtoCreator, Init('FOR', forCreator)));
    AddIdentifier(imActionProto, New(PProtoCreator, Init('WHILE', whileCreator)));
    AddIdentifier(imActionProto, New(PProtoCreator, Init('REPEAT', repeatCreator)));

    AddIdentifier(imNumberExpressionProto, New(PProtoCreator, Init('NIL', nilCreator)));
    AddIdentifier(imBooleanExpressionProto, New(PProtoCreator, Init('TRUE', trueCreator)));
    AddIdentifier(imBooleanExpressionProto, New(PProtoCreator, Init('FALSE', falseCreator)));
    AddIdentifier(imBooleanExpressionProto, New(PProtoCreator, Init('NOT', notCreator)));
    AddIdentifier(imBooleanOperatorProto, New(POperatorProtoCreator, Init('AND', andCreator)));
    AddIdentifier(imBooleanOperatorProto, New(POperatorProtoCreator, Init('OR', orCreator)));
    AddIdentifier(imBooleanOperatorProto, New(POperatorProtoCreator, Init('XOR', xorCreator)));
    AddIdentifier(imNumberExpressionProto, New(PProtoCreator, Init('NNOT', nnotCreator)));
    AddIdentifier(imNumberOperatorProto, New(POperatorProtoCreator, Init('NAND', nandCreator)));
    AddIdentifier(imNumberOperatorProto, New(POperatorProtoCreator, Init('NOR', norCreator)));
    AddIdentifier(imNumberOperatorProto, New(POperatorProtoCreator, Init('NXOR', nxorCreator)));

    AddIdentifier(imNumberOperatorProto, New(POperatorProtoCreator, Init('MOD', ModCreator)));

    AddIdentifier(imNumberExpressionProto, New(PProtoCreator, Init('STON', stonCreator)));
    AddIdentifier(imStringExpressionProto, New(PProtoCreator, Init('NTOS', ntosCreator)));
    AddIdentifier(imStringExpressionProto, New(PProtoCreator, Init('BTOS', btosCreator)));

    {$IFDEF WRITELN}
    AddIdentifier(imActionProto, New(PProtoCreator, Init('WRITELN', WriteLnCreator)));
    {$ENDIF}
   end;

  Code:=New(PRootCode, Init(@Self));
 end;

destructor TRoot.Done;
 begin
  inherited Done;

  Root:=nil;
 end;

{ public methods }

procedure TRoot.Compile(const FName: String; var CompiledTime, CompiledLines, CompiledMemory: Longint);
 var
  Tokenizer: PTokenizer;
 begin
  Tokenizer:=New(PTokenizer, Init(FName));

  {$IFDEF VIRTUALPASCAL}
  CompiledMemory:=MemUsed;
  {$ELSE}
  CompiledMemory:=MemAvail;
  {$ENDIF}

  CompiledTime:=Clock;

  Tokenizer^.Tokenize;

  Code^.Parse(Tokenizer, []);

  CompiledTime:=Clock - CompiledTime;

  CompiledLines:=Tokenizer^.Line;

  {$IFDEF VIRTUALPASCAL}
  CompiledMemory:=MemUsed - CompiledMemory;
  {$ELSE}
  CompiledMemory:=CompiledMemory - MemAvail;
  {$ENDIF}

  Dispose(Tokenizer, Done);
 end;

{ TRootCode }

constructor TRootCode.Init(const AOwner: PRoot);
 begin
  TCollection.Init($2, $2);

  Owner:=AOwner;
 end;

procedure TRootCode.Parse(const Tokenizer: PTokenizer; const TokenizerFlags: TTokenizerFlags);
 var
  Token: PToken;
  Identifier: PIdentifier;
 begin
  Token:=Tokenizer^.Next([tmToken, tmEnd]);

  while Token^.Mode = tmToken do
   begin
    if Token^.Value^ = 'END' then Break else
    if Token^.Value^ = 'HOOK' then
     begin
      Token:=Tokenizer^.Next([tmToken]);

      PActions(Owner)^.Identifiers^.SeekHookProto(Tokenizer, Token)^.Create(Tokenizer, Owner);
     end
    else
     PActions(Owner)^.Identifiers^.SeekExtendedProto(Tokenizer, Token)^.Create(Tokenizer, Owner);

    Token:=Tokenizer^.Next([tmToken, tmEnd]);
   end;
 end;

end.
