# Opcional: apaga o pacote em {pasta da marca}\{postId} (ex.: apos aprovacao final).
# Optional: deletes the {brand folder}\{postId} package (e.g. after final approval).
# Uso: .\cleanup-post-package.ps1 -PostId <id>
param(
  [Parameter(Mandatory = $true)][string]$PostId
)

$ErrorActionPreference = 'Stop'
# A marca vem do prefixo do codigo (AGC / GAT / DSG).
# The brand comes from the code prefix (AGC / GAT / DSG).
$brandFolder = switch -Regex ($PostId) {
  '^AGC-' { "Angel's Care" }
  '^GAT-' { 'Gadget Apps' }
  '^DSG-' { "Di{0}ria Segura" -f [char]0x00E1 }
  default { throw "Codigo sem prefixo de marca (AGC/GAT/DSG): $PostId" }
}
$pkg = "G:\Meu Drive\GadgetApps\Marketing\$brandFolder\Posts Redes Sociais\$PostId"

if (-not (Test-Path -LiteralPath $pkg)) {
  Write-Output "JA_AUSENTE=$pkg"
  exit 0
}

Remove-Item -LiteralPath $pkg -Recurse -Force
Write-Output "APAGADO=$pkg"
