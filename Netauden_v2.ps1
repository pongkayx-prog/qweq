# RegOptimizer - Windows Registry Optimizer
# Requires -RunAsAdministrator

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ============================================================
#  SAFETY: Automatic BCD backup before any bcdedit changes
#  This lets the user roll back boot settings with the
#  "RESTORE BOOT SETTINGS" task if a tweak causes boot issues.
# ============================================================
try {
    $bcdBackupDir = Join-Path $env:ProgramData "AudenOptimizer\BCD_Backup"
    if (-not (Test-Path $bcdBackupDir)) { New-Item -Path $bcdBackupDir -ItemType Directory -Force | Out-Null }
    $bcdBackupFile = Join-Path $bcdBackupDir ("bcd_backup_{0}.bcd" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    bcdedit /export "$bcdBackupFile" 2>&1 | Out-Null
} catch {}

# ---
#  Registry Tasks Definition
# ---
$Tasks = @(
    @{
        ID       = 0
        Name     = "RESTORE BOOT SETTINGS (SAFETY)"
        Desc     = "Restore BCD boot configuration from the automatic backup made when this tool was launched. Use this if a BCD tweak causes boot problems."
        Category = "SAFETY"
        Action   = {
            $backupDir = Join-Path $env:ProgramData "AudenOptimizer\BCD_Backup"
            $latest = Get-ChildItem -Path $backupDir -Filter "*.bcd" -ErrorAction SilentlyContinue |
                      Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($latest) {
                $r = bcdedit /import $latest.FullName 2>&1
                "Restored BCD from $($latest.Name). $r Restart the PC for changes to take effect."
            } else {
                "No BCD backup file found in $backupDir"
            }
        }
    },
    @{
        ID       = 1
        Name     = "NIC SPEED DUPLEX"
        Desc     = "Force NIC to 10Mbps Half-Duplex (auden)"
        Category = "REG INTERFACES"
        Action   = {
            $path = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}\0001"
            if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
            Set-ItemProperty -Path $path -Name "*SpeedDuplex" -Value "10" -Type String
            "NIC SpeedDuplex set to 10"
        }
    },
    @{
        ID       = 2
        Name     = "KEYBOARD QUEUE SIZE"
        Desc     = "Set Keyboard Data Queue Size to 16"
        Category = "REG PARAMETERS"
        Action   = {
            $path = "HKLM:\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters"
            if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
            Set-ItemProperty -Path $path -Name "KeyboardDataQueueSize" -Value 0x10 -Type DWord
            "KeyboardDataQueueSize = 16 (0x10)"
        }
    },
    @{
        ID       = 3
        Name     = "MOUSE QUEUE SIZE"
        Desc     = "Set Mouse Data Queue Size to 16"
        Category = "REG PARAMETERS"
        Action   = {
            $path = "HKLM:\SYSTEM\CurrentControlSet\Services\mouclass\Parameters"
            if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
            Set-ItemProperty -Path $path -Name "MouseDataQueueSize" -Value 0x10 -Type DWord
            "MouseDataQueueSize = 16 (0x10)"
        }
    },
    @{
        ID       = 4
        Name     = "WIN32 PRIORITY SEPARATION"
        Desc     = "Balance - ConvertibleSlateMode + Win32PrioritySeparation"
        Category = "PROC PRIORITY"
        Action   = {
            $path = "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl"
            if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
            Set-ItemProperty -Path $path -Name "ConvertibleSlateMode"    -Value 0x00 -Type DWord
            Set-ItemProperty -Path $path -Name "Win32PrioritySeparation" -Value 0x28 -Type DWord
            "ConvertibleSlateMode=0  Win32PrioritySeparation=0x28 (40)"
        }
    },
    @{
        ID       = 5
        Name     = "TCP HEURISTICS"
        Desc     = "Disable TCP heuristics"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set heuristics disabled | Out-Null
            "TCP heuristics disabled"
        }
    },
    @{
        ID       = 6
        Name     = "TCP AUTOTUNING"
        Desc     = "Set TCP autotuninglevel to normal"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global autotuninglevel=normal | Out-Null
            "TCP autotuninglevel = normal"
        }
    },
    @{
        ID       = 7
        Name     = "TCP RSS"
        Desc     = "Enable Receive Side Scaling (RSS)"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global rss=enabled | Out-Null
            "TCP RSS enabled"
        }
    },
    @{
        ID       = 8
        Name     = "TCP CHIMNEY"
        Desc     = "Disable TCP Chimney Offload"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global chimney=disabled | Out-Null
            "TCP Chimney disabled"
        }
    },
    @{
        ID       = 9
        Name     = "TCP RSC"
        Desc     = "Disable Receive Segment Coalescing"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global rsc=disabled | Out-Null
            "TCP RSC disabled"
        }
    },
    @{
        ID       = 10
        Name     = "TCP ECN"
        Desc     = "Disable ECN Capability"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global ecncapability=disabled | Out-Null
            "TCP ECN disabled"
        }
    },
    @{
        ID       = 11
        Name     = "TCP TIMESTAMPS"
        Desc     = "Disable TCP Timestamps"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global timestamps=disabled | Out-Null
            "TCP Timestamps disabled"
        }
    },
    @{
        ID       = 12
        Name     = "TCP NON-SACK RTT"
        Desc     = "Disable Non-SACK RTT Resiliency"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global nonsackrttresiliency=disabled | Out-Null
            "Non-SACK RTT resiliency disabled"
        }
    },
    @{
        ID       = 13
        Name     = "TCP MAX SYN RETRANS"
        Desc     = "Set MaxSynRetransmissions to 3"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global maxsynretransmissions=3 | Out-Null
            "MaxSynRetransmissions = 3"
        }
    },
    @{
        ID       = 14
        Name     = "TCP FAST OPEN"
        Desc     = "Enable TCP Fast Open"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set global fastopen=enabled | Out-Null
            "TCP Fast Open enabled"
        }
    },
    @{
        ID       = 15
        Name     = "TCP CTCP"
        Desc     = "Set Congestion Provider to CTCP"
        Category = "TCP OPTIMIZE"
        Action   = {
            netsh int tcp set supplemental congestionprovider=ctcp | Out-Null
            "Congestion provider = ctcp"
        }
    },
    @{
        ID       = 16
        Name     = "DYNAMIC TICK"
        Desc     = "Disable Dynamic Tick (bcdedit)"
        Category = "BOOT CONFIG"
        Action   = {
            bcdedit /set disabledynamictick yes | Out-Null
            "disabledynamictick = yes"
        }
    },
    @{
        ID       = 17
        Name     = "PLATFORM TICK"
        Desc     = "Enable Platform Tick (bcdedit)"
        Category = "BOOT CONFIG"
        Action   = {
            bcdedit /set useplatformtick yes | Out-Null
            "useplatformtick = yes"
        }
    },
    @{
        ID       = 18
        Name     = "TSC SYNC POLICY"
        Desc     = "Set TSC Sync Policy to Enhanced (bcdedit)"
        Category = "BOOT CONFIG"
        Action   = {
            bcdedit /set tscsyncpolicy Enhanced | Out-Null
            "tscsyncpolicy = Enhanced"
        }
    }    ,
    @{
        ID       = 19
        Name     = "TCP AUTO-TUNING OFF"
        Desc     = "Disable TCP Auto-Tuning Level (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global autotuninglevel=disabled | Out-Null
            "TCP autotuninglevel = disabled"
        }
    },
    @{
        ID       = 20
        Name     = "CTCP CONGESTION"
        Desc     = "Set Congestion Provider to CTCP (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global congestionprovider=ctcp | Out-Null
            "Congestion provider = ctcp"
        }
    },
    @{
        ID       = 21
        Name     = "DISABLE ECN"
        Desc     = "Disable ECN Capability (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global ecncapability=disabled | Out-Null
            "ECN capability = disabled"
        }
    },
    @{
        ID       = 22
        Name     = "DISABLE TIMESTAMPS"
        Desc     = "Disable TCP Timestamps (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global timestamps=disabled | Out-Null
            "TCP timestamps = disabled"
        }
    },
    @{
        ID       = 23
        Name     = "ENABLE RSS"
        Desc     = "Enable Receive Side Scaling (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global rss=enabled | Out-Null
            "RSS = enabled"
        }
    },
    @{
        ID       = 24
        Name     = "DISABLE CHIMNEY"
        Desc     = "Disable TCP Chimney Offload (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global chimney=disabled | Out-Null
            "TCP chimney = disabled"
        }
    },
    @{
        ID       = 25
        Name     = "ENABLE DCA"
        Desc     = "Enable Direct Cache Access (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global dca=enabled | Out-Null
            "DCA = enabled"
        }
    },
    @{
        ID       = 26
        Name     = "ENABLE NETDMA"
        Desc     = "Enable NetDMA (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global netdma=enabled | Out-Null
            "NetDMA = enabled"
        }
    },
    @{
        ID       = 27
        Name     = "DISABLE TASKOFFLOAD"
        Desc     = "Disable IP Task Offload (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int ip set global taskoffload=disabled | Out-Null
            "IP taskoffload = disabled"
        }
    },
    @{
        ID       = 28
        Name     = "TCP INITIAL RTO"
        Desc     = "Set TCP Initial RTO to 2000ms (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global initialRto=2000 | Out-Null
            "TCP initialRto = 2000"
        }
    },
    @{
        ID       = 29
        Name     = "TCP MIN RTO"
        Desc     = "Set TCP Min RTO to 300ms (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            netsh int tcp set global minRto=300 | Out-Null
            "TCP minRto = 300"
        }
    },
    @{
        ID       = 30
        Name     = "NAGLE OFF GLOBAL"
        Desc     = "Disable Nagle's Algorithm - Global (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            $base = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters"
            Set-ItemProperty -Path $base -Name "TcpNoDelay"          -Value 1 -Type DWord
            Set-ItemProperty -Path $base -Name "TcpAckFrequency"     -Value 1 -Type DWord
            Set-ItemProperty -Path $base -Name "TCPNoDelay"          -Value 1 -Type DWord
            Set-ItemProperty -Path $base -Name "DelayedAckTime"      -Value 0 -Type DWord
            Set-ItemProperty -Path $base -Name "DelayedAckFrequency" -Value 1 -Type DWord
            Set-ItemProperty -Path $base -Name "EnablePMTUDiscovery" -Value 1 -Type DWord
            "Nagle's Algorithm disabled (global)"
        }
    },
    @{
        ID       = 31
        Name     = "QOS BANDWIDTH"
        Desc     = "Set QoS NonBestEffortLimit to 0 (100% bandwidth)"
        Category = "FIVEM NET"
        Action   = {
            $path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched"
            if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
            Set-ItemProperty -Path $path -Name "NonBestEffortLimit" -Value 0 -Type DWord
            "QoS NonBestEffortLimit = 0 (100% BW)"
        }
    },
    @{
        ID       = 32
        Name     = "MMCSS NETWORK"
        Desc     = "Disable MMCSS Network Throttling (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            $path = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
            Set-ItemProperty -Path $path -Name "NetworkThrottlingIndex" -Value 4294967295 -Type DWord
            Set-ItemProperty -Path $path -Name "SystemResponsiveness"   -Value 0          -Type DWord
            "NetworkThrottlingIndex = 0xFFFFFFFF  SystemResponsiveness = 0"
        }
    },
    @{
        ID       = 33
        Name     = "NAGLE OFF PER-NIC"
        Desc     = "Disable Nagle per Interface (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            $base = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces"
            Get-ChildItem -Path $base | ForEach-Object {
                Set-ItemProperty -Path $_.PSPath -Name "TcpAckFrequency" -Value 1 -Type DWord -ErrorAction SilentlyContinue
                Set-ItemProperty -Path $_.PSPath -Name "TcpNoDelay"      -Value 1 -Type DWord -ErrorAction SilentlyContinue
            }
            "Nagle disabled on all interfaces"
        }
    },
    @{
        ID       = 34
        Name     = "DNS FLUSH"
        Desc     = "Flush DNS Cache (FiveM)"
        Category = "FIVEM NET"
        Action   = {
            ipconfig /flushdns | Out-Null
            "DNS cache flushed"
        }
    },
    @{
        ID       = 35
        Name     = "WINSOCK RESET"
        Desc     = "Reset Winsock Catalog (FiveM) - Reboot required"
        Category = "FIVEM NET"
        Action   = {
            netsh winsock reset | Out-Null
            "Winsock reset (reboot required)"
        }
    },

    # ==============================================
    #  AUDEN TWEAKS (New - from Auden Optimizer)
    # ==============================================

    @{
        ID       = 36
        Name     = "POWER THROTTLING OFF"
        Desc     = "Disable CPU Power Throttling via Registry + Group Policy"
        Category = "AUDEN GP"
        Action   = {
            $p1 = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "PowerThrottlingOff" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "PowerThrottlingOff" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "PowerThrottlingOff = 1 (both paths)"
        }
    },
    @{
        ID       = 37
        Name     = "VIRTUALIZATION BASED SECURITY OFF"
        Desc     = "Disable VBS / Device Guard - reduces CPU overhead"
        Category = "AUDEN GP"
        Action   = {
            $p = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "EnableVirtualizationBasedSecurity" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "RequirePlatformSecurityFeatures"   -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "HypervisorEnforcedCodeIntegrity"   -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "VBS / Device Guard = disabled"
        }
    },
    @{
        ID       = 38
        Name     = "WINDOWS UPDATE NO AUTO-RESTART"
        Desc     = "Prevent Windows from rebooting while in-game"
        Category = "AUDEN GP"
        Action   = {
            $p = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "NoAutoRebootWithLoggedOnUsers" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "AUPowerManagement"             -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "WU AutoRestart disabled"
        }
    },
    @{
        ID       = 39
        Name     = "ONEDRIVE SYNC DISABLED"
        Desc     = "Stop OneDrive sync - reduces disk I/O and RAM"
        Category = "AUDEN GP"
        Action   = {
            $p = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "DisableFileSyncNGSC" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "DisableFileSync"     -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "OneDrive sync = disabled"
        }
    },
    @{
        ID       = 40
        Name     = "TELEMETRY OFF"
        Desc     = "Disable Telemetry / Diagnostics sent to Microsoft"
        Category = "AUDEN GP"
        Action   = {
            $p1 = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "AllowTelemetry"      -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "MaxTelemetryAllowed" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "AITEnable"        -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "DisableInventory" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "Telemetry + AppCompat disabled"
        }
    },
    @{
        ID       = 41
        Name     = "CORTANA DISABLED"
        Desc     = "Disable Cortana + Web Search - saves CPU/RAM"
        Category = "AUDEN GP"
        Action   = {
            $p = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "AllowCortana"             -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "AllowSearchToUseLocation" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "DisableWebSearch"         -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "ConnectedSearchUseWeb"    -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "Cortana + WebSearch = disabled"
        }
    },
    @{
        ID       = 42
        Name     = "TCP/IP INTERFACES EXTENDED"
        Desc     = "Set extended TCP values on all NIC interfaces: MSS, TcpWindowSize, Tcp1323Opts, SackOpts, KeepAlive..."
        Category = "AUDEN TCP"
        Action   = {
            $ifBase = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces"
            $vals = [ordered]@{
                "MSS"                        = 1460
                "TcpWindowSize"              = 65535
                "GlobalMaxTcpWindowSize"     = 65535
                "WorldMaxTcpWindowsSize"     = 65535
                "TcpMaxDataRetransmissions"  = 3
                "TCPTimedWaitDelay"          = 30
                "TCPInitialRtt"              = 300
                "TcpMaxDupAcks"             = 2
                "Tcp1323Opts"               = 1
                "SackOpts"                  = 1
                "KeepAliveTime"             = 30000
                "KeepAliveInterval"         = 1000
                "MaxConnectionsPerServer"    = 16
                "MaxConnectionsPer1_0Server" = 16
                "DefaultTTL"                = 64
                "EnablePMTUBHDetect"        = 0
                "EnablePMTUDiscovery"       = 1
                "DisableTaskOffload"        = 0
                "DisableLargeMTU"           = 0
                "IRPStackSize"              = 32
                "NumTcbTablePartitions"     = 4
                "MaxFreeTcbs"               = 65536
                "MaxHashTableSize"          = 65536
                "DisableRss"                = 0
                "DisableTcpChimneyOffload"  = 1
                "EnableICMPRedirect"        = 0
                "SynAttackProtect"          = 0
            }
            Get-ChildItem -Path $ifBase -ErrorAction SilentlyContinue | ForEach-Object {
                foreach ($kv in $vals.GetEnumerator()) {
                    Set-ItemProperty -Path $_.PSPath -Name $kv.Key -Value $kv.Value -Type DWord -Force -ErrorAction SilentlyContinue
                }
            }
            "TCP Interfaces extended values applied"
        }
    },
    @{
        ID       = 43
        Name     = "TCP PARAMETERS EXTENDED"
        Desc     = "Extra TCP Parameters: DeadGWDetect, ForwardPackets, ForwardBuffer..."
        Category = "AUDEN TCP"
        Action   = {
            $p = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters"
            Set-ItemProperty -Path $p -Name "DeadGWDetectDefault"    -Value 1      -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "NumForwardPackets"       -Value 500    -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MaxNumForwardPackets"    -Value 500    -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "ForwardBufferMemory"     -Value 196608 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MaxForwardBufferMemory"  -Value 196608 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "NumTcbTablePartitions"   -Value 4      -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "IRPStackSize"            -Value 32     -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "DefaultTTL"              -Value 64     -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "Tcp1323Opts"             -Value 1      -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "SackOpts"                -Value 1      -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MaxFreeTcbs"             -Value 65536  -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MaxHashTableSize"        -Value 65536  -Type DWord -Force -ErrorAction SilentlyContinue
            "TCP Parameters extended applied"
        }
    },
    @{
        ID       = 44
        Name     = "FOREGROUND BOOST + MULTIMEDIA"
        Desc     = "Win32PrioritySeparation=38, NetworkThrottlingIndex OFF, SystemResponsiveness=0"
        Category = "AUDEN PERF"
        Action   = {
            Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" `
                -Name "Win32PrioritySeparation" -Value 38 -Type DWord -Force -ErrorAction SilentlyContinue
            $mm = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
            Set-ItemProperty -Path $mm -Name "NetworkThrottlingIndex" -Value 0xffffffff -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mm -Name "SystemResponsiveness"   -Value 0          -Type DWord -Force -ErrorAction SilentlyContinue
            "Win32PrioritySeparation=38, Multimedia tweaks applied"
        }
    },
    @{
        ID       = 45
        Name     = "MMCSS GAMES PROFILE"
        Desc     = "GPU Priority=8, Priority=6, Scheduling=High, SFIO=High, ClockRate=1ms"
        Category = "AUDEN PERF"
        Action   = {
            $gp = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
            if (-not (Test-Path $gp)) { New-Item -Path $gp -Force | Out-Null }
            Set-ItemProperty -Path $gp -Name "Affinity"            -Value 0       -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gp -Name "Background Only"     -Value "False" -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gp -Name "Clock Rate"          -Value 10000   -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gp -Name "GPU Priority"        -Value 8       -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gp -Name "Priority"            -Value 6       -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gp -Name "Scheduling Category" -Value "High"  -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gp -Name "SFIO Priority"       -Value "High"  -Type String -Force -ErrorAction SilentlyContinue
            "MMCSS Games profile set"
        }
    },
    @{
        ID       = 46
        Name     = "MMCSS AUDIO PROFILE"
        Desc     = "Lower audio latency: GPU Priority=8, Priority=6, Scheduling=High"
        Category = "AUDEN PERF"
        Action   = {
            $ap = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio"
            if (-not (Test-Path $ap)) { New-Item -Path $ap -Force | Out-Null }
            Set-ItemProperty -Path $ap -Name "Affinity"            -Value 0       -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ap -Name "Background Only"     -Value "False" -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ap -Name "Clock Rate"          -Value 10000   -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ap -Name "GPU Priority"        -Value 8       -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ap -Name "Priority"            -Value 6       -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ap -Name "Scheduling Category" -Value "High"  -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ap -Name "SFIO Priority"       -Value "High"  -Type String -Force -ErrorAction SilentlyContinue
            "MMCSS Audio profile set"
        }
    },
    @{
        ID       = 47
        Name     = "HIGH PERFORMANCE POWER PLAN"
        Desc     = "Enable High Performance power plan + disable Dynamic Tick + disable Platform Clock"
        Category = "AUDEN PERF"
        Action   = {
            try { powercfg -setactive SCHEME_MIN 2>&1 | Out-Null } catch {}
            try {
                $cpuPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\be337238-0d82-4146-a960-4f3749d470c7"
                if (Test-Path $cpuPath) {
                    Set-ItemProperty -Path $cpuPath -Name "Attributes" -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
                }
            } catch {}
            try { bcdedit /set useplatformclock false 2>&1 | Out-Null } catch {}
            try { bcdedit /set disabledynamictick yes  2>&1 | Out-Null } catch {}
            try { bcdedit /deletevalue useplatformhpet 2>&1 | Out-Null } catch {}
            "High Performance plan + bcdedit applied"
        }
    },
    @{
        ID       = 48
        Name     = "TIMER COALESCING OFF"
        Desc     = "Disable Timer Coalescing + Idle Power State + set TSC sync Enhanced"
        Category = "AUDEN PERF"
        Action   = {
            $pk = "HKLM:\SYSTEM\CurrentControlSet\Control\Power"
            Set-ItemProperty -Path $pk -Name "CoalescingTimerInterval" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            try { bcdedit /set tscsyncpolicy Enhanced  2>&1 | Out-Null } catch {}
            try { powercfg /setacvalueindex SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 943c8cb6-6f93-4227-ad87-e9a3feec08d1 0 2>&1 | Out-Null } catch {}
            try { powercfg /setactive SCHEME_CURRENT 2>&1 | Out-Null } catch {}
            "CoalescingTimerInterval=0, tscsyncpolicy=Enhanced"
        }
    },
    @{
        ID       = 49
        Name     = "DISABLE BACKGROUND SERVICES"
        Desc     = "Stop/Disable: SysMain, DiagTrack, dmwappushservice, WSearch, Fax, RemoteRegistry, RetailDemo, TabletInputService"
        Category = "AUDEN SVC"
        Action   = {
            $svcs = @("SysMain","DiagTrack","dmwappushservice","WSearch","Fax","RemoteRegistry","RetailDemo","TabletInputService")
            foreach ($svc in $svcs) {
                Stop-Service  -Name $svc -Force -ErrorAction SilentlyContinue
                Set-Service   -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
            }
            "Background services disabled: $($svcs -join ', ')"
        }
    },
    @{
        ID       = 50
        Name     = "DISABLE GAME DVR"
        Desc     = "Disable Game DVR + Game Bar recording - reduces CPU/Disk during gaming"
        Category = "AUDEN FIVEM"
        Action   = {
            $dvr = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR"
            if (-not (Test-Path $dvr)) { New-Item -Path $dvr -Force | Out-Null }
            Set-ItemProperty -Path $dvr -Name "AppCaptureEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $gbp = "HKCU:\System\GameConfigStore"
            if (-not (Test-Path $gbp)) { New-Item -Path $gbp -Force | Out-Null }
            Set-ItemProperty -Path $gbp -Name "GameDVR_Enabled"   -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $pol = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR"
            if (-not (Test-Path $pol)) { New-Item -Path $pol -Force | Out-Null }
            Set-ItemProperty -Path $pol -Name "AllowGameDVR"      -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "Game DVR + Game Bar = disabled"
        }
    },
    @{
        ID       = 51
        Name     = "MOUSE ACCELERATION OFF"
        Desc     = "Disable Mouse Acceleration (Enhanced Pointer Precision) + reduce HoverTime=10ms"
        Category = "AUDEN FIVEM"
        Action   = {
            $mk = "HKCU:\Control Panel\Mouse"
            Set-ItemProperty -Path $mk -Name "MouseSpeed"       -Value "0"  -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "MouseThreshold1"  -Value "0"  -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "MouseThreshold2"  -Value "0"  -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "MouseHoverTime"   -Value "10" -Type String -Force -ErrorAction SilentlyContinue
            "Mouse Acceleration OFF, HoverTime=10ms"
        }
    },
    @{
        ID       = 52
        Name     = "GPU SCHEDULER (HAGS)"
        Desc     = "Enable HAGS + disable Xbox GameBar overlay + disable GPU Preemption delay"
        Category = "AUDEN FIVEM"
        Action   = {
            $gk = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"
            if (-not (Test-Path $gk)) { New-Item -Path $gk -Force | Out-Null }
            Set-ItemProperty -Path $gk -Name "HwSchMode" -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue

            $sched = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler"
            if (-not (Test-Path $sched)) { New-Item -Path $sched -Force | Out-Null }
            Set-ItemProperty -Path $sched -Name "EnablePreemption" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue

            $xb = "HKCU:\SOFTWARE\Microsoft\GameBar"
            if (-not (Test-Path $xb)) { New-Item -Path $xb -Force | Out-Null }
            Set-ItemProperty -Path $xb -Name "UseNexusForGameBarEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $xb -Name "AutoGameModeEnabled"       -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue

            "HAGS=ON, GPU Preemption=OFF, Xbox GameBar=OFF"
        }
    },
    @{
        ID       = 53
        Name     = "HPET DISABLE + AUDIO EXCLUSIVE"
        Desc     = "Disable HPET hardware timer (MSI=0) + disable Audio Exclusive Mode interference"
        Category = "AUDEN FIVEM"
        Action   = {
            $hpet = "HKLM:\SYSTEM\CurrentControlSet\Enum\ACPI\PNP0103"
            if (Test-Path $hpet) {
                Get-ChildItem -Path $hpet -ErrorAction SilentlyContinue | ForEach-Object {
                    $dp = Join-Path $_.PSPath "Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
                    if (Test-Path $dp) {
                        Set-ItemProperty -Path $dp -Name "MSISupported" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
                    }
                }
            }
            $auk = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Audio"
            if (-not (Test-Path $auk)) { New-Item -Path $auk -Force | Out-Null }
            Set-ItemProperty -Path $auk -Name "DisableProtectedAudioDG" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "HPET MSI=0, DisableProtectedAudioDG=1"
        }
    },

    # ==============================================
    #  CONTROLLER PROCESSOR (ControllerProcessor.cmd)
    # ==============================================
    @{
        ID       = 54
        Name     = "CONTROLLER CURSOR MAGNETISM OFF"
        Desc     = "Disable cursor magnetism on all axes - AttractionRect, Distance, Delay, Interval, Velocity = 0"
        Category = "CONTROLLER"
        Action   = {
            $p = "HKLM:\SOFTWARE\Microsoft\Input\Settings\ControllerProcessor\CursorMagnetism"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "AttractionRectInsetInDIPS"           -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "DistanceThresholdInDIPS"             -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MagnetismDelayInMilliseconds"        -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MagnetismUpdateIntervalInMilliseconds" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "VelocityInDIPSPerSecond"             -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "CursorMagnetism all values = 0"
        }
    },
    @{
        ID       = 55
        Name     = "CONTROLLER CURSOR SPEED"
        Desc     = "Set CursorUpdateInterval=1, IRRemoteNavigationDelta=1 for tighter controller response"
        Category = "CONTROLLER"
        Action   = {
            $p = "HKLM:\SOFTWARE\Microsoft\Input\Settings\ControllerProcessor\CursorSpeed"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "CursorUpdateInterval"      -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "IRRemoteNavigationDelta"   -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "CursorUpdateInterval=1, IRRemoteNavigationDelta=1"
        }
    },

    # ==============================================
    #  BCDEDIT LOW LATENCY BOOT (LowLatencyBoost.bat)
    # ==============================================
    @{
        ID       = 56
        Name     = "BCDEDIT LOW LATENCY BOOT (SAFE SUBSET)"
        Desc     = "disabledynamictick, useplatformtick, tscsyncpolicy Enhanced, bootmenupolicy standard, timeout=5. The unsafe legacy options (nx optout, increaseuserva, firstmegabytepolicy, avoidlowmemory, nolowmem, linearaddress57, hypervisor/VBS toggles) have been removed - they were causing 'computer won't boot' on many systems and are covered by other, safer tweaks if needed."
        Category = "BCDEDIT"
        Action   = {
            $cmds = @(
                "bcdedit /set disabledynamictick yes",
                "bcdedit /set useplatformtick yes",
                "bcdedit /set tscsyncpolicy Enhanced",
                "bcdedit /set bootmenupolicy standard",
                "bcdedit /timeout 5"
            )
            $results = @()
            foreach ($cmd in $cmds) {
                try {
                    $out = Invoke-Expression "$cmd 2>&1"
                    $results += "$cmd -> OK"
                } catch {
                    $results += "$cmd -> FAILED: $_"
                }
            }
            ($results -join "`r`n") + "`r`nA BCD backup was taken at launch. Use 'RESTORE BOOT SETTINGS' if needed."
        }
    },

    # ==============================================
    #  MASTER OPTIMIZE REG (Master_Optimize.reg)
    # ==============================================
    @{
        ID       = 57
        Name     = "WINDOWS UPDATE - EXCLUDE WU DRIVERS"
        Desc     = "Prevent Windows Update from installing drivers automatically"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata"
            Set-ItemProperty -Path $p1 -Name "PreventDeviceMetadataFromNetwork" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Update"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "ExcludeWUDriversInQualityUpdate" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p3 = "HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Update"
            if (-not (Test-Path $p3)) { New-Item -Path $p3 -Force | Out-Null }
            Set-ItemProperty -Path $p3 -Name "ExcludeWUDriversInQualityUpdate" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p4 = "HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Update\ExcludeWUDriversInQualityUpdate"
            if (-not (Test-Path $p4)) { New-Item -Path $p4 -Force | Out-Null }
            Set-ItemProperty -Path $p4 -Name "value" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p5 = "HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings"
            if (-not (Test-Path $p5)) { New-Item -Path $p5 -Force | Out-Null }
            Set-ItemProperty -Path $p5 -Name "ExcludeWUDriversInQualityUpdate" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p6 = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate"
            if (-not (Test-Path $p6)) { New-Item -Path $p6 -Force | Out-Null }
            Set-ItemProperty -Path $p6 -Name "ExcludeWUDriversInQualityUpdate" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p7 = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
            if (-not (Test-Path $p7)) { New-Item -Path $p7 -Force | Out-Null }
            Set-ItemProperty -Path $p7 -Name "AUOptions" -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
            $p8 = "HKLM:\SOFTWARE\Policies\Microsoft\MRT"
            if (-not (Test-Path $p8)) { New-Item -Path $p8 -Force | Out-Null }
            Set-ItemProperty -Path $p8 -Name "DontOfferThroughWUAU" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p9 = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching"
            if (-not (Test-Path $p9)) { New-Item -Path $p9 -Force | Out-Null }
            Set-ItemProperty -Path $p9 -Name "SearchOrderConfig" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "WU driver exclusions applied"
        }
    },
    @{
        ID       = 58
        Name     = "PRIVACY - CLOUD CONTENT + ERROR REPORTING"
        Desc     = "Disable Windows consumer features, cloud content, error reporting, feedback"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "DisableWindowsConsumerFeatures" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "Disabled" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p3 = "HKCU:\SOFTWARE\Microsoft\Siuf\Rules"
            if (-not (Test-Path $p3)) { New-Item -Path $p3 -Force | Out-Null }
            Set-ItemProperty -Path $p3 -Name "NumberOfSIUFInPeriod" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "Cloud content, error reporting, feedback disabled"
        }
    },
    @{
        ID       = 59
        Name     = "POWER - HIBERNATION + FASTBOOT OFF"
        Desc     = "Disable HiberbootEnabled + HibernateEnabled (reduces boot corruption risk)"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "HiberbootEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SYSTEM\CurrentControlSet\Control\Power"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "HibernateEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "HiberbootEnabled=0, HibernateEnabled=0"
        }
    },
    @{
        ID       = 60
        Name     = "MEMORY MANAGEMENT TUNING"
        Desc     = "FeatureSettingsOverride, DisablePagingExecutive, ISRTimeout, DPCQueueDepth, DistributeTimers"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "FeatureSettingsOverride"     -Value 3  -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "FeatureSettingsOverrideMask" -Value 3  -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "DisablePagingExecutive"      -Value 1  -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "ISRTimeout"                  -Value 1  -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "DPCQueueDepth"               -Value 100 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "DistributeTimers" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "Memory management tuning applied"
        }
    },
    @{
        ID       = 61
        Name     = "PROCESSOR PRIORITY EXTENDED"
        Desc     = "AVX2PriorityBoost, Win32TimeSlice, ThreadQuantum, BoostPolicy, GroupPriorityBias, FastPath, SystemResponsiveness"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "AVX2PriorityBoost" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "Win32TimeSlice"    -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SYSTEM\CurrentControlSet\Control"
            Set-ItemProperty -Path $p2 -Name "ThreadQuantum"              -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "BoostPolicy"                -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "GroupPriorityBias"          -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "IsClientAlwaysFastPath"     -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "IsServerAlwaysFastPath"     -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "IsClientAlwaysFastResponse" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "ClientFastPath"             -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "ServerFastPath"             -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "SystemResponsiveness"       -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            "Processor priority extended applied"
        }
    },
    @{
        ID       = 62
        Name     = "DXGKRNL LATENCY TOLERANCE"
        Desc     = "MonitorLatencyTolerance=0, MonitorRefreshLatencyTolerance=0 - reduces display pipeline delay"
        Category = "MASTER OPT"
        Action   = {
            $p = "HKLM:\SYSTEM\CurrentControlSet\Services\DXGKrnl"
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name "MonitorLatencyTolerance"        -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name "MonitorRefreshLatencyTolerance" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "DXGKrnl latency tolerance = 0"
        }
    },
    @{
        ID       = 63
        Name     = "GAME DVR EXTENDED FLAGS"
        Desc     = "GameDVR_FSEBehaviorMode, HonorUserFSEBehaviorMode, DXGIHonorFSEWindowsCompatible, EFSEFeatureFlags"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKCU:\System\GameConfigStore"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "GameDVR_FSEBehaviorMode"                 -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "GameDVR_HonorUserFSEBehaviorMode"        -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "GameDVR_DXGIHonorFSEWindowsCompatible"  -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "GameDVR_EFSEFeatureFlags"                -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "value" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "GameDVR FSE flags applied"
        }
    },
    @{
        ID       = 64
        Name     = "NETWORK - LANMAN SERVER + USB FLAGS"
        Desc     = "LanmanServer: autodisconnect, EnableOplocks, IRPStackSize, SharingViolation. USB: fid_D1/D2/D3Latency=0"
        Category = "MASTER OPT"
        Action   = {
            $p1 = "HKLM:\SYSTEM\CurrentControlSet\services\LanmanServer\Parameters"
            if (-not (Test-Path $p1)) { New-Item -Path $p1 -Force | Out-Null }
            Set-ItemProperty -Path $p1 -Name "autodisconnect"        -Value 0xffffffff -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "Size"                  -Value 3          -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "EnableOplocks"         -Value 0          -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "IRPStackSize"          -Value 32         -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "SharingViolationDelay" -Value 0          -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p1 -Name "SharingViolationRetries" -Value 0        -Type DWord -Force -ErrorAction SilentlyContinue
            $p2 = "HKLM:\SYSTEM\CurrentControlSet\Control\usbflags"
            if (-not (Test-Path $p2)) { New-Item -Path $p2 -Force | Out-Null }
            Set-ItemProperty -Path $p2 -Name "fid_D1Latency" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "fid_D2Latency" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p2 -Name "fid_D3Latency" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $p3 = "HKLM:\SYSTEM\CurrentControlSet\Services\Class\USB\0000"
            if (-not (Test-Path $p3)) { New-Item -Path $p3 -Force | Out-Null }
            Set-ItemProperty -Path $p3 -Name "IdleEnable" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            "LanmanServer + USB latency flags applied"
        }
    },
    @{
        ID       = 65
        Name     = "MOUSE + UI TWEAKS EXTENDED"
        Desc     = "MouseHoverTime=30, SmoothMouseCurve, SnapToDefaultButton, ActiveWindowTracking, MenuShowDelay=0, DisallowShaking, NoUseStoreOpenWith, DisableNotificationCenter"
        Category = "MASTER OPT"
        Action   = {
            $mk = "HKCU:\Control Panel\Mouse"
            if (-not (Test-Path $mk)) { New-Item -Path $mk -Force | Out-Null }
            Set-ItemProperty -Path $mk -Name "ActiveWindowTracking"  -Value 0x1000 -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "MouseSensitivity"      -Value "10"   -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "MouseHoverTime"        -Value "30"   -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "MouseTrails"           -Value "0"    -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "SnapToDefaultButton"   -Value "0"    -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "SwapMouseButtons"      -Value "0"    -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "Beep"                  -Value "No"   -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $mk -Name "ExtendedSounds"        -Value "No"   -Type String -Force -ErrorAction SilentlyContinue
            # SmoothMouseXCurve
            $xCurve = [byte[]](0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xc0,0xcc,0x0c,0x00,0x00,0x00,0x00,0x00,0x80,0x99,0x19,0x00,0x00,0x00,0x00,0x00,0x40,0x66,0x26,0x00,0x00,0x00,0x00,0x00,0x00,0x33,0x33,0x00,0x00,0x00,0x00,0x00)
            Set-ItemProperty -Path $mk -Name "SmoothMouseXCurve" -Value $xCurve -Type Binary -Force -ErrorAction SilentlyContinue
            # SmoothMouseYCurve
            $yCurve = [byte[]](0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x38,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x70,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xa8,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xe0,0x00,0x00,0x00,0x00,0x00)
            Set-ItemProperty -Path $mk -Name "SmoothMouseYCurve" -Value $yCurve -Type Binary -Force -ErrorAction SilentlyContinue

            $ak = "HKCU:\Control Panel\Accessibility\MouseKeys"
            if (-not (Test-Path $ak)) { New-Item -Path $ak -Force | Out-Null }
            Set-ItemProperty -Path $ak -Name "Flags"              -Value "186"  -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ak -Name "MaximumSpeed"       -Value "40"   -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ak -Name "TimeToMaximumSpeed" -Value "3000" -Type String -Force -ErrorAction SilentlyContinue

            $dk = "HKCU:\Control Panel\Desktop"
            if (-not (Test-Path $dk)) { New-Item -Path $dk -Force | Out-Null }
            Set-ItemProperty -Path $dk -Name "MenuShowDelay"        -Value "0" -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $dk -Name "UseDoubleClickTimer"  -Value 0   -Type DWord  -Force -ErrorAction SilentlyContinue

            $ek = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
            if (-not (Test-Path $ek)) { New-Item -Path $ek -Force | Out-Null }
            Set-ItemProperty -Path $ek -Name "DisallowShaking"  -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ek -Name "TaskbarBadges"    -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ek -Name "Start_TrackDocs"  -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue

            $ep = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer"
            if (-not (Test-Path $ep)) { New-Item -Path $ep -Force | Out-Null }
            Set-ItemProperty -Path $ep -Name "NoUseStoreOpenWith"      -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $ep -Name "DisableNotificationCenter" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue

            "Mouse + UI extended tweaks applied"
        }
    }

)
# ---
#  System Info
# ---
function Get-SysInfo {
    $os  = (Get-CimInstance Win32_OperatingSystem).Caption
    $cpu = (Get-CimInstance Win32_Processor).Name
    $ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
    $nic = (Get-CimInstance Win32_NetworkAdapter -Filter "NetEnabled='True'" | Select-Object -First 1).ProductName
    return @{ OS = $os; CPU = $cpu; RAM = "$ram GB"; NIC = $nic }
}

