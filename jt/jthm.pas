unit jtHM;

// JustTosser Heap Manager v2.0
// especially for Virtual Pascal :)
//
// (c) by sergey korowkin, Feb 2002.

interface

var
 CurrentUsedBlocks              : Longint;
 CurrentUsedSize                : Longint;

 PeakUsedBlocks                 : Longint;
 PeakUsedSize                   : Longint;

 ErrorOverloads                 : Longint;
 ErrorLimitBreaks               : Longint;
 ErrorTooManyBlocks             : Longint;
 ErrorOurButNotFound            : Longint;
 ErrorDoubleDisposing           : Longint;

procedure InitHeapManager(const ABlocksHeapSize: Longint);
procedure DoneHeapManager;

implementation
uses
     vpUtils;

var
 BlocksHeapSize                 : Longint = 4 * 1024 * 1024;
 BlocksHeapLimit                : Longint = 64 * 1024;

function NewGetMem(Size: Longint): Pointer; forward;
function NewFreeMem(P: Pointer): Longint; forward;
function NewReAllocMem(P: Pointer; Size: Longint): Pointer; forward;

const
 NewHeapManager: TMemoryManager =
  (GetMem: NewGetMem;
   FreeMem: NewFreeMem;
   ReAllocMem: NewReAllocMem);
 OldHeapManager: TMemoryManager = ();

type
 PBlock = ^TBlock;
 TBlock = packed record
  Mode: (bFree, bUsed);
  Start: Pointer;
  Size: Longint;
 end;

var
 Blocks                         : array[0..32 * 1024 - 1] of TBlock;
 BlocksCount                    : Longint;
 BlocksHeap                     : Pointer;

function FindBlock(const Start: Pointer): Longint;
var
 L, H, I, C: Longint;
begin
 Result:=-1;

 L:=0;
 H:=BlocksCount - 1;

 while L <= H do
  begin
   I:=(L + H) shr 1;

   if Longint(Start) < Longint(Blocks[I].Start) then C:=-1 else
   if Longint(Start) > Longint(Blocks[I].Start) then C:=1 else
    C:=0;

   if C > 0 then
    L:=I + 1
   else
    if C = 0 then
     begin
      Result:=I;

      Exit;
     end
    else
     H:=I - 1;
  end;
end;

procedure InitHeapManager(const ABlocksHeapSize: Longint);
begin
 BlocksHeapSize:=ABlocksHeapSize;

 GetMem(BlocksHeap, BlocksHeapSize);

 GetMemoryManager(OldHeapManager);
 SetMemoryManager(NewHeapManager);

 BlocksCount:=1;

 with Blocks[0] do
  begin
   Mode:=bFree;
   Start:=BlocksHeap;
   Size:=BlocksHeapSize;
  end;

 CurrentUsedBlocks:=0;
 CurrentUsedSize:=0;

 PeakUsedBlocks:=0;
 PeakUsedSize:=0;

 ErrorOverloads:=0;
 ErrorLimitBreaks:=0;
 ErrorTooManyBlocks:=0;
 ErrorOurButNotFound:=0;
 ErrorDoubleDisposing:=0;
end;

procedure DoneHeapManager;
begin
 SetMemoryManager(OldHeapManager);

 FreeMem(BlocksHeap, BlocksHeapSize);
end;

function NewGetMem(Size: Longint): Pointer;
var
 B, K: Longint;
begin
 if Size >= BlocksHeapLimit then
  begin
   Result:=OldHeapManager.GetMem(Size);

   Inc(ErrorLimitBreaks);

   Exit;
  end;

 if BlocksCount >= High(Blocks) - 2 then
  begin
   Result:=OldHeapManager.GetMem(Size);

   Inc(ErrorTooManyBlocks);

   Exit;
  end;

 B:=-1;

 for K:=BlocksCount - 1 downto 0 do
  if Blocks[K].Mode = bFree then
   if Blocks[K].Size >= Size then
    B:=K
   else
  else
   Break;

 if B = -1 then // no free block found
  begin
   Result:=OldHeapManager.GetMem(Size);

   Inc(ErrorOverloads);

   Exit;
  end;

 if Blocks[B].Size <> Size then
  begin
   Move(Blocks[B], Blocks[B + 1], (BlocksCount - B) * SizeOf(TBlock));

   Inc(PChar(Blocks[B + 1].Start), Size);
   Dec(Blocks[B + 1].Size, Size);

   Blocks[B].Size:=Size;

   Inc(BlocksCount);
  end;

 Inc(CurrentUsedBlocks);
 Inc(CurrentUsedSize, Size);

 Blocks[B].Mode:=bUsed;

 Result:=Blocks[B].Start;

 if CurrentUsedBlocks > PeakUsedBlocks then
  PeakUsedBlocks:=CurrentUsedBlocks;

 if CurrentUsedSize > PeakUsedSize then
  PeakUsedSize:=CurrentUsedSize;
end;

function NewFreeMem(P: Pointer): Longint;
var
 B, K: Longint;
 CombinePrevious, CombineNext: Boolean;
 F: Text;
begin
 if (Longint(BlocksHeap) > Longint(P)) or (Longint(P) > Longint(BlocksHeap) + BlocksHeapSize) then
  begin
   Result:=OldHeapManager.FreeMem(P);

   Exit;
  end;

 B:=FindBlock(P);

 if B = -1 then // brain is dead? #1
  begin
   Inc(ErrorOurButNotFound);

   Result:=0;

   Exit;
  end;

 if Blocks[B].Mode = bFree then // brain is dead? #2
  begin
   Inc(ErrorDoubleDisposing);

   Result:=0;

   Exit;
  end;

 Blocks[B].Mode:=bFree;

 Dec(CurrentUsedBlocks);
 Dec(CurrentUsedSize, Blocks[B].Size);

 CombinePrevious:=(B > 0) and (Blocks[B - 1].Mode = bFree);
 CombineNext:=(B < BlocksCount - 1) and (Blocks[B + 1].Mode = bFree);

 if CombinePrevious and CombineNext then
  begin
   Inc(Blocks[B - 1].Size, Blocks[B].Size + Blocks[B + 1].Size);
   Dec(BlocksCount, 2);

   Move(Blocks[B + 2], Blocks[B], (BlocksCount - B) * SizeOf(TBlock));
  end else
 if CombinePrevious then
  begin
   Inc(Blocks[B - 1].Size, Blocks[B].Size);
   Dec(BlocksCount);

   Move(Blocks[B + 1], Blocks[B], (BlocksCount - B) * SizeOf(TBlock));
  end else
 if CombineNext then
  begin
   Inc(Blocks[B].Size, Blocks[B + 1].Size);
   Dec(BlocksCount);

   Move(Blocks[B + 2], Blocks[B + 1], (BlocksCount - B) * SizeOf(TBlock));
  end;

 Result:=0;
end;

function NewReAllocMem(P: Pointer; Size: Longint): Pointer;
var
 NewP: Pointer;
 B: Longint;
begin
 GetMem(NewP, Size);

 B:=FindBlock(P);
 
 FillChar(NewP^, Size, 0);

 if B >= 0 then
  Move(P^, NewP^, Min(Blocks[B].Size, Size));

 FreeMem(P);

 Result:=NewP;
end;

end.
