unit Linker;

{.$DEFINE DEBUGLINKEREXPORT}

interface
uses
     Objects,

     Wizard,

     Common,
     Config,
     Compress,

     PlugAPI,
     PlugSIDE,
     Plugins,

     LinkerEx,

     oml,

     jtMHLcmn;

type
 PPArea = ^PArea;
 PPLink = ^PLink;
 PPLinkArea = ^PLinkArea;

 PForward = ^TForward;
 TForward = object(TObject)
  FName: PString;
  Line: Longint;

  constructor Init(const AFName: String; const ALine: Longint);
  function Valid(var S: String): Boolean; virtual;
  destructor Done; virtual;
 end;

 PAreaForward = ^TAreaForward;
 TAreaForward = object(TForward)
  AreaName: PString;
  Area: PPArea;

  constructor Init(const AAreaName: String; const AArea: PPArea; const AFName: String; const ALine: Longint);
  function Valid(var S: String): Boolean; virtual;
  destructor Done; virtual;
 end;

 PLinkForward = ^TLinkForward;
 TLinkForward = object(TForward)
  Address: TAddress;
  Link: PPLink;

  constructor Init(const AAddress: TAddress; const ALink: PPLink; const AFName: String; const ALine: Longint);
  function Valid(var S: String): Boolean; virtual;
 end;

 PLinkAreaForward = ^TLinkAreaForward;
 TLinkAreaForward = object(TForward)
  Address: TAddress;
  AreaName: PString;
  LinkArea: PPLinkArea;

  constructor Init(const AAddress: TAddress; const AAreaName: String; const ALinkArea: PPLinkArea;
    const AFName: String; const ALine: Longint);
  function Valid(var S: String): Boolean; virtual;
  destructor Done; virtual;
 end;

 PLinker = ^TLinker;
 TLinker = object(TObject)
  Line: Longint;
  Ex: PLinkerEx;

  constructor Parse(const AEx: PLinkerEx);
  constructor Export(const AEx: PLinkerEx);
  procedure ParseInit; virtual;
  procedure ParseLine(const S: String); virtual;
  procedure Error(const Message: String); virtual;
  function ParseString(S: String): String;
  function UnparseString(S: String): String;
  function ParseStringToken(var Value: String): String;
  function ParseBoolean(S: String): Boolean;
  function UnparseBoolean(const B: Boolean): String;
  procedure ParseAreaStyle(S: String; const AreaFormat: PAreaFormat);
  procedure ParseAreaFormat(S: String; const AreaFormat: PAreaFormat);
  procedure ParseAreaPath(S: String; const AreaFormat: PAreaFormat);
  function UnparseAreaStyle(const AreaFormat: PAreaFormat): String;
  function UnparseAreaFormat(const AreaFormat: PAreaFormat): String;
  function UnparseAreaPath(const AreaFormat: PAreaFormat): String;
  function ParseSize(S: String): Longint;
  function UnparseSize(const Size: Longint): String;
  function ParseAreaFlags(S: String): Longint;
  function UnparseAreaFlags(const Flags: Longint): String;
  function ParseNumber(S: String): Longint;
  function UnparseNumber(const Number: Longint): String;
  function ParseWord(var Value: String): String;
  procedure ParseDateTime(const Value: String; var DT: TDateTime);
  function UnparseDateTime(const DT: TDateTime): String;
  procedure ExportLine(const S: String);
 public
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  procedure ParseFinish; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
  procedure ExportHandler; virtual;
 end;

 PVirtualLinker = ^TVirtualLinker;
 TVirtualLinker = object(TLinker)
  LastError: String;

  procedure ResetError; virtual;
  function GetError: String; virtual;
  function WasError: Boolean; virtual;
  procedure Error(const Message: String); virtual;
 end;

 PStubLinker = ^TStubLinker;
 TStubLinker = object(TVirtualLinker)
  procedure ResetError; virtual;
  function GetError: String; virtual;
  function WasError: Boolean; virtual;
  procedure Error(const Message: String); virtual;
 end;

 PStubSoftLinker = ^TStubSoftLinker;
 TStubSoftLinker = object(TVirtualLinker)
  procedure ResetError; virtual;
  function GetError: String; virtual;
  function WasError: Boolean; virtual;
  procedure Error(const Message: String); virtual;
 end;

 PAreasLinker = ^TAreasLinker;
 TAreasLinker = object(TLinker)
  Area: PArea;
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  procedure ParseFinish; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
  procedure ExportHandler; virtual;
 private
  procedure ParseDESC(const Value: String);
  procedure ParseBASE(Value: String);
  procedure ParsePURGEDAYS(const Value: String);
  procedure ParsePURGEMESSAGES(const Value: String);
  procedure ParseUPLINK(const Value: String);
  procedure ParseKILLEDAREA(Value: String);
 end;

 PLinksLinker = ^TLinksLinker;
 TLinksLinker = object(TLinker)
  Link: PLink;
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  procedure ParseFinish; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
  procedure ExportHandler; virtual;
 private
  procedure ParseADDRESS(const S: String; var Address: TAddress);
  procedure ParseAKA(const Value: String);
  procedure ParseAREA(const Value: String);
  procedure ParseINPASSWORD(const Value: String);
  procedure ParseOUTPASSWORD(const Value: String);
  procedure ParseARCHIVER(const Value: String);
  procedure ParseMODE(const Value: String);
  procedure ParseMAXBUNDLESIZE(const Value: String);
  procedure ParseMAXPACKETSIZE(const Value: String);
 end;

 PCompressLinker = ^TCompressLinker;
 TCompressLinker = object(TLinker)
  Archiver: PArchiver;
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
 private
  procedure ParseIDENT(const Value: String);
  procedure ParseADD(const Value: String);
  procedure ParseEXTRACT(const Value: String);
  procedure ParseOS(const Keyword, Value: String);
  function ParsePreprocess(const S: String): String;
 end;

 PJTLinker = ^TJTLinker;
 TJTLinker = object(TLinker)
  procedure ParseInit; virtual;
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  procedure ParseFinish; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
  destructor Done; virtual;
 private
  procedure ParseADDRESS(const Value: String);
  procedure ParseSYSOP(const Value: String);
  procedure ParseLOG(const Value: String);
  procedure ParseCOMPRESSCFG(const Value: String);
  procedure ParseARCHIVERSPATH(const Value: String);
  procedure ParseSCRIPTSPATH(const Value: String);
  procedure ParseNETMAIL(const Value: String);
  procedure ParseBADMAIL(const Value: String);
  procedure ParseIMPORTLIST(const Value: String);
  procedure ParseEXPORTLIST(const Value: String);
  procedure ParseORIGIN(const Value: String);
  procedure ParseTEARLINE(const Value: String);
  procedure ParseMAXDUPEBASESIZE(const Value: String);
  procedure ParseMAXPACKETSIZE(const Value: String);
  procedure ParseMAXBUNDLESIZE(const Value: String);
  procedure ParsePLUGINSCONFIGURATION(const Value: String);
  procedure ParseKILLRWU(const Value: String);
  procedure ParseSORTAREASBY(Value: String);
  procedure ParseSORTLINKSBY(Value: String);
  procedure ParseSORTAREALINKSBY(Value: String);
  procedure ParseTEMPATTACHES(const Value: String);
  procedure ParseQUIET(const Value: String);
  procedure ParseMAXOPENEDAREAS(const Value: String);
  procedure ParseREMEMBERDEAD(const Value: String);
  procedure ParseUTC(const Value: String);
  procedure ParseCOMMONRESOURCES(const Value: String);
  procedure ParseINBOUND(const Value: String);
  procedure ParseBADINBOUND(const Value: String);
  procedure ParseTEMPINBOUND(const Value: String);
  procedure ParseBASEINBOUND(const Value: String);
  procedure ParseLOCALINBOUND(const Value: String);
  procedure ParseDEBUGCALLBACK(const Value: String);
  procedure ParseRESTRICTION(const Value: String);
  procedure ParseLINKSGROUP(const Value: String);
  procedure ParseAREASGROUP(const Value: String);
  procedure ParseDEFAULTFORMATWRITER(Value: String);
  procedure ParseDEFAULTFORMATOUTPROCESSOR(Value: String);
  procedure ParseINCLUDE(Value: String);
 end;

 PJTLinkerInclude = ^TJTLinkerInclude;
 TJTLinkerInclude = object(TJTLinker)
  procedure ParseFinish; virtual;
 end;

 PJTLinkerFirst = ^TJTLinkerFirst;
 TJTLinkerFirst = object(TLinker)
  procedure ParseInit; virtual;
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  procedure ParseFinish; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
 private
  procedure ParseLOAD(const Value: String);
  procedure ParseRESTRICTIONLINKSREGEXP(const Value: String);
  procedure ParseRESTRICTIONAREASREGEXP(const Value: String);
  procedure ParseRESTRICTIONLINKSREGEXPNODEWITHZERO(const Value: String);
 end;

 PPluginsLinker = ^TPluginsLinker;
 TPluginsLinker = object(TLinker)
  Plugin: PPlugin;
  procedure ParseOpen(const Keyword, Value: String); virtual;
  procedure ParseHandle(const Keyword, Value: String); virtual;
  procedure ParseClose; virtual;
  procedure ParseFlush; virtual;
  procedure ParseFinish; virtual;
  function ParseIsOpeningKeyword(const Keyword: String): Boolean; virtual;
 private
  procedure ParseINCLUDE(Value: String);
 end;

 PPluginsLinkerInclude = ^TPluginsLinkerInclude;
 TPluginsLinkerInclude = object(TPluginsLinker)
  procedure ParseFinish; virtual;
 end;

