# Sobe o agentinho Still-kit no login (porta 7921), se ainda não estiver rodando.
# Starts the Still-kit agent on login (port 7921) if it is not already running.
$ErrorActionPreference = 'Stop'
$port = 7921
$agent = Join-Path $PSScriptRoot 'still-kit-local-agent.ps1'

function Test-AgentListening {
  try {
    $c = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
      Select-Object -First 1
    return $null -ne $c
  } catch {
    return $false
  }
}

if (Test-AgentListening) {
  Write-Output "Still-kit agent já escuta na porta $port."
  exit 0
}

if (-not (Test-Path -LiteralPath $agent)) {
  Write-Error "Script não encontrado: $agent"
  exit 1
}

# Janela minimizada — precisa ficar viva enquanto o Publisher monta pastas.
# Minimized window — must stay alive while Publisher builds folders.
Start-Process -FilePath 'powershell.exe' -WindowStyle Minimized -ArgumentList @(
  '-NoProfile',
  '-ExecutionPolicy', 'Bypass',
  '-File', $agent
)

Start-Sleep -Seconds 2
if (Test-AgentListening) {
  Write-Output "Still-kit agent iniciado na porta $port."
  exit 0
}

Write-Error "Falha ao iniciar o Still-kit agent na porta $port."
exit 1
