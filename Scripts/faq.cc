// скрипт отлавливает FAQи и карбонит их в определённую эху

hook taMessageTossBase
 string FromName, ToName, Subject, AreaName;
 number msg;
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