const
 LinkersForwards                : PCollection           = nil;

 StubLinker                     : PStubLinker           = nil;
 StubSoftLinker                 : PStubSoftLinker       = nil;

procedure InitStubLinkers;
procedure DoneStubLinkers;

procedure ParseOutboundModeLink(const Linker: PLinker; const id: String; var oml: POutboundModeLink);

implementation
uses
     Cfg,

     Restrict,
     ResFile,
     Callback,
     Storage,

     Formats,

     jtRegExp,

     HostAPI,

     mb,
     mbAPI;

{ TForward }

constructor TForward.Init(const AFName: String; const ALine: Longint);
 begin
  inherited Init;

  FName:=NewStr(AFName);
  Line:=ALine;
 end;

function TForward.Valid(var S: String): Boolean;
 begin
  Valid:=True;
 end;

destructor TForward.Done;
 begin
  DisposeStr(FName);

  inherited Done;
 end;

{ TAreaForward }

constructor TAreaForward.Init(const AAreaName: String; const AArea: PPArea; const AFName: String; const ALine: Longint);
 begin
  inherited Init(AFName, ALine);

  AreaName:=NewStr(AAreaName);
  Area:=AArea;
 end;

function TAreaForward.Valid(var S: String): Boolean;
 var
  AArea: PArea;
 begin
  Valid:=inherited Valid(S);

  if AreaName = nil then
   AArea:=nil
  else
   begin
    AArea:=Areas^.Seek(AreaName^);

    if AArea = nil then
     begin
      Valid:=False;

      S:='unresolved reference to ' + AreaName^ + ' at line ' + Long2Str(Line);

      if FName <> nil then
       S:=S + ' of ' + FName^;
     end;
   end;

  if Area <> nil then
   begin
    Area^:=AArea;

    if AArea <> nil then
     AArea^.Storage^.IncData('Used', 1);
   end;
 end;

destructor TAreaForward.Done;
 begin
  DisposeStr(AreaName);

  inherited Done;
 end;

{ TLinkForward }

constructor TLinkForward.Init(const AAddress: TAddress; const ALink: PPLink; const AFName: String; const ALine: Longint);
 begin
  inherited Init(AFName, ALine);

  Address:=AAddress;

  Link:=ALink;
 end;

function TLinkForward.Valid(var S: String): Boolean;
 var
  ALink: PLink;
 begin
  Valid:=inherited Valid(S);

  ALink:=Links^.Seek(Address);

  if ALink = nil then
   begin
    Valid:=False;

    S:='unresolved reference to ' + AddressToStrEx(Address) + ' at line ' + Long2Str(Line);

    if FName <> nil then
     S:=S + ' of ' + FName^;
   end;

  if Link <> nil then
   Link^:=ALink;
 end;

{ TLinkAreaForward }

constructor TLinkAreaForward.Init(const AAddress: TAddress; const AAreaName: String; const ALinkArea: PPLinkArea;
  const AFName: String; const ALine: Longint);
 begin
  inherited Init(AFName, ALine);

  Address:=AAddress;
  AreaName:=NewStr(AAreaName);
  LinkArea:=ALinkArea;
 end;

function TLinkAreaForward.Valid(var S: String): Boolean;
 var
  Link: PLink;
  Area: PArea;
  ALinkArea: PLinkArea;
 begin
  Valid:=inherited Valid(S);

  Link:=Links^.Seek(Address);

  if Link = nil then
   begin
    Valid:=False;

    S:='unresolved reference to ' + AddressToStrEx(Address) + ' at line ' + Long2Str(Line);

    if FName <> nil then
     S:=S + ' of ' + FName^;
   end
  else
   begin
    Area:=Areas^.Seek(AreaName^);

    if Area = nil then
     begin
      Valid:=False;

      S:='unresolved reference to ' + AreaName^ + ' at line ' + Long2Str(Line);

      if FName <> nil then
       S:=S + ' of ' + FName^;
     end
    else
     begin
      ALinkArea:=Link^.SeekArea(Area);

      if ALinkArea = nil then
       begin
        Valid:=False;

        S:='unresolved reference to linkarea to ' + AreaName^ + ' of ' + AddressToStrEx(Address) +
         ' at line ' + Long2Str(Line);

        if FName <> nil then
         S:=S + ' of ' + FName^;
       end
      else
       if LinkArea <> nil then
        LinkArea^:=ALinkArea;
     end;
   end;
 end;

destructor TLinkAreaForward.Done;
 begin
  DisposeStr(AreaName);

  inherited Done;
 end;

{ TLinker }

constructor TLinker.Parse(const AEx: PLinkerEx);
 var
  S: String;
 begin
  inherited Init;

  ParseInit;

  Ex:=AEx;

  Line:=0;

  while not Ex^.Eof do
   begin
    Inc(Line);

    Ex^.GetLine(S);

    TrimEx(S);

    if (S = '') or (S[1] = ';') then
     Continue;

    ParseLine(S);
   end;

  ParseFlush;

  ParseClose;

  ParseFinish;
 end;

constructor TLinker.Export(const AEx: PLinkerEx);
 begin
  inherited Init;

  Ex:=AEx;

  ExportLine('; ' + Title + ' v' + Version + ', created at ' + GetBinkDateTime + ', configuration file');
  ExportLine(';');

  ExportHandler;

  Ex^.Exchange;
 end;

procedure TLinker.ParseInit;
 begin
 end;

procedure TLinker.ParseLine(const S: String);
 var
  Keyword, Value: String;
 begin
  Keyword:=ExtractWord(1, S, [' ']);

  Value:=GetAllAfterSpace(S, 1);

  StUpcaseEx(Keyword);

  TrimEx(Value);

  if ParseIsOpeningKeyword(Keyword) then
   begin
    ParseFlush;

    ParseClose;

    ParseOpen(Keyword, Value);
   end
  else
   ParseHandle(Keyword, Value);
 end;

procedure TLinker.Error(const Message: String);
 begin
  if Line = -1 then
   Fatal('!', Message)
  else
   Fatal('!', Ex^.GetFName + '(' + Long2Str(Line) + '): ' + Message);
 end;

function TLinker.ParseString(S: String): String;
 begin
  TrimEx(S);

  if S[1] <> '"' then
   begin
    Error('string error [no initial ''"'']');

    Exit;
   end;

  System.Delete(S, 1, 1);

  if S[Length(S)] <> '"' then
   begin
    Error('string error [no final ''"'']');

    Exit;
   end;

  Dec(S[0]);

  ReplaceEx(S, '""', '"');

  ReplaceMacros(S);

  ParseString:=S;
 end;

function TLinker.UnparseString(S: String): String;
 begin
  ReplaceEx(S, '"', '""');

  UnparseString:='"' + S + '"';
 end;

function TLinker.ParseStringToken(var Value: String): String;
 var
  Mode: (pmNormal, pmText);
  K, OriginalLength: Byte;
  R: String;
 begin
  TrimEx(Value);

  if Value = '' then
   begin
    Error('string token expected');

    Exit;
   end;

  if Value[1] <> '"' then
   begin
    Error('" expected');

    Exit;
   end;

  Delete(Value, 1, 1);

  Mode:=pmText;

  R:='';

  OriginalLength:=Length(Value);

  for K:=1 to OriginalLength do
   case Value[K] of
    '"':
     case Mode of
      pmNormal:
       begin
        R:=R + '"';

        Mode:=pmText;
       end;
      pmText:
       Mode:=pmNormal;
     end;
    ' ':
     if Mode = pmNormal then
      begin
       Delete(Value, 1, K - 1);

       Break;
      end
     else
      R:=R + ' ';
   else
    if Mode = pmNormal then
     begin
      Error('space or second " expected');

      Exit;
     end
    else
     R:=R + Value[K];
   end;

  if Mode <> pmNormal then
   begin
    Error('unclosed string value (" expected)');

    Exit;
   end;

  if K >= OriginalLength then
   Value:=''
  else
   TrimEx(Value);

  ReplaceMacros(R);

  ParseStringToken:=R;
 end;

