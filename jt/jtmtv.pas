unit jtmTV;

interface
uses
     PlugAPI,
     PlugSIDE,

     Objects,
     Drivers,

     App,
     Views,
     Dialogs,

     jtmCmn,

     Wizard;

type
 PtuiDialog = ^TtuiDialog;
 TtuiDialog = object(TDialog)
  procedure SetState(AState: xWord; Enable: Boolean); virtual;
 end;

implementation

{ TtuiDialog }

procedure TtuiDialog.SetState(AState: xWord; Enable: Boolean);
 begin
  if (AState = sfFocused) and Enable then
   Message(Application, evCommand, cmSetTitle, NewStr(GetPString(Title)));

  inherited SetState(AState, Enable);

  if (Application^.Current = PView(Desktop)) and (Desktop^.Current = nil) and not Enable then
   Message(Application, evCommand, cmSetTitle, NewStr('JTM'));
 end;

end.
