unit Formats;

{.$DEFINE DEBUGFORMATSREGISTER}

interface
uses
     Objects,

     Wizard,

     Storage,

     PlugAPI,
     PlugSIDE;

type
 PFormatReaders = ^TFormatReaders;
 TFormatReaders = object(TStringCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 public
  procedure Register(const FormatReader: PFormatReader);
  function Seek(const Name: String): PFormatReader;
  function Ident(const FName: String): PFormatReader;
 end;

 PFormatWriters = ^TFormatWriters;
 TFormatWriters = object(TStringCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 public
  procedure Register(const FormatWriter: PFormatWriter);
  function Seek(const Name: String): PFormatWriter;
 end;

 PFormatPreprocessors = ^TFormatPreprocessors;
 TFormatPreprocessors = object(TStringCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 public
  procedure Register(const FormatPreprocessor: PFormatPreprocessor);
  function Seek(const Name: String): PFormatPreprocessor;
 end;

 PFormatPostprocessors = ^TFormatPostprocessors;
 TFormatPostprocessors = object(TStringCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 public
  procedure Register(const FormatPostprocessor: PFormatPostprocessor);
  function Seek(const Name: String): PFormatPostprocessor;
 end;

 PFormatOutprocessors = ^TFormatOutprocessors;
 TFormatOutprocessors = object(TStringCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function KeyOf(Item: Pointer): Pointer; virtual;
 public
  procedure Register(const FormatOutprocessor: PFormatOutprocessor);
  function Seek(const Name: String): PFormatOutprocessor;
 end;

const
 FormatReaders          : PFormatReaders        = nil;
 FormatWriters          : PFormatWriters        = nil;
 FormatPreprocessors    : PFormatPreprocessors  = nil;
 FormatPostprocessors   : PFormatPostprocessors = nil;
 FormatOutprocessors    : PFormatOutprocessors  = nil;

procedure frInit;
procedure frDone;

implementation
uses
     Plugins,

     HostAPI;

{ TFormatReaders }

procedure TFormatReaders.FreeItem(Item: Pointer);
 begin
  if PFormatReader(Item)^.st <> nil then
   Dispose(PStorage(PFormatReader(Item)^.st), Done);
 end;

function TFormatReaders.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PFormatReader(Item)^.Name;
 end;

{ public methods }

procedure TFormatReaders.Register(const FormatReader: PFormatReader);
 var
  Index: xInteger;
 begin
  {$IFDEF DEBUGFORMATSREGISTER}
  LogWrite('~', 'ReaderRegister "' + FormatReader^.Name^ + '" by ' + PPlugin(FormatReader^.Plugin)^.PluginInformation.Name);
  {$ENDIF}

  if Search(FormatReader^.Name, Index) then
   SetError(PPlugin(FormatReader^.Plugin)^.PluginInformation.Name + ' try to register duplicate format reader "' +
    FormatReader^.Name^ + '"')
  else
   AtInsert(Index, FormatReader);
 end;

function TFormatReaders.Seek(const Name: String): PFormatReader;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

function TFormatReaders.Ident(const FName: String): PFormatReader;
 function Perform(const Reader: PFormatReader): Boolean; far;
  begin
   Perform:=Reader^.Ident(FName);
  end;
 begin
  Ident:=FirstThat(@Perform);
 end;

{ TFormatWriters }

procedure TFormatWriters.FreeItem(Item: Pointer);
 begin
  if PFormatWriter(Item)^.st <> nil then
   Dispose(PStorage(PFormatWriter(Item)^.st), Done);
 end;

function TFormatWriters.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PFormatWriter(Item)^.Name;
 end;

{ public methods }

procedure TFormatWriters.Register(const FormatWriter: PFormatWriter);
 var
  Index: xInteger;
 begin
  {$IFDEF DEBUGFORMATSREGISTER}
  LogWrite('~', 'WriterRegister "' + FormatWriter^.Name^ + '" by ' + PPlugin(FormatWriter^.Plugin)^.PluginInformation.Name);
  {$ENDIF}

  if Search(FormatWriter^.Name, Index) then
   SetError(PPlugin(FormatWriter^.Plugin)^.PluginInformation.Name + ' try to register duplicate format writer "' +
    FormatWriter^.Name^ + '"')
  else
   AtInsert(Index, FormatWriter);
 end;

function TFormatWriters.Seek(const Name: String): PFormatWriter;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

{ TFormatPreprocessors }

procedure TFormatPreprocessors.FreeItem(Item: Pointer);
 begin
  if PFormatPreprocessor(Item)^.st <> nil then
   Dispose(PStorage(PFormatPreprocessor(Item)^.st), Done);
 end;

function TFormatPreprocessors.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PFormatPreprocessor(Item)^.Name;
 end;

{ public methods }

procedure TFormatPreprocessors.Register(const FormatPreprocessor: PFormatPreprocessor);
 var
  Index: xInteger;
 begin
  {$IFDEF DEBUGFORMATSREGISTER}
  LogWrite('~', 'PreprocessRegister "' + FormatPreprocessor^.Name^ + '" by ' + PPlugin(FormatPreprocessor^.Plugin)^.
   PluginInformation.Name);
  {$ENDIF}

  if Search(FormatPreprocessor^.Name, Index) then
   SetError(PPlugin(FormatPreprocessor^.Plugin)^.PluginInformation.Name + ' try to register duplicate format preprocessor "' +
    FormatPreprocessor^.Name^ + '"')
  else
   AtInsert(Index, FormatPreprocessor);
 end;

function TFormatPreprocessors.Seek(const Name: String): PFormatPreprocessor;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

{ TFormatPostprocessors }

procedure TFormatPostprocessors.FreeItem(Item: Pointer);
 begin
  if PFormatPostprocessor(Item)^.st <> nil then
   Dispose(PStorage(PFormatPostprocessor(Item)^.st), Done);
 end;

function TFormatPostprocessors.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PFormatPostprocessor(Item)^.Name;
 end;

{ public methods }

procedure TFormatPostprocessors.Register(const FormatPostprocessor: PFormatPostprocessor);
 var
  Index: xInteger;
 begin
  {$IFDEF DEBUGFORMATSREGISTER}
  LogWrite('~', 'PostprocessRegister "' + FormatPostprocessor^.Name^ + '" by ' + PPlugin(FormatPostprocessor^.Plugin)^.
   PluginInformation.Name);
  {$ENDIF}

  if Search(FormatPostprocessor^.Name, Index) then
   SetError(PPlugin(FormatPostprocessor^.Plugin)^.PluginInformation.Name + ' try to register duplicate format preprocessor "' +
    FormatPostprocessor^.Name^ + '"')
  else
   AtInsert(Index, FormatPostprocessor);
 end;

function TFormatPostprocessors.Seek(const Name: String): PFormatPostprocessor;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

{ TFormatOutprocessors }

procedure TFormatOutprocessors.FreeItem(Item: Pointer);
 begin
{
  LogWrite('~', 'opfreeitem: self' + HexPtr(@Self) +
                           ' item' + HexPtr(Item) +
                           ' name' + PFormatOutprocessor(Item)^.Name^ +
                             ' st' + HexPtr(PFormatOutprocessor(Item)^.st));
}
  if PFormatOutprocessor(Item)^.st <> nil then
   Dispose(PStorage(PFormatOutprocessor(Item)^.st), Done);
 end;

function TFormatOutprocessors.KeyOf(Item: Pointer): Pointer;
 begin
  KeyOf:=PFormatOutprocessor(Item)^.Name;
 end;

{ public methods }

procedure TFormatOutprocessors.Register(const FormatOutprocessor: PFormatOutprocessor);
 var
  Index: xInteger;
 begin
  {$IFDEF DEBUGFORMATSREGISTER}
  LogWrite('~', 'OutprocessRegister "' + FormatOutprocessor^.Name^ + '" by ' + PPlugin(FormatOutprocessor^.Plugin)^.
   PluginInformation.Name);
  {$ENDIF}

  if Search(FormatOutprocessor^.Name, Index) then
   SetError(PPlugin(FormatOutprocessor^.Plugin)^.PluginInformation.Name + ' try to register duplicate format outprocessor "' +
    FormatOutprocessor^.Name^ + '"')
  else
   AtInsert(Index, FormatOutprocessor);
 end;

function TFormatOutprocessors.Seek(const Name: String): PFormatOutprocessor;
 var
  Index: xInteger;
 begin
  if Search(@Name, Index) then
   Seek:=At(Index)
  else
   Seek:=nil;
 end;

{ frInit }

procedure frInit;
 begin
  FormatReaders:=New(PFormatReaders, Init($10, $10));
  FormatWriters:=New(PFormatWriters, Init($10, $10));
  FormatPreprocessors:=New(PFormatPreprocessors, Init($10, $10));
  FormatPostprocessors:=New(PFormatPostprocessors, Init($10, $10));
  FormatOutprocessors:=New(PFormatOutprocessors, Init($10, $10));
 end;

{ frDone }

procedure frDone;
 begin
  Dispose(FormatOutprocessors, Done);
  Dispose(FormatPostprocessors, Done);
  Dispose(FormatPreprocessors, Done);
  Dispose(FormatWriters, Done);
  Dispose(FormatReaders, Done);
 end;

end.
