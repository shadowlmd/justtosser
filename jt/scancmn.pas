unit ScanCmn;

interface
uses
     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     ScanAPI;

type
 TReportMode = (rmNone, rmShort, rmDetail);

var
 Callbacks              : array[TScannerAction] of PCallbacks;

const
 HighwaterDebugger      : TDebugger = (Enabled: False; Prefix: 'scnHighwater');

 ScanDelta              : Longint   = 3;

implementation

end.