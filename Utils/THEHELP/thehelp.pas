unit TheHelp;

{$F+,O+,X+,S-,R-}
{&Use32+}

{
 The Help System, v1.01

 based on Turbo Vision Help System Copyright (c) Borland International

 (q) by sergey korowkin aka sk // [rAN], 1999-2000.
 (q) by tatyana medvedeva aka tm // [ice-lock NPD2000], 2000.
 (q) by Gosha Sakovich, 2:5020/2546.14, 2000. (some fixes)

 don't forget to load ruki.sys before using this unit!

 I KNOW, YOU GONNA DIGEST!
}

interface
uses
     Objects,
     Drivers,
     Views,
     Dialogs,
     Menus,

     Scroller,

     TheClip,

     Wizard;

const
 hcInvalidTopic         = $0000;
 hcHilight              = $FFF0;
 hcIndex                = $FFF1;
 hcHistory              = $FFF2;
 hcPrevious             = $FFF3;
 hcContents             = $FFF4;
 hcHelpSystem           = $FFF5;

 hlInvalidTopic         = $0001;
 hlSearchFor            = $0002;
 hlTitle                = $0003;
 hlSubTitle             = $0004;

 CHelpViewer            = #$06#$07#$08#$09#$0A#$0B;
 CHelp    : String[$0B] = #$80#$81#$82#$83#$84#$85#$86#$87#$88#$89#$8A;

 cmHelpSetTopic         = $FFF0;
 cmHelpTitleChanged     = $FFF1;
 cmHelpRespondMe        = $FFF2;

 cmHelpPrevious         = $FFF3;
 cmHelpIndex            = $FFF4;
 cmHelpContents         = $FFF5;
 cmHelpHistory          = $FFF6;
 cmWakeupBaby           = $FFF7;

type
 PParagraph = ^TParagraph;
 TParagraph = record
  Next: PParagraph;
  Wrap: Boolean;
  Size: Word;
  Text: record end;
 end;

 TCrossRef = record
  Ref: Word;
  Offset: Integer;
  Length: Byte;
 end;

 PCrossRefs = ^TCrossRefs;
 TCrossRefs = array[1..10000] of TCrossRef;
 TCrossRefHandler = procedure(var S: TStream; XRefValue: Integer);
 THelpLanguage = function(const hlID: Integer; const Param: Longint): String;

 PHelpTopic = ^THelpTopic;
 THelpTopic = object(TObject)
  constructor Init;
  constructor Load(var S: TStream);
  destructor Done; virtual;
  procedure AddCrossRef(Ref: TCrossRef);
  procedure AddParagraph(P: PParagraph);
  procedure GetCrossRef(I: Integer; var Loc: TPoint; var Length: Byte; var Ref: Word);
  function GetLine(Line: Integer): String;
  function GetNumCrossRefs: Integer;
  function GetParagraphsSize: Integer;
  function GetTitle: String;
  function NumLines: Integer;
  procedure SetCrossRef(I: Integer; var Ref: TCrossRef);
  procedure SetNumCrossRefs(I: Integer);
  procedure SetWidth(AWidth: Integer);
  procedure SetTitle(const S: String);
  procedure Store(var S: TStream);
  procedure AddText(var Offset: Integer; S: String);
  procedure AddRef(var Offset: Integer; S: String; const Target: Word);
 private
  Paragraphs: PParagraph;
  CrossRefs: PCrossRefs;
  Width: Integer;
  NumRefs: Integer;
  LastLine: Integer;
  LastParagraph: PParagraph;
  LastOffset: Integer;
  Title: PString;
  function WrapText(var Text; Size: Integer; var Offset: Integer; Wrap: Boolean): String;
 end;

 PIndexArray = ^TIndexArray;
 TIndexArray = array[0..16380] of LongInt;

 PContextArray = ^TContextArray;
 TContextArray = array[0..16380] of Word;

 PHelpIndex = ^THelpIndex;
 THelpIndex = object(TObject)
  Used: Word;
  Contexts: PContextArray;
  Index: PIndexArray;
  constructor Init;
  constructor Load(var S: TStream);
  destructor Done; virtual;
  function Position(I: Word): Longint;
  procedure Add(I: Word; Val: Longint);
  procedure Store(var S: TStream);
 private
  Size: Word;
  function Find(I: Word): Word;
 end;

 PHelpFile = ^THelpFile;
 THelpFile = object(TObject)
  Stream: PStream;
  Modified: Boolean;
  Index: PHelpIndex;
  IndexPos: LongInt;
  constructor Init(S: PStream);
  destructor Done; virtual;
  function GetTopic(I: Word): PHelpTopic;
  function InvalidTopic(I: Word): PHelpTopic;
  function IndexTopic(I: Word): PHelpTopic;
  function HistoryTopic(I: Word): PHelpTopic;
  procedure RecordPositionInIndex(I: Integer);
  procedure PutTopic(Topic: PHelpTopic);
 end;

 PHelpTopicIndex = ^THelpTopicIndex;
 THelpTopicIndex = object(TObject)
  Title: PString;
  Context: Longint;
  constructor Init(const ATitle: String; const AContext: Longint);
  destructor Done; virtual;
 end;

 PHelpTopicsIndex = ^THelpTopicsIndex;
 THelpTopicsIndex = object(TSortedCollection)
  function Compare(Key1, Key2: Pointer): XInteger; virtual;
 end;

 PHelpViewer = ^THelpViewer;
 THelpViewer = object(TScrollerEx)
  HFile: PHelpFile;
  Topic: PHelpTopic;
  Current: Word;
  Search: String;
  SearchCount: Integer;
  constructor Init(var Bounds: TRect; AHScrollBar, AVScrollBar: PScrollBar; AHelpFile: PHelpFile; Context: Word);
  destructor Done; virtual;
  procedure ChangeBounds(var Bounds: TRect); virtual;
  procedure Draw; virtual;
  function GetPalette: PPalette; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
 public
  procedure DoubleClick(const X, Y: Integer); virtual;
  function GetLineLength(const Y: Integer): Integer; virtual;
  function GetLine(const Y: Integer): String; virtual;
  procedure CursorChanged; virtual;
 private
  procedure GoRef(const Forward: Boolean);
  procedure GoRefAt(const X, Y: Integer);
  procedure SwitchToTopic(KeyRef: Word);
  procedure RecordTopicToHistory;
  function DoSearch: Boolean;
  function ValidTopic(const Ref: Word): Boolean;
  procedure CopyToClipboard;
 end;

 PHelpWindow = ^THelpWindow;
 THelpWindow = object(TWindow)
  SubTitle: PString;
  constructor Init(var R: TRect; const HelpFile: PHelpFile; const Context: Word; const WindowNum: Integer);
  procedure SizeLimits(var Min, Max: TPoint); virtual;
  function GetPalette: PPalette; virtual;
  function GetTitle(MaxSize: XInteger): TTitleStr; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  destructor Done; virtual;
 end;

 PHelpClipboard = ^THelpClipboard;
 THelpClipboard = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
 end;

