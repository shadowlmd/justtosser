unit Restrict;

interface
uses
     Objects,

     Wizard,

     jtMHLcmn,

     PlugAPI,
     PlugSIDE,

     Common,
     Linker,
     Debug,

     jtRegExp,

     Storage;

{
 syntax:

 LinksGroup "groupname" <addrmask>
 AreasGroup "groupname" <areamask>

 Restriction <addrmask> <areamask> RestKeyword[s]

 addrmask == address || group:lg
 areamask == area || group:ag || uplink:address

 RestKeyword:
  [-]Name[:"Value"]

 Registered keywords: RestrictionKeywords
 Parsed restrictions: Restrictions
}

var
 restCaseSensitivePasswords     : Pointer;
 restDomain                     : Pointer;
 restDomainOutbound             : Pointer;
 restMainZone                   : Pointer;
 restEchoAka                    : Pointer;
 restNetAka                     : Pointer;

type
 PRestrictionKeyword = ^TRestrictionKeyword;
 TRestrictionKeyword = object(TObject)
  Name: PString;
  Flags, Used: Longint;
  ValueParser: TRestrictionValueParser;

  constructor Init(const AName: String; const AFlags: Longint; const AValueParser: TRestrictionValueParser);
  function IsBoolean: Boolean;
  function IsString: Boolean;
  destructor Done; virtual;
 end;

 PRestrictionKeywords = ^TRestrictionKeywords;
 TRestrictionKeywords = object(TStringCollection)
  function KeyOf(Item: Pointer): Pointer; virtual;
  procedure FreeItem(Item: Pointer); virtual;
 end;

 { links }

 PRestrictionLink = ^TRestrictionLink;
 TRestrictionLink = object(TObject)
  function Applicable(const Link: PAddress): Boolean; virtual;
 end;

 PRestrictionLinkMask = ^TRestrictionLinkMask;
 TRestrictionLinkMask = object(TRestrictionLink)
  constructor Init(const AMask: String; const Linker: PLinker);
 public
  function Applicable(const Link: PAddress): Boolean; virtual;
 private
  Mask: TAddress;
 end;

 PRestrictionLinkMaskRegExp = ^TRestrictionLinkMaskRegExp;
 TRestrictionLinkMaskRegExp = object(TRestrictionLink)
  constructor Init(const AMask: String; const Linker: PLinker);
  destructor Done; virtual;
 public
  function Applicable(const Link: PAddress): Boolean; virtual;
 private
  Mask: PString;
  RegExp: Pointer;
 end;

 PRestrictionGroupLink = ^TRestrictionGroupLink;

 PRestrictionLinkGroup = ^TRestrictionLinkGroup;
 TRestrictionLinkGroup = object(TRestrictionLink)
  constructor Init(const Linker: PLinker; const AGroup: String);
 public
  function Applicable(const Link: PAddress): Boolean; virtual;
 private
  Group: PRestrictionGroupLink;
 end;

 PRestrictionLinks = ^TRestrictionLinks;
 TRestrictionLinks = object(TCollection)
 end;

 { areas }

 PRestrictionArea = ^TRestrictionArea;
 TRestrictionArea = object(TObject)
  function Applicable(const Area: PString): Boolean; virtual;
 end;

 PRestrictionAreaMask = ^TRestrictionAreaMask;
 TRestrictionAreaMask = object(TRestrictionArea)
  constructor Init(const AMask: String; const Linker: PLinker);
  destructor Done; virtual;
 public
  function Applicable(const Area: PString): Boolean; virtual;
 private
  Mask: PString;
 end;

 PRestrictionAreaMaskRegExp = ^TRestrictionAreaMaskRegExp;
 TRestrictionAreaMaskRegExp = object(TRestrictionArea)
  constructor Init(const AMask: String; const Linker: PLinker);
  destructor Done; virtual;
 public
  function Applicable(const Area: PString): Boolean; virtual;
 private
  RegExp: Pointer;
 end;

 PRestrictionAreaMasks = ^TRestrictionAreaMasks;
 TRestrictionAreaMasks = object(TRestrictionArea)
  constructor Init(FName: String; const Linker: PLinker);
  destructor Done; virtual;
 public
  function Applicable(const Area: PString): Boolean; virtual;
 private
  ListEx: Pointer;
 end;

 PRestrictionAreaUplink = ^TRestrictionAreaUplink;
 TRestrictionAreaUplink = object(TRestrictionArea)
  constructor Init(const AMask: String; const Linker: PLinker);
 public
  function Applicable(const Area: PString): Boolean; virtual;
 private
  Mask: TAddress;
 end;

 PRestrictionAreaUplinkRegExp = ^TRestrictionAreaUplinkRegExp;
 TRestrictionAreaUplinkRegExp = object(TRestrictionArea)
  constructor Init(const AMask: String; const Linker: PLinker);
  destructor Done; virtual;
 public
  function Applicable(const Area: PString): Boolean; virtual;
 private
  RegExp: Pointer;
 end;

 PRestrictionGroupArea = ^TRestrictionGroupArea;

 PRestrictionAreaGroup = ^TRestrictionAreaGroup;
 TRestrictionAreaGroup = object(TRestrictionArea)
  Group: PRestrictionGroupArea;
  constructor Init(const Linker: PLinker; const AGroup: String);
 public
  function Applicable(const Area: PString): Boolean; virtual;
 end;

 PRestrictionAreas = ^TRestrictionAreas;
 TRestrictionAreas = object(TCollection)
 end;

 { datas }

 PRestrictionKeywordData = ^TRestrictionKeywordData;
 TRestrictionKeywordData = object(TObject)
  Keyword: PRestrictionKeyword;
  Minus: Boolean;
  Value: PString;
  Storage: PStorage;

  constructor Init(const AKeyword: PRestrictionKeyword; const AMinus: Boolean);
  destructor Done; virtual;
 end;

 PRestrictionKeywordDatas = ^TRestrictionKeywordDatas;
 TRestrictionKeywordDatas = object(TCollection)
 end;

 PRestriction = ^TRestriction;
 TRestriction = object(TObject)
  Links: PRestrictionLinks;
  Areas: PRestrictionAreas;
  Keywords: PRestrictionKeywordDatas;

  constructor Init;
  destructor Done; virtual;
 public
  function Applicable(const Link: PAddress; const Area: PString): Boolean;
  function SeekKeywordData(const Keyword: PRestrictionKeyword): PRestrictionKeywordData;
 end;

 PRestrictions = ^TRestrictions;
 TRestrictions = object(TCollection)
 end;

 { groups base }

 PRestrictionGroup = ^TRestrictionGroup;
 TRestrictionGroup = object(TObject)
  Name: PString;

  constructor Init(const AName: String);
  destructor Done; virtual;
 end;

 PRestrictionGroups = ^TRestrictionGroups;
 TRestrictionGroups = object(TCollection)
  function Seek(const Name: String): PRestrictionGroup;
 end;

 { groups of links }

 TRestrictionGroupLink = object(TRestrictionGroup)
  Links: PRestrictionLinks;

  constructor Init(const AName: String);
  destructor Done; virtual;
 public
  function Applicable(const Link: PAddress): Boolean; virtual;
 end;

 { groups of areas }

 TRestrictionGroupArea = object(TRestrictionGroup)
  Areas: PRestrictionAreas;

  constructor Init(const AName: String);
  destructor Done; virtual;
 public
  function Applicable(const Area: PString): Boolean; virtual;
 end;

