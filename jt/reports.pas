unit Reports;

interface
uses
     Objects,

     Common,

     jtMHLcmn,

     PlugSIDE,
     PlugAPI,

     HostAPI,

     Wizard;

procedure rInit;
procedure rFlush;
procedure rDone;

procedure Report(const S: String; const Log: Boolean); export;

implementation

const
 ReportsContent         : PStrings      = nil;

 ReportsContentStorage                  = '$report$.txt';

{ rInit }

procedure rInit;
 var
  F: Text;
  S: String;
 begin
  ReportsContent:=New(PStrings, Init($10, $10));

  if IOResult <> 0 then;

  Assign(F, ReportsContentStorage);
  Reset(F);

  if IOResult = 0 then
   begin
    while not Eof(F) do
     begin
      ReadLn(F, S);

      ReportsContent^.Insert(NewStr(S));
     end;

    Close(F);

    if IOResult <> 0 then;
   end;
 end;

{ rFlush }

procedure rFlush;
 var
  msg, msgp: Pointer;
 procedure Perform(const S: PString); far;
  begin
   if S = nil then
    jt.msg.p.PutString(msgp, '')
   else
    jt.msg.p.PutString(msgp, S^);
  end;
 var
  Address: TAddress;
  S: String;
 begin
  if ReportsContent^.Count > 0 then
   begin
    msg:=jt.msg.Create;

    jt.st.Add(jt.msg.st(msg), 'Source', Pointer(tsLocalInbound), nil);

    jt.core.GetMainSysop(S);

    jt.msg.SetArea(msg, jt.area.GetName(jt.area.SeekNetmail)^);
    jt.msg.SetFromName(msg, FullTitle);
    jt.msg.SetToName(msg, S);
    jt.msg.SetSubject(msg, JokeSwitch('vehicle reporting', 'no pasaran'));

    msgp:=jt.msg.CreateParser(msg, True);

    jt.core.GetMainAddress(Address);

    jt.msg.p.SetFromAndToAddress(msgp, Address, Address, True);

    jt.msg.p.SetKludge(msgp, #1'PID:', #1'PID: ' + JokeSwitch(PID, 'Automatic Sysop Annoyer'));

    jt.msg.p.PutString(msgp, '');

    ReportsContent^.ForEach(@Perform);

    jt.msg.p.PutString(msgp, '');

    jt.msg.p.PutTearline(msgp);

    jt.msg.p.PutOrigin(msgp, Address);

    jt.msg.DestroyParser(msgp);

    jt.tossscan.TossMessage(msg);

    ReportsContent^.FreeAll;
   end;
 end;

{ rDone }

procedure rDone;
 var
  F: Text;
 procedure Perform(const S: PString); far;
  begin
   WriteLn(F, GetPString(S));
  end;
 begin
  if IOResult <> 0 then;

  Assign(F, ReportsContentStorage);

  if ReportsContent^.Count > 0 then
   begin
    Rewrite(F);

    if IOResult = 0 then
     begin
      ReportsContent^.ForEach(@Perform);

      Close(F);
     end;
   end
  else
   begin
    Erase(F);

    if IOResult <> 0 then;
   end;

  Dispose(ReportsContent, Done);

  ReportsContent:=nil;
 end;

{ Report }

procedure Report(const S: String; const Log: Boolean);
 var
  F: Text;
 begin
  LogWrite('!', S);

  if ReportsContent <> nil then
   ReportsContent^.Insert(NewStr(S));
 end;

end.