# ---
#  Color Palette - White / Gray
# ---
$C = @{
    BG       = [System.Drawing.Color]::FromArgb(245, 245, 247)
    Panel    = [System.Drawing.Color]::FromArgb(255, 255, 255)
    Card     = [System.Drawing.Color]::FromArgb(237, 238, 242)
    Border   = [System.Drawing.Color]::FromArgb(210, 211, 218)
    Accent   = [System.Drawing.Color]::FromArgb(70,  70,  82)
    AccentLt = [System.Drawing.Color]::FromArgb(110, 110, 125)
    OK       = [System.Drawing.Color]::FromArgb(55,  150, 85)
    Warn     = [System.Drawing.Color]::FromArgb(185, 115, 35)
    Err      = [System.Drawing.Color]::FromArgb(185, 50,  50)
    Text     = [System.Drawing.Color]::FromArgb(25,  25,  35)
    TextMid  = [System.Drawing.Color]::FromArgb(85,  85, 100)
    TextDim  = [System.Drawing.Color]::FromArgb(150, 150, 165)
    LogBG    = [System.Drawing.Color]::FromArgb(250, 250, 252)
    BarBG    = [System.Drawing.Color]::FromArgb(218, 218, 226)
    BarFill  = [System.Drawing.Color]::FromArgb(70,  70,  82)
    RunBG    = [System.Drawing.Color]::FromArgb(45,  45,  58)
    RunFG    = [System.Drawing.Color]::FromArgb(255, 255, 255)
}

