unit Scroller;
{&Use32+}

{
 DN/W32's TScrollerEx object

 (q) by sergey korowkin aka sk // [rAN], 1999-2000.
 (q) by tatyana medvedeva aka tm // [ice-lock NPD2000], 2000.
}

interface
uses
     Views,
     Objects,
     Drivers,

     Wizard;

type
  PScrollerEx = ^TScrollerEx;
  TScrollerEx = object(TView)
   HScrollBar: PScrollBar;
   VScrollBar: PScrollBar;
   CurPos, Delta, Limit, SelStart, SelEnd: TPoint;
   SomeSelected: Boolean;
   SelectCount: Integer;
   constructor Init(var Bounds: TRect; AHScrollBar, AVScrollBar: PScrollBar);
   constructor Load(var S: TStream);
   procedure ChangeBounds(var Bounds: TRect); virtual;
   function GetPalette: PPalette; virtual;
   procedure HandleEvent(var Event: TEvent); virtual;
   procedure ScrollTo(X, Y: Integer);
   procedure SetCursor(X, Y: Integer); virtual;
   procedure SetLimit(X, Y: Integer);
   procedure SetState(AState: XWord; Enable: Boolean); virtual;
   procedure Store(var S: TStream);
   procedure SelectAll(const All: Boolean); virtual;
   function QueryHintLine: Integer; virtual;
  public
   procedure DoubleClick(const X, Y: Integer); virtual;
   function GetLineLength(const Y: Integer): Integer; virtual;
   function GetLine(const Y: Integer): String; virtual;
   procedure CursorChanged; virtual;
  private
   Busy: Boolean;
   procedure CorrectPoint(var Point: TPoint);
  end;

function ComparePoints(const A, B: TPoint): Integer;

implementation

{ ComparePoints }

function ComparePoints(const A, B: TPoint): Integer;
 begin
  if A.Y > B.Y then
   ComparePoints:=1
  else
   if A.Y < B.Y then
    ComparePoints:=-1
   else
    if A.X > B.X then
     ComparePoints:=1
    else
     if A.X < B.X then
      ComparePoints:=-1
     else
      ComparePoints:=0;
 end;

{ TScrollerEx }

constructor TScrollerEx.Init(var Bounds: TRect; AHScrollBar, AVScrollBar: PScrollBar);
 begin
  inherited Init(Bounds);

  Options:=Options or ofSelectable;

  EventMask:=EventMask or evBroadcast;

  HScrollBar:=AHScrollBar;
  VScrollBar:=AVScrollBar;

  ShowCursor;

  SelectCount:=0;
 end;

constructor TScrollerEx.Load(var S: TStream);
 begin
  TView.Load(S);

  GetPeerViewPtr(S, HScrollBar);
  GetPeerViewPtr(S, VScrollBar);

  S.Read(Delta, SizeOf(Delta));
  S.Read(CurPos, SizeOf(CurPos));
  S.Read(Limit, SizeOf(Limit));
 end;

procedure TScrollerEx.ChangeBounds(var Bounds: TRect);
 begin
  SetBounds(Bounds);

  SetLimit(Limit.X, Limit.Y);

  DrawView;
 end;

function TScrollerEx.GetPalette: PPalette;
 const
  S: String[Length(CScroller)] = CScroller;
 begin
  GetPalette:=@S;
 end;

