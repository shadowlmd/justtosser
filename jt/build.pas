uses
     Objects,
     Drivers,

     jtMHLcmn,

     reApi,

     Dos,

     Wizard;

const
 ConfigFName                            = 'plugins';

 mfNone                                 = $00000000;
 mfNoCopy                               = $00000001;
 mfNoCompile                            = $00000002;
 mfFirst                                = $00000004;

type
 PStrings = ^TStrings;
 TStrings = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PPlatform = ^TPlatform;
 TPlatform = object(TObject)
  Name: Char;
  FullName: PString;
  Source: PString;
  Compiler: PString;
  CopyExecutableTo: PStrings;
  CopyLibraryTo: PStrings;

  constructor Init(const AName: Char; const AFullName, ASource, ACompiler: String);
  destructor Done; virtual;
 end;

 PPlatforms = ^TPlatforms;
 TPlatforms = object(TSortedCollection)
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 end;

 PModulePlatforms = ^TModulePlatforms;
 TModulePlatforms = object(TPlatforms)
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PUnit = ^TUnit;
 TUnit = object(TObject)
  Name, FName: PString;

  constructor Init(const AName, AFName: String);
  destructor Done; virtual;
 end;

 PUnits = ^TUnits;
 TUnits = object(TCollection)
 end;

 PModule = ^TModule;
 TModule = object(TObject)
  Name, FullName: PString;
  MainUnit: PUnit;
  Units: PUnits;
  Mode: (mmLibrary, mmExecutable);
  Flags: Longint;
  SourcesTarget: PString;
  SupportedPlatforms: PModulePlatforms;
  CompilerSwitches: PString;

  constructor Init(const AName, AFullName: String);
  destructor Done; virtual;
 public
  procedure AddUnit(const AName, FName: String);
  function Copy(var ModuleFirst: Boolean; const Platform: PPlatform): Boolean;
  function CopySources(var Did: Boolean; Target: String): Boolean;
 end;

 PModules = ^TModules;
 TModules = object(TStringCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 end;

 PFileIdDiz = ^TFileIdDiz;
 TFileIdDiz = object(TObject)
  FName, Macro: PString;

  constructor Init(const AFName, AMacro: String);
  function Create: Boolean;
  destructor Done; virtual;
 end;

 PFileIdDizs = ^TFileIdDizs;
 TFileIdDizs = object(TCollection)
 end;

 PConditionals = ^TConditionals;
 TConditionals = object(TStringCollection)
 end;

 PCopyQueueItem = ^TCopyQueueItem;
 TCopyQueueItem = object(TObject)
  Title, Source, Destination: PString;

  constructor Init(const ATitle, ASource, ADestination: String);
  destructor Done; virtual;
 end;

 PCopyQueue = ^TCopyQueue;
 TCopyQueue = object(TCollection)
 end;

 PExecuteQueue = ^TExecuteQueue;
 TExecuteQueue = object(TStrings)
 end;

 PCopyModulesSourceTo = ^TCopyModulesSourceTo;
 TCopyModulesSourceTo = object(TStrings)
 end;

 PEraseQueue = ^TEraseQueue;
 TEraseQueue = object(TStringCollection)
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

const
 Platforms              : PPlatforms            = nil;
 Modules                : PModules              = nil;
 FileIdDizs             : PFileIdDizs           = nil;
 Conditionals           : PConditionals         = nil;
 CopyQueue              : PCopyQueue            = nil;
 ExecuteBeforeQueue     : PExecuteQueue         = nil;
 ExecuteQueue           : PExecuteQueue         = nil;
 CopyModulesSourceTo    : PCopyModulesSourceTo  = nil;
 CleanupDirectories     : PStrings              = nil;
 CreateDirectories      : PStrings              = nil;

 BuildStorage           : String                = '';
 BuildInc               : String                = '';

 Title                  : String                = '';
 Version                : String                = '';
 Build                  : Longint               = 0;

 CancelledFlag          : Boolean               = False;

 Release                : Boolean               = False;
 UpdateBuild            : Boolean               = False;
 CompileModules         : Boolean               = False;
 CopyModules            : Boolean               = False;
 CopyModulesSource      : Boolean               = False;

{ Cancelled }

function Cancelled: Boolean;
 var
  Event: TEvent;
 begin
  if CancelledFlag then
   Cancelled:=True
  else
   begin
    repeat
     GetKeyEvent(Event);

     if (Event.What = evKeyDown) and (Event.KeyCode = kbEsc) then
      CancelledFlag:=True;
    until Event.What = evNothing;

    if CancelledFlag then
     begin
      PrintStr(#13#10'Stop? [Enter/Esc]');

      repeat
       Wait(1);

       GetKeyEvent(Event);

       if Event.What = evKeyDown then
        begin
         case Event.KeyCode of
          kbEnter: CancelledFlag:=True;
          kbEsc: CancelledFlag:=False;
         else
          Continue;
         end;

         Break;
        end;
      until False;

      if CancelledFlag then
       PrintStr(' cancelled'#13#10)
      else
       PrintStr(' continuing'#13#10);
     end;

    Cancelled:=CancelledFlag;
   end;
 end;

{ ReplaceMacros }

procedure ReplaceMacros(var S: String);
 var
  Year, Month, Day, Dow: xWord;
 begin
  GetDate(Year, Month, Day, Dow);

  ReplaceEx(S, '@day', lz(Day));
  ReplaceEx(S, '@month', lz(Month));
  ReplaceEx(S, '@year', Copy(Long2Str(Year), 3, 2));
  ReplaceEx(S, '@title', Title);
  ReplaceEx(S, '@version', Version);
  ReplaceEx(S, '@build', Long2Str(Build));
 end;

{ CopyFile }

function CopyFile(const Source, Destination: String): Boolean;
 var
  Src, Dest: PStream;
  Stamp: Longint;
 begin
  CopyFile:=True;

  Stamp:=GetStamp(Source);

  if Stamp = -1 then
   begin
    PrintStr(#13#10'unable to get stamp of ' + Source + #13#10);

    CopyFile:=False;

    Exit;
   end;

  Src:=New(PBufStream, Init(Source, stOpenRead, 16384));

  if Src^.Status = stOk then
   begin
    Dest:=New(PBufStream, Init(Destination, stCreate, 16384));

    if Dest^.Status = stOk then
     begin
      Dest^.CopyFrom(Src^, Src^.GetSize);

      Dispose(Dest, Done);

      SetStamp(Destination, Stamp);
     end
    else
     begin
      CopyFile:=False;

      PrintStr(#13#10'failed to create ' + Destination + ', rc=' + Long2Str(Dest^.Status) + #13#10);

      Dispose(Dest, Done);
     end;
   end
  else
   PrintStr(#13#10'failed to open ' + Source + ', rc=' + Long2Str(Src^.Status) + #13#10);

  Dispose(Src, Done);
 end;

function EraseDirectoryContents(const Directory: String): Boolean;
 var
  Files, Directories: PEraseQueue;
 function MakeQueue(const Directory: String): Boolean;
  var
   SR: SearchRec;
  begin
   MakeQueue:=True;

   FindFirst(Directory + '*.*', AnyFile, SR);

   while DosError = 0 do
    begin
     if SR.Attr and Dos.Directory = 0 then
      Files^.Insert(NewStr(Directory + SR.Name))
     else
      if (SR.Name <> '.') and (SR.Name <> '..') then
       begin
        Directories^.Insert(NewStr(Directory + SR.Name));

        if not MakeQueue(Directory + SR.Name + '\') then
         begin
          MakeQueue:=False;

          Break;
         end;
       end;

     FindNext(SR);
    end;

   FindClose(SR);
  end;
 function EraseFile(const FName: PString): Boolean; far;
  var
   F: Text;
  begin
   if IOResult <> 0 then;

   Assign(F, FName^);
   Erase(F);

   if InOutRes <> 0 then
    begin
     PrintStr('failed to erase file "' + FName^ + '", rc=' + Long2Str(IOResult) + #13#10);

     EraseFile:=True;
    end
   else
    EraseFile:=False;
  end;
 function EraseDirectory(const Directory: PString): Boolean; far;
  begin
   if IOResult <> 0 then;

   RmDir(Directory^);

   if InOutRes <> 0 then
    begin
     PrintStr('failed to erase directory "' + Directory^ + '", rc=' + Long2Str(IOResult) + #13#10);

     EraseDirectory:=True;
    end
   else
    EraseDirectory:=False;
  end;
 begin
  Files:=New(PEraseQueue, Init($10, $10));
  Directories:=New(PEraseQueue, Init($10, $10));

  if MakeQueue(Directory) then
   EraseDirectoryContents:=(Files^.FirstThat(@EraseFile) = nil) and (Directories^.FirstThat(@EraseDirectory) = nil)
  else
   EraseDirectoryContents:=False;

  Dispose(Directories, Done);
  Dispose(Files, Done);
 end;

{ TStrings }

procedure TStrings.FreeItem(Item: Pointer);
 begin
  DisposeStr(Item);
 end;

{ TPlatform }

constructor TPlatform.Init(const AName: Char; const AFullName, ASource, ACompiler: String);
 begin
  inherited Init;

  Name:=AName;
  FullName:=NewStr(AFullName);
  Source:=NewStr(ASource);
  Compiler:=NewStr(ACompiler);
  CopyExecutableTo:=New(PStrings, Init($10, $10));
  CopyLibraryTo:=New(PStrings, Init($10, $10));
 end;

destructor TPlatform.Done;
 begin
  Dispose(CopyExecutableTo, Done);
  Dispose(CopyLibraryTo, Done);
  DisposeStr(Compiler);
  DisposeStr(FullName);

  inherited Done;
 end;

{ TPlatforms }

function TPlatforms.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: ^Char absolute Key1;
  K2: ^Char absolute Key2;
 begin
  if K1^ < K2^ then Compare:=-1 else
  if K1^ > K2^ then Compare:=1 else
   Compare:=0;
 end;

function TPlatforms.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=@PPlatform(Item)^.Name;
 end;

{ TModulePlatforms }

procedure TModulePlatforms.FreeItem(Item: Pointer);
 begin
 end;

{ TUnit }

constructor TUnit.Init(const AName, AFName: String);
 begin
  inherited Init;

  Name:=NewStr(AName);
  FName:=NewStr(AFName);
 end;

destructor TUnit.Done;
 begin
  DisposeStr(FName);
  DisposeStr(Name);

  inherited Done;
 end;

{ TModule }

constructor TModule.Init(const AName, AFullName: String);
 procedure AddPlatforms(const Platform: PPlatform); far;
  begin
   SupportedPlatforms^.Insert(Platform);
  end;
 begin
  inherited Init;

  Name:=NewStr(AName);
  FullName:=NewStr(AFullName);

  Units:=New(PUnits, Init($10, $10));

  Mode:=mmLibrary;
  Flags:=mfNone;

  SupportedPlatforms:=New(PModulePlatforms, Init($10, $10));

  Platforms^.ForEach(@AddPlatforms);
 end;

destructor TModule.Done;
 begin
  Dispose(Platforms, Done);

  Dispose(Units, Done);

  DisposeStr(CompilerSwitches);
  DisposeStr(SourcesTarget);
  DisposeStr(FullName);
  DisposeStr(Name);

  inherited Done;
 end;

{ public methods }

procedure TModule.AddUnit(const AName, FName: String);
 var
  U: PUnit;
 begin
  U:=New(PUnit, Init(AName, FName));

  if Units^.Count = 0 then
   MainUnit:=U;

  Units^.Insert(U);
 end;

function TModule.Copy(var ModuleFirst: Boolean; const Platform: PPlatform): Boolean;
 var
  Source: String;
  First: Boolean;
 procedure CheckFirst;
  begin
   if ModuleFirst then
    begin
     PrintStr(' -> copy ' + Name^ + ':');

     ModuleFirst:=False;
    end;

   if First then
    begin
     PrintStr(' ' + Platform^.FullName^);

     First:=False;
    end;
  end;
 function PerformCopyLibrary(const Directory: PString): Boolean; far;
  begin
   CheckFirst;

   PerformCopyLibrary:=not CopyFile(Source, Directory^ + JustFileName(Source));
  end;
 function PerformCopyExecutable(const Target: PString): Boolean; far;
  begin
   CheckFirst;

   PerformCopyExecutable:=not CopyFile(Source, Target^);
  end;
 begin
  First:=True;

  if Flags and mfNoCompile <> 0 then
   begin
    Copy:=True;

    Exit;
   end;

  case Mode of
   mmLibrary: Source:=Platform^.Source^ + ForceExtension(JustFileName(MainUnit^.FName^), 'dll');
   mmExecutable: Source:=Platform^.Source^ + ForceExtension(JustFileName(MainUnit^.FName^), 'exe');
  end;

  case Mode of
   mmLibrary: Copy:=not Cancelled and (Platform^.CopyLibraryTo^.FirstThat(@PerformCopyLibrary) = nil);
   mmExecutable: Copy:=not Cancelled and (Platform^.CopyExecutableTo^.FirstThat(@PerformCopyExecutable) = nil);
  end;
 end;

function TModule.CopySources(var Did: Boolean; Target: String): Boolean;
 function Perform(const AUnit: PUnit): Boolean; far;
  begin
   Did:=True;

   Perform:=Cancelled or not CopyFile(AUnit^.FName^, Target + JustFileName(AUnit^.FName^));
  end;
 begin
  if Flags and mfNoCopy = 0 then
   begin
    if SourcesTarget <> nil then
     Target:=SourcesTarget^
    else
     ReplaceEx(Target, '@module', Name^);

    if CreateDirectory(Target) then
     begin
      PrintStr(' -> sources ' + Name^ + #13#10);

      CopySources:=Units^.FirstThat(@Perform) = nil;
     end
    else
     begin
      PrintStr('failed to create directory ' + Target + #13#10);

      CopySources:=False;
     end;
   end
  else
   CopySources:=True;
 end;

{ TModules }

procedure TModules.FreeItem(Item: Pointer);
 begin
  Dispose(PObject(Item), Done);
 end;

function TModules.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PModule(Item)^.Name;
 end;

{ TFileIdDiz }

constructor TFileIdDiz.Init(const AFName, AMacro: String);
 begin
  inherited Init;

  FName:=NewStr(AFName);
  Macro:=NewStr(AMacro);
 end;

function TFileIdDiz.Create: Boolean;
 var
  F: Text;
  S: String;
 begin
  if IOResult <> 0 then;

  Assign(F, FName^);
  Rewrite(F);

  if IOResult <> 0 then
   begin
    PrintStr('failed to create ' + FName^ + #13#10);

    Create:=False;
   end
  else
   begin
    S:=Macro^;

    ReplaceMacros(S);

    WriteLn(F, S);

    Close(F);

    Create:=True;
   end;
 end;

destructor TFileIdDiz.Done;
 begin
  DisposeStr(Macro);
  DisposeStr(FName);

  inherited Done;
 end;

{ TCopyQueueItem }

constructor TCopyQueueItem.Init(const ATitle, ASource, ADestination: String);
 begin
  inherited Init;

  Title:=NewStr(ATitle);
  Source:=NewStr(ASource);
  Destination:=NewStr(ADestination);
 end;

destructor TCopyQueueItem.Done;
 begin
  DisposeStr(Destination);
  DisposeStr(Source);
  DisposeStr(Title);

  inherited Done;
 end;

{ TEraseQueue }

function TEraseQueue.Compare(Key1, Key2: Pointer): xInteger;
 var
  K1: PString absolute Key1;
  K2: PString absolute Key2;
 begin
  if Length(K1^) > Length(K2^) then Compare:=-1 else
  if Length(K1^) < Length(K2^) then Compare:=1 else
   if K1^ < K2^ then Compare:=-1 else
   if K1^ > K2^ then Compare:=1 else
    Compare:=0;
 end;

{ Failure }

procedure Failure(const S: String);
 begin
  PrintStr(S);

  Halt(255);
 end;

{ ParseConditionals }

procedure ParseConditionals;
 var
  Index: xInteger;
  K: Longint;
  S: String;
 begin
  for K:=1 to ParamCount do
   begin
    S:=ParamStr(K);

    if (S[1] = '/') and (Length(S) > 1) and (Copy(StUpcase(S), 1, 3) <> '/T:') then
     if not Conditionals^.Search(@S, Index) then
      Conditionals^.Insert(NewStr(Copy(S, 2, 255)));
   end;
 end;

{ LoadConfig }

procedure LoadConfig;
 var
  F: Text;
  Line: Longint;
  Module: PModule;
  S, Keyword, Value, Conditional: String;
 procedure Error(const S: String);
  begin
   PrintStr(ConfigFName + '(' + Long2Str(Line) + '): ' + S + #13#10);

   Halt(255);
  end;
 function ParseString: String;
  var
   Mode: (pmNormal, pmText);
   K, OriginalLength: Byte;
   R: String;
  begin
   TrimEx(Value);

   if Value = '' then
    Error('string token expected');

   if Value[1] <> '"' then
    Error('" expected');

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
      Error('space or second " expected')
     else
      R:=R + Value[K];
    end;

   if Mode <> pmNormal then
    Error('unclosed string value (" expected)');

   if K >= OriginalLength then
    Value:=''
   else
    TrimEx(Value);

   ParseString:=R;
  end;
 function ParseBoolean: Boolean;
  var
   S: String;
  begin
   S:=ExtractWord(1, Value, [' ']);

   Value:=GetAllAfterSpace(S, 1);

   StUpcaseEx(S);

   if S = 'YES' then ParseBoolean:=True else
   if S = 'NO' then ParseBoolean:=False else
    Error('Yes or No expected');
  end;
 procedure CheckModule;
  begin
   if Module <> nil then
    if Module^.Units^.Count = 0 then
     Error('no units defined in module "' + Module^.Name^ + '"');
  end;
 function CheckConditional(const Conditional: String): Boolean;
  var
   re: Pointer;
  function Check(const Conditional: String): Boolean; far;
   begin
    Check:=regexpMaskMatchStr(re, Conditional, False);
   end;
  begin
   re:=regexpCreateStr(Conditional);

   if re = nil then
    Error('regexp compiler returned nil');

   if not regexpIsValid(re) then
    Error(regexpGetErrorMsg(re));

   CheckConditional:=Conditionals^.FirstThat(@Check) <> nil;

   regexpDestroy(re);
  end;
 procedure ParseDefine;
  var
   S: String;
   Index: xInteger;
  begin
   S:=ParseString;

   if (S <> '') and not Conditionals^.Search(@S, Index) then
    Conditionals^.AtInsert(Index, NewStr(S));
  end;
 procedure ParseUndefine;
  var
   S: String;
   Index: xInteger;
  begin
   S:=ParseString;

   if Conditionals^.Search(@S, Index) then
    Conditionals^.AtFree(Index);
  end;
 procedure ParseValid;
  var
   re: Pointer;
  function CheckValid(const Conditional: PString): Boolean; far;
   begin
    CheckValid:=not regexpMaskMatchStr(re, Conditional^, False);
   end;
  var
   Invalid: PString;
  begin
   re:=regexpCreateStr(ParseString);

   if re = nil then
    Error('regexp compiler returned nil');

   if not regexpIsValid(re) then
    Error(regexpGetErrorMsg(re));

   Invalid:=Conditionals^.FirstThat(@CheckValid);

   if Invalid <> nil then
    Error('invalid conditional "' + Invalid^ + '"');

   regexpDestroy(re);
  end;
 procedure ParseCopyFile;
  var
   Title, Source, Destination: String;
  begin
   Title:=ParseString;
   Source:=ParseString;
   Destination:=ParseString;

   if (Source = '') or (Destination = '') then
    Error('uncurve your hands, please');

   CopyQueue^.Insert(New(PCopyQueueItem, Init(Title, Source, Destination)));
  end;
 procedure ParseExecBefore;
  var
   Commandline: String;
  begin
   Commandline:=ParseString;

   if Commandline = '' then
    Error('uncurve your hands and bring the hair!');

   ExecuteBeforeQueue^.Insert(NewStr(Commandline));
  end;
 procedure ParseExec;
  var
   Commandline: String;
  begin
   Commandline:=ParseString;

   if Commandline = '' then
    Error('uncurve your hands and bring the hair!');

   ExecuteQueue^.Insert(NewStr(Commandline));
  end;
 procedure ParseCleanupDirectory;
  var
   S: String;
  begin
   S:=ParseString;

   if S = '' then
    Error('empty directory name');

   CleanupDirectories^.Insert(NewStr(AddBackSlash(S)));
  end;
 procedure ParseCreateDirectory;
  var
   S: String;
  begin
   S:=ParseString;

   if S = '' then
    Error('empty directory name');

   CreateDirectories^.Insert(NewStr(AddBackSlash(S)));
  end;
 procedure ParsePlatform;
  var
   Name, FullName, Source, Compiler: String;
   Index: xInteger;
  begin
   Name:=ParseString;
   FullName:=ParseString;
   Source:=ParseString;
   Compiler:=ParseString;

   if Length(Name) <> 1 then
    Error('invalid platform name');

   if Platforms^.Search(@Name[1], Index) then
    Error('redefinition of platform "' + Name[1] + '"');

   if FullName = '' then
    Error('undefined fullname');

   if Source = '' then
    Error('undefined source')
   else
    Source:=AddBackSlash(FExpand(Source));

   if Compiler = '' then
    Error('undefined compiler');

   Platforms^.AtInsert(Index, New(PPlatform, Init(Name[1], FullName, Source, Compiler)));
  end;
 procedure ParseCopyExecutableTo;
  var
   Name, Target: String;
   Platform: PPlatform;
   Index: xInteger;
  begin
   Name:=ParseString;
   Target:=ParseString;

   if not Platforms^.Search(@Name[1], Index) then
    Error('unknown platform "' + Name[1] + '"');

   if Target = '' then
    Error('target must be specified correctly');

   Platform:=Platforms^.At(Index);

   Platform^.CopyExecutableTo^.Insert(NewStr(FExpand(Target)));
  end;
 procedure ParseCopyLibraryTo;
  var
   Name, Target: String;
   Platform: PPlatform;
   Index: xInteger;
  begin
   Name:=ParseString;
   Target:=ParseString;

   if not Platforms^.Search(@Name[1], Index) then
    Error('unknown platform "' + Name[1] + '"');

   if Target = '' then
    Error('target must be specified correctly');

   Platform:=Platforms^.At(Index);

   Platform^.CopyLibraryTo^.Insert(NewStr(AddBackSlash(FExpand(Target))));
  end;
 procedure ParseCopyModulesSourceTo;
  var
   Target: String;
  begin
   Target:=ParseString;

   if Target = '' then
    Error('diam, the funk soul brother');

   CopyModulesSourceTo^.Insert(NewStr(AddBackSlash(Target)));
  end;
 procedure ParseFileIdDiz;
  var
   FName, Macro: String;
  begin
   FName:=ParseString;
   Macro:=ParseString;

   if FName = '' then
    Error('fname must not be empty');

   if Macro = '' then
    Error('macro must not be empty');

   FileIdDizs^.Insert(New(PFileIdDiz, Init(FName, Macro)));
  end;
 procedure ParseModule;
  var
   Name: String;
   Index: xInteger;
  begin
   CheckModule;

   Name:=ParseString;

   if Modules^.Search(@Name, Index) then
    Error('duplicate module "' + Name + '"');

   Module:=New(PModule, Init(Name, ParseString));

   Modules^.AtInsert(Index, Module);
  end;
 procedure ParseUnit;
  var
   Name, FName: String;
   DotPos: Word;
  begin
   Name:=ParseString;

   FName:=Name;

   if not HasExtension(FName, DotPos) then
    FName:=ForceExtension(FName, 'pas');

   FName:=FExpand(FName);

   Module^.AddUnit(Name, FName);
  end;
 procedure ParseFlags;
  var
   Flag: String;
   K: Integer;
  begin
   TrimEx(Value);

   for K:=1 to WordCount(Value, [' ']) do
    begin
     Flag:=ExtractWord(K, Value, [' ']);

     StUpcaseEx(Flag);

     if Flag = 'NOCOPY' then Module^.Flags:=Module^.Flags or mfNoCopy else
     if Flag = 'NOCOMPILE' then Module^.Flags:=Module^.Flags or mfNoCompile else
     if Flag = 'FIRST' then Module^.Flags:=Module^.Flags or mfFirst else
      Error('unknown flag "' + Flag + '"');
    end;
  end;
 procedure ParseSourcesTarget;
  var
   Target: String;
  begin
   Target:=AddBackSlash(FExpand(ParseString));

   if Module^.SourcesTarget <> nil then
    Error('redefinition of SourcesTarget');

   Module^.SourcesTarget:=NewStr(Target);
  end;
 procedure ParsePlatforms;
  var
   S: String;
   K: Byte;
   Index: xInteger;
  begin
   S:=ParseString;

   Module^.SupportedPlatforms^.FreeAll;

   for K:=1 to Length(S) do
    if Platforms^.Search(@S[K], Index) then
     Module^.SupportedPlatforms^.Insert(Platforms^.At(Index))
    else
     Error('unknown platform "' + S[K] + '"');
  end;
 procedure CheckFirstModules;
  function LookupFirst(const Module: PModule): Boolean; far;
   begin
    LookupFirst:=Module^.Flags and mfFirst <> 0;
   end;
  var
   Position: Longint;
   Module: PModule;
  begin
   Position:=0;

   Module:=Modules^.FirstThat(@LookupFirst);

   while Module <> nil do
    begin
     Modules^.Delete(Module);

     Modules^.AtInsert(Position, Module);

     Inc(Position);

     Module^.Flags:=Module^.Flags and not mfFirst;

     Module:=Modules^.FirstThat(@LookupFirst);
    end;
  end;
 procedure ParseCompilerSwitches;
  begin
   if Module^.CompilerSwitches = nil then
    Module^.CompilerSwitches:=NewStr(ParseString)
   else
    Error('redefinition of CompilerSwitches');
  end;
 begin
  if IOResult <> 0 then;

  Assign(F, ConfigFName);
  Reset(F);

  if IOResult <> 0 then
   Failure('unable to open config');

  Line:=0;
  Module:=nil;

  while not Eof(F) do
   begin
    ReadLn(F, S);

    Inc(Line);

    TrimEx(S);

    if (S = '') or (S[1] = ';') then
     Continue;

    Keyword:=ExtractWord(1, S, [' ']);
    Value:=GetAllAfterSpace(S, 1);

    StUpcaseEx(Keyword);

    if Keyword = 'IF' then
     begin
      if not CheckConditional(ParseString) then
       Continue;

      Keyword:=ExtractWord(1, Value, [' ']);
      Value:=GetAllAfterSpace(Value, 1);

      StUpcaseEx(Keyword);
     end;

    if Keyword = 'IFNOT' then
     begin
      if CheckConditional(ParseString) then
       Continue;

      Keyword:=ExtractWord(1, Value, [' ']);
      Value:=GetAllAfterSpace(Value, 1);

      StUpcaseEx(Keyword);
     end;

    if Keyword = 'DEFINE' then ParseDefine else
    if Keyword = 'UNDEFINE' then ParseUndefine else
    if Keyword = 'VALID' then ParseValid else
    if Keyword = 'RELEASE' then Release:=ParseBoolean else
    if Keyword = 'UPDATEBUILD' then UpdateBuild:=ParseBoolean else
    if Keyword = 'COMPILEMODULES' then CompileModules:=ParseBoolean else
    if Keyword = 'COPYMODULES' then CopyModules:=ParseBoolean else
    if Keyword = 'COPYMODULESSOURCE' then CopyModulesSource:=ParseBoolean else
    if Keyword = 'COPYFILE' then ParseCopyFile else
    if Keyword = 'EXECBEFORE' then ParseExecBefore else
    if Keyword = 'EXEC' then ParseExec else
    if Keyword = 'CLEANUPDIRECTORY' then ParseCleanupDirectory else
    if Keyword = 'CREATEDIRECTORY' then ParseCreateDirectory else
    if Keyword = 'PLATFORM' then ParsePlatform else
    if Keyword = 'COPYEXECUTABLETO' then ParseCopyExecutableTo else
    if Keyword = 'COPYLIBRARYTO' then ParseCopyLibraryTo else
    if Keyword = 'COPYMODULESSOURCETO' then ParseCopyModulesSourceTo else
    if Keyword = 'BUILDSTORAGE' then
     begin
      BuildStorage:=ParseString;
      BuildInc:=ParseString;
     end else
    if Keyword = 'TITLE' then Title:=ParseString else
    if Keyword = 'VERSION' then Version:=ParseString else
    if Keyword = 'FILE_ID.DIZ' then ParseFileIdDiz else
    if Keyword = 'MODULE' then ParseModule else
    if Module = nil then Error('MODULE expected') else
    if Keyword = 'UNIT' then ParseUnit else
    if Keyword = 'EXECUTABLE' then Module^.Mode:=mmExecutable else
    if Keyword = 'FLAGS' then ParseFlags else
    if Keyword = 'SOURCESTARGET' then ParseSourcesTarget else
    if Keyword = 'PLATFORMS' then ParsePlatforms else
    if Keyword = 'COMPILERSWITCHES' then ParseCompilerSwitches else
     Error('unknown keyword "' + Keyword + '"');
   end;

  CheckModule;

  Close(F);

  if BuildStorage = '' then Error('BUILDSTORAGE must be defined correctly');
  if Title = '' then Error('TITLE must be defined correctly');
  if Version = '' then Error('VERSION must be defined correctly');

  CheckFirstModules;
 end;

{ Perform }

procedure Perform;
 var
  Param: Longint;
 function GetSwitch(var Switch: String): Boolean;
  begin
   if Param > ParamCount then
    GetSwitch:=False
   else
    begin
     GetSwitch:=True;

     Switch:=ParamStr(Param);

     Inc(Param);
    end;
  end;
 var
  Switch: String;
  Platform: PPlatform;
  Module: PModule;
  PlatformsToCompile: PCollection;
  ModulesToCompile: PCollection;
  Builds: PStream;
  K: Longint;
  ModulesCopied, SourcesCopied: Boolean;
 function LookupPlatform(const Platform: PPlatform): Boolean; far;
  begin
   LookupPlatform:=Platform^.Name = Switch[K];
  end;
 function LookupModule(const Module: PModule): Boolean; far;
  begin
   LookupModule:=Switch = StUpcase(Module^.Name^);
  end;
 procedure AddPlatform(const Platform: PPlatform); far;
  begin
   PlatformsToCompile^.Insert(Platform);
  end;
 procedure AddToCompile(const Module: PModule); far;
  begin
   ModulesToCompile^.Insert(Module);
  end;
 procedure DumpPlatform(const Platform: PPlatform); far;
  begin
   PrintStr(' ' + Platform^.FullName^);
  end;
 procedure DumpModule(const Module: PModule); far;
  begin
   PrintStr(' ' + Module^.Name^);
  end;
 function Compile(const Module: PModule): Boolean; far;
  function CompileToPlatform(const Platform: PPlatform): Boolean; far;
   var
    S, Prog, Params: String;
    rc: Longint;
   begin
    if Module^.SupportedPlatforms^.IndexOf(Platform) = -1 then
     begin
      CompileToPlatform:=Cancelled;

      Exit;
     end;

    S:=Platform^.Compiler^;

    ReplaceEx(S, '@fname', Module^.MainUnit^.FName^);
    ReplaceEx(S, '@switches', GetPString(Module^.CompilerSwitches));

    PrintStr(' -> ' + Platform^.FullName^ + ': ');

    SwapVectors;

    TrimEx(S);

    Prog:=ExtractWord(1, S, [' ']);
    Params:=GetAllAfterSpace(S, 1);

    TrimEx(Params);

    Exec(Prog, Params);

    rc:=DosExitCode;

    if rc <> 0 then
     begin
      PrintStr(#13#10'unable to compile ' + Module^.MainUnit^.FName^ + ' under ' + Platform^.FullName^ +
       ', rc=' + Long2Str(rc) + #13#10);

      CompileToPlatform:=True;
     end
    else
     CompileToPlatform:=Cancelled;

    SwapVectors;
   end;
  begin
   if (Module^.Flags and mfNoCompile <> 0) or not (Module^.Mode in [mmLibrary, mmExecutable]) then
    begin
     Compile:=False;

     Exit;
    end;

   PrintStr(#13#10'compiling ' + Module^.Name^ + ' "' + Module^.FullName^ + '" (' + Module^.MainUnit^.FName^ + ')'#13#10);

   Compile:=PlatformsToCompile^.FirstThat(@CompileToPlatform) <> nil;
  end;
 procedure LoadVersion;
  var
   Junk: xWord;
   DT: DateTime;
   F: Text;
  begin
   Builds:=New(PBufStream, Init(BuildStorage, stOpen, 2048));

   if Builds^.Status <> stOk then
    begin
     PrintStr('failed to open ' + BuildStorage + #13#10);

     Halt(255);
    end;

   Builds^.Read(Build, SizeOf(Build));

   Inc(Build);

   ReplaceMacros(Version);

   if BuildInc <> '' then
    begin
     if IOResult <> 0 then;

     Assign(F, BuildInc);
     Rewrite(F);

     if IOResult = 0 then
      begin
       with DT do GetDate(Year, Month, Day, Junk);

       WriteLn(F, 'const');
       with DT do WriteLn(F, ' Build             = ''', Build, '-', lz(Day) + lz(Month) + Copy(Long2Str(Year), 3, 2) + ''';');
       WriteLn(F, ' BuildNumber       = ', Build, ';');
       WriteLn(F, ' BuildDate         = ''', lz(DT.Day), '/', lz(DT.Month), '/', Long2Str(DT.Year), ''';');

       Close(F);
      end
     else
      PrintStr('failed to create ' + BuildInc + #13#10);
    end;
  end;
 procedure StoreVersion;
  var
   DT: DateTime;
   Junk: xWord;
   Date: Longint;
  begin
   if UpdateBuild then
    begin
     Builds^.Seek(0);

     Builds^.Write(Build, SizeOf(Build));

     with DT do GetDate(Year, Month, Day, Junk);
     with DT do GetTime(Hour, Min, Sec, Junk);

     PackTime(DT, Date);

     Builds^.Seek(Builds^.GetSize);

     Builds^.Write(Date, SizeOf(Date));
     Builds^.Write(Build, SizeOf(Build));
    end;

   Dispose(Builds, Done);
  end;
 function CreateFileIdDiz(const FileIdDiz: PFileIdDiz): Boolean; far;
  begin
   CreateFileIdDiz:=not FileIdDiz^.Create;
  end;
 function CopyModule(const Module: PModule): Boolean; far;
  var
   First: Boolean;
  function CopyModuleToPlatform(const Platform: PPlatform): Boolean; far;
   begin
    if Module^.SupportedPlatforms^.IndexOf(Platform) <> -1 then
     CopyModuleToPlatform:=not Module^.Copy(First, Platform)
    else
     CopyModuleToPlatform:=False;
   end;
  begin
   First:=True;

   CopyModule:=PlatformsToCompile^.FirstThat(@CopyModuleToPlatform) <> nil;

   if not First then
    begin
     PrintStr(#13#10);

     ModulesCopied:=True;
    end;
  end;
 function PerformCopy(const CopyQueueItem: PCopyQueueItem): Boolean; far;
  begin
   if CopyQueueItem^.Title <> nil then
    PrintStr(CopyQueueItem^.Title^ + #13#10);

   PerformCopy:=not CopyFile(CopyQueueItem^.Source^, CopyQueueItem^.Destination^);
  end;
 function PerformExecute(const Commandline: PString): Boolean; far;
  var
   Cmdline: String;
  begin
   SwapVectors;

   Cmdline:=Commandline^;

   ReplaceMacros(Cmdline);

   Exec(GetEnv('COMSPEC'), '/C ' + Cmdline);

   SwapVectors;

   if DosExitCode <> 0 then
    begin
     PrintStr(Cmdline + ': returned code ' + Long2Str(DosExitCode) + #13#10);

     PerformExecute:=True;
    end
   else
    PerformExecute:=False;
  end;
 function CopyModuleSource(const Module: PModule): Boolean; far;
  function Perform(const Target: PString): Boolean; far;
   begin
    Perform:=not Module^.CopySources(SourcesCopied, Target^);
   end;
  begin
   CopyModuleSource:=CopyModulesSourceTo^.FirstThat(@Perform) <> nil;
  end;
 function CleanupDirectory(const Directory: PString): Boolean; far;
  begin
   CleanupDirectory:=not EraseDirectoryContents(Directory^);
  end;
 function CreateDirectory(const Directory: PString): Boolean; far;
  begin
   if not jtMHLcmn.CreateDirectory(Directory^) then
    begin
     PrintStr('failed to create directory ' + Directory^ + #13#10);

     CreateDirectory:=True;
    end
   else
    CreateDirectory:=False;
  end;
 begin
  if ParamStr(1) = '/?' then
   begin
    PrintStr('syntax: build [/t:platforms] [/conditional] [module1 [module2 ...]]'#13#10#13#10);

    PrintStr('        /t:platforms         указывает платфоpмы для компиляции'#13#10);
    PrintStr('                             (все, если не указано)'#13#10);
    PrintStr('        module               имя модуля для компиляции'#13#10);
    PrintStr('                             (все, если не указано)'#13#10);
    PrintStr('        /conditional         опpеделить conditional'#13#10);

    Exit;
   end;

  Param:=1;

  PlatformsToCompile:=New(PCollection, Init($10, $10));
  ModulesToCompile:=New(PCollection, Init($10, $10));

  while GetSwitch(Switch) do
   begin
    if (Copy(Switch, 1, 3) = '/T:') or (Copy(Switch, 1, 3) = '/t:') then
     for K:=4 to Length(Switch) do
      begin
       Platform:=Platforms^.FirstThat(@LookupPlatform);

       if Platform = nil then
        begin
         Switch[K]:=Upcase(Switch[K]);

         Platform:=Platforms^.FirstThat(@LookupPlatform);

         if Platform = nil then
          begin
           Switch[K]:=Locase(Switch[K]);

           Platform:=Platforms^.FirstThat(@LookupPlatform);

           if Platform = nil then
            begin
             PrintStr('unknown platform "' + Switch[K] + '"'#13#10);

             Exit;
            end;
          end;
        end;

       PlatformsToCompile^.Insert(Platform);
      end
     else
    if Copy(Switch, 1, 1) = '/' then else
     begin
      StUpcaseEx(Switch);

      Module:=Modules^.FirstThat(@LookupModule);

      if Module = nil then
       begin
        PrintStr('unknown module "' + Switch + '"'#13#10);

        Exit;
       end;

      ModulesToCompile^.Insert(Module);
     end;
   end;

  LoadVersion;

  PrintStr('compiling: ' + Title + ' v' + Version + #13#10);

  if PlatformsToCompile^.Count = 0 then
   Platforms^.ForEach(@AddPlatform);

  PrintStr('target platforms:');

  PlatformsToCompile^.ForEach(@DumpPlatform);

  PrintStr(#13#10);

  if ModulesToCompile^.Count = 0 then
   Modules^.ForEach(@AddToCompile);

  PrintStr('modules:');

  ModulesToCompile^.ForEach(@DumpModule);

  PrintStr(#13#10);

  if Release then
   PrintStr('we''re going to make RELEASE!'#13#10);

  if CleanupDirectories^.FirstThat(@CleanupDirectory) = nil then
  if CreateDirectories^.FirstThat(@CreateDirectory) = nil then
  if ExecuteBeforeQueue^.FirstThat(@PerformExecute) = nil then
   if CompileModules and (ModulesToCompile^.FirstThat(@Compile) <> nil) then
    PrintStr(#13#10'build failed'#13#10)
   else
    if FileIdDizs^.FirstThat(@CreateFileIdDiz) = nil then
     begin
      PrintStr(#13#10);

      ModulesCopied:=False;

      if not CopyModules or (ModulesToCompile^.FirstThat(@CopyModule) = nil) then
       begin
        if ModulesCopied then
         PrintStr(#13#10);

        SourcesCopied:=False;

        if not CopyModulesSource or (ModulesToCompile^.FirstThat(@CopyModuleSource) = nil) then
         begin
          if SourcesCopied then
           PrintStr(#13#10);

          if CopyQueue^.FirstThat(@PerformCopy) = nil then
           if ExecuteQueue^.FirstThat(@PerformExecute) = nil then
            begin
             StoreVersion;

             PrintStr('job done, master'#13#10);
            end;
         end;
       end;
     end;

  PlatformsToCompile^.DeleteAll;
  ModulesToCompile^.DeleteAll;

  Dispose(ModulesToCompile, Done);
  Dispose(PlatformsToCompile, Done);
 end;

begin
 PrintStr(#13#10'Builder, v1.0, (q) by colombo // [sk], 2001.'#13#10#13#10);

 Platforms:=New(PPlatforms, Init($10, $10));
 Modules:=New(PModules, Init($10, $10));
 FileIdDizs:=New(PFileIdDizs, Init($10, $10));
 Conditionals:=New(PConditionals, Init($10, $10));
 CopyQueue:=New(PCopyQueue, Init($10, $10));
 ExecuteBeforeQueue:=New(PExecuteQueue, Init($10, $10));
 ExecuteQueue:=New(PExecuteQueue, Init($10, $10));
 CopyModulesSourceTo:=New(PCopyModulesSourceTo, Init($10, $10));
 CleanupDirectories:=New(PStrings, Init($10, $10));
 CreateDirectories:=New(PStrings, Init($10, $10));

 ParseConditionals;
 LoadConfig;
 Perform;

 Dispose(CreateDirectories, Done);
 Dispose(CleanupDirectories, Done);
 Dispose(CopyModulesSourceTo, Done);
 Dispose(ExecuteQueue, Done);
 Dispose(ExecuteBeforeQueue, Done);
 Dispose(CopyQueue, Done);
 Dispose(Conditionals, Done);
 Dispose(FileIdDizs, Done);
 Dispose(Platforms, Done);
 Dispose(Modules, Done);
end.