//трекер нетмейла
//роутит письма, адресованные не нам
//письма к нашим роботам кладет в отдельную базу и запускает роботов
//письма от чужих роботов перемещает в отдельную базу
//обрабатывает RRq ARq

hook taNetmailMessageToss
 string FromName, ToName, Subject, AreaName;
 number msg2, rc, msgp, FromAddr, ToAddr, RouteResult, Attr, main_addr;
 {
  FromName:=pstos(msgGetFromName(msg));
  ToName:=pstos(msgGetToName(msg));
  Subject:=pstos(msgGetSubject(msg));
  AreaName:=pstos(msgGetArea(msg));

  msgp:=msgCreateParser(msg, true);

  FromAddr:=NewAddressEx(0, 0, 0, 0);
  ToAddr:=NewAddressEx(0, 0, 0, 0);

  msgpGetFromAddress(msgp, FromAddr);
  msgpGetToAddress(msgp, ToAddr);

  msgDestroyParser(msgp);

  Attr:=msgGetAttributes(msg);

  if not coreIsOurAddress(ToAddr) then
  {
    // - если мессага не нам то (netmail)
    //   убиpаем: imm, crash, dir, hold, hub, zon, request, update, sent, received,
    //   orphan, local, res1, lok, xma, fpu, it1, it2, it3, k/s, kfs, tfs
    //   ставим:  killsent, transit

    msgSetAttributes(msg, (((((((Attr nand (nnot maCrash)) nand (nnot maHold)) nand (nnot maSent)) nand (nnot maReceived)) nand (nnot maOrphan)) nand (nnot maLocal)) nor maKill) nor maTransit);

    Route(msg, RouteResult);
    if RouteResult=0 then
    {
      Done:=true;
      // ответ на запрос квитанции о прохождении.
      if (Attr nand maARq) <>0 then
      {
        logwrite('t', 'Отсылаем квитанцию о прохождении');
        msg2:=msgCreate;
        msgSetFromName(msg2, 'JustTosser');
        msgSetToName(msg2, 'Sysop');
        msgSetSubject(msg2, 'Ваше письмо полученно');
        msgSetAttributes(msg2, maRRc nor maLocal);
        msgp:=msgCreateParser(msg2, true);

        main_addr:=NewAddressEx(0, 0, 0, 0);
        coreGetMainAddress(main_addr);

        msgpSetFromAndToAddress(msgp, main_addr, FromAddr, true);
        msgpPutString(msgp, 'Ваше письмо было успешно полученно и переданно дальше');
        Route(msg2, RouteResult);
        DestroyAddress(main_addr);
      };
    };
  }
  else
  {
    // - если мессага нам то (netmail)
    //   убиpаем: transit, killsent, orphan, local, sent, res1, k/s, lok, kfs, tfs, it1,
    //   it2, it3, fpu.
    //   ставим:  received
    msgSetAttributes(msg, (((((Attr nand (nnot maTransit)) nand (nnot maKill)) nand (nnot maOrphan)) nand (nnot maLocal)) nand (nnot maSent)) nor maReceived);

    // ответ на запрос квитанции о приеме.
    if (Attr nand maRRq) <>0 then
    {
      logwrite('t', 'Отсылаем квитанцию о получении');
      msg2:=msgCreate;
      msgSetFromName(msg2, 'JustTosser');
      msgSetToName(msg2, 'Sysop');
      msgSetSubject(msg2, 'Ваше письмо полученно');
      msgSetAttributes(msg2, maRRc nor maLocal);
      msgp:=msgCreateParser(msg2, true);
      msgpSetFromAndToAddress(msgp, ToAddr, FromAddr, true);
      msgpPutString(msgp, 'Ваше письмо было успешно полученно');
      Route(msg2, RouteResult);
    };

    // письма к *fix переносим в эху TO.MY.ROBOTS и запускаем роботов
    if matchre(ToName, '(area|all)fix') and not coreIsOurAddress(FromAddr) then
    {
        LogWrite('i', 'Move: "' + FromName + '" -> "' + ToName + '" to  TO.MY.ROBOTS');
        Done:=CopyToNetmail(msg,'TO.MY.ROBOTS',true);

        if matchre(ToName, 'allfix') then
        {
            Execute('start /min c:\fido\allfix.bat' , rc, False);
        };
        if matchre(ToName, 'areafix') then
        {
            Execute('start /min c:\fido\areafix.bat' , rc, False);
        };
    };

    if (matchre(FromName, '(area|all)fix|bcl|t-mail|freq|TNB Robot System|jt'))  and not coreIsOurAddress(FromAddr) then
    {
        LogWrite('i', 'Move: "' + FromName + '" -> "' + ToName + '", "' + Subject + '" to ROBOTS');

        msg2:=msgClone(msg, mcfCloneAll);
        msgSetArea(msg2, 'ROBOTS');
        tossscanTossMessage(msg2);
        Done:=true;
    };
  };
  DestroyAddress(FromAddr);
  DestroyAddress(ToAddr);
 };
