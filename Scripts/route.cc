hook cwLatest
 string rc;
 boolean k;
 number No, mb, msg, Area, Attr, RouteResult;
 {
  if not RoutePerform then Exit;

  Area:=areaSeek('NETOUT');

  if not areaLock(Area, mb, rc) then
   {
    LogWrite('?', 'Unable to open Netmail :' + rc);

    Exit;
   };

  No:=0;

  while No <= mbCount(mb) do
   {
    if mbLoad(mb, No, msg, rc, mfNone) then
     {
      Attr:=msgGetAttributes(msg);

      if (Attr nand maSent = 0) and (Attr nand maReceived = 0) then
       {
        Route(msg, RouteResult);

        //Logwrite('r', Long2Str(RouteResult));
        if RouteResult = 1 then Logwrite('r', 'Router warning: no rule (at this time)') else
        //if RouteResult = 2 then Logwrite
        if RouteResult = 3 then Logwrite('r', 'Router error: not defined oml for destination address') else
        if RouteResult = 3 then Logwrite('r', 'Router warning: cannot recycle message');

        // RouteResult = 0 - ok
        // RouteResult = 1 - no rule at this time
        // RouteResult = 2 - route to nul (see route rules)
        // RouteResult = 3 - not defined oml for destination address
        // RouteResult = 4 - can not recycle message
        // if RouteResult =

//        msgSetAttributes(msg, Attr nor maSent);

        k:=mbKill(mb, No, rc);
//        if not mbStore(mb, No, msg, rc, mfNone) then
//         Logwrite('R', 'Unable to store msg : ' + rc);
       };
     }
    else Break;
   };

  areaUnlock(Area, mb);
 };
