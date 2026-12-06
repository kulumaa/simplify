# ============================================================================
# huawei-pcmanager-lite / 步骤4：恢复服务并启动管家 + 截图自检
# 用法（普通权限即可）：powershell -NoProfile -ExecutionPolicy Bypass -File <本文件>
# 输出截图：$env:TEMP\pcmanager_check.jpg
# ============================================================================
$ErrorActionPreference = 'Continue'

# 1) 服务兜底：确认基础服务在跑（apply_lite.ps1 删 Hiview 时会临时停过它）
$svc = Get-Service MBAMainService -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -ne 'Running') { Start-Service MBAMainService; Start-Sleep 2 }
Get-Service MBAMainService -ErrorAction SilentlyContinue | Select-Object Name, Status | Format-Table -AutoSize

# 2) 启动管家
Start-Process 'C:\Program Files\Huawei\PCManager\PCManager.exe'
Start-Sleep 12

$p = Get-Process PCManager -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { 'PCManager 未能启动，检查事件查看器 Application 日志'; exit 1 }

# 3) 截图：必须先置顶 + SetWindowPos，否则 CopyFromScreen 拍到的是前置窗口；
#    PrintWindow 对分层窗口只会返回空白，不要用。
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;using System.Runtime.InteropServices;
public class PcmShot{
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  public struct R{ public int L, T, Ri, B; }
}
'@
$h = $p.MainWindowHandle
[PcmShot]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0001) | Out-Null
Start-Sleep 4
$r = New-Object PcmShot+R
[PcmShot]::GetWindowRect($h, [ref]$r) | Out-Null
$w = [Math]::Min(420, $r.Ri - $r.L)
$hh = [Math]::Min(1120, $r.B - $r.T)
$bmp = New-Object Drawing.Bitmap $w, $hh
$g = [Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size)
$g.Dispose()
$out = Join-Path $env:TEMP 'pcmanager_check.jpg'
$bmp.Save($out, [Drawing.Imaging.ImageFormat]::Jpeg)
"SHOT=$out"