const
 Restrictions                   : PRestrictions         = nil;
 RestrictionKeywords            : PRestrictionKeywords  = nil;
 RestrictionLinkGroups          : PRestrictionGroups    = nil;
 RestrictionAreaGroups          : PRestrictionGroups    = nil;

 RestrictionLinksUseRegExp      : Boolean               = False;
 RestrictionAreasUseRegExp      : Boolean               = False;
 RestrictionLinksNodeWithZero   : Boolean               = False;

procedure restsInit;
procedure restsDone;

function restsSearchKeyword(Name: String): PRestrictionKeyword;

procedure restsParseRestriction(const Linker: PLinker; Value: String);
procedure restsParseLinksGroup(const Linker: PLinker; Value: String);
procedure restsParseAreasGroup(const Linker: PLinker; Value: String);

implementation
uses
     Cfg,

     Plugins,

     Config,

     HostAPI;

{ ValidGroupName }

function ValidGroupName(const Name: String): Boolean;
 begin
  ValidGroupName:=(Name <> '') and (Pos(' ', Name) = 0);
 end;

{ TRestrictionKeyword }

constructor TRestrictionKeyword.Init(const AName: String; const AFlags: Longint; const AValueParser: TRestrictionValueParser);
 begin
  inherited Init;

  Name:=NewStr(AName);
  Flags:=AFlags;
  ValueParser:=AValueParser;
 end;

