library Sorter;

uses
     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     Objects,
     Strings,

     PrioAPI,
     mbAPI,
     jtMHLcmn,
     Windows,
     Wizard;

const
 SorterName                            = 'Sorter';
 SorterVersion                         = 1;
 SorterPlugin          : Pointer       = nil;
 SortDisable            : Pointer       = nil;
 SortFirst            : Pointer       = nil;
 SortLast            : Pointer       = nil;
 SortPerform            : Longint       = $00100000;
 SortFirstTime:Boolean=True;
 SortAreas              : PAreaList = nil;
 Timeout = 100;
 MaxMsg:Longint = 0;
 CitysFile:     String  ='cities.def';

type

 Plist=^List;
 List=record
        Prev, Next:PList;
        Index, Time, OldIndex:Longint;
      end;


 TSorterStatus = (ssReading, ssSorting, ssWriting);

 PSorter = ^TSorter;
 TSorter = object(TObject)
  Roller: TRoller;
  Area: Pointer;
  AreaName: String;
  mb: Pointer;
  LastRead, Count, TotalNo, Current, Total, Errors: Longint;
//  mbi: PMessageBaseInterface;
  Mlist:PList; //начало списка в памяти

  constructor Init(const AArea: Pointer; const ACurrent, ATotal: Longint);
  procedure Sort;
  procedure delelem(Elist:Plist);
  procedure SortList;
  procedure Status(const SorterStatus: TSorterStatus; pc:string);
  destructor Done; virtual;
 end;

var
 UTC: Longint;

procedure GetUTC(var TZUTC: Longint);
 var
  UTCTime, LocalTime: TSystemTime;
 begin
  GetLocalTime(LocalTime);

  GetSystemTime(UTCTime);

  TZUTC:=(LocalTime.wHour * 100) - (UTCTime.WHour * 100) + LocalTime.wMinute - UTCTime.wMinute;
 end;

function ParseTZ(S: String;var TZ: Longint): Boolean;
 var
  A: Longint;
  Prefix: Char;
begin
  ParseTZ:=False;

  PreFix:='+';

  if not (S[1] in ['0'..'9']) then
   begin
    PreFix:=S[1];
    Delete(S, 1, 1);
   end;

  if not (PreFix in ['+', '-']) then Exit;
  if not Str2Longint(Copy(S, Length(S) - 1, 2), A) then Exit;
  TZ:=A;
  if not Str2Longint(Copy(S, 1, 2), A) then Exit;
  TZ:=TZ + A * 100;
  if PreFix = '-' then TZ:=-TZ;

  Result:=True;
end;

