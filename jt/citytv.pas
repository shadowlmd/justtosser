unit CityTV;

interface
uses
     PlugAPI,
     PlugSIDE,

     Wizard,

     Objects,

     jtMHLcmn,

     CityCmn;

procedure ScanTV;

implementation

type
 PSection = ^TSection;
 TSection = object(TStrings)
  Section: Longint;

  constructor Init(const ASection: Longint);
 end;

 PSections = ^TSections;
 TSections = object(TCollection)
  TotalSections, MessageNo: Longint;
  DateTime: TDateTime;
  Subject: String;

  constructor Init(const ATotalSections, AMessageNo: Longint; const ASubject: String; const ADateTime: TDateTime);
 end;

var
 ProgramsProduced: Longint;

{ TSection }

constructor TSection.Init(const ASection: Longint);
 begin
  inherited Init($100, $100);

  Section:=ASection;
 end;

{ TSections }

constructor TSections.Init(const ATotalSections, AMessageNo: Longint; const ASubject: String; const ADateTime: TDateTime);
 begin
  inherited Init($10, $10);

  TotalSections:=ATotalSections;
  MessageNo:=AMessageNo;
  Subject:=ASubject;
  DateTime:=ADateTime;
 end;

{ IsOur }

function IsOur(const msg: Pointer): Boolean;
 begin
  IsOur:=(GetPString(jt.msg.GetFromName(msg)) = 'CityCat') or
         (GetPString(jt.msg.GetFromName(msg)) = 'lists@corbina.net');
 end;

{ GetSectionInfo }

function GetSectionInfo(const msg: Pointer; var ThisNo, TotalNo: Longint; var Subject: String): Boolean;
 var
  DT: TDateTime;
  K, D: Byte;
  L: Longint;
 begin
  GetPStringEx(jt.msg.GetSubject(msg), Subject);

  K:=Pos(']', Subject);
  D:=Pos('/', Subject);

  if (Subject = '') or
     (Subject[1] <> '[') or
     (K = 0) or
     (D = 0) or
     (D > K) or
     (not Str2Longint(Copy(Subject, 2, D - 2), ThisNo)) or
     (not Str2Longint(Copy(Subject, D + 1, K - D - 1), TotalNo)) then
   begin
    ThisNo:=1;
    TotalNo:=1;
   end;

  jt.msg.GetWritten(msg, DT);

  DateTimeToUnixDateTime(DT, L);

  Subject:=HexL(L);

  GetSectionInfo:=True;
 end;

{ MakeSections }

