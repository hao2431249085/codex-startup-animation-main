$ErrorActionPreference = 'Stop'

$stateDirectory = Join-Path $env:LOCALAPPDATA 'CodexStartupAnimation'
$logPath = Join-Path $stateDirectory 'launcher.log'

function Write-LauncherLog([string]$Message) {
    try {
        if (-not (Test-Path -LiteralPath $stateDirectory)) {
            New-Item -ItemType Directory -Path $stateDirectory -Force | Out-Null
        }
        $line = '{0:yyyy-MM-dd HH:mm:ss.fff} {1}{2}' -f [DateTime]::Now, $Message, [Environment]::NewLine
        [IO.File]::AppendAllText($logPath, $line, [Text.Encoding]::UTF8)
    } catch { }
}

function Show-LauncherError([string]$Message) {
    Write-LauncherLog $Message
    try {
        Add-Type -AssemblyName PresentationFramework
        [void][System.Windows.MessageBox]::Show(
            $Message,
            'Codex Startup Animation',
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Warning
        )
    } catch { }
}

function Get-CodexProcesses {
    return @(Get-Process -Name ChatGPT,Codex -ErrorAction SilentlyContinue)
}

function Get-MatchingCodexProcesses([string]$Executable) {
    return @(Get-CodexProcesses | Where-Object {
        $_.Path -and [string]::Equals([IO.Path]::GetFullPath($_.Path), [IO.Path]::GetFullPath($Executable), [StringComparison]::OrdinalIgnoreCase)
    })
}

function Find-CodexDebugPort([object[]]$Processes, [string]$Executable) {
    foreach ($process in $Processes) {
        $listeners = @(Get-NetTCPConnection -State Listen -OwningProcess $process.Id -ErrorAction SilentlyContinue | Where-Object { $_.LocalAddress -eq '127.0.0.1' })
        foreach ($listener in $listeners) {
            try {
                $owner = Get-Process -Id $listener.OwningProcess -ErrorAction Stop
                if (-not $owner.Path -or -not [string]::Equals([IO.Path]::GetFullPath($owner.Path), [IO.Path]::GetFullPath($Executable), [StringComparison]::OrdinalIgnoreCase)) { continue }
                $targets = Invoke-RestMethod -Uri ('http://127.0.0.1:{0}/json/list' -f $listener.LocalPort) -TimeoutSec 1 -ErrorAction Stop
                if (@($targets | Where-Object { $_.type -eq 'page' -and $_.url -like 'app://-/index.html*' }).Count -gt 0) {
                    return [int]$listener.LocalPort
                }
            } catch { }
        }
    }
    return 0
}

Write-LauncherLog 'Launcher script entry.'

$activationSource = @'
using System;
using System.Runtime.InteropServices;

[ComImport, Guid("45BA127D-10A8-46EA-8AB7-56EA9078943C"), ClassInterface(ClassInterfaceType.None)]
public class ApplicationActivationManager { }

