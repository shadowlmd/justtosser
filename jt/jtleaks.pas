unit jtLeaks;

interface

implementation
uses
     Leaker;

const
 Leak                   : Longint       = 0;
{$IFNDEF VIRTUALPASCAL}
 OldExitProc            : Pointer       = nil;
{$ENDIF}

{ ShowLeak }

procedure ShowLeak; far;
 begin
  LeakCount(Leak);

  if Leak <> 0 then
   WriteLn('leak: ', Leak);

  {$IFNDEF VIRTUALPASCAL}
  ExitProc:=OldExitProc;
  {$ENDIF}
 end;

{$IFDEF VIRTUALPASCAL}
initialization
 AddExitProc(ShowLeak);

 LeakFix(Leak);
{$ELSE}
begin
 LeakFix(Leak);

 OldExitProc:=ExitProc;
 ExitProc:=@ShowLeak;
{$ENDIF}
end.
