; Installs for one user, over the Electron app when it is there. Settings in %APPDATA%\moe.quill.nanotes stay.
; makensis -DVERSION=x.y.z -DPROGRAM=<nanotes.exe> -DOUT=<setup.exe> installer.nsi
Unicode true
!include LogicLib.nsh
!include FileFunc.nsh
!define KEY "Software\10dda8c8-4309-5f9b-82d0-ac07058b617c"
!define GONE "Software\Microsoft\Windows\CurrentVersion\Uninstall\10dda8c8-4309-5f9b-82d0-ac07058b617c"
Name "NaNotes"
OutFile "${OUT}"
Icon "..\..\desktop\icons\icon.ico"
RequestExecutionLevel user
SetCompressor /SOLID lzma
InstallDir "$LOCALAPPDATA\Programs\nanotes-desktop"
InstallDirRegKey HKCU "${KEY}" InstallLocation
Page instfiles
UninstPage instfiles

Section
  nsExec::Exec 'taskkill /F /IM NaNotes.exe'
  Pop $0
  Sleep 500
  ; The Electron app has hundreds of files, which only its own uninstaller knows.
  ${If} ${FileExists} "$INSTDIR\resources\app.asar"
  ${AndIf} ${FileExists} "$INSTDIR\Uninstall NaNotes.exe"
    ExecWait '"$INSTDIR\Uninstall NaNotes.exe" /S /currentuser --updated _?=$INSTDIR'
  ${EndIf}
  ${If} ${FileExists} "$LOCALAPPDATA\NaNotes\uninstall.exe"
    ExecWait '"$LOCALAPPDATA\NaNotes\uninstall.exe" /S _?=$LOCALAPPDATA\NaNotes'
  ${EndIf}
  SetOutPath $INSTDIR
  File "/oname=NaNotes.exe" "${PROGRAM}"
  WriteUninstaller "$INSTDIR\Uninstall NaNotes.exe"
  CreateShortcut "$SMPROGRAMS\NaNotes.lnk" "$INSTDIR\NaNotes.exe"
  WriteRegStr HKCU "${KEY}" InstallLocation "$INSTDIR"
  WriteRegStr HKCU "${GONE}" DisplayName "NaNotes ${VERSION}"
  WriteRegStr HKCU "${GONE}" DisplayVersion "${VERSION}"
  WriteRegStr HKCU "${GONE}" Publisher "QuillDev"
  WriteRegStr HKCU "${GONE}" DisplayIcon "$INSTDIR\NaNotes.exe,0"
  WriteRegStr HKCU "${GONE}" UninstallString '"$INSTDIR\Uninstall NaNotes.exe"'
  WriteRegStr HKCU "${GONE}" QuietUninstallString '"$INSTDIR\Uninstall NaNotes.exe" /S'
  ; Updates pass --force-run to a silent install.
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "--force-run" $1
  ${IfNot} ${Errors}
  ${OrIfNot} ${Silent}
    Exec '"$INSTDIR\NaNotes.exe"'
  ${EndIf}
SectionEnd

Section Uninstall
  nsExec::Exec 'taskkill /F /IM NaNotes.exe'
  Pop $0
  Delete "$INSTDIR\NaNotes.exe"
  Delete "$INSTDIR\Uninstall NaNotes.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\NaNotes.lnk"
  Delete "$DESKTOP\NaNotes.lnk"
  DeleteRegKey HKCU "${KEY}"
  DeleteRegKey HKCU "${GONE}"
SectionEnd
