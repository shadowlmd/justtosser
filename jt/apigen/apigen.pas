uses
     Objects,
     Strings,
     Drivers,

     APICmn,
     APIccCmn,

     Wizard,
     Leaker;

var
 Root, Section: PSection;
 WizardRoot, SupportRoot, PlugSideRoot,
 PlugUtilRoot, jtMHLcmnRoot: PCustomSection;
 Prefix: String;
 Mode: (pmNone, pmData);
 Leak: Longint;
 K: Byte;

{ ParseSection }

procedure ParseSection;
 var
  K, Last: Byte;
 begin
  Line:=ExtractWord(2, Line, [' ']);

  Last:=WordCount(Line, ['.']);

  Section:=Root;

  if ExtractWord(1, Line, ['.']) <> Root^.Name^ then
   Error(Root^.Name^ + ' expected');

  for K:=2 to Last do
   Section:=Section^.CreateSection(ExtractWord(K, Line, ['.']), False);
 end;

{ ParseEntry }

procedure ParseEntry(const EntryMode: TEntryMode);
 const
  ExportSuffix = ' export;';
 var
  S, Name, Parameters: String;
  BracketPos, DoubleDotPos: Byte;
 begin
  if Section = nil then
   Error('section identifier expected');

  while Copy(Line, Length(Line) - Length(ExportSuffix) + 1, Length(ExportSuffix)) <> ExportSuffix do
   begin
    if (Length(Line) = 255) or not GetLine(S) then
     Error('unable to reach "' + ExportSuffix + '"');

    Line:=Line + ' ' + S;

    S:=ExtractWord(1, S, [' ']);

    if (S = 'function') or (S = 'procedure') or (S = '{') then
     Error('possibly "' + ExportSuffix + '" skipped');
   end;

  Line:=GetAllAfterSpace(Line, 1);

  Name:=ExtractWord(1, Line, ['(', ':', ';']);
  Parameters:=Copy(Line, Length(Name) + 1, 255);

  Dec(Parameters[0], Length(ExportSuffix));

  Section^.CreateEntry(Name, Parameters, EntryMode);
 end;

{ Check }

procedure Check(const Section: PSection);
 procedure CheckSection(const Section: PSection); far;
  begin
   Check(Section);
  end;
 begin
  if Section^.Entries^.Count > MaxEntries then
   begin
    MaxEntries:=Section^.Entries^.Count;

    MaxEntriesSection:=Section;
   end;

  Section^.Sections^.ForEach(@CheckSection);
 end;

{ WriteTypes }

procedure WriteTypes(const Section: PSection);
 function EntryModeToString(const Mode: TEntryMode): String;
  begin
   case Mode of
    emProcedure: EntryModeToString:='procedure';
    emFunction: EntryModeToString:='function';
   end;
  end;
 procedure WriteSection(const Section: PSection); far;
  begin
   WriteTypes(Section);
  end;
 procedure WriteSectionEntry(const Section: PSection); far;
  begin
   WriteLn(F, '  ', Section^.Name^, ': T', Section^.QueryFullName, ';');
  end;
 procedure WriteEntry(const Entry: PEntry); far;
  var
   Prefix, S, Word: String;
   K: Byte;
  begin
   Prefix:='  ' + Entry^.Name^ + ': ';

   S:=Prefix + EntryModeToString(Entry^.Mode);

   for K:=1 to WordCount(Entry^.Parameters^, [' ']) do
    begin
     Word:=ExtractWord(K, Entry^.Parameters^, [' ']);

     S:=S + Word + ' ';

     if Length(S) > 80 then
      begin
       while S[Length(S)] = ' ' do SetLength(S, Length(S) - 1);

       WriteLn(F, S);

       S:=Pad('', Length(Prefix));
      end;
    end;

   while S[Length(S)] = ' ' do SetLength(S, Length(S) - 1);

   if S <> '' then
    WriteLn(F, S);
  end;
 begin
  Section^.Sections^.ForEach(@WriteSection);

  WriteLn(F, ' T', Section^.QueryFullName, ' = packed record');

  if Section^.Sections^.Count = 0 then
   begin
    WriteLn(F, '  case Byte of');
    WriteLn(F, '   1: (');

    Section^.Entries^.ForEach(@WriteEntry);

    WriteLn(F, '   );');
    WriteLn(F, '   2: (Fertilizers: array[1..', Fertilizers, '] of Pointer);');
   end
  else
   begin
    Section^.Entries^.ForEach(@WriteEntry);

    if Section^.Entries^.Count > 0 then
     WriteLn(F);

    WriteLn(F, '  Fertilizers: array[', Section^.Entries^.Count + 1, '..', Fertilizers, '] of Pointer;');
    WriteLn(F);

    Section^.Sections^.ForEach(@WriteSectionEntry);
   end;

  WriteLn(F, ' end;');
  WriteLn(F);
 end;