procedure TScrollerEx.HandleEvent(var Event: TEvent);
 var
  Mouse, Anchor: TPoint;
  CurP: TPoint;
  ExtendBlock: Boolean;
 procedure AdjustSelectBlock;
  begin
   if ComparePoints(CurP, Anchor) = -1 then
    begin
     SelStart:=CurP;
     SelEnd:=Anchor;
    end
   else
    begin
     SelStart:=Anchor;
     SelEnd:=CurP;
    end;

   SomeSelected:=ComparePoints(SelStart, SelEnd) <> 0;

   Inc(SelectCount);

   SetCursor(CurP.X, CurP.Y);
  end;
 begin
  if Event.What = evMouseDown then
   begin
    MakeLocal(Event.Where, Mouse);

    Anchor.X:=Delta.X + Mouse.X;
    Anchor.Y:=Delta.Y + Mouse.Y;

    CorrectPoint(Anchor);

    repeat
     MakeLocal(Event.Where, Mouse);

     if Event.Double then
      Break;

     CurP.X:=Delta.X + Mouse.X;
     CurP.Y:=Delta.Y + Mouse.Y;

     CorrectPoint(CurP);

     AdjustSelectBlock;
    until not MouseEvent(Event, evMouseMove or evMouseAuto);

    if Event.Double then
     DoubleClick(Mouse.X, Mouse.Y);

    ClearEvent(Event);
   end;

  if Event.What = evKeyDown then
   repeat
    CurP:=CurPos;

    if GetShiftState and (kbLeftShift or kbRightShift) > 0 then
     begin
      if ComparePoints(CurPos, SelEnd) = 0 then
       Anchor:=SelStart
      else
       Anchor:=SelEnd;

      ExtendBlock:=True;
     end
    else
     ExtendBlock:=False;

    case Event.KeyCode of
     kbLeft      : Dec(CurP.X);
     kbRight     : Inc(CurP.X);
     kbUp        : Dec(CurP.Y);
     kbDown      : Inc(CurP.Y);
     kbPgUp      : Dec(CurP.Y, Size.Y - 1);
     kbPgDn      : Inc(CurP.Y, Size.Y - 1);
     kbHome      : CurP.X:=0;
     kbEnd       : CurP.X:=GetLineLength(CurPos.Y);
     kbCtrlPgUp  : CurP.Y:=0;
     kbCtrlPgDn  : CurP.Y:=Limit.Y;
     kbCtrlA:
      begin
       SelectAll(True);

       ClearEvent(Event);

       Exit;
      end;
     kbCtrlLeft:
      begin
       ScrollTo(Delta.X - 1, Delta.Y);

       ClearEvent(Event);

       Exit;
      end;
     kbCtrlRight:
      begin
       ScrollTo(Delta.X + 1, Delta.Y);

       ClearEvent(Event);

       Exit;
      end;
     {$IFDEF VIRTUALPASCAL}
     kbCtrlUp:
      begin
       ScrollTo(Delta.X, Delta.Y - 1);

       ClearEvent(Event);

       Exit;
      end;
     kbCtrlDown:
      begin
       ScrollTo(Delta.X, Delta.Y + 1);

       ClearEvent(Event);

       Exit;
      end;
     {$ENDIF}
    else
     Break;
    end;

    CorrectPoint(CurP);

    if ExtendBlock then
     AdjustSelectBlock
    else
     begin
      SelStart:=CurP;
      SelEnd:=CurP;

      SomeSelected:=False;

      SetCursor(CurP.X, CurP.Y);
     end;

    ClearEvent(Event);
   until True;

  inherited HandleEvent(Event);

  if (Event.What = evBroadcast) and (Event.Command = cmScrollBarChanged) and ((Event.InfoPtr = HScrollBar) or
     (Event.InfoPtr = VScrollBar)) and not Busy then
   SetCursor(HScrollBar^.Value, VScrollBar^.Value);
 end;

procedure TScrollerEx.ScrollTo(X, Y: Integer);
 begin
  if X > Limit.X - Size.X + 1 then X:=Limit.X - Size.X + 1;
  if Y > Limit.Y - Size.Y + 1 then Y:=Limit.Y - Size.Y + 1;

  if X < 0 then X:=0;
  if Y < 0 then Y:=0;

  Delta.X:=X;
  Delta.Y:=Y;

  if CurPos.X < X then CurPos.X:=X;
  if CurPos.Y < Y then CurPos.Y:=Y;
  if CurPos.X > X + Size.X - 1 then CurPos.X:=X + Size.X - 1;
  if CurPos.Y > Y + Size.Y - 1 then CurPos.Y:=Y + Size.Y - 1;

  SetCursor(CurPos.X, CurPos.Y);

  DrawView;
 end;