function TLinker.ParseBoolean(S: String): Boolean;
 begin
  StUpcaseEx(S);

  TrimEx(S);

  if S = 'YES' then
   ParseBoolean:=True
  else
   if S = 'NO' then
    ParseBoolean:=False
   else
    Error('"YES" or "NO". nothing else.');
 end;

function TLinker.UnparseBoolean(const B: Boolean): String;
 begin
  if B then
   UnparseBoolean:='Yes'
  else
   UnparseBoolean:='No';
 end;

procedure TLinker.ParseAreaStyle(S: String; const AreaFormat: PAreaFormat);
 begin
  TrimEx(S);

  StUpcaseEx(S);

  if S = 'UNDEFINED' then AreaFormat^.Style:=asUndefined else
  if S = 'NETMAIL' then AreaFormat^.Style:=asNetmail else
  if S = 'ECHOMAIL' then AreaFormat^.Style:=asEchomail else
  if S = 'LOCAL' then AreaFormat^.Style:=asLocal else
   Error('area style must be "Netmail", "Echomail" or "Local" only');
 end;

procedure TLinker.ParseAreaFormat(S: String; const AreaFormat: PAreaFormat);
 var
  mbi: PMessageBaseInterface;
 begin
  TrimEx(S);

  StUpcaseEx(S);

  mbi:=mbis^.SeekByName(S, AreaFormat^.Format);

  if mbi = nil then
   Error('unknown area format "' + S + '" specified');
 end;

procedure TLinker.ParseAreaPath(S: String; const AreaFormat: PAreaFormat);
 begin
  AreaFormat^.Path:=ParseString(S);
 end;

function TLinker.UnparseAreaStyle(const AreaFormat: PAreaFormat): String;
 begin
  case AreaFormat^.Style of
   asUndefined: UnparseAreaStyle:='Undefined';
   asNetmail: UnparseAreaStyle:='Netmail';
   asEchomail: UnparseAreaStyle:='Echomail';
   asLocal: UnparseAreaStyle:='Local';
  end;
 end;

function TLinker.UnparseAreaFormat(const AreaFormat: PAreaFormat): String;
 var
  mbi: PMessageBaseInterface;
 begin
  mbi:=mbis^.At(AreaFormat^.Format);

  if mbi = nil then
   UnparseAreaFormat:='Passthrough'
  else
   UnparseAreaFormat:=mbi^.FullName^;
 end;

function TLinker.UnparseAreaPath(const AreaFormat: PAreaFormat): String;
 begin
  UnparseAreaPath:=UnparseString(AreaFormat^.Path);
 end;

function TLinker.ParseSize(S: String): Longint;
 var
  Multiplier, Size: Longint;
 begin
  StLocaseEx(S);

  if Copy(S, Length(S) - 1, 2) = 'mb' then
   begin
    Multiplier:=1024 * 1024;

    Dec(S[0], 2);
   end
  else
   if Copy(S, Length(S) - 1, 2) = 'kb' then
    begin
     Multiplier:=1024;

     Dec(S[0], 2);
    end
   else
    Multiplier:=1;

  if not Str2Longint(S, Size) then
   Error('"' + S + '" is not valid size (X, Xkb or Xmb only are valid)')
  else
   ParseSize:=Size * Multiplier;
 end;

function TLinker.UnparseSize(const Size: Longint): String;
 begin
  if Size <= 16 * 1024 then
   UnparseSize:=Long2Str(Size)
  else
   if Size <= 1024 * 1024 then
    UnparseSize:=Long2Str(Size div 1024) + 'kb'
   else
    UnparseSize:=Long2Str(Size div 1024 div 1024) + 'mb';
 end;

function TLinker.ParseAreaFlags(S: String): Longint;
 var
  Flags, K: Longint;
 begin
  StUpcaseEx(S);

  Flags:=0;

  for K:=1 to Length(S) do
   case S[K] of
    'R': Flags:=Flags or laRead;
    'W': Flags:=Flags or laWrite;
    'P': Flags:=Flags or laPassive;
    'U': Flags:=Flags or laUnsubscribed;
   else
    Error('unrecognized flag "' + S[K] + '"');
   end;

  ParseAreaFlags:=Flags;
 end;

function TLinker.UnparseAreaFlags(const Flags: Longint): String;
 var
  S: String;
 begin
  S:='';

  if Flags and laRead = laRead then S:=S + 'R';
  if Flags and laWrite = laWrite then S:=S + 'W';
  if Flags and laPassive = laPassive then S:=S + 'P';
  if Flags and laUnsubscribed = laUnsubscribed then S:=S + 'U';

  UnparseAreaFlags:=S;
 end;

function TLinker.ParseNumber(S: String): Longint;
 var
  Number: Longint;
 begin
  TrimEx(S);

  if not Str2Longint(S, Number) then
   Error('unable to parse number "' + S + '"');

  ParseNumber:=Number;
 end;

function TLinker.UnparseNumber(const Number: Longint): String;
 begin
  UnparseNumber:=Long2Str(Number);
 end;

function TLinker.ParseWord(var Value: String): String;
 var
  K: Byte;
 begin
  TrimEx(Value);

  K:=Pos(' ', Value);

  if K = 0 then
   begin
    ParseWord:=Value;

    Value:='';
   end
  else
   begin
    ParseWord:=Copy(Value, 1, K - 1);

    Delete(Value, 1, K);

    TrimEx(Value);
   end;
 end;

procedure TLinker.ParseDateTime(const Value: String; var DT: TDateTime);
 var
  Time: Longint;
 begin
  if not Str2Longint('$' + Value, Time) then
   Error('unable to parse hexadecimal unixtime "' + Value + '"');

  UnixDateTimeToDateTime(Time, DT);
 end;

function TLinker.UnparseDateTime(const DT: TDateTime): String;
 var
  Time: Longint;
 begin
  DateTimeToUnixDateTime(DT, Time);

  UnparseDateTime:=HexL(Time);
 end;

procedure TLinker.ExportLine(const S: String);
 begin
  Ex^.PutLine(S);
 end;

{ abstract methods }

procedure TLinker.ParseOpen(const Keyword, Value: String);
 begin
  Abstract;
 end;

procedure TLinker.ParseHandle(const Keyword, Value: String);
 begin
  Abstract;
 end;

procedure TLinker.ParseClose;
 begin
  Abstract;
 end;

procedure TLinker.ParseFlush;
 begin
  Abstract;
 end;

procedure TLinker.ParseFinish;
 begin
 end;

function TLinker.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  Abstract;
 end;

procedure TLinker.ExportHandler;
 begin
  Abstract;
 end;

{ TVirtualLinker }

procedure TVirtualLinker.ResetError;
 begin
  LastError:='';
 end;

function TVirtualLinker.GetError: String;
 begin
  GetError:=LastError;
 end;

function TVirtualLinker.WasError: Boolean;
 begin
  WasError:=LastError <> '';
 end;

procedure TVirtualLinker.Error(const Message: String);
 begin
  LastError:=Message;
 end;

{ TStubLinker }

procedure TStubLinker.ResetError;
 begin
 end;

function TStubLinker.GetError: String;
 begin
  GetError:=HostAPI.GetError;
 end;

function TStubLinker.WasError: Boolean;
 begin
  WasError:=HostAPI.Error;
 end;

procedure TStubLinker.Error(const Message: String);
 begin
  Fatal('!', Message);
 end;

{ TStubSoftLinker }

procedure TStubSoftLinker.ResetError;
 begin
 end;

function TStubSoftLinker.GetError: String;
 begin
  GetError:=HostAPI.GetError;
 end;

function TStubSoftLinker.WasError: Boolean;
 begin
  WasError:=HostAPI.Error;
 end;

procedure TStubSoftLinker.Error(const Message: String);
 begin
  HostAPI.SetError(Message);
 end;

{ TAreasLinker }

procedure TAreasLinker.ParseOpen(const Keyword, Value: String);
 var
  Name: String;
 procedure HandleAreaOpen(const Plugin: PPlugin); far;
  var
   Data: packed record
    Area, Linker: Pointer;
   end;
  begin
   if (@Plugin^.PluginHandleAreaSwitch <> nil) and (@Plugin^.PluginHandleCommand <> nil) then
    begin
     Data.Area:=Area;
     Data.Linker:=@Self;

     Plugin^.PluginHandleCommand(jtpcAreaSectionStart, Longint(@Data));
    end;
  end;
 var
  Index, IndexJunk: xInteger;
 begin
  Name:=ParseString(Value);

  StUpcaseEx(Name);

  if Areas^.Search(@Name, Index) or KilledAreas^.Search(@Name, IndexJunk) then
   Error('area ' + Name + ' already defined');

  if Name = '' then
   Error('area cann''t have empty name');

  Area:=New(PArea, Init(Name));

  Areas^.AtInsert(Index, Area);

  cbcAreaSection^.ForEach(@HandleAreaOpen);

  Configuration.OriginalAreasOrder^.Insert(NewStr(Name));
 end;

