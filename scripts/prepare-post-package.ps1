# Monta SO as imagens em Envio_IA\ (pasta inteira pronta para colar na IA).
# Puts ONLY images in Envio_IA\ (whole folder ready to paste into the AI).
# Uso: .\prepare-post-package.ps1 -PostId <id> -Brand angels_care|gadget_apps|diaria_segura [-WithMascot]
param(
  [Parameter(Mandatory = $true)][string]$PostId,
  [Parameter(Mandatory = $true)][ValidateSet('angels_care', 'gadget_apps', 'diaria_segura')][string]$Brand,
  [switch]$WithMascot
)

$ErrorActionPreference = 'Stop'
$marcasRoot = 'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Marcas'
$pkg = 'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Envio_IA'
$brandRoot = Join-Path $marcasRoot $Brand

New-Item -ItemType Directory -Force -Path $pkg | Out-Null

# Limpa tudo na pasta (so ficam as imagens novas).
# Clears the folder (only the new images remain).
Get-ChildItem -LiteralPath $pkg -Force | Remove-Item -Recurse -Force

function Copy-Ref([string]$Src, [string]$DestName) {
  if (-not (Test-Path -LiteralPath $Src)) {
    Write-Warning "Ausente: $Src"
    return
  }
  Copy-Item -LiteralPath $Src -Destination (Join-Path $pkg $DestName) -Force
  Write-Output "OK $DestName"
}

switch ($Brand) {
  'angels_care' {
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\angels_logo_sem_fundo.png') 'logo.png'
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\angels_icon.png') 'icone.png'
    if ($WithMascot) {
      Copy-Ref (Join-Path $brandRoot "02_mascote_lino\Mascote Angel's Care.png") 'lino_mascote.png'
      Copy-Ref (Join-Path $brandRoot '02_mascote_lino\Mascote_Angels_Care_transparent.png') 'lino_transparente.png'
      Copy-Ref (Join-Path $brandRoot '03_cenas_refs\angelino_cenario_A_sala_residencial.jpg') 'cena_sala_residencial.jpg'
    }
  }
  'gadget_apps' {
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\logo_gadget_apps_laranja_sem_fundo.png') 'logo.png'
    if ($WithMascot) {
      Copy-Ref (Join-Path $brandRoot '02_mascote\gadgetapps-mascote-oficial.jpg') 'mascote_oficial.jpg'
    }
  }
  'diaria_segura' {
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\LOGO3_full_from_original_4096×1740.png') 'logo.png'
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\LOGO3_icon_1024x1024.png') 'icone.png'
  }
}

Write-Output "PACOTE=$pkg"
Get-ChildItem -LiteralPath $pkg -File | ForEach-Object { $_.FullName }
