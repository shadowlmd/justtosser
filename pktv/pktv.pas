uses
     Drivers,
     Objects,

     Dos,

     {$IFDEF VIRTUALPASCAL}
     vpUtils,
     {$ENDIF}

     App,
     Views,
     Menus,
     Dialogs,
     Memory,

     StdDlg,
     MsgBox,
     ColorSel,

     ScrState,
     Leaker,

     PKTVcore,
     PKTVterm,
     PKTView,
     PKTVutil,
     PKTVhelp,

     TheClip,
     TheHelp,

     Wizard;

type
 PStrings = ^TStrings;
 TStrings = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 end;

const
 sfNone         = $0000;
 sfQuiet        = $0001;
 sfHelp         = $0002;
 sfDiggest      = $0004;

 CPKTVApplication: String = CAppColor +

 #$31#$3F#$3A#$13#$13#$31#$2F#$3E#$00#$00#$00#$00#$00#$00#$00#$00 + { term }
 #$17#$1F#$1A#$31#$31#$1E#$71#$1F#$17#$1E#$17#$2F#$1E#$17#$13#$1E + { view }
 #$1F#$17#$70#$1F#$1F#$2F#$1A#$30#$3E#$3E#$3E#$38#$00#$00#$00#$00 + { view }
 #$70#$7F#$7A#$70#$70#$74#$00#$00#$00#$00#$00#$00#$00#$00#$00#$00 + { chart }
 #$70#$7F#$7A#$13#$13#$70#$2F#$2F#$2F#$0F#$00#$00#$00#$00#$00#$00 + { pkth }
 #$70#$7F#$7A#$13#$13#$70#$2F#$00#$00#$00#$00#$00#$00#$00#$00#$00 + { bwch }
 #$37#$3F#$3A#$13#$13#$30#$3E#$1E#$3F#$2F#$4E#$00#$00#$00#$00#$00 + { help }
 '';

 CPKTVHelp = #$E0#$E1#$E2#$E3#$E4#$E5#$E6#$E7#$E8#$E9#$EA;

 StartupFlags: Longint = sfNone;

 NiceStuff: PStrings = nil;

type
 PMemoryFree = ^TMemoryFree;
 TMemoryFree = object(TView)
  Timer: Longint;
  Prefix: PString;

  procedure HandleEvent(var Event: TEvent); virtual;
  procedure Draw; virtual;
  procedure Update;
  destructor Done; virtual;
 end;

 PPKTVApplication = ^TPKTVApplication;
 TPKTVApplication = object(TApplication)
  constructor Init;
  procedure InitMenuBar; virtual;
  procedure InitStatusLine; virtual;
  function GetPalette: PPalette; virtual;
  procedure Idle; virtual;
  procedure GetEvent(var Event: TEvent); virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  procedure Run; virtual;
  destructor Done; virtual;
 private
  MemoryFree: PMemoryFree;

  procedure OpenBundle;
  procedure CreateBundle;
  procedure OpenBundleDirectly(const FName: String; const Create: Boolean);
  procedure Help(Context: Word);
  procedure SetOptions;
  procedure LoadOptions;
  procedure StoreOptions;
  procedure CheckSingleMode;
  procedure Colors;
  procedure ApplyOptions;
  procedure CascadeEx;
  procedure WindowList;
  procedure UserScreen;
 end;

var
 ScreenState: PScreenState;

{ TStrings }

procedure TStrings.FreeItem(Item: Pointer);
 begin
  DisposeStr(Item);
 end;

{ TMemoryFree }

procedure TMemoryFree.HandleEvent(var Event: TEvent);
 begin
  if (Event.What = evMouseDown) and Event.Double then
   begin
    Event.What:=evCommand;
    Event.Command:=cmHelpAbout;

    PutEvent(Event);

    ClearEvent(Event);
   end;

  inherited HandleEvent(Event);
 end;

procedure TMemoryFree.Draw;
 var
  B: TDrawBuffer;
  S: String;
  Year, Month, Day,
  Hour, Min, Sec, Junk: xWord;
 begin
  GetTime(Hour, Min, Sec, Junk);
  GetDate(Year, Month, Day, Junk);

  if (Day = 13) and (Month = 10) then S:='happy birthday, sp0raw! ~' else
  if (Day = 28) and (Month = 8) then S:='happy birthday, sk! ~' else
  if (Day = 1) and (Month = 4) then S:='happy birthday, tm! ~' else
  if Sec mod 10 = 0 then
   begin
    S:=PString(NiceStuff^.At(Random(NiceStuff^.Count)))^ + ' ~';

    Timer:=Clock + 1000;
   end
  else
   if Prefix = nil then
    S:='~'
   else
    S:=Prefix^ + ' ~';

  {$IFDEF VIRTUALPASCAL}
  S:=Concat(S, Long2StrFmt(MemUsed));
  {$ELSE}
  S:=Concat(S, Long2StrFmt(MemAvail));
  {$ENDIF}

  MoveCStr(B, LeftPad(Concat(S, '~ '), Size.X + 2), GetColor($0402));

  WriteLine(0, 0, Size.X, Size.Y, B);
 end;

procedure TMemoryFree.Update;
 begin
  if Clock - Timer > 50 then
   begin
    Timer:=Clock;

    DrawView;
   end;
 end;

destructor TMemoryFree.Done;
 begin
  DisposeStr(Prefix);

  inherited Done;
 end;

