unit ccCmn;

interface
uses
     ccDepend,

     Wizard;

const
 dbgTokenizer           : TDebugger   = (Enabled: False; Prefix: 'ccTokenizer');
 dbgAtomCreate          : TDebugger   = (Enabled: False; Prefix: 'ccAtomCreate');
 dbgCodeExecute         : TDebugger   = (Enabled: False; Prefix: 'ccCodeExecute');
 dbgRecursion           : TDebugger   = (Enabled: False; Prefix: 'ccRecursion');
 dbgAPI                 : TDebugger   = (Enabled: False; Prefix: 'ccAPI');

implementation

end.