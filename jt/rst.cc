// ru.sex.text cleaner

boolean rstClean;

hook cwEarliest
 {
  rstClean:=False;
 };

hook taMessageTossBase
 {
// для того, чтобы rstclean запускался автоматически после какого-либо
// тоссинга в ru.sex.text, pаскомментиpуйте следующие стpочки:
//
//  if matchre(pstos(areaGetName(Area)), '^RU\.SEX\.TEXT$') then
//   rstClean:=True;
 };

Hook cwLatest
 number Area, mb, msg, Count, No, Timer, KilledCount, brOpen, brLen, K;
 boolean Killed, SubjectChanged;
 string rc, FromName, ToName, Subject, Subject2;
 {
  if (not rstCleanPerform) or (not rstClean) then
   Exit;

  Area:=areaSeek('RU.SEX.TEXT');

  if Area = nil then
   {
    LogWrite('?', 'No RU.SEX.TEXT area found.');

    Exit;
   };

  if not areaLock(Area, mb, rc) then
   {
    LogWrite('?', 'Failed to open RU.SEX.TEXT: ' + rc);

    Exit;
   };

  Count:=mbCount(mb);

  Timer:=0;

  KilledCount:=0;

  eachMsg(mb, msg, mfNone, No, Killed)
   {
    if Clock - Timer > 50 then
     {
      SetStatus('cleaning RU.SEX.TEXT ' + Percent(No, Count));

      if Cancelled then
       Break;

      Timer:=Clock;
     };

    FromName:=pstos(msgGetFromName(msg));
    ToName:=pstos(msgGetToName(msg));
    Subject:=pstos(msgGetSubject(msg));
    SubjectChanged:=False;

    repeat
     brOpen:=Pos('[', Subject);

     if brOpen > 0 then
      {
       brLen:=Pos(']', Copy(Subject, brOpen, 255));

       if brLen > 0 then
        {
         Delete(Subject, brOpen, brLen);

         SubjectChanged:=True;
        };
      };
    until brOpen = 0;

    repeat
     brOpen:=Pos('(', Subject);

     if brOpen > 0 then
      {
       brLen:=Pos(')', Copy(Subject, brOpen, 255));

       if brLen > 0 then
        {
         Delete(Subject, brOpen, brLen);

         SubjectChanged:=True;
        };
      };
    until brOpen = 0;

    Subject2:=Trim(Subject);

    if Subject2 <> Subject then
     {
      Subject:=Subject2;

      SubjectChanged:=True;
     };

    repeat
     K:=Pos('.TXT', StUpcase(Subject));

     if K > 0 then
      {
       Delete(Subject, K, 4);

       SubjectChanged:=True;
      };
    until K = 0;

    if SubjectChanged then
     msgSetSubject(msg, Subject);

    if matchre(FromName, '(moderator|txtserver|sexserver|salov|eros|sserver)') or
       (not matchre(ToName, '^all$')) or
       matchre(Subject, '(gay|гей|похождения.*бисексуала)|stulchik') or
      (msgSize(msg) < 4096) then
     if mbKill(mb, No, rc) then
      {
       LogWrite('i', 'RU.SEX.TEXT: killing ' + ntos(No) + ', "' +
                            pstos(msgGetFromName(msg)) + '"  "' +
                            pstos(msgGetToName(msg)) + '", "' +
                            pstos(msgGetSubject(msg)) + '", ' +
                            ntos(msgSize(msg)) + ' bytes (remain ' + ntos(mbCount(mb)) + ')');

       Killed:=True;

       KilledCount:=KilledCount + 1;

       Count:=Count - 1;
      }
     else
      LogWrite('?', 'RU.SEX.TEXT: unable to kill msg ' + ntos(No) + ': ' + rc)
    else
     if SubjectChanged then
      if not mbStore(mb, No, msg, rc, mfNone) then
       LogWrite('?', 'RU.SEX.TEXT: unable to store msg ' + ntos(No) + ': ' + rc);
   };

  areaUnlock(Area, mb);

  if KilledCount > 0 then
   LogWrite('i', 'RU.SEX.TEXT: killed ' + Long2Str(KilledCount) + ' message' + _s(KilledCount));
 };

End