function TRestrictionKeyword.IsBoolean: Boolean;
 begin
  IsBoolean:=Flags and rsValue = 0;
 end;

function TRestrictionKeyword.IsString: Boolean;
 begin
  IsString:=Flags and rsValue <> 0;
 end;

destructor TRestrictionKeyword.Done;
 begin
  DisposeStr(Name);

  inherited Done;
 end;

{ TRestrictionKeywords }

function TRestrictionKeywords.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PRestrictionKeyword(Item)^.Name;
 end;

procedure TRestrictionKeywords.FreeItem(Item: Pointer);
 begin
  TCollection.FreeItem(Item);
 end;

{ TRestrictionKeywords }

{ TRestrictionLink }

function TRestrictionLink.Applicable(const Link: PAddress): Boolean;
 begin
  Abstract;
 end;

{ TRestrictionLinkMask }

constructor TRestrictionLinkMask.Init(const AMask: String; const Linker: PLinker);
 begin
  inherited Init;

  CompileAddressMask(AMask, Mask, Linker);
 end;

{ public methods }

function TRestrictionLinkMask.Applicable(const Link: PAddress): Boolean;
 begin
  Applicable:=CompareAddressMask(Mask, Link^);
 end;

{ TRestrictionLinkMaskRegExp }

constructor TRestrictionLinkMaskRegExp.Init(const AMask: String; const Linker: PLinker);
 begin
  inherited Init;

  Mask:=NewStr(AMask);

  CompileRegExp(AMask, RegExp, Linker, True);
 end;

destructor TRestrictionLinkMaskRegExp.Done;
 begin
  DestroyRegExp(RegExp);

  DisposeStr(Mask);

  inherited Done;
 end;

{ public methods }

function TRestrictionLinkMaskRegExp.Applicable(const Link: PAddress): Boolean;
 begin
  Applicable:=AddressMatchRegExp(RegExp, Link);
 end;

{ TRestrictionLinkGroup }

constructor TRestrictionLinkGroup.Init(const Linker: PLinker; const AGroup: String);
 begin
  inherited Init;

  Group:=PRestrictionGroupLink(RestrictionLinkGroups^.Seek(AGroup));

  if Group = nil then
   Linker^.Error('reference to undefined linkgroup "' + AGroup + '"');
 end;

{ public methods }

function TRestrictionLinkGroup.Applicable(const Link: PAddress): Boolean;
 begin
  Applicable:=Group^.Applicable(Link);
 end;

{ TRestrictionLinks }

{ TRestrictionArea }

function TRestrictionArea.Applicable(const Area: PString): Boolean;
 begin
  Abstract;
 end;

{ TRestrictionAreaMask }

constructor TRestrictionAreaMask.Init(const AMask: String; const Linker: PLinker);
 begin
  inherited Init;

  Mask:=NewStr(AMask);
 end;

destructor TRestrictionAreaMask.Done;
 begin
  DisposeStr(Mask);

  inherited Done;
 end;

{ public methods }

function TRestrictionAreaMask.Applicable(const Area: PString): Boolean;
 begin
  Applicable:=CheckWildcard(Area^, Mask^);
 end;

