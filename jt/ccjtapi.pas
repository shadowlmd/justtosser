unit ccJTAPI;

interface
uses
     ccJTAPI0,
     ccJTAPI1,
     ccJTAPI2,
     ccJTAPI3,
     ccJTAPI4,
     ccJTAPI5,

     ccAction;

procedure AddJTAPIProtos(const Target: PActions);

implementation

procedure AddJTAPIProtos(const Target: PActions);
 begin
  ccJTAPI0.AddJTAPIProtos(Target);
  ccJTAPI1.AddJTAPIProtos(Target);
  ccJTAPI2.AddJTAPIProtos(Target);
  ccJTAPI3.AddJTAPIProtos(Target);
  ccJTAPI4.AddJTAPIProtos(Target);
  ccJTAPI5.AddJTAPIProtos(Target);
 end;

end.