procedure TAreasLinker.ParseHandle(const Keyword, Value: String);
 function HandleAreaSwitch(const Plugin: PPlugin): Boolean; far;
  begin
   if @Plugin^.PluginHandleAreaSwitch <> nil then
    HandleAreaSwitch:=Plugin^.PluginHandleAreaSwitch(Area, Keyword, Value, @Self)
   else
    HandleAreaSwitch:=False;
  end;
 begin
  if Keyword = 'KILLEDAREA' then
   ParseKILLEDAREA(Value)
  else
   begin
    if Area = nil then
     Error('AREA keyword must be specified before any other keyword');

    if Area^.Killed then
     Error('no any keywords allowed for dead area')
    else
     if Keyword = 'DESC' then ParseDESC(Value) else
     if Keyword = 'BASE' then ParseBASE(Value) else
     if Keyword = 'PURGEDAYS' then ParsePURGEDAYS(Value) else
     if Keyword = 'PURGEMESSAGES' then ParsePURGEMESSAGES(Value) else
     if Keyword = 'UPLINK' then ParseUPLINK(Value) else
     if PluginsPool^.FirstThat(@HandleAreaSwitch) = nil then
      Error('unknown keyword "' + Keyword + '"');
   end;
 end;

procedure TAreasLinker.ParseClose;
 procedure HandleAreaClose(const Plugin: PPlugin); far;
  var
   Data: packed record
    Area, Linker: Pointer;
   end;
  begin
   if (@Plugin^.PluginHandleAreaSwitch <> nil) and (@Plugin^.PluginHandleCommand <> nil) and (Area <> nil) then
    begin
     Data.Area:=Area;
     Data.Linker:=@Self;

     Plugin^.PluginHandleCommand(jtpcAreaSectionEnd, Longint(@Data));
    end;
  end;
 begin
  cbcAreaSection^.ForEach(@HandleAreaClose);

  Area:=nil;
 end;

procedure TAreasLinker.ParseFlush;
 var
  S: String;
 begin
  if Area = nil then
   Exit;

  if not Area^.Valid(S) then
   Error(Area^.Name^ + ': ' + S);
 end;

procedure TAreasLinker.ParseFinish;
 begin
 end;

function TAreasLinker.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  ParseIsOpeningKeyword:=Keyword = 'AREA';
 end;

procedure TAreasLinker.ExportHandler;
 procedure ExportArea(const Area: PArea); far;
  procedure DoPluginExport(const Plugin: PPlugin); far;
   begin
    if @Plugin^.PluginExportAreaSwitches <> nil then
     Plugin^.PluginExportAreaSwitches(Area, @Self);
   end;
  begin
   ExportLine('');

   ExportLine('Area ' + UnparseString(Area^.Name^));

   if Area^.Desc <> nil then
    ExportLine(' Desc ' + UnparseString(Area^.Desc^));

   ExportLine(' Base ' + UnparseAreaStyle(@Area^.Format) + ' ' +
                         UnparseAreaFormat(@Area^.Format) + ' ' +
                         UnparseAreaPath(@Area^.Format));

   if not IsCleanAddress(Area^.Uplink) then
    ExportLine(' Uplink ' + AddressToStrEx(Area^.Uplink));

   PluginsPool^.ForEach(@DoPluginExport);
  end;
 procedure ExportKilledArea(const Area: PArea); far;
  begin
   if Area^.Killed and (Area^.KilledAt > Configuration.RememberDead) and (Areas^.Seek(Area^.Name^) = nil) then
    ExportLine('KilledArea ' + UnparseString(Area^.Name^) + ' ' + HexL(Area^.KilledAt));
  end;
 var
  SortedAreas: PAreas;
 procedure CopyToSorted(Item: Pointer); far;
  begin
   SortedAreas^.Insert(Item);
  end;
 procedure ExportHeader(const Plugin: PPlugin); far;
  begin
   if @Plugin^.PluginExportAreasHeader <> nil then
    Plugin^.PluginExportAreasHeader(@Self);
  end;
 var
  AArea: PArea;
 begin
  ExportLine('; general syntax:');
  ExportLine(';');
  ExportLine('; Area "name"');
  ExportLine(';  Base <style> <format> "path"');
  ExportLine(';  Desc "description"');
  ExportLine(';');
  ExportLine('; where <style> - netmail, echomail or local');
  ExportLine(';       <format> - msg, squish, jam or something else');
  ExportLine(';');

  PluginsPool^.ForEach(@ExportHeader);

  case Configuration.SortAreasBy of
   sabType:
    begin
     SortedAreas:=New(PSortedAreas, Init(Areas^.Count, $10));

     Areas^.ForEach(@CopyToSorted);

     SortedAreas^.ForEach(@ExportArea);

     Dispose(SortedAreas, Done);
    end;
   sabNone:
    begin
     SortedAreas:=New(PClonedAreas, Init(Areas^.Count, $10));

     Areas^.ForEach(@CopyToSorted);

     while Configuration.OriginalAreasOrder^.Count > 0 do
      begin
       AArea:=SortedAreas^.Seek(PString(Configuration.OriginalAreasOrder^.At(0))^);

       if AArea <> nil then
        begin
         ExportArea(AArea);

         SortedAreas^.Free(AArea);
        end;

       Configuration.OriginalAreasOrder^.AtFree(0);
      end;

     SortedAreas^.ForEach(@ExportArea);

     Dispose(SortedAreas, Done);
    end;
  else
   Areas^.ForEach(@ExportArea);
  end;

  if KilledAreas^.Count <> 0 then
   begin
    ExportLine('');

    KilledAreas^.ForEach(@ExportKilledArea);
   end;
 end;

{ private methods }

procedure TAreasLinker.ParseDESC(const Value: String);
 begin
  Area^.SetDesc(ParseString(Value));
 end;

procedure TAreasLinker.ParseBASE(Value: String);
 var
  S: String;
 begin
  ParseAreaStyle(ExtractWord(1, Value, [' ']), @Area^.Format);

  ParseAreaFormat(ExtractWord(2, Value, [' ']), @Area^.Format);

  Value:=GetAllAfterSpace(Value, 1);

  Value:=GetAllAfterSpace(Value, 1);

  ParseAreaPath(Value, @Area^.Format);
 end;

procedure TAreasLinker.ParsePURGEDAYS(const Value: String);
 begin
 end;

procedure TAreasLinker.ParsePURGEMESSAGES(const Value: String);
 begin
 end;

procedure TAreasLinker.ParseUPLINK(const Value: String);
 begin
  if not StrToAddress(Value, Area^.Uplink) then
   Error('unable to parse address "' + Value + '"');
 end;

procedure TAreasLinker.ParseKILLEDAREA(Value: String);
 var
  Name: String;
  Index: xInteger;
 begin
  Name:=ParseStringToken(Value);

  StUpcaseEx(Name);

  if (Areas^.Seek(Name) <> nil) or KilledAreas^.Search(@Name, Index) then
   Exit;

  if Name = '' then
   Error('area cann''t have empty name');

  Area:=New(PArea, Init(Name));

  Area^.Killed:=True;

  if not Str2Longint('$' + ParseWord(Value), Area^.KilledAt) then
   Error('unable to parse killed unix date-time');

  KilledAreas^.AtInsert(Index, Area);

  Area:=nil;
 end;

{ TLinksLinker }

procedure TLinksLinker.ParseOpen(const Keyword, Value: String);
 var
  Address: TAddress;
 procedure HandleLinkOpen(const Plugin: PPlugin); far;
  var
   Data: packed record
    Link, Linker: Pointer;
   end;
  begin
   if (@Plugin^.PluginHandleLinkSwitch <> nil) and (@Plugin^.PluginHandleCommand <> nil) then
    begin
     Data.Link:=Link;
     Data.Linker:=@Self;

     Plugin^.PluginHandleCommand(jtpcLinkSectionStart, Longint(@Data));
    end;
  end;
 begin
  ParseAddress(Value, Address);

  if Links^.Seek(Address) <> nil then
   Error('link ' + AddressToStrEx(Address) + ' already defined');

  Link:=New(PLink, Init(Address));

  Links^.Insert(Link);

  cbcLinkSection^.ForEach(@HandleLinkOpen);

  Configuration.OriginalLinksOrder^.Insert(NewAddress(Address));
 end;

