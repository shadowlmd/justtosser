unit ti;

interface
uses
     Objects,

     Strings,

     Wizard,

     Config,

     jtMSG,
     jtMHLcmn;

procedure PickupTechInfo(const msg: PMessage);
procedure DropTechInfo(const msg: PMessage);
procedure DoTechInfo(const Link: PLink; const Area: PArea; const msg: PMessage; const FromAddress: PAddress);

implementation
uses
     HostAPI,

     PlugSIDE,

     oml;

{ PickupTechInfo }

procedure PickupTechInfo(const msg: PMessage);
 var
  Seenby: PSeenby;
  Path: PPath;
  SeenbySize, PathSize: Longint;
  Point, NewPoint: Longint;
  Parser: PStreamParser;
  Buffer: array[0..100] of Char;
  S, Token: String;
  rc: xInteger;
 procedure DoTechInfo(const Target: PCollection);
  var
   Net: System.Integer;
   TechInfo: PTechInfo;
   K, L: Byte;
  begin
   if Point = -1 then
    Point:=NewPoint;

   if S[0] = #0 then
    Exit;

   Net:=0;

   repeat
    K:=Pos(' ', S);

    if K = 0 then
     K:=Length(S);

    L:=K;

    while (S[L] = ' ') and (L > 0) do Dec(L);

    Token:=Copy(S, 1, L);

    S:=Copy(S, K + 1, 255);

    if Token[0] <> #0 then
     begin
      K:=Pos('/', Token);

      New(TechInfo);

      if K = 0 then
       begin
        Val(Token, TechInfo^.Node, rc);

        TechInfo^.Net:=Net;
       end
      else
       begin
        Val(Copy(Token, 1, K - 1), TechInfo^.Net, rc);

        if rc = 0 then
         Val(Copy(Token, K + 1, 255), TechInfo^.Node, rc);

        Net:=TechInfo^.Net;
       end;

      if rc = 0 then
       Target^.Insert(TechInfo)
      else
       Dispose(TechInfo);
     end;
   until S[0] = #0;
  end;
 var
  K: Byte;
 begin
  Seenby:=msg^.Storage^.GetData('Seenby');
  Path:=msg^.Storage^.GetData('Path');

  if Seenby = nil then
   begin
    Seenby:=New(PSeenby, Init($10, $10));

    msg^.Storage^.Add('Seenby', Seenby, svcstSeenby);
   end;

  if Path = nil then
   begin
    Path:=New(PPath, Init($10, $10));

    msg^.Storage^.Add('Path', Path, svcstPath);
   end;

  SeenbySize:=Longint(msg^.Storage^.GetData('Seenby.Size'));
  PathSize:=Longint(msg^.Storage^.GetData('Path.Size'));

  Parser:=msg^.CreateParser(False);

  Parser^.SetTextPos(0);

  Point:=-1;

  while not Parser^.EndOfMessage do
   begin
    NewPoint:=Parser^.GetTextPos;

    Parser^.GetStringPChar(Buffer, SizeOf(Buffer));

    case Buffer[0] of
     'S':
      if StrLComp(@Buffer[1], 'EEN-BY: ', 8) = 0 then
       begin
        K:=9;

        while Buffer[K] = ' ' do Inc(K);

        S:=StrPas(@Buffer[K]);

        Inc(SeenbySize, K + Length(S) + 1);

        DoTechInfo(SeenBy);
       end;
     #1:
      if StrLComp(@Buffer[1], 'PATH: ', 6) = 0 then
       begin
        K:=7;

        while Buffer[K] = ' ' do Inc(K);

        S:=StrPas(@Buffer[K]);

        Inc(PathSize, K + Length(S) + 1);

        DoTechInfo(Path);
       end;
    end;
   end;

  if Point <> -1 then
   begin
    Parser^.SetTextPos(Point);

    Parser^.TruncateText;

    msg^.Storage^.Add('Seenby.Size', Pointer(SeenbySize), nil);
    msg^.Storage^.Add('Path.Size', Pointer(PathSize), nil);
   end;

  msg^.DestroyParser(Parser);
 end;

{ DropTechInfo }

