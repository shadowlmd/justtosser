{$I-}
unit Compress;

interface
uses
     Objects,

     Wizard,

     Common,
     Debug;

type
 PIdent = ^TIdent;
 TIdent = array[0..65521] of Byte;

 PArchiver = ^TArchiver;
 TArchiver = object(TObject)
  Name, Add, Extract: PString;
  IdentOffset, IdentSize: Longint;
  Ident: PIdent;

  function Valid(var RC: String): Boolean; virtual;
  destructor Done; virtual;
 end;

 PArchivers = ^TArchivers;
 TArchivers = object(TCollection)
  function Identify(const Stream: PStream): PArchiver;
  function Lookup(Name: String): PArchiver;
 end;

var
 Archivers: PArchivers;

procedure aInit;
procedure aDone;

implementation
uses
     Linker,
     LinkerEx,

     Cfg;

{ TArchiver }

function TArchiver.Valid(var RC: String): Boolean;
 begin
  Valid:=False;

  if Name = nil then
   RC:='name of archiver must be defined'
  else
   if Add = nil then
    RC:='ADD keyword must be defined'
   else
    if Extract = nil then
     RC:='EXTRACT keyword must be defined'
    else
     if IdentSize = 0 then
      RC:='IDENT must be defined'
     else
      Valid:=True;
 end;

destructor TArchiver.Done;
 begin
  if IdentSize <> 0 then
   FreeMem(Ident, IdentSize);

  DisposeStr(Extract);
  DisposeStr(Add);
  DisposeStr(Name);

  inherited Done;
 end;

{ aInit }

procedure aInit;
 var
  F: Text;
  Ex: PLinkerEx;
 begin
  dbgStartup('compresslinker init');

  Archivers:=New(PArchivers, Init($10, $10));

  Ex:=New(PLinkerExSimple, InitSingle(Configuration.CompressCfg^));

  Dispose(New(PCompressLinker, Parse(Ex)));

  Dispose(Ex, Done);
 end;

{ aDone }

procedure aDone;
 begin
  Dispose(Archivers, Done);
 end;

{ TArchiver }

function TArchivers.Identify(const Stream: PStream): PArchiver;
 function IdentifyArchiver(const Archiver: PArchiver): Boolean; far;
  var
   Ident: PIdent;
   K: Word;
  begin
   if Stream^.Status <> stOk then
    Stream^.Reset;

   if Archiver^.IdentOffset < 0 then
    Stream^.Seek(Stream^.GetSize + Archiver^.IdentOffset)
   else
    Stream^.Seek(Archiver^.IdentOffset);

   if Stream^.GetSize - Stream^.GetPos < Archiver^.IdentSize then
    IdentifyArchiver:=False
   else
    begin
     GetMem(Ident, Archiver^.IdentSize);

     Stream^.Read(Ident^, Archiver^.IdentSize);

     if Stream^.Status <> stOk then
      IdentifyArchiver:=False
     else
      begin
       IdentifyArchiver:=True;

       for K:=0 to Archiver^.IdentSize - 1 do
        if Ident^[K] <> Archiver^.Ident^[K] then
         begin
          IdentifyArchiver:=False;

          Break;
         end;
      end;

     FreeMem(Ident, Archiver^.IdentSize);
    end;
  end;
 begin
  Identify:=FirstThat(@IdentifyArchiver);
 end;

function TArchivers.Lookup(Name: String): PArchiver;
 function LookupArchiver(const Archiver: PArchiver): Boolean; far;
  begin
   LookupArchiver:=Archiver^.Name^ = Name;
  end;
 begin
  StUpcaseEx(Name);

  Lookup:=FirstThat(@LookupArchiver);
 end;

end.