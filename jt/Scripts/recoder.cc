//
// Использование: Recode(number msg, string TableName, number Flags);
// где:
// msg - указатель на письмо
// TableName - путь к таблице перекодировки
// Flags - флаги (или их комбинация):
//  recodeForce - перекодировать письмо, несмотря на то что уже было
//                перекодировано
//  recodeHeader - перекодировать хедер (From, To, Subject)

hook taMessageTossGeneral
 {
  if stGet(msgst(msg), 'Source') = tsLocalInbound then
   Recode(msg, 'fixchar.tbl', recodeHeader);
 };
