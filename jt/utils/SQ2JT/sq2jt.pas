uses
     Objects,
     Drivers,

     Wizard,

     skCommon;

const
 Title                  = 'Squish/Partoss to JT configs converter';
 Version                = '1.3';

type
 TAreaType = (atNetmail, atEchomail, atLocal);
 TAreaStyle = (asMSG, asSquish, asPT);
 TSubscribeMode = (smRW, smRO, smWO);

 PArea = ^TArea;
 TArea = object(TObject)
  AreaType: TAreaType;
  AreaStyle: TAreaStyle;
  Echotag, Path, Desc: String;
  MaxDays, MaxMsgs: Longint;
  Uplink: TAddress;
 end;

 PLinkArea = ^TLinkArea;
 TLinkArea = object(TObject)
  Area: PArea;
  SubscribeMode: TSubscribeMode;
 end;

 PLink = ^TLink;
 TLink = object(TCollection)
  Address: TAddress;
 end;

 PAddresses = ^TAddresses;
 TAddresses = object(TCollection)
  procedure FreeItem(Item: Pointer); virtual;
  function Check(const Address: TAddress): Boolean;
 end;

{ TAddresses }

procedure TAddresses.FreeItem(Item: Pointer);
 begin
  Dispose(PAddress(Item));
 end;

function TAddresses.Check(const Address: TAddress): Boolean;
 function DoCheck(const AAddress: PAddress): Boolean; far;
  begin
   DoCheck:=AddressEqu(Address, AAddress^);
  end;
 begin
  Check:=FirstThat(@DoCheck) <> nil;
 end;

var
 S                      : String;
 S1                     : String;
 Su                     : String;
 Echotag                : String;
 Path                   : String;
 Desc                   : String;

 MaxDays                : Longint;
 MaxMsgs                : Longint;
 Line                   : Longint;

 SubscribeMode          : TSubscribeMode;

 Areas                  : PCollection;
 Links                  : PCollection;

 MainAddress            : TAddress;
 Aka                    : TAddress;
 Last                   : TAddress;

 AreaStyle              : TAreaStyle;
 AreaType               : TAreaType;

 I                      : Text;
 A                      : Text;
 L                      : Text;

 Uplinks                : PAddresses;
 Area                   : PArea;
 Mode                   : (pmNormal, pmDesc);

{ Error }

