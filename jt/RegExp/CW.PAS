{&Cdecl-,OrgName+,Use32-,LocInfo+}
library
  {$IFDEF DPMI}  CWd16 {$ENDIF}
  {$IFDEF WIN32} CWw32 {$ENDIF}
  {$IFDEF OS2}   CWos2 {$ENDIF};

{
 Simple Wildcards Support Library

 (c) by Vladimir S. Lokhov <vsl@tula.net> <2:5022/18.14>, 1994-2000.
 (c) by sk // [rAN], Feb 2001.
}

uses
     Wizard,

     skCommon,

     Strings,

     Objects;

const
 Version        = '1.0';
 Copyright      = '(q) by Vladimir S. Lokhov, sk // [rAN], 1994-2001';

type
 PWildcard = ^TWildcard;
 TWildcard = object(TObject)
 public
  constructor Init(const AWildcard: PChar);
  constructor InitStr(const AWildcard: String);
  function MaskMatch(const Value: PChar; CaseSensitive: Boolean): Boolean;
  function MaskMatchStr(const Value: String; CaseSensitive: Boolean): Boolean;
  function GetWildcard: PChar;
  function GetWildcardStr: String;
  destructor Done; virtual;
 private
  Wildcard, WildcardUp: PString;
  WildcardPChar: PChar;
 end;

{ StrAlloc }

function StrAlloc(const S: String): PChar;
 var
  P: PChar;
 begin
  GetMem(P, Length(S) + 1);

  StrPCopy(P, S);

  StrAlloc:=P;
 end;

{ TWildcard }

constructor TWildcard.Init(const AWildcard: PChar);
 begin
  InitStr(FromASCIIZ(AWildcard));
 end;

constructor TWildcard.InitStr(const AWildcard: String);
 begin
  inherited Init;

  Wildcard:=NewStr(AWildcard);
  WildcardUp:=NewStr(AWildcard);

  if WildcardUp <> nil then
   StUpcaseEx(WildcardUp^);

  WildcardPChar:=StrAlloc(AWildcard);
 end;

function TWildcard.MaskMatch(const Value: PChar; CaseSensitive: Boolean): Boolean;
 begin
  MaskMatch:=MaskMatchStr(FromASCIIZ(Value), CaseSensitive);
 end;

function TWildcard.MaskMatchStr(const Value: String; CaseSensitive: Boolean): Boolean;
 var
  ValueUp: PString;
 begin
  if Wildcard = nil then
   MaskMatchStr:=Value = ''
  else
   if CaseSensitive then
    MaskMatchStr:=CheckWildcard(Value, Wildcard^)
   else
    begin
     ValueUp:=NewStr(Value);

     if ValueUp <> nil then
      StUpcaseEx(ValueUp^);

     if ValueUp = nil then
      MaskMatchStr:=CheckWildcard('', Wildcard^)
     else
      MaskMatchStr:=CheckWildcard(ValueUp^, Wildcard^);

     DisposeStr(ValueUp);
    end;
 end;

function TWildcard.GetWildcard: PChar;
 begin
  GetWildcard:=WildcardPChar;
 end;

function TWildcard.GetWildcardStr: String;
 begin
  if Wildcard = nil then
   GetWildcardStr:=''
  else
   GetWildcardStr:=Wildcard^;
 end;

destructor TWildcard.Done;
 begin
  DisposeStr(WildcardUp);
  DisposeStr(Wildcard);

  StrDispose(WildcardPChar);

  inherited Done;
 end;

{ TWildcard object interface }

function regexpCreate(const AMask: PChar): Pointer; export;
 begin
  regexpCreate:=New(PWildcard, Init(AMask));
 end;

function regexpCreateStr(const AMask: String): Pointer; export;
 begin
  regexpCreateStr:=New(PWildcard, InitStr(AMask));
 end;

procedure regexpDestroy(const ARegExp: Pointer); export;
 begin
  Dispose(PWildcard(ARegExp), Done);
 end;

function regexpIsValid(const ARegExp: Pointer): Boolean; export;
 begin
  regexpIsValid:=True;
 end;

function regexpMaskMatch(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean; export;
 begin
  regexpMaskMatch:=PWildcard(ARegExp)^.MaskMatch(Addr, CaseSensitive);
 end;

function regexpMaskMatchStr(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean; export;
 begin
  regexpMaskMatchStr:=PWildcard(ARegExp)^.MaskMatchStr(Addr, CaseSensitive);
 end;

function regexpGetErrorMsg(const ARegExp: Pointer): String; export;
 begin
  regexpGetErrorMsg:='';
 end;

function regexpGetRegExp(const ARegExp: Pointer): PChar; export;
 begin
  regexpGetRegExp:=PWildcard(ARegExp)^.GetWildcard;
 end;

function regexpGetRegExpStr(const ARegExp: Pointer): String; export;
 begin
  regexpGetRegExpStr:=PWildcard(ARegExp)^.GetWildcardStr;
 end;

{ string handling thunks }

function regexpStrAlloc(const S: String): PChar; export;
 begin
  regexpStrAlloc:=StrAlloc(S);
 end;

function regexpStrNew(Str: PChar): PChar; export;
 begin
  regexpStrNew:=StrNew(Str);
 end;

procedure regexpStrDispose(Str: PChar); export;
 begin
  StrDispose(Str);
 end;

{ version and copyright information }

function regexpGetTitle: String; export;
 begin
  regexpGetTitle:='Simple Wildcard Support Library';
 end;

function regexpGetVersion: String; export;
 begin
  regexpGetVersion:=Version;
 end;

function regexpGetCopyright: String; export;
 begin
  regexpGetCopyright:=Copyright;
 end;

exports
 regexpCreate,
 regexpCreateStr,
 regexpDestroy,
 regexpIsValid,
 regexpMaskMatch,
 regexpMaskMatchStr,
 regexpGetErrorMsg,
 regexpGetRegExp,
 regexpGetRegExpStr,

 regexpStrAlloc,
 regexpStrNew,
 regexpStrDispose,

 regexpGetTitle,
 regexpGetVersion,
 regexpGetCopyright;

begin
end.