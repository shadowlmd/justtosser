library router;

uses
     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     jtMhlCmn,

     Objects,

     Dos,

     ccAPI,
     routerAPI,

     Windows,

     Wizard;

type
 PPassword = ^TPassword;
 TPassword = object(TObject)
  Address: PAddress;
  PW: PString;

  constructor Init(const AAddress: TAddress; const APW: String);
  destructor  Done; virtual;
 end;

 PPasswords = ^TPasswords;
 TPasswords = object(TSortedCollection)
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 end;

 PAddresses = ^TAddresses;
 TAddresses = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 public
  procedure Add(const AItem: TAddress);
 end;

 POml = ^TOml;
 TOml = object(TObject)
  Masks: PAddresses;
  oml: Pointer;

  constructor Init(const AMasks: PAddresses; const Aoml: Pointer);
  destructor  Done; virtual;
 end;

 POmlList = ^TOmlList;
 TOmlList = object(TSortedCollection)
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function SearchAddress(const Address: TAddress; var Index: xInteger): boolean; virtual;
 end;

 PRoute = ^TRoute;
 TRoute = object(TccAction)
  msg_, rc_, Owner: Pointer;
  rc: PccVariable;

  constructor Init(const Tokenizer, Actions: Pointer; var Atom: Pointer);
  function Execute(const Data: Pointer): TExecuteResult; virtual;
  destructor Done; virtual;
 end;

 PAka = ^TAka;
 TAka = object(TObject)
  Masks: PAddresses;
  Address: PAddress;

  constructor Init(const AMasks: PAddresses; const AAddress: TAddress);
  destructor  Done; virtual;
 end;

 PAkas = ^TAkas;
 TAkas = object(TCollection)
  function Search(const Address: TAddress; var Index: xInteger): boolean; virtual;
 end;

 TTime = packed record
  Day,
  Hour,
  Min: Byte;
 end;

 PTimePeriod = ^TTimePeriod;
 TTimePeriod = packed record
  StartTime, EndTime: TTime;
 end;

 PTimePeriods = ^TTimePeriods;
 TTimePeriods = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 public
  procedure Add(const AItem: TTimePeriod);
  function CheckPeriod: Boolean;
 end;

 PRouteItem = ^TRouteItem;
 TRouteItem = object(TObject)
  Target: PAddress;
  TimePeriods: PTimePeriods;
  Flags: Longint;
  Masks: PAddresses;

  constructor Init(const ATarget: TAddress; const ATimePeriods: PTimePeriods; const AFlags: Longint; const AMasks: PAddresses);
  destructor  Done; virtual;
 end;

 PRouteRules = ^TRouteRules;
 TRouteRules = object(TCollection)
  function Search(const Address: TAddress; var Index: xInteger; const Flags: Longint): boolean; virtual;
 end;

const
 RouterName                                         = 'Router';
 RouterVersion                                      = 3;
 RouterPlugin                   : Pointer           = nil;

 Sessions                       : POpenedSessions   = nil;
 Akas                           : PAkas             = nil;
 RouteRules                     : PRouteRules       = nil;
 Passwords                      : PPasswords        = nil;
 OmlList                        : POmlList          = nil;
 MainAddress                    : PAddress          = nil;

 rcFlush                                            = $1001;

 rTime                          : Longint           = 1;
 rNull                          : Longint           = 2;
 rDir                           : Longint           = 4;
 rFrom                          : Longint           = 8;

{ GetUTC }

function GetUTC: String;
 var
  UTCTime, LocalTime: TSystemTime;
  UTCDT, LocalDT: TDateTime;
  UTCS, LocalS, DiffS: Longint;
  Hour, Min: Longint;
 begin
  GetLocalTime(LocalTime);

  GetSystemTime(UTCTime);

  with UTCTime do
   with UTCDT do
    begin
     Year:=wYear;
     Month:=wMonth;
     Day:=wDay;
     Hour:=wHour;
     Min:=wMinute;
     Sec:=wSecond;
     Sec100:=wMilliseconds;
    end;

  with LocalTime do
   with LocalDT do
    begin
     Year:=wYear;
     Month:=wMonth;
     Day:=wDay;
     Hour:=wHour;
     Min:=wMinute;
     Sec:=wSecond;
     Sec100:=wMilliseconds;
    end;

  DateTimeToUnixDateTime(UTCDT, UTCS);
  DateTimeToUnixDateTime(LocalDT, LocalS);

  DiffS:=(LocalS - UTCS) div 60;

  if DiffS > 0 then Result:='+' else
   if Diffs < 0 then Result:='-' else
    begin
     Result:='';

     Exit;
    end;

  Hour:=abs(DiffS div 60);
  Min:=(abs(DiffS) - ((abs(DiffS) div 60) * 60)) div 60;

  Result:=Result + lz(Hour) + lz(Min);
 end;

