unit PKTVutil;

interface
uses
     App,
     Views,
     Dialogs,

     PKTVcore,
     PKTVhelp,

     Drivers,
     Objects,

     Wizard;

const
 CChart = #$B0#$B1#$B2#$B3#$B4#$B5;
 CChartInterior = #$04;
 CChartIndicator = #$05#$06;

type
 PChartInterior = ^TChartInterior;
 TChartInterior = object(TView)
  constructor Init(R: TRect);
  function GetPalette: PPalette; virtual;
  procedure Draw; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  procedure UpdateCursor;
 end;

 PChartIndicator = ^TChartIndicator;
 TChartIndicator = object(TView)
  constructor Init(var R: TRect);
  function GetPalette: PPalette; virtual;
  procedure Draw; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
 end;

 PChart = ^TChart;
 TChart = object(TDialog)
  constructor Init;
  function GetPalette: PPalette; virtual;
 end;

 POptionsDialog = ^TOptionsDialog;
 TOptionsDialog = object(TDialog)
  Boxes: PCheckBoxes;

  constructor Init;
  procedure EndModal(Command: XWord); virtual;
 end;

 PWindowBox = ^TWindowBox;
 TWindowBox = object(TListBox)
  function GetText(Item: xInteger; MaxLen: xInteger): String; virtual;
 end;

 PWindowList = ^TWindowList;
 TWindowList = object(TDialog)
  Box: PWindowBox;
  List: PCollection;

  constructor Init;
  destructor Done; virtual;
  procedure EndModal(Command: xWord); virtual;
 end;

function ASCIIChart(var Ch: Char): Boolean;

implementation
const
 LastChar: Byte = 1;

{ TChartInterior }

constructor TChartInterior.Init;
 begin
  inherited Init(R);

  Options:=Options or ofSelectable or ofFramed;

  ShowCursor;

  SetState(sfCursorIns, True);

  UpdateCursor;

  HelpCtx:=hcASCIIChart;
 end;

function TChartInterior.GetPalette: PPalette;
 const
  S: String[Length(CChartInterior)] = CChartInterior;
 begin
  GetPalette:=@S;
 end;

procedure TChartInterior.Draw;
 var
  K, L: Integer;
  S: String;
  B: TDrawBuffer;
 begin
  S[0]:=#32;

  for K:=0 to 7 do
   begin
    for L:=0 to 31 do
     S[L + 1]:=Char(L + K * 32);

    MoveStr(B, S, $70);

    WriteBuf(0, K, Size.X, 1, B);
   end;
 end;

