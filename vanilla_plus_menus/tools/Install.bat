@echo off
rem Vanilla Plus Menus installer for Windows (install.sh does the same on Linux).
rem Drag the game's GameData folder onto this file, or run it and paste the path.
rem Run with /uninstall first to remove the mod:  Install.bat /uninstall "...\GameData"
rem It picks the custom_gc slot number itself: the unofficial 1.3 patch loads
rem number 11, 12, ... in order and stops at the first missing one, so the mod
rem goes in the first free number (or where it already is).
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

if defined UNINSTALL goto :uninstall

if not exist "%SRC%\vanilla_plus_menus.lvl" (echo Missing "%SRC%\vanilla_plus_menus.lvl" & goto :end)
if exist "%L%\modern_shell_ui.lvl" (
	echo Modern Shell UI is installed. Both change the same menus: uninstall it first.
	echo Your saved setups are taken over.
	goto :end
)
if not exist "%L%\custom_gc_10.lvl" echo Warning: the unofficial 1.3 patch doesn't seem to be installed. The mod needs it.

set "SLOT="
for /l %%N in (11,1,20) do if not defined SLOT (
	if exist "%L%\custom_gc_%%N.lvl" (
		call :ours "%L%\custom_gc_%%N.lvl"
		if !OURS!==1 set "SLOT=%%N"
	) else (
		set "SLOT=%%N"
	)
)
if not defined SLOT (echo custom_gc_11 to 20 are all taken & goto :end)

copy /y "%SRC%\vanilla_plus_menus.lvl" "%L%\" >nul
copy /y "%SRC%\vanilla_plus_menus_hud*.lvl" "%L%\" >nul
copy /y "%SRC%\slots\custom_gc_%SLOT%.lvl" "%L%\" >nul
echo Installed vanilla_plus_menus.lvl, custom_gc_%SLOT%.lvl

set "MINE=1"
if exist "%G%\dinput8.dll" (
	call :ours "%G%\dinput8.dll"
	if !OURS!==0 set "MINE="
)
if defined MINE (
	if exist "%SRC%\dinput8.dll" copy /y "%SRC%\dinput8.dll" "%G%\" >nul & echo Installed dinput8.dll ^(settings saving^)
) else (
	echo Another mod's dinput8.dll is installed: left it alone. The menus work, but
	echo can't save their settings, and the HUD settings do nothing.
)

rem The first time: the named map setups saved with Modern Shell UI, if any
if not exist "%G%\Vanilla_Plus_Menus.cfg" if exist "%G%\Modern_Shell_UI.cfg" (
	findstr /r /b "setup[1-3]= setup[1-3]_name= setup_slot=" "%G%\Modern_Shell_UI.cfg" > "%G%\Vanilla_Plus_Menus.cfg" && echo Took over the saved setups from Modern Shell UI
)
echo Done.
goto :end

:uninstall
rem (from the top down, so the mod's own extra copies don't hold each other)
for /l %%N in (20,-1,11) do (
	if exist "%L%\custom_gc_%%N.lvl" (
		call :ours "%L%\custom_gc_%%N.lvl"
		if !OURS!==1 (
			set /a NEXT=%%N+1
			if exist "%L%\custom_gc_!NEXT!.lvl" (
				echo Kept custom_gc_%%N.lvl ^(another mod uses custom_gc_!NEXT!.lvl; it does nothing now^)
			) else (
				del "%L%\custom_gc_%%N.lvl" & echo Removed custom_gc_%%N.lvl
			)
		)
	)
)
del "%L%\vanilla_plus_menus.lvl" "%L%\vanilla_plus_menus_hud*.lvl" 2>nul
echo Removed vanilla_plus_menus*.lvl
if exist "%G%\dinput8.dll" (
	call :ours "%G%\dinput8.dll"
	if !OURS!==1 (del "%G%\dinput8.dll" & echo Removed dinput8.dll)
)
echo Done. ^(Your settings are kept in Vanilla_Plus_Menus.cfg; delete it too if you like.^)
goto :end

rem :ours file - OURS=1 if the file holds one of the mod's names
:ours
set "OURS=0"
findstr "vpm_LoaderSlot vpm_SaveSettings" %1 >nul 2>&1 && set "OURS=1"
exit /b

:end
echo.
pause
