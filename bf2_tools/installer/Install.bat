@echo off
rem @TITLE@ installer for Windows (install.sh does the same on Linux).
rem Drag the game's GameData folder onto this file, or run it and paste the path.
rem To remove the mod:  Install.bat /uninstall "...\GameData"
rem The 1.3 patch loads user_script_11.lvl, 12, ... in order and stops at the first missing
rem number, so the loader goes in the first free one (or where it already is).
setlocal EnableExtensions EnableDelayedExpansion
set "SRC=%~dp0files"
set "UNINSTALL="
if /i "%~1"=="/uninstall" (set "UNINSTALL=1" & shift)
set "G=%~1"
if not defined G (
	set "G=C:\Program Files (x86)\Steam\steamapps\common\Star Wars Battlefront II Classic\GameData"
	if not exist "!G!\data\_lvl_pc" (
		echo Paste the game's GameData folder ^(the folder that holds BattlefrontII.exe^):
		set /p "G=> "
	)
)
set "G=%G:"=%"
set "L=%G%\data\_lvl_pc"
if not exist "%L%" (
	echo Not a GameData folder: "%G%"
	goto :end
)
tasklist 2>nul | findstr /i "BattlefrontII" >nul && (echo Close the game first. & goto :end)
if defined UNINSTALL goto :uninstall

for %%F in (@FILES_BAT@) do if not exist "%SRC%\%%F" (echo files\%%F is missing: unzip the whole folder first. & goto :end)
if not exist "%L%\user_script_10.lvl" (echo The unofficial 1.3 patch is not installed. The mod needs it. & goto :end)
for %%F in (@NEEDS_BAT@) do if not exist "%L%\%%~F" (echo data\_lvl_pc\%%~F is missing. The mod needs what it is from, see README.txt. & goto :end)
set "SLOT="
for /l %%N in (11,1,20) do if not defined SLOT (
	if exist "%L%\user_script_%%N.lvl" (
		call :ours "%L%\user_script_%%N.lvl"
		if !OURS!==1 set "SLOT=%%N"
	) else (
		set "SLOT=%%N"
	)
)
if not defined SLOT (echo user_script 11 to 20 are all taken. & goto :end)
for %%F in (@FILES_BAT@) do copy /y "%SRC%\%%F" "%L%\" >nul || (echo Could not write %%F. Try again as administrator. & goto :end)
copy /y "%SRC%\slots\user_script_%SLOT%.lvl" "%L%\" >nul || (echo Could not write the loader. Try again as administrator. & goto :end)
echo Installed @TITLE@ ^(loader: user_script_%SLOT%.lvl^).
goto :end

:uninstall
for /l %%N in (20,-1,11) do (
	if exist "%L%\user_script_%%N.lvl" (
		call :ours "%L%\user_script_%%N.lvl"
		if !OURS!==1 (
			set /a NEXT=%%N+1
			if exist "%L%\user_script_!NEXT!.lvl" (
				echo Kept user_script_%%N.lvl ^(another mod uses the next number; it does nothing now^)
			) else (
				del "%L%\user_script_%%N.lvl" & echo Removed user_script_%%N.lvl
			)
		)
	)
)
for %%F in (@FILES_BAT@) do if exist "%L%\%%F" del "%L%\%%F"
echo Removed @TITLE@.
goto :end

rem :ours file - OURS=1 if the file is this mod's loader
:ours
set "OURS=0"
findstr "@VAR@" %1 >nul 2>&1 && set "OURS=1"
exit /b

:end
echo.
pause