function GetRealTime (msg:pointer; netmail:boolean):longint;
 var
  DT: TDateTime;
  msgp: Pointer;
  TZKludge: String;
  TZ: Longint;
  SecsO: Longint;
  WithTZ: Boolean;
 begin
    jt.msg.GetWritten(msg, DT);
    DateTimeToUnixDateTime(DT, SecsO);

    msgp:=jt.msg.CreateParser(msg, netmail);
    WithTZ:=jt.msg.p.GetKludge(msgp, #1'TZUTC: ', TZKludge);
    jt.msg.DestroyParser(msgp);

    if WithTZ then
    begin
        TZKludge:=Copy(TZKludge, 9, 255);
        if not ParseTZ(TZKludge, TZ) then
           TZ:=UTC;
    end
    else
    begin
       TZ:=UTC;
    end;

    Result:=SecsO+(UTC-TZ)*36;
 end;


{ TSorter }

constructor TSorter.Init(const AArea: Pointer; const ACurrent, ATotal: Longint);
var rc: String;
begin
   inherited Init;

   MList:=nil;

   Area:=AArea;//указатель на очередную арию

   Current:=ACurrent;
   Total:=ATotal;

   GetPStringEx(jt.area.GetName(Area), AreaName);

   if not jt.area.Lock(Area, mb, rc) then
   begin
      jt.LogWrite('?', 'Unable to open ' + AreaName + ': ' + rc);
      Fail;
   end;

   if not jt.mb.Lock(mb) then
   begin
      jt.LogWrite('?', 'Unable to lock ' + AreaName + ' for sorting');
      jt.area.Unlock(Area, mb);
      Fail;
   end;
end;

procedure TSorter.delelem(Elist:Plist);
begin
   if Elist<>nil then
      if Elist^.prev=nil then
      begin
         //удаление пеРвого элемента
         Mlist:=Elist^.next;
         if Mlist<>nil then
            Mlist^.prev:=nil;
         dispose(Elist);
      end
      else
         if Elist^.next=nil then
         begin
            //удаление последнего элемента
            Elist^.prev^.next:=nil;
            dispose(Elist);
         end
         else
         begin
            //удаление элемента из сеРедины
            Elist^.prev^.next:=Elist^.next;
            Elist^.next^.prev:=Elist^.prev;
            dispose(Elist);
         end;
end;

procedure TSorter.SortList;
var t:List;
    i, Timer:longint;
    TempList1, TempList2 :Plist;//вспомогательные пеРЕменные
begin
   TempList1:=Mlist;
   i:=0;
   while TempList1<>nil do
   begin
      if Clock - Timer > Timeout then
         begin
            if jt.Cancelled then
               Break;
            Status(ssSorting, jt.Percent(i, count));
            Timer:=Clock;
         end;
      TempList2:=TempList1;
      t:=TempList1^;
      while (TempList2^.prev<>nil) and (TempList2^.Prev^.Time>t.Time) do
      begin
         TempList2^.Index:=TempList2^.Prev.Index;
         TempList2^.Time:=TempList2^.Prev.Time;
         TempList2:=TempList2^.prev;
      end;
      TempList2^.Index:=t.Index;
      TempList2^.Time:=t.Time;
      TempList1:=TempList1^.Next;
      inc(i);
   end;
end;



procedure TSorter.Sort;//сортировка арии
var
  del, iRead, Timer, Sec, iWrite, begindex, i, GlobalTimer, First: Longint;
  Skip,Changed: Boolean;
  rc: String;
  msg, msgtemp: Pointer;
  tm :TDateTime;
  TempList1, TempList2 :Plist;//вспомогательные пеРЕменные
begin
   if jt.mb.extendedopened(mb, eooGetLastRead, LastRead) then//пробуем взять ластрид
   begin
      LastRead:=jt.mb.GlobalToNo(mb, LastRead);
      if Lastread < 0 then
         Lastread:=0;
   end
   else
   begin
      jt.LogWrite('?', 'Failed to get lastread ' + ' in ' + AreaName + ' sorting all messages');
      LastRead:=0;
   end;

   TotalNo:=jt.mb.Count(mb);
   count:=TotalNo-LastRead-1;

   if (count>MaxMsg) and (MaxMsg>0) then
   begin
      count:=MaxMsg;
      First:=TotalNo-MaxMsg+1;
   end
   else
      First:=LastRead+1;

   Timer:=Clock;
   GlobalTimer:=Clock;

   if count>1 then
   begin
    for i:=First to TotalNo-1 do
    begin
        if Clock - Timer > Timeout then
        begin
            if jt.Cancelled then
                Break;
            Status(ssReading, jt.Percent(i-LastRead, count));
            Timer:=Clock;
        end;
        if not jt.mb.load(mb, i, msg, rc, mfNoText) then
        begin
            jt.LogWrite('S', AreaName + ': error reading message, aborting ' + rc);
            Exit;
        end
        else
        begin//добавление элемента в список
            sec:=GetRealTime(msg, false);
            jt.msg.Destroy(msg);
            new(TempList1);
            TempList1^.index:=i;
            TempList1^.Oldindex:=i;
            TempList1^.Time:=sec;
            TempList1^.Next:=nil;

            if i=First then
            begin//создание певого элемента
                TempList1^.Prev:=nil;
                Mlist:=TempList1;
                TempList2:=TempList1;
            end
            else
            begin//добавление элемента в список
                TempList1^.Prev:=TempList2;
                TempList2^.Next:=TempList1;
                TempList2:=TempList1;
            end;
        end;
    end;
   end
   else
   begin
      jt.LogWrite('S', AreaName + ': nothing to sort');
      Exit;
   end;

   SortList;//СоРтиРовка списка в памяти

   TempList1:=MList;
   del:=0;

   while templist1<>nil do
   begin
      templist2:=templist1^.next;
      if templist1^.index=TempList1^.oldindex then
      begin
         delelem(templist1);
         inc(del);
      end;
      templist1:=templist2;
   end;

   i:=0;

    //Запись в базу
   while mlist<>nil do
   begin
      templist1:=Mlist;
      begindex:=templist1^.oldindex;
      jt.mb.load(mb, begindex, msgtemp, rc, mfNone);
      iWrite:=begindex;
      iRead:=tempList1^.index;
      delelem(templist1);
      templist2:=Mlist;
      while iRead<>begindex do
      begin
         if Clock - Timer > Timeout then
         begin
            if jt.Cancelled then
               Break;
            Status(ssWriting, jt.Percent(i, count-del));
            Timer:=Clock;
         end;
         jt.mb.load(mb, iRead, msg, rc, mfNone);
         jt.mb.store(mb, iWrite, msg, rc, mfNone);
         jt.msg.Destroy(msg);
         templist1:=Mlist;
         while (templist1^.oldindex<>iRead)and(templist1<>nil) do
            templist1:=templist1^.next;
         iRead:=templist1^.index;
         iWrite:=templist1^.oldindex;
         delelem(templist1);
         inc(i);
      end;
      jt.mb.store(mb, iWrite, msgtemp, rc, mfNone);
      jt.msg.Destroy(msgtemp);
   end;

   GlobalTimer:=Clock - GlobalTimer;
   if GlobalTimer=0 then
      GlobalTimer:=1;

   jt.LogWrite('S', AreaName + ': sorted ' + Long2Str(count) + ' msg, ' + Real2Str(Count / (GlobalTimer / 1000), 1, 0) + ' msgs/s');
end;//конец всей сортировки

procedure TSorter.Status(const SorterStatus: TSorterStatus; pc:string);
var Percent: String;

begin
   Percent:=jt.Percent(Current, Total);

   case SorterStatus of
      ssReading:
      begin
         jt.SetTitle(AreaName + ' ' + Percent + ' (reading)');
         jt.SetStatus(AreaName + ' ' + Percent + ' ' + Roller.GetRoller + ' reading messages ' + pc);
      end;
      ssSorting:
      begin
         jt.SetTitle(AreaName + ' ' + Percent + ' (sorting)');
         jt.SetStatus(AreaName + ' ' + Percent + ' ' + Roller.GetRoller + ' sorting messages ' + pc);
      end;
      ssWriting:
      begin
         jt.SetTitle(AreaName + ' ' + Percent + ' (writing)');
         jt.SetStatus(AreaName + ' ' + Percent + ' ' + Roller.GetRoller + ' writing messages ' + pc);
      end;
   end;
end;

destructor TSorter.Done;
var TempList1, TempList2:PList;
begin
   jt.mb.Unlock(mb);
        //все разлочить
   jt.area.Unlock(Area, mb);

   inherited Done;//вызвать уже наследованный деструктор
end;

{ SortArea }

procedure SortArea(const Area: Pointer; const Current, Total: Longint);
var Sorter: PSorter;
    Format: TAreaFormat;
begin
   jt.area.GetFormat(Area, Format);//получить ее формат

   Sorter:=New(PSorter, Init(Area, Current, Total));//создать соответствующий
        //арии объект
   if Sorter <> nil then
   begin//если он создан удачно....
      if SortFirstTime then
      begin//если сортируем в первый раз..... :-[ ] Хз...
         jt.LogWrite('S', 'Sorting areas');

         SortFirstTime:=False;

         PerformPriorityAction('sorting');//установка приоритета
      end;

      Sorter^.Sort;//сама сортировка

      Dispose(Sorter, Done);
   end;
end;


{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
var ProhibitFormats: PNumbers;
begin
   SetupAPI(JTAPI);

   SetupPlugInfo(PlugInfo, SorterName, SorterVersion);

   SorterPlugin:=Plugin;

   SortDisable:=jt.rests.Add('SortDisable', rsMinus);
   SortFirst:=jt.rests.Add('SortFirst', rsMinus);
   SortLast:=jt.rests.Add('SortLast', rsMinus);

   ProhibitFormats:=New(PNumbers, Init($2, $2));
   ProhibitFormats^.Add(afPassthrough);

   SortAreas:=New(PAreaList, Init(SortFirst, SortLast, SortDisable, ProhibitFormats, 0));

   RegisterPriorityAction('sorting');

      PluginSetup:=True;
end;

{ PluginStartup }

procedure PluginStartup; export;
var cf:text;
    str:string;
  function ParseStr (str:string):boolean;
  begin
    Result:=true;
  end;
begin
   if SortAreas^.HaveSense then
      jt.EnqueueCommand(SorterPlugin, SortPerform, 0, cwAfterToss);

   GetUTC(UTC);

   assign(cf, CitysFile);
   reset(cf);
   while not eof(cf) do
   begin
      ReadLn(cf, str);
      if not ParseStr(str) then
      begin
         jt.LogWrite('!', 'Error parsing '+CitysFile);
         halt;
      end;
   end;
end;

{ PluginShutdown }

procedure PluginShutdown; export;
begin
   Dispose(SortAreas, Done);
end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
   function PerformSort(const Area: PAreaListItem): Boolean; far;
   var st: Pointer;
   begin
      if jt.Cancelled then
         PerformSort:=True
      else
      begin
         SortArea(Area^.Area, SortAreas^.IndexOf(Area), SortAreas^.Count);

         PerformSort:=jt.Cancelled;
      end;
   end;
begin
   if Command = SortPerform then
   begin
      if SortAreas^.Full then
         SortAreas^.AddList(jt.list.ImportList, SortAreas^.FullFlags);

      if SortAreas^.HaveSense then
         SortAreas^.Prepare;

      if SortAreas^.Count = 0 then
         jt.LogWrite('S', #0'Nothing to sort.')
      else
      begin
         jt.PushTitle;

         SortAreas^.FirstThat(@PerformSort);

         jt.ClearStatus;

         jt.PopTitle;
      end;
   end;
end;


procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
begin
  if KeyWord = 'MAXMSG' then
  begin
    MaxMsg:=jt.linker.ParseNumber(Linker, Value);
  end
  else
    if KeyWord = 'CITYSFILE' then
    begin
        CitysFile:=jt.linker.ParseString(Linker, Value);
    end
    else
        jt.linker.Error(Linker, 'syntax error');
end;


{ PluginHandleCmdlineSwitch }

function PluginHandleCmdlineSwitch(Switch: String): Boolean; export;
   procedure Full(const Flags: Longint);
   begin
      SortAreas^.AddFull(Flags, jt.linker.Stub);
   end;

   procedure Mask(const Skip: Byte; const Flags: Longint);
   begin
      SortAreas^.AddMask(Copy(Switch, Skip + 1, 255), Flags, jt.linker.Stub);
   end;
begin
   StUpcaseEx(Switch);
   PluginHandleCmdlineSwitch:=True;
   if Switch = 'SORT' then
      Full(0)
   else
      if Copy(Switch, 1, 5) = 'SORT:' then
         Mask(5, 0)
      else
         PluginHandleCmdlineSwitch:=False;
end;

{ PluginShowHelp }

procedure PluginShowHelp; export;
begin
   jt.PrintStr(' SORT[:re]               sort importlist or regexp if not omitted'#13#10);
end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleConfigSwitch,
 PluginHandleCmdlineSwitch,
 PluginShowHelp;

begin
 Assign(Output, '');
 Rewrite(Output);
end.
