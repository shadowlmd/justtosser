@echo off

cls

if exist pktv*.exe del pktv*.exe

echo BPC.CFG

rica bp.tp bpc.cfg /CP>nul

echo DOS

bpc -b -q -DPKTV2SIMPLE pktv

ren pktv.exe pktv.dos>nul

vpc -vvp.vpo -CW -b pktv

ren pktv.exe pktv32.exe>nul

vpc -vvp.vpo -CO -b pktv

ren pktv.exe pktv2.exe>nul
ren pktv.dos pktv.exe>nul

echo HELP

call help

copy pktv32.exe c:\tools
copy pktv32.hlp c:\tools