{ TPKTVApplication }

constructor TPKTVApplication.Init;
 var
  Bounds: TRect;
 begin
  SaveScreenState(ScreenState);

  inherited Init;

  RegisterObjects;

  RegisterType(RHelpTopic);
  RegisterType(RHelpIndex);

  InitClipboard(tcNormal);

  DisableCommands([cmDisabled]);

  Desktop^.HelpCtx:=hcInvalidTopic;

  Bounds.Assign(17, 0, Size.X, 1);

  MemoryFree:=New(PMemoryFree, Init(Bounds));

  Insert(MemoryFree);

  InsertWindow(New(PMessagesWindow, Init));

  CHelp:=CPKTVHelp;

  LoadOptions;
 end;

procedure TPKTVApplication.InitMenuBar;
 var
  R: TRect;
 begin
  GetExtent(R);

  R.B.Y:=R.A.Y + 1;

  MenuBar:=New(PMenuBar, Init(R, NewMenu(
   NewSubMenu('~F~ile', hcMenu, NewMenu(
    NewItem('~N~ew', '', kbNoKey, cmNew, hcMenu,
    NewItem('~O~pen..', 'F3', kbF3, cmOpen, hcMenu,
    NewLine(
    NewItem('O~p~tions..', '', kbNoKey, cmOptions, hcMenu,
    NewItem('~C~olors..', '', kbNoKey, cmColors, hcMenu,
    NewLine(
     NewSubMenu('~W~indow', hcMenu, NewMenu(
      NewItem('~T~ile', '', kbNoKey, cmTile, hcMenu,
      NewItem('C~a~scade', '', kbNoKey, cmCascade, hcMenu,
      NewLine(
      NewItem('~S~ize/Move','Ctrl+F5', kbCtrlF5, cmResize, hcMenu,
      NewItem('~Z~oom', 'F5', kbF5, cmZoom, hcMenu,
      NewItem('~N~ext', 'F6', kbF6, cmNext, hcMenu,
      NewItem('~P~revious', 'Shift+F6', kbShiftF6, cmPrev, hcMenu,
      NewLine(
      NewItem('~C~lose', 'Alt+F3', kbAltF3, cmClose, hcMenu,
      NewLine(
      NewItem('~L~ist..', 'Alt-0', kbAlt0, cmWindowList, hcMenu,
      nil)))))))))))),
     NewSubMenu('~H~elp', hcMenu, NewMenu(
      NewItem('~H~elp', 'F1', kbF1, cmHelp, hcMenu,
      NewItem('~C~ontents', 'Ctrl-F1', kbCtrlF1, cmHelpContents, hcMenu,
      NewItem('~I~ndex', 'Shift-F1', kbShiftF1, cmHelpIndex, hcMenu,
      NewItem('~P~revious', 'Alt-F1', kbAltF1, cmHelpPrevious, hcMenu,
      NewLine(
      NewItem('PKTV Hi~s~tory', '', kbNoKey, cmHelpPKTVHistory, hcMenu,
      NewLine(
      NewItem('~A~bout', '', kbNoKey, cmHelpAbout, hcMenu,
      nil))))))))),
    NewLine(
    NewItem('E~x~it', 'Alt-X', kbAltX, cmQuit, hcMenu,
    nil))))))))))),
   NewItem('M~e~ssages', '', kbAltE, cmToggleMessages, hcMenu,
   nil)))));
 end;