procedure DefaultCrossRefHandler(var S: TStream; Value: Integer);
function DefaultHelpLanguage(const hlID: Integer; const Param: Longint): String;

const
 CrossRefHandler: TCrossRefHandler = DefaultCrossRefHandler;
 HelpLanguage: THelpLanguage = DefaultHelpLanguage;

const
 RHelpTopic: TStreamRec = (ObjType: $DEAD;
                           VmtLink: Ofs(TypeOf(THelpTopic)^);
                           Load: @THelpTopic.Load;
                           Store: @THelpTopic.Store);

 RHelpIndex: TStreamRec = (ObjType: $BEEF;
                           VmtLink: Ofs(TypeOf(THelpIndex)^);
                           Load: @THelpIndex.Load;
                           Store: @THelpIndex.Store);

implementation
uses
     App;

{ history stuff }

type
 PHelpHistoryEntry = ^THelpHistoryEntry;
 THelpHistoryEntry = record
  Context: Longint;
  CurPos, Delta: TPoint;
 end;

const
 HelpHistoryCount       : Integer       = 0;
 HelpHistoryMax                         = 100;

var
 HelpHistory            : array[1..HelpHistoryMax] of THelpHistoryEntry;

{ THelpTopic }

constructor THelpTopic.Init;
 begin
  inherited Init;

  LastLine:=MaxInt;

  Title:=Nil;
 end;

constructor THelpTopic.Load(var S: TStream);
 procedure ReadParagraphs;
  var
   I, Size: Integer;
   PP: ^PParagraph;
  begin
   S.Read(I, SizeOf(I));

   PP:=@Paragraphs;

   while I > 0 do
    begin
     S.Read(Size, SizeOf(Size));

     GetMem(PP^, SizeOf(PP^^) + Size);

     PP^^.Size:=Size;

     S.Read(PP^^.Wrap, SizeOf(Boolean));
     S.Read(PP^^.Text, Size);

     PP:=@PP^^.Next;

     Dec(I);
    end;

   PP^:=nil;
 end;

 procedure ReadCrossRefs;
  begin
   S.Read(NumRefs, SizeOf(Integer));

   GetMem(CrossRefs, SizeOf(TCrossRef) * NumRefs);

   if CrossRefs <> nil then
    S.Read(CrossRefs^, SizeOf(TCrossRef) * NumRefs);
  end;

 begin
  ReadParagraphs;
  ReadCrossRefs;

  Title:=S.ReadStr;

  LastParagraph:=Nil;

  Width:=0;

  LastLine:=MaxInt;
 end;

destructor THelpTopic.Done;
 procedure DisposeParagraphs;
  var
   P, T: PParagraph;
  begin
   P:=Paragraphs;

   while P <> nil do
    begin
     T:=P;

     P:=P^.Next;

     FreeMem(T, SizeOf(T^) + T^.Size);
    end;
 end;

 begin
  DisposeParagraphs;

  FreeMem(CrossRefs, SizeOf(TCrossRef) * NumRefs);

  DisposeStr(Title);

  inherited Done
 end;

procedure THelpTopic.AddCrossRef(Ref: TCrossRef);
 var
  P: PCrossRefs;
 begin
  GetMem(P, (NumRefs + 1) * SizeOf(TCrossRef));

  if NumRefs > 0 then
   begin
    Move(CrossRefs^, P^, NumRefs * SizeOf(TCrossRef));

    FreeMem(CrossRefs, NumRefs * SizeOf(TCrossRef));
   end;

  Inc(NumRefs);

  CrossRefs:=P;
  CrossRefs^[NumRefs]:=Ref;
 end;

procedure THelpTopic.AddParagraph(P: PParagraph);
 var
  PP: ^PParagraph;
 begin
  PP:=@Paragraphs;

  while PP^ <> nil do
   PP:=@PP^^.Next;

  PP^:=P;

  P^.Next:=nil;
 end;

procedure THelpTopic.GetCrossRef(I: Integer; var Loc: TPoint; var Length: Byte; var Ref: Word);
 var
  OldOffset, CurOffset, Offset, ParaOffset: Integer;
  P: PParagraph;
  Line: Integer;
 begin
  ParaOffset:=0;
  CurOffset:=0;
  OldOffset:=0;
  Line:=0;

  Offset:=CrossRefs^[I].Offset;

  P:=Paragraphs;

  while ParaOffset + CurOffset < Offset do
   begin
    OldOffset:=ParaOffset + CurOffset;

    WrapText(P^.Text, P^.Size, CurOffset, P^.Wrap);

    Inc(Line);

    if CurOffset >= P^.Size then
     begin
      Inc(ParaOffset, P^.Size);
      P:=P^.Next;
      CurOffset:=0;
     end;
   end;

  Loc.X:=Offset - OldOffset - 1;
  Loc.Y:=Line;

  Length:=CrossRefs^[I].Length;
  Ref:=CrossRefs^[I].Ref;
 end;

function THelpTopic.GetLine(Line: Integer): String;
 var
  Offset, I: Integer;
  P: PParagraph;
 begin
  if LastLine < Line then
   begin
    I:=Line;
    Dec(Line, LastLine);
    LastLine:=I;
    Offset:=LastOffset;
    P:=LastParagraph;
   end
  else
   begin
    P:=Paragraphs;
    Offset:=0;
    LastLine:=Line;
   end;

  GetLine:='';

  while (P <> nil) do
   begin
    while Offset < P^.Size do
     begin
      Dec(Line);

      GetLine:=WrapText(P^.Text, P^.Size, Offset, P^.Wrap);

      if Line = 0 then
       begin
        LastOffset:=Offset;
        LastParagraph:=P;
        Exit;
       end;
     end;

    P:=P^.Next;

    Offset:=0;
   end;
  GetLine:='';
 end;

function THelpTopic.GetNumCrossRefs: Integer;
 begin
  GetNumCrossRefs:=NumRefs;
 end;

function THelpTopic.GetParagraphsSize: Integer;
 var
  P: PParagraph;
  K: Longint;
 begin
  K:=1;

  P:=Paragraphs;

  while P <> Nil do
   begin
    Inc(K, P^.Size);

    P:=P^.Next;
   end;

  GetParagraphsSize:=K;
 end;

function THelpTopic.GetTitle: String;
 begin
  if Title = Nil then
   GetTitle:=''
  else
   GetTitle:=Title^;
 end;

