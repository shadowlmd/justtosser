unit LinkAPI;

interface

type
 PLinkerMessage = ^TLinkerMessage;
 TLinkerMessage = packed record
  No: Longint;
  Global: Longint;
  MSGIDCRC: Longint;
  REPLYCRC: Longint;

  Owner: PLinkerMessage;
  ChildFirst: PLinkerMessage;
  ChildLast: PLinkerMessage;
  ChildCount: Word;
  Next: PLinkerMessage;

  Additional: Pointer;
 end;

const
 llmbbfNone             = $00000000;
 llmbbfMsgLike          = $00000001;
 llmbbfBranchLimit      = $00000002;

implementation

end.