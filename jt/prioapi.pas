unit PrioAPI;

interface
uses
     PlugAPI,
     PlugSIDE;

const
 PriorityRegisterAction                         = $1000;
 PriorityPerformAction                          = $1001;

{
  RegisterPriorityAction должен вызываться ТОЛЬКО из PluginSetup, иначе
  Priority не зарегистрирует ваш action
}

procedure RegisterPriorityAction(const Name: String);

{
 вызывайте PerformPriorityAction, когда в вашем плагине начинается работа
 action'а, зарегистрированного ранее с помощью RegisterPriorityAction
}

procedure PerformPriorityAction(const Name: String);

implementation

{ RegisterPriorityAction }

procedure RegisterPriorityAction(const Name: String);
 begin
  jt.EnqueueCommandEx('Priority', PriorityRegisterAction, Longint(@Name), cwBeforePlugins);
 end;

{ PerformPriorityAction }

procedure PerformPriorityAction(const Name: String);
 var
  Plugin: Pointer;
  PluginHandleCommand: TPluginHandleCommand;
 begin
  Plugin:=jt.plugs.Seek('Priority');

  if Plugin <> nil then
   begin
    jt.plugs.GetPluginHandleCommand(Plugin, PluginHandleCommand);

    if @PluginHandleCommand <> nil then
     PluginHandleCommand(PriorityPerformAction, Longint(@Name));
   end;
 end;

end.
