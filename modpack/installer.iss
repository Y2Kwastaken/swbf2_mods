; The installers: the pack (Kind "main"), a patch ("patch") and one mod by itself ("single").
; Not compiled by itself: `bf2 release` writes a small script with the names, versions, components and files, which includes this one.
;
; Inno Setup is the window, the compression and the entry in the list of installed programs. Everything that touches the game is done by
; helper.exe (bf2/cmd/helper), which knows the rules and keeps the record of what is installed (GameData\modpack_manifest.json).

[Setup]
AppId={#AppId}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
UninstallDisplayName={#AppName}
VersionInfoVersion={#AppVersion}
VersionInfoDescription={#AppName}
OutputDir={#OutDir}
OutputBaseFilename={#OutName}
DefaultDirName={code:GameFolder}
AppendDefaultDirName=no
DirExistsWarning=no
UsePreviousAppDir=yes
DisableDirPage=no
DisableProgramGroupPage=yes
DisableWelcomePage=yes
UsePreviousSetupType=no
AlwaysShowComponentsList=yes
UninstallFilesDir={app}\{#OwnFolder}
CloseApplications=no
RestartApplications=no
PrivilegesRequired=admin
WizardStyle=modern
WizardSizePercent=115
Compression={#Method}
SolidCompression=yes
LZMAUseSeparateProcess=yes
LZMANumBlockThreads=4

[Messages]
SelectDirLabel3=[name] goes into the game's own folder: the one named GameData, with BattlefrontII.exe in it.
SelectDirBrowseLabel=Is this the right one? Click Next. If not, click Browse.
WizardSelectComponents=Which Mods?
SelectComponentsDesc=Tick the ones you want.
SelectComponentsLabel2=Everyone in an online match needs the same mods and versions. Some mods need another one of this list.
WizardReady=Ready
ReadyLabel1=
ReadyLabel2a=This is what will happen. Click Install to go on, or Back to change something.
ReadyLabel2b=Click Install to go on, or Back to change something.
FinishedLabelNoIcons=[name] is installed. Start the game as you always do.
FinishedLabel=[name] is installed. Start the game as you always do.
FinishedHeadingLabel=All Done
ClickFinish=
#if Kind == "patch"
WizardSelectDir=Where Is the Game?
SelectDirDesc=The game that [name] is installed in.
#else
WizardSelectDir=Where Is the Game?
SelectDirDesc=Star Wars Battlefront II (2005) has to be installed already.
#endif

[Files]
Source: "{#Helper}"; DestDir: "{app}\{#OwnFolder}"; DestName: "helper.exe"; Flags: ignoreversion
#if Kind == "single"
Source: "{src}\files\payload.json"; DestDir: "{app}\{#OwnFolder}"; Flags: external ignoreversion
#else
Source: "{#PayloadDir}\payload.json"; DestDir: "{app}\{#OwnFolder}"; Flags: ignoreversion
#endif

; (left by an install that was stopped halfway)
[InstallDelete]
Type: filesandordirs; Name: "{app}\{#OwnFolder}\files"

[UninstallDelete]
Type: files; Name: "{app}\{#OwnFolder}\unins*"
Type: filesandordirs; Name: "{app}\{#OwnFolder}\files"
#if Kind != "single"
Type: files; Name: "{app}\modpack_install.log"
#endif

[Code]
var
  Found: String;           { the game's folder, when there is one to suggest }
  Searched: Boolean;
  OnLinux: Boolean;        { Wine }
  Failure: String;         { what went wrong while the mods were put in place }
#if Kind == "main"
  ModePage: TInputOptionWizardPage;
  AnythingInstalled: Boolean;
  Ticked: Boolean;
  About: TNewStaticText;
#endif

function Helper(): String;
begin
  if IsUninstaller then
    Result := ExpandConstant('{app}\{#OwnFolder}\helper.exe')
  else begin
    Result := ExpandConstant('{tmp}\helper.exe');
    if not FileExists(Result) then ExtractTemporaryFile('helper.exe');
  end;
end;

{ Runs the helper. The first line of its answer says how it went ('ok', 'error' or 'main'), the others are given back as text. }
function Ask(Command: String; var Text: String): Boolean;
var
  AnswerFile: String;
  Lines: TArrayOfString;
  Code, I: Integer;
begin
  Result := False;
  AnswerFile := ExpandConstant('{tmp}\answer.txt');
  DeleteFile(AnswerFile);
  if not Exec(Helper(), Command + ' --out "' + AnswerFile + '"', '', SW_HIDE, ewWaitUntilTerminated, Code) then begin
    Text := 'The installer''s helper program did not start: ' + SysErrorMessage(Code) + #13#10 + 'An antivirus program may have stopped it.';
    Exit;
  end;
  if not LoadStringsFromFile(AnswerFile, Lines) or (GetArrayLength(Lines) = 0) then begin
    Text := 'The installer''s helper program gave no answer (code ' + IntToStr(Code) + '). An antivirus program may have stopped it.';
    Exit;
  end;
  Text := '';
  for I := 1 to GetArrayLength(Lines) - 1 do begin
    if Text <> '' then Text := Text + #13#10;
    Text := Text + Lines[I];
  end;
  Log('helper ' + Command + ': ' + Lines[0] + #13#10 + Text);
  Result := Lines[0] = 'ok';
end;

function FirstLine(Text: String): String;
var
  I: Integer;
begin
  I := Pos(#13#10, Text);
  if I > 0 then Result := Copy(Text, 1, I - 1) else Result := Text;
end;

function RestOf(Text: String): String;
var
  I: Integer;
begin
  I := Pos(#13#10, Text);
  if I > 0 then Result := Copy(Text, I + 2, Length(Text)) else Result := '';
end;

function GameFolder(Param: String): String;
begin
  if not Searched then begin
    Searched := True;
    if Ask('find', Found) then Found := FirstLine(Found) else Found := '';
  end;
  Result := Found;
  if Result = '' then Result := 'C:\Program Files (x86)\Steam\steamapps\common\Star Wars Battlefront II Classic\GameData';
end;

{ The folder that has payload.json and the files it lists. }
function PayloadFolder(): String;
begin
#if Kind == "main"
  Result := ExpandConstant('{app}\{#OwnFolder}\files');
#elif Kind == "patch"
  Result := ExpandConstant('{tmp}\payload');
#else
  Result := ExpandConstant('{src}\files');
#endif
end;

{ Before anything is unpacked, payload.json is enough to say what a run would do. }
function PlanFolder(): String;
begin
#if Kind == "single"
  Result := PayloadFolder();
#else
  Result := ExpandConstant('{tmp}');
  if not FileExists(Result + '\payload.json') then ExtractTemporaryFile('payload.json');
#endif
end;

{ What the helper is asked to do, as plan and for real. }
function Job(): String;
begin
#if Kind == "patch"
  Result := 'patch';
#elif Kind == "single"
  Result := 'install --only {#ModId}';
#else
  if ModePage.Values[1] then Result := 'reset' else Result := 'install';
  Result := Result + ' --only "' + WizardSelectedComponents(False) + '"';
#endif
end;

function InGame(Folder: String): String;
begin
  Result := ' --game "' + RemoveBackslashUnlessRoot(Folder) + '"';
end;

function Plan(var Text: String): Boolean;
begin
  Result := Ask('plan ' + Job() + InGame(WizardDirValue) + ' --payload "' + PlanFolder() + '"', Text);
end;

procedure Complain(Text: String);
begin
  Log('!! ' + Text);
  SuppressibleMsgBox(Text, mbError, MB_OK, IDOK);
end;

#if Kind == "main"
procedure ShowAbout(Sender: TObject);
begin
  if WizardForm.ComponentsList.ItemIndex >= 0 then
    About.Caption := AboutMod(WizardForm.ComponentsList.ItemIndex)
  else
    About.Caption := 'Click a mod to read about it.';
end;
#endif

procedure InitializeWizard();
begin
  WizardForm.DiskSpaceLabel.Visible := False;     { (nothing is chosen yet on that page: the number would be wrong) }
  WizardForm.ReadyMemo.ScrollBars := ssVertical;
  WizardForm.ReadyMemo.WordWrap := True;
#if Kind == "main"
  { (three lines of text to begin with: they keep the room that LookAtGame's text needs) }
  ModePage := CreateInputOptionPage(wpSelectDir, 'What Should Be Done?', 'Some of these mods are in the game already.',
    'a' + #13#10 + 'b' + #13#10 + 'c', True, False);
  ModePage.Add('Install or update: put the mods you choose over what is there');
  ModePage.Add('Start clean: take all of our mods out first, old versions too, then put in the ones you choose');
  ModePage.Values[0] := True;

  About := TNewStaticText.Create(WizardForm);
  About.Parent := WizardForm.SelectComponentsPage;
  About.WordWrap := True;
  About.AutoSize := False;
  About.Left := WizardForm.ComponentsList.Left;
  About.Width := WizardForm.ComponentsList.Width;
  About.Height := ScaleY(56);
  About.Top := WizardForm.ComponentsDiskSpaceLabel.Top - About.Height - ScaleY(6);
  About.Anchors := [akLeft, akRight, akBottom];
  WizardForm.ComponentsList.Height := About.Top - WizardForm.ComponentsList.Top - ScaleY(8);
  WizardForm.ComponentsList.OnClick := @ShowAbout;
  ShowAbout(nil);
#endif
end;

function CheckGame(): Boolean;
var
  Text: String;
begin
  Result := Ask('check' + InGame(WizardDirValue), Text);
  if Result then begin
    WizardForm.DirEdit.Text := FirstLine(Text);     { (the folder above GameData, or a Linux path, is understood too) }
    OnLinux := RestOf(Text) = 'linux';
  end else
    Complain(Text);
end;

#if Kind == "main"
{ What is in the game decides what is ticked: the mods that are there, or all of them in a game that has none. }
procedure LookAtGame();
var
  Text, Mods: String;
  I: Integer;
begin
  AnythingInstalled := False;
  if not Ask('describe' + InGame(WizardDirValue) + ' --payload "' + PlanFolder() + '"', Text) then Exit;
  Mods := ',' + FirstLine(Text) + ',';
  AnythingInstalled := Mods <> ',,';
  ModePage.SubCaptionLabel.Caption := RestOf(Text);
  if Ticked or not AnythingInstalled or WizardSilent then Exit;
  Ticked := True;
  for I := 0 to ModCount - 1 do
    if Pos(',' + ModName(I) + ',', Mods) > 0 then
      WizardSelectComponents(ModName(I))
    else
      WizardSelectComponents('!' + ModName(I));
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = ModePage.ID) and not AnythingInstalled;
end;
#endif

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Text: String;
begin
  Result := True;
  if CurPageID = wpSelectDir then begin
    Result := CheckGame();
#if Kind == "main"
    if Result then LookAtGame();
#else
    if Result then begin
      Result := Plan(Text);
      if not Result then Complain(Text);
    end;
#endif
  end;
#if Kind == "main"
  if CurPageID = wpSelectComponents then begin
    if WizardSelectedComponents(False) = '' then Text := 'Tick at least one mod.' else Result := Plan(Text);
    if WizardSelectedComponents(False) = '' then Result := False;
    if not Result then Complain(Text);
  end;
#endif
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  Text: String;
begin
  Plan(Text);
  Result := 'The game: ' + WizardDirValue + NewLine + NewLine + Text;
end;

function DoJob(Extra: String): Boolean;
begin
  WizardForm.StatusLabel.Caption := 'Putting the mods in place...';
  Result := Ask(Job() + InGame(WizardDirValue) + ' --payload "' + PayloadFolder() + '"' + Extra, Failure);
  if Result then Failure := '';
end;

{ A patch and a single mod do their work here: when it fails, nothing is installed and the player reads why. The pack's own files are
  unpacked by Inno Setup first (it shows how far it is), so its work is in CurStepChanged. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Text: String;
begin
  Result := '';
  if not Ask('check' + InGame(WizardDirValue), Text) then begin
    Result := Text;
    Exit;
  end;
#if Kind == "patch"
  ExtractTemporaryFiles('{tmp}\payload\*');
#endif
#if Kind != "main"
  if not DoJob('') then Result := Failure;
#endif
end;

#if Kind == "main"
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then begin
    if not DoJob(' --move') then
      Complain('The mods were not all put in place.' + #13#10#13#10 + Failure + #13#10#13#10 + 'When that is solved, run this installer again.');
    DelTree(PayloadFolder(), True, True, True);
  end;
end;

function GetCustomSetupExitCode(): Integer;
begin
  if Failure <> '' then Result := 100 else Result := 0;
end;
#endif

procedure CurPageChanged(CurPageID: Integer);
var
  Options: TNewEdit;
  Line: String;
begin
  if CurPageID <> wpFinished then Exit;
  if Failure <> '' then begin
    WizardForm.FinishedHeadingLabel.Caption := 'Not finished';
    WizardForm.FinishedLabel.Caption := Failure;
    Exit;
  end;
#ifdef LaunchOptions
  Line := '/resolution 1920 1080';
  if OnLinux then Line := 'WINEDLLOVERRIDES="dsound,dinput8=n,b" %command% ' + Line;
  WizardForm.FinishedLabel.Caption := '{#AppName} {#AppVersion} is installed.' + #13#10#13#10 +
    'One thing is left. In Steam, right-click the game, choose Properties, and paste this into Launch Options (with your own screen size in it):';
  WizardForm.FinishedLabel.AutoSize := True;
  Options := TNewEdit.Create(WizardForm);
  Options.Parent := WizardForm.FinishedPage;
  Options.ReadOnly := True;
  Options.Text := Line;
  Options.Left := WizardForm.FinishedLabel.Left;
  Options.Width := WizardForm.FinishedLabel.Width;
  Options.Top := WizardForm.FinishedLabel.Top + WizardForm.FinishedLabel.Height + ScaleY(12);
#endif
end;

{ --- the uninstaller }

function InitializeUninstall(): Boolean;
var
  Text: String;
begin
  Result := Ask('check' + InGame(ExpandConstant('{app}')), Text);
  if not Result then SuppressibleMsgBox(Text, mbError, MB_OK, IDOK);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Command, Text: String;
begin
  if CurUninstallStep <> usUninstall then Exit;
  Command := 'uninstall';
#if Kind == "single"
  Command := Command + ' --only {#ModId}';
#endif
#ifdef HasSettings
  if FileExists(ExpandConstant('{app}\Vanilla_Plus_Menus.cfg')) then
    if SuppressibleMsgBox('Keep the settings of the menus, for when you install them again?', mbConfirmation, MB_YESNO, IDYES) = IDNO then
      Command := Command + ' --delete-settings';
#endif
  if not Ask(Command + InGame(ExpandConstant('{app}')) + ' --payload "' + ExpandConstant('{app}\{#OwnFolder}') + '"', Text) then begin
    SuppressibleMsgBox('The mods were not taken out.' + #13#10#13#10 + Text, mbError, MB_OK, IDOK);
    Abort;
  end;
end;
