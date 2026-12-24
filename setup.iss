[Setup]
AppId=Glimmer Desktop
AppName=Hotori
AppVersion=0.3.0
SetupIconFile=glimmer.ico
UninstallDisplayIcon={app}\glimmer.ico
InternalCompressLevel=none
DefaultDirName={localappdata}\Programs\GlimmerDesktop
DefaultGroupName=Hotori
UsePreviousGroup=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=HotoriSetup
Compression=lzma2/normal
SolidCompression=no
LZMAUseSeparateProcess=yes

[Languages]
Name: "japanese"; MessagesFile: "compiler:Languages\Japanese.isl"

[InstallDelete]
Type: filesandordirs; Name: "{userprograms}\Glimmer Desktop"
Type: files; Name: "{autodesktop}\Glimmer.lnk"

[Files]
Source: "glimmer.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "dist\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{group}\Hotori (Fast)"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\launcher.ps1"" -Mode fast"; IconFilename: "{app}\glimmer.ico"
Name: "{group}\Hotori (Long context)"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\launcher.ps1"" -Mode long"; IconFilename: "{app}\glimmer.ico"
Name: "{group}\Hotori (Vision)"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\launcher.ps1"" -Mode vision"; IconFilename: "{app}\glimmer.ico"
Name: "{autodesktop}\Hotori"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\launcher.ps1"""; IconFilename: "{app}\glimmer.ico"

[Code]
procedure CurUninstallStepChanged(Step: TUninstallStep);
var
  Dir: String;
begin
  Dir := ExpandConstant('{localappdata}\GlimmerApp');
  if (Step = usPostUninstall) and DirExists(Dir) then
    if SuppressibleMsgBox('ダウンロードしたモデル（約20GB）も削除しますか？' + #13#10 + Dir,
       mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES then
      if not DelTree(Dir, True, True, True) then
        MsgBox('削除できないファイルがあります。手動で削除してください。', mbError, MB_OK);
end;
