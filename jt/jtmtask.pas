unit jtMTask;

interface
uses
     Objects,

     PlugSIDE;

const
 GlobalMutexName        : String        = 'JustTosserIsBusy';

 TitlesStack            : PStrings      = nil;

procedure mtInit;
procedure mtDone;

function mtLockFile(var F; const Start, Length: Longint): Longint;
function mtUnlockFile(var F; const Start, Length: Longint): Longint;

procedure PopAllTitles;

implementation

uses
{$IFDEF VIRTUALPASCAL}
     vpSysLow,
     vpUsrLow,

     Strings,
{$ENDIF}
{$IFDEF WIN32}
     Windows,
{$ENDIF}

     Titles,

     Common,

     Wizard,

     HostAPI;

{$IFDEF VIRTUALPASCAL}
var
 GlobalMutex: TSemHandle;
{$ENDIF}

procedure mtInit;
 {$IFDEF VIRTUALPASCAL}
 var
  MutexName: PChar;
 {$ENDIF}
 begin
  TitlesStack:=New(PStrings, Init($10, $10));

  PushTitle;

  {$IFDEF VIRTUALPASCAL}
  GetMem(MutexName, Length(GlobalMutexName) + 1);

  StrPCopy(MutexName, GlobalMutexName);

  GlobalMutex:=SemCreateMutex(MutexName, True, False);

  FreeMem(MutexName, Length(GlobalMutexName) + 1);

  if not SemRequestMutex(GlobalMutex, 1) then
   begin
    SetTitle('busy (waiting)');

    SetStatus('other JT copy is busy, waiting...');

    repeat
     if SemRequestMutex(GlobalMutex, 100) then
      Break;

     if Cancelled then
      begin
       ClearStatus;

       PopTitle;

       Fatal('!', 'Cancelled while waiting for other copy.');
      end;
    until False;

    ClearStatus;
   end;
  {$ENDIF}

  SetTitle('startup');
 end;

procedure mtDone;
 begin
  {$IFDEF VIRTUALPASCAL}
  SemReleaseMutex(GlobalMutex);

  SemCloseMutex(GlobalMutex);
  {$ENDIF}

  PopAllTitles;

  Dispose(TitlesStack, Done);
 end;

{$IFNDEF VIRTUALPASCAL}
function SysLockFile(Handle: Word; _LockStart: LongInt; _LockLength: LongInt): Word; assembler;
 asm
  mov ax, 5C00h
  mov bx, Handle
  mov cx, _LockStart.Word[0]
  mov dx, _LockStart.Word[2]
  mov si, _LockLength.Word[0]
  mov di, _LockLength.Word[2]
  int 21h
  jnc @@1
  xor ax, ax
 @@1:
 end;

function SysUnLockFile(Handle: Word; _LockStart: LongInt; _LockLength: LongInt): Word; assembler;
 asm
  mov ax, 5C00h
  mov bx, Handle
  mov cx, _LockStart.Word[0]
  mov dx, _LockStart.Word[2]
  mov si, _LockLength.Word[0]
  mov di, _LockLength.Word[2]
  int 21h
  jnc @@1
  xor ax, ax
 @@1:
 end;
{$ENDIF}

{ file locker }

type
 TFileRec = record
  Handle: Integer;
  Mode: Integer;
 end;

function mtLockFile(var F; const Start, Length: Longint): Longint;
 begin
  mtLockFile:=SysLockFile(TFileRec(F).Handle, Start, Length);
 end;

function mtUnlockFile(var F; const Start, Length: Longint): Longint;
 begin
  mtUnlockFile:=SysUnlockFile(TFileRec(F).Handle, Start, Length);
 end;

procedure PopAllTitles;
 begin
  if TitlesStack <> nil then
   while TitlesStack^.Count <> 0 do
    PopTitle;
 end;

end.
