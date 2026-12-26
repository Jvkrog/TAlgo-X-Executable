; TAlgo-X Windows installer — a normal "setup.exe" wizard (destination
; folder picker, Start Menu group, desktop icon, progress bar, Finish page)
; wrapping the compiled binaries + their npm runtime dependencies, so
; installing needs no command line, no git, no Node/npm knowledge at all.
;
; Build it:
;   1. .\scripts\build-binaries.ps1 -SrcRepo <path to your TAlgo-X checkout>
;      (or: .\scripts\fetch-binaries.ps1 + .\scripts\setup.ps1, to package an
;      already-published release instead of a fresh local build)
;   2. .\installer\prepare-stage.ps1          (assembles installer\stage\)
;   3. Open this file in Inno Setup (https://jrsoftware.org/isinfo.php,
;      free) and click Compile, or from its command line:
;        iscc installer\TAlgoX-Setup.iss
;      Output: installer\Output\TAlgoX-Setup.exe
;
; This only needs to be done on a release machine, same as building the
; binaries themselves — end users just run the resulting TAlgoX-Setup.exe.

#define MyAppName "TAlgo-X"
#define MyAppVersion "1.0.3"
#define MyAppPublisher "Jvkrog"
#define MyAppURL "https://github.com/Jvkrog/TAlgo-X-Executable"

[Setup]
AppId={{A05B8696-DFE1-40D1-BC77-DD943542F0EE}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
; Per-user install under %LocalAppData% by default - no admin prompt, and
; writable at runtime (the app writes .env, SQLite databases, and logs
; alongside itself, which Program Files would block without admin).
DefaultDirName={localappdata}\Programs\TAlgo-X
DefaultGroupName=TAlgo-X
PrivilegesRequired=lowest
OutputDir=Output
OutputBaseFilename=TAlgoX-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; The wizard's own "Select Destination Location" page below is exactly the
; "asks for download location" step - no extra scripting needed for that.
DisableWelcomePage=no
UninstallDisplayIcon={app}\bin\talgox.exe

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop icon"; GroupDescription: "Additional icons:"

[Files]
; Everything assembled by installer\prepare-stage.ps1.
Source: "stage\bin\*"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "stage\node_modules\*"; DestDir: "{app}\node_modules"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "stage\webdash\public\*"; DestDir: "{app}\webdash\public"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "stage\package.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "stage\ecosystem.config.js"; DestDir: "{app}"; Flags: ignoreversion
Source: "stage\logs.js"; DestDir: "{app}"; Flags: ignoreversion
Source: "stage\indicators\*"; DestDir: "{app}\indicators"; Flags: ignoreversion

[Icons]
Name: "{group}\TAlgo-X CLI (talgox)"; Filename: "{app}\bin\talgox.exe"; WorkingDir: "{app}"
Name: "{group}\TAlgo-X WebDash (webdash)"; Filename: "{app}\bin\server.exe"; WorkingDir: "{app}"
Name: "{group}\Uninstall TAlgo-X"; Filename: "{uninstallexe}"
Name: "{autodesktop}\TAlgo-X CLI (talgox)"; Filename: "{app}\bin\talgox.exe"; WorkingDir: "{app}"; Tasks: desktopicon
Name: "{autodesktop}\TAlgo-X WebDash (webdash)"; Filename: "{app}\bin\server.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\bin\talgox.exe"; Description: "Launch TAlgo-X CLI now"; WorkingDir: "{app}"; Flags: postinstall skipifsilent nowait

[Messages]
FinishedLabel=Setup has installed TAlgo-X in {app}.%n%nThe CLI toolbox is "TAlgo-X CLI (talgox)" in your Start Menu; the web dashboard is "TAlgo-X WebDash" (once running, open http://localhost:4790 in your browser). The first time you run either, you'll be asked for your Kite Connect API credentials, which are saved to a .env file inside the install folder.