procedure TScrollerEx.SetCursor(X, Y: Integer);
 begin
  Busy:=True;

  if X < 0 then
   X:=0;

  if Y < 0 then
   Y:=0;

  if X > Limit.X then
   X:=Limit.X;

  if Y > Limit.Y then
   Y:=Limit.Y;

  CurPos.X:=X;
  CurPos.Y:=Y;

  if CurPos.X > Delta.X + Size.X - 1 then Delta.X:=CurPos.X - Size.X + 1;
  if CurPos.Y > Delta.Y + Size.Y - 1 then Delta.Y:=CurPos.Y - Size.Y + 1;
  if CurPos.X < Delta.X then Delta.X:=CurPos.X;
  if CurPos.Y < Delta.Y then Delta.Y:=CurPos.Y;

  HScrollBar^.SetValue(CurPos.X);
  VScrollBar^.SetValue(CurPos.Y);

  if SelectCount = 0 then
   begin
    SelStart:=CurPos;
    SelEnd:=CurPos;

    SomeSelected:=False;
   end
  else
   Dec(SelectCount);

  inherited SetCursor(CurPos.X - Delta.X, CurPos.Y - Delta.Y);

  DrawView;

  CursorChanged;

  Busy:=False;
 end;

procedure TScrollerEx.SetLimit(X, Y: Integer);
 begin
  Limit.X:=X;
  Limit.Y:=Y;

  if HScrollBar <> nil then
   HScrollBar^.SetParams(HScrollBar^.Value, 0, X, Size.X - 1, HScrollBar^.ArStep);

  if VScrollBar <> nil then
   VScrollBar^.SetParams(VScrollBar^.Value, 0, Y, Size.Y - 1, VScrollBar^.ArStep);

  DrawView;
 end;

procedure TScrollerEx.SetState(AState: XWord; Enable: Boolean);
 procedure ShowSBar(SBar: PScrollBar);
  begin
   if (SBar <> nil) then
    if GetState(sfActive + sfSelected) then
     SBar^.Show
    else
     SBar^.Hide;
  end;
 begin
  TView.SetState(AState, Enable);

  if AState and (sfActive + sfSelected) <> 0 then
   begin
    ShowSBar(HScrollBar);
    ShowSBar(VScrollBar);
   end;
 end;

procedure TScrollerEx.Store(var S: TStream);
 begin
  TView.Store(S);

  PutPeerViewPtr(S, HScrollBar);
  PutPeerViewPtr(S, VScrollBar);

  S.Write(Delta, SizeOf(Delta));
  S.Write(CurPos, SizeOf(CurPos));
  S.Write(Limit, SizeOf(Limit));
 end;

procedure TScrollerEx.SelectAll(const All: Boolean);
 begin
  case All of
   False:
    begin
     SelectCount:=0;

     SetCursor(CurPos.X, CurPos.Y);
    end;
   True:
    begin
     SelectCount:=1;

     SetCursor(GetLineLength(Limit.Y), Limit.Y);

     SomeSelected:=True;

     SelStart.X:=0;
     SelStart.Y:=0;

     SelEnd:=CurPos;
    end;
  end;

  DrawView;
 end;

function TScrollerEx.QueryHintLine: Integer;
 begin
  if CurPos.Y - Delta.Y > Size.Y div 2 then
   QueryHintLine:=0
  else
   QueryHintLine:=Size.Y - 1;
 end;

{ public methods }

procedure TScrollerEx.DoubleClick(const X, Y: Integer);
 begin
 end;

function TScrollerEx.GetLineLength(const Y: Integer): Integer;
 begin
  Abstract;
 end;

function TScrollerEx.GetLine(const Y: Integer): String;
 begin
  Abstract;
 end;

procedure TScrollerEx.CursorChanged;
 begin
 end;

{ private methods }

procedure TScrollerEx.CorrectPoint(var Point: TPoint);
 begin
  if Point.X < 0 then
   Point.X:=0;

  if Point.Y < 0 then
   Point.Y:=0;

  if Point.X > Limit.X then
   Point.X:=Limit.X;

  if Point.Y > Limit.Y then
   Point.Y:=Limit.Y;
 end;

end.
