param(
    [Parameter(Mandatory=$true)][string]$Path,
    [Parameter(Mandatory=$true)][hashtable]$Pairs,
    [string]$BackupName = 'pcmanager',
    [string]$Encoding = 'utf8'
)

# 以管理员身份运行本脚本。备份后做精确文本替换，保持原编码（UTF-8 无 BOM / 有 BOM）。
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Path)) { throw "文件不存在: $Path" }

$bakRoot = 'C:\ProgramData\DoubaoBackup'
$bakDir = Join-Path $bakRoot $BackupName
if (-not (Test-Path -LiteralPath $bakDir)) { New-Item -ItemType Directory -Path $bakDir -Force | Out-Null }

$name = Split-Path -Leaf $Path
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
Copy-Item -LiteralPath $Path -Destination (Join-Path $bakDir "$name.$stamp.bak") -Force
$firstBak = Join-Path $bakDir "$name.bak"
if (-not (Test-Path -LiteralPath $firstBak)) { Copy-Item -LiteralPath $Path -Destination $firstBak -Force }

$bytes = [IO.File]::ReadAllBytes($Path)
$hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
$text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)

$changed = 0
foreach ($k in $Pairs.Keys) {
    $from = [string]$k
    $to = [string]$Pairs[$k]
    $count = ([regex]::Matches($text, [regex]::Escape($from))).Count
    if ($count -eq 0) {
        Write-Warning "未找到待替换片段: $from"
        continue
    }
    $text = $text.Replace($from, $to)
    $changed += $count
    Write-Output ("替换 {0} 处: {1}" -f $count, $from.Substring(0, [Math]::Min(60, $from.Length)))
}

if ($changed -eq 0) { throw '没有任何替换生效，文件未写入。请检查片段是否与当前版本一致。' }

$enc = New-Object Text.UTF8Encoding($hasBom)
try {
    [IO.File]::WriteAllText($Path, $text, $enc)
} catch {
    throw "写入失败（可能被管家占用，先关闭 PCManager.exe 再试）: $($_.Exception.Message)"
}

Write-Output "已写入 $Path（共 $changed 处），备份在 $bakDir"