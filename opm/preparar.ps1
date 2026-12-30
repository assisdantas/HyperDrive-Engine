<#
  Monta em opm\saida a pasta HyperdriveEngine, só com os arquivos do repositório, e o .zip dela.
  É essa pasta que se escolhe no Online Package Manager: ele empacota tudo o que encontra, e na
  pasta de trabalho há saída de compilação e cópias de segurança.

  Antes, confere se a versão é a mesma em todos os pacotes, no CHANGELOG e no arquivo de atualização.
  Não envia nada.
#>
#requires -Version 7
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
$saida = Join-Path $PSScriptRoot 'saida'
$nome = 'HyperdriveEngine'

$versoes = [ordered]@{}
$json = Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot "update_$nome.json") | ConvertFrom-Json
# Um .lpk por componente, na pasta dele. As cópias em backup ficam um nível abaixo.
foreach ($lpk in Get-ChildItem "$raiz\*\*.lpk" | ForEach-Object { "$($_.Directory.Name)\$($_.Name)" }) {
  if ((Split-Path $lpk -Leaf) -notin $json.UpdateLazPackages.Name) { throw "$lpk não está no update_$nome.json." }
  $v = ([xml](Get-Content -Raw -Encoding UTF8 (Join-Path $raiz $lpk))).CONFIG.Package.Version | Where-Object Major
  $versoes[$lpk] = '{0}.{1}.{2}.{3}' -f [int]$v.Major, [int]$v.Minor, [int]$v.Release, [int]$v.Build
}
foreach ($p in $json.UpdateLazPackages) { $versoes["update_$nome.json, $($p.Name)"] = $p.Version }
if ($json.UpdatePackageData.DownloadZipURL -notmatch '/v(\d+\.\d+\.\d+)\.zip$') { throw 'DownloadZipURL não termina em /vX.Y.Z.zip.' }
$versoes["update_$nome.json, DownloadZipURL"] = "$($Matches[1]).0"
if ((Get-Content -Raw -Encoding UTF8 (Join-Path $raiz 'CHANGELOG.md')) -notmatch '(?m)^## (\S+)') { throw 'CHANGELOG sem versão.' }
$v = $Matches[1]
while ($v -match '^\d' -and $v.Split('.').Count -lt 4) { $v += '.0' }
$versoes['CHANGELOG.md'] = $v
if (@($versoes.Values | Select-Object -Unique).Count -ne 1) {
  $versoes.GetEnumerator() | ForEach-Object { Write-Host ('{0,-14} {1}' -f $_.Value, $_.Key) }
  throw 'As versões não batem.'
}

# Os arquivos do git, sem os ignorados. A pasta opm não faz parte do pacote.
$git = @('-C', $raiz, '-c', 'core.quotepath=off')
$antes = [Console]::OutputEncoding
[Console]::OutputEncoding = [Text.Encoding]::UTF8
try {
  $arquivos = git @git ls-files --cached --others --exclude-standard |
    Where-Object { $_ -notlike 'opm/*' -and (Test-Path -LiteralPath (Join-Path $raiz $_)) }
  $pendentes = @(git @git status --porcelain).Count
} finally {
  [Console]::OutputEncoding = $antes
}
if (-not $arquivos) { throw 'O git não listou nenhum arquivo.' }

if (Test-Path $saida) { Remove-Item $saida -Recurse -Force }
foreach ($a in $arquivos) {
  $destino = Join-Path "$saida\$nome" $a
  New-Item -ItemType Directory -Force (Split-Path $destino) | Out-Null
  Copy-Item -LiteralPath (Join-Path $raiz $a) $destino
}
Compress-Archive "$saida\$nome" "$saida\$nome.zip"

Write-Host "Versão $v, $(@($arquivos).Count) arquivos em $saida"
if ($pendentes) { Write-Warning "$pendentes mudanças sem commit: o pacote não é igual ao que está no GitHub." }
