unit TossTB;

interface
uses
     PlugAPI,
     PlugSIDE,

     jtMHLcmn,

     Wizard;

function TossToBase(const msg, Area: Pointer; var rc: String): Boolean;

implementation

{ TossToBase }

function TossToBase(const msg, Area: Pointer; var rc: String): Boolean;
 var
  Format: TAreaFormat;
  mb: Pointer;
 begin
  jt.area.GetFormat(Area, Format);

  if Format.Format = afPassthrough then
   begin
    TossToBase:=True;

    Exit;
   end;

  if not jt.area.Lock(Area, mb, rc) then
   begin
    TossToBase:=False;

    Exit;
   end;

  TossToBase:=jt.mb.Add(mb, msg, rc, mfNone);

  jt.area.Unlock(Area, mb);
 end;

end.
