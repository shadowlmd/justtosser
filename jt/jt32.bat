@echo off

set processor_identifier=
set jtplugins=e:\engine\jt\out.w32\
rem set jtnostatus=1
rem set jtnotitle=1
rem set jtnokeyboard=1
rem set jt=notitle nostatus
rem set jthmstat=1
rem set jthmdisable=1

out.w32\jt /cd:. /gmn:anothertosser /nosecurity %1 %2 %3 %4 %5 %6 %7 %8 %9

rem debugstartup debugdispatch debugshutdown

rem out.w32\jt /cd:. post:SU.CHAINIK.FAQ,,,,,new_build_compiled,E:\ENGINE\JT\build.txt holdpack