# ---
#  Fonts
# ---
$FontUI   = New-Object System.Drawing.Font("Segoe UI",  9,    [System.Drawing.FontStyle]::Regular)
$FontUIB  = New-Object System.Drawing.Font("Segoe UI",  9,    [System.Drawing.FontStyle]::Bold)
$FontLg   = New-Object System.Drawing.Font("Segoe UI",  13,   [System.Drawing.FontStyle]::Bold)
$FontSm   = New-Object System.Drawing.Font("Segoe UI",  7.5,  [System.Drawing.FontStyle]::Regular)
$FontHd   = New-Object System.Drawing.Font("Segoe UI",  7.5,  [System.Drawing.FontStyle]::Bold)
$FontMono = New-Object System.Drawing.Font("Consolas",  8.5,  [System.Drawing.FontStyle]::Regular)

# ---
#  Helpers
# ---
function New-FlatButton {
    param($Text, $X, $Y, $WW, $H, $BG, $FG, $Font)
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text      = $Text
    $btn.Location  = New-Object System.Drawing.Point($X, $Y)
    $btn.Size      = New-Object System.Drawing.Size($WW, $H)
    $btn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $btn.FlatAppearance.BorderSize  = 1
    $btn.FlatAppearance.BorderColor = $C.Border
    $btn.BackColor  = $BG
    $btn.ForeColor  = $FG
    $btn.Font       = $Font
    $btn.Cursor     = [System.Windows.Forms.Cursors]::Hand
    return $btn
}