procedure TChartInterior.HandleEvent;
 var
  B: Word;
 begin
  if Event.What = evMouseDown then
   begin
    repeat
     if MouseInView(Event.Where) then
      begin
       MakeLocal(Event.Where, Event.Where);

       LastChar:=Event.Where.Y * $20 + Event.Where.X;

       UpdateCursor;

       Message(Owner, evBroadcast, cmChartUpdate, nil);
      end;
    until not MouseEvent(Event, evMouseMove);

    ClearEvent(Event);
   end;

  if Event.What = evKeyDown then
   begin
    case Event.KeyCode of
     kbLeft: if (LastChar <> $00) and (LastChar div $20 = (LastChar - 1) div $20) then Dec(LastChar);
     kbRight: if (LastChar <> $FF) and (LastChar div $20 = (LastChar + 1) div $20) then Inc(LastChar);
     kbUp, kbPgUp: if LastChar >= $20 then Dec(LastChar, $20);
     kbDown, kbPgDn: if LastChar <= $DF then Inc(LastChar, $20);
     kbHome: LastChar:=$00;
     kbEnd: LastChar:=$FF;
     kbEnter: EndModal(cmOk);
    else
     if (Event.CharCode <> #0) and (Event.CharCode <> #27) then
      LastChar:=Byte(Event.CharCode)
     else
      begin
       inherited HandleEvent(Event);

       Exit;
      end;
    end;

    UpdateCursor;

    Message(Owner, evBroadcast, cmChartUpdate, nil);

    ClearEvent(Event);
   end;

  inherited HandleEvent(Event);
 end;

procedure TChartInterior.UpdateCursor;
 begin
  SetCursor(LastChar mod $20, LastChar div $20);

  Draw;
 end;

{ TChartIndicator }

constructor TChartIndicator.Init(var R: TRect);
 begin
  inherited Init(R);

  EventMask:=EventMask or evBroadcast;
 end;

function TChartIndicator.GetPalette: PPalette;
 const
  S: String[Length(CChartIndicator)] = CChartIndicator;
 begin
  GetPalette:=@S;
 end;

procedure TChartIndicator.Draw;
 var
  B: TDrawBuffer;
  S: String;
 begin
  S:=' Char: _, Decimal: ___, Hex: __ ';

  MoveStr(B, S, GetColor(1));

  MoveStr(B[7], Chr(LastChar), GetColor(2));

  MoveStr(B[19], LeftPad(Long2Str(LastChar), 3), GetColor(2));

  MoveStr(B[29], HexB(LastChar), GetColor(2));

  WriteLine(0, 0, Size.X, Size.Y, B);
 end;

procedure TChartIndicator.HandleEvent(var Event: TEvent);
 begin
  if (Event.What = evBroadcast) and (Event.Command = cmChartUpdate) then
   DrawView;

  inherited HandleEvent(Event);
 end;

{ TChart }

constructor TChart.Init;
 var
  R: TRect;
 begin
  R.Assign(0, 0, 34, 12);

  inherited Init(R, 'ASCII chart');

  R.Assign(1, 1, Size.X - 1, 9);

  Insert(New(PChartInterior, Init(R)));

  R.Assign(1, 10, Size.X - 1, 11);

  Insert(New(PChartIndicator, Init(R)));

  Options:=Options or ofCentered;
 end;

function TChart.GetPalette: PPalette;
 const
  S: String[Length(CChart)] = CChart;
 begin
  GetPalette:=@S;
 end;

{ TOptionsDialog }

constructor TOptionsDialog.Init;
 var
  R: TRect;
 begin
  R.Assign(0, 0, 50, 8);

  inherited Init(R, 'Options');

  Options:=Options or ofCentered;

  HelpCtx:=hcOptions;

  R.Assign(2, 2, Size.X - 2, Size.Y - 1);

  Boxes:=New(PCheckBoxes, Init(R,
      NewSItem('autozoom new windows',
      NewSItem('show kludges in viewer',
      NewSItem('show hellcome if started without packets',
      NewSItem('show messages',
      NewSItem('quit by Esc when opened only one packet',
      nil)))))));

  if Settings.AutoZoom then Boxes^.Press(0);
  if Settings.Kludges then Boxes^.Press(1);
  if Settings.Brief then Boxes^.Press(2);
  if Settings.Messages then Boxes^.Press(3);
  if Settings.UseSingle then Boxes^.Press(4);

  Insert(Boxes);

  R.Assign (1, 1, Size.X - 1, 2);

  Insert(New(PLabel, Init(R, '~O~ptions', Boxes)));
 end;

procedure TOptionsDialog.EndModal(Command: XWord);
 begin
  if Command = cmOk then
   begin
    Settings.AutoZoom:=Boxes^.Mark(0);
    Settings.Kludges:=Boxes^.Mark(1);
    Settings.Brief:=Boxes^.Mark(2);
    Settings.Messages:=Boxes^.Mark(3);
    Settings.UseSingle:=Boxes^.Mark(4);

    Message(Application, evCommand, cmApplyOptions, nil);

    Message(Application, evCommand, cmStoreOptions, nil);
   end;

  inherited EndModal(Command);
 end;

{ TWindowBox }

function TWindowBox.GetText(Item: xInteger; MaxLen: xInteger): String;
 var
  V: PWindow;
 begin
  V:=List^.At(Item);

  if V = nil then
   GetText:=''
  else
   GetText:=V^.GetTitle(MaxLen);
 end;

{ TWindowList }

constructor TWindowList.Init;
 var
  Bounds: TRect;
 procedure Enumerate(const View: PView); far;
  begin
   if (View <> PView(Desktop^.Background)) and View^.GetState(sfVisible) then
    List^.Insert(View);
  end;
 begin
  Bounds.Assign(0, 0, 60, 16);

  inherited Init(Bounds, 'Window list');

  List:=New(PCollection, Init($10, $10));

  Desktop^.ForEach(@Enumerate);

  Bounds.Assign(1, 2, Size.X - 1, Size.Y - 1);

  Box:=New(PWindowBox, Init(Bounds, 1, StandardScrollBar(sbVertical)));

  Box^.NewList(List);

  if Box^.Range > 1 then
   Box^.FocusItem(1);

  Insert(Box);

  Bounds.Assign(1, 1, Size.X - 1, 2);

  Insert(New(PLabel, Init(Bounds, '~W~indows', Box)));

  Options:=Options or ofCentered;

  HelpCtx:=hcWindowList;
 end;

procedure TWindowList.EndModal(Command: xWord);
 var
  V: PView;
 begin
  if Command = cmOk then
   begin
    V:=List^.At(Box^.Focused);

    if V <> nil then
     V^.Select;
   end;

  inherited EndModal(Command);
 end;

destructor TWindowList.Done;
 begin
  List^.DeleteAll;

  Dispose(List, Done);

  inherited Done;
 end;

{ ASCIIChart }

function ASCIIChart(var Ch: Char): Boolean;
 var
  Chart: PChart;
 begin
  Chart:=New(PChart, Init);

  ASCIIChart:=Desktop^.ExecView(Chart) = cmOk;

  Dispose(Chart, Done);

  Ch:=Chr(LastChar);
 end;

end.
