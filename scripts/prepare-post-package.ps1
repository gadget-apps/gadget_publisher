# Monta o kit do still em {pasta da marca}\{PostId}\ (uma pasta = tudo para a IA).
# Builds the still kit in {brand folder}\{PostId}\ (one folder = everything for the AI).
# PostId = código operacional MARCA-AAAAMMDD-NNN (ex.: GAT-20261210-001).
# PostId = operational code BRAND-YYYYMMDD-NNN (e.g. GAT-20261210-001).
# Uso: .\prepare-post-package.ps1 -PostId <id> -Brand angels_care|gadget_apps|diaria_segura [-WithMascot] [-Motion] [-PromptFile path] [-CaptionFile path]
param(
  [Parameter(Mandatory = $true)][string]$PostId,
  [Parameter(Mandatory = $true)][ValidateSet('angels_care', 'gadget_apps', 'diaria_segura')][string]$Brand,
  [switch]$WithMascot,
  [switch]$Motion,
  [string]$PromptFile = '',
  [string]$CaptionFile = ''
)

$ErrorActionPreference = 'Stop'
$marcasRoot = 'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Marcas'
# Pasta de posts de cada marca no Drive ([char]0x00E1 = "á", evita erro de acento no PS 5).
# Each brand's posts folder on Drive ([char]0x00E1 = "á", avoids accent issues on PS 5).
$marketing = 'G:\Meu Drive\GadgetApps\Marketing'
$pkgRoot = switch ($Brand) {
  'angels_care' { Join-Path $marketing "Angel's Care\Posts Redes Sociais" }
  'gadget_apps' { Join-Path $marketing 'Gadget Apps\Posts Redes Sociais' }
  'diaria_segura' { Join-Path $marketing ("Di{0}ria Segura\Posts Redes Sociais" -f [char]0x00E1) }
}
$histRoot = Join-Path $pkgRoot '_historico'
$pkg = Join-Path $pkgRoot $PostId
$brandRoot = Join-Path $marcasRoot $Brand

# Pastas de outros posts e _historico nunca são apagadas.
# Other post folders and _historico are never deleted.
New-Item -ItemType Directory -Force -Path $pkgRoot | Out-Null
New-Item -ItemType Directory -Force -Path $histRoot | Out-Null

# Se a pasta do post já tem conteúdo, arquiva em _historico (não sobrescreve o passado).
# If the post folder already has content, archive under _historico (do not erase history).
if (Test-Path -LiteralPath $pkg) {
  $hasContent = @(Get-ChildItem -LiteralPath $pkg -Force -ErrorAction SilentlyContinue).Count -gt 0
  if ($hasContent) {
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $archive = Join-Path $histRoot ("{0}_{1}" -f $PostId, $stamp)
    Move-Item -LiteralPath $pkg -Destination $archive -Force
    Write-Output "HISTORICO=$archive"
  }
}

New-Item -ItemType Directory -Force -Path $pkg | Out-Null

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
  $pedidoName = if ($Motion) { 'pedido_motion.txt' } else { 'pedido_still.txt' }
  Copy-Item -LiteralPath $PromptFile -Destination (Join-Path $pkg $pedidoName) -Force
  Write-Output "OK $pedidoName"
}

# Legenda pronta para colar em grupos do Facebook / reuso.
# Ready caption to paste in Facebook groups / reuse.
if ($CaptionFile -and (Test-Path -LiteralPath $CaptionFile)) {
  Copy-Item -LiteralPath $CaptionFile -Destination (Join-Path $pkg 'legenda.txt') -Force
  Write-Output "OK legenda.txt"
}

# Tema musical da MARCA — obrigatório no kit motion. AGC e DSG = Angel's Care Theme;
# GAT = Gadget Apps Posts Theme. Nunca cruzar.
# Brand music theme — required in the motion kit. AGC and DSG = Angel's Care Theme;
# GAT = Gadget Apps Posts Theme. Never cross them.
if ($Motion) {
  if ($Brand -eq 'gadget_apps') {
    $themeSrc = 'D:\GadgetApps\Marketing\Materiais em comum\Gadget Apps Posts Theme.wav'
    if (-not (Test-Path -LiteralPath $themeSrc)) {
      $themeSrc = 'C:\GadgetApps\Marketing\Materiais em comum\Gadget Apps Posts Theme.wav'
    }
    $themeName = 'gadget_apps_posts_theme.wav'
  } else {
    $themeSrc = "C:\Gadget Sound Lab\05-Projects\Angel's Care Theme\Exported\Angel's Care Theme.wav"
    $themeName = 'angels_care_theme.wav'
  }
  Copy-Ref $themeSrc $themeName
}

Write-Output "PACOTE=$pkg"
Get-ChildItem -LiteralPath $pkg -File | ForEach-Object { $_.Name }
