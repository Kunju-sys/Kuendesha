; Inno Setup script: builds dist\Kuendesha-Setup.exe from the Flutter Windows release build.
#define AppName "Kuendesha"
#define AppVersion "1.0.0"

[Setup]
AppId={{6B0B6E8E-6F43-4C59-9B54-6C1D2E7A0D11}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Kuendesha
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
OutputDir=..\dist
OutputBaseFilename=Kuendesha-Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
ArchitecturesAllowed=x64compatible
PrivilegesRequiredOverridesAllowed=dialog
UninstallDisplayIcon={app}\kuendesha.exe

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\kuendesha.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\kuendesha.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\kuendesha.exe"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
