{&Cdecl-,OrgName+}
unit REapi;

{
 Regular Expressions Support
 DLL API

 (c) by sk // [rAN], Feb 2001.
}

interface

{ TRegExp object interface }

function regexpCreate(const AMask: PChar): Pointer;
function regexpCreateStr(const AMask: String): Pointer;
function regexpCreateWildcard(const AWildcard: String): Pointer;
procedure regexpDestroy(const ARegExp: Pointer);
function regexpIsValid(const ARegExp: Pointer): Boolean;
function regexpMaskMatch(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean;
function regexpMaskMatchStr(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean;
function regexpGetErrorMsg(const ARegExp: Pointer): String;
function regexpGetRegExp(const ARegExp: Pointer): PChar;
function regexpGetRegExpStr(const ARegExp: Pointer): String;

{ direct thunks }

function regexpGrepCheck(const Mask, Data: String; CaseSensitive: Boolean): Boolean;
function regexpGrepCheckPChar(const Mask, Data: PChar; CaseSensitive: Boolean): Boolean;
function regexpGrepReplace(const Mask, Data, ReplaceTo: String; CaseSensitive: Boolean): String;
function regexpGrepReplacePChar(const Mask, Data, ReplaceTo: PChar; CaseSensitive: Boolean): PChar;

{ stuff }

function regexpPreprocessWildcard(const Wildcard: String): String;

{ string handling thunks }

function regexpStrAlloc(const S: String): PChar;
function regexpStrNew(Str: PChar): PChar;
procedure regexpStrDispose(Str: PChar);

{ version and copyright information }

function regexpGetTitle: String;
function regexpGetVersion: String;
function regexpGetCopyright: String;

implementation

{$IFNDEF DPMI}
const
 dll = {$IFDEF WIN32}'rew32.dll' {$ENDIF}
       {$IFDEF OS2}  'reos2.dll' {$ENDIF};
{$ENDIF}

function regexpCreate(const AMask: PChar): Pointer; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpCreateStr(const AMask: String): Pointer; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpCreateWildcard(const AWildcard: String): Pointer; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
procedure regexpDestroy(const ARegExp: Pointer); external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpIsValid(const ARegExp: Pointer): Boolean; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpMaskMatch(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean;
 external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpMaskMatchStr(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean;
 external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGetErrorMsg(const ARegExp: Pointer): String; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGetRegExp(const ARegExp: Pointer): PChar; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGetRegExpStr(const ARegExp: Pointer): String; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};

function regexpGrepCheck(const Mask, Data: String; CaseSensitive: Boolean): Boolean;
 external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGrepCheckPChar(const Mask, Data: PChar; CaseSensitive: Boolean): Boolean;
 external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGrepReplace(const Mask, Data, ReplaceTo: String; CaseSensitive: Boolean): String;
 external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGrepReplacePChar(const Mask, Data, ReplaceTo: PChar; CaseSensitive: Boolean): PChar;
 external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};

function regexpPreprocessWildcard(const Wildcard: String): String; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};

function regexpStrAlloc(const S: String): PChar; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpStrNew(Str: PChar): PChar; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
procedure regexpStrDispose(Str: PChar); external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};

function regexpGetTitle: String; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGetVersion: String; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};
function regexpGetCopyright: String; external {$IFDEF DPMI} 'red16' {$ELSE} dll {$ENDIF};

end.