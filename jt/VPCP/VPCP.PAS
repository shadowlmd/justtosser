uses vpSysLow,

     Strings,
     Dos;

const
 BufferSize = 1024 * 1024;

var
 ReadHandle, WriteHandle: Longint;
 Path, CmdLine: array[0..1023] of Char;
 K, rc, pid, BytesRead: Longint;
 IsClosing: Boolean;
 Buffer: PChar;
 S: String;
begin
 if ParamCount = 0 then
  begin
   WriteLn('VPCpiper v1.0, (q) by sk // [rAN], 2000.');
   WriteLn;
   WriteLn('usage: vpcp vpc.exe switches');

   Halt(255);
  end;

 rc:=SysPipeCreate(ReadHandle, WriteHandle, BufferSize);

 if rc <> 0 then
  begin
   WriteLn('unable to create pipe, rc=', rc);

   Halt;
  end;

 S:=ParamStr(1);

 for K:=2 to ParamCount do
  S:=Concat(S, ' ', ParamStr(K));

 StrPCopy(Path, GetEnv('COMSPEC'));
 StrPCopy(CmdLine, '/C ' + S);

 rc:=SysExecute(Path, CmdLine, nil, False, @pid, SysFileStdIn, WriteHandle, WriteHandle);

 GetMem(Buffer, BufferSize);

 rc:=SysPipePeek(ReadHandle, Buffer, BufferSize, BytesRead, IsClosing);

 if rc <> 0 then
  WriteLn('error reading pipe, rc=', rc)
 else
  begin
   K:=0;
   S:='';

   while K < BytesRead do
    begin
     case Buffer[K] of
      #13:
       begin
        S:=Concat(S, Buffer[K]);

        if Buffer[K + 1] = #10 then
         begin
          S:=Concat(S, Buffer[K + 1]);

          Inc(K);
         end;

        if Copy(S, 1, 23) = 'Virtual Pascal  Version' then else
        if Copy(S, 1, 14) = 'Registered to:' then else
         Write(Output, S);

        S:='';
       end;
     else
      S:=Concat(S, Buffer[K]);
     end;

     Inc(K);
    end;
  end;

 FreeMem(Buffer, BufferSize);

 rc:=SysPipeClose(ReadHandle);

 if rc <> 0 then
  WriteLn('unable to close pipe, rc=', rc);

 Halt(SysExitCode);
end.