{ Flush }

procedure Flush;
 begin
  if Sessions^.Count > 0 then
   Sessions^.FreeAll;
 end;

{ Recycle }

function Recycle(const oml: Pointer; const os: POpenedSessions; const msg: Pointer; const FromAddress, ToAddress: TAddress; const Password: String): Boolean;
 var
  oms: Pointer;
  s: POpenedSession;
 begin
  Recycle:=False;

  s:=os^.Seek(FromAddress, ToAddress, Password);

  if s = nil then
   begin
    oms:=jt.om.s.Create(oml, FromAddress, ToAddress, Password);

    if oms = nil then
     begin
      jt.Report('Unable to create outbound mode session from ' + AddressToStrEx(FromAddress) + ' to ' +
                                                                 AddressToStrEx(ToAddress) + ' (' +
                                                                 Password + ')', True);

      Exit;
     end;

    s:=New(POpenedSession, Init(FromAddress, ToAddress, Password, oms));

    os^.Insert(s);
   end
  else
   oms:=s^.oms;

  if not jt.om.s.ExportMessage(oms, msg) then
   jt.Report('Unable to export message from ' + AddressToStrEx(FromAddress) + ' to ' +
                                                AddressToStrEx(ToAddress) + ' (' +
                                                Password + ')', True)
  else
   Recycle:=True;
 end;

{ TPassword }

constructor TPassword.Init(const AAddress: TAddress; const APW: String);
 begin
  inherited Init;

  New(Address);

  Address^:=AAddress;

  PW:=NewStr(APW);
 end;

destructor TPassword.Done;
 begin
  DisposeStr(PW);

  Dispose(Address);

  inherited Done;
 end;

{ TPasswords }

function TPasswords.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PAddress absolute Key1;
  K2: PAddress absolute Key1;
 begin
  Compare:=AddressCompare(K1^, K2^);
 end;

function TPasswords.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PPassword(Item)^.Address;
 end;

{ TAddresses }

procedure TAddresses.FreeItem(Item: Pointer);
 begin
  Dispose(PAddress(Item));
 end;

procedure TAddresses.Add(const AItem: TAddress);
 var
  Item: PAddress;
 begin
  New(Item);

  Item^:=AItem;

  Insert(Item);
 end;

{ TOml }

constructor TOml.Init(const AMasks: PAddresses; const Aoml: Pointer);
 begin
  inherited Init;

  Masks:=AMasks;

  oml:=Aoml;
 end;

destructor TOml.Done;
 begin
  Dispose(Masks, Done);

  jt.om.l.Destroy(oml);

  inherited Done;
 end;

{ TOmlList }

function TOmlList.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: Longint absolute Key1;
  K2: Longint absolute Key1;
 begin
  if K1 < K2 then Compare:=-1 else
  if K1 > K2 then Compare:=1 else
   Compare:=0;
 end;

function TOmlList.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Pointer(jt.om.l.Hash(Item));
 end;

function TOmlList.SearchAddress(const Address: TAddress; var Index: xInteger): boolean;
 var
  I, K: Longint;
 begin
  SearchAddress:=False;

  for I:=0 to Count - 1 do
   for K:=0 to POml(At(I))^.Masks^.Count - 1 do
   if jt.CompareAddressMask(PAddress(POml(At(I))^.Masks^.At(K))^, Address) then
    begin
     SearchAddress:=True;

     Index:=I;

     Exit;
    end;
 end;

{ TRoute }