{ TRestrictionAreaMaskRegExp }

constructor TRestrictionAreaMaskRegExp.Init(const AMask: String; const Linker: PLinker);
 begin
  inherited Init;

  CompileRegExp(AMask, RegExp, Linker, False);
 end;

destructor TRestrictionAreaMaskRegExp.Done;
 begin
  DestroyRegExp(RegExp);

  inherited Done;
 end;

{ public methods }

function TRestrictionAreaMaskRegExp.Applicable(const Area: PString): Boolean;
 begin
  Applicable:=AreaMatchRegExp(RegExp, Area);
 end;

{ TRestrictionAreaMasks }

constructor TRestrictionAreaMasks.Init(FName: String; const Linker: PLinker);
 var
  Wildcards: Boolean;
  re: Pointer;
  F: Text;
  S: String;
 begin
  inherited Init;

  Wildcards:=Copy(FName, 1, 1) = '#';

  if Wildcards then
   begin
    Delete(FName, 1, 1);

    ListEx:=jt.list.ex.Create(lefUpcase or lefTreatIncludeAsWildcards);
   end
  else
   ListEx:=jt.list.ex.Create(lefUpcase);

  if IOResult <> 0 then;

  Assign(F, FName);
  Reset(F);

  if InOutRes = 0 then
   begin
    while not Eof(F) do
     begin
      ReadLn(F, S);

      if (S = '') or (Copy(S, 1, 1) = ';') then
       Continue;

      if Wildcards then
       jt.list.ex.AddWildcard(ListEx, S)
      else
       begin
        CompileRegExp(S, re, Linker, False);

        jt.list.ex.AddRegExp(ListEx, S, re);
       end;
     end;

    Close(F);
   end
  else
   Linker^.Error('failed to open ' + FName + ', rc=' + Long2Str(IOResult));
 end;

destructor TRestrictionAreaMasks.Done;
 begin
  jt.list.ex.Destroy(ListEx);

  inherited Done;
 end;

{ public methods }

function TRestrictionAreaMasks.Applicable(const Area: PString): Boolean;
 begin
  Applicable:=jt.list.ex.Check(ListEx, Area^);
 end;

{ TRestrictionAreaUplink }

constructor TRestrictionAreaUplink.Init(const AMask: String; const Linker: PLInker);
 begin
  inherited Init;

  CompileAddressMask(AMask, Mask, Linker);
 end;

{ public methods }

function TRestrictionAreaUplink.Applicable(const Area: PString): Boolean;
 var
  AArea: PArea;
 begin
  AArea:=Areas^.Seek(Area^);

  if AArea = nil then
   Applicable:=False
  else
   Applicable:=CompareAddressMask(Mask, AArea^.Uplink);
 end;

{ TRestrictionAreaUplinkRegExp }

constructor TRestrictionAreaUplinkRegExp.Init(const AMask: String; const Linker: PLInker);
 begin
  inherited Init;

  CompileRegExp(AMask, RegExp, Linker, True);
 end;

destructor TRestrictionAreaUplinkRegExp.Done;
 begin
  DestroyRegExp(RegExp);

  inherited Done;
 end;

{ public methods }

function TRestrictionAreaUplinkRegExp.Applicable(const Area: PString): Boolean;
 var
  AArea: PArea;
 begin
  AArea:=Areas^.Seek(Area^);

  if AArea = nil then
   Applicable:=False
  else
   Applicable:=AddressMatchRegExp(RegExp, @AArea^.Uplink);
 end;

{ TRestrictionAreaGroup }

constructor TRestrictionAreaGroup.Init(const Linker: PLinker; const AGroup: String);
 begin
  inherited Init;

  Group:=PRestrictionGroupArea(RestrictionAreaGroups^.Seek(AGroup));

  if Group = nil then
   Linker^.Error('reference to undefined areagroup "' + AGroup + '"');
 end;

{ public methods }

