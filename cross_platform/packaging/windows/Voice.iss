#define MyAppName "Voice"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Wistfare"
#define MyAppExeName "voice.exe"

[Setup]
AppId={{A8E32E09-6A51-4A9E-9E50-5179D0E079A6}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\Voice
DefaultGroupName=Voice
DisableProgramGroupPage=yes
OutputDir=..\..\build\installer\windows
OutputBaseFilename=Voice-Setup-{#MyAppVersion}
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Voice"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\Voice"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Classes\voice"; ValueType: string; ValueData: "URL:Voice Protocol"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\voice"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKCU; Subkey: "Software\Classes\voice\shell\open\command"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"" ""%1"""

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch Voice"; Flags: nowait postinstall skipifsilent
