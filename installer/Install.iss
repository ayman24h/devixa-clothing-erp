; ==============================================================================
; DEVIXA ERP System - Production-Ready Inno Setup Installer Script
; Developer: DEVIXA Software Solutions
; Target Architecture: Windows x64 (64-bit)
; Technology Stack: Flutter Desktop (Dart / C++)
; ==============================================================================

#define MyAppName "Devixa ERP System"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "DEVIXA Software Solutions"
#define MyAppCompany "DEVIXA"
#define MyAppURL "https://www.devixa.com"
#define MyAppExeName "devixa_erp_system.exe"
#define MyAppId "A2E1D83F-9F4B-4E38-92B1-4A59D30B8C80"

; ==============================================================================
; Pre-Compilation Validation
; ==============================================================================
#if !FileExists("Assets\icon.ico")
  #error "Validation Failed: Required asset file 'Assets\icon.ico' is missing!"
#endif

#if !FileExists("Assets\wizard.bmp")
  #error "Validation Failed: Required asset file 'Assets\wizard.bmp' is missing!"
#endif

#if !FileExists("Assets\wizard_small.bmp")
  #error "Validation Failed: Required asset file 'Assets\wizard_small.bmp' is missing!"
#endif

#if !FileExists("Assets\license.txt")
  #error "Validation Failed: Required asset file 'Assets\license.txt' is missing!"
#endif

#if !FileExists("Dependencies\VC_redist.x64.exe")
  #error "Validation Failed: Required dependency 'Dependencies\VC_redist.x64.exe' is missing!"
#endif

#if !FileExists("App\" + MyAppExeName)
  #error "Validation Failed: Application executable 'App\" + MyAppExeName + "' is missing!"
#endif

; ==============================================================================
; Setup Configuration
; ==============================================================================
[Setup]
AppId={{{#MyAppId}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} v{#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}

DefaultDirName={autopf}\{#MyAppCompany}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=Assets\license.txt
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline dialog

ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=6.1sp1

WizardStyle=modern
SetupIconFile=Assets\icon.ico
WizardImageFile=Assets\wizard.bmp
WizardSmallImageFile=Assets\wizard_small.bmp
DisableProgramGroupPage=yes
DisableReadyPage=no
SetupLogging=yes

OutputDir=Output
OutputBaseFilename=Devixa_ERP_System_Setup_v{#MyAppVersion}
Compression=lzma2/ultra64
SolidCompression=yes

AppMutex=DevixaERPAppMutex

Uninstallable=yes
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}

; ==============================================================================
; Languages
; ==============================================================================
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

; ==============================================================================
; Installation Tasks
; ==============================================================================
[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

; ==============================================================================
; Files & Dependencies
; ==============================================================================
[Files]
Source: "App\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "Dependencies\VC_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall; Check: NeedInstallVCRedist

; ==============================================================================
; Shortcuts
; ==============================================================================
[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

; ==============================================================================
; Post-Installation Execution
; ==============================================================================
[Run]
Filename: "{tmp}\VC_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Installing Microsoft Visual C++ Redistributable (x64)..."; Check: NeedInstallVCRedist; Flags: waituntilterminated
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: postinstall nowait skipifsilent

; ==============================================================================
; Uninstallation Rules
; ==============================================================================
[UninstallDelete]
Type: filesandordirs; Name: "{app}\data"

; ==============================================================================
; Pascal Scripting
; ==============================================================================
[Code]

// Checks whether Microsoft Visual C++ 2015-2022 Redistributable (x64) is installed
function IsVCRedistInstalled: Boolean;
var
  Installed: Cardinal;
begin
  Result := False;
  // Query 64-bit Registry Key
  if RegQueryDWordValue(HKLM64, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'Installed', Installed) then
  begin
    Result := (Installed = 1);
  end;

  // Fallback check for HKLM (standard registry view)
  if not Result then
  begin
    if RegQueryDWordValue(HKLM, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'Installed', Installed) then
    begin
      Result := (Installed = 1);
    end;
  end;
end;

// Condition check for [Files] and [Run] sections
function NeedInstallVCRedist: Boolean;
begin
  Result := not IsVCRedistInstalled;
end;

// Retrieves the existing uninstall command string if a previous version is installed
function GetUninstallString: String;
var
  RegKey: String;
  UninstStr: String;
begin
  Result := '';
  RegKey := 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{' + '{#MyAppId}' + '}_is1';

  // 1. Check HKLM64 (All Users - 64-bit registry)
  if RegQueryStringValue(HKLM64, RegKey, 'UninstallString', UninstStr) then
  begin
    Result := UninstStr;
    Exit;
  end;

  // 2. Check HKLM (All Users - standard registry)
  if RegQueryStringValue(HKLM, RegKey, 'UninstallString', UninstStr) then
  begin
    Result := UninstStr;
    Exit;
  end;

  // 3. Check HKCU (Current User registry)
  if RegQueryStringValue(HKCU, RegKey, 'UninstallString', UninstStr) then
  begin
    Result := UninstStr;
    Exit;
  end;
end;

// Automatically uninstalls prior application version silently before copying new files
procedure UninstallPreviousVersion;
var
  UninstStr: String;
  ResultCode: Integer;
begin
  UninstStr := GetUninstallString;
  if UninstStr <> '' then
  begin
    UninstStr := RemoveQuotes(UninstStr);
    Exec(UninstStr, '/SILENT /NORESTART /SUPPRESSMSGBOXES', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  end;
end;

// Setup event handler triggered prior to file copying
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
  begin
    UninstallPreviousVersion;
  end;
end;
