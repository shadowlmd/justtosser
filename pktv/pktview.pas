unit PKTView;

interface
uses
     App,
     Views,
     Dialogs,
     Editors,

     skMHL,
     skMHLvmb,
     skCommon,

     PKTVcore,
     PKTVterm,
     PKTVutil,
     PKTVhelp,

     MsgBox,

     Objects,
     Drivers,
     Strings,

     TheClip,

     Wizard,

     RStream;

const
 CBundleWindow = #$90#$91#$92#$93#$94#$95#$96#$97 + { window [01] }
                 #$98#$99                         + { header [09] }
                 #$9A#$9B#$9C                     + { list   [0B] }
                 #$9D#$9E#$9F#$A0                 + { viewer [0E] }
                 #$A1#$A2                         + { editor [12] }
                 #$A3#$A4#$A5#$A6                 + { bhil   [14] }
                 #$A7#$A8#$A9#$AA#$AB             + { attrs  [18] }
                 '';

 CBundleHeader           = #$09#$0A;
 CBundleBox              = #$0B#$0B#$0C#$0D#$0D;
 CBundleViewer           = #$0E#$0F#$10#$11;
 CBundleEditor           = #$12#$13;
 CBundleHeaderInputLine  = #$14#$15#$16#$17;
 CBundleHeaderAttributes = #$18#$19#$1A#$1B#$1C;

 dfAllowCharDeletion     = $0001;
 dfPermanentCursor       = $0002;
 dfUseMask               = $0004;
 dfSingleMinus           = $0008;
 dfSingleSlash           = $0010;

const
 DividerPos = 40;
 NameLength = DividerPos - 10;
 AddrLength = 17;
 DatePos = DividerPos + AddrLength + 1;

