unit Callback;

interface
uses
     Objects,

     Plugins,
     PlugAPI,
     PlugSIDE;

var
 cbcIsReadableCallback          : PCallbacks;
 cbcIsWriteableCallback         : PCallbacks;
 cbcIsPassiveCallback           : PCallbacks;
 cbcIsSubscribedCallback        : PCallbacks;
 cbcAreaSection                 : PCallbacks;
 cbcLinkSection                 : PCallbacks;
 cbcServiceHandlers             : PCallbacks;
 cbcExportAreas                 : PCallbacks;
 cbcNotifyAreaCreated           : PCallbacks;
 cbcNotifyAreaChanged           : PCallbacks;
 cbcNotifyAreaDestroyed         : PCallbacks;

 cbcForwards                    : PCollection;

procedure cbcInit;
procedure cbcDone;

implementation

{ cbcInit }

procedure cbcInit;
 begin
  cbcIsReadableCallback:=New(PCallbacks, Init('cbcIsReadableCallback'));
  cbcIsWriteableCallback:=New(PCallbacks, Init('cbcIsWriteableCallback'));
  cbcIsPassiveCallback:=New(PCallbacks, Init('cbcIsPassiveCallback'));
  cbcIsSubscribedCallback:=New(PCallbacks, Init('cbcIsSubscribedCallback'));
  cbcAreaSection:=New(PCallbacks, Init('cbcAreaSection'));
  cbcLinkSection:=New(PCallbacks, Init('cbcLinkSection'));
  cbcServiceHandlers:=New(PCallbacks, Init('cbcServiceHandlers'));
  cbcExportAreas:=New(PCallbacks, Init('cbcExportAreas'));
  cbcNotifyAreaCreated:=New(PCallbacks, Init('cbcNotifyAreaCreated'));
  cbcNotifyAreaChanged:=New(PCallbacks, Init('cbcNotifyAreaChanged'));
  cbcNotifyAreaDestroyed:=New(PCallbacks, Init('cbcNotifyAreaDestroyed'));
 end;

{ cbcDone }

procedure cbcDone;
 begin
  Dispose(cbcNotifyAreaDestroyed, Done);
  Dispose(cbcNotifyAreaChanged, Done);
  Dispose(cbcNotifyAreaCreated, Done);
  Dispose(cbcExportAreas, Done);
  Dispose(cbcServiceHandlers, Done);
  Dispose(cbcLinkSection, Done);
  Dispose(cbcAreaSection, Done);
  Dispose(cbcIsSubscribedCallback, Done);
  Dispose(cbcIsPassiveCallback, Done);
  Dispose(cbcIsWriteableCallback, Done);
  Dispose(cbcIsReadableCallback, Done);
 end;

end.