function TRestrictionAreaGroup.Applicable(const Area: PString): Boolean;
 begin
  Applicable:=Group^.Applicable(Area);
 end;

{ TRestrictionAreas }

{ TRestrictionKeywordData }

constructor TRestrictionKeywordData.Init(const AKeyword: PRestrictionKeyword; const AMinus: Boolean);
 begin
  inherited Init;

  Keyword:=AKeyword;
  Minus:=AMinus;
  Value:=nil;

  Inc(Keyword^.Used);

  if Keyword^.Flags and rsStorage <> 0 then
   Storage:=New(PStorage, Init($0, $10));
 end;

destructor TRestrictionKeywordData.Done;
 begin
  if Storage <> nil then
   Dispose(Storage, Done);

  DisposeStr(Value);

  inherited Done;
 end;

{ TRestrictionKeywordDatas }

{ TRestriction }

constructor TRestriction.Init;
 begin
  inherited Init;

  Links:=New(PRestrictionLinks, Init($10, $10));
  Areas:=New(PRestrictionAreas, Init($10, $10));
  Keywords:=New(PRestrictionKeywordDatas, Init($10, $10));
 end;

destructor TRestriction.Done;
 begin
  Dispose(Keywords, Done);
  Dispose(Areas, Done);
  Dispose(Links, Done);

  inherited Done;
 end;

{ public methods }

function TRestriction.Applicable(const Link: PAddress; const Area: PString): Boolean;
 function CheckLink(const ALink: PRestrictionLink): Boolean; far;
  begin
   CheckLink:=ALink^.Applicable(Link);
  end;
 function CheckArea(const AArea: PRestrictionArea): Boolean; far;
  begin
   CheckArea:=AArea^.Applicable(Area);
  end;
 begin
  Applicable:=((Link = nil) or (Links^.FirstThat(@CheckLink) <> nil)) and
              ((Area = nil) or (Areas^.FirstThat(@CheckArea) <> nil));

{
  Applicable:=not ((Link <> nil) and (Links^.FirstThat(@CheckLink) = nil)) and
              not ((Area <> nil) and (Areas^.FirstThat(@CheckArea) = nil));
}

{
  Applicable:=False;

  if Link <> nil then
   if Links^.FirstThat(@CheckLink) = nil then
    Exit;

  if Area <> nil then
   if Areas^.FirstThat(@CheckArea) = nil then
    Exit;

  Applicable:=True;
}
 end;

function TRestriction.SeekKeywordData(const Keyword: PRestrictionKeyword): PRestrictionKeywordData;
 function Seek(const Data: PRestrictionKeywordData): Boolean; far;
  begin
   Seek:=Data^.Keyword = Keyword;
  end;
 begin
  SeekKeywordData:=Keywords^.FirstThat(@Seek);
 end;

{ TRestrictions }

constructor TRestrictionGroup.Init(const AName: String);
 begin
  inherited Init;

  Name:=NewStr(AName);
 end;

destructor TRestrictionGroup.Done;
 begin
  DisposeStr(Name);

  inherited Done;
 end;

{ TRestrictionGroups }

function TRestrictionGroups.Seek(const Name: String): PRestrictionGroup;
 function LookupGroup(const Group: PRestrictionGroup): Boolean; far;
  begin
   LookupGroup:=Group^.Name^ = Name;
  end;
 begin
  Seek:=FirstThat(@LookupGroup);
 end;

{ TRestrictionGroupLink }

constructor TRestrictionGroupLink.Init(const AName: String);
 begin
  inherited Init(AName);

  Links:=New(PRestrictionLinks, Init($10, $10));
 end;

destructor TRestrictionGroupLink.Done;
 begin
  Dispose(Links, Done);

  inherited Done;
 end;

{ public methods }

function TRestrictionGroupLink.Applicable(const Link: PAddress): Boolean;
 function IsApplicable(const ALink: PRestrictionLink): Boolean; far;
  begin
   IsApplicable:=ALink^.Applicable(Link);
  end;
 begin
  Applicable:=(Link <> nil) and (Links^.FirstThat(@IsApplicable) <> nil);
 end;

