unit loveCmn;

interface
uses
     PlugSIDE,
     PlugAPI,

     jtmhlCmn;

const
 SynchronizeHeaderVersion       : Longint       = $FEDAC001; { Feda cool ;}

 SynchronizeMessageNone                         = $00000000;
 SynchronizeMessageRead                         = $00000001;
 SynchronizeMessageLastread                     = $00000002;

 SynchronizeMessageUseful                       = SynchronizeMessageRead or SynchronizeMessageLastread;

type
 PSynchronizeHeader = ^TSynchronizeHeader;
 TSynchronizeHeader = packed record
  Version: Longint;
  Blocks: Longint;
  Reserved: array[3..18] of Longint;
  Source: TAddress;
  Password: String;
 end;

 PSynchronizeBlock = ^TSynchronizeBlock;
 TSynchronizeBlock = packed record
  Area: String;
  Items: Longint;
  Reserved: array[2..16] of Longint;
 end;

 PSynchronizeItem = ^TSynchronizeItem;
 TSynchronizeItem = packed record
  UDT: Longint;
  BodyCRC32: Longint;
  Flags: Longint;
 end;

function BodyCRC32(const msg: Pointer): Longint;
procedure MakeRecord(const msg: Pointer; var Item: TSynchronizeItem);

implementation

{ BodyCRC32 }

function BodyCRC32(const msg: Pointer): Longint;
 var
  CRC32: Longint;
  msgp: Pointer;
  Line: PChar;
 begin
  msgp:=jt.msg.CreateParser(msg, False);

  jt.msg.p.SetTextPos(msgp, jt.msg.p.AfterLastKludge(msgp));

  CRC32:=-1;

  while not jt.msg.p.EndOfMessage(msgp) do
   begin
    Line:=jt.msg.p.GetStringPCharEx(msgp);

    CRC32:=PCharCRC32(Line, CRC32);

    jt.StrDispose(Line);
   end;

  BodyCRC32:=CRC32;

  jt.msg.DestroyParser(msgp);
 end;

{ MakeRecord }

procedure MakeRecord(const msg: Pointer; var Item: TSynchronizeItem);
 var
  DT: TDateTime;
 begin
  jt.msg.GetWritten(msg, DT);

  DateTimeToUnixDateTime(DT, Item.UDT);

  Item.BodyCRC32:=BodyCRC32(msg);

  if jt.msg.GetAttributes(msg) and maRead <> 0 then
   Item.Flags:=SynchronizeMessageRead
  else
   Item.Flags:=SynchronizeMessageNone;
 end;

end.