const
 dtcString: TCharSet = [#0..#255];
 dtcShortAddress: TCharSet = ['0'..'9', '/'];
 dtcAreaName: TCharSet = [#0..#255];
 dtcWord: TCharSet = ['-', '0'..'9'];

 dtcDateTimeChar: TCharSet = ['A'..'Z', 'a'..'z'];
 dtcDateTimeDigit: TCharSet = ['0'..'9'];

type
 TBundleSwitch = (bsList,
                  bsViewer,
                  bsEditor,
                  bsEditMessageHeader,
                  bsEditMessageHeaderBack);

 TBundleHeaderInputLineDataType = (dtString, dtShortAddress,
                                   dtDateTime, dtAreaName,
                                   dtWord);

 SystemWord = System.Word;

 PWord = ^SystemWord;
 PPString = ^PString;

 PShortAddress = ^TShortAddress;
 TShortAddress = record
  Net, Node: System.Word;
 end;

 PBundleHeader = ^TBundleHeader;
 TBundleHeader = object(TView)
  Bundle: PBundle;

  constructor Init(var R: TRect; const ABundle: PBundle);
  function GetPalette: PPalette; virtual;
  procedure Draw; virtual;
 end;

 PBundleBox = ^TBundleBox;
 TBundleBox = object(TListViewer)
  Bundle: PBundle;

  constructor Init(var R: TRect; const SB: PScrollBar; const ABundle: PBundle);
  function GetPalette: PPalette; virtual;
  function GetText(Item: XInteger; MaxLen: XInteger): String; virtual;
  procedure FocusItem(Item: XInteger); virtual;
  procedure Draw; virtual;
 end;

 PBundleWindow = ^TBundleWindow;

 PBundleText = ^TBundleText;
 TBundleText = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PBundleViewer = ^TBundleViewer;
 TBundleViewer = object(TScroller)
  Window: PBundleWindow;
  Text: PBundleText;

  constructor Init(var R: TRect; const AWindow: PBundleWindow);
  procedure HandleEvent(var Event: TEvent); virtual;
  function GetPalette: PPalette; virtual;
  procedure Draw; virtual;
  destructor Done; virtual;
 private
  procedure FormatText;
  procedure Reload;
 end;

 PBundleIndicator = ^TBundleIndicator;
 TBundleIndicator = object(TIndicator)
  procedure Draw; virtual;
 end;

 PBundleEditor = ^TBundleEditor;
 TBundleEditor = object(TMemo)
  function GetPalette: PPalette; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
 private
  procedure SaveChanges;
 end;

 PBundleHeaderInputLine = ^TBundleHeaderInputLine;
 TBundleHeaderInputLine = object(TInputLine)
  DataType: TBundleHeaderInputLineDataType;
  DataPointer: Pointer;
  DataCharset: TCharSet;
  DataFlags: Word;
  Mask: PString;

  constructor Init(var R: TRect; const ADataType: TBundleHeaderInputLineDataType;
   const ADataPointer: Pointer; const AMaxLen: Integer);
  function GetPalette: PPalette; virtual;
  procedure Draw; virtual;
  procedure SelectAll(Enable: Boolean); virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  destructor Done; virtual;
 private
  procedure WriteData;
  function CheckValidity: Boolean;
  procedure ParseDate(var DT: TMessageBaseDateTime);
 end;

 PBundleHeaderAttributes = ^TBundleHeaderAttributes;
 TBundleHeaderAttributes = object(TCheckBoxes)
  Attributes: PWord;

  constructor Init(var R: TRect; const AAttributes: PWord);
  function GetPalette: PPalette; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
 end;

 TBundleWindow = object(TWindow)
  Bundle: PBundle;
  Header: PBundleHeader;
  Box: PBundleBox;
  Viewer: PBundleViewer;
  Editor: PBundleEditor;
  Indicator: PBundleIndicator;
  HScrollBar: PScrollBar;
  ScrollBar: PScrollBar;
  Area: PStaticText;

  Message: PBundleMessage;
  SavedMode, Mode: TBundleSwitch;

  Selected: PCollection;

  constructor Init(const ABundle: PBundle);
  function GetTitle(MaxSize: XInteger): TTitleStr; virtual;
  function GetPalette: PPalette; virtual;
  procedure SizeLimits(var Min, Max: TPoint); virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  function Valid(Command: XWord): Boolean; virtual;
  procedure SetState(AState: XWord; Enable: Boolean); virtual;
  destructor Done; virtual;
 private
  procedure Switch(AMode: TBundleSwitch);
  function ValidSwitch(const AMode: TBundleSwitch): Boolean;
  procedure ListFocused;
  procedure SetMessage(const AMessage: PBundleMessage; const Force: Boolean);
  procedure Seek(const ANumber: Longint);
  procedure ExitEditor(const Save: Boolean);
  procedure ExitMessageHeaderEditor(const Save: Boolean);
  function CanClose: Boolean;
  function SaveBundle(const Cancel: Boolean): Boolean;
  procedure ToggleSelection(const Item: Pointer);
  procedure KillMessage(const What: PBundleMessage);
  procedure CreateMessage;
  procedure CopyMessage(const Move: Boolean);
  function ChooseBundleWindow(var BundleWindow: PBundleWindow): Boolean;
  procedure UpdateCommandSet;
  procedure SetPrefix;
 end;

const
 {$IFDEF VIRTUALPASCAL}
 BundleEditorBufferSize         = 512 * 1024;
 {$ELSE}
 BundleEditorBufferSize         = $FFF0;
 {$ENDIF}

implementation
uses
     PKTView2;

{ Wrap }

function Wrap(var Line: PChar; var S: String; const Margin: Longint): Boolean;
 var
  Over: Boolean;
 procedure Add;
  begin
   S:=Concat(S, StrPas(Line), ' ');

   Over:=Length(S) > Margin;
  end;
 var
  NewLine: PChar;
  K: Longint;
  C: Char;
 begin
  S:='';

  Over:=False;

  while not Over do
   begin
    NewLine:=StrScan(Line, ' ');

    if NewLine = Nil then
     begin
      NewLine:=StrEnd(Line);

      if (S <> '') and (Length(S) + (NewLine - Line) > Margin) then
       Break;

      Add;

      Line:=NewLine;

      Wrap:=False;

      Exit;
     end;

    if (S <> '') and (Length(S) + (NewLine - Line) > Margin) then
     Break;

    NewLine[0]:=#0;

    Add;

    Line:=NewLine + 1;
   end;

  Wrap:=True;
 end;

{ TBundleHeader }

constructor TBundleHeader.Init(var R: TRect; const ABundle: PBundle);
 begin
  inherited Init(R);

  Bundle:=ABundle;

  Options:=Options or ofFramed;
 end;

function TBundleHeader.GetPalette: PPalette;
 const
  S: String[Length(CBundleHeader)] = CBundleHeader;
 begin
  GetPalette:=@S;
 end;

procedure TBundleHeader.Draw;
 var
  Message: PBundleMessage;
 function GetAttribute(const Attribute: Longint): Boolean;
  begin
   GetAttribute:=Message^.Attribute and Attribute <> 0;
  end;
 var
  B: TDrawBuffer;
  S: String;
 begin
  Message:=PBundleWindow(Owner)^.Message;

  if Message = nil then
   begin
    MoveChar(B, ' ', GetColor(1), Size.X);

    WriteLine(0, 0, Size.X, Size.Y, B);

    Exit;
   end;

  { msg number & attributes }

  MoveChar(B, ' ', GetColor(1), Size.X);

  MoveCStr(B, ' Msg  : ~' + Long2Str(Bundle^.IndexOf(Message) + 1) + '~ of ~' + Long2Str(Bundle^.Count) + '~',
   GetColor($0201));

  S:='';

  if GetAttribute(maPrivate) then S:=S + 'Pvt ';
  if GetAttribute(maCrash) then S:=S + 'Cra ';
  if GetAttribute(maReceived) then S:=S + 'Rcv ';
  if GetAttribute(maSent) then S:=S + 'Snt ';
  if GetAttribute(maAttach) then S:=S + 'Att ';
  if GetAttribute(maTransit) then S:=S + 'Trs ';
  if GetAttribute(maOrphan) then S:=S + 'Orp ';
  if GetAttribute(maKill) then S:=S + 'K/s ';
  if GetAttribute(maLocal) then S:=S + 'Loc ';
  if GetAttribute(maHold) then S:=S + 'Hld ';
  if GetAttribute(maFRq) then S:=S + 'FRq ';
  if GetAttribute(maRRq) then S:=S + 'RRq ';
  if GetAttribute(maRRc) then S:=S + 'RRc ';
  if GetAttribute(maARq) then S:=S + 'ARq ';
  if GetAttribute(maURq) then S:=S + 'URq ';
  if GetAttribute(maScanned) then S:=S + 'Scn ';

  if S <> '' then
   Dec(S[0]);

  MoveStr(B[DividerPos - 1], S, GetColor(2));

  WriteLine(0, 0, Size.X, 1, B);

  { fromname, fromaddr, date }

  MoveChar(B, ' ', GetColor(1), Size.X);

  MoveStr(B, ' From :', GetColor(1));
  MoveStr(B[8], Copy(GetPString(Message^.MessageFrom), 1, NameLength), GetColor(2));

  MoveStr(B[DividerPos - 1], AddressToStrEx(Message^.MessageFromAddress), GetColor(2));

  with Message^.MessageDate do
   S:=lz(Day) + ' ' + MonthNumberToMonthString(Month) + ' ' + LeftPad(Long2Str(Year), 4) + ' ' +
      lz(Hour) + ':' + lz(Min) + ':' + lz(Sec);

  MoveStr(B[DatePos - 1], S, GetColor(1));

  WriteLine(0, 1, Size.X, 1, B);

  { toname, toaddr }

  MoveChar(B, ' ', GetColor(1), Size.X);

  MoveStr(B, ' To   :', GetColor(1));
  MoveStr(B[8], Copy(GetPString(Message^.MessageTo), 1, NameLength), GetColor(2));

  if not IsCleanAddress(Message^.MessageToAddress) then
   MoveStr(B[DividerPos - 1], AddressToStrEx(Message^.MessageToAddress), GetColor(2));

  WriteLine(0, 2, Size.X, 1, B);

  { subject }

  MoveChar(B, ' ', GetColor(1), Size.X);

  MoveStr(B, ' Subj :', GetColor(1));
  MoveStr(B[8], Copy(GetPString(Message^.MessageSubject), 1, Size.X - 9), GetColor(2));

  WriteLine(0, 3, Size.X, 1, B);
 end;

{ TBundleBox }

constructor TBundleBox.Init(var R: TRect; const SB: PScrollBar; const ABundle: PBundle);
 begin
  inherited Init(R, 1, nil, SB);

  GrowMode:=gfGrowHiX or gfGrowHiY;

  Bundle:=ABundle;
 end;

function TBundleBox.GetPalette: PPalette;
 const
  S: String[Length(CBundleBox)] = CBundleBox;
 begin
  GetPalette:=@S;
 end;

function TBundleBox.GetText(Item: XInteger; MaxLen: XInteger): String;
 const
  widthFrom     = 25;
  widthTo       = 25;
 var
  Message: PBundleMessage;
 begin
  Message:=Bundle^.At(Item);

  if Message = nil then
   begin
    GetText:='';

    Exit;
   end;

  GetText:=LeftPad(Long2Str(Item + 1), Length(Long2Str(Range))) + ' ' +
           Pad(Copy(GetPString(Message^.MessageFrom), 1, widthFrom), widthFrom) + ' ' +
           Pad(Copy(GetPString(Message^.MessageTo), 1, widthTo), widthTo) + ' ' +
           Copy(Message^.GetMessageArea, 1,
            Size.X - 2 - Length(Long2Str(Range)) - 1 - widthFrom - 1 -
                                                       widthTo - 1);
 end;

procedure TBundleBox.FocusItem(Item: XInteger);
 begin
  inherited FocusItem(Item);

  Message(Owner, evCommand, cmListFocused, nil);
 end;

procedure TBundleBox.Draw;
 var
  I, J, Item: Integer;
  NormalColor, SelectedColor, FocusedColor, Color: Word;
  ColWidth, CurCol, Indent: Integer;
  B: TDrawBuffer;
  Text: String;
  SCOff: Byte;
 begin
  if State and (sfSelected + sfActive) = (sfSelected + sfActive) then
   begin
    NormalColor := GetColor(1);
    FocusedColor := GetColor(3);
    SelectedColor := GetColor(4);
   end
  else
   begin
    NormalColor := GetColor(2);
    SelectedColor := GetColor(4);
   end;

  if HScrollBar <> nil then
   Indent := HScrollBar^.Value
  else
   Indent := 0;

  ColWidth := Size.X div NumCols + 1;

  for I := 0 to Size.Y - 1 do
   begin
    for J := 0 to NumCols-1 do
     begin
      Item := J*Size.Y + I + TopItem;
      CurCol := J*ColWidth;
      if (State and (sfSelected + sfActive) = (sfSelected + sfActive)) and (Focused = Item) and (Range > 0) then
       begin
        Color := FocusedColor;
        SetCursor(CurCol+1,I);
        SCOff := 0;
       end
      else
       if (Item < Range) and IsSelected(Item) then
        begin
         Color := SelectedColor;
         SCOff := 2;
        end
       else
        begin
         Color := NormalColor;

         SCOff := 4;
        end;

      MoveChar(B[CurCol], ' ', Color, ColWidth);

      if Item < Range then
       begin
        Text := GetText(Item, ColWidth + Indent);
        Text := Copy(Text, Indent, ColWidth);

        MoveStr(B[CurCol + 1], Text, Color);

        if Owner <> nil then
         if PBundleWindow(Owner)^.Selected^.IndexOf(Bundle^.At(Item)) <> -1 then
          MoveChar(B, #251, Color, 1);
       end;
      MoveChar(B[CurCol + ColWidth - 1], #179, GetColor(5), 1);
     end;

    WriteLine(0, I, Size.X, 1, B);
   end;
 end;

{ TBundleText }

procedure TBundleText.FreeItem(Item: Pointer);
 begin
  DisposeStr(Item);
 end;

{ TBundleViewer }

constructor TBundleViewer.Init(var R: TRect; const AWindow: PBundleWindow);
 begin
  AWindow^.HScrollBar^.SetState(sfVisible, True);

  inherited Init(R, AWindow^.HScrollBar, AWindow^.ScrollBar);

  GrowMode:=gfGrowHiY or gfGrowHiX;

  Window:=AWindow;

  Text:=New(PBundleText, Init($10, $10));

  Reload;

  ScrollTo(0, 0);
 end;

procedure TBundleViewer.HandleEvent(var Event: TEvent);
 var
  Stuff: PBundleText;
  S, D: String;
 procedure CopyToStuff(const S: PString); far;
  begin
   if S = nil then
    Stuff^.Insert(nil)
   else
    Stuff^.Insert(NewStr(S^));
  end;
 function GetAttribute(const Attr: Longint): Boolean;
  begin
   GetAttribute:=Window^.Message^.Attribute and Attr <> 0;
  end;
 begin
  inherited HandleEvent(Event);

  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmCopy:
      begin
       Stuff:=New(PBundleText, Init($10, $10));

       Stuff^.Insert(NewStr(LeftPadCh(' ' + Window^.Message^.GetMessageArea, '-', 77) + ' -'));

       D:=' Msg  : ' + Long2Str(Window^.Bundle^.IndexOf(Window^.Message) + 1) + ' of ' + Long2Str(Window^.Bundle^.Count);

       S:='';

       if GetAttribute(maPrivate) then S:=S + 'Pvt ';
       if GetAttribute(maCrash) then S:=S + 'Cra ';
       if GetAttribute(maReceived) then S:=S + 'Rcv ';
       if GetAttribute(maSent) then S:=S + 'Snt ';
       if GetAttribute(maAttach) then S:=S + 'Att ';
       if GetAttribute(maTransit) then S:=S + 'Trs ';
       if GetAttribute(maOrphan) then S:=S + 'Orp ';
       if GetAttribute(maKill) then S:=S + 'K/s ';
       if GetAttribute(maLocal) then S:=S + 'Loc ';
       if GetAttribute(maHold) then S:=S + 'Hld ';
       if GetAttribute(maFRq) then S:=S + 'FRq ';
       if GetAttribute(maRRq) then S:=S + 'RRq ';
       if GetAttribute(maRRc) then S:=S + 'RRc ';
       if GetAttribute(maARq) then S:=S + 'ARq ';
       if GetAttribute(maURq) then S:=S + 'URq ';
       if GetAttribute(maScanned) then S:=S + 'Scn ';

       if S <> '' then
        Dec(S[0]);

       Stuff^.Insert(NewStr(Pad(D, 40) + S));

       with Window^.Message^.MessageDate do
        S:=Pad(' From : ' + GetPString(Window^.Message^.MessageFrom), 39) +
           Pad(AddressToStrEx(Window^.Message^.MessageFromAddress), 19) +
           lz(Day) + ' ' + MonthNumberToMonthString(Month) + ' ' + LeftPad(Long2Str(Year), 4) + ' ' +
           lz(Hour) + ':' + lz(Min) + ':' + lz(Sec);

       Stuff^.Insert(NewStr(S));

       S:=Pad(' To   : ' + GetPString(Window^.Message^.MessageTo), 39);

       if not IsCleanAddress(Window^.Message^.MessageToAddress) then
        S:=Concat(S, AddressToStrEx(Window^.Message^.MessageToAddress));

       Stuff^.Insert(NewStr(S));

       Stuff^.Insert(NewStr(' Subj : ' + GetPString(Window^.Message^.MessageSubject)));

       Stuff^.Insert(NewStr(LeftPadCh('', '-', 79)));

       Text^.ForEach(@CopyToStuff);

       if not SetClipboardStrings(Stuff) then
        MessageBox(^C'Unable to set clipboard.', nil, mfError or mfCancelButton)
       else
        Message(Application, evCommand, cmSetPrefix, NewStr('copied to clipboard (' + Long2Str(Stuff^.Count) + ' lines)'));

       Dispose(Stuff, Done);
      end;
     cmToggleKludges:
      begin
       Settings.Kludges:=not Settings.Kludges;

       Reload;
      end;
    else
     Break;
    end;

    ClearEvent(Event);
   until True;

  if Event.What = evKeyDown then
   repeat
    case Event.KeyCode of
     kbLeft: Message(Owner, evCommand, cmPrevMessage, nil);
     kbRight: Message(Owner, evCommand, cmNextMessage, nil);
     kbEnd:
      begin
       Event.KeyCode:=kbCtrlPgDn;

       Break;
      end;
     kbHome:
      begin
       Event.KeyCode:=kbCtrlPgUp;

       Break;
      end;
     kbCtrlHome: Message(Owner, evCommand, cmSeekMessage, Pointer(0));
     kbCtrlEnd: Message(Owner, evCommand, cmSeekMessage, Pointer(Window^.Bundle^.Count - 1));
    else
     Break;
    end;

    ClearEvent(Event);
   until True;
 end;

function TBundleViewer.GetPalette: PPalette;
 const
  S: String[Length(CBundleViewer)] = CBundleViewer;
 begin
  GetPalette:=@S;
 end;

procedure TBundleViewer.Draw;
 var
  K: Integer;
  S: String;
  B: TDrawBuffer;
  C: Byte;
 begin
  for K:=0 to Size.Y - 1 do
   begin
    GetPStringEx(Text^.At(K + Delta.Y), S);

    if S <> '' then
     if S[1] = #1 then C:=GetColor(2) else
     if Copy(S, 1, 9) = 'SEEN-BY: ' then C:=GetColor(2) else
     if Copy(S, 1, 3) = '---' then C:=GetColor(4) else
     if Copy(S, 1, 11) = ' * Origin: ' then C:=GetColor(4) else
     if Pos('>', S) in [1..7] then C:=GetColor(3) else
      C:=GetColor(1)
    else
     C:=GetColor(1);

    S:=Copy(S, Delta.X + 1, Size.X);

    MoveChar(B, ' ', C, Size.X);

    MoveStr(B, S, C);

    WriteLine(0, K, Size.X, 1, B);
   end;
 end;

destructor TBundleViewer.Done;
 begin
  Dispose(Text, Done);

  inherited Done;
 end;

{ private methods }

procedure TBundleViewer.FormatText;
 var
  Line, ALine: PChar;
  vmb: PVirtualMessageBase;
  S: String;
 begin
  vmb:=New(PVirtualMessageBase, Init(Window^.Message^.MessageText));

  GetMem(Line, MaxLineSize);

  vmb^.SetTextPos(0);

  while not vmb^.EndOfMessage do
   begin
    vmb^.GetStringPChar(Line, MaxLineSize);

    if (not Settings.Kludges) and ((Line[0] = #1) or (StrLComp(Line, 'SEEN-BY: ', 9) = 0)) then
     Continue;

    if StrEnd(Line) - Line <= 79 then
     Text^.Insert(NewStr(StrPas(Line)))
    else
     begin
      ALine:=Line;

      while Wrap(ALine, S, 79) do
       Text^.Insert(NewStr(S));

      Text^.Insert(NewStr(S));
     end;
   end;

  FreeMem(Line, MaxLineSize);

  Dispose(vmb, Done);
 end;

procedure TBundleViewer.Reload;
 procedure CheckLimit(const S: PString); far;
  begin
   if S <> nil then
    if Length(S^) - 1 > Limit.X then
     Limit.X:=Length(S^);
  end;
 begin
  Text^.FreeAll;

  FormatText;

  Limit.X:=0;

  Text^.ForEach(@CheckLimit);

  SetLimit(Limit.X, Text^.Count);

  DrawView;
 end;

{ TBundleIndicator }

procedure TBundleIndicator.Draw;
 var
  B: TDrawBuffer;
  Color: Byte;
  Frame: Char;
 begin
  if State and sfDragging = 0 then
   begin
    Color:=GetColor(1);
    Frame:=#205;
   end
  else
   begin
    Color:=GetColor(2);
    Frame:=#196;
   end;

  if Modified then
   MoveChar(B, #15, GetColor(1), 1)
  else
   MoveChar(B, Frame, Color, 1);

  WriteLine(0, 0, Size.X, Size.Y, B);
 end;

{ TBundleEditor }

function TBundleEditor.GetPalette: PPalette;
 const
  S: String[Length(CBundleEditor)] = CBundleEditor;
 begin
  GetPalette:=@S;
 end;

procedure TBundleEditor.HandleEvent(var Event: TEvent);
 var
  Ch: Char;
 begin
  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmASCIIChart:
      if ASCIIChart(Ch) then
       InsertText(@Ch, SizeOf(Ch), False);
    else
     Break;
    end;

    ClearEvent(Event);
   until True;

  inherited HandleEvent(Event);
 end;

{ private methods }

procedure TBundleEditor.SaveChanges;
 var
  Stream: PStream;
  Data: PMemoData;
 begin
  Stream:=PBundleWindow(Owner)^.Message^.MessageText;

  GetMem(Data, DataSize);

  GetData(Data^);

  Stream^.Seek(0);

  Stream^.Write(Data^.Buffer, Data^.Length);

  Stream^.Truncate;

  FreeMem(Data, DataSize);
 end;

{ TBundleHeaderInputLine }

constructor TBundleHeaderInputLine.Init(var R: TRect; const ADataType: TBundleHeaderInputLineDataType;
 const ADataPointer: Pointer; const AMaxLen: Integer);
 begin
  inherited Init(R, AMaxLen);

  DataType:=ADataType;
  DataPointer:=ADataPointer;

  case DataType of
   dtString, dtAreaName:
    if DataPointer <> nil then
     Data^:=GetPString(PPString(DataPointer)^);
   dtShortAddress:
    with PShortAddress(DataPointer)^ do
     Data^:=Long2Str(Net) + '/' + Long2Str(Node);
   dtDateTime:
    with PMessageBaseDateTime(DataPointer)^ do
     Data^:=lz(Day) + ' ' + MonthNumberToMonthString(Month) + ' ' + LeftPad(Long2Str(Year), 4) + ' ' +
            lz(Hour) + ':' + lz(Min) + ':' + lz(Sec);
   dtWord:
    Data^:=Long2Str(PWord(DataPointer)^);
  end;

  case DataType of
   dtString: DataCharset:=dtcString;
   dtShortAddress: DataCharset:=dtcShortAddress;
   dtWord: DataCharset:=dtcWord;
   dtAreaName: DataCharset:=dtcAreaName;
  end;

  DataFlags:=dfAllowCharDeletion;

  if DataType = dtWord then
   DataFlags:=DataFlags or dfSingleMinus;

  if DataType = dtShortAddress then
   DataFlags:=DataFlags or dfSingleSlash;

  if DataType = dtDateTime then
   begin
    DataFlags:=DataFlags and not dfAllowCharDeletion or dfPermanentCursor or dfUseMask;

    Mask:=NewStr('dd ccc dddd dd dd dd ');

    SetState(sfCursorIns, True);
   end;

  EventMask:=EventMask or evBroadcast;
 end;

function TBundleHeaderInputLine.GetPalette: PPalette;
 const
  S: String[Length(CBundleHeaderInputLine)] = CBundleHeaderInputLine;
 begin
  GetPalette:=@S;
 end;

procedure TBundleHeaderInputLine.Draw;
 var
  Color: Byte;
  L, R: Integer;
  B: TDrawBuffer;
 begin
  if State and sfFocused = 0 then
   Color:=GetColor(1)
  else
   Color:=GetColor(2);

  MoveChar(B, ' ', Color, Size.X);

  MoveStr(B[1], Copy(Data^, FirstPos + 1, Size.X - 2), Color);

  if CanScroll(1) then
   MoveChar(B[Size.X - 1], #16, GetColor(4), 1)
  else
   MoveChar(B[Size.X - 1], #32, GetColor(4), 1);

  if State and sfFocused <> 0 then
   begin
    if CanScroll(-1) then
     MoveChar(B[0], #17, GetColor(4), 1)
    else
     MoveChar(B[0], #32, GetColor(4), 1);

    L := SelStart - FirstPos;
    R := SelEnd - FirstPos;

    if L < 0 then L := 0;
    if R > Size.X - 2 then R := Size.X - 2;
    if L < R then MoveChar(B[L + 1], #0, GetColor(3), R - L);
  end;

  WriteLine(0, 0, Size.X, Size.Y, B);

  SetCursor(CurPos - FirstPos + 1, 0);
 end;

procedure TBundleHeaderInputLine.SelectAll(Enable: Boolean);
 begin
  if DataFlags and dfAllowCharDeletion <> 0 then
   inherited SelectAll(Enable);
 end;

procedure TBundleHeaderInputLine.HandleEvent(var Event: TEvent);
 begin
  if (Event.What = evBroadcast) and (Event.Command = cmMessageHeaderRespondMe) then
   ClearEvent(Event);

  if (Event.What = evBroadcast) and (Event.Command = cmMessageHeaderCheckValidity) and (not CheckValidity) then
   ClearEvent(Event);

  if (Event.What = evCommand) and (Event.Command = cmMessageHeaderStore) then
   begin
    WriteData;

    ClearEvent(Event);
   end;

  if Event.What = evKeyDown then
   case Event.KeyCode of
    kbEsc, kbTab, kbShiftTab, kbHome, kbEnd, kbCtrlIns:;
    kbLeft:
     if (DataFlags and dfUseMask <> 0) and (Mask^[CurPos] = ' ') then
      begin
       inherited HandleEvent(Event);

       Event.What:=evKeyDown;
       Event.KeyCode:=kbLeft;
      end;
    kbRight:
     if (DataFlags and dfUseMask <> 0) and (Mask^[CurPos + 2] = ' ') then
      begin
       inherited HandleEvent(Event);

       Event.What:=evKeyDown;
       Event.KeyCode:=kbRight;
      end;
    kbBack:
     if DataFlags and dfAllowCharDeletion = 0 then
      begin
       Event.KeyCode:=kbLeft;

       inherited HandleEvent(Event);

       if Mask^[CurPos + 1] = ' ' then
        begin
         Event.What:=evKeyDown;
         Event.KeyCode:=kbLeft;
        end;
      end;
    kbDel: if DataFlags and dfAllowCharDeletion = 0 then ClearEvent(Event);
    kbIns: if DataFlags and dfPermanentCursor <> 0 then ClearEvent(Event);
   else
    if DataFlags and dfUseMask <> 0 then
     begin
      case Mask^[CurPos + 1] of
       'd': if not (Event.CharCode in dtcDateTimeDigit) then ClearEvent(Event);
       'c': if not (Event.CharCode in dtcDateTimeChar) then ClearEvent(Event);
      else
       Event.KeyCode:=kbRight;
      end;

     if (Event.What <> evNothing) and (Event.KeyCode <> kbRight) and (Mask^[CurPos + 2] = ' ') then
      begin
       inherited HandleEvent(Event);

       Event.What:=evKeyDown;
       Event.KeyCode:=kbRight;
      end;
     end
    else
     begin
      if (DataFlags and dfSingleMinus <> 0) and (Event.CharCode = '-') and (Pos('-', Data^) <> 0) then
       ClearEvent(Event);

      if (DataFlags and dfSingleSlash <> 0) and (Event.CharCode = '/') and (Pos('/', Data^) <> 0) then
       ClearEvent(Event);

      if not (Event.CharCode in DataCharset) then
       ClearEvent(Event);
     end;
   end;

  inherited HandleEvent(Event);
 end;

destructor TBundleHeaderInputLine.Done;
 begin
  DisposeStr(Mask);

  inherited Done;
 end;

{ private methods }

function TBundleHeaderInputLine.CheckValidity: Boolean;
 var
  Ok: Boolean;
  DT: TMessageBaseDateTime;
  S: String;
  W: Word;
 begin
  Ok:=True;

  case DataType of
   dtShortAddress:
    begin
     Ok:=Pos('/', Data^) <> 0;

     if Ok then
      Ok:=Str2Number(ExtractWord(1, Data^, ['/'])) and Str2Number(ExtractWord(2, Data^, ['/']));

     S:='Something wrong with this address:'^M^C'"' + Data^ + '"';
    end;
   dtDateTime:
    begin
     ParseDate(DT);

     Ok:=IsValidMessageBaseDateTime(DT);

     S:='Something wrong with this date:'^M^C'"' + Data^ + '"';
    end;
   dtWord:
    begin
     Ok:=Str2Number(Data^);

     S:='Something wrong with this word:'^M^C'"' + Data^ + '"';
    end;
  end;

  if not Ok then
   begin
    Select;

    MessageBox(^C + S, nil, mfError or mfCancelButton);
   end;

  CheckValidity:=Ok;
 end;

procedure TBundleHeaderInputLine.WriteData;
 begin
  case DataType of
   dtString, dtAreaName:
    begin
     DisposeStr(PPString(DataPointer)^);

     PPString(DataPointer)^:=NewStr(Data^);
    end;
   dtShortAddress:
    begin
     Str2Word(ExtractWord(1, Data^, ['/']), PShortAddress(DataPointer)^.Net);
     Str2Word(ExtractWord(2, Data^, ['/']), PShortAddress(DataPointer)^.Node);
    end;
   dtDateTime:
    ParseDate(PMessageBaseDateTime(DataPointer)^);
   dtWord:
    Str2Word(Data^, PWord(DataPointer)^);
  end;
 end;

procedure TBundleHeaderInputLine.ParseDate(var DT: TMessageBaseDateTime);
 var
  S: String;
 begin
  FillChar(DT, SizeOf(DT), 0);

  S:=Data^;

  Str2Word(ExtractWord(1, S, [' ']), DT.Day);

  MonthStringToMonthNumber(ExtractWord(2, S, [' ']), DT.Month);

  Str2Word(ExtractWord(3, S, [' ']), DT.Year);

  S:=ExtractWord(4, S, [' ']);

  Str2Word(ExtractWord(1, S, [':']), DT.Hour);
  Str2Word(ExtractWord(2, S, [':']), DT.Min);
  Str2Word(ExtractWord(3, S, [':']), DT.Sec);
 end;

{ TBundleHeaderAttributes }

constructor TBundleHeaderAttributes.Init(var R: TRect; const AAttributes: PWord);
 begin
  inherited Init(R,
   NewSItem('pvt',
   NewSItem('cra',
   NewSItem('rcv',
   NewSItem('snt',
   NewSItem('att',
   NewSItem('trs',
   NewSItem('orp      ',
   NewSItem('k/s      ',
   NewSItem('loc',
   NewSItem('hld',
   NewSItem('???',
   NewSItem('FRq',
   NewSItem('RRq',
   NewSItem('RRc',
   NewSItem('ARq',
   NewSItem('URq',
   nil)))))))))))))))));

  Options:=Options or ofFramed;

  EnableMask:=EnableMask and not faUnused;

  EventMask:=EventMask or evBroadcast;

  Attributes:=AAttributes;

  SetData(Attributes^);
 end;

function TBundleHeaderAttributes.GetPalette: PPalette;
 const
  S: String[Length(CBundleHeaderAttributes)] = CBundleHeaderAttributes;
 begin
  GetPalette:=@S;
 end;

procedure TBundleHeaderAttributes.HandleEvent(var Event: TEvent);
 begin
  if (Event.What = evBroadcast) and (Event.Command = cmMessageHeaderRespondMe) then
   ClearEvent(Event);

  if (Event.What = evCommand) and (Event.Command = cmMessageHeaderStore) then
   begin
    GetData(Attributes^);

    ClearEvent(Event);
   end;

  inherited HandleEvent(Event);
 end;

{ TBundleWindow }

constructor TBundleWindow.Init(const ABundle: PBundle);
 var
  R: TRect;
 begin
  Inc(OpenedBundles);

  Views.Message(Application, evCommand, cmCheckSingleMode, nil);

  Views.Message(Application, evCommand, cmQueryRect, @R);

  inherited Init(R, ABundle^.FName, Longint(Views.Message(Application, evCommand, cmQueryNumber, nil)));

  SetState(sfShadow, False);

  Options:=Options or ofTileable;

  Bundle:=ABundle;

  HelpCtx:=hcViewerList;

  Selected:=New(PCollection, Init($10, $10));

  { area }

  R.Assign(2, 5, 2, 6);

  Area:=New(PStaticText, Init(R, ''));

  Insert(Area);

  { header }

  R.Assign(1, 1, Size.X - 1, 5);

  Header:=New(PBundleHeader, Init(R, Bundle));

  Insert(Header);

  { viewer's hscroll bar }

  HScrollBar:=StandardScrollBar(sbHorizontal);

  HScrollBar^.SetState(sfVisible, False);

  { box's scroll bar }

  R.Assign(Size.X - 1, 6, Size.X, Size.Y - 1);

  ScrollBar:=New(PScrollBar, Init(R));

  ScrollBar^.GrowMode:=gfGrowHiY;

  Insert(ScrollBar);

  { box }

  R.Assign(1, 6, Size.X - 1, Size.Y - 1);

  Box:=New(PBundleBox, Init(R, ScrollBar, Bundle));

  Insert(Box);

  SetMessage(Bundle^.At(0), True);

  Switch(bsList);
 end;

function TBundleWindow.GetTitle(MaxSize: XInteger): TTitleStr;
 var
  S: String;
 begin
  S:=inherited GetTitle(MaxSize);

  if MaxSize <> 666 then
   begin
    case Mode of
     bsList: S:=Concat(S, ' [list]');
     bsViewer: S:=Concat(S, ' [viewer]');
     bsEditor: S:=Concat(S, ' [editor]');
     bsEditMessageHeader: S:=Concat(S, ' [message header editor]');
    end;

    if Bundle^.Changed then
     S:=Concat('[CHANGED] ', S);

    if OutOfMemory then
     S:=Concat('[OUT OF MEMORY] ', S);
   end;

  GetTitle:=S;
 end;

function TBundleWindow.GetPalette: PPalette;
 const
  S: String[Length(CBundleWindow)] = CBundleWindow;
 begin
  GetPalette:=@S;
 end;

procedure TBundleWindow.SizeLimits(var Min, Max: TPoint);
 begin
  inherited SizeLimits(Min, Max);

  Min.X:=Max.X;
  Min.Y:=10;
 end;

procedure TBundleWindow.HandleEvent(var Event: TEvent);
 var
  msg: PBundleMessage;
 begin
  if Event.What = evBroadcast then
   case Event.Command of
    cmQueryFName:
     if GetPString(Event.InfoPtr) = Bundle^.FName then ClearEvent(Event);
    cmOutOfMemoryStateChanged:
     begin
      UpdateCommandSet;

      Frame^.Draw;
     end;
   end;

  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmListFocused: ListFocused;
     cmSwitchViewer: Switch(bsViewer);
     cmSwitchList: Switch(bsList);
     cmSwitchEditor: Switch(bsEditor);
     cmPrevMessage: Seek(Bundle^.IndexOf(Message) - 1);
     cmNextMessage: Seek(Bundle^.IndexOf(Message) + 1);
     cmSeekMessage: Seek(Event.InfoLong);
     cmExitEditor: ExitEditor(False);
     cmExitEditorAndSave: ExitEditor(True);
     cmEditMessageHeader: Switch(bsEditMessageHeader);
     cmExitMessageHeaderEditor: ExitMessageHeaderEditor(False);
     cmExitMessageHeaderEditorAndSave: ExitMessageHeaderEditor(True);
     cmPacketHeaderEditor:
      begin
       Application^.ExecuteDialog(New(PPacketHeaderEditor, Init(Bundle)), nil);

       SetPrefix;

       Switch(Mode);
      end;
     cmSaveBundle: SaveBundle(False);
     cmToggleMessage: ToggleSelection(Bundle^.At(Box^.Focused));
     cmKillMessages: KillMessage(nil);
     cmCreateMessage: CreateMessage;
     cmCopyMessages: CopyMessage(False);
     cmMoveMessages: CopyMessage(True);
     cmTransferMessage:
      begin
       msg:=New(PBundleMessage, Clone(Event.InfoPtr));

       if msg <> nil then
        begin
         Bundle^.Insert(msg);

         Bundle^.Changed:=True;
        end;

       ClearEvent(Event);

       Event.InfoPtr:=msg;

       Break;
      end;
     cmTransferComplete:
      Switch(Mode);
     cmCloseSingle:
      if SingleMode then
       Views.Message(Application, evCommand, cmQuit, nil)
      else
       Views.Message(@Self, evCommand, cmClose, nil);
    else
     Break;
    end;

    ClearEvent(Event);
   until True;

  inherited HandleEvent(Event);
 end;

function TBundleWindow.Valid(Command: XWord): Boolean;
 begin
  if (Command = cmQuit) or (Command = cmClose) then
   Valid:=inherited Valid(Command) and CanClose
  else
   Valid:=inherited Valid(Command);
 end;

procedure TBundleWindow.SetState(AState: XWord; Enable: Boolean);
 begin
  if AState = sfFocused then
   begin
    UpdateCommandSet;

    if Enable then
     SetPrefix
    else
     Views.Message(Application, evCommand, cmSetPrefix, nil);
   end;

  inherited SetState(AState, Enable);
 end;

destructor TBundleWindow.Done;
 begin
  inherited Done;

  Selected^.DeleteAll;

  Dispose(Selected, Done);

  Dispose(Bundle, Done);

  Dec(OpenedBundles);

  Views.Message(Application, evCommand, cmCheckSingleMode, nil);
 end;

{ private methods }

procedure TBundleWindow.Switch(AMode: TBundleSwitch);
 var
  R: TRect;
  P: PChar;
  F: Integer;
 begin
  if AMode = bsEditMessageHeaderBack then
   begin
    AMode:=SavedMode;

    SetMessage(Message, True);
   end;

  if not ValidSwitch(AMode) then
   Exit;

  Lock;

  if Viewer <> nil then
   begin
    Dispose(Viewer, Done);

    Viewer:=nil;
   end;

  if Editor <> nil then
   begin
    Dispose(Editor, Done);

    Dispose(Indicator, Done);

    Editor:=nil;

    HScrollBar^.SetState(sfVisible, False);

    SetMessage(Message, True);
   end;

  case AMode of
   bsList:
    begin
     Box^.SetState(sfVisible, True);

     Box^.Options:=Box^.Options or ofSelectable;

     Box^.VScrollBar:=ScrollBar;

     Box^.Select;

     F:=Box^.Focused;

     Box^.SetRange(Bundle^.Count);

     if F > Bundle^.Count - 1 then
      F:=Bundle^.Count - 1;

     if F < 0 then
      F:=0;

     Box^.FocusItem(F);

     Box^.DrawView;

     HScrollBar^.SetState(sfVisible, False);

     ScrollBar^.Options:=ScrollBar^.Options and not ofPostProcess;
     HScrollBar^.Options:=HScrollBar^.Options and not ofPostProcess;

     HelpCtx:=hcViewerList;
    end;
   bsViewer:
    begin
     Box^.SetState(sfVisible, False);

     Box^.Options:=Box^.Options and not ofSelectable;

     Box^.VScrollBar:=nil;

     HelpCtx:=hcViewer;

     Box^.GetBounds(R);

     ScrollBar^.Options:=ScrollBar^.Options or ofPostProcess;
     HScrollBar^.Options:=HScrollBar^.Options or ofPostProcess;

     Viewer:=New(PBundleViewer, Init(R, @Self));

     Insert(Viewer);

     EnableCommands([cmCopy]);
    end;
   bsEditor:
    begin
     HelpCtx:=hcEditor;

     R.Assign(1, Size.Y - 1, 2, Size.Y);

     Indicator:=New(PBundleIndicator, Init(R));

     Insert(Indicator);

     Box^.GetBounds(R);

     Editor:=New(PBundleEditor, Init(R, HScrollBar, ScrollBar, Indicator, BundleEditorBufferSize));

     Editor^.Options:=Editor^.Options or ofPreProcess;

     GetMem(P, Message^.MessageText^.GetSize);

     Message^.MessageText^.Seek(0);

     Message^.MessageText^.Read(P^, Message^.MessageText^.GetSize);

     Editor^.InsertText(P, Message^.MessageText^.GetSize, False);

     Editor^.Modified:=False;

     Views.Message(Editor, evCommand, cmTextStart, nil);

     FreeMem(P, Message^.MessageText^.GetSize);

     Insert(Editor);
    end;
   bsEditMessageHeader:
    begin
     SavedMode:=Mode;

     HelpCtx:=hcMessageHeaderEditor;

     { cost }

     R.Assign(DividerPos - 1, 1, Size.X - 1, 2);

     Insert(New(PBundleHeaderInputLine, Init(R, dtWord, @Message^.Cost, 6)));

     { from }

     R.Assign(8, 2, DividerPos - 1, 3);

     Insert(New(PBundleHeaderInputLine, Init(R, dtString, @Message^.MessageFrom, 255)));

     { fromaddress }

     R.Assign(DividerPos - 1, 2, DatePos - 1, 3);

     Insert(New(PBundleHeaderInputLine, Init(R, dtShortAddress, @Message^.OrigNet, 255)));

     { date }

     R.Assign(DatePos - 1, 2, Size.X - 1, 3);

     Insert(New(PBundleHeaderInputLine, Init(R, dtDateTime, @Message^.MessageDate, 20)));

     { to }

     R.Assign(8, 3, DividerPos - 1, 4);

     Insert(New(PBundleHeaderInputLine, Init(R, dtString, @Message^.MessageTo, 255)));

     { toaddress }

     R.Assign(DividerPos - 1, 3, DatePos - 1, 4);

     Insert(New(PBundleHeaderInputLine, Init(R, dtShortAddress, @Message^.DestNet, 255)));

     { subject }

     R.Assign(8, 4, Size.X - 1, 5);

     Insert(New(PBundleHeaderInputLine, Init(R, dtString, @Message^.MessageSubject, 255)));

     { area name }

     DisposeStr(Area^.Text);

     Area^.Text:=NewStr(' Area: ');

     Area^.GrowTo(Length(Area^.Text^), 1);

     Area^.GetBounds(R);

     R.A.X:=R.B.X - 1;
     R.B.X:=Size.X - 2;

     Insert(New(PBundleHeaderInputLine, Init(R, dtAreaName, @Message^.MessageArea, 255)));

     { flags }

     R.Assign(1, 6, Size.X - 1, 8);

     Insert(New(PBundleHeaderAttributes, Init(R, @Message^.Attribute)));

     SelectNext(False);
     SelectNext(False);
    end;
  end;

  Mode:=AMode;

  Frame^.Draw;

  UpdateCommandSet;

  Unlock;
 end;

function TBundleWindow.ValidSwitch(const AMode: TBundleSwitch): Boolean;
 begin
  case AMode of
   bsEditor:
    if OutOfMemory then
     begin
      ValidSwitch:=False;

      MessageBox(^C'There is not enough memory to startup editor.', nil, mfError or mfCancelButton);
     end
    else
     if Message^.MessageText^.GetSize > BundleEditorBufferSize then
      ValidSwitch:=MessageBox(^C'PKTV could only edit messages up to ' + Long2Str(BundleEditorBufferSize) + ' bytes.', nil,
       mfError or mfCancelButton) = cmOk
     else
      ValidSwitch:=True;
  else
   ValidSwitch:=True;
  end;
 end;

procedure TBundleWindow.ListFocused;
 begin
  SetMessage(Bundle^.At(Box^.Focused), False);
 end;

procedure TBundleWindow.SetMessage(const AMessage: PBundleMessage; const Force: Boolean);
 var
  vmb: PVirtualMessageBase;
 begin
  if (not Force) and (Message = AMessage) then
   Exit;

  Message:=AMessage;

  UpdateCommandSet;

  if Message <> nil then
   begin
    vmb:=New(PVirtualMessageBase, Init(Message^.MessageText));

    ClearAddress(Message^.MessageFromAddress);
    ClearAddress(Message^.MessageToAddress);

    vmb^.GetFromAndToAddress(Message^.MessageFromAddress, Message^.MessageToAddress);

    Dispose(vmb, Done);

    DisposeStr(Area^.Text);

    Area^.Text:=NewStr(' ' + Message^.GetMessageArea + ' ');

    Area^.GrowTo(Length(Area^.Text^), 1);
   end
  else
   Area^.GrowTo(0, 1);

  Header^.DrawView;
 end;

procedure TBundleWindow.Seek(const ANumber: Longint);
 var
  AMessage: PBundleMessage;
 begin
  if (ANumber < 0) or (ANumber > Bundle^.Count - 1) or (ANumber = Bundle^.IndexOf(Message)) then Exit;

  AMessage:=Bundle^.At(ANumber);

  Lock;

  SetMessage(AMessage, True);

  Box^.FocusItem(Bundle^.IndexOf(Message));

  Viewer^.Reload;

  Viewer^.ScrollTo(0, 0);

  Unlock;
 end;

procedure TBundleWindow.ExitEditor(const Save: Boolean);
 begin
  case Save of
   False:
    if Editor^.Modified then
     case MessageBox(^C'Do you wish to save changes?', nil, mfYesButton or mfNoButton or mfCancelButton or mfConfirmation) of
      cmYes:
       begin
        Editor^.SaveChanges;

        Bundle^.Changed:=True;

        Switch(bsViewer);
       end;
      cmNo:
       Switch(bsViewer);
     end
    else
     Switch(bsViewer);
   True:
    begin
     Editor^.SaveChanges;

     Bundle^.Changed:=True;

     Switch(bsViewer);
    end;
  end;
 end;

procedure TBundleWindow.ExitMessageHeaderEditor(const Save: Boolean);
 var
  View: PView;
 begin
  if Save and (Views.Message(@Self, evBroadcast, cmMessageHeaderCheckValidity, nil) <> nil) then
   Exit;

  Lock;

  repeat
   View:=Views.Message(@Self, evBroadcast, cmMessageHeaderRespondMe, nil);

   if View <> nil then
    begin
     if Save then
      Views.Message(View, evCommand, cmMessageHeaderStore, nil);

     Dispose(View, Done);
    end;
  until View = nil;

  Unlock;

  if Save then
   Bundle^.Changed:=True;

  Switch(bsEditMessageHeaderBack);
 end;

function TBundleWindow.CanClose: Boolean;
 var
  Can: Boolean;
 begin
  Can:=True;

  if Mode = bsEditor then
   begin
    ExitEditor(False);

    Can:=Mode = bsViewer;
   end;

  if Mode = bsEditMessageHeader then
   begin
    ExitMessageHeaderEditor(False);

    Can:=Mode <> bsEditMessageHeader;
   end;

  if Can and Bundle^.Changed then
   Can:=SaveBundle(True);

  CanClose:=Can;
 end;

function TBundleWindow.SaveBundle(const Cancel: Boolean): Boolean;
 var
  Saved: PView;
  S: String;
 begin
  if not Bundle^.Changed then
   begin
    SaveBundle:=True;

    Exit;
   end;

  if Cancel then
   begin
    Saved:=Desktop^.Current;

    Select;

    case MessageBox(^C'Do you wish to apply changes to ' + JustFileName(Bundle^.FName) + '?', nil,
     mfConfirmation or mfYesButton or mfNoButton or mfCancelButton) of
     cmYes:
      begin
       if not Bundle^.Save(S) then
        MessageBox(^C + S, nil, mfError or mfCancelButton)
       else
        Switch(Mode);

       SaveBundle:=True;
      end;
     cmNo:
      SaveBundle:=True;
    else
     SaveBundle:=False;
    end;

    if Saved <> nil then
     Saved^.Select;
   end
  else
   if MessageBox(^C'Do you wish to apply changes?', nil, mfConfirmation or mfYesButton or mfNoButton) = cmYes then
    if not Bundle^.Save(S) then
     MessageBox(^C + S, nil, mfError or mfCancelButton)
    else
     Switch(Mode);
 end;

procedure TBundleWindow.ToggleSelection(const Item: Pointer);
 var
  Event: TEvent;
 begin
  if Item = nil then
   Exit;

  if Selected^.IndexOf(Item) = -1 then
   Selected^.Insert(Item)
  else
   Selected^.Delete(Item);

  Event.What:=evKeyDown;
  Event.KeyCode:=kbDown;

  HandleEvent(Event);
 end;

procedure TBundleWindow.KillMessage(const What: PBundleMessage);
 procedure DoKillMessage(const AWhat: PBundleMessage);
  begin
   if AWhat <> nil then
    KillMessage(AWhat);
  end;
 begin
  if What = nil then
   begin
    if (Selected^.Count = 0) and (Bundle^.At(Box^.Focused) <> nil) then
     if MessageBox(^C'Do you wish to kill this message?', nil, mfYesButton or mfNoButton or mfConfirmation) = cmYes then
      Selected^.Insert(Bundle^.At(Box^.Focused))
     else
      Exit
    else
     if MessageBox(^C'Do you wish to kill ' + Long2StrFmt(Selected^.Count) + ' message(s)?', nil,
      mfYesButton or mfNoButton or mfConfirmation) <> cmYes then
       Exit;

    Lock;

    Selected^.ForEach(@DoKillMessage);

    Selected^.DeleteAll;

    Switch(Mode);

    Unlock;
   end
  else
   begin
    Bundle^.Delete(What);

    Bundle^.Changed:=True;

    Switch(Mode);

    Dispose(What, Done);
   end;
 end;

procedure TBundleWindow.CreateMessage;
 var
  msg: PBundleMessage;
 begin
  msg:=New(PBundleMessage, Init);

  Bundle^.Insert(msg);

  Bundle^.Changed:=True;

  Switch(Mode);

  Box^.FocusItem(Bundle^.IndexOf(msg));
 end;

procedure TBundleWindow.CopyMessage(const Move: Boolean);
 var
  BundleWindow: PBundleWindow;
  ASelected: PCollection;
  S: String;
 function Transfer(const Message: PBundleMessage): Boolean;
  begin
   if Views.Message(BundleWindow, evCommand, cmTransferMessage, Message) = nil then
    begin
     Transfer:=True;

     ASelected^.Insert(Message);
    end
   else
    begin
     Transfer:=False;

     if Move then
      Bundle^.Free(Message);
    end;
  end;
 begin
  if Move then
   S:='move'
  else
   S:='copy';

  if Selected^.Count = 0 then
   S:=S + ' this message'
  else
   S:=S + ' ' + Long2Str(Selected^.Count) + ' message(s)';

  if MessageBox(^C + 'Do you wish to ' + S + '?', nil,
   mfYesButton or mfNoButton or mfConfirmation) <> cmYes then
    Exit;

  if not ChooseBundleWindow(BundleWindow) then
   Exit;

  if Selected^.Count = 0 then
   Selected^.Insert(Bundle^.At(Box^.Focused));

  ASelected:=New(PCollection, Init($10, $10));

  Selected^.ForEach(@Transfer);

  Selected^.DeleteAll;

  Dispose(Selected, Done);

  Selected:=ASelected;

  Bundle^.Changed:=True;

  Switch(Mode);

  Views.Message(BundleWindow, evCommand, cmTransferComplete, nil);
 end;

function TBundleWindow.ChooseBundleWindow(var BundleWindow: PBundleWindow): Boolean;
 var
  R: TRect;
  Dialog: PChooseBundleWindow;
 begin
  Dialog:=New(PChooseBundleWindow, Init(@Self));

  if Dialog <> nil then
   begin
    if Desktop^.ExecView(Dialog) = cmOk then
     begin
      BundleWindow:=Dialog^.List^.At(Dialog^.Box^.Focused);

      ChooseBundleWindow:=True;
     end
    else
     ChooseBundleWindow:=False;

    Dispose(Dialog, Done);
   end
  else
   ChooseBundleWindow:=False;
 end;

procedure TBundleWindow.UpdateCommandSet;
 var
  CopyMove: Boolean;
 begin
  if Bundle^.Changed then
   EnableCommands([cmSaveBundle])
  else
   DisableCommands([cmSaveBundle]);

  if Bundle^.Count = 0 then
   DisableCommands([cmKillMessages])
  else
   EnableCommands([cmKillMessages]);

  CopyMove:=Bundle^.Count <> 0;

  if Message = nil then
   DisableCommands([cmSwitchViewer])
  else
   EnableCommands([cmSwitchViewer]);

  if OutOfMemory then
   CopyMove:=False;

  if OutOfMemory then
   DisableCommands([cmCreateMessage])
  else
   EnableCommands([cmCreateMessage]);

  if CopyMove then
   EnableCommands([cmMoveMessages, cmCopyMessages])
  else
   DisableCommands([cmMoveMessages, cmCopyMessages]);
 end;

procedure TBundleWindow.SetPrefix;
 var
  S: String;
  Address: TAddress;
 begin
  Bundle^.Packet^.GetFromAddress(Address);

  S:=AddressToStrEx(Address) + '  ';

  Bundle^.Packet^.GetToAddress(Address);

  S:=S + AddressToStrEx(Address);

  Views.Message(Application, evCommand, cmSetPrefix, NewStr(S))
 end;

end.
