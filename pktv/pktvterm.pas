unit PKTVterm;

interface
uses
     PKTVcore,
     PKTVhelp,

     App,
     Views,
     Dialogs,

     Objects,
     Drivers,

     Wizard;

const
 CMessagesWindow = #$80#$81#$82#$83#$84#$85#$86#$87;
 CMessagesBox    = #$06#$06#$07#$08#$08;

type
 PMessages = ^TMessages;
 TMessages = object(TBundleMessages)
  procedure Display(const S: String); virtual;
  procedure Popup; virtual;
 end;

 PMessagesList = ^TMessagesList;
 TMessagesList = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 end;

 PMessagesBox = ^TMessagesBox;
 TMessagesBox = object(TListViewer)
  function GetPalette: PPalette; virtual;
  function GetText(Item: XInteger; MaxLen: XInteger): String; virtual;
 end;

 PMessagesWindow = ^TMessagesWindow;
 TMessagesWindow = object(TWindow)
  Box: PMessagesBox;
  List: PMessagesList;

  constructor Init;
  function GetPalette: PPalette; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  procedure SizeLimits(var Min, Max: TPoint); virtual;
  procedure ChangeBounds(var Bounds: TRect); virtual;
  procedure SetState(AState: xWord; Enable: Boolean); virtual;
  destructor Done; virtual;
 public
  procedure Add(const S: String);
  procedure Replace(const S: String);
 end;

const
 MessagesWindow: PMessagesWindow = nil;
 Messages: PMessages = nil;

implementation

{ TMessages }

procedure TMessages.Display(const S: String);
 begin
  Message(MessagesWindow, evCommand, cmMessagesAdd, @S);
 end;

procedure TMessages.Popup;
 begin
  Message(MessagesWindow, evCommand, cmMessagesPopup, nil);
 end;

{ TMessagesList }

procedure TMessagesList.FreeItem(Item: Pointer);
 begin
  DisposeStr(Item);
 end;

{ TMessagesBox }

function TMessagesBox.GetPalette: PPalette;
 const
  S: String[Length(CMessagesBox)] = CMessagesBox;
 begin
  GetPalette:=@S;
 end;

function TMessagesBox.GetText(Item: XInteger; MaxLen: XInteger): String;
 var
  S: PString;
 begin
  if Owner = nil then
   GetText:=''
  else
   begin
    S:=PMessagesWindow(Owner)^.List^.At(Item);

    if S = nil then
     GetText:=''
    else
     GetText:=S^;
   end;
 end;

{ TMessagesWindow }

constructor TMessagesWindow.Init;
 var
  R: TRect;
 begin
  MessagesWindow:=@Self;

  Desktop^.GetExtent(R);

  R.A.Y:=R.B.Y - 5;

  inherited Init(R, 'Messages', wnNoNumber);

  HelpCtx:=hcMessages;

  Options:=Options and not ofTileable;

  List:=New(PMessagesList, Init($10, $10));

  GetExtent(R);

  R.Grow(-1, -1);

  Box:=New(PMessagesBox, Init(R, 1, StandardScrollBar(sbHorizontal or sbHandleKeyboard), StandardScrollBar(sbVertical)));

  Box^.GrowMode:=gfGrowHiX or gfGrowHiY;

  Box^.HScrollBar^.SetRange(1, 255);

  Insert(Box);

  Messages:=New(PMessages, Init);
 end;

function TMessagesWindow.GetPalette: PPalette;
 const
  S: String[Length(CMessagesWindow)] = CMessagesWindow;
 begin
  GetPalette:=@S;
 end;

procedure TMessagesWindow.HandleEvent(var Event: TEvent);
 begin
  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmClose:
      begin
       Event.Command:=cmToggleMessages;

       PutEvent(Event);

       ClearEvent(Event);
      end;
     cmMessagesAdd: Add(GetPString(Event.InfoPtr));
     cmMessagesReplace: Replace(GetPString(Event.InfoPtr));
     cmMessagesPopup:
      if Settings.Messages then
       Select
      else
       Message(Application, evCommand, cmToggleMessages, nil);
    else
     Break;
    end;

    ClearEvent(Event);
   until True;

  inherited HandleEvent(Event);
 end;

procedure TMessagesWindow.SizeLimits(var Min, Max: TPoint);
 begin
  inherited SizeLimits(Min, Max);

  Min.Y:=5;
 end;

procedure TMessagesWindow.ChangeBounds(var Bounds: TRect);
 begin
  inherited ChangeBounds(Bounds);

  Box^.TopItem:=0;

  Box^.FocusItem(Box^.Focused);

  Box^.DrawView;
 end;

procedure TMessagesWindow.SetState(AState: xWord; Enable: Boolean);
 begin
  if AState = sfFocused then
   if Enable then
    Views.Message(Application, evCommand, cmSetPrefix, NewStr('* Remote Access Network *'))
   else
    Views.Message(Application, evCommand, cmSetPrefix, nil);

  inherited SetState(AState, Enable);
 end;

destructor TMessagesWindow.Done;
 begin
  Dispose(Messages, Done);

  inherited Done;

  Dispose(List, Done);

  MessagesWindow:=nil;
 end;

{ public methods }

procedure TMessagesWindow.Add(const S: String);
 begin
  if (S = '') and (List^.Count = 0) then
   Exit;

  while ((List^.Count > 512) and (List^.Count > 0)) or (MaxAvail < 64 * 1024) do
   List^.AtFree(0);

  List^.Insert(NewStr(S));

  Box^.SetRange(List^.Count);

  Box^.FocusItem(List^.Count - 1);

  Box^.DrawView;
 end;

procedure TMessagesWindow.Replace(const S: String);
 var
  Prefix, Suffix: String;
 begin
  Prefix:=Copy(S, 1, Pos('|', S) - 1);
  Suffix:=Copy(S, Pos('|', S) + 1, 255);

  if Copy(GetPString(List^.At(List^.Count - 1)), 1, Length(Prefix)) = Prefix then
   begin
    List^.AtFree(List^.Count - 1);

    Add(Suffix);
   end
  else
   Add(Suffix);
 end;

end.