procedure TPKTVApplication.InitStatusLine;
 var
  R: TRect;
 function StdStatusKeys(Next: PStatusItem): PStatusItem;
  begin
   StdStatusKeys:=
    NewStatusKey('', kbF1, cmHelp,
    NewStatusKey('', kbCtrlF1, cmHelpContents,
    NewStatusKey('', kbShiftF1, cmHelpIndex,
    NewStatusKey('', kbAltF1, cmHelpPrevious,
    NewStatusKey('', kbAltF2, cmHelpHistory,
    App.StdStatusKeys(Next))))));
  end;
 begin
  GetExtent(R);

  R.A.Y:=R.B.Y - 1;

  StatusLine:=New(PStatusLine, Init(R,
   NewStatusDef(hcInvalidTopic, hcInvalidTopic,
    StdStatusKeys(
    nil),
   NewStatusDef(hcMenu, hcMenu,
    StdStatusKeys(
    NewStatusKey('press Esc to close menu', kbNoKey, cmDisabled,
    nil)),
   NewStatusDef(hcMessages, hcMessages,
    StdStatusKeys(
    NewStatusKey('~F5~ zoom', kbF5, cmZoom,
    NewStatusKey('~Ctrl-F5~ resize/move', kbCtrlF5, cmResize,
    NewStatusKey('~F6~ next', kbF6, cmNext,
    NewStatusKey('~Shift-F6~ previous', kbShiftF6, cmPrev,
    nil))))),
   NewStatusDef(hcResize, hcResize,
    StdStatusKeys(
    NewStatusKey('just Arrows - move, Shift-Arrows - resize, Enter - done, Esc - cancel', kbNoKey, cmDisabled,
    nil)),
   NewStatusDef(hcViewerList, hcViewerList,
    StdStatusKeys(
    NewStatusKey('~Esc~', kbEsc, cmCloseSingle,
    NewStatusKey('~Enter~ view', kbEnter, cmSwitchViewer,
    NewStatusKey('~F2~ apply', kbF2, cmSaveBundle,
    NewStatusKey('~F4~ pkt header', kbF4, cmPacketHeaderEditor,
    NewStatusKey('', $3920, cmToggleMessage,
    NewStatusKey('~Del~ kill', kbDel, cmKillMessages,
    NewStatusKey('~Ins~ new', kbIns, cmCreateMessage,
    NewStatusKey('~Alt-C~ copy', kbAltC, cmCopyMessages,
    NewStatusKey('~Alt-M~ move', kbAltM, cmMoveMessages,
    nil)))))))))),
   NewStatusDef(hcViewer, hcViewer,
    StdStatusKeys(
    NewStatusKey('~Esc~', kbEsc, cmSwitchList,
    NewStatusKey('~Enter~ text', kbEnter, cmSwitchEditor,
    NewStatusKey('~K~ kludges', $254B, cmToggleKludges,
    NewStatusKey('', $256B, cmToggleKludges,
    NewStatusKey('', kbAltK, cmToggleKludges,
    NewStatusKey('~F2~ apply', kbF2, cmSaveBundle,
    NewStatusKey('~F4~ msg header', kbF4, cmEditMessageHeader,
    NewStatusKey('~Ctrl-Ins~ copy to clipboard', kbCtrlIns, cmCopy,
    nil))))))))),
   NewStatusDef(hcEditor, hcEditor,
    StdStatusKeys(
    NewStatusKey('~Esc~ return', kbEsc, cmExitEditor,
    NewStatusKey('~F2~ save & return', kbF2, cmExitEditorAndSave,
    NewStatusKey('', kbCtrlP, cmASCIIChart,
    nil)))),
   NewStatusDef(hcMessageHeaderEditor, hcMessageHeaderEditor,
    StdStatusKeys(
    NewStatusKey('~Esc~ return', kbEsc, cmExitMessageHeaderEditor,
    NewStatusKey('~F2~ save & return', kbF2, cmExitMessageHeaderEditorAndSave,
    nil))),
   NewStatusDef(hcASCIIChart, hcASCIIChart,
    StdStatusKeys(
    NewStatusKey('~Esc~ reject', kbEsc, cmCancel,
    NewStatusKey('~Enter~ accept', kbEnter, cmOk,
    nil))),
   NewStatusDef(hcPacketHeaderEditor, hcPacketHeaderEditor,
    StdStatusKeys(
    NewStatusKey('~Esc~ return', kbEsc, cmCancel,
    NewStatusKey('~F2~ save & return', kbF2, cmOk,
    NewStatusKey('~Enter~ edit', kbEnter, cmPacketHeaderEditItem,
    nil)))),
   NewStatusDef(hcPacketHeaderEditItem, hcPacketHeaderEditItem,
    StdStatusKeys(
    NewStatusKey('~Esc~ return', kbEsc, cmCancel,
    NewStatusKey('~Enter~ save & return', kbEnter, cmOk,
    nil))),
   NewStatusDef(hcChooseBundleWindow, hcChooseBundleWindow,
    StdStatusKeys(
    NewStatusKey('~Esc~ reject', kbEsc, cmCancel,
    NewStatusKey('~Enter~ accept', kbEnter, cmOk,
    nil))),
   NewStatusDef(hcHelpSystem, hcHelpSystem,
    StdStatusKeys(
    NewStatusKey('~Ctrl-F1~ contents', kbCtrlF1, cmHelpContents,
    NewStatusKey('~Shift-F1~ index', kbShiftF1, cmHelpIndex,
    NewStatusKey('~Alt-F1~ previous', kbAltF1, cmHelpPrevious,
    NewStatusKey('~Alt-F2~ history', kbAltF2, cmHelpHistory,
    NewStatusKey('', kbCtrlIns, cmCopy,
    nil)))))),
   NewStatusDef(hcOptions, hcOptions,
    StdStatusKeys(
    NewStatusKey('~Esc~ reject', kbEsc, cmCancel,
    NewStatusKey('~F2~ accept', kbF2, cmOk,
    NewStatusKey('', kbEnter, cmOk,
    nil)))),
   NewStatusDef(hcWindowList, hcWindowList,
    StdStatusKeys(
    NewStatusKey('~Esc~ cancel', kbEsc, cmCancel,
    NewStatusKey('~Enter~ select', kbEnter, cmOk,
    nil))),
   NewStatusDef($0000, $FFFF,
    StdStatusKeys(
    nil),
   nil))))))))))))))))));
 end;

function TPKTVApplication.GetPalette: PPalette;
 begin
  GetPalette:=@CPKTVApplication;
 end;

procedure TPKTVApplication.Idle;
 var
  AOutOfMemory: Boolean;
 begin
  inherited Idle;

  if MemoryFree <> nil then
   MemoryFree^.Update;

  AOutOfMemory:=MemAvail < 128 * 1024;

  if AOutOfMemory <> PKTVCore.OutOfMemory then
   begin
    PKTVCore.OutOfMemory:=AOutOfMemory;

    Message(Application, evBroadcast, cmOutOfMemoryStateChanged, nil);
   end;
 end;

procedure TPKTVApplication.GetEvent(var Event: TEvent);
 begin
  inherited GetEvent(Event);

  if (Event.What = evKeyDown) and (Event.KeyCode = kbAltF5) then
   begin
    UserScreen;

    ClearEvent(Event);
   end;

  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmHelp: Help(GetHelpCtx);
     cmHelpPrevious: Help(hcPrevious);
     cmHelpIndex: Help(hcIndex);
     cmHelpContents: Help(hcContents);
     cmHelpHistory: Help(hcHistory);
    else
     Break;
    end;

    ClearEvent(Event);
   until True;
 end;

