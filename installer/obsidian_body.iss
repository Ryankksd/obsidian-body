; Instalador Windows do Obsidian Body (Inno Setup 6)
; Compilado no CI: ISCC /DAppVersion=1.0.0 installer\obsidian_body.iss

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

[Setup]
AppId={{6F1B3C2A-8E4D-4C7B-9A51-0B5D1E2F3A47}
AppName=Obsidian Body
AppVersion={#AppVersion}
AppVerName=Obsidian Body {#AppVersion}
AppPublisher=Ryan Martins
AppPublisherURL=https://github.com/Ryankksd/obsidian-body
AppSupportURL=https://github.com/Ryankksd/obsidian-body/issues
DefaultDirName={autopf}\Obsidian Body
DefaultGroupName=Obsidian Body
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=Output
OutputBaseFilename=ObsidianBody-Setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\ObsidianBody.exe
LicenseFile=..\LICENSE
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Obsidian Body"; Filename: "{app}\ObsidianBody.exe"
Name: "{group}\{cm:UninstallProgram,Obsidian Body}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Obsidian Body"; Filename: "{app}\ObsidianBody.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\ObsidianBody.exe"; Description: "{cm:LaunchProgram,Obsidian Body}"; Flags: nowait postinstall skipifsilent