procedure TLinksLinker.ParseHandle(const Keyword, Value: String);
 function HandleLinkSwitch(const Plugin: PPlugin): Boolean; far;
  begin
   if @Plugin^.PluginHandleLinkSwitch <> nil then
    HandleLinkSwitch:=Plugin^.PluginHandleLinkSwitch(Link, Keyword, Value, @Self)
   else
    HandleLinkSwitch:=False;
  end;
 begin
  if Link = nil then
   Error('LINK keyword must be specified before any other keyword');

  if Keyword = 'AREA' then ParseAREA(Value) else
  if Keyword = 'AKA' then ParseAKA(Value) else
  if Keyword = 'INPASSWORD' then ParseINPASSWORD(Value) else
  if Keyword = 'OUTPASSWORD' then ParseOUTPASSWORD(Value) else
  if Keyword = 'ARCHIVER' then ParseARCHIVER(Value) else
  if Keyword = 'MODE' then ParseMODE(Value) else
  if Keyword = 'MAXBUNDLESIZE' then ParseMAXBUNDLESIZE(Value) else
  if Keyword = 'MAXPACKETSIZE' then ParseMAXPACKETSIZE(Value) else
  if PluginsPool^.FirstThat(@HandleLinkSwitch) = nil then
   Error('unknown keyword "' + Keyword + '"');
 end;

procedure TLinksLinker.ParseClose;
 procedure HandleLinkClose(const Plugin: PPlugin); far;
  var
   Data: packed record
    Link, Linker: Pointer;
   end;
  begin
   if (@Plugin^.PluginHandleLinkSwitch <> nil) and (@Plugin^.PluginHandleCommand <> nil) and (Link <> nil) then
    begin
     Data.Link:=Link;
     Data.Linker:=@Self;

     Plugin^.PluginHandleCommand(jtpcLinkSectionEnd, Longint(@Data));
    end;
  end;
 begin
  cbcLinkSection^.ForEach(@HandleLinkClose);

  Link:=nil;
 end;

procedure TLinksLinker.ParseFlush;
 var
  S: String;
 begin
  if Link = nil then
   Exit;

  if not Link^.Valid(S) then
   Error(AddressToStrEx(Link^.Address) + ': ' + S);
 end;

procedure TLinksLinker.ParseFinish;
 begin
 end;

function TLinksLinker.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  ParseIsOpeningKeyword:=Keyword = 'ADDRESS';
 end;

procedure TLinksLinker.ExportHandler;
 procedure ExportLink(const Link: PLink); far;
  procedure ExportLinkArea(const LinkArea: PLinkArea); far;
   begin
    if not LinkArea^.Meaningless then
     ExportLine(' Area ' + UnparseAreaFlags(LinkArea^.GetFlags) + ' ' + UnparseString(LinkArea^.Area^.Name^));
   end;
  procedure DoPluginExport(const Plugin: PPlugin); far;
   begin
    if @Plugin^.PluginExportLinkSwitches <> nil then
     Plugin^.PluginExportLinkSwitches(Link, @Self);
   end;
  var
   SortedLink: PSortedLink;
  procedure CopyToSorted(Item: Pointer); far;
   begin
    SortedLink^.Insert(Item);
   end;
  {$IFDEF DEBUGLINKEREXPORT}
  var
   Timer: Longint;
  {$ENDIF}
  begin
   {$IFDEF DEBUGLINKEREXPORT}
   lWrite('~', 'lle: ' + AddressToStrEx(Link^.Address));
   {$ENDIF}

   ExportLine('');

   ExportLine('Address ' + AddressToStrEx(Link^.Address));

   ExportLine(' Aka ' + AddressToStrEx(Link^.Aka));

   if Link^.GetPassword(lpIn, False) <> '' then
    ExportLine(' InPassword ' + UnparseString(Link^.GetPassword(lpIn, False)));

   if Link^.GetPassword(lpOut, False) <> '' then
    ExportLine(' OutPassword ' + UnparseString(Link^.GetPassword(lpOut, False)));

   ExportLine(' Archiver ' + UnparseString(Link^.Archiver^.Name^));

   ExportLine(' Mode ' + UnparseString(Link^.oml^.id^));

   if Link^.MaxBundleSize <> -1 then
    ExportLine(' MaxBundleSize ' + UnparseSize(Link^.MaxBundleSize));

   if Link^.MaxPacketSize <> -1 then
    ExportLine(' MaxPacketSize ' + UnparseSize(Link^.MaxPacketSize));

   {$IFDEF DEBUGLINKEREXPORT}
   Timer:=Clock;
   {$ENDIF}

   PluginsPool^.ForEach(@DoPluginExport);

   {$IFDEF DEBUGLINKEREXPORT}
   lWrite('~', 'lle: plugins: ' + Long2Str(Clock - Timer) + 'msec');
   {$ENDIF}

   if Configuration.SortAreaLinksBy <> salbNone then
    begin
     SortedLink:=New(PSortedLink, Init(Link));

     Link^.ForEach(@CopyToSorted);

     SortedLink^.ForEach(@ExportLinkArea);

     Dispose(SortedLink, Done);
    end
   else
    Link^.ForEach(@ExportLinkArea);
  end;
 var
  SortedLinks: PLinks;
 procedure CopyToSorted(const Link: PLink); far;
  begin
   SortedLinks^.Insert(Link);
  end;
 procedure ExportHeader(const Plugin: PPlugin); far;
  begin
   if @Plugin^.PluginExportLinksHeader <> nil then
    Plugin^.PluginExportLinksHeader(@Self);
  end;
 var
  ALink: PLink;
 begin
  {$IFDEF DEBUGLINKEREXPORT}
  lWrite('~', 'lle: start');
  {$ENDIF}

  ExportLine('; general syntax:');
  ExportLine(';');
  ExportLine('; Address <address>');
  ExportLine(';  Aka <address>');
  ExportLine(';  InPassword "password"');
  ExportLine(';  OutPassword "password"');
  ExportLine(';  Archiver "archiver_id"');
  ExportLine(';  Mode "oml"');
  ExportLine(';');
  ExportLine('; use OMINFO commandline switch or documentation to obtain the information');
  ExportLine('; about supported outbound mode links');
  ExportLine(';');
  ExportLine('; link''s subscribe looks like this:');
  ExportLine(';  Area flags "areaname"');
  ExportLine(';');
  ExportLine('; where flags - combination of R (readable), W (writeable), P (passive)');
  ExportLine('; or U (unsubscribed)');
  ExportLine(';');

  PluginsPool^.ForEach(@ExportHeader);

  case Configuration.SortLinksBy of
   slbNone:
    begin
     SortedLinks:=New(PClonedLinks, Init(Links^.Count, $10));

     Links^.ForEach(@CopyToSorted);

     while Configuration.OriginalLinksOrder^.Count > 0 do
      begin
       ALink:=SortedLinks^.Seek(PAddress(Configuration.OriginalLinksOrder^.At(0))^);

       if ALink <> nil then
        begin
         ExportLink(ALink);

         SortedLinks^.Free(ALink);
        end;

       Configuration.OriginalLinksOrder^.AtFree(0);
      end;

     SortedLinks^.ForEach(@ExportLink);

     Dispose(SortedLinks, Done);
    end;
  else
   Links^.ForEach(@ExportLink);
  end;

  {$IFDEF DEBUGLINKEREXPORT}
  lWrite('~', 'lle: end');
  {$ENDIF}
 end;

{ private methods }

procedure TLinksLinker.ParseADDRESS(const S: String; var Address: TAddress);
 begin
  if not StrToAddress(S, Address) then
   Error('unable to parse address "' + S + '"');
 end;

procedure TLinksLinker.ParseAKA(const Value: String);
 begin
  if not StrToAddress(Value, Link^.Aka) then
   Error('unable to parse address "' + Value + '"')
  else
   if not Configuration.IsOurAddress(Link^.Aka) then
    Error(AddressToStrEx(Link^.Aka) + ' is not defined as system address');
 end;

procedure TLinksLinker.ParseAREA(const Value: String);
 var
  Flags: Longint;
  Area: PArea;
  S: String;
  K: Byte;
 begin
  Flags:=ParseAreaFlags(ExtractWord(1, Value, [' ']));

  if Flags = 0 then
   Error('flags must be specified');

  S:=StUpcase(ParseString(GetAllAfterSpace(Value, 1)));

  Area:=Areas^.Seek(S);

  if Area = nil then
   Error('reference to undefined area "' + S + '"');

  if Area^.Format.Style = asNetmail then
   Error('links couldn''t be subscribed to netmail');

  Link^.Insert(New(PLinkArea, Init(Area, Flags, Link)));
 end;

procedure TLinksLinker.ParseINPASSWORD(const Value: String);
 begin
  DisposeStr(Link^.InPassword);

  Link^.InPassword:=NewStr(ParseString(Value));
 end;

