unit APICmn;

interface
uses
     Objects,
     Drivers,

     Wizard;

type
 TEntryMode                                     = (emProcedure,
                                                   emFunction);

 TEntryParamPrefix              = (eppNone,
                                   eppConst,
                                   eppVar);

 TEntryParamMode                = (epmByte,
                                   epmString,
                                   epmWord,
                                   epmLongint,
                                   epmxInteger,
                                   epmSystemWord,
                                   epmSystemInteger,
                                   epmBoolean,
                                   epmPointer,
                                   epmPString,
                                   epmChar,
                                   epmPChar,
                                   epmTAddress,
                                   epmPAddress,
                                   epmTAreaFormat,
                                   epmPAreaFormat,
                                   epmPPointer,
                                   epmTDateTime,
                                   epmPDateTime,
                                   epmTPackAreaCallback,
                                   epmTRestrictionValueParser,
                                   epmTRestrictionCallback,
                                   epmTPluginInformation,
                                   epmTPluginHandleCmdlineSwitch,
                                   epmTPluginHandleConfigSwitch,
                                   epmTPluginHandleCommand,
                                   epmTPluginShowHelp,
                                   epmTPluginHandleAreaSwitch,
                                   epmTPluginHandleLinkSwitch,
                                   epmTPluginExportAreaSwitches,
                                   epmTPluginExportLinkSwitches,
                                   epmPStreamLinker,
                                   epmTTechInfo,
                                   epmPTechInfo,
                                   epmTStorageService,
                                   epmTStorageAction,
                                   epmPFormatReader,
                                   epmPFormatWriter,
                                   epmPFormatPreprocessor,
                                   epmPFormatPostprocessor,
                                   epmPFormatOutprocessor,
                                   epmTTossMessage,
                                   epmTTossMessageToLinks,
                                   epmTTossToBadmail,
                                   epmPText,
                                   epmTCommandWhen,
                                   epmTCharSet,
                                   epmVarPointer,
                                   epmPSearchRec);

 TFunctionResult                = (frString,
                                   frNumber,
                                   frBoolean,
                                   frPString,
                                   frPointer,
                                   frPTechInfo,
                                   frPChar,
                                   frPFormatReader,
                                   frPFormatWriter,
                                   frPFormatPreprocessor,
                                   frPFormatPostprocessor,
                                   frPFormatOutprocessor,
                                   frPAreaFormat,
                                   frPAddress,
                                   frPText,
                                   frPStreamLinker);

 PSections = ^TSections;
 PEntries = ^TEntries;

 PEntry = ^TEntry;

 PSection = ^TSection;
 TSection = object(TObject)
  Name: PString;
  Owner: PSection;
  Sections: PSections;
  Entries: PEntries;

  constructor Init(const AName: String; const AOwner: PSection);
  destructor Done; virtual;
 public
  function CreateSection(const AName: String; const Warn: Boolean): PSection;
  function CreateEntry(AName: String; const AParameters: String; const AMode: TEntryMode): PEntry;
  function QueryFullName: String; virtual;
  function QueryFullNameDot: String; virtual;
  function QueryccName: String; virtual;
  function QueryccFullNameDot: String; virtual;
 end;

 PCustomSection = ^TCustomSection;
 TCustomSection = object(TSection)
  function QueryFullName: String; virtual;
  function QueryFullNameDot: String; virtual;
  function QueryccName: String; virtual;
  function QueryccFullNameDot: String; virtual;
 end;

 PEntryParam = ^TEntryParam;
 TEntryParam = object(TObject)
  Prefix: TEntryParamPrefix;
  Name: PString;
  Mode: TEntryParamMode;

  constructor Init(const APrefix: TEntryParamPrefix; const AName: String; const AMode: TEntryParamMode);
  destructor Done; virtual;
 end;

 TEntry = object(TObject)
  OriginalName, Name, Parameters: PString;
  Params: PCollection;
  Result: TFunctionResult;
  Mode: TEntryMode;
  Owner: PSection;

  constructor Init(const AOriginalName, AName, AParameters: String; const AMode: TEntryMode; const AOwner: PSection);
  destructor Done; virtual;
 end;

 TSections = object(TCollection)
  constructor Init;
  function Search(const Name: String): PSection;
  procedure FreeItem(Item: Pointer); virtual;
 end;

 TEntries = object(TCollection)
  constructor Init;
  function Search(const Name: String): PEntry;
  procedure FreeItem(Item: Pointer); virtual;
 end;