[ComImport, Guid("2E941141-7F97-4756-BA1D-9DECDE894A3D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IApplicationActivationManager {
    [PreserveSig]
    int ActivateApplication(
        [MarshalAs(UnmanagedType.LPWStr)] string appUserModelId,
        [MarshalAs(UnmanagedType.LPWStr)] string arguments,
        uint options,
        out uint processId);
}

public static class CodexPackageActivation {
    public static uint Activate(string appUserModelId, string arguments) {
        var manager = (IApplicationActivationManager)new ApplicationActivationManager();
        try {
            uint processId;
            int result = manager.ActivateApplication(appUserModelId, arguments, 0, out processId);
            Marshal.ThrowExceptionForHR(result);
            return processId;
        } finally {
            if (manager != null && Marshal.IsComObject(manager)) Marshal.ReleaseComObject(manager);
        }
    }
}
'@
try {
    Add-Type -TypeDefinition $activationSource
} catch {
    Show-LauncherError ("Could not initialize Codex app activation.`r`n`r`n{0}" -f $_.Exception.Message)
    return
}

$windowSource = @'
using System;
using System.Runtime.InteropServices;

public static class CodexStartupWindow {
    private delegate bool EnumWindowsProc(IntPtr window, IntPtr lParam);
    private static volatile bool _watching;
    private static System.Threading.Thread _watcher;
    private static string _watchedExecutable;
    private static volatile uint _watchedProcessId;
    private static IntPtr _lastHiddenWindow = IntPtr.Zero;
    private static readonly object _stateLock = new object();

    [DllImport("user32.dll")]
    private static extern bool EnumWindows(EnumWindowsProc callback, IntPtr lParam);

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out uint processId);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr window);

    [DllImport("user32.dll")]
    private static extern IntPtr GetWindow(IntPtr window, uint command);

    [DllImport("user32.dll", SetLastError=true)]
    public static extern bool ShowWindowAsync(IntPtr window, int command);

    [DllImport("user32.dll", SetLastError=true)]
    public static extern bool SetForegroundWindow(IntPtr window);

    public static void StartWatching(string executable) {
        StopWatching();
        lock (_stateLock) {
            _watchedExecutable = System.IO.Path.GetFullPath(executable);
            _watchedProcessId = 0;
            _lastHiddenWindow = IntPtr.Zero;
            _watching = true;
            _watcher = new System.Threading.Thread(delegate() {
                while (_watching) {
                    EnumWindows(delegate(IntPtr window, IntPtr lParam) {
                        if (!IsWindowVisible(window)) return true;
                        uint processId;
                        GetWindowThreadProcessId(window, out processId);
                        var owner = GetWindow(window, 4);
                        if (_watchedProcessId != 0 && processId == _watchedProcessId) {
                            ShowWindowAsync(window, 0);
                            if (owner == IntPtr.Zero) lock (_stateLock) { _lastHiddenWindow = window; }
                            return true;
                        }
                        if (_watchedProcessId != 0 || owner != IntPtr.Zero) return true;
                        try {
                            using (var process = System.Diagnostics.Process.GetProcessById((int)processId)) {
                                var path = process.MainModule.FileName;
                                if (String.Equals(System.IO.Path.GetFullPath(path), _watchedExecutable, StringComparison.OrdinalIgnoreCase)) {
                                    ShowWindowAsync(window, 0);
                                    lock (_stateLock) { _lastHiddenWindow = window; }
                                }
                            }
                        } catch { }
                        return true;
                    }, IntPtr.Zero);
                    System.Threading.Thread.Sleep(8);
                }
            });
            _watcher.IsBackground = true;
            _watcher.Start();
        }
    }

    public static IntPtr StopWatching() {
        System.Threading.Thread watcher;
        lock (_stateLock) {
            _watching = false;
            watcher = _watcher;
        }
        if (watcher != null && watcher != System.Threading.Thread.CurrentThread) watcher.Join(500);
        lock (_stateLock) {
            _watcher = null;
            return _lastHiddenWindow;
        }
    }

    public static IntPtr GetWindowHiddenByWatcher() {
        lock (_stateLock) { return _watching ? _lastHiddenWindow : IntPtr.Zero; }
    }

    public static void SetWatchedProcess(uint processId) {
        lock (_stateLock) { _watchedProcessId = processId; }
    }

    public static IntPtr FindMainWindow(uint expectedProcessId) {
        IntPtr result = IntPtr.Zero;
        EnumWindows(delegate(IntPtr window, IntPtr lParam) {
            uint processId;
            GetWindowThreadProcessId(window, out processId);
            if (processId == expectedProcessId && IsWindowVisible(window) && GetWindow(window, 4) == IntPtr.Zero) {
                result = window;
                return false;
            }
            return true;
        }, IntPtr.Zero);
        return result;
    }

}
'@
try {
    Add-Type -TypeDefinition $windowSource
} catch {
    Show-LauncherError ("Could not initialize Codex window monitoring.`r`n`r`n{0}" -f $_.Exception.Message)
    return
}

function Find-VisibleCodexWindow([object[]]$Processes) {
    foreach ($process in $Processes) {
        $window = [CodexStartupWindow]::FindMainWindow([uint32]$process.Id)
        if ($window -ne [IntPtr]::Zero) { return $window }
    }
    return [IntPtr]::Zero
}

function Hide-CodexWindow([uint32]$ProcessId, [string]$Executable) {
    $deadline = [DateTime]::UtcNow.AddSeconds(12)
    while ([DateTime]::UtcNow -lt $deadline) {
        $watchedWindow = [CodexStartupWindow]::GetWindowHiddenByWatcher()
        if ($watchedWindow -ne [IntPtr]::Zero) { return $watchedWindow }
        $candidates = @()
        if ($ProcessId -gt 0) { $candidates += Get-Process -Id $ProcessId -ErrorAction SilentlyContinue }
        $candidates += Get-CodexProcesses
        foreach ($process in $candidates) {
            if (-not $process.Path -or -not [string]::Equals([IO.Path]::GetFullPath($process.Path), [IO.Path]::GetFullPath($Executable), [StringComparison]::OrdinalIgnoreCase)) { continue }
            $window = [CodexStartupWindow]::FindMainWindow([uint32]$process.Id)
            if ($window -ne [IntPtr]::Zero) {
                [void][CodexStartupWindow]::ShowWindowAsync($window, 0)
                return $window
            }
        }
        Start-Sleep -Milliseconds 20
    }
    return [IntPtr]::Zero
}