constructor TRoute.Init(const Tokenizer, Actions: Pointer; var Atom: Pointer);
 begin
  inherited Init('Route', Actions, Atom);

  Owner:=Actions;

  cc.TokenizerNext(Tokenizer, [tmOpenBracket]);

  msg_:=cc.ParseNumberExpression(Tokenizer, Actions, True, []);

  cc.TokenizerNext(Tokenizer, [tmComma]);

  rc_:=cc.ParseNumberExpression(Tokenizer, Actions, True, []);

//  if not Processed_^.Assignable then
//   Tokenizer^.AssignableExpressionExpected(etBoolean);

  cc.TokenizerNext(Tokenizer, [tmCloseBracket]);
 end;

function TRoute.Execute(const Data: Pointer): TExecuteResult;
 var
  msg, msgp, oml: Pointer;
  FromAddress: TAddress;
  ToAddress: TAddress;
  msgFromAddress, msgToAddress: TAddress;
  Password: String;
  DT: TDateTime;
  Index, Index2: Longint;
  RouteItem: PRouteItem;
  Ch: Char;//Temp
 begin
  Execute:=erOk;

  cc.ExpressionGet(msg_, Data, msg);

  msgp:=jt.msg.CreateParser(msg, True);

  rc:=New(PccVariable, Init(Owner, etNumber, 'rc', rc_));

  jt.msg.p.GetFromAndToAddress(msgp, msgFromAddress, msgToAddress);

  jt.msg.p.SetTextPos(msgp, jt.msg.p.GetTextSize(msgp) - 1); //Temp

  jt.msg.p.ReadText(msgp, Ch, 1); //Temp

  if Ch = #0 then
   begin
    jt.msg.p.SetTextPos(msgp, jt.msg.p.GetTextSize(msgp) - 1); //Temp

    jt.msg.p.TruncateText(msgp);
   end;

  RouteRules^.Search(msgFromAddress, Index, rFrom);
  RouteRules^.Search(msgToAddress, Index2, 0);

  if (Index = -1) and (Index2 = -1) then
   begin
    jt.msg.DestroyParser(msgp);

    jt.Logwrite('R', 'No rule to route at this time: ' +
                     AddressToStrEx(msgFromAddress) + ' to ' +
                     AddressToStrEx(msgToAddress));

    rc^.SetNumber(1);

    Exit;
   end;

  if Index = -1 then Index:=Index2 else
   if Index2 = -1 then else
    if Index > Index2 then Index:=Index2;

  RouteItem:=PRouteItem(RouteRules^.At(Index));

  if RouteItem^.Flags and rNull <> 0 then
   begin
    jt.msg.DestroyParser(msgp);

    jt.Logwrite('R', 'Message: ' + AddressToStrEx(msgFromAddress) +
                   ' to ' + AddressToStrEx(msgToAddress) + ' route to null');

    rc^.SetNumber(2);

    Exit;
   end;

  if RouteItem^.Flags and rDir <> 0 then
   ToAddress:=msgToAddress
  else
   ToAddress:=RouteItem^.Target^;

  if Akas^.Search(ToAddress, Index) then
   FromAddress:=PAddress(PAka(Akas^.At(Index))^.Address)^
  else
   FromAddress:=MainAddress^;

  GetCurrentDateTime(DT);

  with DT do
//   jt.msg.p.PutString(msgp, #1'Via ' + AddressToStrEx(FromAddress) + ' @' +
//                            Long2Str(Year) + lz(Month) + lz(Day) + '.' +
//                            lz(Hour) + lz(Min) + lz(Sec) + '.' + 'UTC+' +
//                            Long2Str(GetUTC) + ' ' + jt.core.GetTID);

   jt.msg.p.PutString(msgp, #1'Via ' + AddressToStrEx(FromAddress) + ' ' +
                              jt.core.GetTID + ' ' + lz(Day) + ' ' +
                              MonthNumberToMonthString(Month) + ' ' +
                              Long2Str(Year) + ' ' + lz(Hour) + ':' + lz(Min) +
                              ':' + lz(Sec) + ' ' + 'UTC' + GetUTC);

  jt.msg.DestroyParser(msgp);

  if OmlList^.SearchAddress(ToAddress, Index) then
   oml:=POml(OmlList^.At(Index))^.oml
  else
   begin
    jt.Logwrite('T', 'Not defined oml for ' + AddressToStrEx(ToAddress));

    rc^.SetNumber(3);

    Exit;
   end;

  if Passwords^.Search(@ToAddress, Index) then
   Password:=GetPString(PPassword(Passwords^.At(Index))^.PW)
  else
   Password:='';

  if Recycle(oml, Sessions, msg, FromAddress, ToAddress, Password) then
   begin
    jt.Logwrite('R', 'Message from ' + AddressToStrEx(msgFromAddress) +
                   ' to ' + AddressToStrEx(msgToAddress) + ' packed via ' +
                   AddressToStrEx(ToAddress));

    rc^.SetNumber(0);
   end
  else
   rc^.SetNumber(4);


 end;