{ WritePlugins }

procedure WritePlugins(const Section: PSection);
 procedure WriteSection(const Section: PSection); far;
  begin
   WritePlugins(Section);
  end;
 procedure WriteEntry(const Entry: PEntry); far;
  begin
   WriteLn(F, '  jt', Section^.QueryFullNameDot, '.', Entry^.Name^, ':=', HostAPIUnit, '.', Entry^.OriginalName^, ';');
  end;
 begin
  Section^.Sections^.ForEach(@WriteSection);

  Section^.Entries^.ForEach(@WriteEntry);

  WriteLn(F);
 end;

begin
 PrintStr(Title + ' v' + Version + ' (q) by ' + Copyright + '.'#13#10#13#10);

 LeakFix(Leak);

 Root:=New(PSection, Init('JTAPI', nil));
 WizardRoot:=New(PCustomSection, Init('Wizard', nil));
 SupportRoot:=New(PCustomSection, Init('ccsupp', nil));
 PlugSideRoot:=New(PCustomSection, Init('PlugSIDE', nil));
 PlugUtilRoot:=New(PCustomSection, Init('PlugUTIL', nil));
 jtMHLcmnRoot:=New(PCustomSection, Init('jtMHLcmn', nil));

 { load HostAPI }

 Start(HostAPI);

 Assign(F, HostAPI);
 Reset(F);

 Mode:=pmNone;

 LineNo:=0;

 if IOResult = 0 then
  begin
   while GetLine(Line) do
    begin
     if Line = '{// API start //}' then
      begin
       Mode:=pmData;

       Continue;
      end else
     if Line = '{// API end //}' then
      begin
       Mode:=pmNone;

       Continue;
      end
     else
      if Mode <> pmData then
       Continue;

     Prefix:=ExtractWord(1, Line, [' ']);

     if Prefix = '{' then ParseSection else
     if Prefix = 'function' then ParseEntry(emFunction) else
     if Prefix = 'procedure' then ParseEntry(emProcedure) else
      Error('unknown prefix "' + Prefix + '"');
    end;

   Close(F);

   Finished(Long2Str(TotalSections) + ' sections, ' +
            Long2Str(TotalEntries) + ' entries');

   if Root^.Sections^.Count = 0 then
    Error('root has no sections! wow!');

   { write PlugAPI }

   Start(PlugAPI);

   Assign(F, PlugAPI);
   Rewrite(F);

   if IOResult = 0 then
    begin
     Check(Root);

     if MaxEntries > Fertilizers then
      Error('not enough fertilizers for ' + MaxEntriesSection^.Name^);

     WriteLn(F, 'unit ', PlugAPIUnit, ';');
     WriteLn(F);
     WriteLn(F, '{');
     WriteLn(F, ' autocreated by ', Title, ' v', Version, '.');
     WriteLn(F);
     WriteLn(F, ' (q) by ', Copyright, '.');
     WriteLn(F);
     WriteLn(F, ' // created at ', GetBinkDateTime);
     WriteLn(F, ' // total sections: ', TotalSections);
     WriteLn(F, ' // total entries: ', TotalEntries);
     WriteLn(F, ' // max entries per section: ', MaxEntries, ' (', MaxEntriesSection^.Name^, ')');
     WriteLn(F, ' // fertilizers per section: ', Fertilizers);
     WriteLn(F, '}');
     WriteLn(F);
     WriteLn(F, 'interface');
     WriteLn(F, 'uses');
     WriteLn(F, '     Objects,');
     WriteLn(F);
     WriteLn(F, '     Wizard,');
     WriteLn(F);
     WriteLn(F, '     jtMHLcmn,');
     WriteLn(F);
     WriteLn(F, '     Thunks,');
     WriteLn(F);
     WriteLn(F, '     PlugSIDE;');
     WriteLn(F);
     WriteLn(F, 'const');
     WriteLn(F, ' APIVersion = ', APIVersion, ';');
     WriteLn(F);
     WriteLn(F, 'type');

     WriteTypes(Root);

     WriteLn(F, 'var');
     WriteLn(F, ' jt: T', Root^.Name^, ';');
     WriteLn(F);
     WriteLn(F, 'implementation');
     WriteLn(F);
     WriteLn(F, 'end.');

     Close(F);

     Finished(Long2Str(TotalEntries) + ' entries written');

     { write plugins.inc }

     Start(Plugins);

     Assign(F, Plugins);
     Rewrite(F);

     if IOResult = 0 then
      begin
       WriteLn(F, 'procedure Setup', Root^.Name^, ';');
       WriteLn(F, ' begin');

       WritePlugins(Root);

       WriteLn(F, '  { total: ', TotalSections, ' sections, ', TotalEntries, ' entries }');

       WriteLn(F, ' end;');

       Close(F);

       Finished(Long2Str(TotalEntries) + ' entries written');

       { import additional units to provide cool support in CC :}

       SoftPrefixMode:=True;

       ccImport('E:\Engine\Tools\Wizard.pas', WizardRoot);
       ccImport('E:\Engine\JT\ccSupp.pas', SupportRoot);
       ccImport('E:\Engine\JT\PlugSIDE.pas', PlugSideRoot);
       ccImport('E:\Engine\JT\PlugUTIL.pas', PlugUtilRoot);
       ccImport('E:\Engine\JT\jtMHL\jtMHLcmn.pas', jtMHLcmnRoot);

       { ccJTAPI? }

       ccWriteUnitHeader;

       ccWrite(Root);
       ccWrite(WizardRoot);
       ccWrite(SupportRoot);
       ccWrite(PlugUtilRoot);
       ccWrite(PlugSideRoot);
       ccWrite(jtMHLcmnRoot);

       ccWriteUnitFooter;

       { ccJTAPI }

       Start(Replace(ccCodeFName, '?', ''));

       Assign(F, Replace(ccCodeFName, '?', ''));
       Rewrite(F);

       if IOResult = 0 then
        begin
         WriteLn(F, 'unit ', Replace(ccCodeUnitName, '?', ''), ';');
         WriteLn(F);
         WriteLn(F, 'interface');
         WriteLn(F, 'uses');

         for K:=1 to ccUnitSuffix - 1 do
          WriteLn(F, '     ', Replace(ccCodeUnitName, '?', ccUnitSuffixes[K]), ',');

         WriteLn(F);
         WriteLn(F, '     ccAction;');
         WriteLn(F);
         WriteLn(F, 'procedure AddJTAPIProtos(const Target: PActions);');
         WriteLn(F);
         WriteLn(F, 'implementation');
         WriteLn(F);
         WriteLn(F, 'procedure AddJTAPIProtos(const Target: PActions);');
         WriteLn(F, ' begin');

         for K:=1 to ccUnitSuffix - 1 do
          WriteLn(F, '  ', Replace(ccCodeUnitName, '?', ccUnitSuffixes[K]), '.AddJTAPIProtos(Target);');

         WriteLn(F, ' end;');
         WriteLn(F);
         WriteLn(F, 'end.');

         Close(F);

         Finished('written, total ' + Long2Str(ccTotalWrittenCounter) + ' object' + _s(ccTotalWrittenCounter));
        end
       else
        Error('failed to create ' + Replace(ccCodeFName, '?', ''));
      end
     else
      Error('failed to create ' + Plugins);
    end
   else
    Error('failed to create ' + PlugAPI);
  end
 else
  Error('unable to open ' + HostAPI);

 Dispose(jtMHLcmnRoot, Done);
 Dispose(PlugSideRoot, Done);
 Dispose(PlugUtilRoot, Done);
 Dispose(SupportRoot, Done);
 Dispose(WizardRoot, Done);
 Dispose(Root, Done);

 PrintStr('well done, master.'#13#10);

 LeakCount(Leak);

 if Leak <> 0 then
  PrintStr(#13#10'memory leak: ' + Long2Str(Leak) + #13#10);
end.