unit PKTView2;

interface
uses
     App,
     Views,
     Dialogs,

     Drivers,
     Objects,

     Packet,
     PacketV2,

     MsgBox,

     PKTVcore,
     PKTVhelp,

     Wizard;

const
 CPacketHeaderEditor    = #$C0#$C1#$C2#$C3#$C4 +                 { dlg + sb }
                          #$C5#$C6#$C7 +                         { box      }
                          #$C8#$C9;                              { inputln  }
 CPacketHeaderBox       = #$06#$06#$07#$08#$08;
 CPacketHeaderInputLine = #$09#$09#$0A;

 CChooseBundleWindow    = #$D0#$D1#$D2#$D3#$D4 +                 { dlg + sb }
                          #$D5#$D6;
 CChooseBundleBox       = #$06#$06#$07#$07#$07;

type
 TString8 = array[1..8] of Char;

 PByte = ^Byte;
 PWord = ^Word;
 PLongint = ^Longint;
 PString8 = ^TString8;

 TPacketHeaderDataType = (dtByte, dtWord, dtLongint, dtString8);

 PPacketHeaderInputLine = ^TPacketHeaderInputLine;
 TPacketHeaderInputLine = object(TInputLine)
  DataPointer: Pointer;

  constructor Init(var R: TRect; const AMaxLen: Integer; const ADataPointer: Pointer);
  function GetPalette: PPalette; virtual;
  procedure PrepareData; virtual;
  procedure StoreData; virtual;
  function CheckValidity: Boolean; virtual;
 end;

 PNumericInputLine = ^TNumericInputLine;
 TNumericInputLine = object(TPacketHeaderInputLine)
  procedure HandleEvent(var Event: TEvent); virtual;
 end;

 PByteInputLine = ^TByteInputLine;
 TByteInputLine = object(TNumericInputLine)
  procedure PrepareData; virtual;
  procedure StoreData; virtual;
  function CheckValidity: Boolean; virtual;
 end;

 PWordInputLine = ^TWordInputLine;
 TWordInputLine = object(TNumericInputLine)
  procedure PrepareData; virtual;
  procedure StoreData; virtual;
  function CheckValidity: Boolean; virtual;
 end;

 PLongintInputLine = ^TLongintInputLine;
 TLongintInputLine = object(TNumericInputLine)
  procedure PrepareData; virtual;
  procedure StoreData; virtual;
  function CheckValidity: Boolean; virtual;
 end;

 PString8InputLine = ^TString8InputLine;
 TString8InputLine = object(TPacketHeaderInputLine)
  procedure PrepareData; virtual;
  procedure StoreData; virtual;
  function CheckValidity: Boolean; virtual;
 end;

 PPacketHeaderItem = ^TPacketHeaderItem;
 TPacketHeaderItem = object(TObject)
  DataType: TPacketHeaderDataType;
  DataPointer: Pointer;
  DataTitle: PString;
  DataStore: Pointer;
  DataSize: Byte;

  constructor Init(const ADataTitle: String; const ADataType: TPacketHeaderDataType; const ADataPointer: Pointer);
  destructor Done; virtual;
 public
  function GetDataString: String;
  function CreateInputLine(var R: TRect): PInputLine;
  procedure Restore;
 end;

 PPacketHeaderBox = ^TPacketHeaderBox;
 TPacketHeaderBox = object(TListViewer)
  Items: PCollection;

  constructor Init(var Bounds: TRect; const AVScrollBar: PScrollBar; const AItems: PCollection);
  function GetText(Item: XInteger; MaxLen: XInteger): String; virtual;
  function GetPalette: PPalette; virtual;
 end;

 PPacketHeaderEditor = ^TPacketHeaderEditor;
 TPacketHeaderEditor = object(TDialog)
  Bundle: PBundle;
  Items: PCollection;
  Box: PPacketHeaderBox;
  CurrentInputLine: PInputLine;

  constructor Init(const ABundle: PBundle);
  function GetPalette: PPalette; virtual;
  procedure HandleEvent(var Event: TEvent); virtual;
  destructor Done; virtual;
 end;

 PChooseBundleBox = ^TChooseBundleBox;
 TChooseBundleBox = object(TListBox)
  function GetPalette: PPalette; virtual;
  function GetText(Item: XInteger; MaxLen: XInteger): String; virtual;
 end;

 PChooseBundleWindow = ^TChooseBundleWindow;
 TChooseBundleWindow = object(TDialog)
  List: PCollection;
  Box: PChooseBundleBox;

  constructor Init(const Exception: Pointer);
  function GetPalette: PPalette; virtual;
  destructor Done; virtual;
 end;

