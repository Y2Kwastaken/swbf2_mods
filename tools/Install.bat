@echo off
rem Modern Shell UI installer for Windows (install.sh does the same on Linux).
rem Drag the game's GameData folder onto this file, or run it and paste the path.
rem Run with /uninstall first to remove the mod:  Install.bat /uninstall "...\GameData"
rem It picks the custom_gc / user_script slot numbers itself: the unofficial 1.3
rem patch loads number 11, 12, ... in order and stops at the first missing one,
rem so the mod goes in the first free number (or where it already is).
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
rem (the slots the mod was put in last time, one name a line)
set "LIST=%G%\Modern_Shell_UI.slots"
if not exist "%L%" (
	echo Not a GameData folder: "%G%"
	goto :end
)

if defined UNINSTALL goto :uninstall

if not exist "%SRC%\modern_shell_ui.lvl" (echo Missing "%SRC%\modern_shell_ui.lvl" & goto :end)
if not exist "%L%\custom_gc_10.lvl" echo Warning: the unofficial 1.3 patch doesn't seem to be installed. The mod needs it.

call :pick custom_gc_ GC
call :pick user_script_ US
if "%GC%"=="none" (echo custom_gc_11 to 20 are all taken & goto :end)
if "%US%"=="none" (echo user_script_11 to 20 are all taken & goto :end)

copy /y "%SRC%\modern_shell_ui.lvl" "%L%\" >nul
copy /y "%SRC%\modern_shell_ui_ingame.lvl" "%L%\" >nul
copy /y "%SRC%\modern_shell_ui_hud*.lvl" "%L%\" >nul
copy /y "%SRC%\slots\custom_gc_%GC%.lvl" "%L%\" >nul
copy /y "%SRC%\slots\user_script_%US%.lvl" "%L%\" >nul
echo Installed modern_shell_ui.lvl, modern_shell_ui_ingame.lvl
echo Installed custom_gc_%GC%.lvl (main menus), user_script_%US%.lvl (in game)
(echo custom_gc_%GC%& echo user_script_%US%)> "%LIST%.new"
rem Older versions put the whole mod in the slot file: make any other copy a loader
rem (it then does nothing: one loader is enough)
for %%P in (custom_gc_ user_script_) do for /l %%N in (11,1,20) do (
	if exist "%L%\%%P%%N.lvl" (
		call :ours "%L%\%%P%%N.lvl"
		if !OURS!==1 copy /y "%SRC%\slots\%%P%%N.lvl" "%L%\" >nul
	)
)
if exist "%SRC%\dinput8.dll" (
	set "MINE=1"
	if exist "%G%\dinput8.dll" (
		call :ours "%G%\dinput8.dll"
		if !OURS!==0 set "MINE="
	)
	if defined MINE (
		copy /y "%SRC%\dinput8.dll" "%G%\" >nul & echo Installed dinput8.dll ^(settings saving^)
		echo dinput8>> "%LIST%.new"
	) else (
		echo Another mod's dinput8.dll is installed: left it alone. Modern Shell UI works,
		echo but can't save its settings.
	)
)
move /y "%LIST%.new" "%LIST%" >nul
echo Done.
goto :end

:uninstall
rem (from the top down, so the mod's own extra copies don't hold each other)
for %%P in (custom_gc_ user_script_) do for /l %%N in (20,-1,11) do (
	if exist "%L%\%%P%%N.lvl" (
		call :ours "%L%\%%P%%N.lvl"
		if !OURS!==1 (
			set /a NEXT=%%N+1
			if exist "%L%\%%P!NEXT!.lvl" (
				echo Kept %%P%%N.lvl ^(another mod uses %%P!NEXT!.lvl; it does nothing now^)
			) else (
				del "%L%\%%P%%N.lvl" & echo Removed %%P%%N.lvl
			)
		)
	)
)
del "%L%\modern_shell_ui.lvl" "%L%\modern_shell_ui_ingame.lvl" "%L%\modern_shell_ui_hud*.lvl" 2>nul
echo Removed modern_shell_ui*.lvl
if exist "%G%\dinput8.dll" (
	call :ours "%G%\dinput8.dll"
	if !OURS!==1 (del "%G%\dinput8.dll" & echo Removed dinput8.dll)
)
del "%LIST%" 2>nul
echo Done. ^(Your settings are kept in Modern_Shell_UI.cfg; delete it too if you like.^)
goto :end

rem :pick prefix var - the first number from 11 that is free or already holds
rem the mod (a copy after a gap would never load)
:pick
set "%2=none"
for /l %%N in (11,1,20) do if "!%2!"=="none" (
	if exist "%L%\%1%%N.lvl" (
		call :ours "%L%\%1%%N.lvl"
		if !OURS!==1 set "%2=%%N"
	) else (
		set "%2=%%N"
	)
)
exit /b

rem :ours file - OURS=1 if the file is the mod's: in the list, or (older
rem versions, no list) holding one of the mod's names
:ours
set "OURS=0"
rem (a listed .lvl only counts while it is still loader-sized: another mod may
rem have written its own file under that name since)
set "LISTED=0"
if exist "%LIST%" findstr /x /i /c:"%~n1" "%LIST%" >nul 2>&1 && set "LISTED=1"
if !LISTED!==1 if /i "%~x1"==".lvl" if %~z1 GTR 4096 set "LISTED=0"
set "OURS=!LISTED!"
if !OURS!==0 findstr "bfm_LoaderSlot bfm_InGameLoaderSlot bfmenu_ bfm_SaveSettings" %1 >nul 2>&1 && set "OURS=1"
exit /b

:end
echo.
pause