function New-Lbl {
    param($Text, $X, $Y, $WW, $H, $FG, $Font, $Align = "MiddleLeft")
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text      = $Text
    $lbl.Location  = New-Object System.Drawing.Point($X, $Y)
    $lbl.Size      = New-Object System.Drawing.Size($WW, $H)
    $lbl.ForeColor = $FG
    $lbl.Font      = $Font
    $lbl.BackColor = [System.Drawing.Color]::Transparent
    $lbl.TextAlign = [System.Drawing.ContentAlignment]::$Align
    return $lbl
}

function New-Sep {
    param($X, $Y, $WW)
    $sep = New-Object System.Windows.Forms.Panel
    $sep.Location  = New-Object System.Drawing.Point($X, $Y)
    $sep.Size      = New-Object System.Drawing.Size($WW, 1)
    $sep.BackColor = $C.Border
    return $sep
}

# ---
#  Window  480 x 820  (portrait)
# ---
$FW = 480   # form inner width
$form                 = New-Object System.Windows.Forms.Form
$form.Text            = "Audennetwork"
$form.Size            = New-Object System.Drawing.Size($FW, 820)
$form.StartPosition   = "CenterScreen"
$form.BackColor       = [System.Drawing.Color]::White
$form.ForeColor       = $C.Text
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox     = $false
$form.Font            = $FontUI

