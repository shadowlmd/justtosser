unit HostAPI;

{.$DEFINE DEBUGRESTCHECK}

{$I global.inc}

interface
uses
{$IFDEF WIN32}
     Windows,
{$ENDIF}

     Objects,
     Drivers,

     Dos,
     Wizard,

     Thunks,

     PlugAPI,
     PlugSIDE,

     jtMHLcmn,
     jtMHLstm;

const
 PrintStrCalled         : Boolean     = False;
 NoSecurity             : Boolean     = False;
 LogToStdErr            : set of Char = ['~', '!', '?'];

{// API start //}

{ JTAPI.core }

procedure coreGetMainAddress(var A: TAddress); export;
procedure coreGetMainSysop(var S: String); export;
function coreIsOurAddress(var AAddress: TAddress): Boolean; export;
function coreGetOrigin: String; export;
function coreGetVersion: String; export;
function coreGetBuild: Longint; export;
function coreGetTitle: String; export;
function coreGetFullTitle: String; export;
function coreGetCopyright: String; export;
function coreGetTID: String; export;
function coreGetPID: String; export;
function coreGetTearline: String; export;
function coreGetTempAttaches: String; export;
procedure coreDestroyKernelObject(const AObject: Pointer); export;
function coreUTC: Longint; export;
function coreGetInbound(const Index: Longint): PString; export;
function coreGetBadInbound: PString; export;
function coreGetTempInbound: PString; export;
function coreGetBaseInbound: PString; export;
function coreGetLocalInbound: PString; export;
procedure coreScreenHook(const Plugin: Pointer; const Add: Boolean); export;
function coreAtFormat(const Index: Longint; var id: Longint; var FullName, ShortName: String): Boolean; export;
function coreSeekFormat(const id: Longint; var Index: Longint): Boolean; export;
function corembi(const id: Longint): Pointer; export;

{ JTAPI.linker.v }

function linkervCreate: Pointer; export;
procedure linkervDestroy(const Linker: Pointer); export;
procedure linkervResetError(const Linker: Pointer); export;
function linkervGetError(const Linker: Pointer): String; export;
function linkervWasError(const Linker: Pointer): Boolean; export;

{ JTAPI.linker }

function linkerParseString(const Linker: Pointer; const S: String): String; export;
function linkerParseStringToken(const Linker: Pointer; var S: String): String; export;
function linkerParseBoolean(const Linker: Pointer; const S: String): Boolean; export;
procedure linkerParseAreaStyle(const Linker: Pointer; const S: String; const AreaFormat: PAreaFormat); export;
procedure linkerParseAreaFormat(const Linker: Pointer; const S: String; const AreaFormat: PAreaFormat); export;
procedure linkerParseAreaPath(const Linker: Pointer; const S: String; const AreaFormat: PAreaFormat); export;
function linkerParseSize(const Linker: Pointer; const S: String): Longint; export;
function linkerParseAreaFlags(const Linker: Pointer; const S: String): Longint; export;
function linkerParseNumber(const Linker: Pointer; const S: String): Longint; export;
function linkerParseWord(const Linker: Pointer; var Value: String): String; export;

procedure linkerCreateAreaForward(const AreaName: String; const Area: PPointer; const FName: String;
          const Line: Longint); export;
procedure linkerCreateLinkForward(const Address: TAddress; const Link: PPointer; const FName: String; const Line: Longint);
          export;
procedure linkerCreateLinkAreaForward(const Address: TAddress; const AreaName: String; const LinkArea: PPointer;
          const FName: String; const Line: Longint); export;

procedure linkerError(const Linker: Pointer; const S: String); export;
function linkerFName(const Linker: Pointer): String; export;
function linkerLine(const Linker: Pointer): Longint; export;

procedure linkerExportLine(const Linker: Pointer; const S: String); export;

function linkerUnparseString(const Linker: Pointer; const S: String): String; export;
function linkerUnparseBoolean(const Linker: Pointer; const B: Boolean): String; export;
function linkerUnparseAreaStyle(const Linker: Pointer; const AreaFormat: PAreaFormat): String; export;
function linkerUnparseAreaFormat(const Linker: Pointer; const AreaFormat: PAreaFormat): String; export;
function linkerUnparseAreaPath(const Linker: Pointer; const AreaFormat: PAreaFormat): String; export;
function linkerUnparseSize(const Linker: Pointer; const Size: Longint): String; export;
function linkerUnparseAreaFlags(const Linker: Pointer; const Flags: Longint): String; export;
function linkerUnparseNumber(const Linker: Pointer; const Number: Longint): String; export;

procedure linkerRegisterAreaSectionCallback(const Plugin: Pointer); export;
procedure linkerRegisterLinkSectionCallback(const Plugin: Pointer); export;

procedure linkerParseDateTime(const Linker: Pointer; const Value: String; var DT: TDateTime); export;
function linkerUnparseDateTime(const Linker: Pointer; var DT: TDateTime): String; export;

function linkerStub: Pointer; export;
function linkerStubSoft: Pointer; export;

{ JTAPI.link.area }

function linkareaAt(const Link: Pointer; const Index: Longint): Pointer; export;
function linkareaCount(const Link: Pointer): Longint; export;

function linkareaGetArea(const LinkArea: Pointer): Pointer; export;

function linkareaIsReadable(const LinkArea: Pointer): Boolean; export;
function linkareaIsWriteable(const LinkArea: Pointer): Boolean; export;
function linkareaIsPassive(const LinkArea: Pointer): Boolean; export;
function linkareaIsSubscribed(const LinkArea: Pointer): Boolean; export;

procedure linkareaSetReadable(const LinkArea: Pointer; const Enable: Boolean); export;
procedure linkareaSetWriteable(const LinkArea: Pointer; const Enable: Boolean); export;
procedure linkareaSetPassive(const LinkArea: Pointer; const Enable: Boolean); export;
procedure linkareaSetSubscribed(const LinkArea: Pointer; const Enable: Boolean); export;

procedure linkareaReserved; export;

function linkareaGetOwner(const LinkArea: Pointer): Pointer; export;

function linkareaGetACS(const LinkArea: Pointer): String; export;

procedure linkareaRegisterIsReadableCallback(const Plugin: Pointer); export;
procedure linkareaRegisterIsWriteableCallback(const Plugin: Pointer); export;
procedure linkareaRegisterIsPassiveCallback(const Plugin: Pointer); export;
procedure linkareaRegisterIsSubscribedCallback(const Plugin: Pointer); export;

{ JTAPI.link }

function linkSeek(var Address: TAddress): Pointer; export;

function linkAt(const Index: Longint): Pointer; export;
function linkCount: Longint; export;

procedure linkSetChanged(const Flags: Longint; const Reason: String); export;

procedure linkGetAddress(const Link: Pointer; var Address: TAddress); export;
procedure linkGetAka(const Link: Pointer; var Address: TAddress); export;
procedure linkGetInPassword(const Link: Pointer; var S: String); export;
procedure linkGetOutPassword(const Link: Pointer; var S: String); export;
function linkGetArchiver(const Link: Pointer): Pointer; export;

procedure linkSetInPassword(const Link: Pointer; const S: String); export;
procedure linkSetOutPassword(const Link: Pointer; const S: String); export;
procedure linkSetArchiver(const Link, Archiver: Pointer); export;

function linkSeekArea(const Link, Area: Pointer): Pointer; export;
function linkCreateLinkArea(const Link, Area: Pointer): Pointer; export;

function linkSt(const Link: Pointer): Pointer; export;

procedure linkGetDomainInfo(const Link: Pointer; var Domain, DomainOutbound: String; var MainZone: Longint); export;

function linkGetMaxBundleSize(const Link: Pointer): Longint; export;
function linkGetMaxPacketSize(const Link: Pointer): Longint; export;

procedure linkSetMaxBundleSize(const Link: Pointer; const Value: Longint); export;
procedure linkSetMaxPacketSize(const Link: Pointer; const Value: Longint); export;

function linkOML(const Link: Pointer): Pointer; export;

procedure linkDestroyLinkArea(const Link, LinkArea: Pointer); export;

function linkCloneLinkArea(const Link, LinkArea: Pointer): Pointer; export;

function linkIndexOf(const Link: Pointer): Longint; export;

{ JTAPI.area }

function areaSeek(const Name: String): Pointer; export;
function areaSeekNetmail: Pointer; export;
function areaSeekBadmail: Pointer; export;

function areaCreate(const Name: String; const Format: PAreaFormat): Pointer; export;
procedure areaDestroy(const Area: Pointer); export;

function areaAt(const Index: Longint): Pointer; export;
function areaCount: Longint; export;

procedure areaSetChanged(const Flags: Longint; const Reason: String); export;

function areaGetName(const Area: Pointer): PString; export;
procedure areaSetName(const Area: Pointer; const Name: String); export;
function areaGetDesc(const Area: Pointer): PString; export;
procedure areaSetDesc(const Area: Pointer; const Desc: String); export;
procedure areaGetFormat(const Area: Pointer; var Format: TAreaFormat); export;
procedure areaSetFormat(const Area: Pointer; var Format: TAreaFormat); export;
procedure areaGetUplink(const Area: Pointer; var Uplink: TAddress); export;
procedure areaSetUplink(const Area: Pointer; const Uplink: TAddress); export;

function areaSt(const Area: Pointer): Pointer; export;

procedure areaGetAka(const Area: Pointer; var Aka: TAddress); export;

function areaLock(const Area: Pointer; var mb: Pointer; var rc: String): Boolean; export;
procedure areaUnlock(const Area: Pointer; var mb: Pointer); export;

function areaKill(const Area: Pointer; var rc: String): Boolean; export;

function areaPack(const Area: Pointer; var BeforePack, AfterPack: Longint;
 const Callback: TPackAreaCallback; const Param: Pointer): Boolean; export;

procedure areaRegisterNotifyAreaCreated(const Plugin: Pointer); export;
procedure areaRegisterNotifyAreaChanged(const Plugin: Pointer); export;
procedure areaRegisterNotifyAreaDestroyed(const Plugin: Pointer); export;

procedure areaNotifyAreaCreated(const Area: Pointer); export;
procedure areaNotifyAreaChanged(const Area: Pointer); export;
procedure areaNotifyAreaDestroyed(const Area: Pointer); export;

function areaIndexOf(const Area: Pointer): Longint; export;
function areaKillBase(const Format: TAreaFormat; var rc: String): Boolean; export;
function areaIsBaseExists(const Format: TAreaFormat): Boolean; export;

procedure areaMinimizeHandles; export;

procedure areaUsed(const Area: Pointer); export;

function areaNetmail(const Area: Pointer): Boolean; export;
function areaPassthrough(const Area: Pointer): Boolean; export;

function areambi(const Area: Pointer): Pointer; export;
procedure areaPackEx(const mbi: Pointer; const Path: String; var Block); export;

{ JTAPI.area.killed }

function areakilledAt(const Index: Longint): Pointer; export;
function areakilledCount: Longint; export;

function areakilledSeek(const Name: String): Pointer; export;

function areakilledCreate(const Name: String): Pointer; export;
procedure areakilledDestroy(const Area: Pointer); export;

{ JTAPI.rests }

function restsAdd(Name: String; const Flags: Longint): Pointer; export;
function restsAddValueParser(Name: String; const Flags: Longint; const ValueParser: TRestrictionValueParser): Pointer; export;
function restsCheck(const Restriction: Pointer; const Link: PAddress; const Area: PString): Boolean; export;
procedure restsGetValue(const Restriction: Pointer; const Link: PAddress; const Area: PString; var Target: String); export;
procedure restsCallback(const Restriction: Pointer; const Link: PAddress; const Area: PString;
 const Callback: TRestrictionCallback; const Param: Pointer); export;
procedure restsGetst(const Restriction: Pointer; const Link: PAddress; const Area: PString; var st: Pointer); export;
function restsGetUsed(const Restriction: Pointer): Longint; export;

{ JTAPI.arc }

function arcSeek(const Name: String): Pointer; export;
function arcIdentify(const FName: String): Pointer; export;

function arcCount: Longint; export;
function arcAt(const Index: Longint): Pointer; export;

function arcGetName(const Archiver: Pointer): String; export;
function arcGetAdd(const Archiver: Pointer): String; export;
function arcGetExtract(const Archiver: Pointer): String; export;

function arcQuiet: Boolean; export;

{ JTAPI.list.ex }

function listexCreate(const AFlags: Longint): Pointer; export;
function listexClone(const Source: Pointer): Pointer; export;
procedure listexDestroy(const ListEx: Pointer); export;

function listexAt(const ListEx: Pointer; const Index: Longint): PString; export;
function listexCount(const ListEx: Pointer): Longint; export;

function listexAdd(const ListEx: Pointer; const Mask: String): Boolean; export;
function listexAddRegExp(const ListEx: Pointer; const Mask: String; const RegExp: Pointer): Boolean; export;
function listexAddWildcard(const ListEx: Pointer; const Wildcard: String): Boolean; export;
procedure listexOptimize(const ListEx: Pointer); export;
function listexGetError(const ListEx: Pointer): String; export;

function listexCheck(const ListEx: Pointer; const Value: String): Boolean; export;
function listexCheckPChar(const ListEx: Pointer; const Value: PChar): Boolean; export;

{ JTAPI.list }

function listExportList: Pointer; export;
function listImportList: Pointer; export;
procedure listAdd(const List: Pointer; const S: String); export;
procedure listRemove(const List: Pointer; const S: String); export;
function listCount(const List: Pointer): Longint; export;
function listAt(const List: Pointer; const Index: Longint): String; export;
procedure listFlush(const List: Pointer); export;

{ JTAPI.plugs }

function plugsSeek(const Name: String): Pointer; export;

function plugsCount: Longint; export;
function plugsAt(const Index: Longint): Pointer; export;

procedure plugsGetInformation(const Plugin: Pointer; var Information: TPluginInformation); export;
procedure plugsGetPluginFName(const Plugin: Pointer; var FName: String); export;

procedure plugsGetPluginHandleCmdlineSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleCmdlineSwitch); export;
procedure plugsGetPluginHandleCommand(const Plugin: Pointer; var EntryPoint: TPluginHandleCommand); export;
procedure plugsGetPluginHandleConfigSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleConfigSwitch); export;
procedure plugsGetPluginShowHelp(const Plugin: Pointer; var EntryPoint: TPluginShowHelp); export;
procedure plugsGetPluginHandleAreaSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleAreaSwitch); export;
procedure plugsGetPluginHandleLinkSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleLinkSwitch); export;
procedure plugsGetPluginExportAreaSwitches(const Plugin: Pointer; var EntryPoint: TPluginExportAreaSwitches); export;
procedure plugsGetPluginExportLinkSwitches(const Plugin: Pointer; var EntryPoint: TPluginExportLinkSwitches); export;

function plugsSt(const Plugin: Pointer): Pointer; export;

function plugsGetPluginName(const Plugin: Pointer): PString; export;

{ JTAPI.msg }

function msgGetFromName(const msg: Pointer): PString; export;
function msgGetToName(const msg: Pointer): PString; export;
function msgGetSubject(const msg: Pointer): PString; export;
function msgGetArea(const msg: Pointer): PString; export;
function msgGetAttributes(const msg: Pointer): Longint; export;
function msgGetText(const msg: Pointer): Pointer; export;
procedure msgGetWritten(const msg: Pointer; var Written: TDateTime); export;
procedure msgGetArrived(const msg: Pointer; var Arrived: TDateTime); export;

procedure msgSetFromName(const msg: Pointer; const Value: String); export;
procedure msgSetToName(const msg: Pointer; const Value: String); export;
procedure msgSetSubject(const msg: Pointer; const Value: String); export;
procedure msgSetArea(const msg: Pointer; const Value: String); export;
procedure msgSetAttributes(const msg: Pointer; const Attributes: Longint); export;
procedure msgSetWritten(const msg: Pointer; const Written: TDateTime); export;
procedure msgSetArrived(const msg: Pointer; const Arrived: TDateTime); export;

function msgGetGlobal(const msg: Pointer): Longint; export;
function msgSt(const msg: Pointer): Pointer; export;

function msgCreate: Pointer; export;
function msgClone(const Amsg: Pointer; const Flags: Longint): Pointer; export;
procedure msgDestroy(const msg: Pointer); export;

function msgCreateParser(const msg: Pointer; const Netmail: Boolean): Pointer; export;
procedure msgDestroyParser(const p: Pointer); export;

procedure msgAdd(const msg: Pointer; const S: String); export;
function msgSize(const msg: Pointer): Longint; export;

procedure msgAddHeader(const msg: Pointer; const S: String); export;
procedure msgAddAfterKludges(const msg: Pointer; const S: String); export;

procedure msgSetGlobal(const msg: Pointer; const AGlobal: Longint); export;

procedure msgAddRaw(const msg: Pointer; const S: String); export;

{ JTAPI.msg.p }

function msgpCreate(const Stream: Pointer; const Netmail: Boolean): Pointer; export;
procedure msgpDestroy(const p: Pointer); export;

