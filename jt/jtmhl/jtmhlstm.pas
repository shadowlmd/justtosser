unit jtMHLstm;

interface
uses
{$IFDEF VIRTUALPASCAL}
     vpUsrLow,
{$ENDIF}

     Objects;

const
 stDenyAll    = $10;
 stDenyWrite  = $20;
 stDenyRead   = $30;
 stDenyNone   = $40;

type
 PDosStreamEx = ^TDosStreamEx;
 TDosStreamEx = object(TDosStream)
  function Lock(const Start, Length: Longint): Word;
  function Unlock(const Start, Length: Longint): Word;
 end;

implementation

{ public methods }

{$IFDEF VIRTUALPASCAL}

function TDosStreamEx.Lock(const Start, Length: Longint): Word;
 begin
  Lock:=SysLockFile(Handle, Start, Length);
 end;

function TDosStreamEx.Unlock(const Start, Length: Longint): Word;
 begin
  Unlock:=SysUnlockFile(Handle, Start, Length);
 end;

{$ELSE}

function TDosStreamEx.Lock(const Start, Length: Longint): Word; assembler;
 asm
  les   di, Self
  mov   ax, 5C00h
  mov   bx, es:[di].TDosStreamEx.Handle
  mov   cx, Start.Word[0]
  mov   dx, Start.Word[2]
  mov   si, Length.Word[0]
  mov   di, Length.Word[2]
  int   21h
  jnc   @@ok
  jmp   @@finish
@@ok:
  xor   ax, ax
@@finish:
 end;

function TDosStreamEx.Unlock(const Start, Length: Longint): Word; assembler;
 asm
  les   di, Self
  mov   ax, 5C01h
  mov   bx, es:[di].TDosStreamEx.Handle
  mov   cx, Start.Word[0]
  mov   dx, Start.Word[2]
  mov   si, Length.Word[0]
  mov   di, Length.Word[2]
  int   21h
  jnc   @@ok
  jmp   @@finish
@@ok:
  xor   ax, ax
@@finish:
 end;

{$ENDIF}

end.