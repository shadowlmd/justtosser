unit mb;

interface
uses
     mbAPI,

     Objects,

     Wizard;

type
 PMessageBaseInterfaces = ^TMessageBaseInterfaces;
 TMessageBaseInterfaces = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 public
  function SeekByName(const Name: String; var id: Longint): PMessageBaseInterface;
 end;

const
 mbis: PMessageBaseInterfaces = nil;

procedure mbInit;
procedure mbDone;

procedure mbRegister(const mbi: PMessageBaseInterface);

implementation
uses
     mbpt;

{ TMessageBaseInterfaces }

procedure TMessageBaseInterfaces.FreeItem(Item: Pointer);
 begin
 end;

{ public methods }

function TMessageBaseInterfaces.SeekByName(const Name: String; var id: Longint): PMessageBaseInterface;
 function Perform(const mbi: PMessageBaseInterface): Boolean; far;
  begin
   Inc(id);

   Perform:=(mbi^.Name^ = Name) or (mbi^.FullNameUp^ = Name) or (mbi^.ShortNameUp^ = Name);
  end;
 begin
  id:=-1;

  SeekByName:=FirstThat(@Perform);
 end;

{ mbInit }

procedure mbInit;
 begin
  mbis:=New(PMessageBaseInterfaces, Init($10, $10));

  mbis^.Insert(@PassthroughMessageBaseInterface);
 end;

{ mbDone }

procedure mbDone;
 begin
  Dispose(mbis, Done);
 end;

{ mbRegister }

procedure mbRegister(const mbi: PMessageBaseInterface);
 begin
  mbi^.id:=mbis^.Count;

  mbis^.Insert(mbi);
 end;

end.