implementation
uses
     PKTView;

{ TPacketHeaderInputLine }

constructor TPacketHeaderInputLine.Init(var R: TRect; const AMaxLen: Integer; const ADataPointer: Pointer);
 begin
  inherited Init(R, AMaxLen);

  DataPointer:=ADataPointer;

  PrepareData;
 end;

function TPacketHeaderInputLine.GetPalette: PPalette;
 const
  S: String[Length(CPacketHeaderInputLine)] = CPacketHeaderInputLine;
 begin
  GetPalette:=@S;
 end;

procedure TPacketHeaderInputLine.PrepareData;
 begin
 end;

procedure TPacketHeaderInputLine.StoreData;
 begin
 end;

function TPacketHeaderInputLine.CheckValidity: Boolean;
 begin
 end;

{ TNumericInputLine }

procedure TNumericInputLine.HandleEvent(var Event: TEvent);
 begin
  if Event.What = evKeyDown then
   case Event.KeyCode of
    kbEsc, kbTab, kbShiftTab, kbHome, kbEnd, kbCtrlIns, kbShiftIns, kbLeft, kbRight,
    kbBack, kbDel, kbIns:;
   else
    if (Event.CharCode = '$') and (Pos('$', Data^) > 0) then
     ClearEvent(Event)
    else
     if not (Event.CharCode in ['$', '0'..'9', 'a'..'f', 'A'..'F']) then
      ClearEvent(Event);
   end;

  inherited HandleEvent(Event);
 end;

{ TByteInputLine }

procedure TByteInputLine.PrepareData;
 begin
  Str(PByte(DataPointer)^, Data^);
 end;

procedure TByteInputLine.StoreData;
 var
  Code: XInteger;
 begin
  Val(Data^, PByte(DataPointer)^, Code);
 end;

function TByteInputLine.CheckValidity: Boolean;
 var
  Code: XInteger;
  S: Byte;
 begin
  Val(Data^, S, Code);

  CheckValidity:=Code = 0;

  if Code <> 0 then
   MessageBox(^C'Something wrong with number "' + Data^ + '" at position ' + Long2Str(Code), nil,
              mfError or mfCancelButton);
 end;

{ TWordInputLine }

procedure TWordInputLine.PrepareData;
 begin
  Str(PWord(DataPointer)^, Data^);
 end;

procedure TWordInputLine.StoreData;
 var
  Code: XInteger;
 begin
  Val(Data^, PWord(DataPointer)^, Code);
 end;

function TWordInputLine.CheckValidity: Boolean;
 var
  Code: XInteger;
  S: Word;
 begin
  Val(Data^, S, Code);

  CheckValidity:=Code = 0;

  if Code <> 0 then
   MessageBox(^C'Something wrong with number "' + Data^ + '" at position ' + Long2Str(Code), nil,
              mfError or mfCancelButton);
 end;

{ TLongintInputLine }

procedure TLongintInputLine.PrepareData;
 begin
  Data^:='$' + HexL(PLongint(DataPointer)^);
 end;

procedure TLongintInputLine.StoreData;
 var
  Code: XInteger;
 begin
  Val(Data^, PLongint(DataPointer)^, Code);
 end;

function TLongintInputLine.CheckValidity: Boolean;
 var
  Code: XInteger;
  S: Longint;
 begin
  Val(Data^, S, Code);

  CheckValidity:=Code = 0;

  if Code <> 0 then
   MessageBox(^C'Something wrong with number "' + Data^ + '" at position ' + Long2Str(Code), nil,
              mfError or mfCancelButton);
 end;

