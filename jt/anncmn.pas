unit AnnCmn;

interface
uses
     Objects,

     PlugUTIL;

const
 AnnouncerName                          = 'Announcer';
 AnnouncerVersion                       = 1;

 AnnouncerPlugin        : Pointer       = nil;

 AnnouncerPerform                       = $1000;

 AreaActions            : String        = '';

 rf                     : Pointer       = nil;

 Debugger               : TDebugger     = (Enabled: False; Prefix: 'dbg' + AnnouncerName);

implementation

end.