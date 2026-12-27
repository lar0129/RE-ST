[CmdletBinding()]
param(
    [ValidateSet('start', 'install', 'uninstall', 'check', 'status')]
    [string]$Action = 'start',
    [string]$AppPath
)
$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$taskName = "Pomotroid-Watchdog-$($identity.User.Value)"
$directory = Join-Path $env:APPDATA 'com.splode.pomotroid'
$script = Join-Path $directory 'watchdog.ps1'
$stamp = Join-Path $directory 'absent-since'

if ($Action -eq 'status') {
    Get-ScheduledTask -TaskName $taskName | Get-ScheduledTaskInfo
    return
}
if ($Action -eq 'uninstall') {
    if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    }
    Remove-Item -LiteralPath $stamp, $script -Force -ErrorAction SilentlyContinue
    return
}

if (!$AppPath) {
    $locations = @($PSScriptRoot, "$env:ProgramFiles\RE-ST", "$env:LOCALAPPDATA\RE-ST", "$env:ProgramFiles\Pomotroid", "$env:LOCALAPPDATA\Pomotroid")
    foreach ($hive in 'HKCU:', 'HKLM:') {
        foreach ($product in 'RE-ST', 'Pomotroid') {
            $key = "$hive\Software\Microsoft\Windows\CurrentVersion\Uninstall\$product"
            $location = (Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).InstallLocation
            if ($location) { $locations += $location.Trim('"') }
        }
    }
    $AppPath = $locations | ForEach-Object { foreach ($exe in 'RE-ST.exe', 'RE-ST-portable.exe', 'pomotroid.exe') { Join-Path $_ $exe } } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if (!$AppPath -or !(Test-Path -LiteralPath $AppPath -PathType Leaf)) {
    throw 'Specify the installed executable with -AppPath.'
}
$AppPath = (Get-Item -LiteralPath $AppPath).FullName

if ($Action -eq 'install') {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    if ($PSCommandPath -ne $script) { Copy-Item -LiteralPath $PSCommandPath -Destination $script -Force }
    $arguments = '-NoProfile -NonInteractive -WindowStyle Hidden -File "{0}" check -AppPath "{1}"' -f $script, $AppPath
    $engine = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $command = New-ScheduledTaskAction -Execute $engine -Argument $arguments
    $principal = New-ScheduledTaskPrincipal -UserId $identity.Name -LogonType Interactive -RunLevel Limited
    $minute = New-TimeSpan -Minutes 1
    $triggers = @(
        New-ScheduledTaskTrigger -AtLogOn -User $identity.Name
        New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval $minute
    )
    $options = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew
    Register-ScheduledTask -TaskName $taskName -Action $command -Trigger $triggers -Settings $options -Principal $principal -Force | Out-Null
    Start-ScheduledTask -TaskName $taskName
    return
}

$name = [IO.Path]::GetFileNameWithoutExtension($AppPath)
$session = (Get-Process -Id $PID).SessionId
$running = Get-Process -Name $name -ErrorAction SilentlyContinue |
    Where-Object { $_.SessionId -eq $session -and $_.Path -eq $AppPath }
if ($running) {
    Remove-Item -LiteralPath $stamp -ErrorAction SilentlyContinue
    return
}
if ($Action -eq 'check') {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $since = 0L
    $saved = Get-Content -LiteralPath $stamp -Raw -ErrorAction SilentlyContinue
    if (![long]::TryParse($saved, [ref]$since) -or $since -le 0 -or $since -gt $now) {
        Set-Content -LiteralPath $stamp -Value $now -Encoding Ascii
        return
    }
    if ($now - $since -lt 3600) { return }
}
Start-Process -FilePath $AppPath -WorkingDirectory (Split-Path -Parent $AppPath)
Remove-Item -LiteralPath $stamp -ErrorAction SilentlyContinue