procedure TPKTVApplication.HandleEvent(var Event: TEvent);
 var
  K: Integer;
  R: ^TRect;
  R1: TRect;
 begin
  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmNew: CreateBundle;
     cmOpen: OpenBundle;
     cmQueryNumber:
      begin
       K:=0;

       repeat
        Inc(K);

        if Message(Application, evBroadcast, cmCheckWindowNum, Pointer(K)) = nil then
         begin
          ClearEvent(Event);

          Event.InfoPtr:=Pointer(K);

          Exit;
         end;
       until False;
      end;
     cmQueryRect:
      begin
       R:=Event.InfoPtr;

       Desktop^.GetExtent(R^);

       MessagesWindow^.GetBounds(R1);

       if (R^.B.X = R1.B.X) and (R^.B.Y = R1.B.Y) and (R^.A.X = R1.A.X) and not Settings.AutoZoom and Settings.Messages then
        R^.B.Y:=R1.A.Y;

       ClearEvent(Event);
      end;
     cmQueryOptionsFName: PString(Event.InfoPtr)^:=AddBackSlash(JustPathName(ParamStr(0))) + 'pktv.cfg';
     cmOptions: SetOptions;
     cmStoreOptions: StoreOptions;
     cmHelpAbout: Help(hcAbout);
     cmCheckSingleMode: CheckSingleMode;
     cmColors: Colors;
     cmApplyOptions: ApplyOptions;
     cmTile: Tile;
     cmCascade: CascadeEx;
     cmToggleMessages:
      if Settings.Messages and MessagesWindow^.GetState(sfActive) then
       begin
        Settings.Messages:=not Settings.Messages;

        ApplyOptions;
       end
      else
       begin
        Settings.Messages:=True;

        ApplyOptions;

        MessagesWindow^.Select;
       end;
     cmWindowList: WindowList;
     cmHelpPKTVHistory: Help(hcPKTVHistory);
     cmSetPrefix:
      begin
       DisposeStr(MemoryFree^.Prefix);

       MemoryFree^.Prefix:=Event.InfoPtr;

       MemoryFree^.Timer:=0;
      end;
    else
     Break;
    end;

    ClearEvent(Event);
   until True;

  inherited HandleEvent(Event);
 end;

procedure TPKTVApplication.Run;
 var
  Ch: Char;
  K: Integer;
  S: String;
 begin
  for K:=1 to ParamCount do
   begin
    S:=ParamStr(K);

    if S[1] = '/' then
     Continue;

    OpenBundleDirectly(S, False);
   end;

  Desktop^.SelectNext(False);

  if (ParamCount = 0) and Settings.Brief then
   begin
    Messages^.Display('Hellcome to PKTV! ;-)');

    Help(hcPKTV);
   end;

  inherited Run;
 end;

destructor TPKTVApplication.Done;
 begin
  StoreOptions;

  DoneClipboard;

  inherited Done;

  LoadScreenState(ScreenState);
 end;

{ private methods }

procedure TPKTVApplication.OpenBundle;
 var
  FileDialog: PFileDialog;
  FName: String;
 begin
  FileDialog:=New(PFileDialog, Init('*.pkt', 'Open packet', 'Name', fdOpenButton or fdHelpButton, 100));

  FileDialog^.HelpCtx:=hcOpenBundle;

  if Desktop^.ExecView(FileDialog) = cmFileOpen then
   begin
    FileDialog^.GetFileName(FName);

    OpenBundleDirectly(FName, False);
   end;

  Dispose(FileDialog, Done);
 end;

procedure TPKTVApplication.CreateBundle;
 var
  FileDialog: PFileDialog;
  FName: String;
 begin
  FileDialog:=New(PFileDialog, Init('*.pkt', 'Create packet', 'Name', fdOkButton or fdHelpButton, 100));

  FileDialog^.HelpCtx:=hcCreateBundle;

  if Desktop^.ExecView(FileDialog) = cmFileOpen then
   begin
    FileDialog^.GetFileName(FName);

    OpenBundleDirectly(FName, True);
   end;

  Dispose(FileDialog, Done);
 end;

procedure TPKTVApplication.OpenBundleDirectly(const FName: String; const Create: Boolean);
 var
  Bundle: PBundle;
  Window: PWindow;
  AFName, S: String;
 begin
  AFName:=FExpand(FName);

  {$IFNDEF VIRTUALPASCAL}
  AFName:=AddBackSlash(JustPathName(AFName)) + StLocase(JustFileName(AFName));
  {$ENDIF}

  Window:=Message(Application, evBroadcast, cmQueryFName, @AFName);

  if Window <> nil then
   begin
    Window^.Select;

    S:='File ' + AFName + ' is already open';

    Message(MessagesWindow, evCommand, cmMessagesAdd, @S);
   end
  else
   begin
    if Create and ExistFile(AFName) and
       (MessageBox(^C + AFName + ' is already exists. Sure to re-create it?', nil,
        mfWarning or mfYesButton or mfNoButton) <> cmYes) then
         Exit;

    Bundle:=New(PBundle, Init(AFName, Messages, Create));

    if Bundle <> nil then
     begin
      if Bundle^.Partially then
       if MessageBox(^C'Bundle ' + JustFileName(AFName) + ' loaded partially. Sure to view it?', nil,
        mfYesButton or mfNoButton or mfConfirmation) <> cmYes then
         begin
          Dispose(Bundle, Done);

          Exit;
         end;

      InsertWindow(New(PBundleWindow, Init(Bundle)));
     end;
   end;
 end;

