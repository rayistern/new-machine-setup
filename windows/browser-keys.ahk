; Browser hotkeys, the same ones as ~/bin/browser-keys on the Linux laptop.
; Active only while a browser window is focused. Needs AutoHotkey v2 (installed by setup.ps1).
;   CapsLock = new tab, F1/F2 = back/forward, F3/F4 = previous/next tab, F8 = close tab
#Requires AutoHotkey v2.0
#SingleInstance Force

GroupAdd "Browsers", "ahk_exe brave.exe"
GroupAdd "Browsers", "ahk_exe firefox.exe"
GroupAdd "Browsers", "ahk_exe chrome.exe"
GroupAdd "Browsers", "ahk_exe msedge.exe"

#HotIf WinActive("ahk_group Browsers")
CapsLock::Send "^t"
F1::Send "!{Left}"
F2::Send "!{Right}"
F3::Send "^{PgUp}"
F4::Send "^{PgDn}"
F8::Send "^w"
#HotIf
