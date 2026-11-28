; Skrypt instalatora Inno Setup 6 dla Emka - Symulator Emerytury
; Obsluguje automatyczny dobor wersji 64-bit / 32-bit oraz niezbedne biblioteki DLL i konfiguracje.

#define MyAppName "Emka - Symulator Emerytury"
#define MyAppShortName "Emka"
#define MyAppExeName "Emka.exe"
#define MyAppPublisher "Konrad Zdziechowicz"
#define MyAppURL "https://github.com/KonradCode/emerytura"
#define MyAppVersion GetVersionNumbersString("..\emka-w64.exe")

[Setup]
AppId={{8E7B4E62-3E49-4C8B-A19E-2D9E4A6F1C01}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}/releases
DefaultDirName={autopf}\{#MyAppShortName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=output
OutputBaseFilename=Emka-Setup-{#MyAppVersion}
SetupIconFile=..\project1.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
#if VER >= 0x06030000
ArchitecturesAllowed=x64compatible or x86os
ArchitecturesInstallIn64BitMode=x64compatible
#else
ArchitecturesAllowed=x86 x64
ArchitecturesInstallIn64BitMode=x64
#endif

[Languages]
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Dirs]
Name: "{app}\dlls"
Name: "{app}\konfig"; Permissions: users-modify
Name: "{app}\eksport"; Permissions: users-modify

[Files]
; Wersja 64-bitowa (Windows x64)
Source: "..\emka-w64.exe"; DestDir: "{app}"; DestName: "{#MyAppExeName}"; Flags: ignoreversion; Check: Is64BitInstallMode
Source: "..\dlls\libcrypto-1_1-x64.dll"; DestDir: "{app}\dlls"; Flags: ignoreversion; Check: Is64BitInstallMode
Source: "..\dlls\libssl-1_1-x64.dll"; DestDir: "{app}\dlls"; Flags: ignoreversion; Check: Is64BitInstallMode

; Wersja 32-bitowa (Windows x86)
Source: "..\emka-w32.exe"; DestDir: "{app}"; DestName: "{#MyAppExeName}"; Flags: ignoreversion; Check: not Is64BitInstallMode
Source: "..\dlls\libcrypto-1_1.dll"; DestDir: "{app}\dlls"; Flags: ignoreversion; Check: not Is64BitInstallMode
Source: "..\dlls\libssl-1_1.dll"; DestDir: "{app}\dlls"; Flags: ignoreversion; Check: not Is64BitInstallMode

; Wspolne pliki konfiguracyjne CSV
Source: "..\konfig\podatki.csv"; DestDir: "{app}\konfig"; Flags: ignoreversion
Source: "..\konfig\waloryzacje.csv"; DestDir: "{app}\konfig"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
