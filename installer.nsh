!define THUMB "{6E0F3B52-9C1D-4B7A-A0C4-5D2F7E18C3A9}"
!define CP "Software\Classes\ControlP.PDF"
!define VERBS "Software\Classes\SystemFileAssociations\.pdf\shell"
!macro customInstall
  StrCpy $0 "$INSTDIR\${APP_EXECUTABLE_FILENAME}"
  StrCpy $1 "$INSTDIR\resources\cpthumb.dll"
  WriteRegStr HKCU "${CP}" "" "PDF Document"
  WriteRegStr HKCU "${CP}" "TypeOverlay" "$1,-101"
  WriteRegStr HKCU "${CP}\DefaultIcon" "" "$1,-101"
  WriteRegStr HKCU "${CP}\shell\open\command" "" '"$0" "%1"'
  WriteRegStr HKCU "${CP}\ShellEx\{E357FCCD-A995-4576-B01F-234630154E96}" "" "${THUMB}"
  WriteRegStr HKCU "Software\Classes\CLSID\${THUMB}" "" "PageDock PDF previews"
  WriteRegStr HKCU "Software\Classes\CLSID\${THUMB}\InprocServer32" "" "$1"
  WriteRegStr HKCU "Software\Classes\CLSID\${THUMB}\InprocServer32" "ThreadingModel" "Both"
  WriteRegStr HKCU "Software\Classes\.pdf\OpenWithProgids" "ControlP.PDF" ""
  WriteRegStr HKCU "Software\ControlPTools\Capabilities" "ApplicationName" "PageDock"
  WriteRegStr HKCU "Software\ControlPTools\Capabilities" "ApplicationDescription" "Open, edit, convert, sign and print PDFs"
  WriteRegStr HKCU "Software\ControlPTools\Capabilities\FileAssociations" ".pdf" "ControlP.PDF"
  DeleteRegValue HKCU "Software\RegisteredApplications" "Control-P Tools"
  WriteRegStr HKCU "Software\RegisteredApplications" "PageDock" "Software\ControlPTools\Capabilities"
  WriteRegStr HKCU "${VERBS}\ControlP.Edit" "" "Edit with PageDock"
  WriteRegStr HKCU "${VERBS}\ControlP.Edit" "Icon" "$0"
  WriteRegStr HKCU "${VERBS}\ControlP.Edit" "MultiSelectModel" "Player"
  WriteRegStr HKCU "${VERBS}\ControlP.Edit\command" "" '"$0" --edit "%1"'
  WriteRegStr HKCU "${VERBS}\ControlP.Combine" "" "Combine files in PageDock"
  WriteRegStr HKCU "${VERBS}\ControlP.Combine" "Icon" "$0"
  WriteRegStr HKCU "${VERBS}\ControlP.Combine" "MultiSelectModel" "Player"
  WriteRegStr HKCU "${VERBS}\ControlP.Combine\command" "" '"$0" --combine "%1"'
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
!macroend
!macro customUnInstall
  DeleteRegKey HKCU "${CP}"
  DeleteRegKey HKCU "Software\Classes\CLSID\${THUMB}"
  DeleteRegValue HKCU "Software\Classes\.pdf\OpenWithProgids" "ControlP.PDF"
  DeleteRegKey HKCU "Software\ControlPTools"
  DeleteRegValue HKCU "Software\RegisteredApplications" "PageDock"
  DeleteRegKey HKCU "${VERBS}\ControlP.Edit"
  DeleteRegKey HKCU "${VERBS}\ControlP.Combine"
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
!macroend