const
 HostAPI                                        = 'hostapi.pas';
 HostAPIUnit                                    = 'HostAPI';

 PlugAPI                                        = 'plugapi.pas';
 PlugAPIUnit                                    = 'PlugAPI';

 Plugins                                        = 'plugins.inc';

 Title                                          = 'JustTosser API generator';
 Version                                        = '1.0';
 Copyright                                      = 'colombo // [sk], 2001';

 APIVersion                                     = 1;

 Fertilizers                                    = 64;

 LineNo                 : Longint               = 0;

 TotalSections          : Longint               = 0;
 TotalEntries           : Longint               = 0;
 MaxEntries             : Longint               = 0;
 MaxEntriesSection      : PSection              = nil;

 ccEntries              : PCollection           = nil;

 SoftPrefixMode         : Boolean               = False;

var
 F: Text;
 Line: String;

procedure Start(const FName: String);
procedure Error(const Message: String);
procedure Status;
procedure Finished(const Message: String);

function GetLine(var Line: String): Boolean;

function WrapComment(const BeforePad: Byte; const AComment: String): String;

implementation
uses
     APICCCmn;

{ TSection }

constructor TSection.Init(const AName: String; const AOwner: PSection);
 begin
  inherited Init;

  Name:=NewStr(AName);
  Owner:=AOwner;
  Sections:=New(PSections, Init);
  Entries:=New(PEntries, Init);
 end;

destructor TSection.Done;
 begin
  Dispose(Entries, Done);
  Dispose(Sections, Done);
  DisposeStr(Name);

  inherited Done;
 end;

{ public methods }

function TSection.CreateSection(const AName: String; const Warn: Boolean): PSection;
 var
  Section: PSection;
 begin
  if AName = Name^ then
   CreateSection:=@Self
  else
   if Sections^.Search(AName) <> nil then
    if Warn then
     Error('duplicate section "' + AName + '"')
    else
     CreateSection:=Sections^.Search(AName)
   else
    if Entries^.Search(AName) <> nil then
     Error('duplicate section/entry "' + AName + '"')
    else
     begin
      Section:=New(PSection, Init(AName, @Self));

      Sections^.Insert(Section);

      CreateSection:=Section;

      Inc(TotalSections);
     end;
 end;

function TSection.CreateEntry(AName: String; const AParameters: String; const AMode: TEntryMode): PEntry;
 var
  OName: String;
  Entry: PEntry;
  K, Start: xInteger;
  CurrentSection: PSection;
 begin
  OName:=AName;

  Start:=0;

  for K:=1 to Length(AName) do
   if AName[K] in ['A'..'Z'] then
    begin
     Start:=K;

     Break;
    end;

  if Start <= 1 then
   if Copy(AName, 1, Length(Name^)) = Name^ then
    Delete(AName, 1, Length(Name^))
   else
    if Start = 0 then
     if SoftPrefixMode then
      Start:=1
     else
      Error('unrecognized prefix of "' + AName + '"')
    else
  else
   if Start > 1 then
    begin
     CurrentSection:=@Self;

     while (CurrentSection <> nil) and (Start <> 1) do
      begin
       if Copy(AName, Start - Length(CurrentSection^.Name^), Length(CurrentSection^.Name^)) = CurrentSection^.Name^ then
        begin
         Delete(AName, Start - Length(CurrentSection^.Name^), Length(CurrentSection^.Name^));

         Dec(Start, Length(CurrentSection^.Name^));
        end;

       CurrentSection:=CurrentSection^.Owner;
      end;

     if Start <> 1 then
      Error('unable to untokenize "' + OName + '" (' + Long2Str(Start) + ')');
    end;

  AName:=Copy(AName, Start, 255);

  if Sections^.Search(AName) <> nil then
   Error('duplicate entry "' + AName + '"');

  Entry:=Entries^.Search(AName);

  if Entry <> nil then
   CreateEntry:=Entry
  else
   begin
    Entry:=New(PEntry, Init(OName, AName, AParameters, AMode, @Self));

    Entries^.Insert(Entry);

    Inc(TotalEntries);
   end;
 end;

