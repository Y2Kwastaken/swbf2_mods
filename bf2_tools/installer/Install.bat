@echo off
rem @TITLE@ installer for Windows (install.sh does the same on Linux).
rem Drag the game's GameData folder onto this file, or run it and paste the path.
rem To remove the mod:  Install.bat /uninstall "...\GameData"
rem The 1.3 patch loads user_script_11.lvl, 12, ... in order and stops at the first missing
rem number, so the loader goes in the first free one (or where it already is).
setlocal EnableExtensions EnableDelayedExpansion
set "SRC=%~dp0files"
rem Addons whose mission.lvl this mod replaces. The original goes to GameData\mod_backups (not into addon\: the game would load a
rem copy there too), and only a file that is the one the mod was made for is ever replaced.
set "PATCHES=@PATCHES_BAT@"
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
set "BK=%G%\mod_backups"
if not exist "%L%" (
	echo Not a GameData folder: "%G%"
	goto :end
)
tasklist 2>nul | findstr /i "BattlefrontII" >nul && (echo Close the game first. & goto :end)
if defined UNINSTALL goto :uninstall

for %%F in (@FILES_BAT@) do if not exist "%SRC%\%%F" (echo files\%%F is missing: unzip the whole folder first. & goto :end)
if not exist "%L%\user_script_10.lvl" (echo The unofficial 1.3 patch is not installed. The mod needs it. & goto :end)
for %%F in (@NEEDS_BAT@) do if not exist "%L%\%%~F" (echo data\_lvl_pc\%%~F is missing. The mod needs what it is from, see README.txt. & goto :end)
for %%P in (%PATCHES%) do (
	call :mission %%P
	if not defined MISSION (echo The addon %%P is not installed. The mod needs it, see README.txt. & goto :end)
	if not exist "%SRC%\patches\%%P\mission.lvl" (echo files\patches\%%P\mission.lvl is missing: unzip the whole folder first. & goto :end)
	call :sha "!MISSION!"
	set /p ORIG=<"%SRC%\patches\%%P\original.sha256"
	set /p PATCHED=<"%SRC%\patches\%%P\patched.sha256"
	if /i not "!SHA!"=="!ORIG!" if /i not "!SHA!"=="!PATCHED!" if not exist "%BK%\%%P_mission.lvl" (echo The missions of %%P are not the version this mod was made for, see README.txt. Nothing was installed. & goto :end)
)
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
for %%P in (%PATCHES%) do (
	call :mission %%P
	call :sha "!MISSION!"
	set /p ORIG=<"%SRC%\patches\%%P\original.sha256"
	if /i "!SHA!"=="!ORIG!" if not exist "%BK%\%%P_mission.lvl" (
		if not exist "%BK%" mkdir "%BK%"
		copy /y "!MISSION!" "%BK%\%%P_mission.lvl" >nul
	)
	copy /y "%SRC%\patches\%%P\mission.lvl" "!MISSION!" >nul || (echo Could not write the missions of %%P. Try again as administrator. & goto :end)
	echo Patched the missions of %%P ^(the original is in %BK%^).
)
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
for %%P in (%PATCHES%) do (
	call :mission %%P
	if defined MISSION if exist "%BK%\%%P_mission.lvl" (
		copy /y "%BK%\%%P_mission.lvl" "!MISSION!" >nul && del "%BK%\%%P_mission.lvl" && echo Put back the original mission.lvl of %%P
	) else (
		echo No copy of the original mission.lvl of %%P: it stays as it is. Reinstall %%P to get it back.
	)
)
rmdir "%BK%" 2>nul
echo Removed @TITLE@.
goto :end

rem :mission addon - MISSION is the path of addon\<addon>\data\_lvl_pc\mission.lvl (empty if there is none)
:mission
set "MISSION="
for /f "delims=" %%M in ('dir /b /s "%G%\addon\%1\mission.lvl" 2^>nul') do if not defined MISSION set "MISSION=%%M"
exit /b

rem :sha file - SHA is the SHA-256 of the file
:sha
set "SHA="
for /f "skip=1 tokens=*" %%H in ('certutil -hashfile %1 SHA256') do if not defined SHA set "SHA=%%H"
set "SHA=!SHA: =!"
exit /b

rem :ours file - OURS=1 if the file is this mod's loader
:ours
set "OURS=0"
findstr "@VAR@" %1 >nul 2>&1 && set "OURS=1"
exit /b

:end
echo.
pause