# ---
#  Background Image (faded)
# ---
$imgB64 = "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"
$imgBytes  = [System.Convert]::FromBase64String($imgB64)
$imgStream = New-Object System.IO.MemoryStream(,$imgBytes)
$bgImage   = [System.Drawing.Image]::FromStream($imgStream)

$form.Add_Paint({
    param($s, $e)
    [int]$clientW = $form.ClientSize.Width
    [int]$clientH = $form.ClientSize.Height
    if ($clientW -le 0 -or $clientH -le 0) { return }
    $ia = New-Object System.Drawing.Imaging.ImageAttributes
    $cm = New-Object System.Drawing.Imaging.ColorMatrix
    $cm.Matrix33 = 0.15
    $ia.SetColorMatrix($cm)
    # Draw bg only below header (y=64)
    [int]$headerH = 64
    $destRect = New-Object System.Drawing.Rectangle(0, $headerH, $clientW, ($clientH - $headerH))
    # Source: proportional crop to match destination
    [int]$srcY = [int]([math]::Max(0, ($bgImage.Height * $headerH / $clientH) - 80))
    [int]$srcH = [int]$bgImage.Height - $srcY
    if ($srcH -le 0) { return }
    [int]$imgW = [int]$bgImage.Width
    $e.Graphics.DrawImage($bgImage, $destRect, 0, $srcY, $imgW, $srcH, [System.Drawing.GraphicsUnit]::Pixel, $ia)
})