procedure DropTechInfo(const msg: PMessage);
 var
  Prefix, Line, S: String;
  LastNet: Longint;
 procedure Flush;
  const
   CR: Char = #13;
  begin
   msg^.Text^.Write(Line[1], Length(Line));

   msg^.Text^.Write(CR, SizeOf(CR));
  end;
 procedure DoTechInfo(const TechInfo: PTechInfo); far;
  begin
   if TechInfo^.Net = LastNet then
    S:=' ' + Long2Str(TechInfo^.Node)
   else
    begin
     S:=' ' + Long2Str(TechInfo^.Net) + '/' + Long2Str(TechInfo^.Node);

     LastNet:=TechInfo^.Net;
    end;

   if Length(Line) + Length(S) > 78 then
    begin
     Flush;

     Line:=Prefix;

     LastNet:=-1;

     DoTechInfo(TechInfo);
    end
   else
    Line:=Line + S;
  end;
 var
  TechInfo: PCollection;
  CROrLF: Char;
 begin
  if msg^.Text^.GetSize >= 1 then
   begin
    msg^.Text^.Seek(msg^.Text^.GetSize - 1);

    msg^.Text^.Read(CROrLF, SizeOf(CROrLF));

    if not (CROrLF in [#13, #10]) then
     begin
      CROrLF:=#13;

      msg^.Text^.Seek(msg^.Text^.GetSize);

      msg^.Text^.Write(CROrLF, SizeOf(CROrLF));
     end;
   end;

  msg^.Text^.Seek(msg^.Text^.GetSize);

  TechInfo:=msg^.Storage^.GetData('Seenby');

  if TechInfo <> nil then
   begin
    Prefix:='SEEN-BY:';
    Line:='SEEN-BY:';
    LastNet:=-1;

    TechInfo^.ForEach(@DoTechInfo);

    if Length(Line) > Length(Prefix) then
     Flush;

    TechInfo^.FreeAll;

    msg^.Storage^.Remove('Seenby.Size');
   end;

  TechInfo:=msg^.Storage^.GetData('Path');

  if TechInfo <> nil then
   begin
    Prefix:=#1'PATH:';
    Line:=#1'PATH:';
    LastNet:=-1;

    TechInfo^.ForEach(@DoTechInfo);

    if Length(Line) > Length(Prefix) then
     Flush;

    TechInfo^.FreeAll;

    msg^.Storage^.Remove('Path.Size');
   end;
 end;

{ DoTechInfo }

procedure DoTechInfo(const Link: PLink; const Area: PArea; const msg: PMessage; const FromAddress: PAddress);
 var
  Seenby: PSeenby;
  Path: PPath;
 procedure AddSeenby(const ALink: PLink); far;
  var
   LinkArea: PLinkArea;
   TechInfo: PTechInfo;
   TI: TTechInfo;
  begin
   ALink^.Storage^.Add('WasInSeenby', Pointer(0), nil);

   if (Link = ALink) or (ALink^.Address.Point <> 0) then
    Exit;

   LinkArea:=ALink^.SeekArea(Area);

   if (LinkArea = nil) or (not LinkArea^.IsSubscribed) or LinkArea^.IsPassive then
    Exit;

   TI.Net:=ALink^.Address.Net;
   TI.Node:=ALink^.Address.Node;

   TechInfo:=Seenby^.Lookup(TI);

   if TechInfo = nil then
    begin
     New(TechInfo);

     TechInfo^:=TI;

     Seenby^.Insert(TechInfo);
    end
   else
    ALink^.Storage^.Add('WasInSeenby', Pointer(1), nil);
  end;
 var
  TechInfo: PTechInfo;
  Address: TAddress;
 begin
  Seenby:=msg^.Storage^.GetData('Seenby');
  Path:=msg^.Storage^.GetData('Path');

  if Seenby = nil then
   begin
    Seenby:=New(PSeenby, Init($10, $10));

    msg^.Storage^.Add('Seenby', Seenby, svcstSeenby);
   end;

  if Path = nil then
   begin
    Path:=New(PPath, Init($10, $10));

    msg^.Storage^.Add('Path', Path, svcstPath);
   end;

  Links^.ForEach(@AddSeenby);

  if (Link <> nil) and (Link^.Aka.Point = 0) then
   begin
    TechInfo:=Path^.At(Path^.Count - 1);

    if (TechInfo = nil) or (TechInfo^.Net <> Link^.Aka.Net) or (TechInfo^.Node <> Link^.Aka.Node) then
     begin
      New(TechInfo);

      TechInfo^.Net:=Link^.Aka.Net;
      TechInfo^.Node:=Link^.Aka.Node;

      Path^.Insert(TechInfo);
     end;
   end;

  if FromAddress <> nil then
   begin
    TechInfo:=Path^.At(Path^.Count - 1);

    if (TechInfo = nil) or (TechInfo^.Net <> FromAddress^.Net) or (TechInfo^.Node <> FromAddress^.Node) then
     begin
      New(TechInfo);

      TechInfo^.Net:=FromAddress^.Net;
      TechInfo^.Node:=FromAddress^.Node;

      Path^.Insert(TechInfo);

      New(TechInfo);

      TechInfo^.Net:=FromAddress^.Net;
      Techinfo^.Node:=FromAddress^.Node;

      Seenby^.Insert(TechInfo);
     end;
   end;
 end;

end.