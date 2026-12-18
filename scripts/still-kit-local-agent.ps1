# Agentinho local: escuta 127.0.0.1:7921 e monta {pasta da marca}\{postId}.
# Local agent: listens on 127.0.0.1:7921 and builds {brand folder}\{postId}.
# Deixe rodando enquanto usa o Publisher no navegador.
# Keep it running while using Publisher in the browser.
# Usa TcpListener (evita conflito de URL ACL do HttpListener no Windows).
# Uses TcpListener (avoids Windows HttpListener URL ACL conflicts).
param(
  [int]$Port = 7921
)

$ErrorActionPreference = 'Stop'
$prepareScript = Join-Path $PSScriptRoot 'prepare-post-package.ps1'
Write-Host "Still-kit agent em http://127.0.0.1:$Port/prepare"
Write-Host "Ctrl+C para parar."

$endpoint = [System.Net.IPEndPoint]::new([System.Net.IPAddress]::Loopback, $Port)
$listener = [System.Net.Sockets.TcpListener]::new($endpoint)
try {
  $listener.Start()
} catch {
  Write-Host "Falha ao abrir porta $Port : $_"
  Write-Host "Feche outro processo na $Port e tente de novo."
  exit 1
}

function Read-HttpRequest([System.Net.Sockets.TcpClient]$client) {
  $stream = $client.GetStream()
  $stream.ReadTimeout = 30000
  $buffer = New-Object byte[] 65536
  $ms = New-Object System.IO.MemoryStream
  while ($true) {
    $n = $stream.Read($buffer, 0, $buffer.Length)
    if ($n -le 0) { break }
    $ms.Write($buffer, 0, $n)
    $text = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
    if ($text -match "`r`n`r`n") { break }
    if ($ms.Length -gt 2MB) { break }
  }
  $raw = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
  $parts = $raw -split "`r`n`r`n", 2
  $header = $parts[0]
  $body = if ($parts.Count -gt 1) { $parts[1] } else { '' }
  $lines = $header -split "`r`n"
  $reqLine = $lines[0]
  $method, $path, $null = $reqLine -split ' ', 3
  $contentLength = 0
  foreach ($line in $lines) {
    if ($line -match '^(?i)Content-Length:\s*(\d+)') {
      $contentLength = [int]$Matches[1]
    }
  }
  $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($body)
  while ($bodyBytes.Length -lt $contentLength) {
    $need = $contentLength - $bodyBytes.Length
    $chunk = New-Object byte[] ([Math]::Min($need, 65536))
    $n = $stream.Read($chunk, 0, $chunk.Length)
    if ($n -le 0) { break }
    $bodyBytes = $bodyBytes + $chunk[0..($n - 1)]
  }
  if ($contentLength -gt 0 -and $bodyBytes.Length -gt $contentLength) {
    $bodyBytes = $bodyBytes[0..($contentLength - 1)]
  }
  $bodyText = [System.Text.Encoding]::UTF8.GetString($bodyBytes)
  return @{
    Method = $method
    Path   = $path
    Body   = $bodyText
    Stream = $stream
  }
}

function Write-HttpJson($stream, [int]$code, $obj) {
  $json = ($obj | ConvertTo-Json -Compress -Depth 6)
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  $statusText = switch ($code) {
    200 { 'OK' }
    204 { 'No Content' }
    400 { 'Bad Request' }
    404 { 'Not Found' }
    default { 'Error' }
  }
  $header = "HTTP/1.1 $code $statusText`r`n" +
    "Content-Type: application/json; charset=utf-8`r`n" +
    "Access-Control-Allow-Origin: *`r`n" +
    "Access-Control-Allow-Methods: POST, OPTIONS`r`n" +
    "Access-Control-Allow-Headers: Content-Type`r`n" +
    "Access-Control-Allow-Private-Network: true`r`n" +
    "Content-Length: $($bytes.Length)`r`n" +
    "Connection: close`r`n`r`n"
  $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
  $stream.Write($headerBytes, 0, $headerBytes.Length)
  if ($code -ne 204 -and $bytes.Length -gt 0) {
    $stream.Write($bytes, 0, $bytes.Length)
  }
  $stream.Flush()
}

while ($true) {
  $client = $listener.AcceptTcpClient()
  try {
    $req = Read-HttpRequest $client
    $stream = $req.Stream
    if ($req.Method -eq 'OPTIONS') {
      Write-HttpJson $stream 204 @{ ok = $true }
      continue
    }
    if ($req.Method -ne 'POST' -or $req.Path -ne '/prepare') {
      Write-HttpJson $stream 404 @{ ok = $false; error = 'Use POST /prepare' }
      continue
    }
    $data = $req.Body | ConvertFrom-Json
    $postId = [string]$data.postId
    $brand = [string]$data.brand
    $withMascot = [bool]$data.withMascot
    $motion = $false
    if ($null -ne $data.PSObject.Properties['motion']) {
      $motion = [bool]$data.motion
    }
    $prompt = [string]$data.prompt
    if ([string]::IsNullOrWhiteSpace($postId) -or [string]::IsNullOrWhiteSpace($brand)) {
      Write-HttpJson $stream 400 @{ ok = $false; error = 'postId e brand obrigatórios' }
      continue
    }
    $promptFile = Join-Path $env:TEMP ("publisher_{0}_{1}.txt" -f ($(if ($motion) { 'motion' } else { 'still' })), $postId)
    if (-not [string]::IsNullOrWhiteSpace($prompt)) {
      Set-Content -LiteralPath $promptFile -Value $prompt -Encoding UTF8
    }
    $args = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $prepareScript, '-PostId', $postId, '-Brand', $brand)
    if ($withMascot) { $args += '-WithMascot' }
    if ($motion) { $args += '-Motion' }
    if (Test-Path -LiteralPath $promptFile) {
      $args += @('-PromptFile', $promptFile)
    }
    $out = & powershell.exe @args 2>&1 | Out-String
    # Mesma pasta por marca do prepare-post-package.ps1.
    # Same per-brand folder as prepare-post-package.ps1.
    $brandFolder = switch ($brand) {
      'angels_care' { "Angel's Care" }
      'gadget_apps' { 'Gadget Apps' }
      default { "Di{0}ria Segura" -f [char]0x00E1 }
    }
    $pkg = "G:\Meu Drive\GadgetApps\Marketing\$brandFolder\Posts Redes Sociais\$postId"
    Write-Host "OK $pkg"
    Write-HttpJson $stream 200 @{ ok = $true; folder = $pkg; log = $out }
  } catch {
    try {
      if ($null -ne $stream) {
        Write-HttpJson $stream 500 @{ ok = $false; error = "$_" }
      }
    } catch {}
    Write-Host "ERR $_"
  } finally {
    try { $client.Close() } catch {}
  }
}
