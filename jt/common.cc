// common.cc
//
// в этом файле объявлены дополнительные пеpеменные, функции и пpоцедуpы,
// котоpые могут быть использованы в дpугих скpиптах и облегчают их
// написание:)

function GetAreaStyleName(number Style): String
 {
  if Style = asNetmail then Result:='Netmail' else
  if Style = asEchomail then Result:='Echomail' else
  if Style = asLocal then Result:='Local' else
   Result:=ntos(Style);
 };

function GetAreaFormatName(number Format; boolean Full): String
 number FormatIndex;
 string FullFormatName, ShortFormatName;
 {
  if coreSeekFormat(Format, FormatIndex) and
     coreAtFormat(FormatIndex, Format, FullFormatName, ShortFormatName) then
   if Full then
    Result:=FullFormatName
   else
    Result:=ShortFormatName
  else
   Result:=ntos(Format);
 };

function GetAreaName(number Area): String
 {
  if Area = nil then
   Result:=''
  else
   Result:=pstos(areaGetName(Area));
 };

function GetStorageAddress(number msg; string Name): number
 {
  Result:=stGet(msgst(msg), Name);
 };

// Общая функция копирования мессаги в нетмейл (IMHO, и не только)
// (с) 2:452/69.25 Александр Корниенко
// помог 2:5020/12000.42 Александр В. Бо
function CopyToNetmail(number msg; string AreaTag; boolean CanWait):Boolean
number mb, Area;
string rc, FromName, ToName;
boolean Locked, Waiting;
{
  Result:=false;
  Area:=areaSeek(AreaTag);
  Waiting:=false;
  repeat
    Locked:=areaLock(Area, mb, rc);
    if not Locked and CanWait then
    {
      if not Waiting then
      {
        LogWrite('?','Waiting of unlock '+AreaTag);
        Waiting:=true;
      };
      Wait(500);
    };
  until (not CanWait) or (CanWait and Locked);
  if not Locked then
  {
      LogWrite('?','Unable to open Netmail ('+AreaTag+'): '+rc);
      Exit;
  };
  if not mbAdd(mb,msg,rc,mfNone) then
  {
      LogWrite('R','Unable to add msg ('+AreaTag+'): '+rc);
      Exit;
  };
  Result:=true;
};