{ TRestrictionGroupArea }

constructor TRestrictionGroupArea.Init(const AName: String);
 begin
  inherited Init(AName);

  Areas:=New(PRestrictionAreas, Init($10, $10));
 end;

destructor TRestrictionGroupArea.Done;
 begin
  Dispose(Areas, Done);

  inherited Done;
 end;

{ public methods }

function TRestrictionGroupArea.Applicable(const Area: PString): Boolean;
 function IsApplicable(const AArea: PRestrictionArea): Boolean; far;
  begin
   IsApplicable:=AArea^.Applicable(Area);
  end;
 begin
  Applicable:=(Area <> nil) and (Areas^.FirstThat(@IsApplicable) <> nil);
 end;

{ AkaValueParser }

procedure AkaValueParser(const Keyword, Linker, st: Pointer; Value: String);
 var
  Aka: TAddress;
 begin
  Configuration.GetMainAddress(Aka);

  if not StrToAddress(Value, Aka) then
   PLinker(Linker)^.Error('failed to parse address "' + Value + '"');

  PStorage(st)^.Add('Aka', NewAddress(Aka), svcstAddress);
 end;

{ restsInit }

procedure restsInit;
 begin
  Restrictions:=New(PRestrictions, Init($100, $100));
  RestrictionKeywords:=New(PRestrictionKeywords, Init($100, $100));

  RestrictionLinkGroups:=New(PRestrictionGroups, Init($10, $10));
  RestrictionAreaGroups:=New(PRestrictionGroups, Init($10, $10));

  restCaseSensitivePasswords   := restsAdd('CaseSensitivePasswords', rsMinus);

  restDomain                   := restsAdd('Domain', rsValue);
  restDomainOutbound           := restsAdd('DomainOutbound', rsValue);
  restMainZone                 := restsAdd('MainZone', rsMinus);

  restEchoAka                  := restsAddValueParser('EchoAka', rsValue or rsStorage, AkaValueParser);
  restNetAka                   := restsAddValueParser('NetAka', rsValue or rsStorage, AkaValueParser);
 end;

{ restsDone }

procedure restsDone;
 begin
  dbgShutdown('*restsDone: areagroups');  Dispose(RestrictionAreaGroups, Done);
  dbgShutdown('*restsDone: linkgroups');  Dispose(RestrictionLinkGroups, Done);
  dbgShutdown('*restsDone: keywords');    Dispose(RestrictionKeywords, Done);
  dbgShutdown('*restsDone: core');        Dispose(Restrictions, Done);
 end;

{ restsSearchKeyword }

function restsSearchKeyword(Name: String): PRestrictionKeyword;
 function SearchKeyword(const Keyword: PRestrictionKeyword): Boolean; far;
  begin
   SearchKeyword:=Keyword^.Name^ = Name;
  end;
 begin
  StUpcaseEx(Name);

  restsSearchKeyword:=RestrictionKeywords^.FirstThat(@SearchKeyword);
 end;

{ restsParseKeywords }

