hook taMessageTossBase
 string FromName, ToName, Subject, AreaName;
 number msg2;
 {
  FromName:=pstos(msgGetFromName(msg));
  ToName:=pstos(msgGetToName(msg));
  Subject:=pstos(msgGetSubject(msg));
  AreaName:=pstos(msgGetArea(msg));

  if matchre(Subject, 'faq|Kак и где приобрести T-Mail') and
     matchre(FromName, '(faq|moderator|Dennis Suhorukoff|Sergey Fadeyev|PostRobot|Zero Man|Vladimir Ilynkin|Post Man)') and
     (AreaName<>'FAQ') and (AreaName<>'TWIT') then
     {
       LogWrite('i', 'Faq in area '+AreaName);
       Area:=nil;
       bunsFMsgs:=bunsFMsgs + 1;

       Carbon(msg, 'FAQ');
       Area:=0;
   };
 };