function TSection.QueryFullName: String;
 begin
  if Owner = nil then
   QueryFullName:=Name^
  else
   QueryFullName:=Owner^.QueryFullName + Name^;
 end;

function TSection.QueryFullNameDot: String;
 begin
  if Owner = nil then
   QueryFullNameDot:=''
  else
   QueryFullNameDot:=Owner^.QueryFullNameDot + '.' + Name^;
 end;

function TSection.QueryccName: String;
 begin
  if Owner = nil then
   QueryccName:=''
  else
   QueryccName:=Owner^.QueryccName + Name^;
 end;

function TSection.QueryccFullNameDot: String;
 begin
  if Owner = nil then
   QueryccFullNameDot:='jt.'
  else
   QueryccFullNameDot:=Owner^.QueryccFullNameDot + Name^ + '.';
 end;

{ TCustomSection }

function TCustomSection.QueryFullName: String;
 begin
  QueryFullName:='';
 end;

function TCustomSection.QueryFullNameDot: String;
 begin
  QueryFullNameDot:='';
 end;

function TCustomSection.QueryccName: String;
 begin
  QueryccName:='';
 end;

function TCustomSection.QueryccFullNameDot: String;
 begin
  QueryccFullNameDot:=Name^ + '.';
 end;

{ TEntryParam }

constructor TEntryParam.Init(const APrefix: TEntryParamPrefix; const AName: String; const AMode: TEntryParamMode);
 begin
  inherited Init;

  Prefix:=APrefix;
  Name:=NewStr(AName);
  Mode:=AMode;
 end;

destructor TEntryParam.Done;
 begin
  DisposeStr(Name);

  inherited Done;
 end;

{ TEntry }

constructor TEntry.Init(const AOriginalName, AName, AParameters: String; const AMode: TEntryMode; const AOwner: PSection);
 var
  S, P: String;
  K, L, M: Byte;
  ParamPrefix: TEntryParamPrefix;
  ParamMode: TEntryParamMode;
 begin
  inherited Init;

  OriginalName:=NewStr(AOriginalName);
  Name:=NewStr(AName);
  Parameters:=NewStr(AParameters);
  Mode:=AMode;
  Owner:=AOwner;

  if Mode = emFunction then
   begin
    S:=ExtractWord(WordCount(Parameters^, [':', ';', ' ']), Parameters^, [':', ';', ' ']);

    if S = 'String'              then Result:=frString else
    if S = 'Byte'                then Result:=frNumber else
    if S = 'Word'                then Result:=frNumber else
    if S = 'Integer'             then Result:=frNumber else
    if S = 'xInteger'            then Result:=frNumber else
    if S = 'Longint'             then Result:=frNumber else
    if S = 'System.Integer'      then Result:=frNumber else
    if S = 'Boolean'             then Result:=frBoolean else
    if S = 'PString'             then Result:=frPString else
    if S = 'Pointer'             then Result:=frPointer else
    if S = 'PTechInfo'           then Result:=frPTechInfo else
    if S = 'PChar'               then Result:=frPChar else
    if S = 'PFormatReader'       then Result:=frPFormatReader else
    if S = 'PFormatWriter'       then Result:=frPFormatWriter else
    if S = 'PFormatPreprocessor' then Result:=frPFormatPreprocessor else
    if S = 'PFormatPostprocessor' then Result:=frPFormatPostprocessor else
    if S = 'PFormatOutprocessor' then Result:=frPFormatOutprocessor else
    if S = 'PAreaFormat'         then Result:=frPAreaFormat else
    if S = 'PAddress'            then Result:=frPAddress else
    if S = 'PText'            then Result:=frPText else
    if S = 'PStreamLinker'       then Result:=frPStreamLinker else
     Error('unknown function result "' + S + '" (' + Parameters^ + ')');
   end;

  Params:=New(PCollection, Init($4, $4));

  S:=Parameters^;

  if S[1] = '(' then
   begin
    Delete(S, 1, 1);

    K:=Pos(')', S);

    if K = 0 then
     Error('where is ")"?');

    S:=Copy(S, 1, K - 1);

    for L:=1 to WordCount(S, [';']) do
     begin
      P:=ExtractWord(L, S, [';']);

      TrimEx(P);

      if Copy(P, 1, 4) = 'var ' then
       begin
        ParamPrefix:=eppVar;

        Delete(P, 1, 4);
       end
      else
       if Copy(P, 1, 6) = 'const ' then
        begin
         ParamPrefix:=eppConst;

         Delete(P, 1, 6);
        end
       else
        ParamPrefix:=eppNone;

      K:=Pos(': ', P);

      if K = 0 then
       if ParamPrefix <> eppVar then
        Error('brain is dead (var?)')
       else
        for M:=1 to WordCount(P, [',', ' ']) do
         Params^.Insert(New(PEntryParam, Init(eppVar, ExtractWord(M, P, [',', ' ']), epmVarPointer)))
      else
       for M:=1 to WordCount(Copy(P, 1, K - 1), [',', ' ']) do
        Params^.Insert(New(PEntryParam, Init(ParamPrefix, ExtractWord(M, Copy(P, 1, K - 1), [',', ' ']),
         ParseEntryParamMode(Copy(P, K + 2, 255)))));
     end;
   end;
 end;