procedure Error(const S: String);
 begin
  PrintStr(S + #13#10);

  Halt(255);
 end;

{ AddLink }

procedure AddLink(const LinkAddress: String; const Mode: TSubscribeMode);
 var
  Link: PLink;
  Address: TAddress;
  LinkArea: PLinkArea;
 function Search(const Link: PLink): Boolean; far;
  begin
   Search:=AddressCompare(Address, Link^.Address) = 0;
  end;
 function SearchLinkArea(const LinkArea: PLinkArea): Boolean; far;
  begin
   SearchLinkArea:=Area = LinkArea^.Area;
  end;
 begin
  if IsCleanAddress(Last) then
   begin
    Last:=Aka;

    if IsCleanAddress(Last) then
     Last:=MainAddress;
   end;

  Address:=Last;

  StrToAddress(LinkAddress, Address);

  Last:=Address;

  Last.Point:=0;

  if (Address.Zone = 0) or (Address.Net = 0) then
   PrintStr('possible wrong address ' + AddressToStr(Address) + ' ("' + LinkAddress + '")'#13#10);

  Link:=Links^.FirstThat(@Search);

  if Link = nil then
   begin
    Link:=New(PLink, Init($10, $10));

    Link^.Address:=Address;

    Links^.Insert(Link);
   end;

  LinkArea:=Link^.FirstThat(@SearchLinkArea);

  if (LinkArea = nil) or (LinkArea^.SubscribeMode = smRW) then
   begin
    if LinkArea <> nil then
     Link^.Free(LinkArea);

    LinkArea:=New(PLinkArea, Init);

    LinkArea^.Area:=Area;
    LinkArea^.SubscribeMode:=Mode;

    Link^.Insert(LinkArea);
   end;

  if Uplinks^.Check(Address) and IsCleanAddress(Area^.Uplink) then
   Area^.Uplink:=Address;
 end;

{ DoHeader }

procedure DoHeader(var F: Text);
 begin
  WriteLn(F, '; ', Title, ' v', Version, ', created at ' + GetBinkDateTime + ', configuration file');
 end;

{ MakeAreas }

procedure MakeAreas;
 procedure MakeArea(const Area: PArea); far;
  begin
   WriteLn(A);

   WriteLn(A, 'Area "', StUpcase(Area^.Echotag), '"');

   if Area^.Desc <> '' then
    WriteLn(A, ' Desc "', Area^.Desc, '"');

   Write(A, ' Base ');

   case Area^.AreaType of
    atNetmail: Write(A, 'Netmail ');
    atEchomail: Write(A, 'Echomail ');
    atLocal: Write(A, 'Local ');
   end;

   case Area^.AreaStyle of
    asMSG: Write(A, 'MSG ');
    asSquish: Write(A, 'Squish ');
    asPT: Write(A, 'PT ');
   end;

   WriteLn(A, '"', Area^.Path, '"');

   if not IsCleanAddress(Area^.Uplink) then
    WriteLn(A, ' Uplink ', AddressToStrEx(Area^.Uplink));
  end;
 begin
  DoHeader(A);

  Areas^.ForEach(@MakeArea);
 end;

{ MakeLinks }

procedure MakeLinks;
 procedure MakeLink(const Link: PLink); far;
  procedure MakeLinkArea(const LinkArea: PLinkArea); far;
   var
    ACS: String;
   begin
    case LinkArea^.SubscribeMode of
     smRW: ACS:='RW';
     smRO: ACS:='R';
     smWO: ACS:='W';
    end;

    WriteLn(L, ' Area ', ACS, ' "', StUpcase(LinkArea^.Area^.Echotag), '"');
   end;
  begin
   WriteLn(L);

   WriteLn(L, 'Address ', AddressToStrEx(Link^.Address));

   Link^.ForEach(@MakeLinkArea);
  end;
 begin
  DoHeader(L);

  Links^.ForEach(@MakeLink);
 end;

var
 Address: PAddress;
 K: Byte;
begin
 PrintStr(Title + ', v' + Version + ', (q) by sk // [rAN], 2000.'#13#10#13#10);

 if ParamCount < 3 then
  Error('syntax: sq2jt squish.cfg areas.ctl links.ctl mainaddress [uplink_address [etc]]');

 Uplinks:=New(PAddresses, Init($10, $10));

 ClearAddress(MainAddress);

 if ParamStr(4) <> '' then
  begin
   if not StrToAddress(ParamStr(4), MainAddress) then
    Error('failed to parse address "' + ParamStr(4) + '"');

   PrintStr('using ' + AddressToStrEx(MainAddress) + ' as mainaddress'#13#10);
  end
 else
  Error('no mainaddress given');

 for K:=5 to ParamCount do
  begin
   New(Address);

   Address^:=MainAddress;

   if not StrToAddress(ParamStr(K), Address^) then
    Error('failed to parse address "' + ParamStr(K) + '"');

   Uplinks^.Insert(Address);

   PrintStr('uplink ' + AddressToStrEx(Address^) + #13#10);
  end;

 PrintStr(#13#10);

 Assign(I, ParamStr(1));
 Reset(I);

 if IOResult <> 0 then
  Error('failed to open ' + ParamStr(1));

 Assign(A, ParamStr(2));
 Rewrite(A);

 if IOResult <> 0 then
  Error('failed to create ' + ParamStr(2));

 Assign(L, ParamStr(3));
 Rewrite(L);

 if IOResult <> 0 then
  Error('failed to create ' + ParamStr(3));

 PrintStr('doing ' + ParamStr(1) + #13#10);

 Areas:=New(PCollection, Init($10, $10));
 Links:=New(PCollection, Init($10, $10));

 Line:=0;

 while not Eof(I) do
  begin
   Inc(Line);

   PrintStr(#13 + Long2Str(Line) + ': ');

   ReadLn(I, S);

   TrimEx(S);

   if (S = '') or (S[1] = ';') then
    Continue;

   ReplaceChar(S, #9, ' ');

   RepackString(S, [' '], ' ');

   S1:=ExtractWord(1, S, [' ']);

   StUpcaseEx(S1);

   if S1 = 'ECHOAREA' then AreaType:=atEchomail else
   if S1 = 'LOCALAREA' then AreaType:=atLocal else
   if S1 = 'NETAREA' then AreaType:=atNetmail else
    Continue;

   ClearAddress(Last);

   Echotag:=ExtractWord(2, S, [' ']);
   Path:=ExtractWord(3, S, [' ']);

   S1:=S;

   S:=ExtractWord(4, S1, [' ']);

   for K:=5 to WordCount(S1, [' ']) do
    S:=Concat(S, ' ', ExtractWord(K, S1, [' ']));

   S1:=S;

   Mode:=pmNormal;

   AreaStyle:=asMSG;

   Desc:='';

   MaxDays:=0;
   MaxMsgs:=0;

   Area:=New(PArea, Init);

   Area^.AreaType:=AreaType;
   Area^.Echotag:=Echotag;
   Area^.Path:=Path;

   Areas^.Insert(Area);

   ClearAddress(Aka);

   for K:=1 to WordCount(S1, [' ']) do
    begin
     S:=ExtractWord(K, S1, [' ']);

     Su:=StUpcase(S);

     case Mode of
      pmNormal:
       if Su = '-$' then
        if AreaStyle = asMSG then
         AreaStyle:=asSquish
        else
         { already PT }
        else
       if Su = '-0' then AreaStyle:=asPT else
       if Copy(Su, 1, 3) = '-$D' then Str2Longint(Copy(Su, 4, 255), MaxDays) else
       if Copy(Su, 1, 3) = '-$M' then Str2Longint(Copy(Su, 4, 255), MaxMsgs) else
       if Copy(Su, 1, 3) = '-$N' then
        if Pos('"', S) = 0 then
         Desc:=Copy(S, 4, 255)
        else
         begin
          Desc:=Copy(S, 5, 255);

          if Pos('"', Desc) = 0 then
           Mode:=pmDesc
          else
           Dec(Desc[0]);
         end
        else
       if Copy(Su, 1, 2) = '-P' then StrToAddress(Copy(Su, 3, 255), Aka) else
       if Copy(Su, 1, 2) = '-X' then AddLink(Copy(Su, 3, 255), smRO) else
       if Copy(Su, 1, 2) = '-Y' then AddLink(Copy(Su, 3, 255), smWO) else
       if Copy(Su, 1, 3) = '-$G' then else
       if Su[1] <> '-' then
        AddLink(Su, smRW)
       else
        PrintStr(Echotag + ': unknown parameter "' + S + '"'#13#10);
      pmDesc:
       if S = '"' then
        Mode:=pmNormal
       else
        if Pos('"', S) > 0 then
         begin
          Desc:=Concat(Desc, ' ', Copy(S, 1, Pos('"', S) - 1));

          Mode:=pmNormal;
         end
        else
         Desc:=Concat(Desc, ' ', S);
     end;
    end;

   Area^.AreaStyle:=AreaStyle;
   Area^.Desc:=Desc;
   Area^.MaxDays:=MaxDays;
   Area^.MaxMsgs:=MaxMsgs;
  end;

 PrintStr(#13'done!'#13#10);

 PrintStr('found ' + Long2Str(Areas^.Count) + ' areas'#13#10);

 PrintStr('creating ' + ParamStr(2) + #13#10);

 MakeAreas;

 PrintStr('creating ' + ParamStr(3) + #13#10);

 MakeLinks;

 PrintStr('that''s all folks!'#13#10);

 Dispose(Uplinks, Done);

 Dispose(Links, Done);
 Dispose(Areas, Done);

 Close(L);
 Close(A);
 Close(I);
end.
