// αªΰ¨―β ®β« Ά«¨Ά ¥β ―ΰ Ά¨«  ¨§ νε ¨ ª¨¤ ¥β ¨ε Ά ®―ΰ¥¤¥«ρ­­γξ νεγ
hook taMessageTossBase
 string FromName, ToName, Subject, AreaName;
 number msg2, msgp;
 {
  FromName:=pstos(msgGetFromName(msg));
  ToName:=pstos(msgGetToName(msg));
  Subject:=pstos(msgGetSubject(msg));
  AreaName:=pstos(msgGetArea(msg));

if matchre(Subject,'(rules|―ΰ Ά¨« |Offtopic List|!! ‘„€ ‘€’ H…‹‡ !!)')and matchre(FromName,'(faq|moderator|Dennis Suhorukoff|Sergey Fadeyev|PostRobot|Sergey Glavatskih|rules|Vladimir Nikitin|Vitaliy Lovky)')and(AreaName<>'RULESES')
   and(AreaName<>'TWIT')then
     {
       LogWrite('i', 'Ruleses in area '+AreaName);
       Area:=nil;
       bunsRMsgs:=bunsRMsgs + 1;

       Carbon(msg, 'RULESES');
       Area:=0;
   };
 };