procedure MakeSections(const Sections: PSections);
 var
  K: Longint;
  Section: PSection;
  Target: Text;
  Phase: (phGatheringTitle, phData);
  Mode: (moNormal, moSkip, moOpened);
  FName, Previous, Title: String;
 const
  Divider: String[5] = '=====';
 procedure Error(const S: String);
  begin
   jt.LogWrite('?', 'Producing ' + CityCatTVArea + ': ' + S);
  end;
 procedure Open(S: String);
  var
   Weekday, MonthA, Title: String;
   Month, Day, K: Longint;
   Channel: PChannel;
   Ok: Boolean;
  const
   Weekdays: array[0..6] of String[20] =
    ('ÇéëäêÖëÖHúÖ',
     'èéHÖÑÖãúHàä',
     'ÇíéêHàä',
     'ëêÖÑÄ',
     'óÖíÇÖêÉ',
     'èüíHàñÄ',
     'ëìÅÅéíÄ');
   Months: array[1..12] of String[20] =
    ('üHÇÄêü',
     'îÖÇêÄãü',
     'åÄêíÄ',
     'ÄèêÖãü',
     'åÄü',
     'àûHü',
     'àûãü',
     'ÄÇÉìëíÄ',
     'ëÖHíüÅêü',
     'éäíüÅêü',
     'HéüÅêü',
     'ÑÖäÄÅêü');
  function Lookup(const Channel: PChannel): Boolean; far;
   begin
    Lookup:=Channel^.Name^ = Title;
   end;
  begin
   ReplaceChar(S, #255, #32);

   Weekday:=ExtractWord(1, S, [' ']);
   MonthA:=ExtractWord(3, S, [' ']);
   Title:=GetAllAfterSpace(S, 3);

   TrimEx(Title);

   Str2Longint(ExtractWord(2, S, [' ']), Day);

   StUpcaseEx(Weekday);
   StUpcaseEx(MonthA);

   while Weekday[Byte(Weekday[0])] = '.' do Dec(Weekday[0]);
   while MonthA[Byte(MonthA[0])] = '.' do Dec(MonthA[0]);

   ReplaceChar(Weekday, #141, 'H');
   ReplaceChar(MonthA, #141, 'H');
   ReplaceChar(Weekday, 'P', 'ê');
   ReplaceChar(MonthA, 'P', 'ê');

   Ok:=False;

   for K:=Low(Weekdays) to High(Weekdays) do
    if Weekday = Weekdays[K] then
     begin
      Ok:=True;

      Break;
     end;

   Month:=0;

   for K:=Low(Months) to High(Months) do
    if MonthA = Months[K] then
     begin
      Month:=K;

      Break;
     end;

   Ok:=Ok and (Month <> 0);

   if not Ok then
    begin
     Mode:=moSkip;

     Error(Long2Str(Sections^.MessageNo) + ': unrecognized header "' + S + '"');
    end
   else
    begin
     Channel:=Channels^.FirstThat(@Lookup);

     if Channel = nil then
      begin
       Error(Long2Str(Sections^.MessageNo) + ': unknown channel "' + Title + '"');

       Mode:=moSkip;
      end
     else
      begin
       FName:=AddBackSlash(CityCatTVTarget) + lz(Month) + '\' + lz(Day) + '.' + Channel^.ID^;

       if Channel^.Enabled and not ExistFile(FName) then
        begin
         if IOResult <> 0 then;

         jt.CreateDirectory(JustPathName(FName));

         Assign(Target, FName);

         Rewrite(Target);

         if IOResult <> 0 then
          begin
           Error(Long2Str(Sections^.MessageNo) + ': unable to create "' + FName + '"');

           Mode:=moSkip;
          end
         else
          begin
           Mode:=moOpened;

           S:=Capitalize(FixHP(Weekday)) + '. ' + Long2Str(Day) + ' ' + Capitalize(FixHP(MonthA)) + '. ' +
             GetPString(Channel^.ShortName) + '.';

           WriteLn(Target, S);
           WriteLn(Target, PadCh('', '-', Length(S)));
          end;
        end
       else
        Mode:=moSkip;
      end;
    end;

   Phase:=phData;
  end;
 procedure Close;
  begin
   if Mode = moOpened then
    begin
     System.Close(Target);

     Inc(ProgramsProduced);

     if IOResult <> 0 then;
    end;

   Phase:=phGatheringTitle;

   Title:='';

   Mode:=moNormal;
  end;
 function SeekSection(const Section: PSection): Boolean;
  begin
   SeekSection:=Section^.Section = K;
  end;
 procedure Add(const S: PString); far;
  begin
   if S = nil then
    Exit;

   if S^ = Divider then Close else
   if Phase = phGatheringTitle then
    if Copy(S^, 1, 4) = '----' then
     begin
      TrimEx(Title);

      Open(Title);
     end
    else
     if ExtractWord(1, Title, [' ']) <> ExtractWord(1, S^, [' ']) then
      Title:=Concat(Title, ' ', S^)
     else
    else
   if (Phase = phData) and (Mode = moOpened) then
    if Copy(S^, 1, 4) <> '----' then
     if (S^[1] in ['0'..'9']) and ((Copy(S^, 3, 1) = '.') or (Copy(S^, 3, 1) = ':')) then
      if Previous <> S^ then
       begin
        Write(Target, #13#10, Trim(Replace(S^, '  ', ' ')));

        Previous:=S^;
       end
      else
     else
      Write(Target, ' ', Trim(Replace(S^, '  ', ' ')));
  end;
 begin
  Phase:=phGatheringTitle;

  Previous:='';

  for K:=1 to Sections^.TotalSections do
   begin
    Section:=Sections^.FirstThat(@SeekSection);

    if Section = nil then
     begin
      Error('section ' + Long2Str(K) + '/' + Long2Str(Sections^.TotalSections) + ' is absent, msg#' +
       Long2Str(Sections^.MessageNo));

      if not ProduceAnyway then
       Exit;
     end;
   end;

  for K:=1 to Sections^.TotalSections do
   begin
    Section:=Sections^.FirstThat(@SeekSection);

    if Section <> nil then
     Section^.ForEach(@Add);
   end;

  Add(@Divider);
 end;

{ ScanTV }

procedure ScanTV;
 var
  No, ThisSectionNo, TotalSectionNo: Longint;
  Area, mb, msg, msgp: Pointer;
  Sections: PSections;
  Section: PSection;
  Root: PCollection;
  rc, S, Subject: String;
  Skip: Boolean;
  DT: TDateTime;
 function FindSections(const Sections: PSections): Boolean; far;
  begin
   FindSections:=Sections^.Subject = Subject;
  end;
 function FindSection(const Section: PSection): Boolean; far;
  begin
   FindSection:=Section^.Section = ThisSectionNo;
  end;
 procedure Error(const rc: String);
  begin
   jt.LogWrite('?', 'Scanning ' + CityCatTVArea + ', msg#' + Long2Str(No) + ': ' + rc);
  end;
 procedure Produce(const Sections: PSections); far;
  begin
   MakeSections(Sections);
  end;
 begin
  Area:=jt.area.Seek(CityCatTVArea);

  if Area = nil then
   begin
    jt.LogWrite('?', 'Unable to locate ' + CityCatTVArea + ' area. Unplug CityCat plugin or subscribe for this area ;)');

    Exit;
   end;

  if not jt.area.Lock(Area, mb, rc) then
   begin
    jt.LogWrite('?', 'Unable to open ' + CityCatTVArea + ': ' + rc);

    Exit;
   end;

  jt.PushTitle;

  Root:=New(PCollection, Init($10, $10));

  No:=0;

  while (No < jt.mb.Count(mb)) and not jt.Cancelled do
   begin
    jt.SetStatus('CityCat TV scanning ' + CityCatTVArea + ' ' + jt.Percent(No, jt.mb.Count(mb)));

    jt.SetTitle('CityCat/TV ' + jt.Percent(No, jt.mb.Count(mb)));

    if jt.mb.Load(mb, No, msg, rc, mfNone) then
     begin
      if IsOur(msg) and GetSectionInfo(msg, ThisSectionNo, TotalSectionNo, Subject) then
       begin
        jt.msg.GetWritten(msg, DT);

        Sections:=Root^.FirstThat(@FindSections);

        if Sections = nil then
         begin
          Sections:=New(PSections, Init(TotalSectionNo, jt.mb.NoToGlobal(mb, No), Subject, DT));

          Root^.Insert(Sections);
         end;

        if (ThisSectionNo > TotalSectionNo) or (TotalSectionNo <> Sections^.TotalSections) then
         Error('fault #1')
        else
         begin
          Section:=Sections^.FirstThat(@FindSection);

          if Section <> nil then
           Error('duplicate section ' + Long2Str(ThisSectionNo))
          else
           begin
            Section:=New(PSection, Init(ThisSectionNo));

            Sections^.Insert(Section);

            msgp:=jt.msg.CreateParser(msg, False);

            jt.msg.p.SetTextPos(msgp, 0);

            Skip:=False;

            while not jt.msg.p.EndOfMessage(msgp) do
             begin
              jt.msg.p.GetString(msgp, S);

              TrimEx(S);

              if (S = '') or
                 (S[1] in [#1, '[']) or
                 (Copy(S, 1, 7) = 'SEEN-BY') or
                 (Copy(S, 1, 6) = 'ë´„¶°†') or
                 (Copy(S, 1, 3) = '-*-') or
                 (Copy(S, 1, 4) = '--- ') or
                 (Copy(S, 1, 8) = '* Origin') or
                 (Copy(S, 1, 7) = 'http://') or
                 (Copy(S, 1, 4) = 'ask@') or
                 (Copy(S, 1, 5) = 'From:') or
                 (Copy(S, 1, 8) = 'Subject:') or
                 (Copy(S, 1, 12) = 'This is MIME') or
                 (Copy(S, 1, 15) = '--=felis-attach') or
                 (Copy(S, 1, 8) = 'Content-') or
                 (Copy(S, 1, 9) = 'Reply-To:') then
                  Continue;

              if (Copy(S, 1, 10) = '----------') and Skip then
               begin
                Skip:=False;

                Continue;
               end;

              if Copy(S, 1, 10) = '-- ê•™´†¨†' then
               begin
                Skip:=True;

                Continue;
               end;

              if Skip then
               Continue;

              Section^.Insert(NewStr(S));
             end;

            jt.msg.DestroyParser(msgp);
           end;
         end;
       end;

      jt.msg.Destroy(msg);
     end
    else
     jt.LogWrite('?', 'Unable to open msg#' + Long2Str(No) + ' of ' + CityCatTVArea + ': ' + rc);

    No:=No + 1;
   end;

  if not jt.Cancelled then
   begin
    jt.SetStatus('CityCat TV producing');
    jt.SetTitle('CityCat/TV producing');

    ProgramsProduced:=0;

    Root^.ForEach(@Produce);

    if ProgramsProduced > 0 then
     jt.LogWrite('C', 'CityCat: ' + Long2Str(ProgramsProduced) + ' TV program' + _s(ProgramsProduced) + ' produced');
   end;

  Dispose(Root, Done);

  jt.area.Unlock(Area, mb);

  jt.ClearStatus;
  jt.PopTitle;

  CityCatTVRun:=False;
 end;

end.
