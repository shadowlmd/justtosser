@echo off

set PROCESSOR_IDENTIFIER=

set project=sq2jt

rica bp.tp bpc.cfg -cp

bpc -b %project%.pas

if errorlevel 1 goto quit

copy %project%.pas %project%3.pas
vpc -b -vvp.vpo /cw %project%3.pas

if errorlevel 1 goto quit

del %project%3.pas

copy %project%.pas %project%2.pas
vpc -b -vvp.vpo /co %project%2.pas

if errorlevel 1 goto quit

del %project%2.pas

call clean

rarw a -m5 -s E:\ENGINE\JT\UTILS\sq2jt

:quit
