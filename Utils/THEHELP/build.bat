@echo off

cls
echo THHC/DOS

bpc -b -q thhc

copy thhc.exe c:\tools\thhc.exe>nul

echo.
echo THHC/W32

vpc -cw -b -q -vvp.vpo thhc

copy thhc.exe c:\tools\thhc32.exe>nul
copy thhc.exe thhc32.exe>nul
copy c:\tools\thhc.exe thhc.exe>nul