procedure msgpGetStringPChar(const p: Pointer; const Line: PChar; const MaxLen: xInteger); export;
function msgpGetStringPCharEx(const p: Pointer): PChar; export;
procedure msgpGetString(const p: Pointer; var Line: String); export;
procedure msgpPutStringPChar(const p: Pointer; const Line: PChar); export;
procedure msgpPutString(const p: Pointer; const Line: String); export;
function msgpGetTextPos(const p: Pointer): Longint; export;
function msgpGetTextSize(const p: Pointer): Longint; export;
procedure msgpSetTextPos(const p: Pointer; const NewPos: Longint); export;
function msgpEndOfMessage(const p: Pointer): Boolean; export;
procedure msgpTruncateText(const p: Pointer); export;
procedure msgpGetFromAddress(const p: Pointer; var Address: TAddress); export;
procedure msgpGetToAddress(const p: Pointer; var Address: TAddress); export;
procedure msgpGetFromAndToAddress(const p: Pointer; var FromAddress, ToAddress: TAddress); export;
procedure msgpSetFromAddress(const p: Pointer; var Address: TAddress; const FreshMSGID: Boolean); export;
procedure msgpSetToAddress(const p: Pointer; var Address: TAddress); export;
procedure msgpSetFromAndToAddress(const p: Pointer; var FromAddress, ToAddress: TAddress; const FreshMSGID: Boolean); export;
procedure msgpCheckFromAddress(const p: Pointer; const S: String; var Address: TAddress); export;
procedure msgpCheckToAddress(const p: Pointer; const S: String; var Address: TAddress); export;
function msgpGetKludgePChar(const p: Pointer; const Name, Destination: PChar; const MaxLen: Word): Boolean; export;
function msgpGetKludge(const p: Pointer; const Name: String; var Destination: String): Boolean; export;
procedure msgpSetKludgePChar(const p: Pointer; const Name, Value: PChar); export;
procedure msgpSetKludge(const p: Pointer; const Name, Value: String); export;
procedure msgpDeleteKludgePChar(const p: Pointer; const Name: PChar); export;
procedure msgpDeleteKludge(const p: Pointer; const Name: String); export;
procedure msgpAddKludgePChar(const p: Pointer; const Value: PChar); export;
procedure msgpAddKludge(const p: Pointer; const Value: String); export;
function msgpAfterLastKludge(const p: Pointer): Longint; export;
procedure msgpReadText(const p: Pointer; var Buffer; const Size: Longint); export;
procedure msgpWriteText(const p: Pointer; var Buffer; const Size: Longint); export;
procedure msgpPutTearline(const p: Pointer); export;
procedure msgpPutOrigin(const p: Pointer; const Address: TAddress); export;
function msgpGetPChar(const p: Pointer): PChar; export;

function msgpCreateEx(const Stream: Pointer; const Netmail: Boolean; const StreamLinker: PStreamLinker;
 const DestroyStream: Boolean): Pointer; export;

{ JTAPI.msg.ti.seenby }

function msgtiseenbyCreate: Pointer; export;
function msgtiseenbyClone(const seenby: Pointer): Pointer; export;
procedure msgtiseenbyDestroy(const seenby: Pointer); export;

function msgtiseenbyAt(const seenby: Pointer; const Index: Longint): PTechInfo; export;
function msgtiseenbyCount(const seenby: Pointer): Longint; export;

function msgtiseenbySearch(const seenby: Pointer; const TechInfo: TTechInfo; var Index: xInteger): PTechInfo; export;
procedure msgtiseenbyInsert(const seenby: Pointer; const TechInfo: PTechInfo); export;
procedure msgtiseenbyFree(const seenby: Pointer; const Index: Longint); export;
procedure msgtiseenbyFreeAll(const seenby: Pointer); export;

{ JTAPI.msg.ti.path }

function msgtipathCreate: Pointer; export;
function msgtipathClone(const path: Pointer): Pointer; export;
procedure msgtipathDestroy(const path: Pointer); export;

function msgtipathAt(const path: Pointer; const Index: Longint): PTechInfo; export;
function msgtipathCount(const path: Pointer): Longint; export;

function msgtipathSearch(const path: Pointer; const TechInfo: TTechInfo; var Index: xInteger): PTechInfo; export;
procedure msgtipathInsert(const path: Pointer; const Index: Longint; const TechInfo: PTechInfo); export;
procedure msgtipathDelete(const path: Pointer; const Index: Longint); export;
procedure msgtipathFree(const path: Pointer; const Index: Longint); export;
procedure msgtipathFreeAll(const path: Pointer); export;

{ JTAPI.msg.ti }

function msgtiCreate(const ATechInfo: TTechInfo): PTechInfo; export;
function msgtiCreateEx(const Net, Node: System.Integer): PTechInfo; export;
function msgtiParse(S: String; var rc: String): PTechInfo; export;
procedure msgtiDestroy(const TechInfo: PTechInfo); export;

procedure msgtiPickupTechInfo(const msg: Pointer); export;
procedure msgtiDropTechInfo(const msg: Pointer); export;
procedure msgtiDoTechInfo(const Link, Area, msg: Pointer; const FromAddress: PAddress); export;

{ JTAPI.om }

function omRegister(const Name: String; const Plugin: Pointer): Pointer; export;
function omGetName(const om: Pointer): String; export;
function omSt(const om: Pointer): Pointer; export;
function omCount: Longint; export;
function omAt(const Index: Longint): Pointer; export;
function omGetPlugin(const om: Pointer): Pointer; export;

{ JTAPI.om.l }

function omlCreate(const id: String; var rc: String): Pointer; export;
procedure omlDestroy(const oml: Pointer); export;

function omlOM(const oml: Pointer): Pointer; export;
function omlID(const oml: Pointer): String; export;
function omlSt(const oml: Pointer): Pointer; export;

function omlCreateSession(const oml: Pointer; const FromAddress, ToAddress: TAddress; const Password: String): Pointer; export;

function omlHash(const oml: Pointer): System.Integer; export;
function omlSeekByHash(const Hash: System.Integer): Pointer; export;

{ JTAPI.om.s }

function omsCreate(const oml: Pointer; const FromAddress, ToAddress: TAddress; const Password: String): Pointer; export;
procedure omsDestroy(const oms: Pointer); export;

function omsGetBusy(const oms: Pointer): Boolean; export;
function omsSetBusy(const oms: Pointer; const Busy: Boolean): Boolean; export;
function omsExportMessage(const oms: Pointer; const msg: Pointer): Boolean; export;

{ JTAPI.st }

function stCreate: Pointer; export;
procedure stDestroy(const st: Pointer); export;

procedure stAdd(const st: Pointer; const Name: String; const Data: Pointer; const Service: TStorageService); export;
procedure stRemove(const st: Pointer; const Name: String); export;
function stGet(const st: Pointer; const Name: String): Pointer; export;

function stClone(const st: Pointer): Pointer; export;

procedure stAddCallback(const st: Pointer; const Name: String; const Plugin: Pointer); export;

procedure stInc(const st: Pointer; const Name: String; const IncDelta: Longint); export;

function stglobalst: Pointer; export;

{ JTAPI.svc }

