unit APIccCmn;

interface
uses
     Objects,
     Strings,
     Drivers,

     jtMHLcmn,
     PlugSIDE,
     Thunks,

     APICmn,

     ccCommon,

     Wizard;

const
 ccCodeFName                                    = 'ccjtapi?.pas';
 ccCodeUnitName                                 = 'ccJTAPI?';

 ccUnitSuffixes         : array[1..36] of Char  = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
 ccUnitSuffix           : Byte                  = 1;

 ccWrittenCounter       : Longint               = 0;
 ccTotalWrittenCounter  : Longint               = 0;

function ParseEntryParamMode(const P: String): TEntryParamMode;

procedure ccImport(const FName: String; const Root: PSection);

procedure ccWriteUnitHeader;
procedure ccWriteUnitFooter;

procedure ccWrite(const Section: PSection);

implementation

type
 TExpressionType = (etString,
                    etNumber,
                    etBoolean);

 TParamModeInfo = packed record
  Name, VarName, CallPrefix, CallSuffix: PChar;
  Reassign: Boolean;
 end;

const
 FunctionResultToExpressionType: array[TFunctionResult] of TExpressionType = (
                    etString,
                    etNumber,
                    etBoolean,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber);

 ParamModeToExpressionType: array[TEntryParamMode] of TExpressionType =
                   (etNumber,
                    etString,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etBoolean,
                    etNumber,
                    etNumber,
                    etString,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etNumber,
                    etString,
                    etNumber,
                    etNumber);

 ExpressionTypeName: array[TExpressionType] of String[7] = (
                    'String',
                    'Longint',
                    'Boolean');

 ParamModeInfo: array[TEntryParamMode] of TParamModeInfo = (
  (Name: 'Byte'; VarName: 'Longint'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'String'; VarName: 'String'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'Word'; VarName: 'Longint'; CallPrefix: 'Word('; CallSuffix: ')'; Reassign: True),
  (Name: 'Longint'; VarName: 'Longint'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'xInteger'; VarName: 'Longint'; CallPrefix: 'xInteger('; CallSuffix: ')'; Reassign: True),
  (Name: 'System.Word'; VarName: 'Longint'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'System.Integer'; VarName: 'Longint'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'Boolean'; VarName: 'Boolean'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'Pointer'; VarName: 'Pointer'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'PString'; VarName: 'PString'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'Char'; VarName: 'String'; CallPrefix: 'String2Char('; CallSuffix: ')'; Reassign: True),
  (Name: 'PChar'; VarName: 'PChar'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TAddress'; VarName: 'PAddress'; CallPrefix: ''; CallSuffix: '^'; Reassign: False),
  (Name: 'PAddress'; VarName: 'PAddress'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TAreaFormat'; VarName: 'PAreaFormat'; CallPrefix: ''; CallSuffix: '^'; Reassign: False),
  (Name: 'PAreaFormat'; VarName: 'PAreaFormat'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'PPointer'; VarName: 'PPointer'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TDateTime'; VarName: 'PDateTime'; CallPrefix: ''; CallSuffix: '^'; Reassign: False),
  (Name: 'PDateTime'; VarName: 'PDateTime'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TPackAreaCallback'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TRestrictionValueParser'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TRestrictionCallback'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginInformation'; VarName: 'PPluginInformation'; CallPrefix: ''; CallSuffix: '^'; Reassign: False),
  (Name: 'TPluginHandleCmdlineSwitch'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginHandleCommand'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginHandleConfigSwitch'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginShowHelp'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginHandleAreaSwitch'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginHandleLinkSwitch'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginExportAreaSwitches'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TPluginExportLinkSwitches'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'PStreamLinker'; VarName: 'PStreamLinker'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TTechInfo'; VarName: 'PTechInfo'; CallPrefix: ''; CallSuffix: '^'; Reassign: False),
  (Name: 'PTechInfo'; VarName: 'PTechInfo'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TStorageService'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TStorageAction'; VarName: 'Longint'; CallPrefix: 'TStorageAction('; CallSuffix: ')'; Reassign: True),
  (Name: 'PFormatReader'; VarName: 'PFormatReader'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'PFormatWriter'; VarName: 'PFormatWriter'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'PFormatPreprocessor'; VarName: 'PFormatPreprocessor'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'PFormatPostprocessor'; VarName: 'PFormatPostprocessor'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'PFormatOutprocessor'; VarName: 'PFormatOutprocessor'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TTossMessage'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TTossMessageToLinks'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'TTossToBadmail'; VarName: '/'; CallPrefix: '_'; CallSuffix: ''; Reassign: True),
  (Name: 'PText'; VarName: 'PText'; CallPrefix: ''; CallSuffix: ''; Reassign: True),
  (Name: 'TCommandWhen'; VarName: 'record case Byte of 1: (When: TCommandWhen); 2: (Junk: Longint) end'; CallPrefix: '';
    CallSuffix: '.When'; Reassign: True),
  (Name: 'TCharSet'; VarName: 'String'; CallPrefix: 'String2CharSet('; CallSuffix: ')^'; Reassign: True),
  (Name: '?'; VarName: 'Pointer'; CallPrefix: ''; CallSuffix: '^'; Reassign: False),
  (Name: 'PSearchRec'; VarName: 'PSearchRec'; CallPrefix: ''; CallSuffix: ''; Reassign: True));

 ParamModeName: array[TEntryParamMode] of String[26] = (
                    'Byte',
                    'String',
                    'Word',
                    'Longint',
                    'xInteger',
                    'System.Word',
                    'System.Integer',
                    'Boolean',
                    'Pointer',
                    'PString',
                    'Char',
                    'PChar',
                    'TAddress',
                    'PAddress',
                    'TAreaFormat',
                    'PAreaFormat',
                    'PPointer',
                    'TDateTime',
                    'PDateTime',
                    'TPackAreaCallback',
                    'TRestrictionValueParser',
                    'TRestrictionCallback',
                    'TPluginInformation',
                    'TPluginHandleCmdlineSwitch',
                    'TPluginHandleCommand',
                    'TPluginHandleConfigSwitch',
                    'TPluginShowHelp',
                    'TPluginHandleAreaSwitch',
                    'TPluginHandleLinkSwitch',
                    'TPluginExportAreaSwitches',
                    'TPluginExportLinkSwitches',
                    'PStreamLinker',
                    'TTechInfo',
                    'PTechInfo',
                    'TStorageService',
                    'TStorageAction',
                    'PFormatReader',
                    'PFormatWriter',
                    'PFormatPreprocessor',
                    'PFormatPostprocessor',
                    'PFormatOutprocessor',
                    'TTossMessage',
                    'TTossMessageToLinks',
                    'TTossToBadmail',
                    'PText',
                    'TCommandWhen',
                    'TCharSet',
                    '?',
                    'PSearchRec');

 ParamModeSize: array[TEntryParamMode] of Longint = (
                    SizeOf(Byte),
                    SizeOf(String),
                    SizeOf(Word),
                    SizeOf(Longint),
                    SizeOf(xInteger),
                    SizeOf(System.Word),
                    SizeOf(System.Integer),
                    SizeOf(Boolean),
                    SizeOf(Pointer),
                    SizeOf(PString),
                    SizeOf(Char),
                    SizeOf(PChar),
                    SizeOf(TAddress),
                    SizeOf(PAddress),
                    SizeOf(TAreaFormat),
                    SizeOf(PAreaFormat),
                    SizeOf(PPointer),
                    SizeOf(TDateTime),
                    SizeOf(PDateTime),
                    SizeOf(TPackAreaCallback),
                    SizeOf(TRestrictionValueParser),
                    SizeOf(TRestrictionCallback),
                    SizeOf(TPluginInformation),
                    SizeOf(TPluginHandleCmdlineSwitch),
                    SizeOf(TPluginHandleConfigSwitch),
                    SizeOf(TPluginHandleCommand),
                    SizeOf(TPluginShowHelp),
                    SizeOf(TPluginHandleAreaSwitch),
                    SizeOf(TPluginHandleLinkSwitch),
                    SizeOf(TPluginExportAreaSwitches),
                    SizeOf(TPluginExportLinkSwitches),
                    SizeOf(PStreamLinker),
                    SizeOf(TTechInfo),
                    SizeOf(PTechInfo),
                    SizeOf(TStorageService),
                    SizeOf(TStorageAction),
                    SizeOf(PFormatReader),
                    SizeOf(PFormatWriter),
                    SizeOf(PFormatPreprocessor),
                    SizeOf(PFormatPostprocessor),
                    SizeOf(PFormatOutprocessor),
                    SizeOf(TTossMessage),
                    SizeOf(TTossMessageToLinks),
                    SizeOf(TTossToBadmail),
                    SizeOf(PText),
                    SizeOf(TCommandWhen),
                    SizeOf(TCharSet),
                    SizeOf(Pointer),
                    SizeOf(PSearchRec));

 NeedAbsoluteVariables: set of TEntryParamMode = [
                    epmTPackAreaCallback,
                    epmTRestrictionValueParser,
                    epmTRestrictionCallback,
                    epmTPluginHandleCmdlineSwitch,
                    epmTPluginHandleConfigSwitch,
                    epmTPluginHandleCommand,
                    epmTPluginShowHelp,
                    epmTPluginHandleAreaSwitch,
                    epmTPluginHandleLinkSwitch,
                    epmTPluginExportAreaSwitches,
                    epmTPluginExportLinkSwitches,
                    epmTStorageService,
                    epmTTossMessage,
                    epmTTossMessageToLinks,
                    epmTTossToBadmail];

{ ParseEntryParamMode }

function ParseEntryParamMode(const P: String): TEntryParamMode;
 var
  Mode: TEntryParamMode;
 begin
  for Mode:=Low(Mode) to High(Mode) do
   if ParamModeName[Mode] = P then
    begin
     ParseEntryParamMode:=Mode;

     Exit;
    end;

  Error('brain is dead, param mode "' + P + '" unknown');
 end;

{ ccImport }

procedure ccImport(const FName: String; const Root: PSection);
 var
  Count: Longint;
  Prefix, Name, Parameters: String;
 begin
  Start(FName);

  Count:=0;

  Assign(F, FName);
  Reset(F);

  if IOResult <> 0 then
   Error('failed to open');

  while GetLine(Line) do
   begin
    if Pos('{*}', Line) = 0 then
     Continue;

    ReplaceEx(Line, '{*}', '');

    TrimEx(Line);

    Prefix:=ExtractWord(1, Line, [' ']);

    Line:=GetAllAfterSpace(Line, 1);

    TrimEx(Line);

    Name:=ExtractWord(1, Line, ['(', ':', ';']);
    Parameters:=Copy(Line, Length(Name) + 1, 255);

    if Prefix = '{' then else
    if Prefix = 'function' then
     begin
      Root^.CreateEntry(Name, Parameters, emFunction);

      Inc(Count);
     end else
    if Prefix = 'procedure' then
     begin
      Root^.CreateEntry(Name, Parameters, emProcedure);

      Inc(Count);
     end
    else
     Error('unknown prefix "' + Prefix + '"');
   end;

  Close(F);

  Finished(Long2Str(Count) + ' entries added');
 end;

{ ccWriteUnitHeader }

procedure ccWriteUnitHeader;
 begin
  Start(Replace(ccCodeFName, '?', ccUnitSuffixes[ccUnitSuffix]));

  Assign(F, Replace(ccCodeFName, '?', ccUnitSuffixes[ccUnitSuffix]));
  Rewrite(F);

  if IOResult <> 0 then
   Error('failed to create');

  WriteLn(F, '{$IFNDEF VIRTUALPASCAL}');
  WriteLn(F, '{$D-}');
  WriteLn(F, '{$ENDIF}');
  WriteLn(F, 'unit ', Replace(ccCodeUnitName, '?', ccUnitSuffixes[ccUnitSuffix]), ';');
  WriteLn(F);
  WriteLn(F, 'interface');
  WriteLn(F, 'uses');
  WriteLn(F, '     PlugAPI,');
  WriteLn(F, '     PlugSIDE,');
  WriteLn(F);
  WriteLn(F, '     Objects,');
  WriteLn(F, '     Strings,');
  WriteLn(F);
  WriteLn(F, '     ccAPI,');
  WriteLn(F, '     ccAction,');
  WriteLn(F, '     ccCmn,');
  WriteLn(F, '     ccCode,');
  WriteLn(F, '     ccExpr,');
  WriteLn(F, '     ccJTSupp,');
  WriteLn(F, '     ccProto,');
  WriteLn(F, '     ccRoot,');
  WriteLn(F, '     ccSupp,');
  WriteLn(F, '     ccToken,');
  WriteLn(F, '     ccCommon,');
  WriteLn(F);
  WriteLn(F, '     jtMHLcmn,');
  WriteLn(F);
  WriteLn(F, '     Thunks,');
  WriteLn(F);
  WriteLn(F, '     Wizard;');
  WriteLn(F);
  WriteLn(F, 'procedure AddJTAPIProtos(const Target: PActions);');
  WriteLn(F);
  WriteLn(F, 'implementation');
  WriteLn(F);

  ccEntries:=New(PCollection, Init($100, $100));
 end;

{ ccWriteUnitFooter }

procedure ccWriteUnitFooter;
 procedure WriteCreator(const Entry: PEntry); far;
  begin
   WriteLn(F, 'function Creator', StUpcase(Entry^.Owner^.QueryccName + Entry^.Name^),
    '(const Tokenizer, Actions: Pointer): Pointer;');

   WriteLn(F, ' begin');
   Write(F, '  Creator', StUpcase(Entry^.Owner^.QueryccName + Entry^.Name^),
    ':=New(P', Entry^.Owner^.QueryccName + Entry^.Name^, ', Init');

   if Entry^.Params^.Count = 0 then
    Write(F, '(''', Entry^.Owner^.QueryccName, Entry^.Name^, ''', Actions)')
   else
    Write(F, '(Tokenizer, Actions)');

   WriteLn(F, ');');
   WriteLn(F, ' end;');

   WriteLn(F);
  end;
 procedure WriteAddProto(const Entry: PEntry); far;
  var
   S: String;
  begin
   S:='  Target^.Identifiers^.AddIdentifier(';

   if Entry^.Mode = emProcedure then
    S:=S + 'imActionProto'
   else
    case FunctionResultToExpressionType[Entry^.Result] of
     etString: S:=S + 'imStringExpressionProto';
     etNumber: S:=S + 'imNumberExpressionProto';
     etBoolean: S:=S + 'imBooleanExpressionProto';
    end;

   S:=S + ', New(PProtoCreator, Init(''' + StUpcase(Entry^.Owner^.QueryccName + Entry^.Name^) +
                                     ''', Creator' + StUpcase(Entry^.Owner^.QueryccName + Entry^.Name^) + ')));';

   if Length(S) > 126 then
    ReplaceEx(S, ', Creator', ','#13#10'    Creator');

   WriteLn(F, S);
  end;
 begin
  ccEntries^.ForEach(@WriteCreator);

  WriteLn(F, '{ AddJTAPIProtos }');
  WriteLn(F);
  WriteLn(F, 'procedure AddJTAPIProtos(const Target: PActions);');
  WriteLn(F, ' begin');

  ccEntries^.ForEach(@WriteAddProto);

  ccEntries^.DeleteAll;

  Dispose(ccEntries, Done);

  WriteLn(F, ' end;');
  WriteLn(F);
  WriteLn(F, 'end.');

  Close(F);

  Finished(Long2Str(ccWrittenCounter) + ' object' + _s(ccWrittenCounter) + ' written');

  Inc(ccUnitSuffix);

  if ccUnitSuffix > High(ccUnitSuffixes) then
   Error('too many sections');
 end;

{ ccWrite }

procedure ccWrite(const Section: PSection);
 procedure WriteSection(const Section: PSection); far;
  begin
   ccWrite(Section);
  end;
 procedure WriteEntryCode(const Entry: PEntry); forward;
 procedure WriteEntry(const Entry: PEntry); far;
  procedure WriteParamHeader(const Param: PEntryParam); far;
   begin
    Write(F, '  _', Param^.Name^, ': ');

    case ParamModeToExpressionType[Param^.Mode] of
     etString: Write(F, 'PStringExpression');
     etNumber: Write(F, 'PNumberExpression');
     etBoolean: Write(F, 'PBooleanExpression');
    end;

    WriteLn(F, ';');
   end;
  begin
   WriteLn(F, '{ ', WrapComment(1, Section^.QueryccName + Entry^.Name^ + Entry^.Parameters^ + ' }'));
   WriteLn(F);

   WriteLn(F, 'type');
   WriteLn(F, ' P', Section^.QueryccName, Entry^.Name^, ' = ^T', Section^.QueryccName, Entry^.Name^, ';');

   case Entry^.Mode of
    emProcedure: WriteLn(F, ' T', Section^.QueryccName, Entry^.Name^, ' = object(TAction)');
    emFunction:
     begin
      Write(F, ' T', Section^.QueryccName, Entry^.Name^, ' = object(');

      case FunctionResultToExpressionType[Entry^.Result] of
       etString: Write(F, 'TStringExpression');
       etNumber: Write(F, 'TNumberExpression');
       etBoolean: Write(F, 'TBooleanExpression');
      end;

      WriteLn(F, ')');
     end;
   end;

   if Entry^.Params^.Count > 0 then
    begin
     Entry^.Params^.ForEach(@WriteParamHeader);

     WriteLn(F);
     WriteLn(F, '  constructor Init(const Tokenizer: PTokenizer; const Actions: PActions);');
    end;

   case Entry^.Mode of
    emProcedure: WriteLn(F, '  function Execute(const Data: PExecuteData): TExecuteResult; virtual;');
    emFunction: WriteLn(F, '  procedure Get(const ExecuteData: PExecuteData; var Value); virtual;');
   end;

   if Entry^.Params^.Count > 0 then
    WriteLn(F, '  destructor Done; virtual;');

   WriteLn(F, ' end;');
   WriteLn(F);

   WriteEntryCode(Entry);

   ccEntries^.Insert(Entry);

   if ccWrittenCounter >= 100 then
    begin
     ccWriteUnitFooter;
     ccWriteUnitHeader;

     ccWrittenCounter:=0;
    end
   else
    begin
     Inc(ccWrittenCounter);
     Inc(ccTotalWrittenCounter);
    end;
  end;
 procedure WriteEntryCode(const Entry: PEntry);
  var
   First: Boolean;
  function ExecuteData: String;
   begin
    case Entry^.Mode of
     emFunction: ExecuteData:='ExecuteData';
     emProcedure: ExecuteData:='Data';
    end;
   end;
  procedure ParamConstructor(const Param: PEntryParam); far;
   begin
    WriteLn(F);

    Write(F, '  _', Param^.Name^, ':=');

    case ParamModeToExpressionType[Param^.Mode] of
     etString: Write(F, 'Actions^.ParseStringExpression(Tokenizer, True)');
     etNumber: Write(F, 'Actions^.ParseNumberExpression(Tokenizer, True, [])');
     etBoolean: Write(F, 'Actions^.ParseBooleanExpression(Tokenizer, True)');
    end;

    WriteLn(F, ';');

    if (Param^.Prefix = eppVar) and (Param^.Mode <> epmVarPointer) then
     begin
      WriteLn(F);

      WriteLn(F, '  if not _', Param^.Name^, '^.Assignable then');
      Write(F, '   Tokenizer^.AssignableExpressionExpected(');

      case ParamModeToExpressionType[Param^.Mode] of
       etString: Write(F, 'etString');
       etNumber: Write(F, 'etNumber');
       etBoolean: Write(F, 'etBoolean');
      end;

      WriteLn(F, ');');
     end;

    if Entry^.Params^.IndexOf(Param) <> Entry^.Params^.Count - 1 then
     begin
      WriteLn(F);

      WriteLn(F, '  Tokenizer^.Next([tmComma]);');
     end;
   end;
  procedure ParamDestructor(const Param: PEntryParam); far;
   begin
     WriteLn(F, '  Dispose(_', Param^.Name^, ', Done);');
   end;
  procedure ParamVar(const Param: PEntryParam); far;
   begin
    if First then
     begin
      WriteLn(F, ' var');

      First:=False;
     end;

    if Param^.Mode in NeedAbsoluteVariables then
     begin
      WriteLn(F, '  ___', Param^.Name^, ': ', ParamModeName[Param^.Mode], ';');

      Write(F, '  __', Param^.Name^, ': ');

      case ParamModeSize[Param^.Mode] of
       1: Write(F, 'Byte');
       2: Write(F, 'Word');
       4: Write(F, 'Longint');
      else
       Write(F, '!! brain becomes dead');
      end;

      WriteLn(F, ' absolute ___', Param^.Name^, ';');
     end
    else
     begin
      WriteLn(F, '  __', Param^.Name^, ': ', ParamModeInfo[Param^.Mode].VarName, ';');
     end;
   end;
  procedure ParamCall(const Param: PEntryParam); far;
   begin
    Write(F, ParamModeInfo[Param^.Mode].CallPrefix,
             '__', Param^.Name^,
             ParamModeInfo[Param^.Mode].CallSuffix);

    if Entry^.Params^.IndexOf(Param) <> Entry^.Params^.Count - 1 then
     begin
      WriteLn(F, ', ');

      Write(F, '    ');
     end;
   end;
  procedure ParamBeforeAssigner(const Param: PEntryParam); far;
   begin
    First:=False;

    WriteLn(F, '  _', Param^.Name^, '^.Get(', ExecuteData, ', __', Param^.Name^, ');');
   end;
  procedure ParamAfterAssigner(const Param: PEntryParam); far;
   begin
    if (Param^.Prefix = eppVar) and ParamModeInfo[Param^.Mode].Reassign then
     begin
      if First then
       begin
        WriteLn(F);

        First:=False;
       end;

      WriteLn(F, '  _', Param^.Name^, '^.Assign(', ExecuteData, ', __', Param^.Name^, ');');
     end;
   end;
  begin
   if Entry^.Params^.Count > 0 then
    begin
     WriteLn(F, 'constructor T', Section^.QueryccName, Entry^.Name^, '.Init(const Tokenizer: PTokenizer; ' +
      'const Actions: PActions);');

     WriteLn(F, ' begin');

     WriteLn(F, '  inherited Init(''', Section^.QueryccName, Entry^.Name^, ''', Actions);');

     WriteLn(F);
     WriteLn(F, '  Tokenizer^.Next([tmOpenBracket]);');

     Entry^.Params^.ForEach(@ParamConstructor);

     WriteLn(F);
     WriteLn(F, '  Tokenizer^.Next([tmCloseBracket]);');
     WriteLn(F, ' end;');
     WriteLn(F);
    end;

   case Entry^.Mode of
    emProcedure: WriteLn(F, 'function T', Section^.QueryccName, Entry^.Name^, '.Execute(const Data: PExecuteData): ',
     'TExecuteResult;');
    emFunction: WriteLn(F, 'procedure T', Section^.QueryccName, Entry^.Name^, '.Get(const ExecuteData: PExecuteData; ',
     'var Value);');
   end;

   First:=True;

   Entry^.Params^.ForEach(@ParamVar);

   WriteLn(F, ' begin');

   First:=True;

   Entry^.Params^.ForEach(@ParamBeforeAssigner);

   if not First then
    WriteLn(F);

   case Entry^.Mode of
    emProcedure:
     begin
      Write(F, '  ', Section^.QueryccFullNameDot, Entry^.Name^);

      if Entry^.Params^.Count <> 0 then
       begin
        Write(F, '(');

        Entry^.Params^.ForEach(@ParamCall);

        Write(F, ')');
       end;

      WriteLn(F, ';');
     end;
    emFunction:
     begin
      case FunctionResultToExpressionType[Entry^.Result] of
       etString: Write(F, '  String(Value):=');
       etNumber: Write(F, '  Longint(Value):=Longint(');
       etBoolean: Write(F, '  Boolean(Value):=');
      end;

      Write(F, Section^.QueryccFullNameDot, Entry^.Name^);

      if Entry^.Params^.Count <> 0 then
       begin
        Write(F, '(');

        Entry^.Params^.ForEach(@ParamCall);

        Write(F, ')');
       end;

      if FunctionResultToExpressionType[Entry^.Result] = etNumber then
       Write(F, ')');

      WriteLn(F, ';');
     end;
   end;

   First:=True;

   Entry^.Params^.ForEach(@ParamAfterAssigner);

   if Entry^.Mode = emProcedure then
    begin
     WriteLn(F);

     WriteLn(F, '  Execute:=erOk;');
    end;

   WriteLn(F, ' end;');

   if Entry^.Params^.Count > 0 then
    begin
     WriteLn(F);

     WriteLn(F, 'destructor T', Section^.QueryccName, Entry^.Name^, '.Done;');
     WriteLn(F, ' begin');

     Entry^.Params^.ForEach(@ParamDestructor);

     WriteLn(F);
     WriteLn(F, '  inherited Done;');
     WriteLn(F, ' end;');
    end;

   WriteLn(F);
  end;
 begin
  Section^.Sections^.ForEach(@WriteSection);

  Section^.Entries^.ForEach(@WriteEntry);
 end;

end.