destructor TRoute.Done;
 begin
  cc.DisposeObject(msg_);
  cc.DisposeObject(rc_);

  if rc <> nil then Dispose(rc, Done);

  inherited Done;
 end;

{ TAka }

constructor TAka.Init(const AMasks: PAddresses; const AAddress: TAddress);
 begin
  inherited Init;

  Masks:=AMasks;

  New(Address);

  Address^:=AAddress;
 end;

destructor TAka.Done;
 begin
  Dispose(Masks, Done);
  Dispose(Address);

  inherited Done;
 end;

{ TAkas }

function TAkas.Search(const Address: TAddress; var Index: xInteger): boolean;
 var
  I, K: Longint;
 begin
  Search:=False;

  for I:=0 to Count - 1 do
   for K:=0 to PAka(At(I))^.Masks^.Count - 1 do
   if jt.CompareAddressMask(PAddress(PAka(At(I))^.Masks^.At(K))^, Address) then
    begin
     Search:=True;

     Index:=I;

     Exit;
    end;
 end;

{ TTimePeriods }

procedure TTimePeriods.FreeItem(Item: Pointer);
 begin
  Dispose(PTimePeriod(Item));
 end;

procedure TTimePeriods.Add(const AItem: TTimePeriod);
 var
  Item: PTimePeriod;
 begin
  New(Item);

  Item^:=AItem;

  Insert(Item);
 end;

function TTimePeriods.CheckPeriod: Boolean;
 function TimeInPeriod(Time: TTimePeriod): Boolean;
  Var
   Hour,
   Min,
   Sec,
   Sec100,
   Year,
   Month,
   Day,
   DoW: LongInt;
   StartTime,
   EndTime,
   CurTime: Longint;
  begin
   GetDate(Year, Month, Day, DoW);
   GetTime(Hour, Min, Sec, Sec100);

   if DoW = 0 then DoW:=7;

   CurTime:=DoW * 24 * 60 + Hour * 60 + Min;
   StartTime:=Time.StartTime.Day * 24 * 60 + Time.StartTime.Hour * 60 + Time.StartTime.Min;
   EndTime:=Time.EndTime.Day * 24 * 60 + Time.EndTime.Hour * 60 + Time.EndTime.Min;

   if EndTime > StartTime then TimeInPeriod:=(CurTime >= StartTime) and (CurTime <= EndTime) else
    if EndTime < StartTime then TimeInPeriod:=(CurTime <= StartTime) and (CurTime >= EndTime);
  end;
 var
  I: Longint;
 begin
  CheckPeriod:=True;

  for I:=0 to Count - 1 do
   if TimeInPeriod(PTimePeriod(At(I))^) then Exit;

  CheckPeriod:=False;
 end;

{ TRouteItem }

constructor TRouteItem.Init(const ATarget: TAddress; const ATimePeriods: PTimePeriods; const AFlags: Longint; const AMasks: PAddresses);
 begin
  inherited Init;

  Flags:=AFlags;

  if ((Flags and rNull) <> 0) or ((Flags and rDir) <> 0) then
   Target:=nil
  else
   begin
    New(Target);

    Target^:=ATarget;
   end;

  if Flags and rTime = 0 then
   TimePeriods:=nil
  else
   TimePeriods:=ATimePeriods;

  Masks:=AMasks;
 end;

destructor TrouteItem.Done;
 begin
  if Target <> nil then Dispose(Target);

  if TimePeriods <> nil then Dispose(TimePeriods);

  Dispose(Masks, Done);

  inherited Done;
 end;

{ RouteRules }

