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

