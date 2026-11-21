; Gartenbegehung fuer Vereine - Windows-Installer (Inno Setup 6)
; Liegt im Projektordner. Alle Pfade sind relativ zu dieser Datei.
;
; Bau ueber GitHub Actions (Workflow "Build Release"): Die Version kommt dort
; automatisch aus pubspec.yaml (/DMyAppVersion=...).
; Bau von Hand (Windows-Rechner mit Flutter + Inno Setup):
;   flutter clean
;   flutter pub get
;   flutter build windows --release
; Dann diese Datei mit Inno Setup oeffnen und "Compile" (oder: iscc windows_installer.iss).
; Ergebnis: installer\Gartenbegehung_Vereine_Setup_<Version>_<x64|arm64>.exe

#define MyAppName "Gartenbegehung für Vereine"
#ifndef MyAppVersion
  #define MyAppVersion "4.1.0"
#endif
#define MyAppPublisher "Stadtverband der Gartenfreunde Halle/Saale e.V."
#define MyAppExeName "gartenbegehung_app.exe"
; Erkennt selbst, ob ein ARM-Build oder ein x64-Build (Intel/AMD) vorliegt.
#if DirExists(AddBackslash(SourcePath) + "build\windows\arm64\runner\Release")
  #define MyArch "arm64"
#else
  #define MyArch "x64"
#endif
#define MyReleaseDir AddBackslash(SourcePath) + "build\windows\" + MyArch + "\runner\Release"

[Setup]
; WICHTIG: Die AppId bleibt fuer diese App unveraendert, damit sich Updates
; direkt ueber eine vorhandene Installation legen. Sie ist bewusst NICHT die
; der Kleingartenverwaltung.
AppId={{2DF839B7-C956-4781-80A8-25947E87885E}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppCopyright=© {#MyAppPublisher}
UsePreviousAppDir=yes
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
DirExistsWarning=no
PrivilegesRequired=admin
OutputDir={#SourcePath}installer
OutputBaseFilename=Gartenbegehung_Vereine_Setup_{#MyAppVersion}_{#MyArch}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile=tool\windows\app_icon.ico
#if MyArch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif
CloseApplications=yes
RestartApplications=no
UninstallDisplayName={#MyAppName}
UninstallDisplayIcon={app}\{#MyAppExeName}
VersionInfoVersion={#MyAppVersion}
VersionInfoCompany={#MyAppPublisher}
VersionInfoDescription={#MyAppName}
VersionInfoTextVersion={#MyAppVersion}

[Languages]
Name: "german"; MessagesFile: "compiler:Languages\German.isl"

[Tasks]
Name: "desktopicon"; Description: "Desktop-Symbol erstellen"; GroupDescription: "Zusätzliche Symbole:"

[Files]
Source: "{#MyReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"
Name: "{group}\Deinstallieren"; Filename: "{uninstallexe}"
Name: "{commondesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{#MyAppName} starten"; Flags: nowait postinstall skipifsilent

[Code]
// Nach der Deinstallation: Hinweis, dass die Vereinsdaten erhalten bleiben.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep = usPostUninstall) and (not UninstallSilent) then
    MsgBox('Das Programm wurde entfernt. Ihre Vereinsdaten wurden NICHT gelöscht.' + #13#10 + #13#10 +
      'Gemeinsamer Datenordner (NAS, FRITZ!Box, Cloud-Ordner): bleibt unverändert.' + #13#10 + #13#10 +
      'Einstellungen und lokal gespeicherte Daten dieses Programms liegen unter' + #13#10 +
      ExpandConstant('{userappdata}') + ' im Ordner des Programms bzw. des Stadtverbands.' + #13#10 +
      'Den Ort des Datenordners zeigt das Programm in seinen Einstellungen.' + #13#10 + #13#10 +
      'Diese Ordner können Sie bei Bedarf von Hand löschen.', mbInformation, MB_OK);
end;