procedure restsParseKeywords(const Source: String; const Restriction: PRestriction; const Linker: PLinker);
 var
  Pos: Byte;
 function GetChar(var Ch: Char): Boolean;
  begin
   if Pos > Length(Source) then
    GetChar:=False
   else
    begin
     Ch:=Source[Pos];

     GetChar:=True;

     Inc(Pos);
    end;
  end;
 var
  Ch: Char;
  Minus: Boolean;
  Number: Longint;
  Name, Value: String;
 procedure ParseValue(const Keyword: PRestrictionKeyword; const Data: PRestrictionKeywordData);
  var
   Mode: (pvNormal, pvText);
  begin
   if Keyword^.Flags and rsValue = 0 then
    Linker^.Error('Value is not applicable for restriction "' + Name + '"');

   if not GetChar(Ch) then
    Linker^.Error('Restriction "' + Name + '" needs a valid value');

   if Ch in [' ', #9] then
    Linker^.Error('"TEXT" or just TEXT expected in value of restriction "' + Name + '"');

   Mode:=pvNormal;

   if Ch <> '"' then
    begin
     Value:=Ch;

     while GetChar(Ch) and (Ch <> ' ') do
      Value:=Value + Ch;
    end
   else
    begin
     Mode:=pvText;

     while GetChar(Ch) do
      case Ch of
       '"':
        case Mode of
         pvNormal:
          begin
           Value:=Value + '"';

           Mode:=pvText;
          end;
         pvText: Mode:=pvNormal;
        end;
       ' ':
        if Mode = pvNormal then
         Break
        else
         Value:=Value + ' ';
      else
       if Mode = pvNormal then
        Linker^.Error('space or second " expected')
       else
        Value:=Value + Ch;
      end;

     if Mode <> pvNormal then
      Linker^.Error('unclosed keyword value (" expected)');
    end;

   Data^.Value:=NewStr(Value);

   if @Keyword^.ValueParser <> nil then
    Keyword^.ValueParser(Keyword, Linker, Data^.Storage, Value);
  end;
 procedure ParseKeyword;
  var
   Keyword: PRestrictionKeyword;
   Data: PRestrictionKeywordData;
  begin
   Value:='';

   Minus:=Ch = '-';

   if not Minus then
    Name:=Ch
   else
    Name:='';

   while GetChar(Ch) do
    case Ch of
     ':':
      begin
       Keyword:=restsSearchKeyword(Name);

       if Keyword = nil then
        Linker^.Error('Unknown restriction "'+ Name + '"');

       if Minus and (Keyword^.Flags and rsMinus = 0) then
        Linker^.Error('"-" is not applicable for restriction keyword "' + Name + '"');

       Data:=New(PRestrictionKeywordData, Init(Keyword, Minus));

       Restriction^.Keywords^.Insert(Data);

       ParseValue(Keyword, Data);

       Exit;
      end;
     ' ': Break;
    else
     Name:=Name + Ch;
    end;

   Keyword:=restsSearchKeyword(Name);

   if Keyword = nil then
    Linker^.Error('Unknown restriction "' + Name + '"')
   else
    begin
     if Minus and (Keyword^.Flags and rsMinus = 0) then
      Linker^.Error('"-" is not applicable for restriction keyword "' + Name + '"');

     if Keyword^.Flags and rsValue <> 0 then
      Linker^.Error('Restriction "' + Name + '" needs a value');

     Restriction^.Keywords^.Insert(New(PRestrictionKeywordData, Init(Keyword, Minus)));
    end;
  end;
 begin
  Pos:=1;

  while GetChar(Ch) do
   if Ch <> ' ' then
    ParseKeyword;
 end;

{ restsParseRestrictionLinks }

procedure restsParseRestrictionLinks(const Linker: PLinker; Links: String; const Target: PRestrictionLinks);
 var
  Address: TAddress;
  K: Integer;
  S: String;
 begin
  if (Links = '') or (Links[1] <> '<') or (Links[Length(Links)] <> '>') then
   Linker^.Error('links < or > expected');

  Links:=Copy(Links, 2, Length(Links) - 2);

  StUpcaseEx(Links);

  for K:=1 to WordCount(Links, [',']) do
   begin
    S:=ExtractWord(K, Links, [',']);

    if S = '' then
     Linker^.Error('syntax error');

    if Copy(S, 1, 6) = 'GROUP:' then Target^.Insert(New(PRestrictionLinkGroup, Init(Linker, Copy(S, 7, 255)))) else
     if RestrictionLinksUseRegExp then
      Target^.Insert(New(PRestrictionLinkMaskRegExp, Init(S, Linker)))
     else
      Target^.Insert(New(PRestrictionLinkMask, Init(S, Linker)));
   end;
 end;

{ restsParseRestrictionAreas }

procedure restsParseRestrictionAreas(const Linker: PLinker; Areas: String; const Target: PRestrictionAreas);
 var
  Address: TAddress;
  K: Integer;
  S: String;
 begin
  if (Areas = '') or (Areas[1] <> '<') or (Areas[Length(Areas)] <> '>') then
   Linker^.Error('areas < or > expected');

  Areas:=Copy(Areas, 2, Length(Areas) - 2);

  StUpcaseEx(Areas);

  for K:=1 to WordCount(Areas, [',']) do
   begin
    S:=ExtractWord(K, Areas, [',']);

    if S = '' then
     Linker^.Error('syntax error');

    if Copy(S, 1, 6) = 'GROUP:' then Target^.Insert(New(PRestrictionAreaGroup, Init(Linker, Copy(S, 7, 255)))) else
    if Copy(S, 1, 7) = 'UPLINK:' then
     begin
      Delete(S, 1, 7);

      if RestrictionLinksUseRegExp then
       Target^.Insert(New(PRestrictionAreaUplinkRegExp, Init(S, Linker)))
      else
       Target^.Insert(New(PRestrictionAreaUplink, Init(S, Linker)))
     end
    else
     if S[1] = '@' then
      Target^.Insert(New(PRestrictionAreaMasks, Init(Copy(S, 2, Length(S) - 1), Linker)))
     else
      if RestrictionAreasUseRegExp then
       Target^.Insert(New(PRestrictionAreaMaskRegExp, Init(S, Linker)))
      else
       Target^.Insert(New(PRestrictionAreaMask, Init(S, Linker)));
   end;
 end;

{ restsParseRestriction }

procedure restsParseRestriction(const Linker: PLinker; Value: String);
 var
  Restriction: PRestriction;
  Links, Areas, S: String;
  Address: TAddress;
  K: Integer;
 begin
  Links:=ExtractWord(1, Value, [' ']);
  Areas:=ExtractWord(2, Value, [' ']);

  TrimEx(Value);

  Delete(Value, 1, Length(Links));

  TrimEx(Value);

  Delete(Value, 1, Length(Areas));

  TrimEx(Value);

  Restriction:=New(PRestriction, Init);

  Restrictions^.Insert(Restriction);

  restsParseRestrictionLinks(Linker, Links, Restriction^.Links);

  restsParseRestrictionAreas(Linker, Areas, Restriction^.Areas);

  if (Restriction^.Links^.Count = 0) and (Restriction^.Areas^.Count = 0) then
   Linker^.Error('useless restriction');

  restsParseKeywords(Value, Restriction, Linker);
 end;

procedure restsParseLinksGroup(const Linker: PLinker; Value: String);
 var
  Name: String;
  Group: PRestrictionGroupLink;
 begin
  Name:=Linker^.ParseStringToken(Value);

  if not ValidGroupName(Name) then
   Linker^.Error('invalid group name specified');

  StUpcaseEx(Name);

  if RestrictionLinkGroups^.Seek(Name) <> nil then
   Linker^.Error('linksgroup "' + Name + '" already defined');

  Group:=New(PRestrictionGroupLink, Init(Name));

  TrimEx(Value);

  restsParseRestrictionLinks(Linker, Value, Group^.Links);

  if Group^.Links^.Count = 0 then
   Linker^.Error('empty group: it''s horroble!');

  RestrictionLinkGroups^.Insert(Group);
 end;

procedure restsParseAreasGroup(const Linker: PLinker; Value: String);
 var
  Name: String;
  Group: PRestrictionGroupArea;
 begin
  Name:=Linker^.ParseStringToken(Value);

  if not ValidGroupName(Name) then
   Linker^.Error('invalid group name specified');

  StUpcaseEx(Name);

  if RestrictionAreaGroups^.Seek(Name) <> nil then
   Linker^.Error('areasgroup "' + Name + '" already defined');

  Group:=New(PRestrictionGroupArea, Init(Name));

  TrimEx(Value);

  restsParseRestrictionAreas(Linker, Value, Group^.Areas);

  if Group^.Areas^.Count = 0 then
   Linker^.Error('empty group: it''s horroble!');

  RestrictionAreaGroups^.Insert(Group);
 end;

end.