procedure TPKTVApplication.Help(Context: Word);
 var
  HelpWindow: PHelpWindow;
  HelpFile: PHelpFile;
  HelpStream: PStream;
  WindowNum: Longint;
  Target: PGroup;
  FName: String;
  Modal: Boolean;
  R: TRect;
 const
  Busy: Boolean = False;
 begin
  Modal:=((Application^.Current <> nil) and Application^.Current^.GetState(sfModal)) or
         ((Desktop^.Current <> nil) and Desktop^.Current^.GetState(sfModal));

  HelpWindow:=Message(Application, evBroadcast, cmHelpRespondMe, nil);

  if (HelpWindow <> nil) and (HelpWindow^.GetState(sfModal) = Modal) then
   begin
    Message(HelpWindow, evCommand, cmHelpSetTopic, Pointer(Context));

    Exit;
   end;

  if Busy then
   Exit;

  if Modal then
   Target:=Application
  else
   Target:=Desktop;

  {$IFDEF VIRTUALPASCAL}
  FName:=AddBackSlash(JustPathName(ParamStr(0))) + 'pktv32.hlp';
  {$ELSE}
  FName:=AddBackSlash(JustPathName(ParamStr(0))) + 'pktv.hlp';
  {$ENDIF}

  HelpStream:=New(PBufStream, Init(FName, stOpenRead, 2048));

  if (HelpStream = nil) or (HelpStream^.Status <> stOk) then
   begin
    Busy:=True;

    MessageBox(^C'Unable to open ' + FName + '.', nil, mfError or mfOkButton or mfInsertInApp);

    Busy:=False;

    Exit;
   end;

  HelpFile:=New(PHelpFile, Init(HelpStream));

  if (HelpFile = nil) or HelpFile^.Modified then
   begin
    Busy:=True;

    MessageBox(^C'Invalid format of ' + FName + '.', nil, mfError or mfOkButton or mfInsertInApp);

    Busy:=False;

    if HelpFile <> nil then
     begin
      HelpFile^.Modified:=False;

      Dispose(HelpFile, Done);
     end;

    Exit;
   end;

  if Modal then
   GetExtent(R)
  else
   Message(Application, evCommand, cmQueryRect, @R);

  if Modal then
   WindowNum:=0
  else
   WindowNum:=Longint(Views.Message(Application, evCommand, cmQueryNumber, nil));

  HelpWindow:=New(PHelpWindow, Init(R, HelpFile, Context, WindowNum));

  HelpWindow^.SetState(sfShadow, Modal);

  if Modal then
   begin
    Target^.ExecView(HelpWindow);

    Dispose(HelpWindow, Done);
   end
  else
   Target^.Insert(HelpWindow);
 end;

procedure TPKTVApplication.SetOptions;
 begin
  ExecuteDialog(New(POptionsDialog, Init), nil);
 end;

procedure TPKTVApplication.LoadOptions;
 var
  Stream: PStream;
  FName: String;
  ID: Longint;
 begin
  Message(@Self, evCommand, cmQueryOptionsFName, @FName);

  Stream:=New(PBufStream, Init(FName, stOpenRead, 2048));

  if Stream^.Status <> stOk then
   begin
    Dispose(Stream, Done);

    Message(@Self, evCommand, cmOptions, nil);
   end
  else
   begin
    Stream^.Read(ID, SizeOf(ID));

    if ID <> VersionID then
     begin
      MessageBox(^C + FName + ' is corrupted.', nil, mfError or mfOkButton);

      Dispose(Stream, Done);

      Message(@Self, evCommand, cmOptions, nil);
     end
    else
     begin
      Stream^.Read(Settings, SizeOf(Settings));

      Stream^.Read(CPKTVApplication, SizeOf(CPKTVApplication));

      Dispose(Stream, Done);
     end;
   end;

  Message(@Self, evCommand, cmApplyOptions, nil);
 end;

procedure TPKTVApplication.StoreOptions;
 var
  Stream: PStream;
  FName: String;
 begin
  Message(@Self, evCommand, cmQueryOptionsFName, @FName);

  Stream:=New(PBufStream, Init(FName, stCreate, 2048));

  if Stream^.Status <> stOk then
   MessageBox(^C + 'Unable to create ' + FName + ', rc=' + Long2Str(Stream^.Status) + '.', nil, mfError or mfOkButton)
  else
   begin
    Stream^.Write(VersionID, SizeOf(VersionID));
    Stream^.Write(Settings, SizeOf(Settings));

    Stream^.Write(CPKTVApplication, SizeOf(CPKTVApplication));
   end;

  Dispose(Stream, Done);
 end;

procedure TPKTVApplication.CheckSingleMode;
 begin
  SingleMode:=(OpenedBundles = 1) and Settings.UseSingle;
 end;