procedure TLinksLinker.ParseOUTPASSWORD(const Value: String);
 begin
  DisposeStr(Link^.OutPassword);

  Link^.OutPassword:=NewStr(ParseString(Value));
 end;

procedure TLinksLinker.ParseARCHIVER(const Value: String);
 begin
  Link^.Archiver:=Archivers^.Lookup(ParseString(Value));

  if Link^.Archiver = nil then
   Error('reference to undefined archiver "' + ParseString(Value) + '"');
 end;

procedure TLinksLinker.ParseMODE(const Value: String);
 begin
  ParseOutboundModeLink(@Self, ParseString(Value), Link^.oml);
 end;

procedure TLinksLinker.ParseMAXBUNDLESIZE(const Value: String);
 begin
  Link^.MaxBundleSize:=ParseSize(Value);
 end;

procedure TLinksLinker.ParseMAXPACKETSIZE(const Value: String);
 begin
  Link^.MaxPacketSize:=ParseSize(Value);
 end;

{ TCompressLinker }

procedure TCompressLinker.ParseOpen(const Keyword, Value: String);
 var
  Name: String;
 begin
  Name:=ParsePreprocess(Value);

  TrimEx(Name);

  StUpcaseEx(Name);

  if Archivers^.Lookup(Name) <> nil then
   Error('archiver "' + Name + '" already defined');

  Archiver:=New(PArchiver, Init);

  Archivers^.Insert(Archiver);

  Archiver^.Name:=NewStr(Name);

  if Archiver^.Name = nil then
   Error('archiver''s name is not defined');
 end;

procedure TCompressLinker.ParseHandle(const Keyword, Value: String);
 begin
  if Archiver = nil then
   Error('ARCHIVER keyword must be specified before any other keyword');

  if Keyword = 'EXTENSION' then else
  if Keyword = 'VIEW' then else
  if Keyword = 'END' then else
  if Keyword = 'IDENT' then ParseIDENT(ParsePreprocess(Value)) else
  if Keyword = 'ADD' then ParseADD(ParsePreprocess(Value)) else
  if Keyword = 'EXTRACT' then ParseEXTRACT(ParsePreprocess(Value)) else
  if (Keyword = 'DOS') or (Keyword = 'W32') or (Keyword = 'OS2') then ParseOS(Keyword, ParsePreprocess(Value)) else
   Error('unknown keyword "' + Keyword + '"');
 end;

procedure TCompressLinker.ParseClose;
 begin
  Archiver:=nil;
 end;

procedure TCompressLinker.ParseFlush;
 var
  RC: String;
 begin
  if Archiver = nil then
   Exit;

  if not Archiver^.Valid(RC) then
   Error(RC);
 end;

function TCompressLinker.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  ParseIsOpeningKeyword:=Keyword = 'ARCHIVER';
 end;

{ private methods }

procedure TCompressLinker.ParseIDENT(const Value: String);
 var
  S: String;
  K: Longint;
 begin
  if Pos(',', Value) = 0 then
   Error('syntax error');

  Str2Longint(Copy(Value, 1, Pos(',', Value) - 1), Archiver^.IdentOffset);

  S:=Copy(Value, Pos(',', Value) + 1, 255);

  Archiver^.IdentSize:=Length(S) div 2;

  GetMem(Archiver^.Ident, Archiver^.IdentSize);

  K:=0;

  while Length(S) > 1 do
   begin
    if not Str2Byte('$' + Copy(S, 1, 2), Archiver^.Ident^[K]) then
     Error('syntax error');

    Delete(S, 1, 2);

    Inc(K);

    if K > Archiver^.IdentSize then
     Error('syntax error');
   end;

  if S <> '' then
   Error('syntax error');
 end;

procedure TCompressLinker.ParseADD(const Value: String);
 begin
  if Archiver^.Add = nil then
   begin
    if (Value = JustFilename(Value)) and (Configuration.ArchiversPath <> nil) then
     Archiver^.Add:=NewStr(Configuration.ArchiversPath^ + Value)
    else
     Archiver^.Add:=NewStr(Value);
   end;
 end;

procedure TCompressLinker.ParseEXTRACT(const Value: String);
 begin
  if Archiver^.Extract = nil then
   begin
    if (Value=JustFilename(Value)) and (Configuration.ArchiversPath<>nil) then
     Archiver^.Extract:=NewStr(Configuration.ArchiversPath^ + Value)
    else
     Archiver^.Extract:=NewStr(Value);
   end;
 end;

procedure TCompressLinker.ParseOS(const Keyword, Value: String);
 begin
  if Keyword = OS then
   ParseLine(Value);
 end;