function TRouteRules.Search(const Address: TAddress; var Index: xInteger; const Flags: Longint): Boolean;
 var
  I, K: Longint;
 begin
  Search:=False;

  Index:=-1;

  for I:=0 to Count - 1 do
   for K:=0 to PRouteItem(At(I))^.Masks^.Count - 1 do
   if jt.CompareAddressMask(PAddress(PRouteItem(At(I))^.Masks^.At(K))^, Address) and
      ((Flags = 0) or ((Flags <> 0) and (PRouteItem(At(I))^.Flags and Flags <> 0))) then
    begin
     if (PRouteItem(At(I))^.Flags and rTime <> 0) then
      if not (PTimePeriods(PRouteItem(At(I))^.TimePeriods)^.CheckPeriod) then
       Continue;

     Search:=True;

     Index:=I;

     Exit;
    end;
 end;

{ RouteCreator }

function RouteCreator(const ATokenizer, AActions: Pointer): Pointer; export;
 var
  Atom: Pointer;
  Route: PRoute;
 begin
  New(Route, Init(ATokenizer, AActions, Atom));

  RouteCreator:=Atom;
 end;

procedure RoutePerfrom(msg: Pointer);
 var
  msgp, oml: Pointer;
  FromAddress: TAddress;
  ToAddress: TAddress;
  msgFromAddress, msgToAddress: TAddress;
  Password: String;
  DT: TDateTime;
  Index, Index2: Longint;
  RouteItem: PRouteItem;
  Ch: Char;//Temp
 begin
  msgp:=jt.msg.CreateParser(msg, True);

  jt.msg.p.GetFromAndToAddress(msgp, msgFromAddress, msgToAddress);

  jt.msg.p.SetTextPos(msgp, jt.msg.p.GetTextSize(msgp) - 1); //Temp

  jt.msg.p.ReadText(msgp, Ch, 1); //Temp

  if Ch = #0 then
   begin
    jt.msg.p.SetTextPos(msgp, jt.msg.p.GetTextSize(msgp) - 1); //Temp

    jt.msg.p.TruncateText(msgp);
   end;

  RouteRules^.Search(msgFromAddress, Index, rFrom);
  RouteRules^.Search(msgToAddress, Index2, 0);

  if (Index = -1) and (Index2 = -1) then
   begin
    jt.msg.DestroyParser(msgp);

    jt.Logwrite('R', 'No rule to route at this time: ' +
                     AddressToStrEx(msgFromAddress) + ' to ' +
                     AddressToStrEx(msgToAddress));
    Exit;
   end;

  if Index = -1 then Index:=Index2 else
   if Index2 = -1 then else
    if Index > Index2 then Index:=Index2;

  RouteItem:=PRouteItem(RouteRules^.At(Index));

  if RouteItem^.Flags and rNull <> 0 then
   begin
    jt.msg.DestroyParser(msgp);

    jt.Logwrite('R', 'Message: ' + AddressToStrEx(msgFromAddress) +
                   ' to ' + AddressToStrEx(msgToAddress) + ' route to null');
    Exit;
   end;

  if RouteItem^.Flags and rDir <> 0 then
   ToAddress:=msgToAddress
  else
   ToAddress:=RouteItem^.Target^;

  if Akas^.Search(ToAddress, Index) then
   FromAddress:=PAddress(PAka(Akas^.At(Index))^.Address)^
  else
   FromAddress:=MainAddress^;

  GetCurrentDateTime(DT);

  with DT do
//   jt.msg.p.PutString(msgp, #1'Via ' + AddressToStrEx(FromAddress) + ' @' +
//                            Long2Str(Year) + lz(Month) + lz(Day) + '.' +
//                            lz(Hour) + lz(Min) + lz(Sec) + '.' + 'UTC+' +
//                            Long2Str(GetUTC) + ' ' + jt.core.GetTID);

   jt.msg.p.PutString(msgp, #1'Via ' + AddressToStrEx(FromAddress) + ' ' +
                              jt.core.GetTID + ' ' + lz(Day) + ' ' +
                              MonthNumberToMonthString(Month) + ' ' +
                              Long2Str(Year) + ' ' + lz(Hour) + ':' + lz(Min) +
                              ':' + lz(Sec) + ' ' + 'UTC' + GetUTC);

  jt.msg.DestroyParser(msgp);

  if OmlList^.SearchAddress(ToAddress, Index) then
   oml:=POml(OmlList^.At(Index))^.oml
  else
   begin
    jt.Logwrite('T', 'Not defined oml for ' + AddressToStrEx(ToAddress));

    Exit;
   end;

  if Passwords^.Search(@ToAddress, Index) then
   Password:=GetPString(PPassword(Passwords^.At(Index))^.PW)
  else
   Password:='';

  if Recycle(oml, Sessions, msg, FromAddress, ToAddress, Password) then
   begin
    jt.Logwrite('R', 'Message from ' + AddressToStrEx(msgFromAddress) +
                   ' to ' + AddressToStrEx(msgToAddress) + ' packed via ' +
                   AddressToStrEx(ToAddress));
   end;
 end;


