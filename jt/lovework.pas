library LoveWork;

{
  этот злостный ;) плагин посвящается
    Муниципальному учpеждению здpавоохpанения
    "Центpальная Гоpодская Больница"
    г. Великие Луки

  и лично
    Валентине Васильевне [старший статистик] и её дочке Юле :)
    Наташе [статистик + оператор]
    Ольге [статистик + оператор]
    Светлане [оператор]
}

uses
     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     mbAPI,

     Objects,

     Wizard,

     jtMHLcmn,

     LoveCmn;

const
 LoveWorkPlugin                 : Pointer       = nil;
 LoveWorkPerform                                = $1000;

 fmtFormatName: String[3] = 'LWS';

function PostprocessBundle(const FName: String): Boolean; export; forward;
function PostprocessIsOur(const FName: String): Boolean; export; forward;

const
 Postprocessor: TFormatPostprocessor = (
  Name: @fmtFormatName;
  Plugin: nil;
  st: nil;

  Postprocess: PostprocessBundle;
  IsOur: PostprocessIsOur);

type
 PSynchronizeItems = ^TSynchronizeItems;
 TSynchronizeItems = object(TSortedCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
  function Compare(Key1, Key2: Pointer): xInteger; virtual;
 end;

procedure TSynchronizeItems.FreeItem(Item: Pointer);
 begin
  Dispose(PSynchronizeItem(Item));
 end;

function TSynchronizeItems.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=Pointer(PSynchronizeItem(Item)^.UDT);
 end;

function TSynchronizeItems.Compare(Key1, Key2: Pointer): xInteger;
 begin
  if Longint(Key1) < Longint(Key2) then Compare:=-1 else
  if Longint(Key2) > Longint(Key2) then Compare:=1 else
   Compare:=0;
 end;

{ ApplyArea }

procedure ApplyArea(const Area: Pointer; const Items: PSynchronizeItems);
 var
  WrittenUDT, Flags, No, K, CRC32, Attributes, CountMadeRead: Longint;
  FullAtOnce, NeedStore, LastreadUpdated: Boolean;
  mb, msg: Pointer;
  Index: xInteger;
  Item: PSynchronizeItem;
  rc: String;
  DT: TDateTime;
 begin
  jt.SetTitle('LoveWork applying ' + jt.area.GetName(Area)^);
  jt.SetStatus('LoveWork applying ' + jt.area.GetName(Area)^);

  if not jt.area.Lock(Area, mb, rc) then
   begin
    jt.LogWrite('?', 'Unable to open ' + jt.area.GetName(Area)^ + ': ' + rc + ', LoveWork apply data lost');

    Exit;
   end;

  CountMadeRead:=0;
  LastreadUpdated:=False;

  FullAtOnce:=Items^.Count >= (jt.mb.Count(mb) div 4 * 3);

  if FullAtOnce then
   Flags:=mfNone
  else
   Flags:=mfNoText;

  for No:=0 to jt.mb.Count(mb) - 1 do
   if jt.mb.Load(mb, No, msg, rc, Flags) then
    begin
     jt.msg.GetWritten(msg, DT);

     DateTimeToUnixDateTime(DT, WrittenUDT);

     if not Items^.Search(Pointer(WrittenUDT), Index) then
      begin
       jt.msg.Destroy(msg);

       Continue;
      end;

     if not FullAtOnce then
      begin
       jt.msg.Destroy(msg);

       if not jt.mb.Load(mb, No, msg, rc, mfNone) then
        begin
         jt.LogWrite('?', 'Failed to load msg ' + Long2Str(No) + ' of ' + jt.area.GetName(Area)^ + ': ' + rc);

         Continue;
        end;
      end;

     jt.msg.ti.PickupTechInfo(msg);

     CRC32:=BodyCRC32(msg);

     Item:=Items^.At(Index);

     if Item^.BodyCRC32 <> CRC32 then
      begin
       Item:=nil;

       for K:=Index - 1 downto 0 do
        with PSynchronizeItem(Items^.At(K))^ do
         if WrittenUDT <> UDT then
          Break
         else
          if BodyCRC32 = CRC32 then
           begin
            Item:=Items^.At(K);

            Break;
           end;

       if Item <> nil then
        for K:=Index + 1 to Items^.Count - 1 do
         with PSynchronizeItem(Items^.At(K))^ do
          if WrittenUDT <> UDT then
           Break
          else
           if BodyCRC32 = CRC32 then
            begin
             Item:=Items^.At(K);

             Break;
            end;
      end;

     if Item <> nil then
      begin
       NeedStore:=False;

       if Item^.Flags and SynchronizeMessageRead <> 0 then
        begin
         Attributes:=jt.msg.GetAttributes(msg);

         if Attributes and maRead = 0 then
          begin
           jt.msg.SetAttributes(msg, Attributes or maRead);

           Inc(CountMadeRead);

           NeedStore:=True;
          end;
        end;

       if Item^.Flags and SynchronizeMessageLastread <> 0 then
        begin
         K:=jt.msg.GetGlobal(msg);

         jt.mb.ExtendedOpened(mb, eooSetLastread, K);

         LastreadUpdated:=True;
        end;

       if NeedStore then
        if not jt.mb.Store(mb, No, msg, rc, mfNone) then
         jt.LogWrite('?', 'Failed to write msg ' + Long2Str(No) + ' to ' + jt.area.GetName(Area)^ + ': ' + rc);
      end;

     jt.msg.Destroy(msg);
    end
   else
    jt.LogWrite('?', 'Failed to load msg ' + Long2Str(No) + ' of ' + jt.area.GetName(Area)^ + ': ' + rc);

  jt.area.Unlock(Area, mb);

  if (CountMadeRead > 0) or LastreadUpdated then
   begin
    if CountMadeRead > 0 then
     rc:=Long2Str(CountMadeRead) + ' msg' + _s(CountMadeRead) + ' made read'
    else
     rc:='';

    if LastreadUpdated then
     begin
      if rc <> '' then
       rc:=rc + ', ';

      rc:=rc + 'lastread updated';
     end;

    jt.LogWrite('L', 'LoveWork: ' + jt.area.GetName(Area)^ + ': ' + rc);
   end;
 end;

{ PostprocessBundle }

function PostprocessBundle(const FName: String): Boolean;
 var
  Stream: PStream;
  Header: TSynchronizeHeader;
  Block: TSynchronizeBlock;
  Items: PSynchronizeItems;
  Item: PSynchronizeItem;
  Link: Pointer;
  Area: Pointer;
  Ok: Boolean;
  S: String;
 begin
  PostprocessBundle:=False;
  Ok:=False;

  jt.PushTitle;

  Stream:=New(PDosStream, Init(FName, stOpen));

  if (Stream <> nil) and (Stream^.Status = stOk) then
   begin
    Stream^.Read(Header, SizeOf(Header));

    jt.LogWrite('<', JustFileName(FName) + ': ' + AddressToStrEx(Header.Source) + '  loves work, ' +
                                                               Size2KB(Stream^.GetSize));

    if Stream^.Status = stOk then
     if Header.Version <> SynchronizeHeaderVersion then
      jt.LogWrite('?', 'Ivalid version of ' + FName)
     else
      begin
       Link:=jt.link.Seek(Header.Source);

       if Link = nil then
        jt.LogWrite('?', 'Unknown link ' + AddressToStr(Header.Source) + ' of ' + FName)
       else
        begin
         jt.link.GetInPassword(Link, S);

         if not jt.ComparePasswords(S, Header.Password, Link) then
          jt.LogWrite('?', 'Invalid password from ' + AddressToStr(Header.Source) + ' of ' + FName)
         else
          begin
           PostprocessBundle:=True;
           Ok:=True;

           while Header.Blocks > 0 do
            begin
             Stream^.Read(Block, SizeOf(Block));

             Area:=jt.area.Seek(Block.Area);

             Items:=New(PSynchronizeItems, Init(Block.Items, $10));

             Items^.Duplicates:=True;

             while Block.Items > 0 do
              begin
               New(Item);

               Stream^.Read(Item^, SizeOf(Item^));

               Items^.Insert(Item);

               Dec(Block.Items);
              end;

             if (Area <> nil) and (Items^.Count > 0) and not jt.area.Passthrough(Area) then
              ApplyArea(Area, Items);

             Dispose(Items, Done);

             Dec(Header.Blocks);
            end;
           end;
        end;
      end;

    if Stream^.Status <> stOk then
     jt.LogWrite('?', 'Unable to read ' + FName + ', rc=' + Long2Str(Stream^.Status));
   end
  else
   jt.LogWrite('?', 'Unable to open ' + FName + ', rc=' + Long2Str(Stream^.Status));

  if Stream <> nil then
   begin
    Dispose(Stream, Done);

    if Ok then
     if not EraseFile(FName) then
      begin
       jt.Report('Unable to erase ' + FName, True);

       PostprocessBundle:=False;
      end;
   end;

  jt.PopTitle;
 end;

{ PostprocessIsOur }

function PostprocessIsOur(const FName: String): Boolean;
 begin
  PostprocessIsOur:=StUpcase(JustExtension(FName)) = 'LWS';
 end;

{ SendSynchronizeData }

procedure SendSynchronizeData(const Link: Pointer);
 var
  LinkArea, Area, mb, msg, msgp: Pointer;
  FromAddress, ToAddress: TAddress;
  Stream: PDosStream;
  FName, rc: String;
  Header: TSynchronizeHeader;
  Block: TSynchronizeBlock;
  Item: TSynchronizeItem;
  K, No, BlockPos, Lastread, Size: Longint;
 procedure OpenBlock;
  begin
   BlockPos:=Stream^.GetPos;

   FillChar(Block, SizeOf(Block), 0);

   Block.Area:=jt.area.GetName(Area)^;

   Stream^.Write(Block, SizeOf(Block));

   Inc(Header.Blocks);
  end;
 procedure CloseBlock;
  begin
   Stream^.Seek(BlockPos);

   Stream^.Write(Block, SizeOf(Block));

   Stream^.Seek(Stream^.GetSize);
  end;
 begin
  if jt.Cancelled then
   Exit;

  repeat
   FName:=jt.core.GetTempAttaches + GenerateMSGID + '.lws';
  until not ExistFile(FName);

  Stream:=New(PBufStream, Init(FName, stCreate, 16384));

  if Stream^.Status <> stOk then
   begin
    jt.Report('Failed to create ' + FName + ', rc=' + Long2Str(Stream^.Status), True);

    Dispose(Stream, Done);

    Exit;
   end;

  FillChar(Header, SizeOf(Header), 0);

  Header.Version:=SynchronizeHeaderVersion;

  jt.link.GetAka(Link, Header.Source);
  jt.link.GetOutPassword(Link, Header.Password);

  Stream^.Write(Header, SizeOf(Header));

  for K:=0 to jt.link.area.Count(Link) - 1 do
   begin
    LinkArea:=jt.link.area.At(Link, K);

    if jt.link.area.IsSubscribed(LinkArea) and not jt.link.area.IsPassive(LinkArea) then
     begin
      Area:=jt.link.area.GetArea(LinkArea);

      if not jt.area.Passthrough(Area) then
       begin
        jt.SetStatus('LoveWork: ' + AddressOfLink(Link) + ' opening ' + jt.area.GetName(Area)^);

        if jt.area.Lock(Area, mb, rc) then
         begin
          jt.SetStatus('LoveWork: ' + AddressOfLink(Link) + ' scanning ' + jt.area.GetName(Area)^);

          OpenBlock;

          if not jt.mb.ExtendedOpened(mb, eooGetLastread, Lastread) then
           LastRead:=-1;

          for No:=0 to jt.mb.Count(mb) - 1 do
           if jt.mb.Load(mb, No, msg, rc, mfNone) then
            begin
             jt.msg.ti.PickupTechInfo(msg);

             MakeRecord(msg, Item);

             if (LastRead <> -1) and (jt.msg.GetGlobal(msg) = Lastread) then
              Item.Flags:=Item.Flags or SynchronizeMessageLastread;

             if Item.Flags and SynchronizeMessageUseful <> 0 then
              begin
               Inc(Block.Items);

               Stream^.Write(Item, SizeOf(Item));
              end;

             jt.msg.Destroy(msg);
            end;

          CloseBlock;

          jt.SetStatus('LoveWork: ' + AddressOfLink(Link) + ' closing ' + jt.area.GetName(Area)^);

          jt.area.Unlock(Area, mb);
         end
        else
         jt.LogWrite('?', 'Failed to lock area ' + jt.area.GetName(Area)^ + ' while making synchronize: ' + rc);
       end;
     end;
   end;

  Stream^.Seek(0);

  Stream^.Write(Header, SizeOf(Header));

  if Header.Blocks > 0 then
   begin
    Size:=Stream^.GetSize;

    Dispose(Stream, Done);

    jt.SetStatus('LoveWork: ' + AddressOfLink(Link) + ' attaching');

    msg:=jt.msg.Create;

    jt.msg.SetArea(msg, jt.area.GetName(jt.area.SeekNetmail)^);

    jt.msg.SetFromName(msg, 'LoveWork');
    jt.msg.SetToName(msg, 'Sysop');

    jt.msg.SetSubject(msg, FName);

    jt.msg.SetAttributes(msg, maLocal or maPrivate or maKill or maAttach);

    msgp:=jt.msg.CreateParser(msg, True);

    jt.link.GetAddress(Link, ToAddress);

    jt.link.GetAka(Link, FromAddress);

    jt.msg.p.SetFromAndToAddress(msgp, FromAddress, ToAddress, True);

    jt.msg.p.AddKludge(msgp, #1'FLAGS KFS');

    jt.msg.DestroyParser(msgp);

    jt.st.Add(jt.msg.st(msg), 'Source', Pointer(tsLocalInbound), nil);

    jt.tossscan.TossMessage(msg);

    jt.LogWrite('W', 'Synchronize data for ' + AddressOfLink(Link) + ' attached, ' + FName + ', ' + Size2KB(Size));
   end
  else
   begin
    jt.LogWrite('?', 'No synchronize data to send for ' + AddressOfLink(Link));

    Dispose(Stream, Done);

    if not EraseFile(FName) then
     jt.Report('Unable to erase ' + FName, True);
   end;
 end;

{ PluginSetup }

function PluginSetup(const JTAPI: Pointer; const PlugInfo: PPluginInformation; const Plugin: Pointer): Boolean; export;
 begin
  SetupAPI(JTAPI);

  SetupPlugInfo(PlugInfo, 'LoveWork', 1);

  LoveWorkPlugin:=Plugin;

  PluginSetup:=True;

  jt.fmt.pp.RegisterPost(@Postprocessor);
 end;

{ PluginStartup }

procedure PluginStartup; export;
 begin
 end;

{ PluginShutdown }

procedure PluginShutdown; export;
 begin
 end;

{ PluginHandleCommand }

procedure PluginHandleCommand(const Command, Param: Longint); export;
 var
  Address: TAddress;
  Link: Pointer;
  Did: Boolean;
  re: Pointer absolute Param;
  K: Longint;
 begin
  if Command = LoveWorkPerform then
   begin
    jt.PushTitle;

    jt.SetTitle('LoveWork');

    Did:=False;

    for K:=0 to jt.link.Count - 1 do
     begin
      Link:=jt.link.At(K);

      if LongBool(jt.st.Get(jt.link.st(Link), 'LoveWorkSynchronize')) then
       begin
        jt.link.GetAddress(Link, Address);

        jt.SetTitle('LoveWork: ' + AddressToStrEx(Address));

        if jt.AddressMatchRegExp(re, @Address) then
         begin
          SendSynchronizeData(Link);

          Did:=True;
         end;
       end;
     end;

    jt.ClearStatus;

    if not Did then
     jt.LogWrite('W', 'LoveWork: nothing to do');

    jt.DestroyRegExp(re);

    jt.PopTitle;
   end;
 end;

{ PluginHandleLinkSwitch }

function PluginHandleLinkSwitch(const Link: Pointer; const Keyword: String; Value: String; const Linker: Pointer): Boolean;
 export;
 begin
  PluginHandleLinkSwitch:=True;

  if Keyword = 'LOVEWORKSYNCHRONIZE' then
   begin
    if jt.linker.ParseBoolean(Linker, Value) then
     jt.st.Add(jt.link.st(Link), 'LoveWorkSynchronize', Pointer(1), nil);

    PluginHandleLinkSwitch:=True;
   end
  else
   PluginHandleLinkSwitch:=False;
 end;

{ PluginExportLinkSwitches }

procedure PluginExportLinkSwitches(const Link, Linker: Pointer); export;
 var
  st: Pointer;
 begin
  st:=jt.link.st(Link);

  if LongBool(jt.st.Get(st, 'LoveWorkSynchronize')) then
   jt.linker.ExportLine(Linker, ' LoveWorkSynchronize ' + jt.linker.UnparseBoolean(Linker, True));
 end;

{ PluginHandleCmdlineSwitch }

function PluginHandleCmdlineSwitch(Switch: String): Boolean; export;
 var
  re: Pointer;
 begin
  StUpcaseEx(Switch);

  PluginHandleCmdlineSwitch:=True;

  if Copy(Switch, 1, 9) = 'LOVEWORK:' then
   begin
    Delete(Switch, 1, 9);

    jt.CompileRegExp(Switch, re, jt.linker.Stub, False);

    jt.EnqueueCommand(LoveWorkPlugin, LoveWorkPerform, Longint(re), cwLatest);
   end
  else
   PluginHandleCmdlineSwitch:=False;
 end;

{ PluginExportLinksHeader }

procedure PluginExportLinksHeader(const Linker: Pointer); export;
 begin
  jt.linker.ExportLine(Linker, '; LoveWork switch:');
  jt.linker.ExportLine(Linker, ';  LoveWorkSynchronize Yes|No');
  jt.linker.ExportLine(Linker, ';');
 end;

{ PluginShowHelp }

procedure PluginShowHelp; export;
 begin
  jt.PrintStr(' LOVEWORK:regexp  send LoveWork synchronize data to regexped links'#13#10);
 end;

exports
 PluginSetup,
 PluginStartup,
 PluginShutdown,
 PluginHandleCommand,
 PluginHandleLinkSwitch,
 PluginExportLinkSwitches,
 PluginHandleCmdlineSwitch,
 PluginExportLinksHeader,
 PluginShowHelp;

begin
end.
