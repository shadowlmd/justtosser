unit jtRegExp;

interface
uses
{$IFDEF DPMI}
     WinTypes,
     WinProcs,
{$ENDIF}
{$IFDEF WIN32}
     Windows,
{$ENDIF}
{$IFDEF OS2}
     jtOS2,
{$ENDIF}

     Dos,

     Wizard,

     Strings,
     Objects,

     Common,
     Dispatch;

type
 TRegExpCreate = function(const AMask: PChar): Pointer;
 TRegExpCreateStr = function(const AMask: String): Pointer;
 TRegExpDestroy = procedure(const ARegExp: Pointer);
 TRegExpIsValid = function(const ARegExp: Pointer): Boolean;
 TRegExpMaskMatch = function(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean;
 TRegExpMaskMatchStr = function(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean;
 TRegExpGetErrorMsg = function(const ARegExp: Pointer): String;

 TRegExpPreprocessWildcard = function(const Wildcard: String): String;

 TRegExpStrNew = function(const Source: PChar): PChar;
 TRegExpStrAlloc = function(const Source: String): PChar;
 TRegExpStrDispose = procedure(const Source: PChar);

 TRegExpGetTitle = function: String;
 TRegExpGetVersion = function: String;
 TRegExpGetCopyright = function: String;

const
 RegExpCreate             : TRegExpCreate             = nil;
 RegExpCreateStr          : TRegExpCreateStr          = nil;
 RegExpDestroy            : TRegExpDestroy            = nil;
 RegExpIsValid            : TRegExpIsValid            = nil;
 RegExpMaskMatch          : TRegExpMaskMatch          = nil;
 RegExpMaskMatchStr       : TRegExpMaskMatchStr       = nil;
 RegExpGetErrorMsg        : TRegExpGetErrorMsg        = nil;
 RegExpPreprocessWildcard : TRegExpPreprocessWildcard = nil;

 RegExpStrNew             : TRegExpStrNew             = nil;
 RegExpStrAlloc           : TRegExpStrAlloc           = nil;
 RegExpStrDispose         : TRegExpStrDispose         = nil;

 RegExpGetTitle           : TRegExpGetTitle           = nil;
 RegExpGetVersion         : TRegExpGetVersion         = nil;
 RegExpGetCopyright       : TRegExpGetCopyright       = nil;

procedure RegExpSetPrefix(const APrefix: String);

procedure RegExpInit;
procedure RegExpDone;

implementation

const
 Prefix                 : PString      = nil;
 DefaultPrefix          : String[2]    = 're';
 Suffix                 = {$IFDEF DPMI}  'd16' {$ENDIF}
                          {$IFDEF WIN32} 'w32' {$ENDIF}
                          {$IFDEF OS2}   'os2' {$ENDIF};
 dll                    : THandle      = 0;

procedure RegExpSetPrefix(const APrefix: String);
 begin
  DisposeStr(Prefix);

  Prefix:=NewStr(APrefix);
 end;

procedure RegExpInit;
 var
  FName: array[0..255] of Char;
 procedure Prepare(var EntryPoint: Pointer; const Name: PChar; const Need: Boolean);
  begin
   EntryPoint:=GetProcAddress(dll, Name);

   if Need and (EntryPoint = nil) then
    Fatal('!', 'No ' + StrPas(Name) + ' entrypoint in ' + StrPas(FName));
  end;
 begin
  if Prefix = nil then
   begin
    Prefix:=NewStr(GetEnv('JTREGEXP'));

    if Prefix = nil then
     Prefix:=@DefaultPrefix;
   end;

  if Pos('\', Prefix^) = 0 then
   begin
    StrPCopy(FName, JTBase + Prefix^ + Suffix + '.dll');

    dll:=LoadLibrary(FName);

    if dll < 32 then
     begin
      StrPCopy(FName, Prefix^ + Suffix + '.dll');

      dll:=LoadLibrary(FName);
     end;
   end
  else
   begin
    StrPCopy(FName, Prefix^ + Suffix + '.dll');

    dll:=LoadLibrary(FName);
   end;

  if dll < 32 then
   Fatal('!', 'Unable to load ' + StrPas(FName) + ', rc=' + Long2Str(dll));

  Prepare(@RegExpCreate, 'regexpCreate', True);
  Prepare(@RegExpCreateStr, 'regexpCreateStr', True);
  Prepare(@RegExpCreate, 'regexpCreate', True);
  Prepare(@RegExpCreateStr, 'regexpCreateStr', True);
  Prepare(@RegExpDestroy, 'regexpDestroy', True);
  Prepare(@RegExpIsValid, 'regexpIsValid', True);
  Prepare(@RegExpMaskMatch, 'regexpMaskMatch', True);
  Prepare(@RegExpMaskMatchStr, 'regexpMaskMatchStr', True);
  Prepare(@RegExpGetErrorMsg, 'regexpGetErrorMsg', True);

  Prepare(@RegExpPreprocessWildcard, 'regexpPreprocessWildcard', False);

  Prepare(@RegExpStrNew, 'regexpStrNew', True);
  Prepare(@RegExpStrAlloc, 'regexpStrAlloc', True);
  Prepare(@RegExpStrDispose, 'regexpStrDispose', True);

  Prepare(@RegExpGetTitle, 'regexpGetTitle', True);
  Prepare(@RegExpGetVersion, 'regexpGetVersion', True);
  Prepare(@RegExpGetCopyright, 'regexpGetCopyright', True);
 end;

procedure RegExpDone;
 begin
  if (Prefix <> nil) and (Prefix <> @DefaultPrefix) then
   DisposeStr(Prefix);

  FreeLibrary(dll);
 end;

end.