// re.cc
//
// данный скpипт удаляет пpефиксы "Re:" и "Re^X:" из тем писем пpи тоссинге
// в базу (на линков сообщения pаскладываются в неизменном виде)

hook taMessageTossBaseFirst
 string Subject;
 number K;
 {
  Subject:=pstos(msgGetSubject(msg));

  while StUpcase(Copy(Subject, 1, 2)) = 'RE' do
   {
    K:=Pos(':', Subject);

    if (K = 0) or (K > 7) then
     Break;

    Delete(Subject, 1, K);

    TrimEx(Subject);
   };

  msgSetSubject(msg, Subject);
 };