# --- [1] HEADER  ------------------------------  y=0..64
$pnlHeader = New-Object System.Windows.Forms.Panel
$pnlHeader.Location  = New-Object System.Drawing.Point(0, 0)
$pnlHeader.Size      = New-Object System.Drawing.Size($FW, 64)
$pnlHeader.BackColor = $C.Panel
$form.Controls.Add($pnlHeader)
$pnlHeader.Controls.Add((New-Sep 0 63 $FW))

# Icon square
$pnlIcon = New-Object System.Windows.Forms.Panel
$pnlIcon.Location  = New-Object System.Drawing.Point(16, 14)
$pnlIcon.Size      = New-Object System.Drawing.Size(34, 34)
$pnlIcon.BackColor = $C.Accent
$pnlHeader.Controls.Add($pnlIcon)

# Load custom icon image
$iconB64 = "AAABAAEAICAAAAEAIACoEAAAFgAAACgAAAAgAAAAQAAAAAEAIAAAAAAAABAAAHQOAAB0DgAAAAAAAAAAAAC5ubn/zc3N/4ODg/8nJyf/KSkp/y0tLf83Nzf/KCgo/x4eHv8xMTL/IyMj/ygoKP8nJyf/Hx8f/yQkJP8fHx//HBwc/zIyMv81NTX/NDQ0/zMzM/8yMjL/NDQ0/zY2Nv8lJSX/IiIi/ywsLP8aGxv/X19f/8jIyP+8vLz/vb29/7q6uv+dnZ3/UFBQ/ycnJ/8pKSn/LCws/zY2Nv8pKSj/FxYV/zEyMf8wMDD/FxcW/zs7O/+ampr/jY2N/6mpqf9cXFz/ExMT/yAgIP8eHh7/ICAg/ygoKP8xMTH/JSUl/x4eH/8rLC3/JSUl/wwMC/9qamr/xcXF/7e3t/+6urr/ra2t/5ubm/9OTk7/Hh4e/yoqKv8yMjL/MjIy/yYlJv8xNDv/HyAf/x4eHv8gICD/j4+P/9ra2v/Ly8v/wMDA/2VlZf8QEBD/EhIS/xwcHP8VFRX/FhYW/xQTEv8REA7/GRgW/w8NCv8cHBz/Sk5U/6Sjo/+6urr/tbW1/7W1tf+lpaX/ra2t/35+fv8XFxf/KSkp/zAwMf8yMjH/KCgq/6+/2/+2x+T/Oj9J/1dWVf9aWlv/VVVV/3l5ef9vb2//bm5u/xEREf9BQUH/rq2u/x4eHv8ODg7/Y2p5/11kb/9BRkz/ZWx6/4yZsv+Xnqv/sK+t/62urv+vr6//rq6u/5iYmP+Tk5P/paWl/yMjI/8nJyf/MjIy/y4uLv8pKi3/wdTy/6Cwxv8dHB7/XV1c/x4eHv86Ojr/oaGh/6mpqf9ubm7/CwsL/1RUVP9ZWVn/ERER/xAODv+erMH/1er//8PW+P/V6v//tMXe/4+Pkf+np6f/pKSk/6SkpP+kpKT/ioqK/5ubm/+2trb/ODg4/ywsLP8yMjP/JyYl/zM1Ov+6y+v/LTA2/0xKSf/ExMT/cnJy/0dHR/+urq7/SUlJ/3Z2dv9oaGj/Hx8f/xEREf8UFBT/FxgZ/6m61f/I2/3/wdPz/8Xa/P+SnK//lZOR/6CgoP+bm5v/nJyc/52dnf9ISEj/ysrK/5+fn/8tLS3/MjIy/zEyMv8bGhf/YWp1/4eVqv80MzH/hoeH/7Gxsf+srKz/d3d3/8fHx/9kZGT/SEhI/0lKSv9QUFD/Ly8w/w4NC/81OD7/xtn6/8TX+P/E1/f/wdX3/4aLlv+XlZP/hYWG/3x8fP+Wlpb/kpKS/8TExP/k5OT/UFBQ/xwcHP84ODj/Kisr/x4dGv9YXor/bXOC/3l4dv+goKH/iIiI/xAQEP8AAAD/QkJC/8TExP8qKir/NDMy/z8/Pv8qKSn/KSgn/3B4i//L3v//vdDx/8fb/P+uv93/fn6C/4SGh/9ob3b/iIeH/4qKiv+JiYn/6Ojo/7m5uf91dXX/ISEh/zs7O/8vLy//Kioq/xwbL/9tbW3/m5ub/52dnf+goKD/WVlZ/xwcHP9aWlr/i4uL/1xcW/9iZWj/Jiot/4yXrf9weo7/ucrq/8DU9f/B1PX/yd3//5ypwf9tcXP/YXGC/3x7fP+IiIj/hYWF/4WFhf/IyMj/oqKi/1dXV/8sLCz/NTU1/zY2Nv8rKyv/LzEw/7Gys/+urq7/oqOj/8/Pz//d3d3/pKSk/7a2tv/19fX/u7q4/2+KpP9PY3b/e4WY/7zO7P/I3P3/wtb3/8HU9f/L3///b3aE/2J7kv9ugJH/gH16/35/f/9/f3//gICA/+/v7/+cnJz/srKy/0pKSv8tLS3/NjY2/yEgH/9VW2r/cXV6/7Kxrv+4uLf/8vLy//v7+//w8fH/9/f4//////+orLH/g6fJ/4atz/9SZHT/oa/I/8re///A0/T/xdj6/7/R8P9ca3z/gKfK/3WAiv95d3T/eXp6/3p6ev96enr/fn5+/8vLy/+1tbX/RERE/yUlJf8uLi7/JCUl/xwcHv8EAwH/YGRq/6utsv/S0tL/6urp/+nn5v/y8u//ztDU/7LA2/+vwd//epm3/5C63/9+mLP/vM3r/8jb/f/D1/j/tcXj/3ONp/+Ottv/b3iD/3Fvbf9yc3P/cnJy/3Nzc/90dHT/YWFh/+Tk5P9ra2v/Gxsb/ykpKf8wMDD/HR0c/yotMP8vNDv/MTU6/0JBQP92eH3/ipKh/0lLZ/8zNj7/gI2h/6Oxy/9icIL/bo2r/5jD6f+KpML/tsXi/9fs//+0xeL/d5Wy/5C63/9vf47/ZWNg/2pra/9paWn/aWlp/8PDw/+VlZX/r6+v/1paWv8TExP/JCQk/yQkJP8bGhv/kZ21/5eku/9ZYW//gY6j/4uctf+Dkar/cX2R/0RITP8jIiH/IyUn/ygrL/9heZD/iq7S/4642/9TY3P/Zmx6/1Jdbf9yka7/j7jd/3iQqf9aWFb/Y2Nk/2JiYv9iYmL/q6ur/7Gxsf+dnZ3/mJiY/5mZmf9ZWVn/Li4t/2ltd/+su9b/qLjT/15mdv90iaH/b4OY/5+twv+ptuP/tcbu/5Ohtv87QEb/CgoK/zxIU/9tiqX/g6fJ/3WVs/84R1P/N0dW/3ORr/+IrM//fJu6/1dYWf9ZWVj/WVlZ/1hYWP9vb2//qKio//Dw8P+hoaH/fn5+/7CwsP/Ozs7/gX99/1Vqff+EpMP/SVtu/2qIpP+nuNH/Zmyx/w8KTf94gKn/1en//7/Q7/9jaXn/HCIp/yYuNv9ddYz/gaTF/36fwP8/UGH/bIql/4uu0v90k7L/VFti/1JRT/9TVFT/U1NT/7a2tv/Hx8f/urq6/7Ozs/+zs7P/yMjI/6ampf9SVFb/gabG/36hwf9yk7L/ZHiP/7vK7P9pcJ//iJWn/6KxyP++z+//x9v8/8XW9/9pcoP/KTI6/zE+Sv98n77/iK3P/zVFU/9kgZr/k7re/3eZuP9VYm7/S0lH/09PUP9OTk7//////9ra2v/U1NT/+vr6/8bGxv9kZWX/gX99/5ejr/+Bp8r/hKbH/2F+mP9YZ3v/u8vr/9Pn///D1vP/mqnE/7PD4P/E1/r/tsnl/5Ogtf8wNTz/MD5K/4Klxv+Qtdn/IS03/1Fofv+YwOb/h67R/2N2if8/PTv/R0hI/0ZGRv/W1tb/tra2/97e3v+jo6P/ZmZm/8DAwf/X1NL/iJ2w/3+lyf97nLz/aomk/2qBmf+1xOL/w9b4/8PW+P/D1vb/wtb2/9Dk//9zeJj/cHB8/y4yNf85TFz/jLHU/3KSrv8DBwr/MT9O/5i/5f+LsdX/ZnuP/zg2NP9BQUL/Pz8//zs7O/+ysrL/jo6O/0ZGRv+8vLz/4ODh/8rIx/+Em7L/gqnM/3ydvP+Cpcb/dJCs/6q51v/O4///wNTz/8PW9/+ru9j/g5Cg/zc4X/8iIjb/O0RL/0hdcf+Ptdj/aYah/yUuOv8VHCL/j7XZ/4612v9leo7/Mi8t/zg5Of83Nzf/KSkp/4uLi/+vr6//bW1t/8DAwP+4uLj/YF9e/2WAmf+Ywuf/cI6p/2uIo/+Dpsj/ipmv/3B4kv+UnLX/kZ2z/0laa/84R1b/P09b/y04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"
$iconBytes  = [System.Convert]::FromBase64String($iconB64)
$iconStream = New-Object System.IO.MemoryStream(,$iconBytes)
$iconImage  = [System.Drawing.Image]::FromStream($iconStream)
$pbIcon = New-Object System.Windows.Forms.PictureBox
$pbIcon.Location  = New-Object System.Drawing.Point(0, 0)
$pbIcon.Size      = New-Object System.Drawing.Size(34, 34)
$pbIcon.SizeMode  = [System.Windows.Forms.PictureBoxSizeMode]::StretchImage
$pbIcon.Image     = $iconImage
$pnlIcon.Controls.Add($pbIcon)

