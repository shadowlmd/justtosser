unit bclToss;

interface
uses
     PlugSIDE,
     PlugAPI,

     Objects,

     bclAcc,
     bclBCL,

     jtMHLcmn,

     Wizard;

function PreprocessBundle(const FName: String): Boolean; export;
function PreprocessIsOur(const FName: String): Boolean; export;

const
 fmtFormatName: String[3] = 'BCL';

 Preprocessor: PlugSIDE.TFormatPreprocessor = (
  Name: @fmtFormatName;
  Plugin: nil;
  st: nil;

  Preprocess: PreprocessBundle;
  IsOur: PreprocessIsOur);

implementation

{ PreprocessBundle }

function PreprocessBundle(const FName: String): Boolean;
 var
  Stream: PStream;
  Reader: PBCLReader;
  Address: TAddress;
  Link: Pointer;
  BCL: PLinkBCL;
  rc: String;
 begin
  PreprocessBundle:=False;

  if not PreprocessIsOur(FName) then
   Exit;

  Stream:=New(PDosStream, Init(FName, stOpen));

  if Stream^.Status = stOk then
   begin
    Reader:=New(PBCLReader, Init(Stream, rc));

    if Reader <> nil then
     begin
      Reader^.GetLinkAddress(Address);

      Link:=jt.link.Seek(Address);

      if Link <> nil then
       begin
        case Reader^.Mode of
         bmList: jt.LogWrite('<', JustFileName(FName) + ': ' + AddressToStrEx(Address) + '  list, ' +
                                                               Size2KB(Stream^.GetSize));
         bmUpdate: jt.LogWrite('<', JustFileName(FName) + ': ' + AddressToStrEx(Address) + '  update, ' +
                                                               Size2KB(Stream^.GetSize));
        end;

        BCL:=LinksBCL^.Open(Link);

        Dispose(Reader, Done);

        Reader:=nil;

        Dispose(Stream, Done);

        Stream:=nil;

        BCL^.LoadBCL(FName, False, True);

        if EraseFile(FName) then
         PreprocessBundle:=True
        else
         begin
          jt.Report('Unable to erase ' + FName, True);

          PreprocessBundle:=False;
         end;
       end
      else
       jt.LogWrite('?', 'Unknown link ' + AddressToStrEx(Address));

      if Reader <> nil then
       Dispose(Reader, Done);
     end
    else
     jt.LogWrite('?', 'Unable to read ' + FName + ': ' + rc);
   end
  else
   jt.LogWrite('?', 'Unable to open ' + FName + ', rc=' + Long2Str(Stream^.Status));

  if Stream <> nil then
   Dispose(Stream, Done);
 end;

{ PreprocessIsOur }

function PreprocessIsOur(const FName: String): Boolean;
 begin
  PreprocessIsOur:=StUpcase(JustExtension(FName)) = 'BCL';
 end;

end.