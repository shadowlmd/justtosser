unit StatCond;

interface
uses
     Objects,

     Wizard,

     PlugAPI,
     PlugSIDE,

     jtMHLcmn,

     StatCmn;

type
 TConditionResult = (crAccept, crReject, crUndefined);

 PCondition = ^TCondition;
 TCondition = object(TObject)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
  function CheckArea(const Area: Pointer): Boolean; virtual;
  function CheckLink(const Link: Pointer): Boolean; virtual;
 end;

 PAnyCondition = ^TAnyCondition;
 TAnyCondition = object(TCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
 end;

 PRegexpCondition = ^TRegexpCondition;
 TRegexpCondition = object(TCondition)
  re: Pointer;

  constructor Init(const Linker: Pointer; var Value: String);
  destructor Done; virtual;
 end;

 PAreaCondition = ^TAreaCondition;
 TAreaCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
  function CheckArea(const Area: Pointer): Boolean; virtual;
 end;

 PFromNameCondition = ^TFromNameCondition;
 TFromNameCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
 end;

 PFromAddressCondition = ^TFromAddressCondition;
 TFromAddressCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
 end;

 PToNameCondition = ^TToNameCondition;
 TToNameCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
 end;

 PSubjectCondition = ^TSubjectCondition;
 TSubjectCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
 end;

 PFromLinkCondition = ^TFromLinkCondition;
 TFromLinkCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
 end;

 PLinkCondition = ^TLinkCondition;
 TLinkCondition = object(TRegexpCondition)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
  function CheckLink(const Link: Pointer): Boolean; virtual;
 end;

 PNotCondition = ^TNotCondition;
 TNotCondition = object(TCondition)
  Condition: PCondition;

  constructor Init(const ACondition: PCondition);
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
  function CheckArea(const Area: Pointer): Boolean; virtual;
  function CheckLink(const Link: Pointer): Boolean; virtual;
  destructor Done; virtual;
 end;

 PConditions = ^TConditions;
 TConditions = object(TCollection)
  function Check(var LogRecord: TLogRecord): Boolean; virtual;
  function CheckArea(const Area: Pointer): Boolean; virtual;
  function CheckLink(const Link: Pointer): Boolean; virtual;
 end;

implementation

{ TCondition }

function TCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Abstract;
 end;

function TCondition.CheckArea(const Area: Pointer): Boolean;
 var
  Format: TAreaFormat;
 begin
  jt.area.GetFormat(Area, Format);

  CheckArea:=Format.Style = asEchomail;
 end;

function TCondition.CheckLink(const Link: Pointer): Boolean;
 begin
  CheckLink:=True;
 end;

{ TAnyCondition }

function TAnyCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=True;
 end;

{ TRegexpCondition }

constructor TRegexpCondition.Init(const Linker: Pointer; var Value: String);
 begin
  inherited Init;

  jt.CompileRegExp(jt.linker.ParseStringToken(Linker, Value), re, Linker, False);
 end;

destructor TRegexpCondition.Done;
 begin
  jt.DestroyRegExp(re);

  inherited Done;
 end;

{ TAreaCondition }

function TAreaCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstMessage = 0) or jt.re.MatchStr(re, lrGetArea(LogRecord), False);
 end;

function TAreaCondition.CheckArea(const Area: Pointer): Boolean;
 begin
  CheckArea:=jt.re.MatchStr(re, jt.area.GetName(Area)^, False) and inherited CheckArea(Area);
 end;

{ TFromNameCondition }

function TFromNameCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstMessage = 0) or jt.re.MatchStr(re, lrGetFromName(LogRecord), False);
 end;

{ TFromAddressCondition }

function TFromAddressCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstMessage = 0) or jt.re.MatchStr(re, lrGetFromAddress(LogRecord), False);
 end;

{ TToNameCondition }

function TToNameCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstMessage = 0) or jt.re.MatchStr(re, lrGetToName(LogRecord), False);
 end;

{ TSubjectCondition }

function TSubjectCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstMessage = 0) or jt.re.MatchStr(re, lrGetSubject(LogRecord), False);
 end;

{ TFromLinkCondition }

function TFromLinkCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstMessage = 0) or jt.AddressMatchRegExp(re, lrGetFromLink(LogRecord));
 end;

{ TToLinkCondition }

function TLinkCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=(LogRecord.SourceType and mstLink = 0) or jt.AddressMatchRegExp(re, lrGetLink(LogRecord));
 end;

function TLinkCondition.CheckLink(const Link: Pointer): Boolean;
 var
  Address: TAddress;
 begin
  jt.link.GetAddress(Link, Address);

  CheckLink:=jt.AddressMatchRegExp(re, @Address);
 end;

{ TNotCondition }

constructor TNotCondition.Init(const ACondition: PCondition);
 begin
  inherited Init;

  Condition:=ACondition;
 end;

function TNotCondition.Check(var LogRecord: TLogRecord): Boolean;
 begin
  Check:=not Condition^.Check(LogRecord);
 end;

function TNotCondition.CheckArea(const Area: Pointer): Boolean;
 begin
  CheckArea:=not Condition^.CheckArea(Area);
 end;

function TNotCondition.CheckLink(const Link: Pointer): Boolean;
 begin
  CheckLink:=not Condition^.CheckLink(Link);
 end;

destructor TNotCondition.Done;
 begin
  Dispose(Condition, Done);

  inherited Done;
 end;

{ TConditions }

function TConditions.Check(var LogRecord: TLogRecord): Boolean;
 var
  K: Longint;
 begin
  for K:=0 to Count - 1 do
   if not PCondition(At(K))^.Check(LogRecord) then
    begin
     Check:=False;

     Exit;
    end;

  Check:=True;
 end;

function TConditions.CheckArea(const Area: Pointer): Boolean;
 var
  K: Longint;
 begin
  for K:=0 to Count - 1 do
   if not PCondition(At(K))^.CheckArea(Area) then
    begin
     CheckArea:=False;

     Exit;
    end;

  CheckArea:=True;
 end;

function TConditions.CheckLink(const Link: Pointer): Boolean;
 var
  K: Longint;
 begin
  for K:=0 to Count - 1 do
   if not PCondition(At(K))^.CheckLink(Link) then
    begin
     CheckLink:=False;

     Exit;
    end;

  CheckLink:=True;
 end;

end.