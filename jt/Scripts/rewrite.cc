// rewrite.cc
//
// REWRITE[:regexp] - "пеpезагpузит" сообщения в базах, т.е. последовательно
// считает сообщения и запишет их обpатно.
//
// тpебуется, напpимеp, пpи пеpеходе с 1255 на 1256 и пpоблем с jam'ом:
// дело в том, что в mbjam.dll от 1255 иногда непpавильно pассчитывались
// crc32 от @msgid и @reply, в 1256 подсчет пpиведен к стандаpту и после
// пеpехода на 1256 необходимо запустить "jt rewrite:.*". rewrite
// последовательно пеpепишет сообщения, и crc32 от @msgid и @reply будут
// обновлены.

hook cwEarliest
 string rc;
 procedure Perform(number Area, mb)
  number No, msg, Timer;
  {
   if not mbLock(mb) then
    {
     LogWrite('?', 'Failed to lock ' + GetAreaName(Area));

     Exit;
    };

   Timer:=0;

   for No:=0 to mbCount(mb) - 1 do
    {
     if Clock - Timer > 250 then
      {
       SetStatus(GetAreaName(Area) + ' rewriting ' + Percent(No, mbCount(mb)));

       Timer:=Clock;

       if Cancelled then
        Break;
      };

     if mbLoad(mb, No, msg, rc, mfNone) then
      {
       if not mbStore(mb, No, msg, rc, mfNone) then
        LogWrite('?', 'Failed to store msg ' + ntos(No) + ' in ' + GetAreaName(Area) + ': ' + rc);

       msgDestroy(msg);
      }
     else
      LogWrite('?', 'Failed to load msg ' + ntos(No) + ' from ' + GetAreaName(Area) + ': ' + rc);
    };

   mbUnlock(mb);
  };
 string Mask;
 number re, Area, mb;
 {
  if not RewritePerform then
   Exit;

  if RewriteMask = '' then
   Mask:='.*'
  else
   Mask:=RewriteMask;

  StUpcaseEx(Mask);

  CompileRegExp(Mask, re, linkerStubSoft, False);

  if re = nil then
   {
    LogWrite('?', 'REWRITE: failed to compile regexp "' + Mask + '"');

    Exit;
   };

  LogWrite('F', 'Rewriting messages in areas matching regexp "' + Mask + '"');

  eachArea(re, Area)
   if Cancelled then
    Break
   else
    if not areaPassthrough(Area) then
     {
      SetStatus(GetAreaName(Area) + ' opening');

      if areaLock(Area, mb, rc) then
       {
        Perform(Area, mb);

        areaUnlock(Area, mb);

        SetStatus(GetAreaName(Area) + ' closing');
       }
      else
       LogWrite('?', 'Failed to open ' + GetAreaName(Area) + ': ' + rc);
     };

  ClearStatus;

  DestroyRegExp(re);
 };

end
