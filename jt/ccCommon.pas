unit ccCommon;

interface

const
 tfOpen = $0001;
 tfCreate = $0002;
 tfAppend = $0004;

type
 PText = ^Text;

 PSearchRec = ^SearchRec;
 SearchRec = record
  Handle: Longint;
  Filler1: Longint;
  Attr: Byte;
  Time: Longint;
  Size: Longint;
  Name: ShortString;
  Filler2: array[0..3] of Char;
{$IFDEF WIN32}
  Filler3: array[0..321] of Char;
{$ENDIF}
{$IFDEF DPMI32}
  Private_data: array[1..sizeof(TOSSearchRec)-4-4-1-4-4-256-4] of Byte;
{$ENDIF}
{$IFDEF LINUX}
  Pattern: ShortString;
  FileMode: LongInt;
  Directory: ShortString;
{$ENDIF}
 end;

implementation

end.
