{&Cdecl-,OrgName+,Use32-,LocInfo+}
library
  {$IFDEF DPMI}  REd16 {$ENDIF}
  {$IFDEF WIN32} REw32 {$ENDIF}
  {$IFDEF OS2}   REos2 {$ENDIF};

{
 Regular Expressions Support
 DLL thunk

 (c) by sk // [rAN], Feb 2001.
}

uses
     Strings,
     RegExp,

     skCommon;

const
 Version        = '1.0';
 Copyright      = '(q) by raVen, sk // [rAN], 199x-2001';

{ TRegExp object interface }

function regexpCreate(const AMask: PChar): Pointer; export;
 begin
  regexpCreate:=New(PRegExp, Init(AMask));
 end;

function regexpCreateStr(const AMask: String): Pointer; export;
 begin
  regexpCreateStr:=New(PRegExp, InitStr(AMask));
 end;

function regexpCreateWildcard(const AWildcard: String): Pointer; export;
 begin
  regexpCreateWildcard:=New(PRegExp, InitWildcard(AWildcard));
 end;

procedure regexpDestroy(const ARegExp: Pointer); export;
 begin
  Dispose(PRegExp(ARegExp), Done);
 end;

function regexpIsValid(const ARegExp: Pointer): Boolean; export;
 begin
  regexpIsValid:=PRegExp(ARegExp)^.IsValid;
 end;

function regexpMaskMatch(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean; export;
 begin
  regexpMaskMatch:=PRegExp(ARegExp)^.MaskMatch(Addr, CaseSensitive);
 end;

function regexpMaskMatchStr(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean; export;
 begin
  regexpMaskMatchStr:=PRegExp(ARegExp)^.MaskMatchStr(Addr, CaseSensitive);
 end;

function regexpGetErrorMsg(const ARegExp: Pointer): String; export;
 begin
  regexpGetErrorMsg:=PRegExp(ARegExp)^.GetErrorMsg;
 end;

function regexpGetRegExp(const ARegExp: Pointer): PChar; export;
 begin
  regexpGetRegExp:=PRegExp(ARegExp)^.GetRegExp;
 end;

function regexpGetRegExpStr(const ARegExp: Pointer): String; export;
 begin
  regexpGetRegExpStr:=FromASCIIZ(PRegExp(ARegExp)^.GetRegExp);
 end;

{ direct thunks }

function regexpGrepCheck(const Mask, Data: String; CaseSensitive: Boolean): Boolean; export;
 begin
  regexpGrepCheck:=GrepCheck(Mask, Data, CaseSensitive);
 end;

function regexpGrepCheckPChar(const Mask, Data: PChar; CaseSensitive: Boolean): Boolean; export;
 begin
  regexpGrepCheckPChar:=GrepCheckPChar(Mask, Data, CaseSensitive);
 end;

function regexpGrepReplace(const Mask, Data, ReplaceTo: String; CaseSensitive: Boolean): String; export;
 begin
  regexpGrepReplace:=GrepReplace(Mask, Data, ReplaceTo, CaseSensitive);
 end;

function regexpGrepReplacePChar(const Mask, Data, ReplaceTo: PChar; CaseSensitive: Boolean): PChar; export;
 begin
  regexpGrepReplacePChar:=GrepReplacePChar(Mask, Data, ReplaceTo, CaseSensitive);
 end;

{ stuff }

function regexpPreprocessWildcard(const Wildcard: String): String; export;
 begin
  regexpPreprocessWildcard:=PreprocessWildcard(Wildcard);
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
  regexpGetTitle:='Regular Expressions Support Library';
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
 regexpCreateWildcard,
 regexpDestroy,
 regexpIsValid,
 regexpMaskMatch,
 regexpMaskMatchStr,
 regexpGetErrorMsg,
 regexpGetRegExp,
 regexpGetRegExpStr,

 regexpGrepCheck,
 regexpGrepCheckPChar,
 regexpGrepReplace,
 regexpGrepReplacePChar,

 regexpPreprocessWildcard,

 regexpStrAlloc,
 regexpStrNew,
 regexpStrDispose,

 regexpGetTitle,
 regexpGetVersion,
 regexpGetCopyright;

begin
end.