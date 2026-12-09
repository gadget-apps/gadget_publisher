' Launcher silencioso no login: sobe o agentinho Still-kit (7921) se necessário.
' Silent login launcher: starts the Still-kit agent (7921) when needed.
Option Explicit
Dim sh, ps1
Set sh = CreateObject("WScript.Shell")
ps1 = "C:\GadgetApps\Publisher_web\scripts\start-still-kit-agent-on-login.ps1"
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """", 0, False
