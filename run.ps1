param(
  [switch]$InstallLove
)

function Find-Love {
  $cmd = Get-Command love -ErrorAction SilentlyContinue
  if ($cmd) {
    return $cmd.Source
  }

  $candidates = @(
    'C:\Program Files\LOVE\love.exe',
    'C:\Program Files (x86)\LOVE\love.exe',
    'C:\Program Files\LOVE 11.5\love.exe',
    'C:\Program Files (x86)\LOVE 11.5\love.exe',
    "$env:LOCALAPPDATA\LOVE\love.exe",
    "$env:LOCALAPPDATA\Programs\LOVE\love.exe"
  )

  foreach ($path in $candidates) {
    if (Test-Path -LiteralPath $path) {
      return $path
    }
  }

  return $null
}

$love = Find-Love

if (-not $love -and $InstallLove) {
  $winget = Get-Command winget -ErrorAction SilentlyContinue
  if (-not $winget) {
    Write-Host "winget nao foi encontrado neste Windows."
    Write-Host "Instale o Love2D manualmente em https://love2d.org/ e rode este script de novo."
    exit 1
  }

  Write-Host "Instalando Love2D via winget..."
  & winget install --id Love2d.Love2d --exact --source winget --accept-package-agreements --accept-source-agreements
  $love = Find-Love
}

if (-not $love) {
  Write-Host "Love2D nao foi encontrado."
  Write-Host "Opcao rapida:"
  Write-Host "  .\run.ps1 -InstallLove"
  Write-Host ""
  Write-Host "Ou instale manualmente:"
  Write-Host "  winget install --id Love2d.Love2d --exact --source winget"
  Write-Host ""
  Write-Host "Depois rode:"
  Write-Host "  .\run.ps1"
  exit 1
}

& $love "$PSScriptRoot"
