unit PiperPst;

{
  todo: attributes
}

interface
uses
     Objects,
     Wizard,

     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     jtMHLcmn,

     PiperCmn;

type
 PPostPiper = ^TPostPiper;
 TPostPiper = object(TPiper)
  Areas: PSimpleCollection;
  FromName: PString;
  ToName: PString;
  Subject: PString;
  FromAddress: TAddress;
  ToAddress: TAddress;

  constructor Init(const AName: String);
  procedure Valid(const Linker: Pointer); virtual;
  procedure HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); virtual;
  function Create: Pointer; virtual;
  procedure ThrowOut(const Amsg: Pointer); virtual;
  destructor Done; virtual;
 end;

const
 AttributesNetmail              = maNone;
 Attributes                     = maNone;

implementation

{ TPostPiper }

constructor TPostPiper.Init(const AName: String);
 begin
  inherited Init(AName);

  Areas:=New(PSimpleCollection, Init($1, $4));

  ClearAddress(FromAddress);
  ClearAddress(ToAddress);
 end;

procedure TPostPiper.Valid(const Linker: Pointer);
 begin
  if Areas^.Count = 0 then jt.linker.Error(Linker, 'I think there must be at least one AREA switch');
 end;

procedure TPostPiper.HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer);
 procedure SetPString(var S: PString; Value: String);
  begin
   DisposeStr(S);

   S:=NewStr(Value);
  end;
 var
  Area: Pointer;
  S: String;
 begin
  if Keyword = 'AREA' then
   begin
    S:=jt.linker.ParseStringToken(Linker, Value);

    Area:=jt.area.Seek(S);

    if Area = nil then
     jt.linker.Error(Linker, 'unknown area "' + S + '"');

    Areas^.Insert(Area);
   end else
  if Keyword = 'FROMNAME' then SetPString(FromName, jt.linker.ParseStringToken(Linker, Value)) else
  if Keyword = 'TONAME' then SetPString(ToName, jt.linker.ParseStringToken(Linker, Value)) else
  if Keyword = 'SUBJECT' then SetPString(Subject, jt.linker.ParseStringToken(Linker, Value)) else
  if Keyword = 'FROMADDRESS' then
   begin
    ClearAddress(FromAddress);

    S:=jt.linker.ParseWord(Linker, Value);

    if not StrToAddress(S, FromAddress) then
     jt.linker.Error(Linker, 'failed to parse address "' + S + '"');
   end else
  if Keyword = 'TOADDRESS' then
   begin
    ClearAddress(ToAddress);

    S:=jt.linker.ParseWord(Linker, Value);

    if not StrToAddress(S, ToAddress) then
     jt.linker.Error(Linker, 'failed to parse address "' + S + '"');
   end
  else
   inherited HandleConfigSwitch(Keyword, Value, Linker);
 end;

function TPostPiper.Create: Pointer;
 var
  msg: Pointer;
  S: String;
 begin
  msg:=inherited Create;

  if FromName = nil then
   begin
    jt.core.GetMainSysop(S);

    jt.msg.SetFromName(msg, S);
   end
  else
   jt.msg.SetFromName(msg, FromName^);

  if ToName = nil then
   jt.msg.SetToName(msg, 'All')
  else
   jt.msg.SetToName(msg, ToName^);

  if Subject <> nil then
   jt.msg.SetSubject(msg, Subject^);

  Create:=msg;
 end;

procedure TPostPiper.ThrowOut(const Amsg: Pointer);
 var
  gmsg: Pointer;
 function AddHeader(const S: PString): Boolean; far;
  begin
   if S = nil then
    jt.msg.AddAfterKludges(gmsg, '')
   else
    jt.msg.AddAfterKludges(gmsg, S^);

   AddHeader:=False;
  end;
 function AddFooter(const S: PString): Boolean; far;
  begin
   if S = nil then
    jt.msg.Add(gmsg, '')
   else
    jt.msg.Add(gmsg, S^);

   AddFooter:=False;
  end;
 procedure Perform(const Area: Pointer); far;
  var
   FromAddress2, ToAddress2: TAddress;
   msg, msgp: Pointer;
   S: String;
  begin
   msg:=jt.msg.Clone(gmsg, mcfCloneAll);

   msgp:=jt.msg.CreateParser(msg, jt.area.Netmail(Area));

   jt.msg.SetArea(msg, jt.area.GetName(Area)^);

   jt.st.Add(jt.msg.st(msg), 'Source', Pointer(tsLocalInbound), nil);
   jt.st.Add(jt.msg.st(msg), 'PipedMessage', Pointer(1), nil);

   FromAddress2:=FromAddress;
   ToAddress2:=ToAddress;

   if jt.area.Netmail(Area) then
    begin
     if IsCleanAddress(ToAddress2) then
      jt.core.GetMainAddress(ToAddress2);

     if IsCleanAddress(FromAddress2) then
      jt.GetNetmailAka(ToAddress2, FromAddress2);
    end
   else
    if IsCleanAddress(FromAddress2) then
     jt.area.GetAka(Area, FromAddress2);

   if jt.area.Netmail(Area) then
    jt.msg.p.SetFromAndToAddress(msgp, FromAddress2, ToAddress2, True)
   else
    jt.msg.p.SetFromAddress(msgp, FromAddress2, True);

   if jt.area.Netmail(Area) then
    jt.msg.SetAttributes(msg, AttributesNetmail)
   else
    jt.msg.SetAttributes(msg, Attributes);

   if not jt.msg.p.GetKludge(msgp, #1'PID:', S) then
    jt.msg.p.SetKludge(msgp, #1'PID:', #1'PID: ' + jt.core.GetPID);

   jt.msg.p.SetTextPos(msgp, jt.msg.p.GetTextSize(msgp));

   jt.msg.p.PutTearline(msgp);

   jt.msg.p.PutOrigin(msgp, FromAddress2);

   jt.msg.DestroyParser(msgp);

   jt.tossscan.TossMessage(msg);

   jt.LogWrite('P', 'Message posted to ' + jt.area.GetName(Area)^ + ' (' + Name^ + ')');
  end;
 begin
  if Areas^.Count > 0 then
   begin
    gmsg:=jt.msg.Clone(Amsg, mcfCloneAll);

    Header^.LastThat(@AddHeader);

    Footer^.FirstThat(@AddFooter);

    Areas^.ForEach(@Perform);

    jt.msg.Destroy(gmsg);
   end;

  inherited ThrowOut(Amsg);
 end;

destructor TPostPiper.Done;
 begin
  DisposeStr(FromName);
  DisposeStr(ToName);
  DisposeStr(Subject);

  Dispose(Areas, Done);

  inherited Done;
 end;

end.