unit ConfigEx;

interface
uses
     Objects,
     Drivers,

     Callback,

     PlugAPI,

     jtMTask,

     Common,
     Dispatch,
     Plugins,

     PlugSIDE,

     HostAPI,

     Cfg,
     Config,
     Debug,

     Linker,
     LinkerEx,

     Wizard;

procedure cInit;
procedure cDone;

procedure cParseJT;
procedure cParseOther;

procedure cExport;
procedure cExportAreas;

implementation

const
 exJT           : PLinkerEx     = nil;
 exAreas        : PLinkerEx     = nil;
 exLinks        : PLinkerEx     = nil;
 exPlugins      : PLinkerEx     = nil;

 JTLinker       : PJTLinker     = nil;

{ cInit }

procedure cInit;
 begin
  Areas:=New(PAreas, Init($1000, $1000));
  Areas^.Duplicates:=True;

  KilledAreas:=New(PAreas, Init($1000, $1000));
  KilledAreas^.Duplicates:=True;

  Links:=New(PLinks, Init($10, $100));
  Links^.Duplicates:=True;

  LinkersForwards:=New(PCollection, Init($10, $10));

  Configuration.Init;

  { first pass of jt.ctl }

  PluginsLoadFirst:=New(PStrings, Init($10, $10));
  PluginsLoaded:=New(PStrings, Init($10, $10));

  dbgStartup('jtlinkerex init');

  exJT:=New(PLinkerExSimple, InitSingle(fnJT));

  dbgStartup('jtlinker first pass');

  Dispose(New(PJTLinkerFirst, Parse(exJT)));

  dbgStartup('jtlinker first pass done');
 end;

{ cDone }

procedure cDone;
 begin
  dbgShutdown('done links');

  Dispose(Links, Done);

  dbgShutdown('done killedareas');

  Dispose(KilledAreas, Done);

  dbgShutdown('done areas');

  Dispose(Areas, Done);

  dbgShutdown('done linkerexes');

  Dispose(exPlugins, Done);
  Dispose(exLinks, Done);
  Dispose(exAreas, Done);

  Dispose(exJT, Done);

  dbgShutdown('cfg done');
 end;

{ cParseJT }

procedure cParseJT;
 begin
  dbgStartup('areaslinkerex init');

  exAreas:=New(PLinkerExSimple, InitMultiple(fnAreas, fnAreasTemp, fnAreasOld));

  dbgStartup('linkslinkerex init');

  exLinks:=New(PLinkerExSimple, InitMultiple(fnLinks, fnLinksTemp, fnLinksOld));

  exJT^.Reset;

  dbgStartup('jtlinkerex second pass');

  JTLinker:=New(PJTLinker, Parse(exJT));

  dbgStartup('jtlinkerex second pass done');

  dbgStartup('pluginslinkerex init');

  exPlugins:=New(PLinkerExSimple, InitSingle(Configuration.PluginsConfiguration^));

  dbgStartup('pluginlinkerex inited');
 end;

{ cParseOtherConfigurationFiles }

procedure cParseOther;
 begin
  PushTitle;

  SetTitle('areas<<');

  dbgStartup('areaslinker pass');

  Dispose(New(PAreasLinker, Parse(exAreas)), Done);

  SetTitle('links<<');

  dbgStartup('linkslinker pass');

  Dispose(New(PLinksLinker, Parse(exLinks)), Done);

  SetTitle('plugins<<');

  pHandleCommands(cwBeforePlugins);

  dbgStartup('pluginslinker pass');

  Dispose(New(PPluginsLinker, Parse(exPlugins)));

  ClearStatus;

  PopTitle;

  Dispose(JTLinker, Done);

  Dispose(LinkersForwards, Done);

  dbgStartup('cparseother did');
 end;

{ cExport }

procedure cExport;
 begin
  PushTitle;

  if Areas^.Changed or Links^.Changed <> 0 then
   pHandleCommands(cwBeforeExport);

  if Areas^.Changed and acfChanged <> 0 then
   begin
    SetTitle('areas>>');

    Dispose(New(PAreasLinker, Export(exAreas)), Done);

    if Areas^.Changed and acfFull <> 0 then
     begin
      SetTitle('areas/misc>>');

      cExportAreas;
     end;
   end;

  if Links^.Changed and lcfChanged <> 0 then
   begin
    SetTitle('links>>');

    Dispose(New(PLinksLinker, Export(exLinks)), Done);
   end;

  if Areas^.Changed <> 0 then
   pHandleCommands(cwExportAreas);

  if Areas^.Changed and acfFull <> 0 then
   pHandleCommands(cwExportAreasFull);

  if Links^.Changed <> 0 then
   pHandleCommands(cwExportLinks);

  if Links^.Changed and lcfFull <> 0 then
   pHandleCommands(cwExportLinksFull);

  if Areas^.Changed or Links^.Changed <> 0 then
   pHandleCommands(cwAfterExport);

  PopTitle;
 end;

{ cExportAreas }

procedure cExportAreas;
 begin
  cbcExportAreas^.Simple(jtpcExportAreas, 0);
 end;

end.
