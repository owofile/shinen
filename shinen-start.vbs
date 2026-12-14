' Starts shinen through shinen.cmd with no console window.
' The game window opens normally; only the console stays hidden.
' Relative to this script's folder, so the archive can live anywhere.
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
Set ws = CreateObject("WScript.Shell")
ws.Run """" & dir & "\shinen.cmd""", 0, False
