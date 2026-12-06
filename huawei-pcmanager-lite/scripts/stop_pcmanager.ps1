# ============================================================================
# huawei-pcmanager-lite / 步骤1：停止 PCManager 相关进程与服务
# 用法（提权）：Start-Process powershell.exe -Verb RunAs -PassThru -Wait `
#   -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','<本文件绝对路径>'
# 注意：只停 PCManager(HwMdcUI 例外见下)，不要停 MBAMainService 之外的华为服务
# ============================================================================
$ErrorActionPreference = 'Continue'

# 界面进程：不停会占用 mainpage.xml / plugincfg.xml 并缓存布局
'PCManager', 'MessageCenterUI', 'HwMdcUI', 'HwMdcCenter' | ForEach-Object {
    Get-Process $_ -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}

# 防止管家自动拉起
Start-Sleep 2
$still = Get-Process 'PCManager','MessageCenterUI','HwMdcUI','HwMdcCenter' -ErrorAction SilentlyContinue
if ($still) { "警告：以下进程仍在运行 -> " + ($still.ProcessName -join ', ') }
else { 'OK：界面进程已全部退出' }

Get-Service MBAMainService -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Format-Table -AutoSize