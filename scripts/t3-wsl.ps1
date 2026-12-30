# Run in elevated Windows PowerShell as the Windows user who owns the distro.
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]*$')]
    [string]$Distribution = 'Ubuntu',
    [switch]$Remove
)

$ErrorActionPreference = 'Stop'
$owner = [Security.Principal.WindowsIdentity]::GetCurrent()
$name = "DevSetup-T3-WSL-$Distribution-$($owner.User.Value)"
if ($Remove) {
    if ($PSCmdlet.ShouldProcess($name, 'Stop and remove keep-alive task')) {
        Stop-ScheduledTask -TaskName $name
        Unregister-ScheduledTask -TaskName $name -Confirm:$false
    }
    return
}

$wsl = Join-Path $env:SystemRoot 'System32\wsl.exe'
# Check the distribution in the registering user's context, not SYSTEM's.
& $wsl -d $Distribution --exec /usr/bin/test -d /run/systemd/system
if ($LASTEXITCODE -ne 0) {
    throw "Check that $Distribution belongs to this Windows user and uses systemd."
}

$action = New-ScheduledTaskAction -Execute $wsl -Argument "-d $Distribution --exec /usr/bin/sleep infinity"
$principal = New-ScheduledTaskPrincipal -UserId $owner.Name -LogonType S4U -RunLevel Limited
$boot = New-ScheduledTaskTrigger -AtStartup
$retry = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) -RepetitionInterval (New-TimeSpan -Minutes 5)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 10 -RestartInterval (New-TimeSpan -Minutes 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
if ($PSCmdlet.ShouldProcess($name, 'Register or update and start WSL keep-alive')) {
    Register-ScheduledTask -TaskName $name -Action $action -Principal $principal -Trigger @($boot, $retry) -Settings $settings -Description 'Keep WSL running for the T3 user service.' -Force | Out-Null
    if ((Get-ScheduledTask -TaskName $name).State -ne 'Running') {
        Start-ScheduledTask -TaskName $name
    }
    Get-ScheduledTask -TaskName $name | Select-Object TaskName, State
}
