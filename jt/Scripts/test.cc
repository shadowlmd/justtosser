// test.cc
//
// test script file
// for debugging purposes only :)

hook cwEarliest
 number msg, msgp, FromAddress, ToAddress;
 {
  msg:=msgCreate;

  msgAdd(msg, Chr(1) + 'MSGID: localhost.rr 12345678');
  msgAdd(msg, Chr(1) + 'FMPT 1');
  msgAdd(msg, Chr(1) + 'TOPT 2');
  msgAdd(msg, Chr(1) + 'INTL 1:111/111 2:222/222');

  msgp:=msgCreateParser(msg, True);

  FromAddress:=NewAddressEx(0, 0, 0, 0);
  ToAddress:=NewAddressEx(0, 0, 0, 0);

  msgpGetFromAndToAddress(msgp, FromAddress, ToAddress);

  LogWrite('~', 'from: ' + AddressToStrEx(FromAddress));
  LogWrite('~', 'to: ' + AddressToStrEx(ToAddress));

  DestroyAddress(ToAddress);
  DestroyAddress(FromAddress);

  msgDestroyParser(msgp);
  msgDestroy(msg);
 };
