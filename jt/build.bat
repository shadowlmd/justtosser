@echo off

rem bpc /m /q build > nul

rem if errorlevel 1 goto error

rem rica bp.tp bpc.cfg

rem if exist build$$.bat del build$$.bat > nul

out.w32\build %1 %2 %3 %4 %5 %6 %7 %8 %9

rem if exist build$$.bat call build$$
rem if exist build$$.bat del build$$.bat > nul

goto quit

:error
echo error while compiling build

:quit