function THelpTopic.NumLines: Integer;
 var
  Offset, Lines: Integer;
  P: PParagraph;
 begin
  Offset:=0;
  Lines:=0;

  P:=Paragraphs;

  while P <> nil do
   begin
    Offset:=0;

    while Offset < P^.Size do
     begin
      Inc(Lines);
      WrapText(P^.Text, P^.Size, Offset, P^.Wrap);
     end;

    P:=P^.Next;
   end;

  NumLines:=Lines;
 end;

procedure THelpTopic.SetCrossRef(I: Integer; var Ref: TCrossRef);
 begin
  if I <= NumRefs then
   CrossRefs^[I]:=Ref;
 end;

procedure THelpTopic.SetNumCrossRefs(I: Integer);
 var
  P: PCrossRefs;
 begin
  if NumRefs = I then
   Exit;

  GetMem(P, I * SizeOf(TCrossRef));

  if NumRefs > 0 then
   begin
    if I > NumRefs then
     Move(CrossRefs^, P^, NumRefs * SizeOf(TCrossRef))
    else
     Move(CrossRefs^, P^, I * SizeOf(TCrossRef));

    FreeMem(CrossRefs, NumRefs * SizeOf(TCrossRef));
   end;

  CrossRefs:=P;
  NumRefs:=I;
 end;

procedure THelpTopic.SetWidth(AWidth: Integer);
 begin
  Width:=AWidth;
 end;

procedure THelpTopic.SetTitle(const S: String);
 begin
  DisposeStr(Title);

  Title:=NewStr(S);
 end;

procedure THelpTopic.Store(var S: TStream);
 procedure WriteParagraphs;
  var
   I: Integer;
   P: PParagraph;
  begin
   P:=Paragraphs;
   I:=0;

   while P <> nil do
    begin
     Inc(I);
     P:=P^.Next;
    end;

   S.Write(I, SizeOf(I));
   P:=Paragraphs;

   while P <> nil do
    begin
     S.Write(P^.Size, SizeOf(Integer));
     S.Write(P^.Wrap, SizeOf(Boolean));
     S.Write(P^.Text, P^.Size);

     P:=P^.Next;
    end;
 end;

 procedure WriteCrossRefs;
  var
   I: Integer;
  begin
   S.Write(NumRefs, SizeOf(Integer));

   if @CrossRefHandler = @DefaultCrossRefHandler then
    S.Write(CrossRefs^, SizeOf(TCrossRef) * NumRefs)
   else
    for I:=1 to NumRefs do
     begin
      CrossRefHandler(S, CrossRefs^[I].Ref);

      S.Write(CrossRefs^[I].Offset, SizeOf(Integer) + SizeOf(Byte));
     end;
  end;

 begin
  WriteParagraphs;
  WriteCrossRefs;

  S.WriteStr(Title);
 end;