function TCompressLinker.ParsePreprocess(const S: String): String;
 function Fix(S: String): String;
  begin
   TrimEx(S);

   ReplaceChar(S, #9, ' ');

   Fix:=S;
  end;
 begin
  if Pos(';', S) = 0 then
   ParsePreprocess:=Fix(S)
  else
   ParsePreprocess:=Fix(Copy(S, 1, Pos(';', S) - 1));
 end;

{ TJTLinker }

procedure TJTLinker.ParseInit;
 begin
 end;

procedure TJTLinker.ParseOpen(const Keyword, Value: String);
 begin
 end;

procedure TJTLinker.ParseHandle(const Keyword, Value: String);
 begin
  if Keyword = 'RESTRICTION' then ParseRESTRICTION(Value) else
  if Keyword = 'REST' then ParseRESTRICTION(Value) else
  if Keyword = 'LINKSGROUP' then ParseLINKSGROUP(Value) else
  if Keyword = 'AREASGROUP' then ParseAREASGROUP(Value) else
  if Keyword = 'LGROUP' then ParseLINKSGROUP(Value) else
  if Keyword = 'AGROUP' then ParseAREASGROUP(Value) else
  if Keyword = 'ADDRESS' then ParseADDRESS(Value) else
  if Keyword = 'SYSOP' then ParseSYSOP(Value) else
  if Keyword = 'LOG' then ParseLOG(Value) else
  if Keyword = 'COMPRESSCFG' then ParseCOMPRESSCFG(Value) else
  if Keyword = 'ARCHIVERSPATH' then ParseARCHIVERSPATH(Value) else
  if Keyword = 'SCRIPTSPATH' then ParseSCRIPTSPATH(Value) else
  if Keyword = 'NETMAIL' then ParseNETMAIL(Value) else
  if Keyword = 'BADMAIL' then ParseBADMAIL(Value) else
  if Keyword = 'IMPORTLIST' then ParseIMPORTLIST(Value) else
  if Keyword = 'EXPORTLIST' then ParseEXPORTLIST(Value) else
  if Keyword = 'ORIGIN' then ParseORIGIN(Value) else
  if Keyword = 'TEARLINE' then ParseTEARLINE(Value) else
  if Keyword = 'MAXDUPEBASESIZE' then ParseMAXDUPEBASESIZE(Value) else
  if Keyword = 'MAXPACKETSIZE' then ParseMAXPACKETSIZE(Value) else
  if Keyword = 'MAXBUNDLESIZE' then ParseMAXBUNDLESIZE(Value) else
  if Keyword = 'PLUGINSCONFIGURATION' then ParsePLUGINSCONFIGURATION(Value) else
  if Keyword = 'KILLRWU' then ParseKILLRWU(Value) else
  if Keyword = 'SORTAREASBY' then ParseSORTAREASBY(Value) else
  if Keyword = 'SORTLINKSBY' then ParseSORTLINKSBY(Value) else
  if Keyword = 'SORTAREALINKSBY' then ParseSORTAREALINKSBY(Value) else
  if Keyword = 'TEMPATTACHES' then ParseTEMPATTACHES(Value) else
  if Keyword = 'QUIET' then ParseQUIET(Value) else
  if Keyword = 'MAXOPENEDAREAS' then ParseMAXOPENEDAREAS(Value) else
  if Keyword = 'REMEMBERDEAD' then ParseREMEMBERDEAD(Value) else
  if Keyword = 'UTC' then ParseUTC(Value) else
  if Keyword = 'COMMONRESOURCES' then ParseCOMMONRESOURCES(Value) else
  if Keyword = 'INBOUND' then ParseINBOUND(Value) else
  if Keyword = 'BADINBOUND' then ParseBADINBOUND(Value) else
  if Keyword = 'TEMPINBOUND' then ParseTEMPINBOUND(Value) else
  if Keyword = 'BASEINBOUND' then ParseBASEINBOUND(Value) else
  if Keyword = 'LOCALINBOUND' then ParseLOCALINBOUND(Value) else
  if Keyword = 'LOAD' then else
  if Keyword = 'RESTRICTIONLINKSREGEXP' then else
  if Keyword = 'RESTRICTIONAREASREGEXP' then else
  if Keyword = 'RESTRICTIONLINKSREGEXPNODEWITHZERO' then else
  if Keyword = 'DEFAULTFORMATWRITER' then ParseDEFAULTFORMATWRITER(Value) else
  if Keyword = 'DEFAULTFORMATOUTPROCESSOR' then ParseDEFAULTFORMATOUTPROCESSOR(Value) else
  if Keyword = 'DEBUGCALLBACK' then ParseDEBUGCALLBACK(Value) else
  if Keyword = 'INCLUDE' then ParseINCLUDE(Value) else
   Error('unknown keyword "' + Keyword + '"');
 end;

procedure TJTLinker.ParseClose;
 begin
 end;

procedure TJTLinker.ParseFlush;
 begin
 end;

procedure TJTLinker.ParseFinish;
 begin
  Configuration.CheckValid(@Self);
 end;

function TJTLinker.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  ParseIsOpeningKeyword:=False;
 end;

destructor TJTLinker.Done;
 begin
  Configuration.CheckForwards(@Self);

  inherited Done;
 end;

{ private }

procedure TJTLinker.ParseADDRESS(const Value: String);
 var
  Address: PAddress;
 begin
  if Trim(Value) = '' then
   Error('syntax error');

  New(Address);

  ClearAddress(Address^);

  if not StrToAddress(Value, Address^) then
   Error('unable to parse address');

  if IsCleanAddress(Address^) then
   Error('syntax error');

  Configuration.Address^.Insert(Address);
 end;

procedure TJTLinker.ParseSYSOP(const Value: String);
 begin
  if ParseString(Value) = '' then
   Error('syntax error');

  Configuration.Sysop^.Insert(NewStr(ParseString(Value)));
 end;

procedure TJTLinker.ParseLOG(const Value: String);
 begin
  DisposeStr(Configuration.Log);

  Configuration.Log:=NewStr(ParseString(Value));
 end;

procedure TJTLinker.ParseCOMPRESSCFG(const Value: String);
 begin
  DisposeStr(Configuration.CompressCfg);

  Configuration.CompressCfg:=NewStr(ParseString(Value));
 end;

procedure TJTLinker.ParseARCHIVERSPATH(const Value: String);
 begin
  DisposeStr(Configuration.ArchiversPath);

  Configuration.ArchiversPath:=NewStr(AddBackSlash(ParseString(Value)));
 end;

procedure TJTLinker.ParseSCRIPTSPATH(const Value: String);
 begin
  DisposeStr(Configuration.ScriptsPath);

  Configuration.ScriptsPath:=NewStr(AddBackSlash(ParseString(Value)));
 end;

procedure TJTLinker.ParseNETMAIL(const Value: String);
 begin
  LinkersForwards^.Insert(New(PAreaForward, Init(ParseString(Value), @Configuration.Netmail, Ex^.GetFName, Line)));
 end;

procedure TJTLinker.ParseBADMAIL(const Value: String);
 begin
  LinkersForwards^.Insert(New(PAreaForward, Init(ParseString(Value), @Configuration.Badmail, Ex^.GetFName, Line)));
 end;

procedure TJTLinker.ParseIMPORTLIST(const Value: String);
 begin
  DisposeStr(Configuration.ImportList);

  Configuration.ImportList:=NewStr(ParseString(Value));
 end;

procedure TJTLinker.ParseEXPORTLIST(const Value: String);
 begin
  DisposeStr(Configuration.ExportList);

  Configuration.ExportList:=NewStr(ParseString(Value));
 end;

procedure TJTLinker.ParseORIGIN(const Value: String);
 begin
  if ParseString(Value) = '' then
   Error('syntax error');

  Configuration.Origins^.Insert(NewStr(ParseString(Value)));
 end;

procedure TJTLinker.ParseTEARLINE(const Value: String);
 begin
  if ParseString(Value) = '' then
   Error('syntax error');

  Configuration.Tearlines^.Insert(NewStr('--- ' + ParseString(Value)));
 end;

procedure TJTLinker.ParseMAXDUPEBASESIZE(const Value: String);
 begin
  Configuration.MaxDupeBaseSize:=ParseNumber(Value);

  if Configuration.MaxDupeBaseSize < 0 then
   Error('syntax error');

  if Configuration.MaxDupeBaseSize > $400000 then
   Error('syntax error');
 end;

procedure TJTLinker.ParseMAXPACKETSIZE(const Value: String);
 begin
  Configuration.MaxPacketSize:=ParseSize(Value);

  if Configuration.MaxPacketSize = 0 then
   Configuration.MaxPacketSize:=-1
  else
   if Configuration.MaxPacketSize < 16 * 1024 then
    Error('16kb at least');
 end;

procedure TJTLinker.ParseMAXBUNDLESIZE(const Value: String);
 begin
  Configuration.MaxBundleSize:=ParseSize(Value);

  if Configuration.MaxBundleSize = 0 then
   Configuration.MaxBundleSize:=-1
  else
   if Configuration.MaxBundleSize < 64 * 1024 then
    Error('64kb at least');
 end;

procedure TJTLinker.ParsePLUGINSCONFIGURATION(const Value: String);
 begin
  DisposeStr(Configuration.PluginsConfiguration);

  Configuration.PluginsConfiguration:=NewStr(ParseString(Value));
 end;

procedure TJTLinker.ParseKILLRWU(const Value: String);
 begin
  Configuration.KillRWU:=ParseBoolean(Value);
 end;

procedure TJTLinker.ParseSORTAREASBY(Value: String);
 begin
  TrimEx(Value);
  StUpcaseEx(Value);

  if Value = 'NAME' then Configuration.SortAreasBy:=sabName else
  if Value = 'TYPE' then Configuration.SortAreasBy:=sabType else
  if Value = 'NONE' then Configuration.SortAreasBy:=sabNone else
   Error('syntax error');
 end;

procedure TJTLinker.ParseSORTLINKSBY(Value: String);
 begin
  TrimEx(Value);
  StUpcaseEx(Value);

  if Value = 'ADDRESS' then Configuration.SortLinksBy:=slbAddress else
  if Value = 'NONE' then Configuration.SortLinksBy:=slbNone else
   Error('syntax error');
 end;

procedure TJTLinker.ParseSORTAREALINKSBY(Value: String);
 begin
  TrimEx(Value);
  StUpcaseEx(Value);

  if Value = 'NAME' then Configuration.SortAreaLinksBy:=salbName else
  if Value = 'ACS' then Configuration.SortAreaLinksBy:=salbACS else
  if Value = 'NONE' then Configuration.SortAreaLinksBy:=salbNone else
   Error('syntax error');
 end;

procedure TJTLinker.ParseTEMPATTACHES(const Value: String);
 begin
  DisposeStr(Configuration.TempAttaches);

  Configuration.TempAttaches:=NewStr(AddBackSlash(ParseString(Value)));
 end;

procedure TJTLinker.ParseQUIET(const Value: String);
 begin
  Configuration.Quiet:=ParseBoolean(Value);
 end;

procedure TJTLinker.ParseMAXOPENEDAREAS(const Value: String);
 begin
  MaxOpenedAreas:=ParseNumber(Value);

  if MaxOpenedAreas < 3 then
   Error('MAXOPENEDAREAS must not be smaller than 3');
 end;

procedure TJTLinker.ParseREMEMBERDEAD(const Value: String);
 var
  Days, CurrentJulian: Longint;
  DT: TDateTime;
 begin
  Days:=ParseNumber(Value);

  if Days < 1 then
   Error('REMEMBERDEAD must not be smaller than 1');

  GetCurrentDateTime(DT);

  JulianToGregorian(GregorianToJulian(DT) - Days, DT.Year, DT.Month, DT.Day);

  DateTimeToUnixDateTime(DT, Configuration.RememberDead);
 end;

procedure TJTLinker.ParseUTC(const Value: String);
 begin
  Configuration.UTC:=ParseNumber(Value);
 end;

procedure TJTLinker.ParseCOMMONRESOURCES(const Value: String);
 var
  FName: String;
 begin
  FName:=ParseString(Value);

  if FName = '' then
   Error('invalid value');

  if Configuration.CommonResources <> nil then
   Error('COMMONRESOURCES already defined');

  Configuration.CommonResources:=rfCreate(FName, rffNone);

  if Configuration.CommonResources = nil then
   Error('failed to open/create COMMONRESOURCES resource file');
 end;

procedure TJTLinker.ParseINBOUND(const Value: String);
 begin
  Configuration.Inbounds^.Insert(NewStr(AddBackSlash(FExpand(ParseString(Value)))));
 end;

procedure TJTLinker.ParseBADINBOUND(const Value: String);
 begin
  DisposeStr(Configuration.BadInbound);

  Configuration.BadInbound:=NewStr(AddBackSlash(FExpand(ParseString(Value))));
 end;

procedure TJTLinker.ParseTEMPINBOUND(const Value: String);
 begin
  DisposeStr(Configuration.TempInbound);

  Configuration.TempInbound:=NewStr(AddBackSlash(FExpand(ParseString(Value))));
 end;

procedure TJTLinker.ParseBASEINBOUND(const Value: String);
 begin
  DisposeStr(Configuration.BaseInbound);

  Configuration.BaseInbound:=NewStr(AddBackSlash(FExpand(ParseString(Value))));
 end;

procedure TJTLinker.ParseLOCALINBOUND(const Value: String);
 begin
  DisposeStr(Configuration.LocalInbound);

  Configuration.LocalInbound:=NewStr(AddBackSlash(FExpand(ParseString(Value))));
 end;

procedure TJTLinker.ParseDEBUGCALLBACK(const Value: String);
 begin
  GlobalStorage^.Add('DebugCallback.' + ParseString(Value), Pointer(1), nil);
 end;

procedure TJTLinker.ParseRESTRICTION(const Value: String);
 begin
  restsParseRestriction(@Self, Value);
 end;

procedure TJTLinker.ParseLINKSGROUP(const Value: String);
 begin
  restsParseLinksGroup(@Self, Value);
 end;

procedure TJTLinker.ParseAREASGROUP(const Value: String);
 begin
  restsParseAreasGroup(@Self, Value);
 end;

procedure TJTLinker.ParseDEFAULTFORMATWRITER(Value: String);
 begin
  Value:=ParseStringToken(Value);

  StUpcaseEx(Value);

  Configuration.DefaultFormatWriter:=FormatWriters^.Seek(Value);

  if Configuration.DefaultFormatWriter = nil then
   Error('unknown format writer "' + Value + '"');
 end;

procedure TJTLinker.ParseDEFAULTFORMATOUTPROCESSOR(Value: String);
 begin
  Value:=ParseStringToken(Value);

  StUpcaseEx(Value);

  Configuration.DefaultFormatOutprocessor:=FormatOutprocessors^.Seek(Value);

  if Configuration.DefaultFormatOutprocessor = nil then
   Error('unknown format outprocessor "' + Value + '"');
 end;

procedure TJTLinker.ParseINCLUDE(Value: String);
 var
  FName: String;
  Aex: PLinkerExSimple;
 begin
  FName:=ParseStringToken(Value);

  Aex:=New(PLinkerExSimple, InitSingle(FName));

  Dispose(New(PJTLinkerInclude, Parse(Aex)));

  Dispose(Aex, Done);
 end;

{ TJTLinkerInclude }

procedure TJTLinkerInclude.ParseFinish;
 begin
 end;

{ TJTLinkerFirst }

procedure TJTLinkerFirst.ParseInit;
 begin
 end;

procedure TJTLinkerFirst.ParseOpen(const Keyword, Value: String);
 begin
 end;

procedure TJTLinkerFirst.ParseHandle(const Keyword, Value: String);
 begin
  if Keyword = 'LOAD' then ParseLOAD(Value) else
  if Keyword = 'RESTRICTIONLINKSREGEXP' then ParseRESTRICTIONLINKSREGEXP(Value) else
  if Keyword = 'RESTRICTIONAREASREGEXP' then ParseRESTRICTIONAREASREGEXP(Value) else
  if Keyword = 'RESTRICTIONLINKSREGEXPNODEWITHZERO' then ParseRESTRICTIONLINKSREGEXPNODEWITHZERO(Value) else
 end;

procedure TJTLinkerFirst.ParseClose;
 begin
 end;

procedure TJTLinkerFirst.ParseFlush;
 begin
 end;

procedure TJTLinkerFirst.ParseFinish;
 begin
 end;

function TJTLinkerFirst.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  ParseIsOpeningKeyword:=False;
 end;

{ private methods }

procedure TJTLinkerFirst.ParseLOAD(const Value: String);
 var
  S: String;
 begin
  S:=ParseString(Value);

  if S = '' then
   Error('syntax error')
  else
   PluginsLoadFirst^.Insert(NewStr(S));
 end;

procedure TJTLinkerFirst.ParseRESTRICTIONLINKSREGEXP(const Value: String);
 begin
  RestrictionLinksUseRegExp:=ParseBoolean(Value);
 end;

procedure TJTLinkerFirst.ParseRESTRICTIONAREASREGEXP(const Value: String);
 begin
  RestrictionAreasUseRegExp:=ParseBoolean(Value);
 end;

procedure TJTLinkerFirst.ParseRESTRICTIONLINKSREGEXPNODEWITHZERO(const Value: String);
 begin
  RestrictionLinksNodeWithZero:=ParseBoolean(Value);
 end;

{ TPluginsLinker }

procedure TPluginsLinker.ParseOpen(const Keyword, Value: String);
 var
  PluginName, S: String;
 begin
  S:=Value;

  PluginName:=ParseStringToken(S);

  if PluginName = '' then
   Plugin:=nil
  else
   begin
    Plugin:=pSeek(PluginName);

    S:=ParseWord(S);

    StUpcaseEx(S);

    if Plugin = nil then
     {$IFNDEF NOREACH}
     if S <> 'NOWARN' then
      LogWrite('p', 'Unreachable plugin "' + PluginName + '"')
     else
     {$ENDIF}
    else
     begin
      if @Plugin^.PluginHandleCommand <> nil then
       Plugin^.PluginHandleCommand(jtpcPluginSectionStart, Longint(@Self));

      Plugin^.Storage^.Add('PluginSectionDid', Pointer(1), nil);
     end;
   end;
 end;

procedure TPluginsLinker.ParseHandle(const Keyword, Value: String);
 begin
  if Keyword = 'INCLUDE' then ParseINCLUDE(Value) else
  if (Keyword = 'RESTRICTION') or (Keyword = 'REST') then Error('RESTRICTION keyword must be written in JT.CTL') else
   if Plugin <> nil then
    if @Plugin^.PluginHandleConfigSwitch <> nil then
     Plugin^.PluginHandleConfigSwitch(Keyword, Value, @Self)
    else
     Error('only comments allowed in this section');
 end;

procedure TPluginsLinker.ParseClose;
 begin
  if Plugin <> nil then
   begin
    if @Plugin^.PluginHandleCommand <> nil then
     Plugin^.PluginHandleCommand(jtpcPluginSectionEnd, Longint(@Self));

    Plugin:=nil;
   end;
 end;

procedure TPluginsLinker.ParseFlush;
 begin
 end;

procedure TPluginsLinker.ParseFinish;
 procedure CheckPluginSectionDid(const Plugin: PPlugin); far;
  begin
   if not LongBool(Plugin^.Storage^.GetData('PluginSectionDid')) then
    if @Plugin^.PluginHandleCommand <> nil then
     begin
      Plugin^.PluginHandleCommand(jtpcPluginSectionStart, Longint(@Self));
      Plugin^.PluginHandleCommand(jtpcPluginSectionEnd, Longint(@Self));
     end
    else
   else
    Plugin^.Storage^.Remove('PluginSectionDid');
  end;
 begin
  PluginsPool^.ForEach(@CheckPluginSectionDid);
 end;

function TPluginsLinker.ParseIsOpeningKeyword(const Keyword: String): Boolean;
 begin
  ParseIsOpeningKeyword:=Keyword = 'PLUGIN';
 end;

{ private methods }

procedure TPluginsLinker.ParseINCLUDE(Value: String);
 var
  FName: String;
  Aex: PLinkerExSimple;
 begin
  ParseClose;

  FName:=ParseStringToken(Value);

  Aex:=New(PLinkerExSimple, InitSingle(FName));

  Dispose(New(PPluginsLinkerInclude, Parse(Aex)));

  Dispose(Aex, Done);
 end;

{ TPluginsLinkerInclude }

procedure TPluginsLinkerInclude.ParseFinish;
 begin
 end;

{ InitStubLinkers }

procedure InitStubLinkers;
 begin
  StubLinker:=New(PStubLinker, Init);
  StubSoftLinker:=New(PStubSoftLinker, Init);
 end;

{ DoneStubLinkers }

procedure DoneStubLinkers;
 begin
  Dispose(StubSoftLinker, Done);
  Dispose(StubLinker, Done);
 end;

{ ParseOutboundModeLink }

procedure ParseOutboundModeLink(const Linker: PLinker; const id: String; var oml: POutboundModeLink);
 var
  rc: String;
 begin
  if oml <> nil then
   Dispose(oml, Done);

  oml:=New(POutboundModeLink, Init(id, rc));

  if oml = nil then
   Linker^.Error(rc);
 end;

end.
