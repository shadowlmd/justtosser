uses
     TheHelp,

     Drivers,
     Objects,
     Views,
     App,

     MsgBox,

     Wizard;

const
 CTZ = CAppColor +
       #$37#$3F#$3A#$13#$13#$30#$3E#$1E#$3F#$2F#$4E;

type
 TZ = object(TApplication)
  function GetPalette: PPalette; virtual;
  procedure GetEvent(var Event: TEvent); virtual;
  procedure Help(Context: Word); virtual;
 end;

function TZ.GetPalette: PPalette;
 const
  S: String[Length(CTZ)] = CTZ;
 begin
  GetPalette:=@S;
 end;

procedure TZ.GetEvent(var Event: TEvent);
 begin
  inherited GetEvent(Event);

  if Event.What = evKeydown then
   case Event.Keycode of
    kbF1: Help(GetHelpCtx);
    kbAltF1: Help(hcPrevious);
    kbShiftF1: Help(hcIndex);
    kbCtrlF1: Help(hcContents);
   end;
 end;

procedure TZ.Help(Context: Word);
 var
  HelpWindow: PHelpWindow;
  HelpFile: PHelpFile;
  HelpStream: PStream;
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

  if HelpWindow <> nil then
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

  Target^.GetExtent(R);

  FName:=ForceExtension(FExpand(ParamStr(0)), 'HLP');

  HelpStream:=New(PBufStream, Init(FName, stOpenRead, 2048));

  if (HelpStream = nil) or (HelpStream^.Status <> stOk) then
   begin
    Busy:=True;

    MessageBox(^C'Unable to open ' + FName + '.', nil, mfError or mfOkButton);

    Busy:=False;

    Exit;
   end;

  HelpFile:=New(PHelpFile, Init(HelpStream));

  HelpWindow:=New(PHelpWindow, Init(R, HelpFile, Context));

  if Modal then
   begin
    Target^.ExecView(HelpWindow);

    Dispose(HelpWindow, Done);
   end
  else
   Target^.Insert(HelpWindow);
 end;

var
 A: TZ;
 L: Longint;
 R: TRect;
begin
 L:=MemAvail;

 RegisterType(RHelpTopic);
 RegisterType(RHelpIndex);

 A.Init;

 desktop^.getextent(r);

 desktop^.insert(new(pwindow, init(r, 'z', 0)));

 MessageBox('z', nil, $80);
 A.Run;
 A.Done;

 writeln(l - memavail);
end.