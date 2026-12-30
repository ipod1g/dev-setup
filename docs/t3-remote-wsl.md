# Unattended T3 Code on Windows and WSL 2

Use this when replacing a workstation or moving offices. A phone and a Mac can each reach the same Linux projects through [T3 Connect](https://t3.codes/docs/remote-access). The Mac can be asleep. Windows must stay powered on, awake and online.

**Moving the same PC?** Try the phone over cellular first. If it works, skip installation. Check that the new network comes up before Windows sign-in. A captive portal or login-only VPN can prevent unattended access. No inbound port or fixed office IP is required for T3 Connect.

## 1. Prepare the host

1. In Windows PowerShell, run `wsl --list --verbose`. On a fresh PC, use `wsl --install -d Ubuntu`, reboot if prompted, then launch Ubuntu once to create the Linux user. Use the Windows account that will own the task throughout.
2. In Ubuntu, check `ps -p 1 -o comm=` for `systemd`. If missing, [enable systemd](https://learn.microsoft.com/en-us/windows/wsl/systemd) in the existing `/etc/wsl.conf`. Once work is idle, run `wsl --shutdown` from Windows and reopen Ubuntu. This stops all WSL distributions.
3. Follow the [repository setup](../README.md) inside WSL with `installAgents` and `configureT3` enabled. Verify `command -v t3`, clone your projects and sign in to each agent provider in Ubuntu. Use the same Linux user for T3 and SSH.
4. Set Windows to stay awake on AC power. Check local policy before enabling unattended access. A pre-boot PIN or firmware prompt still requires someone onsite.

## 2. Link T3 inside Ubuntu

Wait for active agent turns to finish. Starting the background service may restart the server.

```sh
sudo loginctl enable-linger "$(id -un)"
t3 up --connect
systemctl --user is-enabled t3code.service
systemctl --user is-active t3code.service
t3 connect status
```

Approve the sign-in on a trusted device using the phone's account. Expect an enabled, active service and a reachable tunnel. Lingering starts the user service without a Linux login. If an SSH-launched T3 server already owns the data directory, let its turns finish, disconnect the SSH client and gracefully stop that server before retrying. Keep the original Linux home to retain existing threads.

## 3. Start Ubuntu before Windows login

[Systemd services alone do not keep WSL alive](https://learn.microsoft.com/en-us/windows/wsl/systemd). If you already have a working boot task that keeps Ubuntu running, skip this step. Otherwise run from the repository root in elevated **Windows PowerShell** as the distro owner.

```powershell
.\scripts\t3-wsl.ps1 -Distribution Ubuntu -WhatIf
.\scripts\t3-wsl.ps1 -Distribution Ubuntu
Get-ScheduledTask -TaskName 'DevSetup-T3-WSL-*' | Select-Object TaskName, State
```

Substitute the registered distribution name. The preview starts WSL to check systemd. The script registers one limited-permission task per user and distro. It runs Linux sleep indefinitely at boot, retries every five minutes if stopped and ignores overlapping starts. S4U stores no Windows password. Domain policy must permit batch logon. The script leaves firewall, power, SSH and T3 account settings alone.

## 4. Verify from outside the office

- Sign in on the phone and Mac. Under **Settings → Environments**, enable the remote host. Open a remote project and confirm an existing thread is visible.
- With the Mac asleep and phone Wi-Fi off, open a remote terminal and check `hostname` and `pwd`.
- During a maintenance window, reboot Windows and leave it at the login screen. Allow several minutes, then repeat the phone check **before signing in**. Arrange local recovery access for this first test.
- If offline, inspect Task Scheduler history first. Opening Ubuntu or SSH can mask a startup failure. Then check `loginctl show-user "$USER" -p Linger`, `journalctl --user -u t3code.service -n 50` and `t3 connect status` in Ubuntu. Keep logs private.

## Optional Mac SSH route

If you also need SSH, use an approved private network and key authentication. Verify the new host key independently, then test `ssh <alias>` from the Mac. Add the alias in **Settings → Environments → Add environment → SSH**. Confirm it reaches the same Linux user and home. SSH on the Mac alone does not enroll the phone.

If your office uses Windows port forwarding to WSL, recheck the Windows listener address, firewall scope and current Ubuntu address after a move or reboot. A forwarding monitor must refresh the mapping when the WSL address changes. This script does not create an SSH listener or update an existing mapping. Keep site-specific addresses, keys, sign-in links and tokens outside this repository.

## Maintenance and removal

The retry trigger can reopen Ubuntu after a deliberate shutdown. Before extended maintenance, remove the keep-alive from Windows PowerShell with `.\scripts\t3-wsl.ps1 -Distribution Ubuntu -Remove`. Run the install command again to restore it. Removal leaves the Linux service and account link intact. When retiring a PC, also run `t3 connect logout` in Ubuntu and review authorized devices in T3. Back up any local work separately.
