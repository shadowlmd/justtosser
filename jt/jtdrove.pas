unit jtDrove;

interface

procedure DroveInit;

procedure PrintStr(const S: String);
procedure PrintStrStdErr(const S: String);

implementation
uses
     Drivers,

     Dos,

     Wizard,

     HostAPI;

{ DroveInit }

procedure DroveInit;
 const
  Dividers: TCharset = [' ', ',', ';'];
 var
  Variable, Key: String;
  K: Byte;
 begin
  EnableTitleChange:=GetEnv('JTNOTITLE') = '';
  EnableStatusChange:=GetEnv('JTNOSTATUS') = '';
  EnableConsole:=GetEnv('JTNOCONSOLE') = '';
  EnableKeyboard:=GetEnv('JTNOKEYBOARD') = '';

  jthmEnabled:=GetEnv('JTHMDISABLE') = '';
  jthmStatistix:=GetEnv('JTHMSTAT') <> '';

  if GetEnv('JTHMHEAPSIZE') <> '' then
   if not Str2Longint(GetEnv('JTHMHEAPSIZE'), jthmHeapSize) then
    begin
     EnableConsole:=True;

     PrintStr('invalid JT environment variable JTHMHEAPSIZE value'#13#10);

     Halt(255);
    end;

  Variable:=GetEnv('JT');

  for K:=1 to WordCount(Variable, Dividers) do
   begin
    Key:=ExtractWord(K, Variable, Dividers);

    StUpcaseEx(Key);

    if Key = 'NOTITLE' then EnableTitleChange:=False else
    if Key = 'NOSTATUS' then EnableStatusChange:=False else
    if Key = 'NOCONSOLE' then EnableConsole:=False else
    if Key = 'NOKEYBOARD' then EnableKeyboard:=False else
    if Key = 'JTHMDISABLE' then jthmEnabled:=False else
     begin
      EnableConsole:=True;

      PrintStr('invalid JT environment variable value "' + Key + '"'#13#10);

      Halt(255);
     end;
   end;
 end;

{ PrintStr }

procedure PrintStr(const S: String);
 begin
  if EnableConsole then
   Drivers.PrintStr(S);
 end;

{ PrintStrStdErr }

procedure PrintStrStdErr(const S: String);
{$IFNDEF VIRTUALPASCAL} assembler;
 asm
  mov al, [EnableConsole]
  cmp al, 1
  jne @@quit

  push ds
  lds si, s
  cld
  lodsb
  xor ah, ah
  xchg ax, cx
  mov ah, 40h
  mov bx, 2
  mov dx, si
  int 21h
  pop ds

 @@quit:
 end;
{$ELSE}
 var
  Count: Longint;
 begin
  if EnableConsole then
   SysFileWrite(SysFileStdErr, S[1], Length(S), Count);
 end;
{$ENDIF}

begin
end.
