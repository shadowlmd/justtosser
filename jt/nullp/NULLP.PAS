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
   WriteLn('NULLpiper v1.0, (q) by sk // [rAN], 2000.');
   WriteLn;
   WriteLn('usage: nullp any_command_to_run params');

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

 rc:=SysPipeClose(ReadHandle);

 if rc <> 0 then
  WriteLn('unable to close pipe, rc=', rc);

 Halt(SysExitCode);
end.