{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, RouterName, RouterVersion);

  RouterPlugin:=Plugin;

  PluginSetup:=True;

  InitCCAPI;

  if not ccAvailable then
   jt.linker.Error(jt.linker.Stub, 'router.dll requires cc.dll loaded');

  cc.AddAction(nil, 'ROUTE', RouteCreator);

  Akas:=New(PAkas, Init($10, $10));
  Passwords:=New(PPasswords, Init($10, $10));
  RouteRules:=New(PRouteRules, Init($10, $10));
  OmlList:=New(POmlList, Init($10, $10));

  New(MainAddress);
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
  jt.EnqueueCommand(RouterPlugin, rcFlush, 0, cwFlush);

  Sessions:=New(POpenedSessions, Init($0, $10));
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
  Dispose(Sessions, Done);
  Dispose(Akas, Done);
  Dispose(RouteRules, Done);
  Dispose(Passwords, Done);
  Dispose(OmlList, Done);
  Dispose(MainAddress);
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 begin
  if Command = rcFlush then Flush;
  if Command = jtpcPluginSectionStart then
   jt.core.GetMainAddress(MainAddress^);
  if Command = cmdRoute then RoutePerfrom(pointer(Param));
 end;

{ PluginHandleConfigSwitch }

procedure PluginHandleConfigSwitch(const Keyword: String; Value: String; const Linker: Pointer); export;
 function StrToAddress(Source: String; var Address: TAddress): Boolean;
  begin
   StrToAddress:=False;

   if Source = '' then
    Exit;

   if Source[1] in ['/', ':'] then
    Delete(Source, 1, 1);

   if Pos('@', Source) <> 0 then
    Source:=Copy(Source, 1, Pos('@', Source) - 1);

   if Source = '' then
    Exit;

   if Pos(':', Source) = 0 then
    if Pos('/', Source) = 0 then
     if Pos('.', Source) = 1 then
      begin
       Delete(Source, 1, 1);

       StrToAddress:=Str2Integer(Source, Address.Point);
      end
     else
      begin
       StrToAddress:=Str2Integer(ExtractWord(1, Source, ['.']), Address.Node) and
                     Str2Integer(ExtractWord(2, Source, ['.']), Address.Point);
      end
    else
     begin
      StrToAddress:=Str2Integer(ExtractWord(1, Source, ['/']), Address.Net) and
                    Str2Integer(ExtractWord(2, Source, ['/', '.']), Address.Node) and
                    Str2Integer(ExtractWord(3, Source, ['/', '.']), Address.Point);

      PatchAddress(paZone, MainAddress^, Address);
     end
    else
   if Pos('/', Source) <> 0 then
    begin
     StrToAddress:=Str2Integer(ExtractWord(1, Source, AddressCharSet), Address.Zone) and
                   Str2Integer(ExtractWord(2, Source, AddressCharSet), Address.Net) and
                   Str2Integer(ExtractWord(3, Source, AddressCharSet), Address.Node) and
                   Str2Integer(ExtractWord(4, Source, AddressCharSet), Address.Point);
    end
   else
    StrToAddress:=Str2Integer(ExtractWord(1, Source, AddressCharSet), Address.Zone) and
                  Str2Integer(ExtractWord(2, Source, AddressCharSet), Address.Net);
  end;
 procedure ParsePW;
  var
   Address: TAddress;
   S: String;
  begin
   S:=jt.linker.ParseWord(Linker, Value);

   ClearAddress(Address);

   if not StrToAddress(S, Address) then
    jt.linker.Error(Linker, 'Invalid address');

   S:=jt.linker.ParseStringToken(Linker, Value);

   Passwords^.Insert(New(PPassword, Init(Address, S)));
  end;
 procedure ParseAka;
  var
   Mask, Address: TAddress;
   Addresses: PAddresses;
   I, K: Longint;
  begin
   ClearAddress(Address);

   if not StrToAddress(jt.linker.ParseWord(Linker, Value), Address) then
    jt.linker.Error(Linker, 'Invalid address');

   if not jt.core.IsOurAddress(Address) then
    jt.linker.Error(Linker, 'Address ' + AddressToStrEx(Address) +
                            ' is not our address');

   K:=WordCount(Value, [' ']);

   if K < 1 then
    jt.linker.Error(Linker, 'Address mask(s) expected');

   Addresses:=New(PAddresses, Init($10, $10));

   for I:=1 to K do
    begin
     ClearAddress(Mask);

     if not jt.ParseAddressMask(Replace(ExtractWord(I, Value, [' ']), 'ALL', '*:*/*.*'), Mask) then
      jt.linker.Error(Linker, 'Invalid address mask')
     else
      Addresses^.Add(Mask);
    end;

   Akas^.Insert(New(PAka, Init(Addresses, Address)));
  end;
 procedure ParseOml;
  var
   S, rc: String;
   oml: Pointer;
   I, K, Index: Longint;
   Addresses: PAddresses;
   Mask: TAddress;
   Put: Boolean;
  begin
   S:=jt.linker.ParseStringToken(Linker, Value);

   K:=WordCount(Value, [' ']);

   if K < 1 then
    jt.linker.Error(Linker, 'Address mask(s) expected');

   oml:=jt.om.l.Create(S, rc);

   if oml = nil then
    jt.linker.Error(Linker, rc);

   Put:=False;

   if OmlList^.Search(Pointer(jt.om.l.Hash(oml)), Index) then
    begin
     Put:=True;

     Addresses:=POml(OmlList^.At(Index))^.Masks;

     jt.om.l.Destroy(oml);

     oml:=POml(OmlList^.At(Index))^.oml;
    end
   else Addresses:=New(PAddresses, Init($10, $10));

   for I:=1 to K do
    begin
     ClearAddress(Mask);

     if not jt.ParseAddressMask(Replace(ExtractWord(I, Value, [' ']), 'ALL', '*:*/*.*'), Mask) then
      jt.linker.Error(Linker, 'Invalid address mask')
     else
      Addresses^.Add(Mask);
    end;

   if Put then
    OmlList^.AtPut(Index, New(POml, Init(Addresses, oml)))
   else
    OmlList^.AtInsert(Index, New(POml, Init(Addresses, oml)));
  end;
 procedure ParseRouteRule;
  function Str2Time(S: String; var Time: TTimePeriod): Boolean;
   var
    I, K: Byte;
    T: String;
   begin
    Str2Time:=False;

    FillChar(Time, SizeOf(Time), #0);

    if WordCount(S, ['-']) <> 2 then Exit;

    if not WordCount(S, [':']) in [1..3] then Exit;

    for I := 1 to Length(S) do
     if not (S[I] in ['0'..'9','-',':','.']) then Exit;

    K:=0;

    for I:=1 to Length(S) do
     if S[I] = '-' then K:=K + 1;

    If K <> 1 then Exit;

    If Pos('.', S) > 0 then
     begin
      if WordCount(S, ['.']) <> 3 then Exit;

      T:=Copy(S, 1, Pos('.', S) - 1);

      Delete(S, 1, Pos('.', S));

      If T[0] <> #1 then Exit;

      if not Str2Byte(T, Time.StartTime.Day) then Exit;

      T:=Copy(S, pos('-', S) + 1, Pos('.', S) - Pos('-', S) - 1);

      if T[0] <> #1 then Exit;

      Delete(S, Pos('-', S) + 1, Pos('.', S) - pos('-', S));

      if not Str2Byte(T, Time.EndTime.Day) then Exit;
     end
    else
     begin
      Time.StartTime.Day:=1;
      Time.EndTime.Day:=7;
     end;

    for I:=1 to 2 do
     for K:=1 to 2 do
      begin
       T:=ExtractWord(K, ExtractWord(I, S, ['-']), [':']);

       If ((K = 1) and not (Length(T) in [1..2])) or
          ((K = 2) and not (Length(T) in [0..2])) then Exit;

       If I = 1 then
        begin
         if K = 1 then
          if not Str2Byte(T, Time.StartTime.Hour) then Exit;
         if (K = 2) and (WordCount(ExtractWord(1, S, ['-']), [':']) = 2) then
          if not Str2Byte(T, Time.StartTime.Min) then Exit;
        end;

       If I = 2 then
        begin
         if K = 1 then
          if not Str2Byte(T, Time.EndTime.Hour) then Exit;
         if (K = 2) and (WordCount(ExtractWord(2, S, ['-']), [':']) = 2) then
          if not Str2Byte(T, Time.EndTime.Min) then Exit;
        end;
      end;

    with Time.EndTime do
    if ((not (Hour in [0..23])) and ((Hour = 24) and (Min <> 0))) or
       (not (Min in [0..59])) or (not (Day In [1..7])) then Exit;

    with Time.StartTime do
    if ((not (Hour in [0..23])) and ((Hour = 24) and (Min <> 0))) or
       (not (Min in [0..59])) or (not (Day In [1..7])) then Exit;

    Str2Time:=True;
   end;
  var
   S: String;
   Mask, Target: TAddress;
   Flags, I, K: Longint;
   TimePeriods: PTimePeriods;
   TimePeriod: TTimePeriod;
   Addresses: PAddresses;
  begin
   stUpcaseEx(Value);

   S:=jt.linker.ParseWord(Linker, Value);

   Flags:=0;

   ClearAddress(Target);

   if S = 'NULL' then Flags:=Flags or rNull else
    if S = 'DIR' then Flags:=Flags or rDir else
     if (S[1] = '(') and (S[Length(S)] = ')') then
      begin
       S:=Copy(S, 2, Length(S) - 2);

       K:=WordCount(S, [',']);

       if K = 0 then
        jt.linker.Error(Linker, 'Invalid time format');

       TimePeriods:=New(PTimePeriods, Init(1, 10));

       for I:=1 to K do
        begin
         if not Str2Time(ExtractWord(I, S, [',']), TimePeriod) then
          jt.linker.Error(Linker, 'Invalid time format');

         TimePeriods^.Add(TimePeriod);
        end;

       Flags:=Flags or rTime;

       S:=jt.linker.ParseWord(Linker, Value);
      end
     else
      if not StrToAddress(S, Target) then
       jt.linker.Error(Linker, 'Invalid target address');

   if (Flags and rTime) <> 0 then
    begin
     if S = 'NULL' then Flags:=Flags or rNull else
      if S = 'DIR' then Flags:=Flags or rDir else
       if not StrToAddress(S, Target) then
        jt.linker.Error(Linker, 'Invalid target address');
    end;

   if ExtractWord(1, Value, [' ']) = 'FROM' then
    begin
     jt.linker.ParseWord(Linker, Value);

     Flags:=Flags or rFrom;
    end;

   K:=WordCount(Value, [' ']);

   if K < 1 then
    jt.linker.Error(Linker, 'Address mask(s) expected');

   Addresses:=New(PAddresses, Init($10, $10));

   ReplaceEx(Value, 'ALL', '*:*/*.*');

   for I:=1 to K do
    begin
     ClearAddress(Mask);

     if not jt.ParseAddressMask(ExtractWord(I, Value, [' ']), Mask) then
      jt.linker.Error(Linker, 'Invalid address mask')
     else
      Addresses^.Add(Mask);
    end;

   RouteRules^.Insert(New(PRouteItem, Init(Target, TimePeriods, Flags, Addresses)));
  end;
 begin
  if KeyWord = 'AKA' then ParseAka else
  if KeyWord = 'PASSWORD' then ParsePW else
  if KeyWord = 'OML' then ParseOml else
  if (KeyWord = 'ROUTE') or (KeyWord = 'ROUTENORMAL') or
     (KeyWord = 'ROUTEHOLD') or (KeyWord = 'ROUTEDIRECT') or
     (KeyWord = 'ROUTECRASH') then ParseRouteRule else
   jt.linker.Error(Linker, 'syntax error');
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleConfigSwitch;

begin
 Assign(Output, '');
 Rewrite(Output);
end.