procedure THelpTopic.AddText(var Offset: Integer; S: String);
 var
  Para: PParagraph;
 begin
  S:=Concat(S, #13);

  GetMem(Para, SizeOf(Para^) + Length(S));

  Para^.Size:=Length(S);
  Para^.Wrap:=False;
  Para^.Next:=nil;

  Move(S[1], Para^.Text, Length(S));

  AddParagraph(Para);

  Inc(Offset, Length(S));
 end;

procedure THelpTopic.AddRef(var Offset: Integer; S: String; const Target: Word);
 var
  Para: PParagraph;
  Ref: TCrossRef;
 begin
  GetMem(Para, SizeOf(Para^) + Length(S));

  Para^.Size:=Length(S);
  Para^.Wrap:=False;
  Para^.Next:=nil;

  Move(S[1], Para^.Text, Length(S));

  Ref.Ref:=Target;
  Ref.Offset:=Offset;
  Ref.Length:=Length(S);

  AddParagraph(Para);
  AddCrossRef(Ref);

  Inc(Offset, Length(S));
 end;

(*
function THelpTopic.WrapText(var Text; Size: Integer; var Offset: Integer; Wrap: Boolean): String;
 type
  PCArray = ^CArray;
  CArray = array[0..32767] of Char;
 var
  Line: String;
  I, P: Integer;

 function IsBlank(Ch: Char): Boolean;
  begin
   IsBlank:=(Ch = ' ') or (Ch = #13) or (Ch = #10);
  end;

 function Scan(var P; Offset, Size: XInteger; C: Char): Integer; assembler; {$USES esi,edi} {$FRAME-}
       asm
               cld
               mov     edi,P
               add     edi,&Offset
               mov     edx,Size
               sub     edx,&Offset
               test    dh,dh
               jz      @@1
               mov     edx,256
             @@1:
               mov     ecx,edx
               mov     al,C
               repne   scasb
               sub     ecx,edx
               neg     ecx
               xchg    eax,ecx
       end;

 procedure TextToLine(var Text; Offset, Length: XInteger; var Line: String); assembler; {$USES esi,edi} {$FRAME-}
  asm
               cld
               mov     esi,Text
               add     esi,&Offset
               mov     edi,Line
               mov     eax,Length
               stosb
               xchg    eax,ecx
               rep     movsb
  end;

 begin
  I:=Scan(Text, Offset, Size, #13);

  if (I >= Width) and Wrap then
   begin
    I:=Offset + Width;

    if I > Size then
     I:=Size
    else
     begin
      while (I > Offset) and not IsBlank(PCArray(@Text)^[I]) do
       Dec(I);

      if I = Offset then
       I:=Offset + Width
      else
       Inc(I);
     end;

    if I = Offset then
     I:=Offset + Width;

    Dec(I, Offset);
   end;

  TextToLine(Text, Offset, I, Line);

  if Line[Length(Line)] = #13 then
   Dec(Line[0]);

  Inc(Offset, I);

  WrapText:=Line;
 end;

 /dos
function THelpTopic.WrapText(var Text; Size: Integer; var Offset: Integer; Wrap: Boolean): String;
 type
  PCArray = ^CArray;
  CArray = array[0..32767] of Char;
 var
  Line: String;
  I, P: Integer;
 function IsBlank(Ch: Char): Boolean;
  begin
   IsBlank := (Ch = ' ') or (Ch = #13) or (Ch = #10);
  end;
 function Scan(var P; Offset, Size: Integer; C: Char): Integer; assembler;
  asm
        CLD
        LES     DI,P
        ADD     DI,&Offset
        MOV     DX,Size
        SUB     DX,&Offset
        OR      DH,DH
        JZ      @@1
        MOV     DX,256
@@1:    MOV     CX,DX
        MOV     AL, C
        REPNE   SCASB
        SUB     CX,DX
        NEG     CX
        XCHG    AX,CX
  end;

 procedure TextToLine(var Text; Offset, Length: Integer; var Line: String); assembler;
  asm
        CLD
        PUSH    DS
        LDS     SI,Text
        ADD     SI,&Offset
        LES     DI,Line
        MOV     AX,Length
        STOSB
        XCHG    AX,CX
        REP     MOVSB
        POP     DS
  end;

 begin
  I := Scan(Text, Offset, Size, #13);

  if (I >= Width) and Wrap then
   begin
    I := Offset + Width;

    if I > Size then
     I := Size
    else
     begin
      while (I > Offset) and not IsBlank(PCArray(@Text)^[I]) do Dec(I);
      if I = Offset then
       I := Offset + Width
      else
       Inc(I);
     end;

    if I = Offset then
     I := Offset + Width;

    Dec(I, Offset);
   end;

  TextToLine(Text, Offset, I, Line);

  if Line[Length(Line)] = #13 then
   Dec(Line[0]);

  Inc(Offset, I);

  WrapText := Line;
 end;
*)

function THelpTopic.WrapText(var Text; Size: Integer; var Offset: Integer; Wrap: Boolean): String;
 type
  PCArray = ^CArray;
  CArray = array[0..32767] of Char;
 var
  Line: String;
  I, P: Integer;
 function IsBlank(Ch: Char): Boolean;
  begin
   IsBlank:=(Ch = ' ') or (Ch = #13) or (Ch = #10);
  end;
 function Scan(var P; Offset, Size: XInteger; C: Char): Integer; assembler;
   {$IFDEF VIRTUALPASCAL}{$USES esi,edi}{$FRAME-}{$ENDIF}
  asm
   cld
{$IFDEF VIRTUALPASCAL}
   mov     edi,P
   add     edi,&Offset
   mov     edx,Size
   sub     edx,&Offset
   test    dh,dh
   jz      @@1
   mov     edx,256
  @@1:
   mov     ecx,edx
   mov     al,C
   repne   scasb
   sub     ecx,edx
   neg     ecx
   xchg    eax,ecx
{$ELSE}
   LES     DI,P
   ADD     DI,&Offset
   MOV     DX,Size
   SUB     DX,&Offset
   OR      DH,DH
   JZ      @@1
   MOV     DX,256
@@1:
   MOV     CX,DX
   MOV     AL, C
   REPNE   SCASB
   SUB     CX,DX
   NEG     CX
   XCHG    AX,CX
{$ENDIF}
  end; { Scan }
 procedure TextToLine(var Text; Offset, Length: XInteger; var Line: String); assembler;
   {$IFDEF VIRTUALPASCAL}{$USES esi,edi}{$FRAME-}{$ENDIF}
  asm
   cld
{$IFDEF VIRTUALPASCAL}
   mov     esi,Text
   add     esi,&Offset
   mov     edi,Line
   mov     eax,Length
   stosb
   xchg    eax,ecx
{$ELSE}
   PUSH    DS
   LDS     SI,Text
   ADD     SI,&Offset
   LES     DI,Line
   MOV     AX,Length
   STOSB
   XCHG    AX,CX
{$EndIf}
{ >>>
   rep     movsb }
  @@l:
   lodsb
   cmp     al, 0FFh
   jne     @@1
   mov     al, 020h
  @@1:
   stosb
   loop    @@l
{ <<< }
{$IFNDEF VIRTUALPASCAL}
   POP     DS
{$ENDIF}
  end; { TextToLine }
 begin
  I:=Scan(Text, Offset, Size, #13);

  if (I >= Width) and Wrap then
   begin
    I:=Offset + Width;

    if I > Size then
     I:=Size
    else
     begin
      while (I > Offset) and not IsBlank(PCArray(@Text)^[I]) do
       Dec(I);

      if I = Offset then
       I:=Offset + Width
      else
       Inc(I);
     end;

    if I = Offset then
     I:=Offset + Width;

    Dec(I, Offset);
   end;

  TextToLine(Text, Offset, I, Line);

  if Line[Length(Line)] = #13 then
   Dec(Line[0]);

  Inc(Offset, I);

  WrapText:=Line;
 end;

{ THelpIndex }

constructor THelpIndex.Init;
 begin
  inherited Init;

  Size:=0;
  Contexts:=nil;
  Index:=nil;
 end;

constructor THelpIndex.Load(var S: TStream);
 begin
  S.Read(Used, SizeOf(Used));
  S.Read(Size, SizeOf(Size));

  if Size = 0 then
   begin
    Contexts:=nil;
    Index:=nil;
   end
  else
   begin
    GetMem(Contexts, SizeOf(Contexts^[0]) * Size);
    GetMem(Index, SizeOf(Index^[0]) * Size);

    S.Read(Contexts^, SizeOf(Contexts^[0]) * Size);
    S.Read(Index^, SizeOf(Index^[0]) * Size);
   end;
 end;

destructor THelpIndex.Done;
 begin
  FreeMem(Index, SizeOf(Index^[0]) * Size);
  FreeMem(Contexts, SizeOf(Contexts^[0]) * Size);

  inherited Done;
 end;

function THelpIndex.Find(I: Word): Word;
 var
  Hi, Lo, Pos: Integer;
 begin
  Lo:=0;

  if Used > 0 then
   begin
    Hi:=Used - 1;

    while Lo <= Hi do
     begin
      Pos:=(Lo + Hi) div 2;

      if I > Contexts^[Pos] then
       Lo:=Pos + 1
      else
       begin
        Hi:=Pos - 1;

        if I = Contexts^[Pos] then
         Lo:=Pos;
       end;
     end;
   end;

  Find:=Lo;
 end;

function THelpIndex.Position(I: Word): Longint;
 var
  K: Integer;
 begin
  K:=Find(I);

  Position:=Index^[K];
 end;

procedure THelpIndex.Add(I: Word; Val: Longint);
 const
  Delta = 10;
 var
  P: PIndexArray;
  NewSize: Integer;
  Pos: Integer;

 function Grow(P: Pointer; OldSize, NewSize, ElemSize: Integer): Pointer;
  var
   NewP: PByteArray;
  begin
   GetMem(NewP, NewSize * ElemSize);

   if NewP <> nil then
    begin
     if P <> nil then
      Move(P^, NewP^, OldSize * ElemSize);

     FillChar(NewP^[OldSize * ElemSize], (NewSize - Size) * ElemSize, $FF);
    end;

   if OldSize > 0 then
    FreeMem(P, OldSize * ElemSize);

   Grow:=NewP;
  end;

 begin
  Pos:=Find(I);

  if (Contexts = nil) or (Contexts^[Pos] <> I) then
   begin
    Inc(Used);

    if Used >= Size then
     begin
      NewSize:=(Used + Delta) div Delta * Delta;

      Contexts:=Grow(Contexts, Size, NewSize, SizeOf(Contexts^[0]));

      Index:=Grow(Index, Size, NewSize, SizeOf(Index^[0]));

      Size:=NewSize;
     end;

     if Pos < Used then
      begin
       Move(Contexts^[Pos], Contexts^[Pos + 1], (Used - Pos - 1) * SizeOf(Contexts^[0]));
       Move(Index^[Pos], Index^[Pos + 1], (Used - Pos - 1) * SizeOf(Index^[0]));
      end;
   end;

  Contexts^[Pos]:=I;
  Index^[Pos]:=Val;
 end;

procedure THelpIndex.Store(var S: TStream);
 begin
  S.Write(Used, SizeOf(Used));
  S.Write(Size, SizeOf(Size));
  S.Write(Contexts^, SizeOf(Contexts^[0]) * Size);
  S.Write(Index^, SizeOf(Index^[0]) * Size);
 end;

{ THelpFile }

const
 MagicHeader = {$IFDEF VIRTUALPASCAL}$6B736D74{$ELSE}
                                     $6D746B73{$ENDIF};

constructor THelpFile.Init(S: PStream);
 var
  Magic: Longint;
 begin
  Magic:=$00000000;

  Stream:=S;

  S^.Seek(0);

  if S^.GetSize > SizeOf(Magic) then
   S^.Read(Magic, SizeOf(Magic));

  if Magic <> MagicHeader then
   begin
    IndexPos:=12;

    S^.Seek(IndexPos);

    Index:=New(PHelpIndex, Init);

    Modified:=True;
   end
  else
   begin
    S^.Seek(8);

    S^.Read(IndexPos, SizeOf(IndexPos));

    S^.Seek(IndexPos);

    Index:=PHelpIndex(S^.Get);

    Modified:=False;

    if Index = nil then
     begin
      Done;

      Fail;
     end;
   end;
 end;

destructor THelpFile.Done;
 var
  Magic, Size: Longint;
 begin
  if Modified then
   begin
    Stream^.Seek(IndexPos);
    Stream^.Put(Index);
    Stream^.Seek(0);
    Magic:=MagicHeader;
    Size:=Stream^.GetSize - 8;
    Stream^.Write(Magic, SizeOf(Magic));
    Stream^.Write(Size, SizeOf(Size));
    Stream^.Write(IndexPos, SizeOf(IndexPos));
   end;

  Dispose(Stream, Done);

  if Index <> nil then
   Dispose(Index, Done);
 end;

function THelpFile.GetTopic(I: Word): PHelpTopic;
 var
  Pos: Longint;
 begin
  case I of
   hcHilight: GetTopic:=InvalidTopic(I); { this NEVER'll be executed }
   hcIndex: GetTopic:=IndexTopic(I);
   hcHistory: GetTopic:=HistoryTopic(I);
  else
   Pos:=Index^.Position(I);

   if Pos > 0 then
    begin
     Stream^.Seek(Pos);

     GetTopic:=PHelpTopic(Stream^.Get);
    end
   else
    GetTopic:=InvalidTopic(I);
  end;
 end;

function THelpFile.InvalidTopic(I: Word): PHelpTopic;
 var
  Topic: PHelpTopic;
  Para: PParagraph;
  Pos: Longint;
  S: String;
 begin
  Topic:=nil;

  Pos:=Index^.Position(hcInvalidTopic);

  if Pos > 0 then
   begin
    Stream^.Seek(Pos);

    Topic:=PHelpTopic(Stream^.Get);
   end;

  if Topic <> nil then
   begin
    InvalidTopic:=Topic;

    Exit;
   end;

  Topic:=New(PHelpTopic, Init);

  S:=HelpLanguage(hlInvalidTopic, I);

  GetMem(Para, SizeOf(Para^) + Length(S));

  Para^.Size:=Length(S);
  Para^.Wrap:=False;
  Para^.Next:=nil;

  Move(S[1], Para^.Text, Length(S));

  Topic^.AddParagraph(Para);

  InvalidTopic:=Topic;
 end;

function THelpFile.IndexTopic(I: Word): PHelpTopic;
 var
  {$IFNDEF VIRTUALPASCAL}
  Result: PHelpTopic;
  {$ENDIF}
  TopicsIndex: PHelpTopicsIndex;
  Topic: PHelpTopic;
  Pos, K, Offset: Integer;
  C: Char;
 procedure MakeIndex(const TopicIndex: PHelpTopicIndex); far;
  begin
   if TopicIndex^.Title^[1] <> C then
    begin
     C:=TopicIndex^.Title^[1];

     Result^.AddText(Offset, '');
     Result^.AddText(Offset, C);
    end;

   Result^.AddRef(Offset, TopicIndex^.Title^, TopicIndex^.Context);
  end;
 begin
  Pos:=Index^.Position(I);

  if Pos > 0 then
   begin
    Stream^.Seek(Pos);

    Result:=PHelpTopic(Stream^.Get);

    TopicsIndex:=New(PHelpTopicsIndex, Init($10, $10));

    for K:=0 to Index^.Used - 1 do
     begin
      Pos:=Index^.Index^[K];

      if Pos > 0 then
       begin
        Stream^.Seek(Pos);

        Topic:=PHelpTopic(Stream^.Get);

        if (Topic^.GetTitle <> '') then
         TopicsIndex^.Insert(New(PHelpTopicIndex, Init(Topic^.GetTitle, Index^.Contexts^[K])));

        Dispose(Topic, Done);
       end;
     end;

    Offset:=Result^.GetParagraphsSize;

    C:=#0;

    TopicsIndex^.ForEach(@MakeIndex);

    Dispose(TopicsIndex, Done);
   end
  else
   Result:=InvalidTopic(I);

  {$IFNDEF VIRTUALPASCAL}
  IndexTopic:=Result;
  {$ENDIF}
 end;

function THelpFile.HistoryTopic(I: Word): PHelpTopic;
 var
  Pos, K, Offset: Integer;
  Topic: PHelpTopic;
  {$IFNDEF VIRTUALPASCAL}
  Result: PHelpTopic;
  {$ENDIF}
 begin
  Pos:=Index^.Position(I);

  if Pos > 0 then
   begin
    Stream^.Seek(Pos);

    Result:=PHelpTopic(Stream^.Get);

    Offset:=Result^.GetParagraphsSize;

    Result^.AddText(Offset, '');

    for K:=HelpHistoryCount downto 1 do
     begin
      Pos:=Index^.Position(HelpHistory[K].Context);

      if Pos > 0 then
       begin
        Stream^.Seek(Pos);

        Topic:=PHelpTopic(Stream^.Get);

        if Topic^.GetTitle <> '' then
         Result^.AddRef(Offset, Topic^.GetTitle, HelpHistory[K].Context);

        Dispose(Topic, Done);
       end;
     end;
   end
  else
   Result:=InvalidTopic(I);

  {$IFNDEF VIRTUALPASCAL}
  HistoryTopic:=Result;
  {$ENDIF}
 end;

procedure THelpFile.RecordPositionInIndex(I: Integer);
 begin
  Index^.Add(I, IndexPos);

  Modified:=True;
 end;

procedure THelpFile.PutTopic(Topic: PHelpTopic);
 begin
  Stream^.Seek(IndexPos);
  Stream^.Put(Topic);
  IndexPos:=Stream^.GetPos;
  Modified:=True;
 end;

{ THelpTopicIndex }

constructor THelpTopicIndex.Init(const ATitle: String; const AContext: Longint);
 begin
  inherited Init;

  Title:=NewStr(ATitle);
  Context:=AContext;
 end;

destructor THelpTopicIndex.Done;
 begin
  DisposeStr(Title);

  inherited Done;
 end;

{ THelpTopicsIndex }

function THelpTopicsIndex.Compare(Key1, Key2: Pointer): XInteger;
 var
  K1: PHelpTopicIndex absolute Key1;
  K2: PHelpTopicIndex absolute Key2;
 begin
  if K1^.Title^ < K2^.Title^ then Compare:=-1 else
  if K1^.Title^ > K2^.Title^ then Compare:=1 else
   if K1^.Context < K2^.Context then Compare:=-1 else
   if K1^.Context > K2^.Context then Compare:=1 else
    Compare:=0;
 end;

{ THelpViewer }

constructor THelpViewer.Init(var Bounds: TRect; AHScrollBar, AVScrollBar: PScrollBar; AHelpFile: PHelpFile; Context: Word);
 begin
  inherited Init(Bounds, AHScrollBar, AVScrollBar);

  Options:=Options or ofSelectable;

  GrowMode:=gfGrowHiX + gfGrowHiY;

  HFile:=AHelpFile;

  Topic:=HFile^.GetTopic(Context);

  Current:=Context;

  Search:='';
  SearchCount:=0;

  SwitchToTopic(Current);

  Topic^.SetWidth(Size.X);

  SetLimit(78, Topic^.NumLines);
 end;

destructor THelpViewer.Done;
 begin
  RecordTopicToHistory;

  inherited Done;

  Dispose(HFile, Done);
  Dispose(Topic, Done);
 end;

procedure THelpViewer.ChangeBounds(var Bounds: TRect);
 begin
  inherited ChangeBounds(Bounds);

  Topic^.SetWidth(Size.X);

  SetLimit(Limit.X, Topic^.NumLines);
 end;

procedure THelpViewer.Draw;
 var
  B: TDrawBuffer;
  Line: String;
  I, J, L, K, HintLine: Integer;
  KeyCount: Integer;
  CNormal, CKeyword, CKeywordSelected, CHilight, CSelected, C: Byte;
  KeyPoint: TPoint;
  KeyLength: Byte;
  KeyRef: Word;
 procedure Mark(Start_, End_: Integer);
  var
   K: Integer;
  begin
   for K:=Start_ - Delta.X to End_ - Delta.X - 1 do
    if (K >= 0) and (K < Size.X) then
     WordRec(B[K]).Hi:=CSelected;
  end;
 begin
  CNormal:=GetColor(1);
  CKeyword:=GetColor(2);
  CKeywordSelected:=GetColor(3);
  CHilight:=GetColor(4);
  CSelected:=GetColor(5);

  KeyCount:=0;
  KeyPoint.X:=0;
  KeyPoint.Y:=0;

  HintLine:=QueryHintLine;

  if Search = '' then
   HintLine:=-1;

  Topic^.SetWidth(Size.X);

  if Topic^.GetNumCrossRefs > 0 then
   repeat
    Inc(KeyCount);

    Topic^.GetCrossRef(KeyCount, KeyPoint, KeyLength, KeyRef);
   until (KeyCount >= Topic^.GetNumCrossRefs) or (KeyPoint.Y > Delta.Y);

  for I:=1 to Size.Y do
   begin
    MoveChar(B, ' ', CNormal, Size.X);

    Line:=Topic^.GetLine(I + Delta.Y);

    MoveStr(B, Copy(Line, Delta.X+1, Size.X), CNormal);

    while I + Delta.Y = KeyPoint.Y do
     begin
      L:=KeyLength;

      Topic^.GetCrossRef(KeyCount, KeyPoint, KeyLength, KeyRef);

      if KeyRef = hcHilight then
       C:=CHilight
      else
       if (I + Delta.Y - 1 = CurPos.Y) and (CurPos.X >= KeyPoint.X) and (CurPos.X < KeyPoint.X + L) then
        C:=CKeywordSelected
       else
        C:=CKeyword;

      for J:=KeyPoint.X - Delta.X to KeyPoint.X - Delta.X + L - 1 do
       if (J >= 0) and (J < Size.X) then
        WordRec(B[J]).Hi:=C;

      Inc(KeyCount);

      if KeyCount <= Topic^.GetNumCrossRefs then
       Topic^.GetCrossRef(KeyCount, KeyPoint, KeyLength, KeyRef)
      else
       KeyPoint.Y:=0;
     end;

    K:=I + Delta.Y - 1;

    if SomeSelected and (K >= SelStart.Y) and (K <= SelEnd.Y) then
     if SelStart.Y = SelEnd.Y then
      Mark(SelStart.X, SelEnd.X)
     else
      if K = SelStart.Y then
       Mark(SelStart.X, Limit.X + 1)
      else
       if K = SelEnd.Y then
        Mark(0, SelEnd.X)
       else
        Mark(0, Limit.X + 1);

    if I - 1 <> HintLine then
     WriteLine(0, I - 1, Size.X, 1, B);
   end;

  if HintLine <> -1 then
   begin
    Line:=Copy(HelpLanguage(hlSearchFor, Longint(@Search)), 1, Size.X);

    MoveChar(B, ' ', GetColor(6), Size.X);
    MoveStr(B, Line, GetColor(6));

    WriteLine(0, HintLine, Size.X, 1, B);
   end;
 end;

function THelpViewer.GetPalette: PPalette;
 const
  S: String[Length(CHelpViewer)] = CHelpViewer;
 begin
  GetPalette:=@S;
 end;

procedure THelpViewer.HandleEvent(var Event: TEvent);
 var
  KeyPoint, Mouse: TPoint;
  KeyLength: Byte;
  KeyRef: Word;
  KeyCount: Integer;
 begin
  inherited HandleEvent(Event);

  case Event.What of
   evKeyDown:
    begin
     case Event.KeyCode of
      kbTab: GoRef(True);
      kbShiftTab: GoRef(False);
      kbEnter: GoRefAt(CurPos.X, CurPos.Y);
      kbEsc:
       begin
        Event.What:=evCommand;
        Event.Command:=cmClose;
        Event.InfoPtr:=Owner;

        PutEvent(Event);
       end;
      kbBack:
       if Search[0] > #0 then
        begin
         Dec(Search[0]);

         DoSearch;
        end;
     else
      if Event.CharCode in [#32..#255] then
       begin
        Search:=Concat(Search, Event.CharCode);

        if not DoSearch then
         if Search[0] > #0 then
          Dec(Search[0]);
       end;
      Exit;
     end;

     DrawView;

     ClearEvent(Event);
    end;
   evBroadcast:
    case Event.Command of
     cmWakeupBaby:
      Message(Owner, evCommand, cmHelpTitleChanged, NewStr(Topic^.GetTitle));
    end;
   evCommand:
    case Event.Command of
     cmClose:
      if Owner^.State and sfModal <> 0 then
       begin
        EndModal(cmClose);

        ClearEvent(Event);
       end;
     cmHelpSetTopic:
      begin
       SwitchToTopic(Event.InfoLong);

       if Owner <> nil then
        Owner^.Select;
      end;
     cmCopy: CopyToClipboard;
    end;
  end;
 end;

{ public methods }

procedure THelpViewer.DoubleClick(const X, Y: Integer);
 var
  K: Integer;
  RefLoc: TPoint;
  RefLen: Byte;
  RefTopic: Word;
 begin
  for K:=1 to Topic^.GetNumCrossRefs do
   begin
    Topic^.GetCrossRef(K, RefLoc, RefLen, RefTopic);

    Dec(RefLoc.Y);

    if (Y = RefLoc.Y) and (X >= RefLoc.X) and (X < RefLoc.X + RefLen) then
     begin
      SwitchToTopic(RefTopic);

      Exit;
     end;
   end;

  SwitchToTopic(hcPrevious);
 end;

function THelpViewer.GetLineLength(const Y: Integer): Integer;
 var
  S: String;
 begin
  S:=Topic^.GetLine(Y + 1);

  while S[Byte(S[0])] = ' ' do
   Dec(S[0]);

  GetLineLength:=Length(S);
 end;

function THelpViewer.GetLine(const Y: Integer): String;
 begin
  GetLine:=Topic^.GetLine(Y + 1);
 end;

procedure THelpViewer.CursorChanged;
 begin
  if SearchCount = 0 then
   begin
    Search:='';

    DrawView;
   end
  else
   Dec(SearchCount);
 end;

{ private methods }

procedure THelpViewer.GoRef(const Forward: Boolean);
 var
  R, K: Integer;
  RefLoc: TPoint;
  RefLen: Byte;
  RefTopic: Word;
 begin
  if Topic^.GetNumCrossRefs < 1 then
   Exit;

  R:=0;

  for K:=1 to Topic^.GetNumCrossRefs do
   begin
    Topic^.GetCrossRef(K, RefLoc, RefLen, RefTopic);

    Dec(RefLoc.Y);

    if (CurPos.Y = RefLoc.Y) and (CurPos.X >= RefLoc.X) and (CurPos.X < RefLoc.X + RefLen) then
     begin
      R:=K;

      Break;
     end;
   end;

  if R = 0 then
   begin
    case Forward of
     True:
      for K:=1 to Topic^.GetNumCrossRefs do
       begin
        Topic^.GetCrossRef(K, RefLoc, RefLen, RefTopic);

        Dec(RefLoc.Y);

        if ComparePoints(CurPos, RefLoc) <> 1 then
         begin
          R:=K;

          Break;
         end;
       end;
     False:
      for K:=Topic^.GetNumCrossRefs downto 1 do
       begin
        Topic^.GetCrossRef(K, RefLoc, RefLen, RefTopic);

        Dec(RefLoc.Y);

        if ComparePoints(CurPos, RefLoc) <> -1 then
         begin
          R:=K;

          Break;
         end;
       end;
    end;

    if R = 0 then
     case Forward of
      True: R:=1;
      False: R:=Topic^.GetNumCrossRefs;
     end;
   end
  else
   case Forward of
    True: Inc(R);
    False: Dec(R);
   end;

  K:=0;

  repeat
   Inc(K);

   if K > Topic^.GetNumCrossRefs + 1 then
    begin
     R:=0;

     Break;
    end;

   if R < 1 then
    R:=Topic^.GetNumCrossRefs;

   if R > Topic^.GetNumCrossRefs then
    R:=1;

   Topic^.GetCrossRef(R, RefLoc, RefLen, RefTopic);

   if not ValidTopic(RefTopic) then
    case Forward of
     True: Inc(R);
     False: Dec(R);
    end
   else
    Break;
  until False;

  if R <> 0 then
   begin
    Topic^.GetCrossRef(R, RefLoc, RefLen, RefTopic);

    Dec(RefLoc.Y);

    SelectAll(False);

    SetCursor(RefLoc.X, RefLoc.Y);
   end;
 end;

procedure THelpViewer.GoRefAt(const X, Y: Integer);
 var
  K: Integer;
  RefLoc: TPoint;
  RefLen: Byte;
  RefTopic: Word;
 begin
  for K:=1 to Topic^.GetNumCrossRefs do
   begin
    Topic^.GetCrossRef(K, RefLoc, RefLen, RefTopic);

    Dec(RefLoc.Y);

    if (Y = RefLoc.Y) and (X >= RefLoc.X) and (X < RefLoc.X + RefLen) then
     begin
      SwitchToTopic(RefTopic);

      Break;
     end;
   end;
 end;

procedure THelpViewer.SwitchToTopic(KeyRef: Word);
 var
  Entry: THelpHistoryEntry;
 begin
  if not ValidTopic(KeyRef) then
   Exit;

  if ((KeyRef = hcPrevious) or (KeyRef = hcHistory)) and (HelpHistoryCount = 0) then
   if (Current = hcPrevious) or (Current = hcHistory) then
    KeyRef:=hcContents
   else
    Exit;

  if KeyRef = hcPrevious then
   begin
    if Topic <> nil then
     Dispose(Topic, Done);

    Entry:=HelpHistory[HelpHistoryCount];

    Dec(HelpHistoryCount);

    Topic:=HFile^.GetTopic(Entry.Context);

    Topic^.SetWidth(Size.X);

    Current:=Entry.Context;

    if Owner <> Nil then
     PWindow(Owner)^.Lock;

    SetLimit(Limit.X, Topic^.NumLines);

    ScrollTo(Entry.Delta.X, Entry.Delta.Y);

    SetCursor(Entry.CurPos.X, Entry.CurPos.Y);

    if Owner <> Nil then
     PWindow(Owner)^.Unlock;

    DrawView;

    if Owner <> nil then
     Message(Owner, evCommand, cmHelpTitleChanged, NewStr(Topic^.GetTitle));

    Exit;
   end;

  if (Current <> hcPrevious) and (Current <> hcHistory) then
   RecordTopicToHistory;

  if Topic <> nil then
   Dispose(Topic, Done);

  Topic:=HFile^.GetTopic(KeyRef);

  Topic^.SetWidth(Size.X);

  Current:=KeyRef;

  SetCursor(0, 0);

  SetLimit(Limit.X, Topic^.NumLines);

  DrawView;

  if Owner <> nil then
   Message(Owner, evCommand, cmHelpTitleChanged, NewStr(Topic^.GetTitle));
 end;

procedure THelpViewer.RecordTopicToHistory;
 var
  Entry: THelpHistoryEntry;
 begin
  if (HelpHistoryCount > 0) and (HelpHistory[HelpHistoryCount].Context = Current) then
   Exit;

  if HelpHistoryCount = HelpHistoryMax then
   Move(HelpHistory[2], HelpHistory[1], HelpHistoryMax - 1)
  else
   Inc(HelpHistoryCount);

  Entry.Context:=Current;
  Entry.CurPos:=CurPos;
  Entry.Delta:=Delta;

  HelpHistory[HelpHistoryCount]:=Entry;
 end;

function THelpViewer.DoSearch: Boolean;
 var
  K, L, Add: Integer;
  KeyPoint: TPoint;
  KeyLength, M: Byte;
  KeyRef: Word;
  Name, ASearch: String;
 begin
  if Topic^.GetNumCrossRefs < 1 then
   begin
    DoSearch:=False;

    Exit;
   end;

  ASearch:=StUpcase(Search);

  while (ASearch[0] > #0) and (ASearch[1] = ' ') do
   Delete(ASearch, 1, 1);

  for K:=1 to Topic^.GetNumCrossRefs do
   begin
    Topic^.GetCrossRef(K, KeyPoint, KeyLength, KeyRef);

    if not ValidTopic(KeyRef) then
     Continue;

    Name:=Copy(Topic^.GetLine(KeyPoint.Y), KeyPoint.X + 1, KeyLength);

    for M:=1 to Length(Name) do
     if Name[M] = #255 then
      Name[M]:=#32;

    Add:=0;

    while (Name[0] > #0) and (Name[1] = ' ') do
     begin
      Delete(Name, 1, 1);

      Inc(Add);
     end;

    Name:=StUpcase(Name);

    if Copy(Name, 1, Length(Search)) = ASearch then
     begin
      SelectCount:=0;

      Inc(SearchCount);

      while Length(Search) + Add >= KeyLength do
       Dec(Add);

      SetCursor(KeyPoint.X + Length(Search) + Add, KeyPoint.Y - 1);

      DrawView;

      DoSearch:=True;

      Exit;
     end;
   end;

  DoSearch:=False;
 end;

function THelpViewer.ValidTopic(const Ref: Word): Boolean;
 begin
  ValidTopic:=Ref <> hcHilight;
 end;

procedure THelpViewer.CopyToClipboard;
 var
  Contents: PCollection;
  CopyStart, CopyEnd: TPoint;
  K: Longint;
 begin
  if ComparePoints(SelStart, SelEnd) = 0 then
   begin
    CopyStart.X:=0;
    CopyStart.Y:=0;

    CopyEnd.X:=GetLineLength(Limit.Y);
    CopyEnd.Y:=Limit.Y;
   end
  else
   begin
    CopyStart:=SelStart;
    CopyEnd:=SelEnd;
   end;

  Contents:=New(PHelpClipboard, Init($10, $10));

  if SelStart.Y = SelEnd.Y then
   Contents^.Insert(NewStr(Copy(GetLine(CopyStart.Y), CopyStart.X + 1, CopyEnd.X - CopyStart.X)))
  else
   begin
    for K:=0 to CopyStart.Y - 1 do
     GetLine(K);

    Contents^.Insert(NewStr(Copy(Copy(GetLine(CopyStart.Y), 1, GetLineLength(CopyStart.Y)), CopyStart.X + 1, 255)));

    for K:=CopyStart.Y + 1 to CopyEnd.Y - 1 do
     Contents^.Insert(NewStr(Copy(GetLine(K), 1, GetLineLength(K))));

    Contents^.Insert(NewStr(Copy(Copy(GetLine(CopyEnd.Y), 1, GetLineLength(CopyEnd.Y)), 1, CopyEnd.X)));
   end;

  SetClipboardStrings(Contents);

  Dispose(Contents, Done);
 end;

{ THelpWindow }

constructor THelpWindow.Init(var R: TRect; const HelpFile: PHelpFile; const Context: Word; const WindowNum: Integer);
 begin
  inherited Init(R, HelpLanguage(hlTitle, 0), WindowNum);

  HelpCtx:=hcHelpSystem;

  Options:=Options or ofTileable;

  SubTitle:=nil;

  GetExtent(R);
  R.Grow(-1,-1);

  Insert(New(PHelpViewer, Init(R, StandardScrollBar(sbHorizontal), StandardScrollBar(sbVertical), HelpFile, Context)));

  Message(@Self, evBroadcast, cmWakeupBaby, nil);
 end;

procedure THelpWindow.SizeLimits(var Min, Max: TPoint);
 begin
  inherited SizeLimits(Min, Max);

  Min.X:=40;
  Min.Y:=10;
 end;

function THelpWindow.GetPalette: PPalette;
 begin
  GetPalette:=@CHelp;
 end;

function THelpWindow.GetTitle(MaxSize: XInteger): TTitleStr;
 var
  S: String;
 begin
  S:=inherited GetTitle(MaxSize);

  if SubTitle <> nil then
   S:=Concat(S, HelpLanguage(hlSubTitle, Longint(SubTitle)));

  GetTitle:=S;
 end;

procedure THelpWindow.HandleEvent(var Event: TEvent);
 begin
  inherited HandleEvent(Event);

  if (Event.What = evBroadcast) and (Event.Command = cmHelpRespondMe) then
   ClearEvent(Event);

  if (Event.What = evCommand) and (Event.Command = cmHelpTitleChanged) then
   begin
    DisposeStr(SubTitle);

    SubTitle:=Event.InfoPtr;

    Frame^.DrawView;
   end;
 end;

destructor THelpWindow.Done;
 begin
  DisposeStr(SubTitle);

  inherited Done;
 end;

{ THelpClipboard }

procedure THelpClipboard.FreeItem(Item: Pointer);
 begin
  DisposeStr(Item);
 end;

{ DefaultCrossRefHandler }

procedure DefaultCrossRefHandler(var S: TStream; Value: Integer);
 begin
 end;

{ DefaultHelpLanguage }

function DefaultHelpLanguage(const hlID: Integer; const Param: Longint): String;
 var
  S: String;
 begin
  case hlID of
   hlInvalidTopic: S:='Failed to load topic ' + HexW(hlID) + '.';
   hlSearchFor: S:=' Searching for "' + PString(Param)^ + '"';
   hlTitle: S:='Help';
   hlSubTitle: S:=': "' + PString(Param)^ + '"';
  end;

  DefaultHelpLanguage:=S;
 end;

end.