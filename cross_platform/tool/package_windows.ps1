$ErrorActionPreference = "Stop"
$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $Root

flutter build windows --release

$Compiler = Get-Command iscc.exe -ErrorAction SilentlyContinue
if (-not $Compiler) {
  throw "Inno Setup 6 is required. Install it, then add iscc.exe to PATH."
}

& $Compiler.Source "packaging\windows\Voice.iss"
Write-Output "build\installer\windows\Voice-Setup-1.0.0.exe"

