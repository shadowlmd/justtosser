unit PiperAPI;

interface
uses
     Objects,

     PlugAPI,
     PlugSIDE;

const
 pipecCheckName         = $1100;
 pipecCreateMessage     = $1101;
 pipecThrowOutMessage   = $1102;

type
 PPipeCheckNameBlock = ^TPipeCheckNameBlock;
 TPipeCheckNameBlock = packed record
  Name: PString;
  Linker: Pointer;
 end;

 PPipeCreateMessageBlock = ^TPipeCreateMessageBlock;
 TPipeCreateMessageBlock = packed record
  Name: PString;
  msg: Pointer;
  Ok: Boolean;
 end;

 PPipeThrowOutMessageBlock = ^TPipeThrowOutMessageBlock;
 TPipeThrowOutMessageBlock = packed record
  Name: PString;
  msg: Pointer;
 end;

procedure pipeCheckName(var Name: String; const Linker: Pointer);
function pipeCreateMessage(const Name: String; var msg: Pointer): Boolean;
procedure pipeThrowOutMessage(const Name: String; var msg: Pointer);

implementation

const
 Plugin         : Pointer                         = nil;
 HandleCommand  : TPluginHandleCommand            = nil;

{ FixPlugin }

function FixPlugin: Boolean;
 begin
  if Plugin = nil then
   begin
    Plugin:=jt.plugs.Seek('Piper');

    jt.plugs.GetPluginHandleCommand(Plugin, HandleCommand);

    if @HandleCommand = nil then
     Plugin:=nil;
   end;

  FixPlugin:=Plugin <> nil;
 end;

{ pipeCheckName }

procedure pipeCheckName(var Name: String; const Linker: Pointer);
 var
  Block: TPipeCheckNameBlock;
 begin
  if FixPlugin then
   begin
    Block.Name:=@Name;
    Block.Linker:=Linker;

    HandleCommand(pipecCheckName, Longint(@Block));
   end
  else
   jt.linker.Error(Linker, 'plugin "Piper" required');
 end;

{ pipeCreateMessage }

function pipeCreateMessage(const Name: String; var msg: Pointer): Boolean;
 var
  Block: TPipeCreateMessageBlock;
 begin
  if FixPlugin then
   begin
    Block.Name:=@Name;
    Block.Ok:=False;

    HandleCommand(pipecCreateMessage, Longint(@Block));

    msg:=Block.msg;

    pipeCreateMessage:=Block.Ok;
   end
  else
   pipeCreateMessage:=False;
 end;

{ pipeThrowOutMessage }

procedure pipeThrowOutMessage(const Name: String; var msg: Pointer);
 var
  Block: TPipeThrowOutMessageBlock;
 begin
  if FixPlugin then
   begin
    Block.Name:=@Name;
    Block.msg:=msg;

    HandleCommand(pipecThrowOutMessage, Longint(@Block));
   end;
 end;

end.