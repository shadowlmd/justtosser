@echo off

if "%1"=="" goto zero
if "%1"=="itsthereason" goto itsthereason

goto exit

:itsthereason

if "%2"=="" goto exit

echo.
echo Building %2

: dos16

rica bp.tp bpc.cfg /CP

copy %2.pas %2d16.pas

bpc -b -E..\..\dll -q %2d16

del %2d16.pas

: win32

cmd /c copy %2.pas %2w32.pas
vpc -vvp.vpo -b -cw -E..\..\dll -q %2w32.pas
cmd /c del %2w32.pas

: os2

cmd /c copy %2.pas %2os2.pas
vpc -vvp.vpo -b -co -E..\..\dll -q %2os2.pas
cmd /c del %2os2.pas

if exist %2.dll del %2.dll

goto exit

:zero

call %0 itsthereason re
call %0 itsthereason cw

call clean

cd \engine\dll

call clean

:exit