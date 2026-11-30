# Opcional: apaga o pacote em Envio_IA\{postId} (ex.: apos aprovacao final).
# Optional: deletes Envio_IA\{postId} package (e.g. after final approval).
# Uso: .\cleanup-post-package.ps1 -PostId <id>
param(
  [Parameter(Mandatory = $true)][string]$PostId
)

$ErrorActionPreference = 'Stop'
$pkg = "G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Envio_IA\$PostId"

if (-not (Test-Path -LiteralPath $pkg)) {
  Write-Output "JA_AUSENTE=$pkg"
  exit 0
}

Remove-Item -LiteralPath $pkg -Recurse -Force
Write-Output "APAGADO=$pkg"
