unit ccCmn;

interface
uses
     ccDepend,

     Objects,

     Wizard;

const
 dbgTokenizer           : TDebugger   = (Enabled: False; Prefix: 'ccTokenizer');
 dbgAtomCreate          : TDebugger   = (Enabled: False; Prefix: 'ccAtomCreate');
 dbgCodeExecute         : TDebugger   = (Enabled: False; Prefix: 'ccCodeExecute');
 dbgRecursion           : TDebugger   = (Enabled: False; Prefix: 'ccRecursion');
 dbgAPI                 : TDebugger   = (Enabled: False; Prefix: 'ccAPI');

 ScriptsPath            : PString     = nil;

implementation

end.