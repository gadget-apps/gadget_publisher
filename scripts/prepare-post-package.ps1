# Monta o kit do still em Envio_IA\{PostId}\ (uma pasta = tudo para a IA).
# Builds the still kit in Envio_IA\{PostId}\ (one folder = everything for the AI).
# Uso: .\prepare-post-package.ps1 -PostId <id> -Brand angels_care|gadget_apps|diaria_segura [-WithMascot] [-PromptFile path]
param(
  [Parameter(Mandatory = $true)][string]$PostId,
  [Parameter(Mandatory = $true)][ValidateSet('angels_care', 'gadget_apps', 'diaria_segura')][string]$Brand,
  [switch]$WithMascot,
  [string]$PromptFile = ''
)

$ErrorActionPreference = 'Stop'
$marcasRoot = 'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Marcas'
$pkgRoot = 'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Envio_IA'
$pkg = Join-Path $pkgRoot $PostId
$brandRoot = Join-Path $marcasRoot $Brand

New-Item -ItemType Directory -Force -Path $pkg | Out-Null

# Limpa só esta pasta do post (não apaga outros posts em Envio_IA).
# Clears only this post folder (does not wipe other posts in Envio_IA).
Get-ChildItem -LiteralPath $pkg -Force -ErrorAction SilentlyContinue |
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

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
      $oficialPng = Join-Path $brandRoot '02_mascote\gadgetapps-mascote-oficial.png'
      $oficialJpg = Join-Path $brandRoot '02_mascote\gadgetapps-mascote-oficial.jpg'
      if (Test-Path -LiteralPath $oficialPng) {
        Copy-Ref $oficialPng 'mascote_oficial.png'
      } elseif (Test-Path -LiteralPath $oficialJpg) {
        Copy-Ref $oficialJpg 'mascote_oficial.jpg'
      }
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_gat_transparent.png') 'mascote_transparente.png'
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_gat_9x16_transparent.png') 'mascote_9x16_transparente.png'
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_gat_ambiente_bokeh_laranja.jpg') 'ambiente_bokeh_laranja.jpg'
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_gat_ambiente_logo_laranja.jpg') 'ambiente_logo_laranja.jpg'
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_gat_ambiente_9x16_creme_laranja.jpg') 'ambiente_9x16_creme_laranja.jpg'
    }
  }
  'diaria_segura' {
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\LOGO3_full_from_original_4096×1740.png') 'logo.png'
    Copy-Ref (Join-Path $brandRoot '01_logomarcas\LOGO3_icon_1024x1024.png') 'icone.png'
    if ($WithMascot) {
      # Copia matrizes se existirem em Marcas\diaria_segura\02_mascote.
      # Copies matrices when present under Marcas\diaria_segura\02_mascote.
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_ds_oficial.png') 'mascote_oficial.png'
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_ds_transparent.png') 'mascote_transparente.png'
      Copy-Ref (Join-Path $brandRoot '02_mascote\mascote_ds_9x16_transparent.png') 'mascote_9x16_transparente.png'
    }
  }
}

if ($PromptFile -and (Test-Path -LiteralPath $PromptFile)) {
  Copy-Item -LiteralPath $PromptFile -Destination (Join-Path $pkg 'pedido_still.txt') -Force
  Write-Output 'OK pedido_still.txt'
}

Write-Output "PACOTE=$pkg"
Get-ChildItem -LiteralPath $pkg -File | ForEach-Object { $_.Name }
