uses Crt,

     RegExp,

     Wizard;

const
 reTotal        : Longint = 0;
 cwTotal        : Longint = 0;
 PassTotal      : Longint = 0;

var
 F: Text;

function Count(const Passes, Time: Longint): String;
 var
  S: String;
 begin
  Str(Passes / Abs(Time + 1):1:0, S);

  Count:=LeftPad(S, 6);
 end;

procedure Check(const Mask, Value: String);
 const
  PassCount = 100000;
 var
  r: PRegExp;
  re, cw: Boolean;
  reTime, cwTime, K: Longint;
 begin
  r:=New(PRegExp, InitWildcard(Mask));

  if r^.IsValid then
   begin
    reTime:=Clock;

    for K:=1 to PassCount do
     re:=r^.MaskMatchStr(Value, True);

    reTime:=Abs(Clock - reTime);
   end
  else
   begin
    WriteLn(#13'error compiling regexp: ', r^.GetErrorMsg);

    Halt(255);
   end;

  cwTime:=Clock;

  for K:=1 to PassCount do
   cw:=CheckWildcard(Value, Mask);

  cwTime:=Abs(Clock - cwTime);

  Dispose(r, Done);

  Write(Pad(Mask, 19), ' | ',
        Pad(Value, 19), ' | ');

  Write(F, Pad(Mask, 19), ' | ',
           Pad(Value, 19), ' | ');

  if re = cw then
   begin
    WriteLn(re:5, ' (ok) | re: ', Count(PassCount, reTime),
                        ', cw: ', Count(PassCount, cwTime));

    WriteLn(F, re:5, ' (ok) | re: ', Count(PassCount, reTime),
                           ', cw: ', Count(PassCount, cwTime));
   end
  else
   begin
    WriteLn('re: ', re:5, ', cw: ', cw:5, ' (error)');

    WriteLn(F, 're: ', re:5, ', cw: ', cw:5, ' (error)');
   end;

  Inc(PassTotal, PassCount);
  Inc(reTotal, reTime);
  Inc(cwTotal, cwTime);
 end;

procedure Total;
 begin
  WriteLn('':19, ' | ',
          '':19, ' | ',
          '     total | re: ', Count(PassTotal, reTotal),
                     ', cw: ', Count(PassTotal, cwTotal));

  WriteLn(F, '':19, ' | ',
             '':19, ' | ',
             '     total | re: ', Count(PassTotal, reTotal),
                        ', cw: ', Count(PassTotal, cwTotal));

  WriteLn(F, '':19, ' | ',
             '':19, ' | ',
             '           |      passes/msec');

  WriteLn(F);
  WriteLn(F, 're/cw total .......... ',   reTotal:15, '/',   cwTotal:15, ' ms');
  WriteLn(F, 're/cw passes total ... ', PassTotal:15, '/', PassTotal:15);
 end;

var
 r: PRegExp;
begin
 ClrScr;
{
 r:=New(PRegExp, InitStr('^(RA\..*|SP0RAW\.LOCAL|POWER\..*)$'));

 if r^.isvalid then
  begin
   writeln(r^.maskmatchstr('SP0RAW.LOCAL', true));
   writeln(r^.maskmatchstr('SP0RAW.LOCALPOWER.ASD', true));
  end
 else
  writeln('oops');
}
 Assign(F, 'test' + Copy(OSid, 2, 255) + '.txt');
 Rewrite(F);

 if IOResult <> 0 then
  begin
   WriteLn('brain is dead');

   Halt(255);
  end;

 WriteLn(F, GetBinkDateTime);
 WriteLn(F);

 Check('', '');
 Check('\w+', 'sadsdgferf34');
 Check('*', '');
 Check('*', 'abc');
 Check('empty', 'empty');
 Check('sergey*', 'sergey korowkin');
 Check('sergey*', ' sergey korowkin');
 Check('*korowkin.', 'sergey korowkin.');
 Check('*korowkin.', 'sergey korowkin .');
 Check('*y k*', 'sergey korowkin');
 Check('sergey?korowkin', 'sergey korowkin');
 Check('sergey?korowkin', 'sergeykorowkin');
 Check('*y?k*', 'sergey korowkin.');
 Check('s*y?k*n.', 'sergey korowkin.');
 Check('s*y?k*n.', 'sy|keen.');
 Check('s*y?k*n.', 'sykeen.');
 Check('*a*b*c*d*.', 'abcd.');
 Check('a*b*c*d', 'suxabcdsux.');
 Check('a*b*c?d.', 'abcd.');
 Check('RU.FASTUUE*', 'RU.FASTUUE');
 Check('RU.FASTUUE*', 'RU.FASTUUE.TALK');
 Check('*.TALK', 'RU.FASTUUE.TALK');
 Check('C:\*WINNT', 'C:\OS2\WINNT');
 Check('Base*^*.*Seek', 'Base^.Seek');
 Check('2:*/*.0', '2:6033/27.0');
 Check('2:*/*.0', '2:6033/27.0');
 Check('2:6033/27.*', '2:6033/27.123');

 Total;

 Close(F);
end.