function svcStString(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStAddress(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStListEx(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStAreaFormat(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStPath(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStSeenby(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStCallbacks(const Action: TStorageAction; const Data: Pointer): Pointer; export;
function svcStOMS(const Action: TStorageAction; const Data: Pointer): Pointer; export;

{ JTAPI.srv }

procedure srvRegisterHandler(const Plugin: Pointer); export;

procedure srvExecute(const Service: String; const Param: Longint); export;
function srvExecuteEx(const Service: String; const Param: Longint; var AResult: Longint; var Error: Boolean;
 var RC: String): Boolean; export;

{ JTAPI.cbc }

function cbcCount(const cbcs: Pointer): Longint; export;
function cbcAt(const cbcs: Pointer; const Index: Longint): Pointer; export;

{ JTAPI.rf }

function rfCreate(const FName: String; const Flags: Longint): Pointer; export;
procedure rfDestroy(const rf: Pointer); export;

function rfAdd(const rf: Pointer; const Name: String; const Stream: Pointer; const Linker: PStreamLinker): Boolean; export;
function rfRemove(const rf: Pointer; const Name: String): Boolean; export;
function rfGet(const rf: Pointer; const Name: String; const Stream: Pointer; const Linker: PStreamLinker): Boolean; export;

procedure rfGetSizes(const rf: Pointer; var JunkSize, DataSize, TotalSize: Longint); export;
function rfPack(const rf: Pointer; const TempStream: Pointer; const Linker: PStreamLinker): Boolean; export;

function rfcommon: Pointer; export;

function rfCount(const rf: Pointer): Longint; export;
function rfAt(const rf: Pointer; const Index: Longint; var Junk: Boolean; var Size: Longint): PString; export;

{ JTAPI.re }

function reCreate(const AMask: PChar): Pointer; export;
function reCreateStr(const AMask: String): Pointer; export;
procedure reDestroy(const ARegExp: Pointer); export;
function reIsValid(const ARegExp: Pointer): Boolean; export;
function reMatch(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean; export;
function reMatchStr(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean; export;
function reGetErrorMsg(const ARegExp: Pointer): String; export;
function rePreprocessWildcard(const Wildcard: String): String; export;

function reGetTitle: String; export;
function reGetVersion: String; export;
function reGetCopyright: String; export;

function reTitle: String; export;

{ JTAPI.mb }

function mbNetmail(const mb: Pointer): Boolean; export;
function mbAdd(const mb: Pointer; const msg: Pointer; var rc: String; const Flags: Longint): Boolean; export;
function mbCount(const mb: Pointer): Longint; export;
function mbLoad(const mb: Pointer; const No: Longint; var msg: Pointer; var rc: String;
 const Flags: Longint): Boolean; export;
function mbStore(const mb: Pointer; const No: Longint; const msg: Pointer; var rc: String;
 const Flags: Longint): Boolean; export;
function mbKill(const mb: Pointer; const No: Longint; var rc: String): Boolean; export;
function mbNoToGlobal(const mb: Pointer; const No: Longint): Longint; export;
function mbGlobalToNo(const mb: Pointer; const Global: Longint): Longint; export;
function mbLock(const mb: Pointer): Boolean; export;
procedure mbUnlock(const mb: Pointer); export;

procedure mbLoadLinkInfo(const mb: Pointer; var Block); export;
procedure mbStoreLinkInfo(const mb: Pointer; var Block); export;

function mbExtendedOpened(const mb: Pointer; const Operation: Longint; var Data): Boolean; export;
function mbExtended(const mbi: Pointer; const Operation: Longint; var Data): Boolean; export;

{ JTAPI.fmt.r }

procedure fmtrRegister(const FormatReader: PFormatReader); export;
function fmtrSeek(const Name: String): PFormatReader; export;
function fmtrIdent(const FName: String): PFormatReader; export;
function fmtrCount: Longint; export;
function fmtrAt(const Index: Longint): PFormatReader; export;

{ JTAPI.fmt.w }

procedure fmtwRegister(const FormatWriter: PFormatWriter); export;
function fmtwSeek(const Name: String): PFormatWriter; export;
function fmtwCount: Longint; export;
function fmtwAt(const Index: Longint): PFormatWriter; export;

{ JTAPI.fmt.pp }

procedure fmtppRegister(const FormatPreprocessor: PFormatPreprocessor); export;
function fmtppSeek(const Name: String): PFormatPreprocessor; export;
function fmtppCount: Longint; export;
function fmtppAt(const Index: Longint): PFormatPreprocessor; export;

procedure fmtppRegisterPost(const FormatPostprocessor: PFormatPostprocessor); export;
function fmtppSeekPost(const Name: String): PFormatPostprocessor; export;
function fmtppCountPost: Longint; export;
function fmtppAtPost(const Index: Longint): PFormatPostprocessor; export;

{ JTAPI.fmt.op }

procedure fmtopRegister(const FormatOutprocessor: PFormatOutprocessor); export;
function fmtopSeek(const Name: String): PFormatOutprocessor; export;
function fmtopCount: Longint; export;
function fmtopAt(const Index: Longint): PFormatOutprocessor; export;

{ JTAPI.fmt }

function fmtDefaultFormatWriter: PFormatWriter; export;
function fmtDefaultFormatOutprocessor: PFormatOutprocessor; export;

{ JTAPI.tossscan }

procedure tossscanSetTossMessage(const ATossMessage: TTossMessage); export;
procedure tossscanTossMessage(msg: Pointer); export;
procedure tossscanSetTossMessageToLinks(const ATossMessageToLinks: TTossMessageToLinks); export;
procedure tossscanTossMessageToLinks(const Amsg, Area, ALink: Pointer); export;
procedure tossscanSetTossToBadmail(const ATossToBadmail: TTossToBadmail); export;
procedure tossscanTossToBadmail(const Amsg: Pointer; const Reason: String); export;

{ JTAPI }

procedure JTAPIPrintStr(const S: String); export;
function ComparePasswords(const Password1, Password2: String; const Link: Pointer): Boolean; export;
procedure GetNetmailAka(var Source, Address: TAddress); export;
function GetDomainInfo(const Address: TAddress; var Domain, DomainOutbound: String; var MainZone: Longint): Boolean; export;
function NewAreaFormat: PAreaFormat; export;
procedure DestroyAreaFormat(const Format: PAreaFormat); export;
function NewAddress(const AAddress: TAddress): PAddress; export;
procedure DestroyAddress(const Address: PAddress); export;
function ParseAddressMask(Source: String; var Address: TAddress): Boolean; export;
function UnparseAddressMask(const Address: TAddress): String; export;
procedure CompileAddressMask(const AMask: String; var Mask: TAddress; const Linker: Pointer); export;
function CompareAddressMask(const Mask, Address: TAddress): Boolean; export;
procedure CompileRegExp(const AMask: String; var RegExp: Pointer; const Linker: Pointer; const Macros: Boolean); export;
procedure DestroyRegExp(const RegExp: Pointer); export;
function AddressMatchRegExp(const RegExp: Pointer; const Address: PAddress): Boolean; export;
function AreaMatchRegExp(const RegExp: Pointer; const Area: PString): Boolean; export;
function Percent(const Current, Maximum: Longint): String; export;
procedure CreateUniqueFileName(var FName: String; const Directory: String; const Extension: String); export;
function Cancelled: Boolean; export;
function Error: Boolean; export;
procedure SetError(const S: String); export;
function GetError: String; export;
procedure LockCommandLine(const Plugin: Pointer); export;
procedure Execute(const CmdLine: String; var rc: Longint; const Hide: Boolean); export;
procedure MoveFile(const ASource, ADestination: String; var rc: Longint); export;
function CreateDirectory(const ADirectory: String): Boolean; export;
procedure PushTitle; export;
procedure SetTitle(const S: String); export;
procedure PopTitle; export;
function MakeShortName(const LongName: String): String; export;
procedure LogWrite(const Symbol: Char; const Message: String); export;
procedure SetStatus(const Status: String); export;
procedure ClearStatus; export;
procedure EnqueueCommand(const Plugin: Pointer; const Command, Param: Longint; const When: TCommandWhen); export;
procedure EnqueueCommandEx(const Plugin: String; const Command, Param: Longint; const When: TCommandWhen); export;

procedure JTAPIReport(const S: String; const Log: Boolean); export;

procedure JTAPIReserved; export;
procedure JTAPIReserved2; export;

function GetCommaToken(var S: String): String; export;

function JTAPINewStr(const S: String): PString; export;
procedure JTAPIDisposeStr(const S: PString); export;

function JTAPIStreamLinker: PStreamLinker; export;

procedure MinimizeHandles; export;

function FormatTime(const Time: Longint): String; export;

function JTAPIStrNew(const Str: PChar): PChar; export;
function JTAPIStrAlloc(const S: String): PChar; export;
procedure JTAPIStrDispose(const Str: PChar); export;

function JTAPICOA: Longint; export;
function JTAPIPOA: Longint; export;

function NewAddressEx(const AZone, ANet, ANode, APoint: System.Integer): PAddress; export;

procedure RegisterMessageBaseInterface(const mbi: Pointer); export;

function JokeSwitch(const Normal, Joke: String): String; export;

procedure ReplaceMacros(var S: String); export;

procedure JTAPIPrintStrStdErr(const S: String); export;

{// API end //}

const
 EnableTitleChange      : Boolean       = True;
 EnableStatusChange     : Boolean       = True;
 EnableConsole          : Boolean       = True;
 EnableKeyboard         : Boolean       = True;

 jthmEnabled            : Boolean       = True;
 jthmStatistix          : Boolean       = False;
 jthmHeapSize           : Longint       = 3 * 1024 * 1024;

implementation
uses
     {$IFDEF VIRTUALPASCAL}
     jtHM,
     {$ENDIF}

     Strings,

     Common,
     Linker,
     Config,
     Cfg,

     ResFile,
     Plugins,
     ListEx,
     Lists,
     Dispatch,
     Compress,
     Callback,
     Restrict,
     Storage,
     Reports,
     Formats,

     Debug,

     Titles,

     oml,
     ti,

     jtMSG,
     jtRegExp,
     jtMTask,
     jtDrove,

     mb,
     mbAPI;

const
 AlreadyCancelled       : Boolean                       = False;
 ErrorString            : String                        = '';

 StatusLength           : Integer                       = 0;
 LogWritten             : Longint                       = 0;
 OldStatus              : String                        = '';

 wrapTossMessage        : TTossMessage                  = nil;
 wrapTossMessageToLinks : TTossMessageToLinks           = nil;
 wrapTossToBadmail      : TTossToBadmail                = nil;

{ JTAPI.core }

procedure coreGetMainAddress(var A: TAddress);
 begin
  Configuration.GetMainAddress(A);
 end;

procedure coreGetMainSysop(var S: String);
 begin
  Configuration.GetMainSysop(S);
 end;

function coreIsOurAddress(var AAddress: TAddress): Boolean;
 begin
  coreIsOurAddress:=Configuration.IsOurAddress(AAddress);
 end;

function coreGetOrigin: String;
 begin
  coreGetOrigin:=Configuration.GetOrigin;
 end;

function coreGetVersion: String;
 begin
  coreGetVersion:=Version;
 end;

function coreGetBuild: Longint;
 begin
  coreGetBuild:=BuildNumber;
 end;

function coreGetTitle: String;
 begin
  coreGetTitle:=Title;
 end;

function coreGetFullTitle: String;
 begin
  coreGetFullTitle:=FullTitle;
 end;

function coreGetCopyright: String;
 begin
  coreGetCopyright:=Copyright;
 end;

function coreGetTID: String;
 begin
  coreGetTID:=TID;
 end;

function coreGetPID: String;
 begin
  coreGetPID:=PID;
 end;

function coreGetTearline: String;
 begin
  coreGetTearline:=Configuration.GetTearline;
 end;

function coreGetTempAttaches: String;
 begin
  coreGetTempAttaches:=GetPString(Configuration.TempAttaches);
 end;

procedure coreDestroyKernelObject(const AObject: Pointer);
 begin
  Dispose(PObject(AObject), Done);
 end;

function coreUTC: Longint;
 begin
  coreUTC:=Configuration.UTC;
 end;

function coreGetInbound(const Index: Longint): PString;
 begin
  if Index = -1 then
   coreGetInbound:=Pointer(Configuration.Inbounds^.Count)
  else
   coreGetInbound:=Configuration.Inbounds^.At(Index);
 end;

function coreGetBadInbound: PString;
 begin
  coreGetBadInbound:=Configuration.BadInbound;
 end;

function coreGetTempInbound: PString;
 begin
  coreGetTempInbound:=Configuration.TempInbound;
 end;

function coreGetBaseInbound: PString;
 begin
  coreGetBaseInbound:=Configuration.BaseInbound;
 end;

function coreGetLocalInbound: PString;
 begin
  coreGetLocalInbound:=Configuration.LocalInbound;
 end;

procedure coreScreenHook(const Plugin: Pointer; const Add: Boolean);
 begin
  if Add then
   Configuration.ScreenHooks^.Add(Plugin)
  else
   Configuration.ScreenHooks^.Free(Plugin);
 end;

function coreAtFormat(const Index: Longint; var id: Longint; var FullName, ShortName: String): Boolean;
 var
  mbi: PMessageBaseInterface;
 begin
  mbi:=mbis^.At(Index);

  if mbi = nil then
   coreAtFormat:=False
  else
   begin
    id:=Index;

    FullName:=mbi^.FullName^;
    ShortName:=mbi^.ShortName^;

    coreAtFormat:=True;
   end;
 end;

function coreSeekFormat(const id: Longint; var Index: Longint): Boolean;
 begin
  if mbis^.At(id) = nil then
   coreSeekFormat:=False
  else
   begin
    coreSeekFormat:=True;

    Index:=id;
   end;
 end;

function corembi(const id: Longint): Pointer;
 begin
  corembi:=mbis^.At(id);
 end;

{ JTAPI.linker.v }

function linkervCreate: Pointer;
 begin
  linkervCreate:=New(PVirtualLinker, Init);
 end;

procedure linkervDestroy(const Linker: Pointer);
 begin
  Dispose(PVirtualLinker(Linker), Done);
 end;

procedure linkervResetError(const Linker: Pointer);
 begin
  PVirtualLinker(Linker)^.ResetError;
 end;

function linkervGetError(const Linker: Pointer): String;
 begin
  linkervGetError:=PVirtualLinker(Linker)^.GetError;
 end;

function linkervWasError(const Linker: Pointer): Boolean;
 begin
  linkervWasError:=PVirtualLinker(Linker)^.WasError;
 end;

{ JTAPI.linker }

function linkerParseString(const Linker: Pointer; const S: String): String;
 begin
  linkerParseString:=PLinker(Linker)^.ParseString(S);
 end;

function linkerParseStringToken(const Linker: Pointer; var S: String): String;
 begin
  linkerParseStringToken:=PLinker(Linker)^.ParseStringToken(S);
 end;

function linkerParseBoolean(const Linker: Pointer; const S: String): Boolean;
 begin
  linkerParseBoolean:=PLinker(Linker)^.ParseBoolean(S);
 end;

procedure linkerParseAreaStyle(const Linker: Pointer; const S: String; const AreaFormat: PAreaFormat);
 begin
  PLinker(Linker)^.ParseAreaStyle(S, AreaFormat);
 end;

procedure linkerParseAreaFormat(const Linker: Pointer; const S: String; const AreaFormat: PAreaFormat);
 begin
  PLinker(Linker)^.ParseAreaFormat(S, AreaFormat);
 end;

procedure linkerParseAreaPath(const Linker: Pointer; const S: String; const AreaFormat: PAreaFormat);
 begin
  PLinker(Linker)^.ParseAreaPath(S, AreaFormat);
 end;

function linkerParseSize(const Linker: Pointer; const S: String): Longint;
 begin
  linkerParseSize:=PLinker(Linker)^.ParseSize(S);
 end;

function linkerParseAreaFlags(const Linker: Pointer; const S: String): Longint;
 begin
  linkerParseAreaFlags:=PLinker(Linker)^.ParseAreaFlags(S);
 end;

function linkerParseNumber(const Linker: Pointer; const S: String): Longint;
 begin
  linkerParseNumber:=PLinker(Linker)^.ParseNumber(S);
 end;

function linkerParseWord(const Linker: Pointer; var Value: String): String;
 begin
  linkerParseWord:=PLinker(Linker)^.ParseWord(Value);
 end;

procedure linkerCreateAreaForward(const AreaName: String; const Area: PPointer; const FName: String; const Line: Longint);
 begin
  LinkersForwards^.Insert(New(PAreaForward, Init(AreaName, PPArea(Area), FName, Line)));
 end;

procedure linkerCreateLinkForward(const Address: TAddress; const Link: PPointer; const FName: String; const Line: Longint);
 begin
  LinkersForwards^.Insert(New(PLinkForward, Init(Address, PPLink(Link), FName, Line)));
 end;

procedure linkerCreateLinkAreaForward(const Address: TAddress; const AreaName: String; const LinkArea: PPointer;
                                      const FName: String; const Line: Longint);
 begin
  LinkersForwards^.Insert(New(PLinkAreaForward, Init(Address, AreaName, PPLinkArea(LinkArea), FName, Line)));
 end;

procedure linkerError(const Linker: Pointer; const S: String);
 begin
  PLinker(Linker)^.Error(S);
 end;

function linkerFName(const Linker: Pointer): String;
 begin
  linkerFName:=PLinker(Linker)^.Ex^.GetFName;
 end;

function linkerLine(const Linker: Pointer): Longint;
 begin
  linkerLine:=PLinker(Linker)^.Line;
 end;

procedure linkerExportLine(const Linker: Pointer; const S: String);
 begin
  PLinker(Linker)^.ExportLine(S);
 end;

function linkerUnparseString(const Linker: Pointer; const S: String): String;
 begin
  linkerUnparseString:=PLinker(Linker)^.UnparseString(S);
 end;

function linkerUnparseBoolean(const Linker: Pointer; const B: Boolean): String;
 begin
  linkerUnparseBoolean:=PLinker(Linker)^.UnparseBoolean(B);
 end;

function linkerUnparseAreaStyle(const Linker: Pointer; const AreaFormat: PAreaFormat): String;
 begin
  linkerUnparseAreaStyle:=PLinker(Linker)^.UnparseAreaStyle(AreaFormat);
 end;

function linkerUnparseAreaFormat(const Linker: Pointer; const AreaFormat: PAreaFormat): String;
 begin
  linkerUnparseAreaFormat:=PLinker(Linker)^.UnparseAreaFormat(AreaFormat);
 end;

function linkerUnparseAreaPath(const Linker: Pointer; const AreaFormat: PAreaFormat): String;
 begin
  linkerUnparseAreaPath:=PLinker(Linker)^.UnparseAreaPath(AreaFormat);
 end;

function linkerUnparseSize(const Linker: Pointer; const Size: Longint): String;
 begin
  linkerUnparseSize:=PLinker(Linker)^.UnparseSize(Size);
 end;

function linkerUnparseAreaFlags(const Linker: Pointer; const Flags: Longint): String;
 begin
  linkerUnparseAreaFlags:=PLinker(Linker)^.UnparseAreaFlags(Flags);
 end;

function linkerUnparseNumber(const Linker: Pointer; const Number: Longint): String;
 begin
  linkerUnparseNumber:=PLinker(Linker)^.UnparseNumber(Number);
 end;

procedure linkerRegisterAreaSectionCallback(const Plugin: Pointer);
 begin
  cbcAreaSection^.Add(Plugin);
 end;

procedure linkerRegisterLinkSectionCallback(const Plugin: Pointer);
 begin
  cbcLinkSection^.Add(Plugin);
 end;

procedure linkerParseDateTime(const Linker: Pointer; const Value: String; var DT: TDateTime);
 begin
  PLinker(Linker)^.ParseDateTime(Value, DT);
 end;

function linkerUnparseDateTime(const Linker: Pointer; var DT: TDateTime): String;
 begin
  linkerUnparseDateTime:=PLinker(Linker)^.UnparseDateTime(DT);
 end;

function linkerStub: Pointer;
 begin
  linkerStub:=StubLinker;
 end;

function linkerStubSoft: Pointer;
 begin
  linkerStubSoft:=StubSoftLinker;
 end;

{ JTAPI.link.area }

function linkareaAt(const Link: Pointer; const Index: Longint): Pointer;
 begin
  linkareaAt:=PLink(Link)^.At(Index);
 end;

function linkareaCount(const Link: Pointer): Longint;
 begin
  linkareaCount:=PLink(Link)^.Count;
 end;

function linkareaGetArea(const LinkArea: Pointer): Pointer;
 begin
  linkareaGetArea:=PLinkArea(LinkArea)^.Area;
 end;

function linkareaIsReadable(const LinkArea: Pointer): Boolean;
 begin
  linkareaIsReadable:=PLinkArea(LinkArea)^.IsReadable;
 end;

function linkareaIsWriteable(const LinkArea: Pointer): Boolean;
 begin
  linkareaIsWriteable:=PLinkArea(LinkArea)^.IsWriteable;
 end;

function linkareaIsPassive(const LinkArea: Pointer): Boolean;
 begin
  linkareaIsPassive:=PLinkArea(LinkArea)^.IsPassive;
 end;

function linkareaIsSubscribed(const LinkArea: Pointer): Boolean;
 begin
  linkareaIsSubscribed:=PLinkArea(LinkArea)^.IsSubscribed;
 end;

procedure linkareaSetReadable(const LinkArea: Pointer; const Enable: Boolean);
 begin
  PLinkArea(LinkArea)^.SetReadable(Enable);
 end;

procedure linkareaSetWriteable(const LinkArea: Pointer; const Enable: Boolean);
 begin
  PLinkArea(LinkArea)^.SetWriteable(Enable);
 end;

procedure linkareaSetPassive(const LinkArea: Pointer; const Enable: Boolean);
 begin
  PLinkArea(LinkArea)^.SetPassive(Enable);
 end;

procedure linkareaSetSubscribed(const LinkArea: Pointer; const Enable: Boolean);
 begin
  PLinkArea(LinkArea)^.SetSubscribed(Enable);
 end;

procedure linkareaReserved;
 begin
 end;

function linkareaGetOwner(const LinkArea: Pointer): Pointer;
 begin
  linkareaGetOwner:=PLinkArea(LinkArea)^.Owner;
 end;

function linkareaGetACS(const LinkArea: Pointer): String;
 begin
  linkareaGetACS:=PLinkArea(LinkArea)^.GetACS;
 end;

procedure linkareaRegisterIsReadableCallback(const Plugin: Pointer);
 begin
  cbcIsReadableCallback^.Add(Plugin);
 end;

procedure linkareaRegisterIsWriteableCallback(const Plugin: Pointer);
 begin
  cbcIsWriteableCallback^.Add(Plugin);
 end;

procedure linkareaRegisterIsPassiveCallback(const Plugin: Pointer);
 begin
  cbcIsPassiveCallback^.Add(Plugin);
 end;

procedure linkareaRegisterIsSubscribedCallback(const Plugin: Pointer);
 begin
  cbcIsSubscribedCallback^.Add(Plugin);
 end;

{ JTAPI.link }

function linkSeek(var Address: TAddress): Pointer;
 begin
  linkSeek:=Links^.Seek(Address);
 end;

function linkAt(const Index: Longint): Pointer;
 begin
  linkAt:=Links^.At(Index);
 end;

function linkCount: Longint;
 begin
  linkCount:=Links^.Count;
 end;

procedure linkSetChanged(const Flags: Longint; const Reason: String);
 begin
  Links^.Changed:=Links^.Changed or Flags or lcfChanged;

  dbgChanged('(l' + Long2Str(Flags) + ') ' + Reason);
 end;

procedure linkGetAddress(const Link: Pointer; var Address: TAddress);
 begin
  Address:=PLink(Link)^.Address;
 end;

procedure linkGetAka(const Link: Pointer; var Address: TAddress);
 begin
  Address:=PLink(Link)^.Aka;
 end;

procedure linkGetInPassword(const Link: Pointer; var S: String);
 begin
  S:=PLink(Link)^.GetPassword(lpIn, True);
 end;

procedure linkGetOutPassword(const Link: Pointer; var S: String);
 begin
  S:=PLink(Link)^.GetPassword(lpOut, True);
 end;

function linkGetArchiver(const Link: Pointer): Pointer;
 begin
  linkGetArchiver:=PLink(Link)^.Archiver;
 end;

procedure linkSetInPassword(const Link: Pointer; const S: String);
 begin
  PLink(Link)^.SetPassword(lpIn, S);
 end;

procedure linkSetOutPassword(const Link: Pointer; const S: String);
 begin
  PLink(Link)^.SetPassword(lpOut, S);
 end;

procedure linkSetArchiver(const Link, Archiver: Pointer);
 begin
  PLink(Link)^.Archiver:=Archiver;
 end;

function linkSeekArea(const Link, Area: Pointer): Pointer;
 begin
  linkSeekArea:=PLink(Link)^.SeekArea(Area);
 end;

function linkCreateLinkArea(const Link, Area: Pointer): Pointer;
 var
  LinkArea: PLinkArea;
 begin
  LinkArea:=New(PLinkArea, Init(Area, 0, Link));

  PLink(Link)^.Insert(LinkArea);

  linkCreateLinkArea:=LinkArea;
 end;

function linkSt(const Link: Pointer): Pointer;
 begin
  linkSt:=PLink(Link)^.Storage;
 end;

procedure linkGetDomainInfo(const Link: Pointer; var Domain, DomainOutbound: String; var MainZone: Longint);
 begin
  Domain:=PLink(Link)^.Domain^;

  DomainOutbound:=PLink(Link)^.DomainOutbound^;

  MainZone:=PLink(Link)^.MainZone;
 end;

function linkGetMaxBundleSize(const Link: Pointer): Longint;
 begin
  linkGetMaxBundleSize:=PLink(Link)^.GetMaxBundleSize;
 end;

function linkGetMaxPacketSize(const Link: Pointer): Longint;
 begin
  linkGetMaxPacketSize:=PLink(Link)^.GetMaxPacketSize;
 end;

procedure linkSetMaxBundleSize(const Link: Pointer; const Value: Longint);
 begin
  PLink(Link)^.MaxBundleSize:=Value;
 end;

procedure linkSetMaxPacketSize(const Link: Pointer; const Value: Longint);
 begin
  PLink(Link)^.MaxPacketSize:=Value;
 end;

function linkOML(const Link: Pointer): Pointer;
 begin
  linkOML:=PLink(Link)^.oml;
 end;

procedure linkDestroyLinkArea(const Link, LinkArea: Pointer);
 begin
  PLink(Link)^.Free(LinkArea);
 end;

function linkCloneLinkArea(const Link, LinkArea: Pointer): Pointer;
 var
  NewLinkArea: Pointer;
 begin
  NewLinkArea:=New(PLinkArea, Clone(LinkArea, Link));

  PLink(Link)^.Insert(NewLinkArea);
 end;

function linkIndexOf(const Link: Pointer): Longint;
 begin
  linkIndexOf:=Links^.IndexOf(Link);
 end;

{ TJTAPI.area }

function areaSeek(const Name: String): Pointer;
 begin
  areaSeek:=Areas^.Seek(Name);
 end;

function areaSeekNetmail: Pointer;
 begin
  areaSeekNetmail:=Configuration.Netmail;
 end;

function areaSeekBadmail: Pointer;
 begin
  areaSeekBadmail:=Configuration.Badmail;
 end;

function areaCreate(const Name: String; const Format: PAreaFormat): Pointer;
 var
  Area: PArea;
  Index: xInteger;
 begin
  { // check, maybe this area was already killed? }

  if KilledAreas^.Search(@Name, Index) then
   KilledAreas^.AtFree(Index);

  { // create the area }

  Area:=New(PArea, Init(Name));

  Area^.Format:=Format^;

  Areas^.Insert(Area);

  areaCreate:=Area;
 end;

procedure areaDestroy(const Area: Pointer);
 begin
  Areas^.Delete(Area);

  Dispose(PArea(Area), Done);
 end;

function areaAt(const Index: Longint): Pointer;
 begin
  areaAt:=Areas^.At(Index);
 end;

function areaCount: Longint;
 begin
  areaCount:=Areas^.Count;
 end;

procedure areaSetChanged(const Flags: Longint; const Reason: String);
 begin
  Areas^.Changed:=Areas^.Changed or Flags or acfChanged;

  dbgChanged('(a' + Long2Str(Flags) + ') ' + Reason);
 end;

function areaGetName(const Area: Pointer): PString;
 begin
  areaGetName:=PArea(Area)^.Name;
 end;

procedure areaSetName(const Area: Pointer; const Name: String);
 begin
  PArea(Area)^.SetName(Name);
 end;

function areaGetDesc(const Area: Pointer): PString;
 begin
  areaGetDesc:=PArea(Area)^.Desc;
 end;

procedure areaSetDesc(const Area: Pointer; const Desc: String);
 begin
  PArea(Area)^.SetDesc(Desc);
 end;

procedure areaGetFormat(const Area: Pointer; var Format: TAreaFormat);
 begin
  Format:=PArea(Area)^.Format;
 end;

procedure areaSetFormat(const Area: Pointer; var Format: TAreaFormat);
 begin
  PArea(Area)^.Format:=Format;
 end;

procedure areaGetUplink(const Area: Pointer; var Uplink: TAddress);
 begin
  Uplink:=PArea(Area)^.Uplink;
 end;

procedure areaSetUplink(const Area: Pointer; const Uplink: TAddress);
 begin
  PArea(Area)^.Uplink:=Uplink;
 end;

function areaSt(const Area: Pointer): Pointer;
 begin
  areaSt:=PArea(Area)^.Storage;
 end;

procedure areaGetAka(const Area: Pointer; var Aka: TAddress);
 begin
  PArea(Area)^.GetAka(Aka);
 end;

function areaGetBaseType(const Area: Pointer): TBaseType;
 begin
  areaGetBaseType:=PArea(Area)^.GetBaseType;
 end;

function areaLock(const Area: Pointer; var mb: Pointer; var rc: String): Boolean;
 begin
  areaLock:=PArea(Area)^.Lock(mb, rc);
 end;

procedure areaUnlock(const Area: Pointer; var mb: Pointer);
 begin
  PArea(Area)^.Unlock(mb);
 end;

function areaKill(const Area: Pointer; var rc: String): Boolean;
 begin
  areaKill:=PArea(Area)^.Kill(rc);
 end;

function areaPack(const Area: Pointer; var BeforePack, AfterPack: Longint;
  const Callback: TPackAreaCallback; const Param: Pointer): Boolean;
 begin
  areaPack:=PArea(Area)^.Pack(BeforePack, AfterPack, Callback, Param);
 end;

procedure areaRegisterNotifyAreaCreated(const Plugin: Pointer);
 begin
  cbcNotifyAreaCreated^.Add(Plugin);
 end;

procedure areaRegisterNotifyAreaChanged(const Plugin: Pointer);
 begin
  cbcNotifyAreaChanged^.Add(Plugin);
 end;

procedure areaRegisterNotifyAreaDestroyed(const Plugin: Pointer);
 begin
  cbcNotifyAreaDestroyed^.Add(Plugin);
 end;

procedure areaNotifyAreaCreated(const Area: Pointer);
 begin
  cbcNotifyAreaCreated^.Simple(jtpcanCreated, Longint(Area));
 end;

procedure areaNotifyAreaChanged(const Area: Pointer);
 begin
  cbcNotifyAreaChanged^.Simple(jtpcanChanged, Longint(Area));
 end;

procedure areaNotifyAreaDestroyed(const Area: Pointer);
 begin
  cbcNotifyAreaDestroyed^.Simple(jtpcanDestroyed, Longint(Area));
 end;

function areaIndexOf(const Area: Pointer): Longint;
 begin
  areaIndexOf:=Areas^.IndexOf(Area);
 end;

function areaKillBase(const Format: TAreaFormat; var rc: String): Boolean;
 var
  mbi: PMessageBaseInterface;
 begin
  mbi:=mbis^.At(Format.Format);

  if mbi = nil then
   begin
    areaKillBase:=False;

    rc:='mystical format';
   end
  else
   areaKillBase:=mbi^.KillBase(Format.Path, rc);
 end;

function areaIsBaseExists(const Format: TAreaFormat): Boolean;
 var
  mbi: PMessageBaseInterface;
 begin
  mbi:=mbis^.At(Format.Format);

  if mbi = nil then
   areaIsBaseExists:=False
  else
   areaIsBaseExists:=mbi^.IsBaseExists(Format.Path);
 end;

procedure areaMinimizeHandles;
 begin
  Areas^.MinimizeHandles(True);
 end;

procedure areaUsed(const Area: Pointer);
 begin
  PArea(Area)^.Storage^.IncData('Used', 1);
 end;

function areaNetmail(const Area: Pointer): Boolean;
 begin
  areaNetmail:=PArea(Area)^.Format.Style = asNetmail;
 end;

function areaPassthrough(const Area: Pointer): Boolean;
 begin
  areaPassthrough:=PArea(Area)^.Format.Format = afPassthrough;
 end;

function areambi(const Area: Pointer): Pointer;
 begin
  areambi:=PArea(Area)^.mbi;
 end;

procedure areaPackEx(const mbi: Pointer; const Path: String; var Block);
 begin
  PMessageBaseInterface(mbi)^.Pack(Path, TPackMessageBaseBlock(Block));
 end;

{ JTAPI.area.killed }

function areakilledAt(const Index: Longint): Pointer;
 begin
  areakilledAt:=KilledAreas^.At(Index);
 end;

function areakilledCount: Longint;
 begin
  areakilledCount:=KilledAreas^.Count;
 end;

function areakilledSeek(const Name: String): Pointer;
 begin
  areakilledSeek:=KilledAreas^.Seek(Name);
 end;

function areakilledCreate(const Name: String): Pointer;
 var
  Index: xInteger;
  Area: PArea;
  UDT: Longint;
  DT: TDateTime;
 begin
  if not Areas^.Search(@Name, Index) then
   begin
    GetCurrentDateTime(DT);

    DateTimeToUnixDateTime(DT, UDT);

    if KilledAreas^.Search(@Name, Index) then
     begin
      Area:=KilledAreas^.At(Index);

      Area^.KilledAt:=UDT;
     end
    else
     begin
      Area:=New(PArea, Init(Name));

      Area^.Killed:=True;
      Area^.KilledAt:=UDT;

      KilledAreas^.AtInsert(Index, Area);
     end;
   end;
 end;

procedure areakilledDestroy(const Area: Pointer);
 var
  Index: xInteger;
 begin
  Index:=KilledAreas^.IndexOf(Area);

  if Index <> -1 then
   KilledAreas^.AtFree(Index);
 end;

{ JTAPI.rests }

function restsAdd(Name: String; const Flags: Longint): Pointer;
 var
  Keyword: PRestrictionKeyword;
 begin
  if Name = '' then
   begin
    restsAdd:=nil;

    Exit;
   end;

  StUpcaseEx(Name);

  Keyword:=restsSearchKeyword(Name);

  if (Keyword = nil) and (Flags and rsIsExists = 0) then
   begin
    Keyword:=New(PRestrictionKeyword, Init(Name, Flags and not rsStorage, nil));

    RestrictionKeywords^.Insert(Keyword);
   end;

  restsAdd:=Keyword;
 end;

function restsAddValueParser(Name: String; const Flags: Longint; const ValueParser: TRestrictionValueParser): Pointer;
 var
  Keyword: PRestrictionKeyword;
 begin
  if Name = '' then
   begin
    restsAddValueParser:=nil;

    Exit;
   end;

  StUpcaseEx(Name);

  Keyword:=restsSearchKeyword(Name);

  if (Keyword = nil) and (Flags and rsIsExists = 0) then
   begin
    Keyword:=New(PRestrictionKeyword, Init(Name, Flags, ValueParser));

    RestrictionKeywords^.Insert(Keyword);
   end;

  restsAddValueParser:=Keyword;
 end;

function restsCheck(const Restriction: Pointer; const Link: PAddress; const Area: PString): Boolean;
 var
  Keyword: PRestrictionKeyword absolute Restriction;
  {$IFDEF DEBUGRESTCHECK}
  Ok: Boolean;
  {$ENDIF}
 function CheckKeyword(const Restriction: PRestriction): Boolean; far;
  var
   Data: PRestrictionKeywordData;
  begin
   CheckKeyword:=False;

   if Restriction^.Applicable(Link, Area) then
    begin
     Data:=Restriction^.SeekKeywordData(Keyword);

     if Data <> nil then
      begin
       {$IFDEF DEBUGRESTCHECK}
       Ok:=not Data^.Minus;
       {$ELSE}
       restsCheck:=not Data^.Minus;
       {$ENDIF}

       CheckKeyword:=True;
      end;
    end;
  end;
 var
  S: String;
 begin
  if (Keyword = nil) or ((Link = nil) and (Area = nil)) or (not Keyword^.IsBoolean) then
   begin
    restsCheck:=False;

    Exit;
   end;

  {$IFDEF DEBUGRESTCHECK}
  if Link = nil then
   S:='link=nil'
  else
   S:='link=' + AddressToStrEx(Link^);

  if Area = nil then
   S:=S + ' area=nil'
  else
   S:=S + ' area=' + Area^;

  Ok:=False;

  Restrictions^.LastThat(@CheckKeyword);

  if Ok then
   S:=S + ' -> TRUE'
  else
   S:=S + ' -> FALSE';

  LogWrite('~', 'restsCheck ' + Keyword^.Name^ + ', ' + S);
  {$ELSE}
  restsCheck:=False;

  Restrictions^.LastThat(@CheckKeyword);
  {$ENDIF}
 end;

procedure restsGetValue(const Restriction: Pointer; const Link: PAddress; const Area: PString; var Target: String);
 var
  Keyword: PRestrictionKeyword absolute Restriction;
  Skip: Longint;
 function CheckKeyword(const Restriction: PRestriction): Boolean; far;
  var
   Data: PRestrictionKeywordData;
  begin
   CheckKeyword:=False;

   if Restriction^.Applicable(Link, Area) then
    begin
     Data:=Restriction^.SeekKeywordData(Keyword);

     if Data <> nil then
      if Data^.Minus then
       Inc(Skip)
      else
       if Skip <> 0 then
        Dec(Skip)
       else
        begin
         GetPStringEx(Data^.Value, Target);

         CheckKeyword:=True;
        end;
    end;
  end;
 {$IFDEF DEBUGRESTCHECK}
 var
  S: String;
 {$ENDIF}
 begin
  Target:='';

  if (Keyword = nil) or ((Link = nil) and (Area = nil)) or (not Keyword^.IsString) then
   Exit;

  {$IFDEF DEBUGRESTCHECK}
  if Link = nil then
   S:='link=nil'
  else
   S:='link=' + AddressToStrEx(Link^);

  if Area = nil then
   S:=S + ' area=nil'
  else
   S:=S + ' area=' + Area^;

  LogWrite('~', 'restsGetValue ' + Keyword^.Name^ + ', ' + S);
  {$ENDIF}

  Skip:=0;

  Restrictions^.LastThat(@CheckKeyword);

  {$IFDEF DEBUGRESTCHECK}
  LogWrite('~', 'restsGetValue ' + Keyword^.Name^ + ': "' + Target + '"');
  {$ENDIF}
 end;

procedure restsCallback(const Restriction: Pointer; const Link: PAddress; const Area: PString;
  const Callback: TRestrictionCallback; const Param: Pointer);
 var
  Keyword: PRestrictionKeyword absolute Restriction;
  Skip: Longint;
 function CheckKeyword(const Restriction: PRestriction): Boolean; far;
  var
   Data: PRestrictionKeywordData;
  begin
   CheckKeyword:=False;

   if Restriction^.Applicable(Link, Area) then
    begin
     Data:=Restriction^.SeekKeywordData(Keyword);

     if Data <> nil then
      if Data^.Minus then
       Inc(Skip)
      else
       if Skip <> 0 then
        Dec(Skip)
       else
        CheckKeyword:=Callback(Data^.Storage, Param, Data^.Value^);
    end;
  end;
 begin
  if (Keyword = nil) or ((Link = nil) and (Area = nil)) or (not Keyword^.IsString) or (@Callback = nil) then
   Exit;

  Skip:=0;

  Restrictions^.FirstThat(@CheckKeyword);
 end;

procedure restsGetst(const Restriction: Pointer; const Link: PAddress; const Area: PString; var st: Pointer);
 var
  Keyword: PRestrictionKeyword absolute Restriction;
  Skip: Longint;
 function CheckKeyword(const Restriction: PRestriction): Boolean; far;
  var
   Data: PRestrictionKeywordData;
  begin
   CheckKeyword:=False;

   if Restriction^.Applicable(Link, Area) then
    begin
     Data:=Restriction^.SeekKeywordData(Keyword);

     if Data <> nil then
      if Data^.Minus then
       Inc(Skip)
      else
       if Skip <> 0 then
        Dec(Skip)
       else
        begin
         st:=Data^.Storage;

         CheckKeyword:=True;
        end;
    end;
  end;
 {$IFDEF DEBUGRESTCHECK}
 var
  S: String;
 {$ENDIF}
 begin
  if (Keyword = nil) or ((Link = nil) and (Area = nil)) or (not Keyword^.IsString) or (Keyword^.Flags and rsStorage = 0) then
   Exit;

  Skip:=0;

  st:=nil;

  {$IFDEF DEBUGRESTCHECK}
  if Link = nil then
   S:='link=nil'
  else
   S:='link=' + AddressToStrEx(Link^);

  if Area = nil then
   S:=S + ' area=nil'
  else
   S:=S + ' area=' + Area^;

  LogWrite('~', 'restsGetst ' + Keyword^.Name^ + ', ' + S);
  {$ENDIF}

  Restrictions^.LastThat(@CheckKeyword);

  {$IFDEF DEBUGRESTCHECK}
  LogWrite('~', 'restsGetst ' + Keyword^.Name^ + ': ' + HexPtr(st));
  {$ENDIF}
 end;

function restsGetUsed(const Restriction: Pointer): Longint;
 begin
  restsGetUsed:=PRestrictionKeyword(Restriction)^.Used;
 end;

{ JTAPI.arc }

function arcSeek(const Name: String): Pointer;
 begin
  arcSeek:=Archivers^.Lookup(Name);
 end;

function arcIdentify(const FName: String): Pointer;
 var
  Stream: PStream;
 begin
  Stream:=New(PDosStream, Init(FName, stOpenRead));

  if Stream^.Status = stOk then
   arcIdentify:=Archivers^.Identify(Stream)
  else
   arcIdentify:=nil;

  Dispose(Stream, Done);
 end;

function arcCount: Longint;
 begin
  arcCount:=Archivers^.Count;
 end;

function arcAt(const Index: Longint): Pointer;
 begin
  arcAt:=Archivers^.At(Index);
 end;

function arcGetName(const Archiver: Pointer): String;
 begin
  arcGetName:=PArchiver(Archiver)^.Name^;
 end;

function arcGetAdd(const Archiver: Pointer): String;
 begin
  arcGetAdd:=GetPString(PArchiver(Archiver)^.Add);
 end;

function arcGetExtract(const Archiver: Pointer): String;
 begin
  arcGetExtract:=GetPString(PArchiver(Archiver)^.Extract);
 end;

function arcQuiet: Boolean;
 begin
  arcQuiet:=Configuration.Quiet;
 end;

{ JTAPI.list.ex }

function listexCreate(const AFlags: Longint): Pointer;
 begin
  listexCreate:=New(PListEx, Init(AFlags));
 end;

function listexClone(const Source: Pointer): Pointer;
 begin
  listexClone:=New(PListEx, Clone(Source));
 end;

procedure listexDestroy(const ListEx: Pointer);
 begin
  Dispose(PListEx(ListEx), Done);
 end;

function listexAt(const ListEx: Pointer; const Index: Longint): PString;
 var
  Item: PListExItem;
 begin
  Item:=PListEx(ListEx)^.At(Index);

  if Item = nil then
   listexAt:=nil
  else
   listexAt:=Item^.Value;
 end;

function listexCount(const ListEx: Pointer): Longint;
 begin
  listexCount:=PListEx(ListEx)^.Count;
 end;

function listexAdd(const ListEx: Pointer; const Mask: String): Boolean;
 begin
  listexAdd:=PListEx(ListEx)^.Add(Mask);
 end;

function listexAddRegExp(const ListEx: Pointer; const Mask: String; const RegExp: Pointer): Boolean;
 begin
  listexAddRegExp:=PListEx(ListEx)^.AddRegExp(Mask, RegExp);
 end;

function listexAddWildcard(const ListEx: Pointer; const Wildcard: String): Boolean;
 begin
  listexAddWildcard:=PListEx(ListEx)^.AddWildcard(Wildcard);
 end;

procedure listexOptimize(const ListEx: Pointer);
 begin
  PListEx(ListEx)^.Optimize;
 end;

function listexGetError(const ListEx: Pointer): String;
 begin
  listexGetError:=PListEx(ListEx)^.GetError;
 end;

function listexCheck(const ListEx: Pointer; const Value: String): Boolean;
 begin
  listexCheck:=PListEx(ListEx)^.Check(Value);
 end;

function listexCheckPChar(const ListEx: Pointer; const Value: PChar): Boolean;
 begin
  listexCheckPChar:=PListEx(ListEx)^.CheckPChar(Value);
 end;

{ JTAPI.list }

function listExportList: Pointer;
 begin
  listExportList:=ExportList;
 end;

function listImportList: Pointer;
 begin
  listImportList:=ImportList;
 end;

procedure listAdd(const List: Pointer; const S: String);
 begin
  PList(List)^.Add(S);
 end;

procedure listRemove(const List: Pointer; const S: String);
 begin
  PList(List)^.Remove(S);
 end;

function listCount(const List: Pointer): Longint;
 begin
  listCount:=PList(List)^.Count;
 end;

function listAt(const List: Pointer; const Index: Longint): String;
 var
  Item: PString;
 begin
  Item:=PList(List)^.At(Index);

  if Item = nil then
   listAt:=''
  else
   listAt:=Item^;
 end;

procedure listFlush(const List: Pointer);
 begin
  PList(List)^.Flush;
 end;

{ JTAPI.stuff }

{ JTAPI.plugs }

function plugsSeek(const Name: String): Pointer;
 begin
  plugsSeek:=pSeek(Name);
 end;

function plugsCount: Longint;
 begin
  plugsCount:=PluginsPool^.Count;
 end;

function plugsAt(const Index: Longint): Pointer;
 begin
  plugsAt:=PluginsPool^.At(Index);
 end;

procedure plugsGetInformation(const Plugin: Pointer; var Information: TPluginInformation);
 begin
  Information:=PPlugin(Plugin)^.PluginInformation;
 end;

procedure plugsGetPluginFName(const Plugin: Pointer; var FName: String);
 begin
  GetPStringEx(PPlugin(Plugin)^.FName, FName);
 end;

procedure plugsGetPluginHandleCmdlineSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleCmdlineSwitch);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginHandleCmdlineSwitch;
 end;

procedure plugsGetPluginHandleCommand(const Plugin: Pointer; var EntryPoint: TPluginHandleCommand);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginHandleCommand;
 end;

procedure plugsGetPluginHandleConfigSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleConfigSwitch);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginHandleConfigSwitch;
 end;

procedure plugsGetPluginShowHelp(const Plugin: Pointer; var EntryPoint: TPluginShowHelp);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginShowHelp;
 end;

procedure plugsGetPluginHandleAreaSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleAreaSwitch);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginHandleAreaSwitch;
 end;

procedure plugsGetPluginHandleLinkSwitch(const Plugin: Pointer; var EntryPoint: TPluginHandleLinkSwitch);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginHandleLinkSwitch;
 end;

procedure plugsGetPluginExportAreaSwitches(const Plugin: Pointer; var EntryPoint: TPluginExportAreaSwitches);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginExportAreaSwitches;
 end;

procedure plugsGetPluginExportLinkSwitches(const Plugin: Pointer; var EntryPoint: TPluginExportLinkSwitches);
 begin
  EntryPoint:=PPlugin(Plugin)^.PluginExportLinkSwitches;
 end;

function plugsSt(const Plugin: Pointer): Pointer;
 begin
  plugsSt:=PPlugin(Plugin)^.Storage;
 end;

function plugsGetPluginName(const Plugin: Pointer): PString;
 begin
  plugsGetPluginName:=@PPlugin(Plugin)^.PluginInformation.Name;
 end;

{ JTAPI.msg }

function msgGetFromName(const msg: Pointer): PString;
 begin
  msgGetFromName:=PMessage(msg)^.FromName;
 end;

function msgGetToName(const msg: Pointer): PString;
 begin
  msgGetToName:=PMessage(msg)^.ToName;
 end;

function msgGetSubject(const msg: Pointer): PString;
 begin
  msgGetSubject:=PMessage(msg)^.Subject;
 end;

function msgGetArea(const msg: Pointer): PString;
 begin
  msgGetArea:=PMessage(msg)^.Area;
 end;

function msgGetAttributes(const msg: Pointer): Longint;
 begin
  msgGetAttributes:=PMessage(msg)^.Attributes;
 end;

function msgGetText(const msg: Pointer): Pointer;
 begin
  msgGetText:=PMessage(msg)^.Text;
 end;

procedure msgGetWritten(const msg: Pointer; var Written: TDateTime);
 begin
  Written:=PMessage(msg)^.Written;
 end;

procedure msgGetArrived(const msg: Pointer; var Arrived: TDateTime);
 begin
  Arrived:=PMessage(msg)^.Arrived;
 end;

procedure msgSetFromName(const msg: Pointer; const Value: String);
 begin
  with PMessage(msg)^ do
   begin
    DisposeStr(FromName);

    FromName:=NewStr(Value);
   end;
 end;

procedure msgSetToName(const msg: Pointer; const Value: String);
 begin
  with PMessage(msg)^ do
   begin
    DisposeStr(ToName);

    ToName:=NewStr(Value);
   end;
 end;

procedure msgSetSubject(const msg: Pointer; const Value: String);
 begin
  with PMessage(msg)^ do
   begin
    DisposeStr(Subject);

    Subject:=NewStr(Value);
   end;
 end;

procedure msgSetArea(const msg: Pointer; const Value: String);
 begin
  with PMessage(msg)^ do
   begin
    DisposeStr(Area);

    Area:=NewStr(Value);
   end;
 end;

procedure msgSetAttributes(const msg: Pointer; const Attributes: Longint);
 begin
  PMessage(msg)^.Attributes:=Attributes;
 end;

procedure msgSetWritten(const msg: Pointer; const Written: TDateTime);
 begin
  PMessage(msg)^.Written:=Written;
 end;

procedure msgSetArrived(const msg: Pointer; const Arrived: TDateTime);
 begin
  PMessage(msg)^.Arrived:=Arrived;
 end;

function msgGetGlobal(const msg: Pointer): Longint;
 begin
  msgGetGlobal:=PMessage(msg)^.Global;
 end;

function msgSt(const msg: Pointer): Pointer;
 begin
  msgst:=PMessage(msg)^.Storage;
 end;

function msgCreate: Pointer;
 begin
  msgCreate:=New(PMessage, Init);
 end;

function msgClone(const Amsg: Pointer; const Flags: Longint): Pointer;
 begin
  msgClone:=New(PMessage, Clone(Amsg, Flags));
 end;

procedure msgDestroy(const msg: Pointer);
 begin
  Dispose(PMessage(msg), Done);
 end;

function msgCreateParser(const msg: Pointer; const Netmail: Boolean): Pointer;
 begin
  msgCreateParser:=PMessage(msg)^.CreateParser(Netmail);
 end;

procedure msgDestroyParser(const p: Pointer);
 begin
  Dispose(PStreamParser(p), Done);
 end;

procedure msgAdd(const msg: Pointer; const S: String);
 begin
  PMessage(msg)^.Add(S);
 end;

function msgSize(const msg: Pointer): Longint;
 begin
  msgSize:=PMessage(msg)^.Size;
 end;

procedure msgAddHeader(const msg: Pointer; const S: String);
 begin
  PMessage(msg)^.AddHeader(S);
 end;

procedure msgAddAfterKludges(const msg: Pointer; const S: String);
 begin
  PMessage(msg)^.AddAfterKludges(S);
 end;

procedure msgSetGlobal(const msg: Pointer; const AGlobal: Longint);
 begin
  PMessage(msg)^.Global:=AGlobal;
 end;

procedure msgAddRaw(const msg: Pointer; const S: String);
 begin
  PMessage(msg)^.AddRaw(S);
 end;

{ JTAPI.msg.p }

function msgpCreate(const Stream: Pointer; const Netmail: Boolean): Pointer;
 begin
  msgpCreate:=New(PStreamParser, Init(Stream, Netmail));
 end;

procedure msgpDestroy(const p: Pointer);
 begin
  Dispose(PStreamParser(p), Done);
 end;

procedure msgpGetStringPChar(const p: Pointer; const Line: PChar; const MaxLen: xInteger);
 begin
  PStreamParser(p)^.GetStringPChar(Line, MaxLen);
 end;

function msgpGetStringPCharEx(const p: Pointer): PChar;
 begin
  msgpGetStringPCharEx:=PStreamParser(p)^.GetStringPCharEx;
 end;

procedure msgpGetString(const p: Pointer; var Line: String);
 begin
  PStreamParser(p)^.GetString(Line);
 end;

procedure msgpPutStringPChar(const p: Pointer; const Line: PChar);
 begin
  PStreamParser(p)^.PutStringPChar(Line);
 end;

procedure msgpPutString(const p: Pointer; const Line: String);
 begin
  PStreamParser(p)^.PutString(Line);
 end;

function msgpGetTextPos(const p: Pointer): Longint;
 begin
  msgpGetTextPos:=PStreamParser(p)^.GetTextPos;
 end;

function msgpGetTextSize(const p: Pointer): Longint;
 begin
  msgpGetTextSize:=PStreamParser(p)^.GetTextSize;
 end;

procedure msgpSetTextPos(const p: Pointer; const NewPos: Longint);
 begin
  PStreamParser(p)^.SetTextPos(NewPos);
 end;

function msgpEndOfMessage(const p: Pointer): Boolean;
 begin
  msgpEndOfMessage:=PStreamParser(p)^.EndOfMessage;
 end;

procedure msgpTruncateText(const p: Pointer);
 begin
  PStreamParser(p)^.TruncateText;
 end;

procedure msgpGetFromAddress(const p: Pointer; var Address: TAddress);
 begin
  PStreamParser(p)^.GetFromAddress(Address);
 end;

procedure msgpGetToAddress(const p: Pointer; var Address: TAddress);
 begin
  PStreamParser(p)^.GetToAddress(Address);
 end;

procedure msgpGetFromAndToAddress(const p: Pointer; var FromAddress, ToAddress: TAddress);
 begin
  PStreamParser(p)^.GetFromAndToAddress(FromAddress, ToAddress);
 end;

procedure msgpSetFromAddress(const p: Pointer; var Address: TAddress; const FreshMSGID: Boolean);
 begin
  PStreamParser(p)^.SetFromAddress(Address, FreshMSGID);
 end;

procedure msgpSetToAddress(const p: Pointer; var Address: TAddress);
 begin
  PStreamParser(p)^.SetToAddress(Address);
 end;

procedure msgpSetFromAndToAddress(const p: Pointer; var FromAddress, ToAddress: TAddress; const FreshMSGID: Boolean);
 begin
  PStreamParser(p)^.SetFromAndToAddress(FromAddress, ToAddress, FreshMSGID);
 end;

procedure msgpCheckFromAddress(const p: Pointer; const S: String; var Address: TAddress);
 var
  Temp: String;
 begin
  PStreamParser(p)^.CheckFromAddress(S, Address, Temp);
 end;

procedure msgpCheckToAddress(const p: Pointer; const S: String; var Address: TAddress);
 begin
  PStreamParser(p)^.CheckToAddress(S, Address);
 end;

function msgpGetKludgePChar(const p: Pointer; const Name, Destination: PChar; const MaxLen: Word): Boolean;
 begin
  msgpGetKludgePChar:=PStreamParser(p)^.GetKludgePChar(Name, Destination, MaxLen);
 end;

function msgpGetKludge(const p: Pointer; const Name: String; var Destination: String): Boolean;
 begin
  msgpGetKludge:=PStreamParser(p)^.GetKludge(Name, Destination);
 end;

procedure msgpSetKludgePChar(const p: Pointer; const Name, Value: PChar);
 begin
  PStreamParser(p)^.SetKludgePChar(Name, Value);
 end;

procedure msgpSetKludge(const p: Pointer; const Name, Value: String);
 begin
  PStreamParser(p)^.SetKludge(Name, Value);
 end;

procedure msgpDeleteKludgePChar(const p: Pointer; const Name: PChar);
 begin
  PStreamParser(p)^.DeleteKludgePChar(Name);
 end;

procedure msgpDeleteKludge(const p: Pointer; const Name: String);
 begin
  PStreamParser(p)^.DeleteKludge(Name);
 end;

procedure msgpAddKludgePChar(const p: Pointer; const Value: PChar);
 begin
  PStreamParser(p)^.AddKludgePChar(Value);
 end;

procedure msgpAddKludge(const p: Pointer; const Value: String);
 begin
  PStreamParser(p)^.AddKludge(Value);
 end;

function msgpAfterLastKludge(const p: Pointer): Longint;
 begin
  msgpAfterLastKludge:=PStreamParser(p)^.AfterLastKludge;
 end;

procedure msgpReadText(const p: Pointer; var Buffer; const Size: Longint);
 begin
  PStreamParser(p)^.ReadText(Buffer, Size);
 end;

procedure msgpWriteText(const p: Pointer; var Buffer; const Size: Longint);
 begin
  PStreamParser(p)^.WriteText(Buffer, Size);
 end;

procedure msgpPutTearline(const p: Pointer);
 begin
  PStreamParser(p)^.PutString(Copy(Configuration.GetTearline, 1, 79));
 end;

procedure msgpPutOrigin(const p: Pointer; const Address: TAddress);
 var
  S: String;
 begin
  S:=Concat(' * Origin:  (', AddressToStrEx(Address), ')');

  System.Insert(Copy(Configuration.GetOrigin, 1, 79 - Length(S)), S, 12);

  PStreamParser(p)^.PutString(S);
 end;

function msgpGetPChar(const p: Pointer): PChar;
 begin
  msgpGetPChar:=PStreamParser(p)^.GetPChar;
 end;

function msgpCreateEx(const Stream: Pointer; const Netmail: Boolean; const StreamLinker: PStreamLinker;
  const DestroyStream: Boolean): Pointer;
 var
  Thunk: PStreamThunk;
 begin
  Thunk:=New(PStreamThunk, Init(Stream, StreamLinker, DestroyStream));

  msgpCreateEx:=New(PStreamParser, InitEx(Thunk, True, Netmail));
 end;

{ JTAPI.msg.ti.seenby }

function msgtiseenbyCreate: Pointer;
 begin
  msgtiseenbyCreate:=New(PSeenby, Init($10, $10));
 end;

function msgtiseenbyClone(const seenby: Pointer): Pointer;
 begin
  msgtiseenbyClone:=New(PSeenby, Clone(seenby));
 end;

procedure msgtiseenbyDestroy(const seenby: Pointer);
 begin
  Dispose(PSeenby(seenby), Done);
 end;

function msgtiseenbyAt(const seenby: Pointer; const Index: Longint): PTechInfo;
 begin
  msgtiseenbyAt:=PSeenby(seenby)^.At(Index);
 end;

function msgtiseenbyCount(const seenby: Pointer): Longint;
 begin
  msgtiseenbyCount:=PSeenby(seenby)^.Count;
 end;

function msgtiseenbySearch(const seenby: Pointer; const TechInfo: TTechInfo; var Index: xInteger): PTechInfo;
 begin
  if PSeenby(seenby)^.Search(@TechInfo, Index) then
   msgtiseenbySearch:=PSeenby(seenby)^.At(Index)
  else
   msgtiseenbySearch:=nil;
 end;

procedure msgtiseenbyInsert(const seenby: Pointer; const TechInfo: PTechInfo);
 begin
  PSeenby(seenby)^.Insert(TechInfo);
 end;

procedure msgtiseenbyFree(const seenby: Pointer; const Index: Longint);
 begin
  PSeenby(seenby)^.AtFree(Index);
 end;

procedure msgtiseenbyFreeAll(const seenby: Pointer);
 begin
  PSeenby(seenby)^.FreeAll;
 end;

{ JTAPI.msg.ti.path }

function msgtipathCreate: Pointer;
 begin
  msgtipathCreate:=New(PPath, Init($10, $10));
 end;

function msgtipathClone(const path: Pointer): Pointer;
 begin
  msgtipathClone:=New(PPath, Clone(path));
 end;

procedure msgtipathDestroy(const path: Pointer);
 begin
  Dispose(PPath(path), Done);
 end;

function msgtipathAt(const path: Pointer; const Index: Longint): PTechInfo;
 begin
  msgtipathAt:=PPath(path)^.At(Index);
 end;

function msgtipathCount(const path: Pointer): Longint;
 begin
  msgtipathCount:=PPath(path)^.Count;
 end;

function msgtipathSearch(const path: Pointer; const TechInfo: TTechInfo; var Index: xInteger): PTechInfo;
 function Perform(const TI: PTechInfo): Boolean; far;
  begin
   Perform:=(TI^.Net = TechInfo.Net) and (TI^.Node = TechInfo.Node);
  end;
 var
  TI: PTechInfo;
 begin
  TI:=PPath(path)^.FirstThat(@Perform);

  if TI <> nil then
   Index:=PPath(path)^.IndexOf(TI)
  else
   Index:=PPath(path)^.Count;

  msgtiPathSearch:=TI;
 end;

procedure msgtipathInsert(const path: Pointer; const Index: Longint; const TechInfo: PTechInfo);
 begin
  PPath(path)^.AtInsert(Index, TechInfo);
 end;

procedure msgtipathDelete(const path: Pointer; const Index: Longint);
 begin
  PPath(path)^.AtDelete(Index);
 end;

procedure msgtipathFree(const path: Pointer; const Index: Longint);
 begin
  PPath(path)^.AtFree(Index);
 end;

procedure msgtipathFreeAll(const path: Pointer);
 begin
  PPath(path)^.FreeAll;
 end;

{ JTAPI.msg.ti }

function msgtiCreate(const ATechInfo: TTechInfo): PTechInfo;
 var
  TechInfo: PTechInfo;
 begin
  New(TechInfo);

  TechInfo^:=ATechInfo;

  msgtiCreate:=TechInfo;
 end;

function msgtiCreateEx(const Net, Node: System.Integer): PTechInfo;
 var
  TechInfo: PTechInfo;
 begin
  New(TechInfo);

  TechInfo^.Net:=Net;
  TechInfo^.Node:=Node;

  msgtiCreateEx:=TechInfo;
 end;

function msgtiParse(S: String; var rc: String): PTechInfo;
 var
  Net, Node: System.Integer;
  Divider: Byte;
  Part: String;
 begin
  msgtiParse:=nil;

  Divider:=Pos('/', S);

  if Divider = 0 then
   rc:='expected "/"'
  else
   begin
    Part:=Copy(S, 1, Divider - 1);

    if not Str2Integer(Part, Net) then
     rc:='unable to parse net number "' + Part + '"'
    else
     begin
      Part:=Copy(S, Divider + 1, 255);

      if not Str2Integer(Part, Node) then
       rc:='unable to parse node number "' + Part + '"'
      else
       msgtiParse:=msgtiCreateEx(Net, Node);
     end;
   end;
 end;

procedure msgtiDestroy(const TechInfo: PTechInfo);
 begin
  Dispose(TechInfo);
 end;

procedure msgtiPickupTechInfo(const msg: Pointer);
 begin
  PickupTechInfo(msg);
 end;

procedure msgtiDropTechInfo(const msg: Pointer);
 begin
  DropTechInfo(msg);
 end;

procedure msgtiDoTechInfo(const Link, Area, msg: Pointer; const FromAddress: PAddress);
 begin
  DoTechInfo(Link, Area, msg, FromAddress);
 end;

{ JTAPI.om }

function omRegister(const Name: String; const Plugin: Pointer): Pointer;
 begin
  omRegister:=OutboundModes^.Register(Name, Plugin);
 end;

function omGetName(const om: Pointer): String;
 begin
  omGetName:=POutboundMode(om)^.Name^;
 end;

function omSt(const om: Pointer): Pointer;
 begin
  omSt:=POutboundMode(om)^.Storage;
 end;

function omCount: Longint;
 begin
  omCount:=OutboundModes^.Count;
 end;

function omAt(const Index: Longint): Pointer;
 begin
  omAt:=OutboundModes^.At(Index);
 end;

function omGetPlugin(const om: Pointer): Pointer;
 begin
  omGetPlugin:=POutboundMode(om)^.Plugin;
 end;

{ JTAPI.om.l }

function omlCreate(const id: String; var rc: String): Pointer;
 begin
  omlCreate:=New(POutboundModeLink, Init(id, rc));
 end;

procedure omlDestroy(const oml: Pointer);
 begin
  Dispose(POutboundModeLink(oml), Done);
 end;

function omlOM(const oml: Pointer): Pointer;
 begin
  omlOM:=POutboundModeLink(oml)^.om;
 end;

function omlID(const oml: Pointer): String;
 begin
  omlID:=POutboundModeLink(oml)^.id^;
 end;

function omlSt(const oml: Pointer): Pointer;
 begin
  omlSt:=POutboundModeLink(oml)^.Storage;
 end;

function omlCreateSession(const oml: Pointer; const FromAddress, ToAddress: TAddress; const Password: String): Pointer;
 begin
  omlCreateSession:=POutboundModeLink(oml)^.CreateSession(FromAddress, ToAddress, Password);
 end;

function omlHash(const oml: Pointer): System.Integer;
 begin
  omlHash:=POutboundModeLink(oml)^.Hash;
 end;

function omlSeekByHash(const Hash: System.Integer): Pointer;
 var
  Index: xInteger;
 begin
  if OutboundModeLinks^.Search(Pointer(Hash), Index) then
   omlSeekByHash:=OutboundModeLinks^.At(Index)
  else
   omlSeekByHash:=nil;
 end;

{ JTAPI.om.s }

function omsCreate(const oml: Pointer; const FromAddress, ToAddress: TAddress; const Password: String): Pointer;
 begin
  omsCreate:=New(POutboundModeSession, Init(oml, FromAddress, ToAddress, Password));
 end;

procedure omsDestroy(const oms: Pointer);
 begin
  Dispose(POutboundModeSession(oms), Done);
 end;

function omsGetBusy(const oms: Pointer): Boolean;
 begin
  omsGetBusy:=POutboundModeSession(oms)^.GetBusy;
 end;

function omsSetBusy(const oms: Pointer; const Busy: Boolean): Boolean;
 begin
  omsSetBusy:=POutboundModeSession(oms)^.SetBusy(Busy);
 end;

function omsExportMessage(const oms: Pointer; const msg: Pointer): Boolean;
 begin
  omsExportMessage:=POutboundModeSession(oms)^.ExportMessage(msg);
 end;

{ JTAPI.st }

function stCreate: Pointer;
 begin
  stCreate:=New(PStorage, Init($0, $10));
 end;

function stClone(const st: Pointer): Pointer;
 begin
  stClone:=New(PStorage, Clone(st));
 end;

procedure stDestroy(const st: Pointer);
 begin
  Dispose(PStorage(st), Done);
 end;

procedure stAdd(const st: Pointer; const Name: String; const Data: Pointer; const Service: TStorageService);
 begin
  PStorage(st)^.Add(Name, Data, Service);
 end;

procedure stRemove(const st: Pointer; const Name: String);
 begin
  PStorage(st)^.Remove(Name);
 end;

function stGet(const st: Pointer; const Name: String): Pointer;
 begin
  stGet:=PStorage(st)^.GetData(Name);
 end;

procedure stAddCallback(const st: Pointer; const Name: String; const Plugin: Pointer);
 var
  cbc: PCallbacks;
 begin
  cbc:=PStorage(st)^.GetData(Name);

  if cbc = nil then
   begin
    cbc:=New(PCallbacks, Init(Name));

    PStorage(st)^.Add(Name, cbc, svcstCallbacks);
   end;

  if @PPlugin(Plugin)^.PluginHandleCommand <> nil then
   if cbc^.IndexOf(Plugin) = -1 then
    cbc^.Insert(Plugin);
 end;

procedure stInc(const st: Pointer; const Name: String; const IncDelta: Longint);
 begin
  PStorage(st)^.IncData(Name, IncDelta);
 end;

function stglobalst: Pointer;
 begin
  stglobalst:=GlobalStorage;
 end;

{ JTAPI.svc }

function svcStString(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  S: PString absolute Data;
 begin
  case Action of
   saDestroy: DisposeStr(S);
   saClone:
    if Data = nil then
     svcStString:=nil
    else
     svcStString:=NewStr(S^);
   saInfo:
    if S = nil then
     svcStString:=NewStr('nil string')
    else
     svcStString:=NewStr('string: "' + S^ + '"');
  end;
 end;

function svcStAddress(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  A: PAddress absolute Data;
 begin
  case Action of
   saDestroy: Dispose(A);
   saClone: svcStAddress:=NewAddress(A^);
   saInfo: svcStAddress:=NewStr('address ' + AddressToStr(A^));
  end;
 end;

function svcStListEx(const Action: TStorageAction; const Data: Pointer): Pointer;
 begin
  case Action of
   saDestroy: jt.list.ex.Destroy(Data);
   saClone: svcStListEx:=nil;
   saInfo: svcStListEx:=NewStr('listex');
  end;
 end;

function svcStAreaFormat(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  AF: PAreaFormat absolute Data;
  NewData: PAreaFormat;
 begin
  case Action of
   saDestroy: Dispose(AF);
   saClone:
    begin
     New(NewData);

     NewData^:=AF^;

     svcStAreaFormat:=NewData;
    end;
   saInfo: svcStAreaFormat:=NewStr('areaformat: style=' + Long2Str(AF^.Style) + ', format=' + Long2Str(AF^.Format) +
           ', path="' + AF^.Path + '"');
  end;
 end;

function svcStPath(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  P: PPath absolute Data;
 begin
  case Action of
   saDestroy: Dispose(P, Done);
   saClone: svcStPath:=New(PPath, Clone(Data));
   saInfo: svcStPath:=NewStr('path');
  end;
 end;

function svcStSeenby(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  S: PSeenby absolute Data;
 begin
  case Action of
   saDestroy: Dispose(S, Done);
   saClone: svcStSeenby:=New(PSeenby, Clone(Data));
   saInfo: svcStSeenby:=NewStr('seenby');
  end;
 end;

function svcStCallbacks(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  C: PCallbacks absolute Data;
 begin
  case Action of
   saDestroy: Dispose(C, Done);
   saClone: svcStCallbacks:=New(PCallbacks, Clone(Data));
   saInfo: svcStCallbacks:=NewStr('callbacks');
  end;
 end;

function svcStOMS(const Action: TStorageAction; const Data: Pointer): Pointer;
 var
  oms: POutboundModeSession absolute Data;
 begin
  case Action of
   saDestroy: Dispose(oms, Done);
   saClone: svcStOMS:=nil;
   saInfo: svcStOMS:=NewStr('outbound mode session');
  end;
 end;

{ JTAPI.srv }

procedure srvRegisterHandler(const Plugin: Pointer);
 begin
  cbcServiceHandlers^.Add(Plugin);
 end;

procedure srvExecute(const Service: String; const Param: Longint);
 var
  Result: Longint;
  Error: Boolean;
  RC: String;
 begin
  if Service = '' then
   Exit;

  if not srvExecuteEx(Service, Param, Result, Error, RC) then
   LogWrite('S', 'Unknown service "' + Service + '"')
  else
   if Error then
    if RC = '' then
     LogWrite('!', Service + ' failed, rc=#' + Long2Str(Result))
    else
     LogWrite('!', Service + ' failed: ' + RC + ' (rc=#' + Long2Str(Result) + ')');
 end;

function srvExecuteEx(const Service: String; const Param: Longint; var AResult: Longint; var Error: Boolean;
  var RC: String): Boolean;
 var
  Srv: TServiceBlock;
 begin
  if Service = '' then
   Exit;

  Srv.Done:=False;
  Srv.Command:=StUpcase(ExtractWord(1, Service, [' ']));
  Srv.Value:=GetAllAfterSpace(Trim(Service), 1);
  Srv.Param:=Param;

  Srv.Result:=0;
  Srv.Error:=False;
  Srv.RC:='';

  srvExecuteEx:=cbcServiceHandlers^.ChainedBoolean(jtpcExecuteService, @srv, False) <> nil;

  AResult:=Srv.Result;
  Error:=Srv.Error;
  RC:=Srv.RC;
 end;

{ JTAPI.cbc }

function cbcCount(const cbcs: Pointer): Longint;
 begin
  cbcCount:=PCallbacks(cbcs)^.Count;
 end;

function cbcAt(const cbcs: Pointer; const Index: Longint): Pointer;
 begin
  cbcAt:=PCallbacks(cbcs)^.At(Index);
 end;

{ JTAPI.rf }

function rfCreate(const FName: String; const Flags: Longint): Pointer;
 var
  rf: PResFile;
  Index: xInteger;
 begin
{
  jt.logwrite('~', 'rfCreate ' + FName);
}
  if ResFiles^.Search(@FName, Index) then
   begin
    rf:=ResFiles^.At(Index);
{
    LogWrite('*', 'Warning! Reused resourcefile ' + FName);
}
    Inc(rf^.UsedCount);
   end
  else
   begin
    rf:=New(PResFile, Init(FName, Flags));

    if rf <> nil then
     begin
      rf^.UsedCount:=1;

      ResFiles^.AtInsert(Index, rf);
     end;
   end;

  rfCreate:=rf;
 end;

procedure rfDestroy(const rf: Pointer);
 var
  Index: xInteger;
 begin
  Index:=ResFiles^.IndexOf(rf);

  if Index <> -1 then
   begin
    Dec(PResFile(rf)^.UsedCount);

    if PResFile(rf)^.UsedCount = 0 then
     ResFiles^.Free(rf);
   end
  else
   LogWrite('?', 'rfDestroy strange call, rf=' + HexPtr(rf));
 end;

function rfAdd(const rf: Pointer; const Name: String; const Stream: Pointer; const Linker: PStreamLinker): Boolean;
 begin
  rfAdd:=PResFile(rf)^.AddExternal(Name, Stream, Linker);
 end;

function rfRemove(const rf: Pointer; const Name: String): Boolean;
 begin
  rfRemove:=PResFile(rf)^.Remove(Name);
 end;

function rfGet(const rf: Pointer; const Name: String; const Stream: Pointer; const Linker: PStreamLinker): Boolean;
 begin
  rfGet:=PResFile(rf)^.GetExternal(Name, Stream, Linker);
 end;

procedure rfGetSizes(const rf: Pointer; var JunkSize, DataSize, TotalSize: Longint);
 begin
  PResFile(rf)^.GetSizes(JunkSize, DataSize, TotalSize);
 end;

function rfPack(const rf: Pointer; const TempStream: Pointer; const Linker: PStreamLinker): Boolean;
 begin
  rfPack:=PResFile(rf)^.PackExternal(TempStream, Linker);
 end;

function rfcommon: Pointer;
 begin
  rfcommon:=Configuration.CommonResources;
 end;

function rfCount(const rf: Pointer): Longint;
 begin
  rfCount:=PResFile(rf)^.Count;
 end;

function rfAt(const rf: Pointer; const Index: Longint; var Junk: Boolean; var Size: Longint): PString;
 begin
  rfAt:=PResFile(rf)^.At(Index, Junk, Size);
 end;

{ JTAPI.re }

function reCreate(const AMask: PChar): Pointer;
 begin
  reCreate:=RegExpCreate(AMask);
 end;

function reCreateStr(const AMask: String): Pointer;
 begin
  reCreateStr:=RegExpCreateStr(AMask);
 end;

procedure reDestroy(const ARegExp: Pointer);
 begin
  RegExpDestroy(ARegExp);
 end;

function reIsValid(const ARegExp: Pointer): Boolean;
 begin
  reIsValid:=RegExpIsValid(ARegExp);
 end;

function reMatch(const ARegExp: Pointer; const Addr: PChar; CaseSensitive: Boolean): Boolean;
 begin
  reMatch:=RegExpMaskMatch(ARegExp, Addr, CaseSensitive);
 end;

function reMatchStr(const ARegExp: Pointer; const Addr: String; CaseSensitive: Boolean): Boolean;
 begin
  reMatchStr:=RegExpMaskMatchStr(ARegExp, Addr, CaseSensitive);
 end;

function reGetErrorMsg(const ARegExp: Pointer): String;
 begin
  reGetErrorMsg:=RegExpGetErrorMsg(ARegExp);
 end;

function rePreprocessWildcard(const Wildcard: String): String;
 begin
  rePreprocessWildcard:=RegExpPreprocessWildcard(Wildcard);
 end;

function reGetTitle: String;
 begin
  reGetTitle:=RegExpGetTitle;
 end;

function reGetVersion: String;
 begin
  reGetVersion:=RegExpGetVersion;
 end;

function reGetCopyright: String;
 begin
  reGetCopyright:=RegExpGetCopyright;
 end;

function reTitle: String;
 begin
  reTitle:=RegExpGetTitle + ' v' + RegExpGetVersion + ' ' + RegExpGetCopyright;
 end;

{ JTAPI.mb }

function mbNetmail(const mb: Pointer): Boolean;
 begin
  with PMessageBaseInterface(mb)^ do
   mbNetmail:=Netmail(mbo);
 end;

function mbAdd(const mb: Pointer; const msg: Pointer; var rc: String; const Flags: Longint): Boolean;
 begin
  with PMessageBaseInterface(mb)^ do
   mbAdd:=Add(mbo, msg, rc, Flags);
 end;

function mbCount(const mb: Pointer): Longint;
 begin
  with PMessageBaseInterface(mb)^ do
   mbCount:=Count(mbo);
 end;

function mbLoad(const mb: Pointer; const No: Longint; var msg: Pointer; var rc: String; const Flags: Longint): Boolean;
 begin
  with PMessageBaseInterface(mb)^ do
   mbLoad:=Load(mbo, No, msg, rc, Flags);
 end;

function mbStore(const mb: Pointer; const No: Longint; const msg: Pointer; var rc: String; const Flags: Longint): Boolean;
 begin
  with PMessageBaseInterface(mb)^ do
   mbStore:=Store(mbo, No, msg, rc, Flags);
 end;

function mbKill(const mb: Pointer; const No: Longint; var rc: String): Boolean;
 begin
  with PMessageBaseInterface(mb)^ do
   mbKill:=Kill(mbo, No, rc);
 end;

function mbNoToGlobal(const mb: Pointer; const No: Longint): Longint;
 begin
  with PMessageBaseInterface(mb)^ do
   mbNoToGlobal:=NoToGlobal(mbo, No);
 end;

function mbGlobalToNo(const mb: Pointer; const Global: Longint): Longint;
 begin
  with PMessageBaseInterface(mb)^ do
   mbGlobalToNo:=GlobalToNo(mbo, Global);
 end;

function mbLock(const mb: Pointer): Boolean;
 begin
  with PMessageBaseInterface(mb)^ do
   mbLock:=Lock(mbo);
 end;

procedure mbUnlock(const mb: Pointer);
 begin
  with PMessageBaseInterface(mb)^ do
   Unlock(mbo);
 end;

procedure mbLoadLinkInfo(const mb: Pointer; var Block);
 begin
  with PMessageBaseInterface(mb)^ do
   LoadLinkInfo(mbo, TLoadLinkMessageBaseBlock(Block));
 end;

procedure mbStoreLinkInfo(const mb: Pointer; var Block);
 begin
  with PMessageBaseInterface(mb)^ do
   StoreLinkInfo(mbo, TStoreLinkMessageBaseBlock(Block));
 end;

function mbExtendedOpened(const mb: Pointer; const Operation: Longint; var Data): Boolean;
 begin
  if (mb <> nil) and (@PMessageBaseInterface(mb)^.ExtendedOpened <> nil)  then
   with PMessageBaseInterface(mb)^ do
    mbExtendedOpened:=ExtendedOpened(mbo, Operation, Data)
  else
   mbExtendedOpened:=False;
 end;

function mbExtended(const mbi: Pointer; const Operation: Longint; var Data): Boolean;
 begin
  if (mbi <> nil) and (@PMessageBaseInterface(mbi)^.Extended <> nil) then
   mbExtended:=PMessageBaseInterface(mbi)^.Extended(Operation, Data)
  else
   mbExtended:=False;
 end;

{ JTAPI.fmt.r }

procedure fmtrRegister(const FormatReader: PFormatReader);
 begin
  FormatReaders^.Register(FormatReader);
 end;

function fmtrSeek(const Name: String): PFormatReader;
 begin
  fmtrSeek:=FormatReaders^.Seek(Name);
 end;

function fmtrIdent(const FName: String): PFormatReader;
 begin
  fmtrIdent:=FormatReaders^.Ident(FName);
 end;

function fmtrCount: Longint;
 begin
  fmtrCount:=FormatReaders^.Count;
 end;

function fmtrAt(const Index: Longint): PFormatReader;
 begin
  fmtrAt:=FormatReaders^.At(Index);
 end;

{ JTAPI.fmt.w }

procedure fmtwRegister(const FormatWriter: PFormatWriter);
 begin
  FormatWriters^.Register(FormatWriter);
 end;

function fmtwSeek(const Name: String): PFormatWriter;
 begin
  fmtwSeek:=FormatWriters^.Seek(Name);
 end;

function fmtwCount: Longint;
 begin
  fmtwCount:=FormatWriters^.Count;
 end;

function fmtwAt(const Index: Longint): PFormatWriter;
 begin
  fmtwAt:=FormatWriters^.At(Index);
 end;

{ JTAPI.fmt.pp }

procedure fmtppRegister(const FormatPreprocessor: PFormatPreprocessor);
 begin
  FormatPreprocessors^.Register(FormatPreprocessor);
 end;

function fmtppSeek(const Name: String): PFormatPreprocessor;
 begin
  fmtppSeek:=FormatPreprocessors^.Seek(Name);
 end;

function fmtppCount: Longint;
 begin
  fmtppCount:=FormatPreprocessors^.Count;
 end;

function fmtppAt(const Index: Longint): PFormatPreprocessor;
 begin
  fmtppAt:=FormatPreprocessors^.At(Index);
 end;

procedure fmtppRegisterPost(const FormatPostprocessor: PFormatPostprocessor);
 begin
  FormatPostprocessors^.Register(FormatPostprocessor);
 end;

function fmtppSeekPost(const Name: String): PFormatPostprocessor;
 begin
  fmtppSeekPost:=FormatPostprocessors^.Seek(Name);
 end;

function fmtppCountPost: Longint;
 begin
  fmtppCountPost:=FormatPostprocessors^.Count;
 end;

function fmtppAtPost(const Index: Longint): PFormatPostprocessor;
 begin
  fmtppAtPost:=FormatPostprocessors^.At(Index);
 end;

{ JTAPI.fmt.op }

procedure fmtopRegister(const FormatOutprocessor: PFormatOutprocessor);
 begin
  FormatOutprocessors^.Register(FormatOutprocessor);
 end;

function fmtopSeek(const Name: String): PFormatOutprocessor;
 begin
  fmtopSeek:=FormatOutprocessors^.Seek(Name);
 end;

function fmtopCount: Longint;
 begin
  fmtopCount:=FormatOutprocessors^.Count;
 end;

function fmtopAt(const Index: Longint): PFormatOutprocessor;
 begin
  fmtopAt:=FormatOutprocessors^.At(Index);
 end;

{ JTAPI.fmt }

function fmtDefaultFormatWriter: PFormatWriter;
 begin
  fmtDefaultFormatWriter:=Configuration.DefaultFormatWriter;
 end;

function fmtDefaultFormatOutprocessor: PFormatOutprocessor;
 begin
  fmtDefaultFormatOutprocessor:=Configuration.DefaultFormatOutprocessor;
 end;

{ JTAPI.tossscan }

procedure tossscanSetTossMessage(const ATossMessage: TTossMessage);
 begin
  wrapTossMessage:=ATossMessage;
 end;

procedure tossscanTossMessage(msg: Pointer);
 begin
  if @wrapTossMessage <> nil then
   wrapTossMessage(msg)
  else
   SetError('no TossMessage hook defined');
 end;

procedure tossscanSetTossMessageToLinks(const ATossMessageToLinks: TTossMessageToLinks);
 begin
  wrapTossMessageToLinks:=ATossMessageToLinks;
 end;

procedure tossscanTossMessageToLinks(const Amsg, Area, ALink: Pointer);
 begin
  if @wrapTossMessageToLinks <> nil then
   wrapTossMessageToLinks(Amsg, Area, ALink)
  else
   SetError('no TossMessageToLinks hook defined');
 end;

procedure tossscanSetTossToBadmail(const ATossToBadmail: TTossToBadmail);
 begin
  wrapTossToBadmail:=ATossToBadmail;
 end;

procedure tossscanTossToBadmail(const Amsg: Pointer; const Reason: String);
 begin
  if @wrapTossToBadmail <> nil then
   wrapTossToBadmail(Amsg, Reason)
  else
   SetError('no TossToBadmail hook defined');
 end;

{ JTAPI }

procedure JTAPIPrintStr(const S: String);
 begin
  PrintStr(S);

  PrintStrCalled:=True;
 end;

function ComparePasswords(const Password1, Password2: String; const Link: Pointer): Boolean;
 var
  ALink: PLink absolute Link;
  Sensitive: Boolean;
 begin
  if NoSecurity then
   ComparePasswords:=True
  else
   begin
    if ALink = nil then
     Sensitive:=False
    else
     Sensitive:=restsCheck(restCaseSensitivePasswords, @ALink^.Address, nil);

    if Sensitive then
     ComparePasswords:=Password1 = Password2
    else
     ComparePasswords:=StUpcase(Password1) = StUpcase(Password2);
   end;
 end;

procedure GetNetmailAka(var Source, Address: TAddress);
 var
  Link: PLink;
  st: PStorage;
 begin
  restsGetst(restNetAka, @Source, nil, Pointer(st));

  if st = nil then
   begin
    Link:=Links^.Seek(Source);

    if Link <> nil then
     Address:=Link^.Aka
    else
     Configuration.GetMainAddress(Address);
   end
  else
   Address:=PAddress(st^.GetData('Aka'))^;
 end;

function GetDomainInfo(const Address: TAddress; var Domain, DomainOutbound: String; var MainZone: Longint): Boolean;
 begin
  restsGetValue(restDomain, @Address, nil, Domain);

  if Domain = '' then
   begin
    GetDomainInfo:=False;

    Exit;
   end;

  restsGetValue(restDomainOutbound, @Address, nil, DomainOutbound);

  if DomainOutbound = '' then
   DomainOutbound:=Domain;

  if restsCheck(restMainZone, @Address, nil) then
   MainZone:=Address.Zone
  else
   MainZone:=0;

  GetDomainInfo:=True;
 end;

function NewAreaFormat: PAreaFormat;
 var
  Format: PAreaFormat;
 begin
  New(Format);

  NewAreaFormat:=Format;
 end;

procedure DestroyAreaFormat(const Format: PAreaFormat);
 begin
  Dispose(Format);
 end;

function NewAddress(const AAddress: TAddress): PAddress;
 var
  Address: PAddress;
 begin
  New(Address);

  Address^:=AAddress;

  NewAddress:=Address;
 end;

procedure DestroyAddress(const Address: PAddress);
 begin
  Dispose(Address);
 end;

function ParseAddressMask(Source: String; var Address: TAddress): Boolean;
 var
  Ok: Boolean;
 procedure ParseValue(const S: String; var Value: System.Integer);
  var
   rc: xInteger;
  begin
   if S = '*' then
    Value:=-1
   else
    if S = '' then
     Value:=0
    else
     begin
      Val(S, Value, rc);

      Ok:=Ok and (rc = 0);
     end;
  end;
 begin
  ParseAddressMask:=False;

  if Source <> '' then
   begin
    if Source[1] = '/' then
     Delete(Source, 1, 1);

    if Pos('@', Source) <> 0 then
     Source:=Copy(Source, 1, Pos('@', Source) - 1);
   end
  else
   Exit;

  if Source = '' then
   Exit;

  if (Source = '*') or (Source = '*:*/*.*') then
   begin
    Address.Zone:=-1;
    Address.Net:=-1;
    Address.Node:=-1;
    Address.Point:=-1;

    ParseAddressMask:=True;

    Exit;
   end;

  Ok:=True;

  if Pos(':', Source) = 0 then
   if Pos('/', Source) = 0 then
    if Pos('.', Source) = 1 then
     begin
      Delete(Source, 1, 1);

      ParseValue(Source, Address.Point);
     end
    else
     begin
      ParseValue(ExtractWord(1, Source, ['.']), Address.Node);
      ParseValue(ExtractWord(2, Source, ['.']), Address.Point);
     end
   else
    begin
     ParseValue(ExtractWord(1, Source, ['/']), Address.Net);
     ParseValue(ExtractWord(2, Source, ['/', '.']), Address.Node);
     ParseValue(ExtractWord(3, Source, ['/', '.']), Address.Point);
    end
  else
   if Pos('/', Source) <> 0 then
    begin
     ParseValue(ExtractWord(1, Source, AddressCharSet), Address.Zone);
     ParseValue(ExtractWord(2, Source, AddressCharSet), Address.Net);
     ParseValue(ExtractWord(3, Source, AddressCharSet), Address.Node);
     ParseValue(ExtractWord(4, Source, AddressCharSet), Address.Point);
    end
   else
    begin
     ParseValue(ExtractWord(1, Source, AddressCharSet), Address.Zone);
     ParseValue(ExtractWord(2, Source, AddressCharSet), Address.Net);

     if Address.Net = -1 then
      begin
       Address.Node:=-1;
       Address.Point:=-1;
      end;
    end;

  ParseAddressMask:=Ok;
 end;

function UnparseAddressMask(const Address: TAddress): String;
 function Unparse(const Value: Integer): String;
  begin
   if Value = -1 then
    Unparse:='*'
   else
    Unparse:=Long2Str(Value);
  end;
 begin
  UnparseAddressMask:=Unparse(Address.Zone) + ':' +
                      Unparse(Address.Net) + '/' +
                      Unparse(Address.Node) + '.' +
                      Unparse(Address.Point);
 end;

procedure CompileAddressMask(const AMask: String; var Mask: TAddress; const Linker: Pointer);
 begin
  if (AMask = 'ANY') or (AMask = 'ANYONE') or (AMask = 'ALL') then
   begin
    Mask.Zone:=-1;
    Mask.Net:=-1;
    Mask.Node:=-1;
    Mask.Point:=-1;
   end
  else
   if (AMask = 'NONE') or (AMask = 'NOONE') then
    begin
     Mask.Zone:=0;
     Mask.Net:=0;
     Mask.Node:=0;
     Mask.Point:=0;
    end
   else
    begin
     Configuration.GetMainAddress(Mask);

     if not ParseAddressMask(AMask, Mask) then
      PLinker(Linker)^.Error('unable to parse address "' + AMask + '"');
    end;
 end;

function CompareAddressMask(const Mask, Address: TAddress): Boolean;
 begin
  CompareAddressMask:=((Mask.Zone = -1) or (Mask.Zone = Address.Zone)) and
                      ((Mask.Net = -1) or (Mask.Net = Address.Net)) and
                      ((Mask.Node = -1) or (Mask.Node = Address.Node)) and
                      ((Mask.Point = -1) or (Mask.Point = Address.Point));
 end;

procedure CompileRegExp(const AMask: String; var RegExp: Pointer; const Linker: Pointer; const Macros: Boolean);
 var
  Mask: String;
 begin
  if Macros then
   begin
    Mask:=StUpcase(AMask);

    if (Mask = 'ANY') or (Mask = 'ANYONE') or (Mask = 'ALL') then
     RegExp:=RegExpCreateStr('.*')
    else
     if (Mask = 'NONE') or (Mask = 'NOONE') then
      RegExp:=RegExpCreateStr('')
     else
      RegExp:=RegExpCreateStr(AMask);
   end
  else
   RegExp:=RegExpCreateStr(AMask);

  if RegExp = nil then
   if Linker <> nil then
    PLinker(Linker)^.Error('regexp compiler returned nil on expression "' + AMask + '"')
   else
  else
   if not RegExpIsValid(RegExp) then
    if Linker = nil then
     begin
      RegExpDestroy(RegExp);

      RegExp:=nil;
     end
    else
     PLinker(Linker)^.Error(RegExpGetErrorMsg(RegExp) + ' on expression "' + AMask + '"');
 end;

procedure DestroyRegExp(const RegExp: Pointer);
 begin
  RegExpDestroy(RegExp);
 end;

function AddressMatchRegExp(const RegExp: Pointer; const Address: PAddress): Boolean;
 begin
  if RestrictionLinksNodeWithZero then
   AddressMatchRegExp:=RegExpMaskMatchStr(RegExp, AddressToStr(Address^), True)
  else
   AddressMatchRegExp:=RegExpMaskMatchStr(RegExp, AddressToStrEx(Address^), True);
 end;

function AreaMatchRegExp(const RegExp: Pointer; const Area: PString): Boolean;
 begin
  AreaMatchRegExp:=RegExpMaskMatchStr(RegExp, Area^, True);
 end;

function Percent(const Current, Maximum: Longint): String;
 var
  I: Integer;
 begin
  if Maximum = 0 then
   Percent:='100%'
  else
   begin
    I:=Round(Current / Maximum * 100);

    if I < 0 then I:=0;
    if I > 100 then I:=100;

    Percent:=Long2Str(I) + '%';
   end;
 end;

procedure CreateUniqueFileName(var FName: String; const Directory: String; const Extension: String);
 begin
  repeat
   FName:=Directory + GenerateMSGID + Extension;
  until not ExistFile(FName);
 end;

function Cancelled: Boolean;
 var
  Event: TEvent;
  Block: TCancelledBlock;
 begin
  if not AlreadyCancelled then
   if ErrorString <> '' then
    AlreadyCancelled:=True;

  if (Configuration.ScreenHooks <> nil) and (Configuration.ScreenHooks^.Count <> 0) then
   begin
    Block.Cancelled:=AlreadyCancelled;
    Block.Core:=True;

    Configuration.ScreenHooks^.Simple(jtpcCancelled, Longint(@Block));

    AlreadyCancelled:=Block.Cancelled;
   end
  else
   Block.Core:=True;

  if not AlreadyCancelled and Block.Core and EnableKeyboard then
   repeat
    GetKeyEvent(Event);

    if Event.What = evKeyDown then
     case Event.KeyCode of
      kbEsc:
       begin
        AlreadyCancelled:=True;

        SetExitCode(1);
       end;
      kbF1: LogWrite('*', 'let U go');
      kbF2: LogWrite('*', 'как тpогательно...');
      kbF3: LogWrite('*', 'здpавствуйте, дети!');
      kbF4: LogWrite('*', 'breathe the pressure!');
      kbF5: LogWrite('*', 'where''s your head at?');
      kbF6: LogWrite('*', 'I feel loved');
      kbF7: LogWrite('*', 'Tosser, Just Tosser');
      kbF8: LogWrite('*', 'них$я ты, сынок! у нас в семье денег нет, а ты паpламент ху%pишь!');
      kbF9: LogWrite('*', 'я - это я, а ты - буковки на экране!');
      kbF10: LogWrite('*', 'I just like back into the big, big livin''!');
      kbShiftF1: LogWrite('*', 'почему ты её до сих поp не тpахнул???');
      kbShiftF2: LogWrite('*', 'давно не захватывало дух??? #mount /dev/vodka glotka =)');
      kbShiftF3: LogWrite('*', 'Wow... Fatboy, and you wanna hear that new Fatboy song?');
      kbShiftF4: LogWrite('*', 'Well, huh, my favorite artist right now is Fatboy Slim, that guy kicks ass.');
      kbShiftF5: LogWrite('*', 'WBC, and who''s this?');
      kbShiftF6: LogWrite('*', 'Alright, please don''t play this for anybody. I don''t normally do this.');
      kbShiftF7: LogWrite('*', 'нашел волшебные схемы по производству телефонного волшебства');
      kbShiftF8: LogWrite('*', 'озвучено профессиональными программистами');
      kbShiftF9: LogWrite('*', 'как театp начинается с гаpдеpоба, так объект начинается с констpуктоpа');
      kbShiftF10: LogWrite('*', 'циpк пpимет на pаботy еще 10 воздyшных гимнастов');
      kbCtrlF1: LogWrite('*', 'pебята, вы что, однояйцевые близнецы? одно яйцо на двоих?');
      kbCtrlF2: LogWrite('*', 'ГОГРЫ! ГОГРЫ ТУЖЕРОСКИП ПХЕНЦ!');
      kbCtrlF3: LogWrite('*', 'человек накypился, пpостим емy это...');
      kbCtrlF4: LogWrite('*', 'мы на завтpак взpываем космические коpабли');
      kbCtrlF5: LogWrite('*', 'не надо, блин, слышь? подумай о дpугом.');
      kbCtrlF6: LogWrite('*', 'наблюдение за пpоцессом тоссинга сpодни медитации');
      kbCtrlF7: LogWrite('*', 'попробуйте не курить до прочтения следующей мессаги');
      kbCtrlF8: LogWrite('*', 'бyбен для сисадмина - 10 y.е.');
      kbCtrlF9: LogWrite('*', 'да у меня на крыше десять тысяч таких роутеров!');
      kbCtrlF10: LogWrite('*', 'Why does my head fuel so bad?');
      kbAltF1: LogWrite('*', 'Kiss a non-smoker, feel the difference.');
      kbAltF2: LogWrite('*', 'ЗАПИШИСЬ ПЕРЕД ДВЕРЬЮ!');
      kbAltF3: LogWrite('*', 'general protection fault(tm) is a registered trademark of microsoft corp');
      kbAltF4: LogWrite('*', 'sun is shining, weather is sweet, yeah..');
      kbAltF5: LogWrite('*', 'светлой памяти slk посвящается');
      kbAltF6: LogWrite('*', 'you can never really lie to yourself!');
      kbAltF7: LogWrite('*', 'femina in vino non curator vagina');
      kbAltF8: LogWrite('*', 'пьяная баба пи#де не товаpищ');
      kbAltF9: LogWrite('*', 'He who controls the spice, controls the universe!');
      kbAltF10: LogWrite('*', 'этот код действительно писала банда идиотов...');
      kbTab:
       begin
        LogWrite('~', 'mem ' + Long2StrFmt(MemAvail) + '/' +
                               Long2StrFmt(MaxAvail) + ', ' +
                      'stack ' + Long2StrFmt(SPtr) + ', ' +
                      'COA ' + Long2StrFmt(CurrentlyOpenedAreas) + ', ' +
                      'POA ' + Long2StrFmt(PeakOpenedAreas));

        {$IFNDEF DPMI}
        if jthmEnabled then
         LogWrite('~', 'hm: ' + Long2StrFmt(CurrentUsedBlocks) + '/' + Long2StrFmt(PeakUsedBlocks) + ' blocks now/peak, ' +
                                Long2StrFmt(CurrentUsedSize) + '/' + Long2StrFmt(PeakUsedSize) + ' mem now/peak');
        {$ENDIF}
       end;
     end;
   until Event.What = evNothing;

  Cancelled:=AlreadyCancelled;
 end;

function Error: Boolean;
 begin
  Error:=ErrorString <> '';
 end;

procedure SetError(const S: String);
 begin
  if ErrorString = '' then
   begin
    ErrorString:=S;

    SetExitCode(9);
   end;
 end;

function GetError: String;
 begin
  GetError:=ErrorString;
 end;

procedure LockCommandLine(const Plugin: Pointer);
 begin
  DispatchLockedPlugin:=Plugin;
 end;

procedure Execute(const CmdLine: String; var rc: Longint; const Hide: Boolean);
 var
  Suffix: String;
 begin
  SwapVectors;

  if Hide then
   Suffix:=' > nul'
  else
   Suffix:='';

  dbgExec(CmdLine + Suffix);

  Dos.Exec(GetEnv('COMSPEC'), '/C ' + CmdLine + Suffix);

  if DosError <> 0 then
   begin
    rc:=-Abs(DosError);

    dbgExec('execution error ' + Long2Str(DosError));
   end
  else
   begin
    rc:=DosExitCode;

    dbgExec('execution rc ' + Long2Str(rc));
   end;

  SwapVectors;
 end;

procedure MoveFile(const ASource, ADestination: String; var rc: Longint);
 var
  F: Text;
  Source, Destination: PStream;
  I: Integer;
 begin
  if ASource = ADestination then
   begin
    rc:=0;

    Exit;
   end;

  if IOResult <> 0 then;

  Assign(F, ASource);

  Rename(F, ADestination);

  I:=IOResult;

  if (I <> 0) and (I <> 5) then
   begin
    Source:=New(PDosStream, Init(ASource, stOpenRead or stDenyAll));

    Destination:=New(PDosStream, Init(ADestination, Objects.stCreate or stDenyAll));

    rc:=Source^.Status;

    if rc = 0 then
     begin
      rc:=Destination^.Status;

      if rc = 0 then
       begin
        Destination^.CopyFrom(Source^, Source^.GetSize);

        rc:=Source^.Status;

        if rc = 0 then
         rc:=Destination^.Status;
       end;
     end;

    Dispose(Destination, Done);

    Dispose(Source, Done);

    if rc = 0 then
     begin
      SetStamp(ADestination, GetStamp(ASource));
      SetAttr(ADestination, GetAttr(ASource));

      SetAttr(ASource, 0);

      if IOResult <> 0 then;

      Assign(F, ASource);

      Erase(F);

      rc:=IOResult;
     end;
   end
  else
   rc:=0;
 end;

function CreateDirectory(const ADirectory: String): Boolean;
 var
  SR: SearchRec;
  rc: Integer;
 begin
  FindFirst(AddBackSlash(ADirectory) + '*.*', AnyFile, SR);

  rc:=DosError;

  FindClose(SR);

  if rc <> 0 then
   begin
    jtMHLcmn.CreateDirectory(ADirectory);

    FindFirst(AddBackSlash(ADirectory) + '*.*', AnyFile, SR);

    rc:=DosError;

    FindClose(SR);

    if rc <> 0 then
     LogWrite('~', 'Unable to create directory ' + ADirectory + ' (ffrc=' + Long2Str(rc) + ')');

    CreateDirectory:=rc = 0;
   end
  else
   CreateDirectory:=True;
 end;

procedure PushTitle;
 begin
  {$IFNDEF DPMI}
  if EnableTitleChange then
   TitlesStack^.Insert(NewStr(GetSessionTitle));
  {$ENDIF}
 end;

procedure SetTitle(const S: String);
 begin
  {$IFNDEF DPMI}
  if EnableTitleChange then
   if Cancelled then
    SetSessionTitle('jt: ' + S + ' (EXITING)')
   else
    SetSessionTitle('jt: ' + S);
  {$ENDIF}
 end;

procedure PopTitle;
 var
  S: String;
 begin
  {$IFNDEF DPMI}
  if EnableTitleChange then
   if TitlesStack^.Count = 0 then
    LogWrite('?', 'unpaired PopTitle call')
   else
    begin
     with TitlesStack^ do
      begin
       GetPStringEx(At(Count - 1), S);

       AtFree(Count - 1);
      end;

     SetSessionTitle(S);
    end;
  {$ENDIF}
 end;

function MakeShortName(const LongName: String): String;
{$IFDEF WIN32}
 var
  AName, AShortName: PChar;
 begin
  GetMem(AName, Length(LongName) + 1);
  GetMem(AShortName, MAX_PATH);

  StrPCopy(AName, LongName);

  if GetShortPathName(AName, AShortName, MAX_PATH) = 0 then
   begin
    Result:=LongName;
{
    LogWrite('?', 'MakeShortName() failed: "' + LongName + '", rc=' + Long2Str(GetLastError));
}
   end
  else
   Result:=StrPas(AShortName);

  FreeMem(AShortName, MAX_PATH);
  FreeMem(AName, Length(LongName) + 1);
 end;
{$ELSE}
 begin
  MakeShortName:=LongName;
 end;
{$ENDIF}

procedure LogWrite(const Symbol: Char; const Message: String);
 var
  Logging: Boolean;
  Log: Text;
  Block: TLogWriteBlock;
 begin
  Logging:=(Symbol in [#255, #254]) or (Message[0] > #0) and (Message[1] <> #0);

  if (Configuration.Log <> nil) and Logging then
   begin
    if IOResult <> 0 then;

    Assign(Log, Configuration.Log^);
    Append(Log);

    if IOResult <> 0 then
     Rewrite(Log);

    if IOResult = 0 then
     begin
      if Symbol in [#255, #254] then
       if LogWritten > 0 then
        WriteLn(Log, '')
       else
      else
       begin
        WriteLn(Log, Symbol, ' ', GetBinkDateTime, ' JUST ', Message);

        Inc(LogWritten);
       end;

      Close(Log);
     end;

    if IOResult <> 0 then;
   end;

  case Symbol of
   #254:
    begin
     ClearStatus;

     PrintStr(#13#10);
    end;
   #255:;
  else
   Block.Symbol:=Symbol;
   Block.Message:=@Message;
   Block.Core:=True;

   if Configuration.ScreenHooks <> nil then
    Configuration.ScreenHooks^.Simple(jtpcLogWrite, Longint(@Block));

   if Block.Core then
    begin
     ClearStatus;

     if Symbol in LogToStdErr then
      if Logging then
       PrintStrStdErr(Symbol + ' ' + Copy(GetBinkDateTime, 8, 8) + ' ' + Message + #13#10)
      else
       PrintStrStdErr(Symbol + ' ' + Copy(GetBinkDateTime, 8, 8) + ' ' + Copy(Message, 2, 255) + #13#10)
     else
      if Logging then
       PrintStr(Symbol + ' ' + Copy(GetBinkDateTime, 8, 8) + ' ' + Message + #13#10)
      else
       PrintStr(Symbol + ' ' + Copy(GetBinkDateTime, 8, 8) + ' ' + Copy(Message, 2, 255) + #13#10);
    end;
  end;
 end;

procedure SetStatus(const Status: String);
 const
  SuffixOk: String[1] = '';
  SuffixCancelled: String[29] = ' (please wait, shutting down)';
 var
  Suffix: PString;
  Block: TSetStatusBlock;
 begin
  if Cancelled then
   Suffix:=@SuffixCancelled
  else
   Suffix:=@SuffixOk;

  Block.Status:=@Status;
  Block.Suffix:=Suffix;
  Block.Core:=True;

  if Configuration.ScreenHooks <> nil then
   Configuration.ScreenHooks^.Simple(jtpcSetStatus, Longint(@Block));

  if Block.Core and EnableStatusChange then
   begin
    ClearStatus;

    if Status + Suffix^ <> OldStatus then
     begin
      PrintStr(#13 + Copy(Status + Suffix^, 1, 79));

      StatusLength:=Length(Status + Suffix^);

      if StatusLength > 79 then
       StatusLength:=79;

      OldStatus:=Status + Suffix^;
     end;
   end;
 end;

procedure ClearStatus;
 var
  Block: TClearStatusBlock;
 begin
  Block.Core:=True;

  if Configuration.ScreenHooks <> nil then
   Configuration.ScreenHooks^.Simple(jtpcClearStatus, Longint(@Block));

  if Block.Core and EnableStatusChange then
   begin
    if StatusLength <> 0 then
     begin
      PrintStr(#13 + Pad('', StatusLength) + #13);

      StatusLength:=0;
     end;

    OldStatus:='';
   end;
 end;

procedure EnqueueCommand(const Plugin: Pointer; const Command, Param: Longint; const When: TCommandWhen);
 begin
  PluginsCommands^.Insert(New(PPluginCommandDirect, Init(Plugin, Command, Param, When)));
 end;

procedure EnqueueCommandEx(const Plugin: String; const Command, Param: Longint; const When: TCommandWhen);
 begin
  PluginsCommands^.Insert(New(PPluginCommandIndirect, Init(Plugin, Command, Param, When)));
 end;

procedure JTAPIReport(const S: String; const Log: Boolean);
 begin
  Reports.Report(S, Log);
 end;

procedure JTAPIReserved;
 begin
 end;

procedure JTAPIReserved2;
 begin
 end;

function GetCommaToken(var S: String): String;
 var
  Anchor: Byte;
 begin
  Anchor:=Pos(',', S);

  if Anchor = 0 then
   begin
    GetCommaToken:=S;

    S:='';
   end
  else
   begin
    GetCommaToken:=Copy(S, 1, Anchor - 1);

    Delete(S, 1, Anchor);
   end;
 end;

function JTAPINewStr(const S: String): PString;
 begin
  JTAPINewStr:=NewStr(S);
 end;

procedure JTAPIDisposeStr(const S: PString);
 begin
  DisposeStr(S);
 end;

function JTAPIStreamLinker: PStreamLinker;
 begin
  JTAPIStreamLinker:=StreamLinker;
 end;

procedure MinimizeHandles;
 begin
  Areas^.MinimizeHandles(True);
 end;

function FormatTime(const Time: Longint): String;
 begin
  FormatTime:=Real2Str(Time / 1000, 1, 3) + 's';
 end;

function JTAPIStrNew(const Str: PChar): PChar;
 begin
  JTAPIStrNew:=StrNew(Str);
 end;

function JTAPIStrAlloc(const S: String): PChar;
 begin
  JTAPIStrAlloc:=StrAlloc(S);
 end;

procedure JTAPIStrDispose(const Str: PChar);
 begin
  StrDispose(Str);
 end;

function JTAPICOA: Longint;
 begin
  JTAPICOA:=CurrentlyOpenedAreas;
 end;

function JTAPIPOA: Longint;
 begin
  JTAPIPOA:=PeakOpenedAreas;
 end;

function NewAddressEx(const AZone, ANet, ANode, APoint: System.Integer): PAddress;
 var
  Address: PAddress;
 begin
  New(Address);

  with Address^ do
   begin
    Zone:=AZone;
    Net:=ANet;
    Node:=ANode;
    Point:=APoint;
   end;

  NewAddressEx:=Address;
 end;

procedure RegisterMessageBaseInterface(const mbi: Pointer);
 begin
  mbRegister(mbi);
 end;

function JokeSwitch(const Normal, Joke: String): String;
 begin
  JokeSwitch:=Normal;
 end;

procedure ReplaceMacros(var S: String);
 var
  Target, MacroName: String;
  K, L: Byte;
 begin
  Target:='';

  repeat
   K:=Pos('%', S);

   if K = 0 then
    begin
     Target:=Target + S;

     Break;
    end;

   if K = Length(S) then
    begin
     Target:=Target + S;

     Break;
    end;

   if S[K + 1] = '%' then
    begin
     Target:=Target + Copy(S, 1, K);

     Delete(S, 1, K + 1);

     Continue;
    end;

   L:=Pos('%', Copy(S, K + 1, 255));

   if L = 0 then
    begin
     Target:=Target + S;

     Break;
    end;

   Target:=Target + Copy(S, 1, K - 1);

   Delete(S, 1, K);

   MacroName:=Copy(S, 1, L - 1);

   Delete(S, 1, L);

   L:=Length(Target);

   Target:=Target + GetEnv(MacroName);

   if L = Length(Target) then
    Target:=Target + '%' + MacroName + '%';
  until False;

  S:=Target;
 end;

procedure JTAPIPrintStrStdErr(const S: String);
 begin
  PrintStrStdErr(S);
 end;

end.
