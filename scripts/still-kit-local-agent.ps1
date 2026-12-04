# Agentinho local: escuta 127.0.0.1:7921 e monta Envio_IA\{postId}.
# Local agent: listens on 127.0.0.1:7921 and builds Envio_IA\{postId}.
# Deixe rodando enquanto usa o Publisher no navegador.
# Keep it running while using Publisher in the browser.
param(
  [int]$Port = 7921
)

$ErrorActionPreference = 'Stop'
$prepareScript = Join-Path $PSScriptRoot 'prepare-post-package.ps1'
Write-Host "Still-kit agent em http://127.0.0.1:$Port/prepare"
Write-Host "Ctrl+C para parar."

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()

function Read-Body($req) {
  $reader = [System.IO.StreamReader]::new($req.InputStream, $req.ContentEncoding)
  try { return $reader.ReadToEnd() } finally { $reader.Close() }
}

function Write-Json($res, [int]$code, $obj) {
  $json = ($obj | ConvertTo-Json -Compress)
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  $res.StatusCode = $code
  $res.ContentType = 'application/json; charset=utf-8'
  $res.Headers.Add('Access-Control-Allow-Origin', '*')
  $res.Headers.Add('Access-Control-Allow-Methods', 'POST, OPTIONS')
  $res.Headers.Add('Access-Control-Allow-Headers', 'Content-Type')
  $res.ContentLength64 = $bytes.Length
  $res.OutputStream.Write($bytes, 0, $bytes.Length)
  $res.OutputStream.Close()
}

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $req = $ctx.Request
  $res = $ctx.Response
  try {
    if ($req.HttpMethod -eq 'OPTIONS') {
      $res.StatusCode = 204
      $res.Headers.Add('Access-Control-Allow-Origin', '*')
      $res.Headers.Add('Access-Control-Allow-Methods', 'POST, OPTIONS')
      $res.Headers.Add('Access-Control-Allow-Headers', 'Content-Type')
      $res.Close()
      continue
    }
    if ($req.HttpMethod -ne 'POST' -or $req.Url.AbsolutePath -ne '/prepare') {
      Write-Json $res 404 @{ ok = $false; error = 'Use POST /prepare' }
      continue
    }
    $raw = Read-Body $req
    $data = $raw | ConvertFrom-Json
    $postId = [string]$data.postId
    $brand = [string]$data.brand
    $withMascot = [bool]$data.withMascot
    $prompt = [string]$data.prompt
    if ([string]::IsNullOrWhiteSpace($postId) -or [string]::IsNullOrWhiteSpace($brand)) {
      Write-Json $res 400 @{ ok = $false; error = 'postId e brand obrigatórios' }
      continue
    }
    $promptFile = Join-Path $env:TEMP "publisher_still_$postId.txt"
    if (-not [string]::IsNullOrWhiteSpace($prompt)) {
      Set-Content -LiteralPath $promptFile -Value $prompt -Encoding UTF8
    }
    $args = @('-ExecutionPolicy', 'Bypass', '-File', $prepareScript, '-PostId', $postId, '-Brand', $brand)
    if ($withMascot) { $args += '-WithMascot' }
    if (Test-Path -LiteralPath $promptFile) {
      $args += @('-PromptFile', $promptFile)
    }
    $out = & powershell.exe @args 2>&1 | Out-String
    $pkg = "G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Envio_IA\$postId"
    Write-Host "OK $pkg"
    Write-Json $res 200 @{ ok = $true; folder = $pkg; log = $out }
  } catch {
    Write-Json $res 500 @{ ok = $false; error = "$_" }
  }
}
