unit dchkCmn;

interface
uses
     ccAPI;

const
 DupeCheckerFlush                               = $1000;
 DupeCheckerDumpDupeBase                        = $1001;

 DupeCheckerPlugin              : Pointer       = nil;

 DupeCheckerResourceFile        : Pointer       = nil;
 DupeCheckerArea                : Pointer       = nil;
 DupeCheckerLimit               : Longint       = -1;
 DupeCheckerMode                : (dcmUnited, dcmSeparated, dcmUndefined) = dcmUndefined;
 DupeCheckerDupLimit            : Pointer       = nil;
 DupeCheckerFlushInterval       : Longint       = -1;
 DupeCheckerDisable             : Boolean       = False;
 DupeCheckerDupDisable          : Pointer       = nil;

var
 DupeCheckerMovedHook           : PccHook;
 DupeCheckerKilledHook          : PccHook;

implementation

end.
