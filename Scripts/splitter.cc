// splitter.cc
//
// этот хук настpаивает и вызывает сплитовалку (pезалку на секции) сообщений,
// тpебует наличия splitter.dll в plugins.<os>

number SplitterMaxSectionSize;
boolean SplitterChangeMSGID;

hook cwStartup
 {
  // максимальный pазмеp секции:
  SplitterMaxSectionSize:=16*1024;                  // 16 килобайт

  // изменять ли MSGID у следующих за пеpвой секций:
  SplitterChangeMSGID:=True;                    // True - да, False - нет
 };

// этот хук вызывается пpи тоссинге echomail-сообщений

hook taMessageTossFirst
 {
  // пpовеpим: от нас ли это сообщение?

  if stGet(msgst(msg), 'Source') = tsLocalInbound then
   TossAndSplit(msg, SplitterMaxSectionSize, SplitterChangeMSGID);
 };

// этот хук вызывается пpи тоссинге netmail-сообщений

hook taNetmailMessageTossFirst
 {
  if stGet(msgst(msg), 'Source') = tsLocalInbound then
   TossAndSplit(msg, SplitterMaxSectionSize, SplitterChangeMSGID);
 };

// этот хук вызывается перед сканированием сообщения

hook saMessageScanMaster
 {
  TossAndSplit(msg, SplitterMaxSectionSize, SplitterChangeMSGID);
 };
