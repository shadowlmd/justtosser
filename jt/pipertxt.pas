unit PiperTxt;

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
 PTextPiper = ^TTextPiper;
 TTextPiper = object(TPiper)
  Mode: (tpAppend, tpRewrite, tpRewriteFirst);
  FName: PString;

  constructor Init(const AName: String);
  procedure Valid(const Linker: Pointer); virtual;
  procedure HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); virtual;
  procedure ThrowOut(const Amsg: Pointer); virtual;
  destructor Done; virtual;
 end;

implementation

{ TTextPiper }

constructor TTextPiper.Init(const AName: String);
 begin
  inherited Init(AName);

  Mode:=tpAppend;
 end;

procedure TTextPiper.Valid(const Linker: Pointer);
 begin
  if FName = nil then jt.linker.Error(Linker, 'I think FNAME must be defined');
 end;

procedure TTextPiper.HandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer);
 var
  S: String;
 begin
  if Keyword = 'MODE' then
   begin
    S:=jt.linker.ParseWord(Linker, Value);

    StUpcaseEx(S);

    if S = 'APPEND' then Mode:=tpAppend else
    if S = 'REWRITE' then Mode:=tpRewrite else
    if S = 'REWRITEFIRST' then Mode:=tpRewriteFirst else
     jt.linker.Error(Linker, 'unknown mode "' + S + '" specified');
   end else
  if Keyword = 'FNAME' then
   begin
    if FName <> nil then
     jt.linker.Error(Linker, 'redefinition of FNAME for this piper');

    FName:=NewStr(jt.linker.ParseStringToken(Linker, Value));
   end
  else
   inherited HandleConfigSwitch(Keyword, Value, Linker);
 end;

procedure TTextPiper.ThrowOut(const Amsg: Pointer);
 const
  Width = 80;
 var
  Line, LineA: PChar;
  msgp: Pointer;
  msg: Pointer absolute Amsg;
  F: Text;
  S: String;
 procedure WriteLine(const S: PString); far;
  begin
   if S = nil then
    WriteLn(F)
   else
    WriteLn(F, S^);
  end;
 begin
  if IOResult <> 0 then;

  Assign(F, FName^);

  if Mode = tpAppend then
   begin
    Append(F);

    if IOResult <> 0 then
     Rewrite(F);
   end
  else
   begin
    Rewrite(F);

    if Mode = tpRewriteFirst then
     Mode:=tpAppend;
   end;

  if IOResult <> 0 then
   jt.Report('Failed to create "' + FName^ + '" when going through piper "' + Name^ + '"', True)
  else
   begin
    msgp:=jt.msg.CreateParser(Amsg, True);

    Header^.ForEach(@WriteLine);

    jt.msg.p.SetTextPos(msgp, 0);

    GetMem(Line, MaxLineSize);

    while not jt.msg.p.EndOfMessage(msgp) do
     begin
      jt.msg.p.GetStringPChar(msgp, Line, MaxLineSize);

      LineA:=Line;

      while WrapLine(LineA, S, Width) do
       WriteLn(F, S);

      WriteLn(F, S);
     end;

    FreeMem(Line, MaxLineSize);

    Footer^.ForEach(@WriteLine);

    jt.msg.DestroyParser(msgp);

    Close(F);

    jt.LogWrite('P', 'Message written to ' + FName^ + ' (' + Name^ + ')');
   end;

  inherited ThrowOut(Amsg);
 end;

destructor TTextPiper.Done;
 begin
  DisposeStr(FName);

  inherited Done;
 end;

end.