procedure TPKTVApplication.Colors;
 function MessagesItems: PColorItem;
  const
   Offset = $80;
  begin
   MessagesItems:=
    ColorItem('Inactive frame',    Offset + 0,
    ColorItem('Frame/background',  Offset + 1,
    ColorItem('Frame icons',       Offset + 2,
    ColorItem('Scroll bar page',   Offset + 3,
    ColorItem('Scroll bar icons',  Offset + 4,

    ColorItem('Normal message',    Offset + 5,
    ColorItem('Focused message',   Offset + 6,
    ColorItem('Selected message',  Offset + 7,
    nil))))))));
  end;
 function ViewerItems: PColorItem;
  const
   Offset = $90 - 1;
  begin
   ViewerItems:=
    ColorItem('Inactive frame',    Offset + 1,
    ColorItem('Frame/background',  Offset + 2,
    ColorItem('Frame icons',       Offset + 3,
    ColorItem('Scroll bar page',   Offset + 4,
    ColorItem('Scroll bar icons',  Offset + 5,

    ColorItem('Static text',       Offset + 6,
{   ColorItem('Editor text',       Offset + 7, }
{   ColorItem('Editor selected',   Offset + 8, }

    ColorItem('Header normal',     Offset + 9,
    ColorItem('Header hilight',    Offset + 10,

    ColorItem('Normal list item',   Offset + 11,
    ColorItem('Focused list item',  Offset + 12,
    ColorItem('Selected list item', Offset + 13,

    ColorItem('Message text',       Offset + 14,
    ColorItem('Message kludges',    Offset + 15,
    ColorItem('Message quote',      Offset + 16,
    ColorItem('Message tear/tag',   Offset + 17,

    ColorItem('Editor text',        Offset + 18,
    ColorItem('Editor selected',    Offset + 19,

    ColorItem('Inpline focused',    Offset + 20,
    ColorItem('Inpline inactive',   Offset + 21,
    ColorItem('Inpline selection',  Offset + 22,
    ColorItem('Inpline arrows',     Offset + 23,

    ColorItem('Attrs normal',       Offset + 24,
    ColorItem('Attrs selected',     Offset + 25,
    ColorItem('Attrs SC normal',    Offset + 26,
    ColorItem('Attrs SC selected',  Offset + 27,
    ColorItem('Attrs disabled',     Offset + 28,
    nil))))))))))))))))))))))))));
  end;
 function ChartItems: PColorItem;
  const
   Offset = $B0 - 1;
  begin
   ChartItems:=
    ColorItem('Inactive frame',    Offset + 1,
    ColorItem('Frame/background',  Offset + 2,
    ColorItem('Frame icons',       Offset + 3,

    ColorItem('Chart interior',    Offset + 4,
    ColorItem('Indicator normal',  Offset + 5,
    ColorItem('Indicator hilight', Offset + 6,
    nil))))));
  end;
 function HeaderItems: PColorItem;
  const
   Offset = $C0 - 1;
  begin
   HeaderItems:=
    ColorItem('Inactive frame',     Offset + 1,
    ColorItem('Frame/background',   Offset + 2,
    ColorItem('Frame icons',        Offset + 3,
    ColorItem('Scroll bar page',    Offset + 4,
    ColorItem('Scroll bar icons',   Offset + 5,

    ColorItem('Normal list item',   Offset + 6,
    ColorItem('Focused list item',  Offset + 7,
    ColorItem('Selected list item', Offset + 8,

    ColorItem('Inpline normal',     Offset + 9,
    ColorItem('Inpline selection',  Offset + 10,
    nil))))))))));
  end;
 function BundleWindowItems: PColorItem;
  const
   Offset = $D0 - 1;
  begin
   BundleWindowItems:=
    ColorItem('Inactive frame',     Offset + 1,
    ColorItem('Frame/background',   Offset + 2,
    ColorItem('Frame icons',        Offset + 3,
    ColorItem('Scroll bar page',    Offset + 4,
    ColorItem('Scroll bar icons',   Offset + 5,

    ColorItem('Normal list item',   Offset + 6,
    ColorItem('Focused list item',  Offset + 7,
    nil)))))));
  end;
 function HelpItems: PColorItem;
  const
   Offset = $E0 - 1;
  begin
   HelpItems:=
    ColorItem('Inactive frame',     Offset + 1,
    ColorItem('Frame/background',   Offset + 2,
    ColorItem('Frame icons',        Offset + 3,
    ColorItem('Scroll bar page',    Offset + 4,
    ColorItem('Scroll bar icons',   Offset + 5,

    ColorItem('Normal text',        Offset + 6,
    ColorItem('Keyword',            Offset + 7,
    ColorItem('Keyword selected',   Offset + 8,
    ColorItem('Hilight',            Offset + 9,
    ColorItem('Selection',          Offset + 10,
    ColorItem('Searchline',         Offset + 11,
    nil)))))))))));
  end;
 var
  D: PColorDialog;
 begin
  D:=New(PColorDialog, Init('',
   ColorGroup('Desktop',          DesktopColorItems(nil),
   ColorGroup('Menus',            MenuColorItems(nil),
   ColorGroup('Gray dialogs',     DialogColorItems(dpGrayDialog, nil),
   ColorGroup('Messages',         MessagesItems,
   ColorGroup('Viewer',           ViewerItems,
   ColorGroup('Chart',            ChartItems,
   ColorGroup('Packet header',    HeaderItems,
   ColorGroup('Bundle choose',    BundleWindowItems,
   ColorGroup('Help',             HelpItems,
    nil)))))))))));

  D^.HelpCtx:=hcColors;

  if ExecuteDialog(D, GetPalette) <> cmCancel then
   begin
    DoneMemory;

    Redraw;
   end;
 end;

procedure TPKTVApplication.ApplyOptions;
 var
  FocusMessages: Boolean;
 begin
  FocusMessages:=Settings.Messages and not MessagesWindow^.GetState(sfVisible);

  MessagesWindow^.SetState(sfVisible, Settings.Messages);
  MessagesWindow^.SetState(sfDisabled, not Settings.Messages);

  if FocusMessages then
   MessagesWindow^.Select
  else
   if Desktop^.Current = nil then
    Desktop^.SelectNext(True);
 end;

procedure TPKTVApplication.CascadeEx;
 function Tileable(P: PView): Boolean;
  begin
   Tileable:=(P^.Options and ofTileable <> 0) and (P^.State and sfVisible <> 0);
  end;
 var
  CascadeNum: Integer;
  LastView: PView;
  Min, Max: TPoint;
  R: TRect;
 procedure DoCount(P: PView); far;
  begin
   if Tileable(P) then
    begin
     Inc(CascadeNum);

     LastView:=P;
    end;
  end;
 procedure DoCascade(P: PView); far;
  var
   NR: TRect;
  begin
   if Tileable(P) and (CascadeNum >= 0) then
    begin
     NR.Copy(R);

     Inc(NR.A.Y, CascadeNum);

     P^.Locate(NR);

     Dec(CascadeNum);
    end;
  end;
 begin
  Message(@Self, evCommand, cmQueryRect, @R);

  CascadeNum:=0;

  Desktop^.ForEach(@DoCount);

  if CascadeNum > 0 then
   begin
    LastView^.SizeLimits(Min, Max);

    if (Min.Y > R.B.Y - R.A.Y - CascadeNum) then
     Desktop^.TileError
    else
     begin
      Dec(CascadeNum);

      Lock;

      Desktop^.ForEach(@DoCascade);

      Unlock;
     end;
   end;
 end;

procedure TPKTVApplication.WindowList;
 var
  D: PWindowList;
 begin
  D:=New(PWindowList, Init);

  Application^.ExecView(D);

  Dispose(D, Done);
 end;

procedure TPKTVApplication.UserScreen;
 var
  Event: TEvent;
 begin
  DoneVideo;

  HideMouse;

  LoadScreenState(ScreenState);

  ShowMouse;

  repeat
   GetKeyEvent(Event);

   if Event.What = evKeyDown then
    Break;

   GetMouseEvent(Event);

   if (Event.What = evMouseDown) or (Event.What = evMouseUp) then
    Break;
  until False;

  HideMouse;

  SaveScreenState(ScreenState);

  ShowMouse;

  InitVideo;

  Redraw;
 end;

{ DoThatYouWannaDo }

procedure DoThatYouWannaDo;
 procedure DoThat(const S: PString); far;
  begin
   PrintStr(S^ + #13#10);
  end;
 begin
  NiceStuff^.ForEach(@DoThat);
 end;

var
 PKTVApp: TPKTVApplication;
 Storage, K: Longint;
 S: String;
begin
 Randomize;

 StartupFlags:=sfNone;

 for K:=1 to ParamCount do
  begin
   S:=ParamStr(K);

   StUpcaseEx(S);

   if S[1] = '/' then
    if S = '/Q' then StartupFlags:=StartupFlags or sfQuiet else
    if S = '/?' then StartupFlags:=StartupFlags or sfHelp else
    if S = '/DIGGEST' then StartupFlags:=StartupFlags or sfDiggest or sfQuiet else
     begin
      PrintStr('invalid switch "' + ParamStr(K) + '"');

      Halt(255);
     end;
  end;

 if (StartupFlags and sfHelp <> 0) or (StartupFlags and sfQuiet = 0) then
  PrintStr('PKTV' + OSid + ' v' + Version + ', (q) by sk&tm // [rAN], 2000.'#13#10#13#10);

 if StartupFlags and sfHelp <> 0 then
  begin
   PrintStr('syntax: pktv [/q] [/?] [fname1.pkt [fname2.pkt [...]]]'#13#10);

   Halt(254);
  end;

 NiceStuff:=New(PStrings, Init($10, $10));

 NiceStuff^.Insert(NewStr('ØÆØpÆ°„© ß†Ø„·‚®‚Ï ¨•≠Ô · ™´ÓÁÆ¨ /DIGGEST'));
 NiceStuff^.Insert(NewStr('who is elvis?'));
 NiceStuff^.Insert(NewStr('raise your hands'));
 NiceStuff^.Insert(NewStr('the rockafeller skank'));
 NiceStuff^.Insert(NewStr('mulders urban takeover origin'));
 NiceStuff^.Insert(NewStr('call me now'));
 NiceStuff^.Insert(NewStr('too much rain over paradise'));
 NiceStuff^.Insert(NewStr('too much raVen over paradise'));
 NiceStuff^.Insert(NewStr('everybody loves a filter'));
 NiceStuff^.Insert(NewStr('goin'' out of my head'));
 NiceStuff^.Insert(NewStr('peanut butter and jelly'));
 NiceStuff^.Insert(NewStr('we''re out of control'));
 NiceStuff^.Insert(NewStr('brain is dead'));
 NiceStuff^.Insert(NewStr('100% complete'));
 NiceStuff^.Insert(NewStr('-1% complete'));
 NiceStuff^.Insert(NewStr('65535% complete'));
 NiceStuff^.Insert(NewStr('Remote Access Network'));
 NiceStuff^.Insert(NewStr('JILY tm'));
 NiceStuff^.Insert(NewStr('send money to 2:6033/27@fidonet'));
 NiceStuff^.Insert(NewStr('0% complete'));
 NiceStuff^.Insert(NewStr('my doctor said me that I''m crazy'));
 NiceStuff^.Insert(NewStr('but I''m not crazy'));
 NiceStuff^.Insert(NewStr('I  ME'));
 NiceStuff^.Insert(NewStr('Michail(r) A. Baikov(tm)'));
 NiceStuff^.Insert(NewStr('mdh ·Ø•Ê'));
 NiceStuff^.Insert(NewStr('® ØÏ•‚, ® £Æ≠®‚. „≠®¢•p·†´. „¢†¶†Ó.'));
 NiceStuff^.Insert(NewStr('Ñ•p•¢Ô≠≠Î© ãÆ·Ï II'));
 NiceStuff^.Insert(NewStr('ß†™„·Î¢†‚Ï ≠†§Æ'));
 NiceStuff^.Insert(NewStr('ß§•·Ï ™†¨ÎË ® ÂÆ´Æ§≠Æ'));
 NiceStuff^.Insert(NewStr('åÆ·™¢† ≠• ëèàí!'));
 NiceStuff^.Insert(NewStr('†¢‚Æp·™Æ• Øp†¢Æ - ≠• Âp•≠ ·Æ°†Á®©!'));
 NiceStuff^.Insert(NewStr('vehicle reporting'));
 NiceStuff^.Insert(NewStr('4:0 Ç èéãúáì íÄHÖóäà'));
 NiceStuff^.Insert(NewStr('Nothing to do.'));
 NiceStuff^.Insert(NewStr('The Perfect woman'));
 NiceStuff^.Insert(NewStr('not all Supervisors are ASSHOLES!'));
 NiceStuff^.Insert(NewStr('(tm)'));
 NiceStuff^.Insert(NewStr('{$IFDEF VIRTUALPASCAL}'));
 NiceStuff^.Insert(NewStr('he is a real Johnny'));
 NiceStuff^.Insert(NewStr('last minute bug'));
 NiceStuff^.Insert(NewStr('master of the decks'));
 NiceStuff^.Insert(NewStr('big beat maestro'));
 NiceStuff^.Insert(NewStr('Fatboy Slim is the DJ''s DJ'));
 NiceStuff^.Insert(NewStr('¢ ØÆpÔ§™• Æ°È•©, °´Ô, Ìp„§®Ê®®'));
 NiceStuff^.Insert(NewStr('rep movsd'));
 NiceStuff^.Insert(NewStr('cli'));
 NiceStuff^.Insert(NewStr('R.I.C.A.'));
 NiceStuff^.Insert(NewStr('www.fufme.com'));
 NiceStuff^.Insert(NewStr('climbatize!'));
 NiceStuff^.Insert(NewStr('powered by 220'));
 NiceStuff^.Insert(NewStr('/me ROTFL'));
 NiceStuff^.Insert(NewStr('ØpÆ·Ø•™‚ ã•≠®≠†, 21'));
 NiceStuff^.Insert(NewStr('shtuttgard'));
 NiceStuff^.Insert(NewStr('let me see your smile'));
 NiceStuff^.Insert(NewStr('äéáÖã éH, Ä HÖ ãéëú! (q) sp0raw'));
 NiceStuff^.Insert(NewStr('xchg brain, beer'));
 NiceStuff^.Insert(NewStr('HÖ Ç ëÖäëÖ ÑÖãé, íéÇÄêàô!'));
 NiceStuff^.Insert(NewStr('reggie.. what time is it?'));
 NiceStuff^.Insert(NewStr('miracle maker'));
 NiceStuff^.Insert(NewStr('dumb mode on'));
 NiceStuff^.Insert(NewStr('dumb mode off'));
 NiceStuff^.Insert(NewStr('I''m coming back'));
 NiceStuff^.Insert(NewStr('press Alt-MAB right now'));
 NiceStuff^.Insert(NewStr('äéêéÇúÖÇëäàÖ òíìäà'));
 NiceStuff^.Insert(NewStr('expect the unexpected!'));
 NiceStuff^.Insert(NewStr('CONNECT 33600/áÄÖÅàëú'));
 NiceStuff^.Insert(NewStr('www.t.uz'));
 NiceStuff^.Insert(NewStr('Ç ëíêÄHÖ ÜéèÄ! äÄäàÖ åùâãÖêõ?!'));

 if StartupFlags and sfDiggest <> 0 then
  DoThatYouWannaDo
 else
  begin
   {$IFDEF LEAKFIX}
   LeakFix(Storage);
   {$ENDIF}

   PKTVApp.Init;
   PKTVApp.Run;
   PKTVApp.Done;

   {$IFNDEF VIRTUALPASCAL}
   DoneColorIndexes;
   {$ENDIF}

   LeakCount(Storage);
  end;

 Dispose(NiceStuff, Done);

 {$IFDEF LEAKFIX}
 if Storage <> 0 then
  PrintStr('memory leak: ' + Long2Str(Storage) + ' bytes'#13#10);
 {$ENDIF}
end.