function Restore-CodexWindow([IntPtr]$Window) {
    if ($Window -eq [IntPtr]::Zero) { return }
    [void][CodexStartupWindow]::ShowWindowAsync($Window, 9)
    [void][CodexStartupWindow]::SetForegroundWindow($Window)
}

function Start-AnimationRunner([string]$NodeExecutable, [string]$NodeRunner, [string]$PackageRoot, [int]$Port, [string]$AppExecutable, [string]$StdoutPath, [string]$StderrPath) {
    $arguments = '"{0}" --bundle "{1}" --port {2} --executable "{3}"' -f $NodeRunner, $PackageRoot, $Port, $AppExecutable
    return (Start-Process -FilePath $NodeExecutable -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $StdoutPath -RedirectStandardError $StderrPath)
}

$mutex = New-Object System.Threading.Mutex($false, 'Local\CodexStartupAnimationLauncher')
$mutexAcquired = $false
$windowToRestore = [IntPtr]::Zero
$windowWatcherStarted = $false

try {
    $mutexAcquired = $mutex.WaitOne(0)
    if (-not $mutexAcquired) {
        Show-LauncherError 'Codex Startup Animation is already starting. Wait a few seconds, then click it again.'
        return
    }
    Write-LauncherLog 'Launcher acquired its single-instance lock.'

    $package = Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $package) {
        Show-LauncherError 'The official OpenAI Codex / ChatGPT Windows app is not installed for this Windows user.'
        return
    }

    $appId = $package.PackageFamilyName + '!App'
    $registeredApp = Get-StartApps | Where-Object { $_.AppID -eq $appId } | Select-Object -First 1
    if (-not $registeredApp) {
        Show-LauncherError 'The official Codex app is not registered in this user account'
        return
    }

    $packageRoot = [IO.Path]::GetFullPath($package.InstallLocation)
    $windowsAppsRoot = [IO.Path]::GetFullPath((Join-Path $env:ProgramFiles 'WindowsApps')).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    if (-not $packageRoot.StartsWith($windowsAppsRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The registered Codex package path is outside WindowsApps.'
    }

    $appExecutable = Join-Path $packageRoot 'app\ChatGPT.exe'
    $nodeExecutable = Join-Path $packageRoot 'app\resources\cua_node\bin\node.exe'
    $nodeRunner = Join-Path $PSScriptRoot 'run.mjs'
    if (-not (Test-Path -LiteralPath $appExecutable -PathType Leaf)) { throw 'The official ChatGPT.exe was not found in the registered package.' }
    if (-not (Test-Path -LiteralPath $nodeExecutable -PathType Leaf)) { throw 'The Codex-bundled Node runtime is unavailable.' }
    if (-not (Test-Path -LiteralPath $nodeRunner -PathType Leaf)) { throw 'The Windows CDP launcher is missing.' }

    $signature = Get-AuthenticodeSignature -LiteralPath $appExecutable
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'OpenAI') {
        throw 'The Codex executable signature did not match the installed OpenAI package.'
    }

    $stdoutPath = Join-Path $stateDirectory 'cdp.stdout.log'
    $stderrPath = Join-Path $stateDirectory 'cdp.stderr.log'
    $runner = $null
    $existingProcesses = Get-MatchingCodexProcesses $appExecutable
    $visibleWindow = Find-VisibleCodexWindow $existingProcesses
    if ($existingProcesses.Count -gt 0) {
        $debugPort = Find-CodexDebugPort $existingProcesses $appExecutable
        if (-not $debugPort -and $visibleWindow -ne [IntPtr]::Zero) {
            Show-LauncherError 'Codex is already open without this launcher''s animation connection. Close its window, wait for it to finish closing, then open Codex Startup Animation again.'
            return
        }
        if (-not $debugPort) {
            $closingDeadline = [DateTime]::UtcNow.AddSeconds(4)
            while ([DateTime]::UtcNow -lt $closingDeadline) {
                Start-Sleep -Milliseconds 200
                $existingProcesses = Get-MatchingCodexProcesses $appExecutable
                if ($existingProcesses.Count -eq 0) { break }
                $debugPort = Find-CodexDebugPort $existingProcesses $appExecutable
                if ($debugPort) { break }
                $visibleWindow = Find-VisibleCodexWindow $existingProcesses
                if ($visibleWindow -ne [IntPtr]::Zero) {
                    Show-LauncherError 'Codex is already open without this launcher''s animation connection. Close its window, wait for it to finish closing, then open Codex Startup Animation again.'
                    return
                }
            }
            if (-not $debugPort -and $existingProcesses.Count -gt 0) {
                Write-LauncherLog ("Found {0} hidden Codex process(es) left after all windows closed; stopping the stale session before relaunch." -f $existingProcesses.Count)
                foreach ($process in $existingProcesses) {
                    Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
                }
                $cleanupDeadline = [DateTime]::UtcNow.AddSeconds(3)
                do {
                    Start-Sleep -Milliseconds 150
                    $existingProcesses = Get-MatchingCodexProcesses $appExecutable
                } while ($existingProcesses.Count -gt 0 -and [DateTime]::UtcNow -lt $cleanupDeadline)
                if ($existingProcesses.Count -gt 0) { throw 'A hidden Codex process did not close, so the animation could not start safely.' }
            }
        }
        if ($debugPort) {
            $windowToRestore = Hide-CodexWindow 0 $appExecutable
            if ($windowToRestore -ne [IntPtr]::Zero) { Write-LauncherLog 'Kept the existing Codex window hidden until the replay was attached.' }
            Write-LauncherLog ("Reusing the existing signed Codex process and loopback debugging port {0}." -f $debugPort)
        }
    }

    if (-not $debugPort) {
        $portListener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
        $portListener.Start()
        $debugPort = $portListener.LocalEndpoint.Port
        $portListener.Stop()

        $debugArguments = '--remote-debugging-address=127.0.0.1 --remote-debugging-port={0}' -f $debugPort
        [CodexStartupWindow]::StartWatching($appExecutable)
        $windowWatcherStarted = $true
        Start-Sleep -Milliseconds 20
        $appProcessId = [CodexPackageActivation]::Activate($appId, $debugArguments)
        [CodexStartupWindow]::SetWatchedProcess([uint32]$appProcessId)
        Write-LauncherLog ("Started the signed Codex package with a loopback-only debugging port {0}; process id={1}." -f $debugPort, $appProcessId)
        $runner = Start-AnimationRunner $nodeExecutable $nodeRunner $packageRoot $debugPort $appExecutable $stdoutPath $stderrPath
        $windowToRestore = Hide-CodexWindow $appProcessId $appExecutable
        if ($windowToRestore -ne [IntPtr]::Zero) { Write-LauncherLog 'Kept the Codex window hidden until the animation was attached.' }
    }

    if (-not $runner) { $runner = Start-AnimationRunner $nodeExecutable $nodeRunner $packageRoot $debugPort $appExecutable $stdoutPath $stderrPath }
    if (-not $runner) { throw 'The animation runner process could not be started.' }
    $runner.WaitForExit()
    $runner.Refresh()
    if ($windowWatcherStarted) {
        $watchedWindow = [CodexStartupWindow]::StopWatching()
        if ($windowToRestore -eq [IntPtr]::Zero) { $windowToRestore = $watchedWindow }
        $windowWatcherStarted = $false
        if ($windowToRestore -ne [IntPtr]::Zero) { Write-LauncherLog 'Kept the Codex window hidden until the animation was attached.' }
    }
    Restore-CodexWindow $windowToRestore
    $windowToRestore = [IntPtr]::Zero
    $stdoutText = ''
    if (Test-Path -LiteralPath $stdoutPath) {
        $stdoutText = [IO.File]::ReadAllText($stdoutPath)
        foreach ($line in [regex]::Split($stdoutText, '\r?\n')) {
            if (-not [string]::IsNullOrWhiteSpace($line)) { Write-LauncherLog $line }
        }
    }
    $runnerExitCode = $runner.ExitCode
    Write-LauncherLog ("Animation runner process exit code={0}." -f $runnerExitCode)
    if ($stdoutText -match 'Animation visible in Codex;') {
        $runnerExitCode = 0
        Write-LauncherLog 'Animation runner confirmed the overlay is active.'
    }
    if ($null -eq $runnerExitCode) { $runnerExitCode = 1 }
    if ($runnerExitCode -ne 0) {
        $stderrText = ''
        if (Test-Path -LiteralPath $stderrPath) { $stderrText = [IO.File]::ReadAllText($stderrPath) }
        $details = if ([string]::IsNullOrWhiteSpace($stderrText)) {
            "The animation runner exited with code $runnerExitCode without an error message."
        } else {
            $stderrText.Trim()
        }
        throw ("Could not attach the animation to the Codex window. Codex itself remains available.`r`n`r`n{0}" -f $details)
    }
} catch {
    Restore-CodexWindow $windowToRestore
    $windowToRestore = [IntPtr]::Zero
    Show-LauncherError ("Could not start the animation or attach the wallpaper. The official Codex app files were not changed.`r`n`r`n{0}" -f $_.Exception.Message)
} finally {
    if ($windowWatcherStarted) {
        $watchedWindow = [CodexStartupWindow]::StopWatching()
        $windowWatcherStarted = $false
        if ($windowToRestore -eq [IntPtr]::Zero) { $windowToRestore = $watchedWindow }
    }
    Restore-CodexWindow $windowToRestore
    if ($mutexAcquired) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
