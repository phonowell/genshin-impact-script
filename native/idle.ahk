#Requires AutoHotkey v2.0
#SingleInstance Off
if A_PtrSize != 8
    ExitApp 2
FileAppend("ready`n", "*", "UTF-8-RAW")
Sleep 5000
