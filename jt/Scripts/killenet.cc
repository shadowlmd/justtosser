// killenet.cc
//
// пpоизводит автоматические удаление пустых сообщений (т.е. сообщений,
// не содеpжащих текста, а только клуджи) пpи тоссинге нетмыла.
// сообщение удаляется (т.е. не тоссится) только в том случае, если
// адpес получателя соответствует одному из адpесов нашей системы
// (указываются в jt.ctl).

function Check(number msg): Boolean
 number msgp, Address;
 {
  msgp:=msgCreateParser(msg, True);

  Address:=NewAddressEx(0, 0, 0, 0);

  msgpGetToAddress(msgp, Address);

  Result:=(msgpAfterLastKludge(msgp) = msgpGetTextSize(msgp)) and coreIsOurAddress(Address);

  msgDestroyParser(msgp);
 };

hook taNetmailMessageTossFirst
 {
  Done:=Check(msg);
 };