destructor TEntry.Done;
 begin
  Dispose(Params, Done);
  DisposeStr(Parameters);
  DisposeStr(Name);
  DisposeStr(OriginalName);

  inherited Done;
 end;

{ TSections }

constructor TSections.Init;
 begin
  inherited Init($0, $10);
 end;

function TSections.Search(const Name: String): PSection;
 function Perform(const Section: PSection): Boolean; far;
  begin
   Perform:=Section^.Name^ = Name;
  end;
 begin
  Search:=FirstThat(@Perform);
 end;

procedure TSections.FreeItem(Item: Pointer);
 begin
  Dispose(PSection(Item), Done);
 end;

{ TEntries }

constructor TEntries.Init;
 begin
  inherited Init($0, $10);
 end;

function TEntries.Search(const Name: String): PEntry;
 function Perform(const Entry: PEntry): Boolean; far;
  begin
   Perform:=Entry^.Name^ = Name;
  end;
 begin
  Search:=FirstThat(@Perform);
 end;

procedure TEntries.FreeItem(Item: Pointer);
 begin
  Dispose(PEntry(Item), Done);
 end;

var
 DoingFName: String;

{ Start }

procedure Start(const FName: String);
 begin
  DoingFName:=StLocase(JustFileName(FName));

  LineNo:=0;
 end;

{ Error }

procedure Error(const Message: String);
 begin
  PrintStr(DoingFName + '(' + Long2Str(LineNo) + '): ' + Message);

  Halt(255);
 end;

{ Status }

procedure Status;
 begin
  if (LineNo < 10) or (LineNo mod 20 = 0) then
   PrintStr(#13 + DoingFName + '(' + Long2Str(LineNo) + ')');
 end;

{ Finished }

procedure Finished(const Message: String);
 begin
  if LineNo = 0 then
   PrintStr(#13 + DoingFName + ': ' + Message + #13#10)
  else
   PrintStr(#13 + DoingFName + '(' + Long2Str(LineNo) + '): ' + Message + #13#10);
 end;

{ GetLine }

function GetLine(var Line: String): Boolean;
 begin
  if Eof(F) then
   GetLine:=False
  else
   begin
    repeat
     ReadLn(F, Line);

     Inc(LineNo);

     Status;

     TrimEx(Line);
    until Eof(F) or (Line <> '');

    GetLine:=not Eof(F);
   end;
 end;

{ WrapComment }

function WrapComment(const BeforePad: Byte; const AComment: String): String;
 var
  K, Width: Byte;
  Comment: String;
 begin
  Comment:=ExtractWord(1, AComment, [' ']);

  Width:=Length(Comment);

  for K:=2 to WordCount(AComment, [' ']) do
   begin
    if (Width > 60) and (K <> WordCount(AComment, [' '])) then
     begin
      Comment:=Comment + #13#10 + ' ' + Pad('', BeforePad);

      Width:=2 + BeforePad;
     end;

    Comment:=Comment + ' ' + ExtractWord(K, AComment, [' ']);

    Inc(Width, 1 + Length(ExtractWord(K, AComment, [' '])));
   end;

  WrapComment:=Comment;
 end;

end.