unit frCmn;

interface
uses
     PlugAPI,
     PlugSIDE,
     PlugUTIL,

     Objects,

     frOrder,
     frQueue;

const
 fwdreqFlush                                    = $1000;
 fwdreqInfo                                     = $1001;

 fwdreqPlugin           : Pointer               = nil;
 fwdreqForceCompile     : Boolean               = False;
 fwdreqOrder            : PForwardRequestOrder  = nil;
 fwdreqQueue            : PForwardRequestQueue  = nil;
 fwdreqrf               : Pointer               = nil; { resourcefile }
 fwdreqDefaultTimeout   : Longint               = 7;
 fwdreqDefaultFormat    : PAreaFormat           = nil;
 fwdreqMaxRequests      : Longint               = 0;

 restNoAVAIL            : Pointer               = nil; { restriction }
 restNoFAVAIL           : Pointer               = nil; { restriction }
 restNoAQUERY           : Pointer               = nil; { restriction }
 restUnconditional      : Pointer               = nil; { restriction }
 restMaxRequestsBy      : Pointer               = nil; { restriction }
 restMaxRequestsTo      : Pointer               = nil; { restriction }

 //from todo
 restDefaultDesc        : Pointer               = nil; { restriction }

 Debugger               : TDebugger = (Enabled: False; Prefix: 'dbgFwdReq');

implementation

end.