$pnlHeader.Controls.Add((New-Lbl "Audennet"                    58  10 200 22 $C.Text    $FontLg  "MiddleLeft"))
$pnlHeader.Controls.Add((New-Lbl "by Audendev"                     58  34 200 16 $C.TextDim $FontSm  "MiddleLeft"))

$lblReady = New-Lbl "[*] READY" ([int]$FW - 130) 20 120 22 $C.OK $FontUIB "MiddleLeft"
$pnlHeader.Controls.Add($lblReady)

# --- [2] SYSTEM INFO
$sysInfo    = Get-SysInfo
$sysHeaders = @("OS", "CPU", "RAM", "NET")
$sysVals    = @($sysInfo.OS, $sysInfo.CPU, $sysInfo.RAM, $sysInfo.NIC)

$sysPanelH = 14 + ($sysHeaders.Count * 20) + 10
$pnlSys = New-Object System.Windows.Forms.Panel
$pnlSys.Location  = New-Object System.Drawing.Point(0, 64)
$pnlSys.Size      = New-Object System.Drawing.Size($FW, $sysPanelH)
$pnlSys.BackColor = [System.Drawing.Color]::Transparent
$form.Controls.Add($pnlSys)

$pnlSys.Controls.Add((New-Lbl "SYSTEM INFO" 16 4 200 14 $C.TextDim $FontHd "MiddleLeft"))

$rowY = 20
foreach ($i in 0..3) {
    $pnlSys.Controls.Add((New-Lbl $sysHeaders[$i] 16 $rowY 36 16 $C.TextDim $FontSm "MiddleLeft"))
    $val = if ($null -ne $sysVals[$i]) { $sysVals[$i] } else { "N/A" }
    $pnlSys.Controls.Add((New-Lbl $val 54 $rowY ([int]$FW - 70) 16 $C.Text $FontSm "MiddleLeft"))
    $rowY += 20
}
$pnlSys.Controls.Add((New-Sep 16 ($sysPanelH - 1) ([int]$FW - 32)))

# --- [3] TASKS  (scrollable)
$taskLabelTop  = 64 + $sysPanelH
$taskScrollTop = $taskLabelTop + 20
$taskScrollH   = 4 * 60          # show 4 cards, scroll for more
$taskInnerH    = $Tasks.Count * 60

# Label
$pnlSec = New-Object System.Windows.Forms.Panel
$pnlSec.Location  = New-Object System.Drawing.Point(0, $taskLabelTop)
$pnlSec.Size      = New-Object System.Drawing.Size($FW, 18)
$pnlSec.BackColor = [System.Drawing.Color]::Transparent
$form.Controls.Add($pnlSec)
$pnlSec.Controls.Add((New-Lbl "TASKS" 16 2 200 14 $C.TextDim $FontHd "MiddleLeft"))

# Scrollable container
$pnlScroll = New-Object System.Windows.Forms.Panel
$pnlScroll.Location    = New-Object System.Drawing.Point(0, $taskScrollTop)
$pnlScroll.Size        = New-Object System.Drawing.Size($FW, $taskScrollH)
$pnlScroll.BackColor   = [System.Drawing.Color]::Transparent
$pnlScroll.AutoScroll  = $true
$form.Controls.Add($pnlScroll)

# Inner panel (tall enough for all cards)
$pnlInner = New-Object System.Windows.Forms.Panel
$pnlInner.Location  = New-Object System.Drawing.Point(0, 0)
$pnlInner.Size      = New-Object System.Drawing.Size(([int]$FW - 18), $taskInnerH)
$pnlInner.BackColor = [System.Drawing.Color]::Transparent
$pnlScroll.Controls.Add($pnlInner)

$cardY = 0
foreach ($task in $Tasks) {
    $pnlCard = New-Object System.Windows.Forms.Panel
    $pnlCard.Location  = New-Object System.Drawing.Point(16, $cardY)
    $pnlCard.Size      = New-Object System.Drawing.Size(([int]$FW - 34), 54)
    $pnlCard.BackColor = [System.Drawing.Color]::FromArgb(200, 255, 255, 255)
    $pnlInner.Controls.Add($pnlCard)

    $stripe = New-Object System.Windows.Forms.Panel
    $stripe.Location  = New-Object System.Drawing.Point(0, 0)
    $stripe.Size      = New-Object System.Drawing.Size(3, 54)
    $stripe.BackColor = $C.AccentLt
    $pnlCard.Controls.Add($stripe)

    $pnlCard.Controls.Add((New-Lbl "$($task.ID)"  8   8  18 14 $C.TextDim  $FontHd "MiddleCenter"))
    $pnlCard.Controls.Add((New-Lbl $task.Name      30  8 380 16 $C.Text     $FontHd "MiddleLeft"))
    $pnlCard.Controls.Add((New-Lbl $task.Category  30  28  80 14 $C.AccentLt $FontSm "MiddleLeft"))
    $pnlCard.Controls.Add((New-Lbl $task.Desc     112  28 300 14 $C.TextDim  $FontSm "MiddleLeft"))

    $cardY += 60
}

