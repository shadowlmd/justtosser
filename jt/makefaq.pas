uses
     Windows,

     Objects,

     Wizard,

     PlugSIDE;

const
 PageName = 'jtfaq.html';

function html(const S: String): String;
 begin
  Result:=S;

  ReplaceEx(Result, '<', '&lt;');
  ReplaceEx(Result, '>', '&gt;');

  OemToAnsiBuff(@Result[1], @Result[1], Length(Result));
 end;


procedure PutStrings(var F: Text; S: PStrings);
 procedure DoIt(const D: PString); far;
  begin
   WriteLn(F, GetPString(D));
  end;
 begin
  S^.ForEach(@DoIt);
 end;

procedure PutHtml(var F: Text; S: PStrings);
 var
  K: Longint;
  Q: Boolean;
 procedure DoIt(const D: PString); far;
  begin
   if D = nil then
    WriteLn(F)
   else
    begin
     if Copy(D^, 1, 4) = '> Q:' then
      begin
       Write(F, '<a name=', K, '></a><b>');

       Inc(K);

       Q:=True;
      end
     else
      if Q and (Copy(D^, 1, 4) <> '>   ') then
       begin
        Q:=False;

        Write(F, '</b>');
       end;

     WriteLn(F, html(D^));
    end;
  end;
 begin
  K:=0;
  Q:=False;

  S^.ForEach(@DoIt);
 end;

var
 Header, Contents, Data: PStrings;
 Mode: (fmHeader, fmSkip, fmData);
 AfterQuestion: Boolean;
 F, H: Text;
 K: Longint;
 S: String;
begin
 Header:=New(PStrings, Init($10, $10));
 Contents:=New(PStrings, Init($10, $10));
 Data:=New(PStrings, Init($10, $10));

 Assign(F, 'jt.faq');
 Reset(F);

 if IOResult <> 0 then
  begin
   WriteLn('unable to open jt.faq');

   Halt(255);
  end;

 Assign(H, 'jtfaq.html');
 Rewrite(H);

 if IOResult <> 0 then
  begin
   WriteLn('unable to create jtfaq.html');

   Halt(255);
  end;

 Mode:=fmHeader;

 AfterQuestion:=False;

 K:=0;

 while not Eof(F) do
  begin
   ReadLn(F, S);

   if S = 'Список тех, кто отвечал:' then
    Mode:=fmData;

   if Mode = fmHeader then
    begin
     Header^.Insert(NewStr(S));

     if Trim(S) <> '' then
      WriteLn(H, '<h2>', html(S), '</h2>');
    end;

   if Mode = fmData then
    begin
     Data^.Insert(NewStr(S));

     if AfterQuestion then
      if Copy(S, 1, 4) = '>   ' then
       begin
        Contents^.Insert(NewStr(S));

        WriteLn(H, html(Copy(S, 5, 255)));
       end
      else
       begin
        AfterQuestion:=False;

        WriteLn(H, '</a><br>');
       end;

     if Copy(S, 1, 4) = '> Q:' then
      begin
       Contents^.Insert(NewStr(S));

       AfterQuestion:=True;

       WriteLn(H, '<a href=', PageName, '#', K, '>', html(S));

       Inc(K);
      end;
    end;

   if S = 'Список вопpосов:' then
    Mode:=fmSkip;
  end;

 Close(F);

 Assign(F, 'jt.faq');
 Rewrite(F);

 if IOResult <> 0 then
  begin
   WriteLn('failed to create jt.faq');

   Halt(255);
  end;

 PutStrings(F, Header);
 PutStrings(F, Contents);

 WriteLn(F);

 WriteLn(H, '<pre>');

 PutHtml(H, Data);

 PutStrings(F, Data);

 Close(F);

 WriteLn(H, '</pre>');

 Close(H);

 Dispose(Data, Done);
 Dispose(Contents, Done);
 Dispose(Header, Done);
end.
