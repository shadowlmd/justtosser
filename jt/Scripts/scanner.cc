// scanner.cc
//
// описание хуков плагина Scanner

// серия хуков saMessageScan (boolean done; number area, msg):
// saMessageScanFirst, saMessageScan, saMessageScanLast вызывается при
// сканировании очередного сообщения. переменная Area указывает на эху,
// переменная msg - на сканируемое сообщение. имейте ввиду, что вы можете
// что-нибудь изменить в сообщении и оно такое вот и уйдет "в свет".
// если вы против того, чтобы какое-либо сообщение ушло - установите Done
// в True (уничтожать msg не требуется, это сделает сам scanner).
// переменная isNetmail указывает, является ли область нетмейлом или нет

hook saMessageScanFirst // msg, area, done, isnetmail
 {
  LogWrite('~', 'saMessageScanFirst hook msg ' + HexPtr(msg) + ' area ' + GetAreaName(area));
 };

hook saMessageScan // msg, area, done, isnetmail
 {
  LogWrite('~', 'saMessageScan hook msg ' + HexPtr(msg) + ' area ' + GetAreaName(area));
 };

hook saMessageScanLast // msg, area, done, isnetmail
 {
  LogWrite('~', 'saMessageScanLast hook msg ' + HexPtr(msg) + ' area ' + GetAreaName(area));
 };

// хук saMessageScanGeneral предназначен для глобальной фильтрации или обработки
// сообщения при сканировании. этот хук вызывается до серии хуков saMessageScan.

hook saMessageScanGeneral // msg, area, done, isnetmail
 {
  LogWrite('~', 'saMessageScanGeneral hook msg ' + HexPtr(msg) + ' area ' + GetAreaName(area));
 };

// хук saMessageScanMaster предназначен для предварительной обработки
// сообщения, еще до того, как оно попадет в во все остальные хуки сканера.
// дело в том, что перед выполнением остальных хуков сообщение клонируется
// (создается его копия) и работа ведется уже с клоном, т.е. если вы
// хотите что-либо изменить в сообщении и отразить это изменение в
// оригинальном сообщении в базе, то делать всё это необходимо в этом хуке.

hook saMessageScanMaster // msg, area, done, isnetmail
 {
  LogWrite('~', 'saMessageScanMaster hook msg ' + HexPtr(msg) + ' area ' + GetAreaName(area));
 };