{ TString8InputLine }

procedure TString8InputLine.PrepareData;
 begin
  Move(PString8(DataPointer)^, Data^[1], SizeOf(TString8));

  Data^[0]:=#8;

  if Pos(#0, Data^) <> 0 then
   Data^[0]:=Chr(Pos(#0, Data^) - 1);
 end;

procedure TString8InputLine.StoreData;
 begin
  if Length(Data^) <> 8 then
   Data^:=Concat(Data^, #0);

  Move(Data^[1], PString8(DataPointer)^, SizeOf(TString8));
 end;

function TString8InputLine.CheckValidity: Boolean;
 begin
  CheckValidity:=True;
 end;

{ TPacketHeaderItem }

constructor TPacketHeaderItem.Init(const ADataTitle: String; const ADataType: TPacketHeaderDataType;
 const ADataPointer: Pointer);
 begin
  inherited Init;

  DataType:=ADataType;
  DataPointer:=ADataPointer;
  DataTitle:=NewStr(ADataTitle);

  case DataType of
   dtByte: DataSize:=1;
   dtWord: DataSize:=2;
   dtLongint: DataSize:=4;
   dtString8: DataSize:=8;
  end;

  GetMem(DataStore, DataSize);

  Move(DataPointer^, DataStore^, DataSize);
 end;

destructor TPacketHeaderItem.Done;
 begin
  FreeMem(DataStore, DataSize);

  DisposeStr(DataTitle);

  inherited Done;
 end;

function TPacketHeaderItem.GetDataString: String;
 var
  S: String;
 begin
  case DataType of
   dtByte: GetDataString:=Long2Str(PByte(DataPointer)^);
   dtWord: GetDataString:=Long2Str(PWord(DataPointer)^);
   dtLongint: GetDataString:=Long2Str(PLongint(DataPointer)^);
   dtString8:
    begin
     Move(PString8(DataPointer)^, S[1], SizeOf(TString8));

     S[0]:=#8;

     if Pos(#0, S) > 0 then
      S[0]:=Chr(Pos(#0, S) - 1);

     GetDataString:=S;
    end;
  end;
 end;

function TPacketHeaderItem.CreateInputLine(var R: TRect): PInputLine;
 var
  MaxLen: Word;
 begin
  case DataType of
   dtByte: MaxLen:=3;
   dtWord: MaxLen:=5;
   dtLongint: MaxLen:=9;
   dtString8: MaxLen:=8;
  end;

  R.A.X:=R.B.X - MaxLen - 2;

  case DataType of
   dtByte: CreateInputLine:=New(PByteInputLine, Init(R, MaxLen, DataPointer));
   dtWord: CreateInputLine:=New(PWordInputLine, Init(R, MaxLen, DataPointer));
   dtLongint: CreateInputLine:=New(PLongintInputLine, Init(R, MaxLen, DataPointer));
   dtString8: CreateInputLine:=New(PString8InputLine, Init(R, MaxLen, DataPointer));
  end;
 end;

procedure TPacketHeaderItem.Restore;
 begin
  Move(DataStore^, DataPointer^, DataSize);
 end;

{ TPacketHeaderBox }

constructor TPacketHeaderBox.Init(var Bounds: TRect; const AVScrollBar: PScrollBar; const AItems: PCollection);
 begin
  inherited Init(Bounds, 1, nil, AVScrollBar);

  Items:=AItems;

  SetRange(Items^.Count);
 end;

function TPacketHeaderBox.GetPalette: PPalette;
 const
  S: String[Length(CPacketHeaderBox)] = CPacketHeaderBox;
 begin
  GetPalette:=@S;
 end;

function TPacketHeaderBox.GetText(Item: XInteger; MaxLen: XInteger): String;
 var
  S: String;
  I: PPacketHeaderItem;
 begin
  I:=Items^.At(Item);

  if I = nil then
   S:=''
  else
   S:=PadCh(I^.DataTitle^ + ' ', '.', Size.X - 16) + LeftPadCh(' ' + I^.GetDataString, '.', 14);

  GetText:=S;
 end;

{ TPacketHeaderEditor }

constructor TPacketHeaderEditor.Init(const ABundle: PBundle);
 var
  R: TRect;
 procedure AddItem(const DataTitle: String; const DataPointer: Pointer; const DataType: TPacketHeaderDataType);
  begin
   Items^.Insert(New(PPacketHeaderItem, Init(DataTitle, DataType, DataPointer)));
  end;
 begin
  R.Assign(0, 0, 60, 20);

  inherited Init(R, 'Packet header');

  Options:=Options or ofCentered;

  Bundle:=ABundle;

  Items:=New(PCollection, Init($10, $10));

  AddItem('OrigZone',    @Bundle^.Packet^.Header.OrigZone,     dtWord);
  AddItem('OrigNet',     @Bundle^.Packet^.Header.OrigNet,      dtWord);
  AddItem('OrigNode',    @Bundle^.Packet^.Header.OrigNode,     dtWord);
  AddItem('OrigPoint',   @Bundle^.Packet^.Header.OrigPoint,    dtWord);

  AddItem('DestZone',    @Bundle^.Packet^.Header.DestZone,     dtWord);
  AddItem('DestNet',     @Bundle^.Packet^.Header.DestNet,      dtWord);
  AddItem('DestNode',    @Bundle^.Packet^.Header.DestNode,     dtWord);
  AddItem('DestPoint',   @Bundle^.Packet^.Header.DestPoint,    dtWord);

  AddItem('Password',    @Bundle^.Packet^.Header.Password,     dtString8);

  AddItem('QMOrigZone',  @Bundle^.Packet^.Header.QMOrigZone,   dtWord);
  AddItem('QMDestZone',  @Bundle^.Packet^.Header.QMDestZone,   dtWord);

  AddItem('AuxNet',      @Bundle^.Packet^.Header.AuxNet,       dtWord);

  AddItem('Year',        @Bundle^.Packet^.Header.Year,         dtWord);
  AddItem('Month',       @Bundle^.Packet^.Header.Month,        dtWord);
  AddItem('Day',         @Bundle^.Packet^.Header.Day,          dtWord);
  AddItem('Hour',        @Bundle^.Packet^.Header.Hour,         dtWord);
  AddItem('Minute',      @Bundle^.Packet^.Header.Minute,       dtWord);
  AddItem('Second',      @Bundle^.Packet^.Header.Second,       dtWord);

  AddItem('Version',     @Bundle^.Packet^.Header.Version,      dtWord);
  AddItem('CWValidate',  @Bundle^.Packet^.Header.CWValidate,   dtWord);
  AddItem('CWCapWord',   @Bundle^.Packet^.Header.CWCapWord,    dtWord);

  AddItem('PCodeLo',     @Bundle^.Packet^.Header.PCodeLo,      dtByte);
  AddItem('PCodeHi',     @Bundle^.Packet^.Header.PCodeHi,      dtByte);
  AddItem('PRevMajor',   @Bundle^.Packet^.Header.PRevMajor,    dtByte);
  AddItem('PRevMinor',   @Bundle^.Packet^.Header.PRevMinor,    dtByte);

  AddItem('Rate',        @Bundle^.Packet^.Header.Rate,         dtWord);
  AddItem('LongData',    @Bundle^.Packet^.Header.Flags,        dtLongint);

  R.Grow(-1, -1);

  Box:=New(PPacketHeaderBox, Init(R, StandardScrollBar(sbVertical), Items));

  Insert(Box);

  HelpCtx:=hcPacketHeaderEditor;
 end;

function TPacketHeaderEditor.GetPalette: PPalette;
 const
  S: String[Length(CPacketHeaderEditor)] = CPacketHeaderEditor;
 begin
  GetPalette:=@S;
 end;

procedure TPacketHeaderEditor.HandleEvent(var Event: TEvent);
 procedure Restore(const Item: PPacketHeaderItem); far;
  begin
   Item^.Restore;
  end;
 var
  R: TRect;
 begin
  if Event.What = evCommand then
   repeat
    case Event.Command of
     cmPacketHeaderEditItem:
      begin
       R.Assign(Box^.Origin.X + Box^.Size.X,
                Box^.Origin.Y + Box^.Focused - Box^.TopItem,
                Box^.Origin.X + Box^.Size.X,
                Box^.Origin.Y + Box^.Focused - Box^.TopItem + 1);

       CurrentInputLine:=PPacketHeaderItem(Items^.At(Box^.Focused))^.CreateInputLine(R);

       Insert(CurrentInputLine);

       Box^.SetState(sfDisabled, True);

       HelpCtx:=hcPacketHeaderEditItem;
      end;
     cmCancel, cmClose:
      if CurrentInputLine <> nil then
       begin
        HelpCtx:=hcPacketHeaderEditor;

        Box^.SetState(sfDisabled, False);

        Dispose(CurrentInputLine, Done);

        CurrentInputLine:=nil;
       end
      else
       begin
        Items^.ForEach(@Restore);

        EndModal(cmCancel);
       end;
     cmOk:
      if CurrentInputLine <> nil then
       if PPacketHeaderInputLine(CurrentInputLine)^.CheckValidity then
        begin
         HelpCtx:=hcPacketHeaderEditor;

         Box^.SetState(sfDisabled, False);

         PPacketHeaderInputLine(CurrentInputLine)^.StoreData;

         Dispose(CurrentInputLine, Done);

         CurrentInputLine:=nil;
        end
       else
      else
       begin
        Bundle^.Changed:=True;

        Break;
       end;
    else
     Break;
    end;

    ClearEvent(Event);
   until True;

  inherited HandleEvent(Event);
 end;

destructor TPacketHeaderEditor.Done;
 begin
  Dispose(Items, Done);

  inherited Done;
 end;

{ TChooseBundleBox }

function TChooseBundleBox.GetPalette: PPalette;
 const
  S: String[Length(CChooseBundleBox)] = CChooseBundleBox;
 begin
  GetPalette:=@S;
 end;

function TChooseBundleBox.GetText(Item: XInteger; MaxLen: XInteger): String;
 var
  Window: PBundleWindow;
 begin
  Window:=List^.At(Item);

  if Window = nil then
   GetText:=''
  else
   GetText:=Window^.GetTitle(666);
 end;

{ TChooseBundleWindow }

constructor TChooseBundleWindow.Init(const Exception: Pointer);
 var
  R: TRect;
 procedure AddWindow(const View: PView); far;
  begin
   if (View <> Exception) and (TypeOf(View^) = TypeOf(TBundleWindow)) and
      (PBundleWindow(View)^.Mode = bsList) then
    List^.Insert(View);
  end;
 begin
  R.Assign(0, 0, 50, 16);

  inherited Init(R, 'Choose target');

  List:=New(PCollection, Init($10, $10));

  Desktop^.ForEach(@AddWindow);

  if List^.Count = 0 then
   begin
    R.Assign(0, 0, 60, 9);

    R.Move((Desktop^.Size.X - R.B.X) div 2, (Desktop^.Size.Y - R.B.Y) div 2);

    MessageBoxRect(R, ^C'You need to open/create another packets to copy/move message(s) into and ' +
                        'ensure that they''re now in the "List" mode.', nil, mfError or mfCancelButton);

    Done;

    Fail;
   end;

  R.Grow(-1, -1);

  Box:=New(PChooseBundleBox, Init(R, 1, StandardScrollBar(sbVertical)));

  Box^.NewList(List);

  Insert(Box);

  Options:=Options or ofCentered;

  HelpCtx:=hcChooseBundleWindow;
 end;

function TChooseBundleWindow.GetPalette: PPalette;
 const
  S: String[Length(CChooseBundleWindow)] = CChooseBundleWindow;
 begin
  GetPalette:=@S;
 end;

destructor TChooseBundleWindow.Done;
 begin
  List^.DeleteAll;

  Dispose(List, Done);

  inherited Done;
 end;

end.