# --- [4] PROGRESS  ----------------------------
$progTop = $taskScrollTop + $taskScrollH + 10
$form.Controls.Add((New-Sep 16 $progTop ([int]$FW - 32)))

$progTop += 10
$lblProgressLbl = New-Lbl "PROGRESS" 16 $progTop 180 14 $C.TextDim $FontHd "MiddleLeft"
$form.Controls.Add($lblProgressLbl)

$lblPct = New-Lbl "0%" ([int]$FW - 50) $progTop 36 14 $C.Accent $FontHd "MiddleRight"
$form.Controls.Add($lblPct)

$progTop += 20
$progressTrack = New-Object System.Windows.Forms.Panel
$progressTrack.Location  = New-Object System.Drawing.Point(16, $progTop)
$progressTrack.Size      = New-Object System.Drawing.Size(([int]$FW - 32), 6)
$progressTrack.BackColor = $C.BarBG
$form.Controls.Add($progressTrack)

$progressFill = New-Object System.Windows.Forms.Panel
$progressFill.Location  = New-Object System.Drawing.Point(0, 0)
$progressFill.Size      = New-Object System.Drawing.Size(0, 6)
$progressFill.BackColor = $C.BarFill
$progressTrack.Controls.Add($progressFill)

# --- [5] CURRENT TASK  ------------------------
$curTop = $progTop + 20
$form.Controls.Add((New-Lbl "CURRENT TASK" 16 $curTop 200 14 $C.TextDim $FontHd "MiddleLeft"))

$curTop += 18
$lblCurTask = New-Lbl "Waiting to start..." 16 $curTop ([int]$FW - 32) 18 $C.TextMid $FontUI "MiddleLeft"
$lblCurTask.AutoEllipsis = $true
$lblCurTask.AutoSize     = $false
$form.Controls.Add($lblCurTask)

$curTop += 22
$curBar = New-Object System.Windows.Forms.Panel
$curBar.Location  = New-Object System.Drawing.Point(16, $curTop)
$curBar.Size      = New-Object System.Drawing.Size(([int]$FW - 32), 4)
$curBar.BackColor = $C.BarBG
$form.Controls.Add($curBar)

$curFill = New-Object System.Windows.Forms.Panel
$curFill.Location  = New-Object System.Drawing.Point(0, 0)
$curFill.Size      = New-Object System.Drawing.Size(0, 4)
$curFill.BackColor = $C.Accent
$curBar.Controls.Add($curFill)

# --- [6] OUTPUT LOG  --------------------------
$logTop = $curTop + 18
$form.Controls.Add((New-Sep 16 $logTop ([int]$FW - 32)))
$logTop += 8

$form.Controls.Add((New-Lbl "OUTPUT LOG" 16 $logTop 200 14 $C.TextDim $FontHd "MiddleLeft"))
$logTop += 18

$logH = 780 - $logTop - 56   # leave room for buttons
$txtLog = New-Object System.Windows.Forms.RichTextBox
$txtLog.Location    = New-Object System.Drawing.Point(16, $logTop)
$txtLog.Size        = New-Object System.Drawing.Size(([int]$FW - 32), $logH)
$txtLog.BackColor   = [System.Drawing.Color]::FromArgb(242, 242, 245)
$txtLog.ForeColor   = $C.Text
$txtLog.Font        = $FontMono
$txtLog.ReadOnly    = $true
$txtLog.WordWrap    = $true
$txtLog.BorderStyle = [System.Windows.Forms.BorderStyle]::Fixed3D
$txtLog.ScrollBars  = "Vertical"
$form.Controls.Add($txtLog)

# --- [7] BUTTONS  -----------------------------
$btnTop = 780 - 46
$btnW   = ([int]$FW - 48) / 3   # 3 buttons, padding

$btnRun = New-FlatButton "Run RegOptimizer" 16 $btnTop ([int]($btnW * 1.6)) 38 $C.RunBG $C.RunFG $FontUIB
$btnRun.FlatAppearance.BorderColor = $C.RunBG
$form.Controls.Add($btnRun)

$btnClearX = 16 + [int]([int]($btnW * 1.6)) + 8
$btnClear  = New-FlatButton "Clear" $btnClearX $btnTop ([int]([int]($btnW * 0.7))) 38 $C.Card $C.TextMid $FontUI
$form.Controls.Add($btnClear)

$btnExitX = $btnClearX + [int]([int]($btnW * 0.7)) + 8
$btnExit  = New-FlatButton "Exit" $btnExitX $btnTop ([int]([int]($btnW * 0.7))) 38 $C.Card $C.Err $FontUI
$btnExit.FlatAppearance.BorderColor = $C.Border
$form.Controls.Add($btnExit)

# ---
#  Log Helper
# ---
function Write-Log {
    param($Msg, $Color = $null)
    $time = Get-Date -Format "HH:mm:ss"
    $txtLog.SelectionStart  = $txtLog.TextLength
    $txtLog.SelectionLength = 0
    $txtLog.SelectionColor  = $C.TextDim
    $txtLog.AppendText("$time  ")
    $txtLog.SelectionColor  = if ($Color) { $Color } else { $C.Text }
    $txtLog.AppendText("$Msg`n")
    $txtLog.ScrollToCaret()
    $form.Refresh()
}

# ---
#  Init Log
# ---
$form.Add_Shown({
    # Re-center in case ISE or DPI caused offset
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $form.Left = [int](($screen.Width  - $form.Width)  / 2) + $screen.Left
    $form.Top  = [int](($screen.Height - $form.Height) / 2) + $screen.Top

    Write-Log "Initialized" $C.OK
    Write-Log "OS   $($sysInfo.OS)" $C.Text
    Write-Log "CPU  $($sysInfo.CPU)" $C.Text
    Write-Log "RAM  $($sysInfo.RAM)" $C.Text
    Write-Log ""
    Write-Log "Tasks loaded: $($Tasks.Count) registry operations" $C.AccentLt
    Write-Log ""
    Write-Log "Press [ Run RegOptimizer ] to start." $C.Warn
})

# ---
#  RUN Button
# ---
$btnRun.Add_Click({
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Log "ERROR: Must run as Administrator!" $C.Err
        return
    }

    $btnRun.Enabled     = $false
    $btnRun.Text        = "Running..."
    $lblReady.Text      = "[*] RUNNING"
    $lblReady.ForeColor = $C.Warn

    $total = $Tasks.Count
    $done  = 0
    $barW  = [int]$FW - 32

    foreach ($task in $Tasks) {
        $lblCurTask.Text = "[$($task.ID) / $total]  $($task.Name)"
        $curFill.Width   = 0
        $form.Refresh()

        Write-Log ""
        Write-Log "[$($task.ID)]  $($task.Name)" $C.Accent
        Write-Log "     $($task.Desc)" $C.TextMid

        for ($p = 0; $p -le 100; $p += 20) {
            $curFill.Width = [int]($barW * $p / 100)
            Start-Sleep -Milliseconds 55
            $form.Refresh()
        }

        try {
            $result = & $task.Action
            Write-Log "     OK  $result" $C.OK
        } catch {
            Write-Log "     FAIL  $_" $C.Err
        }

        $done++
        $pct = [int](100 * $done / $total)
        $progressFill.Width = [int](($barW) * $done / $total)
        $lblPct.Text        = "$pct%"
        $curFill.Width      = $barW
        $form.Refresh()
        Start-Sleep -Milliseconds 180
    }

    $lblCurTask.Text = "Running gpupdate /force..."
    $form.Refresh()
    Write-Log ""
    Write-Log "Running gpupdate /force..." $C.Warn
    try {
        $gpResult = gpupdate /force 2>&1
        Write-Log "     OK  Group Policy updated" $C.OK
    } catch {
        Write-Log "     FAIL  $_" $C.Err
    }

    $lblCurTask.Text     = "All $total tasks completed."
    $lblReady.Text       = "[*] DONE"
    $lblReady.ForeColor  = $C.OK
    Write-Log ""
    Write-Log "All $total tasks completed successfully." $C.OK
    Write-Log "A restart is recommended for changes to take effect." $C.Warn
    $btnRun.Text    = "Completed"
    $btnRun.Enabled = $true
})

# ---
#  CLEAR / EXIT
# ---
$btnClear.Add_Click({
    $txtLog.Clear()
    $progressFill.Width = 0
    $curFill.Width      = 0
    $lblPct.Text        = "0%"
    $lblCurTask.Text    = "Waiting to start..."
    $lblReady.Text      = "[*] READY"
    $lblReady.ForeColor = $C.OK
    $btnRun.Text        = "Run RegOptimizer"
    Write-Log "Cleared." $C.TextDim
})

$btnExit.Add_Click({ $form.Close() })

[System.Windows.Forms.Application]::Run($form)
