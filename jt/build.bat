@echo off

cd regexp
call make.bat
cd ..
copy ..\dll\*w32.dll out.w32\

vpc /m /q /b /vvp.vpo build > nul

if errorlevel 1 goto error

rica bp.tp bpc.cfg

if exist build$$.bat del build$$.bat > nul

out.w32\build %1 %2 %3 %4 %5 %6 %7 %8 %9

if exist build$$.bat call build$$
if exist build$$.bat del build$$.bat > nul

goto quit

:error
echo error while compiling build

:quit