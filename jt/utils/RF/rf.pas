uses
     Objects,
     Drivers,

     RStream,

     PlugSIDE,

     Wizard,

     ResFile;

var
 rf: PResFile;

function PrepareName(FName: String): String;
 var
  S: String;
  K: Byte;
 begin
  S:='';

  for K:=1 to Length(FName) do
   if FName[K] in ['\', '/', ':', '*', '?', '"', '<', '>', '|'] then
    S:=S + '_'
   else
    S:=S + FName[K];

  PrepareName:=S;
 end;

procedure MakeList;
 procedure Dump(const Item: PResItem);
  function IsJunk(const Junk: Boolean): String;
   begin
    if Junk then
     IsJunk:=' junk'
    else
     IsJunk:='';
   end;
  begin
   PrintStr(' ' + Pad(Item^.Name^, 37) + ' ' +
                  HexL(Item^.HeaderOffset) + ' ' +
                  HexL(Item^.DataOffset) + ' ' +
                  HexL(Item^.DataSize) + ' ' +
                  HexL(Item^.Size) +
                  IsJunk(Item^.Junk) + #13#10);
  end;
 begin
  PrintStr('list of ' + ParamStr(1) + ' follows:'#13#10);

  PrintStr(#13#10);

  if rf^.Index^.Count <> 0 then
   begin
    PrintStr(' resource name                         head ofs data ofs datasize     size junk'#13#10);
    PrintStr(' ------------------------------------- -------- -------- -------- -------- ----'#13#10);

    rf^.Index^.ForEach(@Dump);

    PrintStr(' ------------------------------------- -------- -------- -------- -------- ----'#13#10);

    PrintStr(' ' + Long2Str(rf^.Index^.Count) + ' resource(s)'#13#10);
   end
  else
   PrintStr(' no resources'#13#10);
 end;

procedure AddFiles;
 var
  Stream: PStream;
  FName, AddAs: String;
 begin
  FName:=ParamStr(3);
  AddAs:=ParamStr(4);

  if AddAs = '' then
   AddAs:=JustFileName(FName);

  Stream:=New(PBufStream, Init(FName, stOpenRead, 2048));

  if Stream^.Status = stOk then
   if rf^.Add(AddAs, Stream) then
    PrintStr('added ' + AddAs + ', ' + Long2StrFmt(Stream^.GetSize) + ' byte(s)' + #13#10)
   else
    PrintStr('unable to add ' + FName + #13#10)
  else
   PrintStr('failed to open ' + FName + ', rc=' + Long2Str(Stream^.Status) + #13#10);

  Dispose(Stream, Done);
 end;

procedure RemoveFile;
 var
  K: Longint;
 begin
  for K:=3 to ParamCount do
   if rf^.Remove(ParamStr(K)) then
    PrintStr(ParamStr(K) + ' removed'#13#10)
   else
    PrintStr('unable to remove ' + ParamStr(K) + #13#10);
 end;

procedure ExtractFile;
 var
  Name, ExtractTo: String;
  Stream: PStream;
 begin
  Name:=ParamStr(3);

  ExtractTo:=ParamStr(4);

  if ExtractTo = '' then
   ExtractTo:=Name;

  Stream:=New(PBufStream, Init(ExtractTo, stCreate, 2048));

  if Stream^.Status <> stOk then
   PrintStr('unable to create ' + ExtractTo + ', rc=' + Long2Str(Stream^.Status) + #13#10)
  else
   if rf^.Get(Name, Stream) then
    PrintStr('extracted ' + Name + ' to ' + ExtractTo + #13#10)
   else
    PrintStr('failed to extract ' + Name + #13#10);

  Dispose(Stream, Done);
 end;

procedure Info;
 var
  JunkSize, DataSize, TotalSize: Longint;
 begin
  rf^.GetSizes(JunkSize, DataSize, TotalSize);

  PrintStr('Junk ..... ' + Long2StrFmt(JunkSize) + ' bytes'#13#10);
  PrintStr('Data ..... ' + Long2StrFmt(DataSize) + ' bytes'#13#10);
  PrintStr('Total .... ' + Long2StrFmt(TotalSize) + ' bytes '#13#10);
 end;

procedure Pack;
 var
  Stream: PRamStream;
  AJunkSize, BJunkSize, DataSize, TotalSize: Longint;
 begin
  rf^.GetSizes(AJunkSize, DataSize, TotalSize);

  PrintStr('packing...');

  Stream:=New(PRamStream, Init);

  rf^.Pack(Stream);

  Dispose(Stream, Done);

  rf^.GetSizes(BJunkSize, DataSize, TotalSize);

  PrintStr(' saved ' + Long2StrFmt(AJunkSize - BJunkSize) + ' byte(s)'#13#10);
 end;

procedure Expand;
 var
  Target: String;
 procedure ExpandResource(const Item: PResItem);
  var
   S: PDosStream;
  begin
   if not Item^.Junk then
    begin
     PrintStr(Item^.Name^);

     S:=New(PDosStream, Init(Target + PrepareName(Item^.Name^), stCreate));

     if S^.Status <> stOk then
      PrintStr(' - failed to create ' + Target + PrepareName(Item^.Name^))
     else
      if not rf^.Get(Item^.Name^, S) then
       PrintStr(' - failed to extract');

     Dispose(S, Done);

     PrintStr(#13#10);
    end;
  end;
 begin
  Target:=ParamStr(3);

  if Target <> '' then
   Target:=AddBackSlash(Target);

  if Target = '' then
   PrintStr('expanding ' + ParamStr(1) + ' to current directory...'#13#10)
  else
   PrintStr('expanding ' + ParamStr(1) + ' to ' + Target + '...'#13#10);

  rf^.Index^.ForEach(@ExpandResource);

  PrintStr('done'#13#10);
 end;

var
 S: String;
 TempStream: PStream;
begin
 PrintStr('RF' + OSid + ', v1.1, (q) by sk // [rAN], 2001-2.'#13#10#13#10);

 if ParamCount < 2 then
  begin
   PrintStr('This utility provided to operate JustTosser resourcefiles.'#13#10#13#10);

   PrintStr('syntax: rf fname List'#13#10);
   PrintStr('        rf fname Add filename [add_as_name]'#13#10);
   PrintStr('        rf fname Remove name [name etc]'#13#10);
   PrintStr('        rf fname Extract name [extract_to_fname]'#13#10);
   PrintStr('        rf fname Info'#13#10);
   PrintStr('        rf fname Pack'#13#10);
   PrintStr('        rf fname Expand [target_dir]'#13#10);

   Halt(255);
  end;

 rf:=New(PResFile, Init(ParamStr(1), rffManualPack));

 if rf = nil then
  begin
   PrintStr('unable to open/create ' + ParamStr(1));

   Halt(255);
  end;

 S:=ParamStr(2);

 StUpcaseEx(S);

 if S = 'LIST' then MakeList else
 if S = 'ADD' then AddFiles else
 if S = 'REMOVE' then RemoveFile else
 if S = 'EXTRACT' then ExtractFile else
 if S = 'EXPAND' then Expand else
 if S = 'INFO' then Info else
 if S = 'PACK' then Pack else
  PrintStr('unknown command, check hands!');

 Dispose(rf, Done);
end.
