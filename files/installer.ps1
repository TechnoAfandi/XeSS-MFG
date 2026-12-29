# XeSS MFG installer - By TechnoAfandi
# Started by Install.bat. Input: XMFG_PATH (folder or exe), XMFG_ACTION (install | uninstall = no questions).
# Keep this file plain ASCII: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

$ErrorActionPreference = 'Stop'

$PackSrc   = $PSScriptRoot
# The DLLs live in a per-user cache; see Sync-PackFiles
$Pack      = Join-Path $env:LOCALAPPDATA 'XeSS-MFG\files'
$Mark      = '.xess-mfg-installed'
$BackupDir = '_xess_mfg_backup'
$OptiSha   = 'BA4DF99ACF55278C617780D56B89847553063EBC8E521BF831E09D21D5C0B04B'
# Modded FSR 4.1.1b (INT8), runs on every recent GPU. AMD's own DLL offers FSR 4 on AMD cards only.
# It gets its own folder, because games ship a file with the same name.
$Fsr4File = 'FSR4\amd_fidelityfx_upscaler_dx12.dll'
$Fsr4Dir  = 'OptiScaler_FSR4'
# NVIDIA's own signed DLL, for games that do not ship DLSS
$DlssFile = 'DLSS\nvngx_dlss.dll'
$PackFiles = 'dxgi.dll', 'OptiScaler.ini', 'libxess_fg.dll', 'libxell.dll', 'D3D12_Optiscaler\D3D12Core.dll', $Fsr4File, $DlssFile
# vodka's xess\libxess_fg.dll as patched by the old "native" option of this pack
$XfgPatchedSha = '1042E99F9B83DA3D789D8AB8C3F9C1A09348797439C2ECD9BC63C5025848CF7D'

$ProxyNames = 'dxgi.dll','winmm.dll','version.dll','dbghelp.dll','d3d12.dll','wininet.dll','winhttp.dll','OptiScaler.asi'
# Names OptiScaler can use when dxgi.dll is taken by another mod. Only used if the exe really imports them.
$AltProxies = 'winmm.dll','version.dll','winhttp.dll','wininet.dll'
$Leftovers  = 'OptiScaler.dll','OptiScaler.ini','OptiScaler.log','nvngx.dll','nvapi64.dll','fakenvapi.dll','fakenvapi.ini',
              'fakenvapi.log','libxess_fg.dll','libxell.dll','dlssg_to_fsr3_amd_is_better.dll','D3D12_Optiscaler',
              'Remove OptiScaler.bat','Remove_OptiScaler.bat'

# Ports that need fixed settings whatever the scan says. Add more here, key = exe name in lower case.
$KnownGames = @{
    'vodka.exe' = @{
        Name = 'vodka'; Input = 'dlssg'
        Tips = 'Upscaler = DLSS',
               'Frame generator = Streamline',
               'Frame generation = 2x or higher (it only needs to be on)',
               'Restart the game',
               'Do not pick XeSS as the frame generator, frames would be generated twice.'
    }
}

$InputText = @{
    dlssg    = 'DLSS Frame Generation (Streamline)'
    fsrfg    = 'FSR 3.1 Frame Generation'
    fsrfg30  = 'FSR 3.0 Frame Generation'
    upscaler = 'the upscaler only (DLSS / XeSS / FSR2), experimental'
}

$UpscalerText = [ordered]@{ dlss = 'DLSS'; fsr31 = 'FSR 4.1'; xess = 'XeSS' }    # keys are OptiScaler's own names

# Helper programs that are never the game
$JunkName = '^(unins|setup|dxsetup|vc_?redist|vcredist|dotnet|oalinst|7z|8z|python|zig|swgen|ffmpeg|ffprobe|node|hactool|crs-|bssndrpt|bugsplat|createdump|installermessage|quicksfv|touchup|cleanup|checkenv|activationui|steamcmd|apphost|dplaysvr)' +
            '|crash|redist|prereq|webhelper|cefsubprocess|installer|extract|capabilities|updater?$|config(uration)?$|settings$|worker$|server$|editor$|texconv|realesrgan|nmakehlp|easyanticheat|eaanticheat|battleye|beservice'
$JunkDir     = '\\(_?_?CommonRedist|Redist|__Installer|Uninstall|Extras|DirectX|VC_?Redist|Prerequisites|EasyAntiCheat|BattlEye|Python\d*|zig|texture-tools|extractor)(\\|$)'
$LauncherRx  = 'launch|^play[ _-]|^start[ _-]|start_protected_game|bootstrap'
$BackupRx    = '\\[^\\]*(backup|\bbak\b|\bold\b|original)[^\\]*(\\|$)'
$AntiCheatRx = 'easyanticheat|eaanticheat|battleye|beservice|beclient|start_protected_game'
$GenericDir  = '^(bin|bin64|binaries|win64|wingdk|x64|win-x64|release|retail|shipping|game|games|app|launcher|portlauncher|platform|steam|egs|out|build|dist|configs?)$'
$GenericProduct = '^(exe|app|application|game|launcher|bootstrappackagedgame|unreal ?engine|unityplayer|project\d*|todo.*)$'

$WatchedDlls = 'sl.interposer.dll','sl.dlss_g.dll','nvngx_dlssg.dll','nvngx_dlss.dll','nvngx_dlssd.dll','libxess.dll','libxess_fg.dll','libxell.dll',
               'amd_fidelityfx_dx12.dll','amd_fidelityfx_framegeneration_dx12.dll','ffx_frameinterpolation_x64.dll',
               'ffx_fsr3_x64.dll','ffx_fsr2_api_x64.dll','ffx_fsr2_api_dx12_x64.dll'

$Action = "$env:XMFG_ACTION".Trim().ToLowerInvariant()
$Auto   = $Action -ne ''
$FgCount = 3    # generated frames per real one: 1 = 2x, 2 = 3x, 3 = 4x

# ------------------------------------------------------------------ output
function Write-Ok($t)      { Write-Host '    OK     ' -ForegroundColor Green  -NoNewline; Write-Host $t }
function Write-Note($t)    { Write-Host '    !!     ' -ForegroundColor Yellow -NoNewline; Write-Host $t }
function Write-Bad($t)     { Write-Host '    ERROR  ' -ForegroundColor Red    -NoNewline; Write-Host $t }
function Write-Dim($t)     { Write-Host "           $t" -ForegroundColor DarkGray }
function Write-Section($t) { Write-Host ''; Write-Host "  :: $t" -ForegroundColor Cyan }
function Write-Field($k, $v, $color = 'White') {
    Write-Host ('    {0,-13}' -f $k) -ForegroundColor DarkGray -NoNewline; Write-Host $v -ForegroundColor $color
}

# Splits "Question?  [1] Yes   [0] No :" for the versions that show buttons
function Split-Prompt($prompt) {
    $m = [regex]::Matches($prompt, '\[(\w)\]\s+(.+?)(?=\s{2,}\[|\s*:?\s*$)')
    @{ Question = $prompt.Substring(0, $m[0].Index).Trim(); Options = @($m | ForEach-Object { @{ Key = $_.Groups[1].Value; Text = $_.Groups[2].Value } }) }
}

# Expected problems: shown as one clean line, exit code 1.
function Stop-Tool($t) { throw [System.OperationCanceledException]::new($t) }

# Asks until one of $valid is typed. Enter = $default. In no-questions mode the default is used.
function Read-Choice($prompt, [string[]]$valid, $default) {
    if ($Auto) { return $default }
    Write-Host ''
    for ($i = 0; $i -lt 5; $i++) {
        $a = "$(Read-Host "  $prompt [Enter = $default]")".Trim().ToUpperInvariant()
        if ($a -eq '') { return $default }
        if ($valid -contains $a) { return $a }
        Write-Note "Please type one of: $($valid -join ', ')"
    }
    Stop-Tool 'No valid answer. Nothing was changed.'
}

# ------------------------------------------------------------------ files
function Test-Any($p)   { Test-Path -LiteralPath $p }
# .NET instead of Get-FileHash, which is missing when this is started from a PowerShell 7 window
function Get-Sha($p) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $fs = [IO.FileStream]::new($p, 'Open', 'Read', 'ReadWrite, Delete')
    try { [BitConverter]::ToString($sha.ComputeHash($fs)).Replace('-', '') } finally { $fs.Dispose(); $sha.Dispose() }
}
# ------------------------------------------------------------------ pack DLLs
# The DLLs are not part of the source code. They are downloaded once from the Techno Afandi server into
# %LOCALAPPDATA%\XeSS-MFG\files and must match these SHA-256 values, so a changed file is never used.
# DLLs placed next to this script (an offline pack) are copied instead of downloaded.
$DllUrl = 'https://go.technoafandi.com/uploads/xess-mfg/'
$DllSha = [ordered]@{
    'dxgi.dll'                                 = 'BA4DF99ACF55278C617780D56B89847553063EBC8E521BF831E09D21D5C0B04B'
    'libxess_fg.dll'                           = 'EC5E0C65E075570C6EDE72618BB666D0BE0C2E10B2EA9762C0FE8CB8E375AB27'
    'libxell.dll'                              = '61AEEAB7FDCFB6D1742F86C14C68C663D759607D01A6132645C857291EAEBB86'
    'D3D12_Optiscaler\D3D12Core.dll'           = '07D286C306F8117321422AFFD9E6388C12D0FB4BE1C7FC689D9E899324FEEB24'
    'FSR4\amd_fidelityfx_upscaler_dx12.dll'    = '0DD77D9C78D1EF9BC330CF4697AB3FFE24BC1AA7850E4130263DC922107FBD75'
    'DLSS\nvngx_dlss.dll'                      = 'D00B5B0AB29C3CA101B70C3A5ECB3A01B7EF33766A3383A28A18623083E6123E'
}
function Sync-PackFiles {
    [void](New-Item -ItemType Directory -Path $Pack -Force)
    Copy-Item -LiteralPath (Join-Path $PackSrc 'OptiScaler.ini') -Destination (Join-Path $Pack 'OptiScaler.ini') -Force
    $need = @(foreach ($n in $DllSha.Keys) {
        $p = Join-Path $Pack $n
        if ((Test-Any $p) -and (Get-Sha $p) -eq $DllSha[$n]) { continue }
        $local = Join-Path $PackSrc $n
        if ((Test-Any $local) -and (Get-Sha $local) -eq $DllSha[$n]) {
            [void](New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($p)) -Force)
            Copy-Item -LiteralPath $local -Destination $p -Force
            continue
        }
        $n
    })
    if ($need.Count -eq 0) { return }
    Write-Section 'Downloading the pack files (first time only, about 140 MB)'
    $err = Get-PackFiles $need
    if ($err) { Stop-Tool "Could not download the pack files ($err). Check your internet connection and try again. Nothing was changed." }
    foreach ($n in $need) {
        $p = Join-Path $Pack $n
        $tmp = "$p.download"
        if ((Get-Sha $tmp) -ne $DllSha[$n]) {
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
            Stop-Tool "$n did not pass its check after downloading. Nothing was changed. Try again later."
        }
        Move-Item -LiteralPath $tmp -Destination $p -Force
        Write-Ok "$n downloaded and checked"
    }
}

# Progress of the first download. The app and the window version replace this with their own bar.
function Show-Download($done, $total, $speed, [switch]$Final) {
    $pct = if ($total -gt 0) { [int][Math]::Floor(100 * $done / $total) } else { 0 }
    $fill = [int][Math]::Floor(30 * $pct / 100)
    $bar = ('#' * $fill).PadRight(30, '.')
    [Console]::Write(("`r    [{0}] {1,3}%  {2,5:N1} / {3:N1} MB  {4,5:N1} MB/s " -f $bar, $pct, ($done / 1MB), ($total / 1MB), ($speed / 1MB)))
    if ($Final) { [Console]::WriteLine() }
}

# Downloads the files into "<name>.download" in 4 MB pieces, 8 at a time. One connection over a long
# distance is slow; several in parallel fill the line. Returns $null when done, else the reason.
function Get-PackFiles($names) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    [Net.ServicePointManager]::DefaultConnectionLimit = 16
    $piece = 4MB
    $jobs = [Collections.Generic.List[object]]::new()
    $total = [long]0
    try {
        foreach ($n in $names) {
            $url = $DllUrl + $n.Replace('\', '/')
            $req = [Net.HttpWebRequest]::Create($url)
            $req.Method = 'HEAD'; $req.UserAgent = 'XeSS-MFG'; $req.Timeout = 20000
            $res = $req.GetResponse(); $size = $res.ContentLength; $res.Close()
            if ($size -le 0) { return "no size for $n" }
            $tmp = (Join-Path $Pack $n) + '.download'
            [void](New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($tmp)) -Force)
            $fs = [IO.FileStream]::new($tmp, 'Create', 'Write', 'ReadWrite'); $fs.SetLength($size); $fs.Dispose()
            for ($from = [long]0; $from -lt $size; $from += $piece) {
                $jobs.Add(@{ Url = $url; File = $tmp; From = $from; To = [Math]::Min($from + $piece, $size) - 1 })
            }
            $total += $size
        }
    } catch { return $_.Exception.InnerException.Message + $_.Exception.Message }

    $got = [long[]]::new($jobs.Count)           # bytes per piece, written by the workers, read here
    $work = {
        param($job, $got, $i)
        $buf = [byte[]]::new(65536)
        for ($try = 1; $try -le 4; $try++) {
            $got[$i] = 0
            try {
                $req = [Net.HttpWebRequest]::Create($job.Url)
                $req.UserAgent = 'XeSS-MFG'; $req.Timeout = 30000; $req.ReadWriteTimeout = 30000
                $req.AddRange([long]$job.From, [long]$job.To)
                $res = $req.GetResponse()
                try {
                    if ([int]$res.StatusCode -ne 206) { throw 'the server sent the whole file instead of a piece' }
                    $in = $res.GetResponseStream()
                    $fs = [IO.FileStream]::new($job.File, 'Open', 'Write', 'ReadWrite')
                    try {
                        $fs.Position = $job.From
                        while (($r = $in.Read($buf, 0, $buf.Length)) -gt 0) { $fs.Write($buf, 0, $r); $got[$i] += $r }
                    } finally { $fs.Dispose(); $in.Dispose() }
                } finally { $res.Close() }
                if ($got[$i] -ne $job.To - $job.From + 1) { throw 'the connection was cut' }
                return ''
            } catch {
                if ($try -eq 4) { return $_.Exception.Message }
                Start-Sleep -Seconds (2 * $try)
            }
        }
    }
    $pool = [RunspaceFactory]::CreateRunspacePool(1, 8); $pool.Open()
    $running = @(for ($i = 0; $i -lt $jobs.Count; $i++) {
        $ps = [PowerShell]::Create(); $ps.RunspacePool = $pool
        [void]$ps.AddScript($work).AddArgument($jobs[$i]).AddArgument($got).AddArgument($i)
        @{ Ps = $ps; Handle = $ps.BeginInvoke() }
    })
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $err = $null
    try {
        do {
            Start-Sleep -Milliseconds 250
            $done = [long]0; foreach ($b in $got) { $done += $b }
            $left = @($running | Where-Object { -not $_.Handle.IsCompleted }).Count
            Show-Download $done $total ($done / [Math]::Max(0.25, $clock.Elapsed.TotalSeconds)) -Final:($left -eq 0)
        } while ($left -gt 0)
        foreach ($r in $running) { $out = "$($r.Ps.EndInvoke($r.Handle))"; if ($out -and -not $err) { $err = $out } }
    } finally {
        foreach ($r in $running) { $r.Ps.Dispose() }
        $pool.Dispose()
        if ($err) { foreach ($j in $jobs) { Remove-Item -LiteralPath $j.File -Force -ErrorAction SilentlyContinue } }
    }
    $err
}

function Get-Product($p) { try { "$([Diagnostics.FileVersionInfo]::GetVersionInfo($p).ProductName)".Trim() } catch { '' } }
function Get-DllVersion($p) {
    $v = [Diagnostics.FileVersionInfo]::GetVersionInfo($p)
    [version]::new($v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, $v.FilePrivatePart)
}

# ------------------------------------------------------------------ exe reading
# Reads the PE headers only, so an 800 MB exe is as quick as a small one.
function Get-PeInfo($path) {
    $r = @{ Ok = $false; X64 = $false; Console = $false; Imports = @() }
    $fs = $null
    try {
        $fs = [IO.FileStream]::new($path, 'Open', 'Read', 'ReadWrite, Delete')
        $br = [IO.BinaryReader]::new($fs)
        if ($br.ReadUInt16() -ne 0x5A4D) { return $r }
        $fs.Position = 0x3C; $pe = $br.ReadUInt32()
        $fs.Position = $pe
        if ($br.ReadUInt32() -ne 0x4550) { return $r }
        $r.X64 = $br.ReadUInt16() -eq 0x8664
        $count = $br.ReadUInt16()
        $fs.Position = $pe + 20; $optSize = $br.ReadUInt16()
        $opt = $pe + 24
        $fs.Position = $opt; $magic = $br.ReadUInt16()
        $fs.Position = $opt + 68; $r.Console = $br.ReadUInt16() -eq 3
        $dirs = $opt + $(if ($magic -eq 0x20B) { 112 } else { 96 })
        $secs = for ($i = 0; $i -lt $count; $i++) {
            $fs.Position = $opt + $optSize + 40 * $i + 8
            $vs = $br.ReadUInt32(); $va = $br.ReadUInt32(); $rs = $br.ReadUInt32(); $rp = $br.ReadUInt32()
            , @($va, [Math]::Max($vs, $rs), $rp)
        }
        $toOffset = { param($rva) foreach ($s in $secs) { if ($rva -ge $s[0] -and $rva -lt ($s[0] + $s[1])) { return [long]($rva - $s[0] + $s[2]) } } return -1 }
        $names = [Collections.Generic.List[string]]::new()
        # (directory index, entry size, offset of the name): normal imports, then delay-loaded ones
        foreach ($d in @(1, 20, 12), @(13, 32, 4)) {
            $fs.Position = $dirs + 8 * $d[0]; $rva = $br.ReadUInt32()
            if ($rva -eq 0) { continue }
            $at = & $toOffset $rva
            for ($n = 0; $at -ge 0 -and $n -lt 500; $n++) {
                $fs.Position = $at + $n * $d[1] + $d[2]
                $nameRva = $br.ReadUInt32()
                if ($nameRva -eq 0) { break }
                $o = & $toOffset $nameRva
                if ($o -lt 0) { break }
                $fs.Position = $o
                $s = [Text.Encoding]::ASCII.GetString($br.ReadBytes(128))
                $names.Add($s.Split([char]0)[0].ToLowerInvariant())
            }
        }
        $r.Imports = $names.ToArray()
        $r.Ok = $true
    } catch { } finally { if ($fs) { $fs.Dispose() } }
    $r
}

# Many ports load their graphics API at run time, so it is not in the imports. Look for the names in the file.
function Find-ApiText($path) {
    $found = @{}
    $want = @{ 'vulkan' = 'vulkan-1.dll'; 'd3d12' = 'd3d12.dll'; 'streamline' = 'sl.interposer.dll' }
    $enc = [Text.Encoding]::GetEncoding(28591)
    $fs = $null
    try {
        $fs = [IO.FileStream]::new($path, 'Open', 'Read', 'ReadWrite, Delete')
        $buf = [byte[]]::new(8MB)
        while (($n = $fs.Read($buf, 0, $buf.Length)) -gt 0) {
            $s = $enc.GetString($buf, 0, $n)
            foreach ($k in $want.Keys) {
                if ($found[$k]) { continue }
                $wide = $want[$k].ToCharArray() -join "`0"
                if ($s.IndexOf($want[$k], [StringComparison]::Ordinal) -ge 0 -or $s.IndexOf($wide, [StringComparison]::Ordinal) -ge 0) { $found[$k] = $true }
            }
            if ($fs.Position -ge $fs.Length) { break }
            $fs.Position -= 64    # a name may sit across two blocks
        }
    } catch { } finally { if ($fs) { $fs.Dispose() } }
    $found
}

# ------------------------------------------------------------------ scan
# One pass over the folder: exes, frame gen / upscaler DLLs, earlier installs, anti-cheat.
function Get-Scan($root) {
    $scan = @{
        Root = $root; Truncated = $false; AntiCheat = $false
        Exes = [Collections.Generic.List[string]]::new()
        Dlls = [Collections.Generic.List[string]]::new()
        Marks = [Collections.Generic.List[string]]::new()
    }
    $queue = [Collections.Generic.Queue[object]]::new()
    $queue.Enqueue(@($root, 0))
    $seen = 0
    while ($queue.Count) {
        $dir, $depth = $queue.Dequeue()
        if (++$seen -gt 20000) { $scan.Truncated = $true; break }
        try {
            foreach ($f in [IO.Directory]::EnumerateFiles($dir)) {
                $name = [IO.Path]::GetFileName($f)
                if ($name -match $AntiCheatRx) { $scan.AntiCheat = $true }
                if ($name.EndsWith('.exe', 'OrdinalIgnoreCase')) { $scan.Exes.Add($f) }
                elseif ($name.EndsWith('.dll', 'OrdinalIgnoreCase')) { if ($WatchedDlls -contains $name) { $scan.Dlls.Add($f) } }
                elseif ($name -eq $Mark) { $scan.Marks.Add($dir) }
            }
            if ($depth -ge 9) { continue }
            foreach ($d in [IO.DirectoryInfo]::new($dir).EnumerateDirectories()) {
                if ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($d.Name -in $BackupDir, '.git', '__pycache__', 'node_modules') { continue }
                if ($d.Name -match $AntiCheatRx) { $scan.AntiCheat = $true }
                $queue.Enqueue(@($d.FullName, ($depth + 1)))
            }
        } catch { }    # folders we may not read
    }
    $scan
}

function Test-Under($path, $dir) { $path.StartsWith($dir.TrimEnd('\') + '\', 'OrdinalIgnoreCase') }

# The top folder of the game an exe belongs to, never above the scanned folder.
function Get-GameRoot($exe, $scan) {
    $exeDir = [IO.Path]::GetDirectoryName($exe)
    $best = $exeDir
    $dir = $exeDir
    while ($dir -and ($dir -eq $scan.Root -or (Test-Under $dir $scan.Root))) {
        $hasExe = $false
        foreach ($e in $scan.Exes) { if ([IO.Path]::GetDirectoryName($e) -eq $dir) { $hasExe = $true; break } }
        if ($hasExe -or (Test-Any (Join-Path $dir 'Engine\Binaries'))) { $best = $dir }
        $dir = [IO.Path]::GetDirectoryName($dir)
    }
    while ([IO.Path]::GetFileName($best) -match $GenericDir -and (Test-Under $best $scan.Root)) { $best = [IO.Path]::GetDirectoryName($best) }
    $best
}

function Get-GameName($exe, $gameRoot, $product) {
    $known = $KnownGames[[IO.Path]::GetFileName($exe).ToLowerInvariant()]
    if ($known) { return $known.Name }
    if ($product -and $product -notmatch $GenericProduct) { return $product }
    $dir = $gameRoot
    while ($dir -and [IO.Path]::GetFileName($dir) -match $GenericDir) { $dir = [IO.Path]::GetDirectoryName($dir) }
    $leaf = if ($dir) { [IO.Path]::GetFileName($dir) }
    if ($leaf) { return $leaf }
    [IO.Path]::GetFileNameWithoutExtension($exe) -replace '-Win(64|GDK)-Shipping$', ''
}

function Get-Candidate($exe, $scan) {
    $file = [IO.FileInfo]::new($exe)
    $dir  = $file.DirectoryName
    $base = [IO.Path]::GetFileNameWithoutExtension($exe)
    $rel  = if (Test-Under $exe $scan.Root) { $exe.Substring($scan.Root.TrimEnd('\').Length) } else { "\$($file.Name)" }
    $relDir = $rel.Substring(0, $rel.LastIndexOf('\') + 1)
    $pe = Get-PeInfo $exe
    $imports = $pe.Imports
    # Unity games: the exe is a stub, the engine DLL next to it does the rendering
    if ($imports -contains 'unityplayer.dll') {
        $unity = Join-Path $dir 'UnityPlayer.dll'
        if (Test-Any $unity) { $imports = @($imports) + (Get-PeInfo $unity).Imports }
    }
    $junk = $base -match $JunkName -or $relDir -match $JunkDir
    $ver = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe)

    $dx12 = $imports -contains 'd3d12.dll'
    $vk   = $imports -contains 'vulkan-1.dll'
    $dx   = [bool]($imports -match '^(dxgi|d3d11)\.dll$')
    $sl   = [bool]($imports -match '^sl\.interposer\.dll$')
    $textHit = $false
    if (-not $junk -and $pe.X64 -and -not $dx12 -and $file.Length -gt 1MB -and $file.Length -lt 200MB) {
        $t = Find-ApiText $exe
        $textHit = -not $dx -and ($t.vulkan -or $t.d3d12)
        $dx12 = $dx12 -or $t.d3d12; $vk = $vk -or $t.vulkan; $sl = $sl -or $t.streamline
    }
    $api = if ($dx12 -and $vk) { 'DirectX 12 + Vulkan' } elseif ($dx12) { 'DirectX 12' } elseif ($vk -and -not $dx) { 'Vulkan' }
           elseif ($dx) { 'DirectX' } else { 'unknown' }

    $s = 0
    if ($imports -contains 'd3d12.dll') { $s += 40 }
    if ($imports -contains 'vulkan-1.dll') { $s += 30 }
    if ($dx) { $s += 20 }
    if ($imports -contains 'unityplayer.dll') { $s += 40 }
    if ($sl -or ($imports -match '^libxess')) { $s += 25 }
    if ($textHit) { $s += 25 }
    if ($file.Length -gt 100MB) { $s += 20 } elseif ($file.Length -gt 8MB) { $s += 10 }
    if ($base -match '-Shipping$') { $s += 30 }
    if ($relDir -match '\\(Binaries\\Win(64|GDK)|bin\\(x64|win64))\\$') { $s += 10 }
    foreach ($d in $scan.Dlls) { if ([IO.Path]::GetDirectoryName($d) -eq $dir) { $s += 20; break } }
    $isLauncher = $base -match $LauncherRx
    if ($isLauncher) { $s -= 60 }
    if ($imports -contains 'mscoree.dll') { $s -= 20 }
    if ($pe.Console) { $s -= 10 }
    $isBackup = $relDir -match $BackupRx
    if ($isBackup) { $s -= 80 }
    if ($KnownGames.ContainsKey($file.Name.ToLowerInvariant())) { $s += 200 }
    $state = if ($scan.Marks.Contains($dir)) { Get-Install $dir }
    if ($state -and ($state.Exe -eq $file.Name)) { $s += 300 }

    $gameRoot = Get-GameRoot $exe $scan
    [pscustomobject]@{
        Path = $exe; File = $file.Name; Dir = $dir; Rel = $rel.TrimStart('\'); Size = $file.Length
        Valid = $pe.Ok; X64 = $pe.X64; Imports = $imports; Api = $api; Score = $s
        Junk = $junk; Launcher = $isLauncher; Backup = $isBackup
        Root = $gameRoot; Name = Get-GameName $exe $gameRoot "$($ver.ProductName)".Trim()
        Version = "$($ver.ProductVersion)".Trim(); Company = "$($ver.CompanyName)".Trim()
    }
}

# Graphics card names, asked once
$script:GpuNames = $null
function Get-Gpus {
    if ($null -eq $script:GpuNames) {
        $script:GpuNames = @(try { Get-CimInstance Win32_VideoController -Property Name | ForEach-Object Name } catch { })
    }
    $script:GpuNames
}
function Test-Rtx { (Test-Any "$env:SystemRoot\System32\nvapi64.dll") -and [bool](@(Get-Gpus) -match '\bRTX\b') }

# ------------------------------------------------------------------ what the game ships
# Reads which frame generation / XeSS files the game has and picks the matching OptiScaler input.
function Get-Features($game, $scan) {
    $own = @{}
    foreach ($d in $scan.Dlls) {
        if (-not (Test-Under $d $game.Root)) { continue }
        if ($d.Substring($game.Root.Length) -match $BackupRx) { continue }
        # Our own files are not the game's
        $dir = [IO.Path]::GetDirectoryName($d)
        if ($scan.Marks.Contains($dir) -and (Get-Install $dir).Files.ContainsKey([IO.Path]::GetFileName($d))) { continue }
        $k = [IO.Path]::GetFileName($d).ToLowerInvariant()
        if (-not $own.ContainsKey($k) -or $dir -eq $game.Dir) { $own[$k] = $d }
    }
    $f = @{ Own = $own; Input = $null; Why = ''; OldStreamline = $false }
    # Upscalers that can work here, best first
    $f.Upscalers = @(
        if (Test-Rtx) { 'dlss' }
        'fsr31'
        if ($own['libxess.dll']) { 'xess' }
    )
    $f.Upscaler = $f.Upscalers[0]
    $known = $KnownGames[$game.File.ToLowerInvariant()]
    if ($own['sl.interposer.dll']) {
        $v = Get-DllVersion $own['sl.interposer.dll']
        $f.OldStreamline = $v.Major -eq 1
    }
    if ($known) { $f.Input = $known.Input; $f.Why = 'known port' }
    elseif (($own['sl.dlss_g.dll'] -or ($own['nvngx_dlssg.dll'] -and $own['sl.interposer.dll'])) -and -not $f.OldStreamline) { $f.Input = 'dlssg'; $f.Why = 'Streamline DLSS-G found' }
    elseif ($own['amd_fidelityfx_framegeneration_dx12.dll'] -or $own['amd_fidelityfx_dx12.dll']) { $f.Input = 'fsrfg'; $f.Why = 'FidelityFX 3.1 DLL found' }
    elseif ($own['ffx_frameinterpolation_x64.dll'] -or $own['ffx_fsr3_x64.dll']) { $f.Input = 'fsrfg30'; $f.Why = 'FSR 3.0 DLL found' }
    elseif ($own['nvngx_dlss.dll'] -or $own['libxess.dll'] -or $own['ffx_fsr2_api_x64.dll'] -or $own['ffx_fsr2_api_dx12_x64.dll']) { $f.Input = 'upscaler'; $f.Why = 'no frame generation in the game, only an upscaler' }
    $f
}

# ------------------------------------------------------------------ install state
# Marker file: line 1 "optiscaler" (all the first version wrote), then exe=, proxy=, input=, upscaler= and file=<sha256>|<name>
function Get-Install($dir) {
    $m = Join-Path $dir $Mark
    if (-not (Test-Any $m)) { return $null }
    $lines = @([IO.File]::ReadAllLines($m))
    $st = @{ Mode = "$($lines[0])".Trim(); Exe = $null; Proxy = 'dxgi.dll'; Input = $null; Upscaler = $null; Files = @{} }
    foreach ($l in $lines) {
        if ($l -match '^(exe|proxy|input|upscaler)=(.*)$') { $st[$Matches[1]] = $Matches[2] }
        elseif ($l -match '^file=([0-9A-F]{64})\|(.+)$') { $st.Files[$Matches[2]] = $Matches[1] }
    }
    if ($st.Files.Count -eq 0 -and $st.Mode -eq 'optiscaler') {    # installed by the first, vodka-only version
        $st.Exe = 'vodka.exe'
        $st.Files['dxgi.dll'] = $OptiSha
        foreach ($n in 'libxess_fg.dll', 'libxell.dll', 'D3D12_Optiscaler\D3D12Core.dll') { $st.Files[$n] = $DllSha[$n] }
    }
    $st
}

# Every file the pack can put in a game folder (relative names, as written to the marker)
$OurFiles = @($ProxyNames | Where-Object { $_ -like '*.dll' }) + 'libxess_fg.dll', 'libxell.dll', 'nvngx_dlss.dll',
    'D3D12_Optiscaler\D3D12Core.dll', "$Fsr4Dir\amd_fidelityfx_upscaler_dx12.dll"
# True if the file, or a folder between it and $dir, is a junction or symlink
function Test-Linked($dir, $rel) {
    $p = $dir
    foreach ($part in $rel.Split('\')) {
        $p = Join-Path $p $part
        $i = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
        if ($i -and ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $true }
    }
    $false
}

# Deletes only files that are still exactly what we installed. A game update may have replaced some.
function Remove-Ours($dir) {
    $st = Get-Install $dir
    if (-not $st) { return }
    foreach ($n in $st.Files.Keys) {
        # The marker is just a text file in the game folder (and this may run as admin): only delete names this
        # installer creates, and never through a junction or symlink
        if ($OurFiles -notcontains $n) { Write-Note "$n is not a pack file, left in place"; continue }
        $p = Join-Path $dir $n
        if (Test-Linked $dir $n) { Write-Note "$n is behind a link, left in place"; continue }
        if (-not (Test-Any $p)) { continue }
        if ((Get-Sha $p) -eq $st.Files[$n]) { Remove-Item -LiteralPath $p -Force }
        else { Write-Note "$n was changed since the install, left in place" }
    }
    if ($st.Mode -eq 'optiscaler') {
        foreach ($n in 'OptiScaler.ini', 'OptiScaler.log') {
            $p = Join-Path $dir $n
            if (Test-Any $p) { Remove-Item -LiteralPath $p -Force }
        }
    }
    foreach ($n in 'D3D12_Optiscaler', $Fsr4Dir) {
        $d = Join-Path $dir $n
        if ((Test-Any $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d -Force }
    }
    Remove-Item -LiteralPath (Join-Path $dir $Mark) -Force
}

# Undo the old "native" option, which patched vodka's xess\libxess_fg.dll
function Restore-NativeXess($dir) {
    $x = Join-Path $dir 'xess\libxess_fg.dll'
    if (Test-Any "$x.orig") {
        Move-Item -LiteralPath "$x.orig" -Destination $x -Force
        Write-Ok 'Restored original xess\libxess_fg.dll (old native option)'
    } elseif ((Test-Any $x) -and (Get-Sha $x) -eq $XfgPatchedSha) {
        Copy-Item -LiteralPath (Join-Path $Pack 'libxess_fg.dll') -Destination $x -Force
        Write-Ok "Replaced modded xess\libxess_fg.dll with Intel's original"
    }
}

# Moves an item to the backup folder. Never deletes: a second copy gets a number.
function Backup-Item($dir, $name) {
    $bk = Join-Path $dir $BackupDir
    if (-not (Test-Any $bk)) { [void](New-Item -ItemType Directory -Path $bk) }
    $to = Join-Path $bk $name
    for ($i = 2; Test-Any $to; $i++) { $to = Join-Path $bk "$name.$i" }
    Move-Item -LiteralPath (Join-Path $dir $name) -Destination $to
}

function Restore-Backup($dir) {
    $bk = Join-Path $dir $BackupDir
    if (-not (Test-Any $bk)) { return }
    foreach ($i in @(Get-ChildItem -LiteralPath $bk -Force)) {
        $to = Join-Path $dir $i.Name
        if ($i.Name -match '\.\d+$' -or (Test-Any $to)) { Write-Note "$($i.Name) stays in $BackupDir\ (a file is already there, or it is a second copy)"; continue }
        Move-Item -LiteralPath $i.FullName -Destination $to
    }
    if (-not (Get-ChildItem -LiteralPath $bk -Force)) { Remove-Item -LiteralPath $bk -Force }
}

# ------------------------------------------------------------------ steps
function Get-CleanPath($p) {
    $p = "$p".Trim().Trim('"').Trim()
    if ($p -match "^& '(.+)'$") { $p = $Matches[1].Replace("''", "'") }    # dragged into Windows Terminal
    if (-not $p) { return $null }
    try { $full = [IO.Path]::GetFullPath($p) } catch { return $null }
    if ($full.Length -gt 3) { $full = $full.TrimEnd('\') }
    $full
}

function Read-GameFolder {
    $parent = [IO.Path]::GetDirectoryName([IO.Path]::GetDirectoryName($PackSrc))
    $near = $false
    if ($parent) {
        foreach ($e in [IO.Directory]::GetFiles($parent, '*.exe')) {
            if ([IO.Path]::GetFileNameWithoutExtension($e) -notmatch $JunkName) { $near = $true; break }
        }
    }
    Write-Host ''
    Write-Host '  Drag the game or port folder onto this window, then press Enter.' -ForegroundColor White
    Write-Host '  The main folder is best. You can also drag the game exe itself.' -ForegroundColor DarkGray
    if ($near) { Write-Host "  Or just press Enter to use: $parent" -ForegroundColor DarkGray }
    $a = Get-CleanPath (Read-Host '  ')
    if (-not $a -and $near) { return $parent }
    $a
}

function Show-List($list) {
    Write-Host ''
    for ($i = 0; $i -lt $list.Count; $i++) {
        $c = $list[$i]
        Write-Host ('   [{0}] ' -f ($i + 1)) -NoNewline -ForegroundColor White
        Write-Host $c.Rel -NoNewline -ForegroundColor White
        $tags = @($c.Name, $c.Api, ('{0:N0} MB' -f [Math]::Max(1, $c.Size / 1MB)))
        if ($c.Launcher) { $tags += 'launcher' }
        if ($c.Backup) { $tags += 'backup copy' }
        Write-Host "   $($tags -join ', ')" -NoNewline -ForegroundColor DarkGray
        if ($i -eq 0) { Write-Host '   <- best match' -ForegroundColor Green } else { Write-Host '' }
    }
}

function Show-Game($c, $all) {
    Write-Host ''
    Write-Field 'Game / port' $c.Name 'Green'
    if ($c.Version) { Write-Field 'Version' $c.Version }
    if ($c.Company) { Write-Field 'Made by' $c.Company }
    Write-Field 'Game exe' $c.Rel
    Write-Field 'Installs to' $c.Dir
    Write-Field 'Graphics' $c.Api
    $others = @($all | Where-Object { $_.Path -ne $c.Path -and $_.Root -eq $c.Root -and $_.Score -lt $c.Score - 25 -and -not $_.Backup } | Select-Object -First 3)
    if ($others) { Write-Field 'Not used' (($others | ForEach-Object Rel) -join ', ') 'DarkGray' }
}

# Returns the chosen exe, or $null to pick another folder.
function Select-Game($all) {
    $top = $all[0]
    $rivals = @($all | Where-Object { $_.Score -ge $top.Score - 25 })
    if ($Auto) {
        if ($rivals.Count -gt 1) {
            Show-List $rivals
            Stop-Tool 'Several exes could be the game. Pass the full path of the right exe instead of the folder.'
        }
        Show-Game $top $all
        return $top
    }
    if ($rivals.Count -eq 1) {
        Show-Game $top $all
        switch (Read-Choice 'Is this the right game?  [Y] Yes   [L] Show all exes   [F] Other folder :' 'Y', 'L', 'F' 'Y') {
            'Y' { return $top }
            'F' { return $null }
        }
    } else {
        Write-Note "$($rivals.Count) exes could be the game. Pick the one that really runs it."
    }
    $shown = @($all | Select-Object -First 15)
    while ($true) {
        Show-List $shown
        if ($all.Count -gt $shown.Count) { Write-Dim "...and $($all.Count - $shown.Count) more. Drag the exe itself if yours is not listed." }
        $a = Read-Choice 'Number of the game exe, or [F] other folder :' (@(1..$shown.Count | ForEach-Object { "$_" }) + 'F') '1'
        if ($a -eq 'F') { return $null }
        $c = $shown[[int]$a - 1]
        Show-Game $c $all
        if ((Read-Choice 'Is this correct?  [Y] Yes   [N] Back to the list :' 'Y', 'N' 'Y') -eq 'Y') { return $c }
    }
}

function Wait-Closed($game, $scan) {
    $names = @($scan.Exes | Where-Object { Test-Under $_ $game.Root }) + $game.Path
    while ($true) {
        $run = @(Get-Process | Where-Object {
            $p = try { $_.Path } catch { $null }
            if ($p) { $names -contains $p } else { "$($_.ProcessName).exe" -eq $game.File }    # no path: runs as administrator
        })
        if (-not $run) { break }
        Write-Note "Still running: $((($run | ForEach-Object ProcessName) | Select-Object -Unique) -join ', '). Close the game and its launcher first."
        if ((Read-Choice '[R] Check again   [0] Exit :' 'R', '0' $(if ($Auto) { '0' } else { 'R' })) -eq '0') { Stop-Tool 'The game is running. Nothing was changed.' }
    }
    Write-Ok 'The game is not running'
}

function Show-Checks($game, $feat, $scan) {
    if (Test-Any "$env:SystemRoot\System32\nvapi64.dll") { Write-Ok "NVIDIA GPU detected: $((@(Get-Gpus) -match 'NVIDIA') -join ', ')" }
    elseif ($feat.Input -eq 'dlssg') { Write-Note 'No NVIDIA driver found. DLSS frame gen input needs an NVIDIA RTX GPU.' }
    else { Write-Note 'No NVIDIA driver found. This pack is made for NVIDIA RTX GPUs.' }

    $xess = foreach ($n in 'libxess.dll', 'libxess_fg.dll', 'libxell.dll') { if ($feat.Own[$n]) { "$n $(Get-DllVersion $feat.Own[$n])" } }
    if ($xess) { Write-Ok "The game has its own XeSS files: $($xess -join ', ')" }
    else { Write-Ok 'The game has no XeSS files, the pack brings what is needed' }
    if ($feat.Own['libxess_fg.dll']) { Write-Note 'It may offer XeSS Frame Generation itself. Leave that off, or frames are generated twice.' }

    if ($feat.Input) { Write-Ok "Frame gen source: $($InputText[$feat.Input]) - $($feat.Why)" }
    else { Write-Note 'No DLSS, FSR 3 or XeSS files found. XeSS frame gen has nothing to work with here.' }
    Write-Ok "Upscaler: $($UpscalerText[$feat.Upscaler]) (can use: $(($feat.Upscalers | ForEach-Object { $UpscalerText[$_] }) -join ', '))"
    # OptiScaler always runs Ray Reconstruction as DLSS and hides its upscaler list meanwhile
    if ($feat.Own['nvngx_dlssd.dll']) { Write-Note 'This game has DLSS Ray Reconstruction. While it is on, the upscaler stays on DLSS. Turn it off in the game to use FSR 4.1 or XeSS.' }
    if ($feat.OldStreamline) { Write-Note 'The game uses Streamline 1.x. Its DLSS frame gen cannot be used, it needs 2.x.' }
    if ($scan.AntiCheat) { Write-Note 'Anti-cheat files found. Injected DLLs can get you banned online. Offline use only.' }
    if ($game.Api -eq 'DirectX 12 + Vulkan') { Write-Note 'This exe has both DirectX 12 and Vulkan. XeSS frame gen only works while the game runs in DirectX 12.' }
    if ($game.Api -eq 'Vulkan') { Write-Note 'This exe looks Vulkan only. XeSS frame gen needs DirectX 12, so it will most likely not work.' }
}

function Read-FgInput($current) {
    $keys = 'dlssg', 'fsrfg', 'fsrfg30', 'upscaler'
    Write-Host ''
    for ($i = 0; $i -lt 4; $i++) { Write-Host "   [$($i + 1)] $($InputText[$keys[$i]])" }
    $d = [Math]::Max(0, [array]::IndexOf($keys, $current)) + 1
    $keys[[int](Read-Choice 'Frame gen source :' '1', '2', '3', '4' "$d") - 1]
}

function Read-Upscaler($feat) {
    Write-Host ''
    $i = 0; foreach ($u in $feat.Upscalers) { $i++; Write-Host "   [$i] $($UpscalerText[$u])" }
    $d = [Math]::Max(0, [array]::IndexOf($feat.Upscalers, $feat.Upscaler)) + 1
    $feat.Upscalers[[int](Read-Choice 'Upscaler :' @(1..$i | ForEach-Object { "$_" }) "$d") - 1]
}

# OptiScaler looks for nvngx_dlss.dll below its own folder, but skips "streamline". If it finds none, it
# switches DLSS off and hides it from its menu. Returns the DLL to copy next to OptiScaler: the game's own, or the one of this pack.
function Get-DlssToCopy($game, $feat) {
    $src = $feat.Own['nvngx_dlss.dll']
    if ($feat.Upscalers -notcontains 'dlss') { return $null }
    if (-not $src) { return (Join-Path $Pack $DlssFile) }
    if ((Test-Under $src $game.Dir) -and -not (Test-Under $src (Join-Path $game.Dir 'streamline'))) { return $null }
    $src
}

# OptiScaler turns its path into the Windows ANSI code page and fails to start when that is impossible
function Test-SafePath($p) { $e = [Text.Encoding]::Default; $e.GetString($e.GetBytes($p)) -eq $p }

# ------------------------------------------------------------------ install / uninstall
function Install-Pack($game, $feat, $scan) {
    Sync-PackFiles
    $dir = $game.Dir
    if ((Get-Sha (Join-Path $Pack 'dxgi.dll')) -ne $OptiSha) { Stop-Tool 'files\dxgi.dll is damaged or was changed. Extract the pack again.' }

    if (-not (Test-SafePath $dir)) {
        Stop-Tool "OptiScaler cannot start from this folder, its path has letters Windows cannot convert (for example Arabic). Rename the folder with English letters and try again: $dir"
    }

    $risks = @()
    if ($scan.AntiCheat) { $risks += 'anti-cheat' }
    if ($game.Api -eq 'Vulkan') { $risks += 'Vulkan only' }
    if (-not $feat.Input) { $risks += 'no frame gen source' }
    if ($scan.AntiCheat -and $Auto) { Stop-Tool 'Anti-cheat found. Run Install.bat without "install" to confirm this yourself.' }
    if ($risks -and (Read-Choice "Warnings above: $($risks -join ', '). Install anyway?  [1] Yes   [0] No :" '1', '0' $(if ($Auto) { '1' } else { '0' })) -eq '0') {
        Stop-Tool 'Cancelled. Nothing was changed.'
    }
    $fgInput = if ($feat.Input) { $feat.Input } else { 'upscaler' }

    Write-Section 'Checking for previous installs'
    try {
        $probe = Join-Path $dir ".xess-mfg-test-$PID"
        [IO.File]::WriteAllText($probe, ''); [IO.File]::Delete($probe)
    } catch { Stop-Tool "Cannot write to $dir. Run the installer as administrator." }

    # Look first, change nothing until the user agrees
    $state = Get-Install $dir
    $isOurs = { param($n) $state -and $state.Files.ContainsKey($n) -and (Get-Sha (Join-Path $dir $n)) -eq $state.Files[$n] }
    $move = [Collections.Generic.List[string]]::new()
    $keep = @()
    $proxy = 'dxgi.dll'
    foreach ($n in $ProxyNames) {
        $p = Join-Path $dir $n
        if (-not (Test-Any $p) -or (& $isOurs $n)) { continue }
        $prod = Get-Product $p
        if ($prod -match 'OptiScaler') { $move.Add($n); Write-Note "$n - an older OptiScaler" }
        elseif ($n -eq 'dxgi.dll') {
            $alt = $AltProxies | Where-Object { $game.Imports -contains $_ -and (-not (Test-Any (Join-Path $dir $_)) -or (& $isOurs $_)) } | Select-Object -First 1
            $what = if ($prod) { $prod } else { 'another mod' }
            Write-Note "dxgi.dll is already used by: $what"
            $useAlt = $false
            if ($alt) {
                $useAlt = (Read-Choice "[1] Keep it, install OptiScaler as $alt   [2] Move it to the backup :" '1', '2' '1') -eq '1'
            }
            if ($useAlt) { $proxy = $alt } else { $move.Add($n) }
        }
    }
    foreach ($n in $Leftovers) {
        $p = Join-Path $dir $n
        if (-not (Test-Any $p) -or (& $isOurs $n)) { continue }
        if ($state -and $n -in 'OptiScaler.ini', 'OptiScaler.log', 'D3D12_Optiscaler') { continue }
        if ($n -in 'libxess_fg.dll', 'libxell.dll' -and (Get-Sha $p) -eq (Get-Sha (Join-Path $Pack $n))) {
            $keep += $n; Write-Ok "$n - the game already has the same version, not touched"; continue
        }
        $move.Add($n)
        if ($n -in 'libxess_fg.dll', 'libxell.dll') { Write-Note "$n $(Get-DllVersion $p) - replaced by $(Get-DllVersion (Join-Path $Pack $n)) while installed" }
        else { Write-Note "$n - left from another mod" }
    }
    if ($move.Count) {
        Write-Dim "$($move.Count) item(s) will be moved to $BackupDir\ and can be put back when you uninstall."
        if ((Read-Choice '[1] Back up and continue   [0] Cancel :' '1', '0' '1') -eq '0') { Stop-Tool 'Cancelled. Nothing was changed.' }
    } else { Write-Ok 'Nothing in the way' }

    Write-Section 'Installing'
    try {
        Remove-Ours $dir
        Restore-NativeXess $dir
        foreach ($n in $move) { if (Test-Any (Join-Path $dir $n)) { Backup-Item $dir $n } }
        if ($move.Count) { Write-Ok "Backed up to $BackupDir\" }

        # What to copy: full source path -> name inside the game folder
        $copy = [ordered]@{ (Join-Path $Pack 'dxgi.dll') = $proxy }
        foreach ($n in 'libxess_fg.dll', 'libxell.dll', 'D3D12_Optiscaler\D3D12Core.dll') { if ($keep -notcontains $n) { $copy[(Join-Path $Pack $n)] = $n } }
        $copy[(Join-Path $Pack $Fsr4File)] = "$Fsr4Dir\amd_fidelityfx_upscaler_dx12.dll"
        $dlss = Get-DlssToCopy $game $feat
        if ($dlss) { $copy[$dlss] = 'nvngx_dlss.dll' }
        $lines = @('optiscaler', "exe=$($game.File)", "proxy=$proxy", "input=$fgInput", "upscaler=$($feat.Upscaler)")
        $sums = @{}
        # Pack files must match the pinned hash (the cache could have changed since it was checked);
        # only the game's own DLSS file is hashed as it is.
        $packRoot = [IO.Path]::GetFullPath($Pack)
        foreach ($src in $copy.Keys) {
            $full = [IO.Path]::GetFullPath($src)
            if (Test-Under $full $packRoot) {
                $rel = $full.Substring($packRoot.TrimEnd('\').Length + 1)
                if (-not $DllSha.Contains($rel)) { throw "$rel is not a known pack file" }
                $sums[$src] = $DllSha[$rel]
            } else { $sums[$src] = Get-Sha $src }
            $lines += "file=$($sums[$src])|$($copy[$src])"
        }
        # Marker first, so a half finished copy can be undone
        [IO.File]::WriteAllLines((Join-Path $dir $Mark), [string[]]$lines)
        foreach ($n in 'D3D12_Optiscaler', $Fsr4Dir) { [void](New-Item -ItemType Directory -Path (Join-Path $dir $n) -Force) }
        foreach ($src in $copy.Keys) {
            $to = Join-Path $dir $copy[$src]
            Copy-Item -LiteralPath $src -Destination $to -Force
            if ((Get-Sha $to) -ne $sums[$src]) {
                Remove-Item -LiteralPath $to -Force -ErrorAction SilentlyContinue
                throw "$($copy[$src]) does not match the pack, run the installer again to download it fresh"
            }
        }
        $ini = [IO.File]::ReadAllText((Join-Path $Pack 'OptiScaler.ini'))
        foreach ($kv in @('FGInput', $fgInput), @('TargetProcessName', $game.File), @('InterpolationCount', $FgCount),
                         @('Dx12Upscaler', $feat.Upscaler), @('FfxDx12SRPath', (Join-Path $dir $Fsr4Dir))) {
            $rx = [regex]"(?m)^$($kv[0])=[^\r\n]*"
            if ($rx.Matches($ini).Count -ne 1) { throw "files\OptiScaler.ini has no single $($kv[0]) line" }
            $ini = $rx.Replace($ini, "$($kv[0])=$($kv[1])".Replace('$', '$$'))
        }
        [IO.File]::WriteAllText((Join-Path $dir 'OptiScaler.ini'), $ini, [Text.UTF8Encoding]::new($false))
    } catch {
        $why = $_.Exception.Message
        try { Remove-Ours $dir; Restore-Backup $dir } catch { Write-Bad "Could not undo everything: $($_.Exception.Message)" }
        Stop-Tool "Install failed and was undone: $why. Close the game, check antivirus, or run as administrator."
    }
    Write-Ok "$proxy - modded OptiScaler, verified"
    Write-Ok "OptiScaler.ini - XeSS FG $($FgCount + 1)x, only loads into $($game.File)"
    Write-Ok 'libxess_fg.dll, libxell.dll, D3D12_Optiscaler\'
    Write-Ok "Upscaler: $($UpscalerText[$feat.Upscaler]). FSR 4.1 is installed too, for the Insert menu"
    if ($dlss -and (Test-Under $dlss $Pack)) { Write-Ok "nvngx_dlss.dll $(Get-DllVersion $dlss) - from this pack, the game has none" }
    elseif ($dlss) { Write-Ok "nvngx_dlss.dll - copied from the game's $([IO.Path]::GetFileName([IO.Path]::GetDirectoryName($dlss))) folder, so OptiScaler offers DLSS" }

    Write-Host ''
    Write-Host '  Done.' -ForegroundColor Green -NoNewline
    Write-Host ' Now in the game or its launcher:'
    $known = $KnownGames[$game.File.ToLowerInvariant()]
    $tips = if ($known) { $known.Tips } else {
        switch ($fgInput) {
            'dlssg'    { 'Use DirectX 12 if the game lets you choose', 'Upscaler = DLSS', 'Frame generation = DLSS, 2x or higher (it only needs to be on)' }
            'upscaler' { 'Use DirectX 12 if the game lets you choose', 'Turn on DLSS, XeSS or FSR upscaling', 'If the HUD flickers, press Insert and turn on HUDFix' }
            default    { 'Use DirectX 12 if the game lets you choose', 'Turn on FSR frame generation' }
        }
        'Restart the game'
    }
    if ($feat.Own['nvngx_dlssd.dll'] -and $feat.Upscaler -ne 'dlss') {
        $tips = @("Turn Ray Reconstruction OFF, or $($UpscalerText[$feat.Upscaler]) will not be used") + $tips
    }
    $i = 0; foreach ($t in $tips) { $i++; Write-Host "    $i. $t" }
    Write-Dim 'In game press Insert for the OptiScaler menu. XeFG interpolation count: 1=2x 2=3x 3=4x.'
    Write-Dim 'Start the game the way you always do, launchers are not affected.'
}

function Uninstall-Pack($dir) {
    Write-Section 'Uninstalling'
    $had = [bool](Get-Install $dir)
    Remove-Ours $dir
    if ($had) { Write-Ok 'Removed OptiScaler XeSS MFG' } else { Write-Ok 'This pack was not installed here' }
    Restore-NativeXess $dir
    $bk = Join-Path $dir $BackupDir
    if (Test-Any $bk) {
        Write-Host ''
        Write-Host '  Backed-up files from before the install:'
        foreach ($i in Get-ChildItem -LiteralPath $bk -Force) { Write-Host "    - $($i.Name)" }
        if ((Read-Choice "[1] Put them back   [0] Keep them in $BackupDir\ :" '1', '0' '1') -eq '1') {
            Restore-Backup $dir
            Write-Ok 'Restored your previous files'
        }
    }
    Write-Host ''
    Write-Host '  Done.' -ForegroundColor Green
}

# ------------------------------------------------------------------ opening a folder or exe
function Get-Target($path) {
    $t = @{ Root = $path; Exe = $null; Only = $null }
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        if ([IO.Path]::GetExtension($path) -ne '.exe') { Stop-Tool 'That file is not an exe.' }
        $t.Exe = $path; $t.Root = [IO.Path]::GetDirectoryName($path)
    }
    # Inner folder of an Unreal game: its Streamline / XeSS files live higher up
    if ($t.Root -match '\\Binaries\\Win(64|GDK)$') {
        for ($up = $t.Root; $up; $up = [IO.Path]::GetDirectoryName($up)) {
            if (Test-Any (Join-Path $up 'Engine\Binaries')) {
                if (-not $t.Exe) { $t.Only = $t.Root }
                $t.Root = $up; break
            }
        }
    }
    $t
}

# Exes that could be the game, best match first
function Get-Games($target, $scan) {
    if ($target.Exe) {
        $c = Get-Candidate $target.Exe $scan
        if (-not $c.Valid -or -not $c.X64) { Stop-Tool 'That exe is not 64-bit. OptiScaler only works with 64-bit games.' }
        return $c
    }
    $cands = @(foreach ($e in $scan.Exes) { try { Get-Candidate $e $scan } catch { } })
    if ($target.Only) { $inner = @($cands | Where-Object { $_.Dir -eq $target.Only }); if ($inner) { $cands = $inner } }
    $ok = @($cands | Where-Object { $_.Valid -and $_.X64 })
    $all = @($ok | Where-Object { -not $_.Junk })
    if (-not $all) { $all = $ok }
    if (-not $all) {
        if ($cands) { Stop-Tool 'Only 32-bit exes found. OptiScaler only works with 64-bit games.' }
        Stop-Tool 'No exe found in that folder.'
    }
    $all | Sort-Object @{ e = 'Score'; Descending = $true }, @{ e = 'Size'; Descending = $true }
}

# ------------------------------------------------------------------ main
function Invoke-Main {
    Write-Host ''
    Write-Host '  ==============================================================' -ForegroundColor Cyan
    Write-Host '     XeSS MFG' -NoNewline; Write-Host '   OptiScaler XeSS Frame Generation up to 4x' -ForegroundColor DarkGray
    Write-Host '     For PC ports and normal games. By TechnoAfandi' -ForegroundColor DarkGray
    Write-Host '  ==============================================================' -ForegroundColor Cyan

    if ($Auto -and $Action -notin 'install', 'uninstall') { Stop-Tool "Unknown action '$Action'. Use install or uninstall." }

    $given = Get-CleanPath $env:XMFG_PATH
    if ($Auto -and -not $given) { Stop-Tool 'No game folder given.' }
    $game = $null
    for ($try = 0; -not $game; $try++) {
        if ($try -ge 10) { Stop-Tool 'No game chosen.' }
        $path = if ($given) { $given } else { Read-GameFolder }
        $given = $null
        if (-not $path -or -not (Test-Any $path)) {
            if ($Auto) { Stop-Tool "Not found: $path" }
            Write-Bad "Folder not found: $path"; continue
        }
        try {
            $target = Get-Target $path
            Write-Section 'Searching for the game'
            Write-Dim $target.Root
            $scan = Get-Scan $target.Root
            if ($scan.Truncated) { Write-Note 'Very large folder, only part of it was searched. Drag the game folder itself for a better result.' }

            # Uninstall needs no guessing when there is exactly one install
            if ($Action -eq 'uninstall' -and -not $target.Exe -and $scan.Marks.Count -eq 1) {
                $fake = [pscustomobject]@{ Root = $scan.Marks[0]; Path = ''; File = (Get-Install $scan.Marks[0]).Exe }
                Write-Ok "Found the install in $($scan.Marks[0])"
                Wait-Closed $fake $scan
                Uninstall-Pack $scan.Marks[0]
                return
            }
            $all = @(Get-Games $target $scan)
        } catch [System.OperationCanceledException] {
            if ($Auto) { throw }
            Write-Bad $_.Exception.Message; continue
        }
        if (-not $target.Exe) { Write-Ok "$($scan.Exes.Count) exe(s) found, $($all.Count) could be the game" }
        $game = Select-Game $all
    }

    Write-Section 'Checking the game'
    Wait-Closed $game $scan
    $feat = Get-Features $game $scan
    Show-Checks $game $feat $scan

    if ($Action -eq 'install') { Install-Pack $game $feat $scan; return }
    if ($Action -eq 'uninstall') { Uninstall-Pack $game.Dir; return }

    while ($true) {
        $st = Get-Install $game.Dir
        Write-Host ''
        if ($st) { Write-Host "  Status: installed for $($st.Exe)" -ForegroundColor Green } else { Write-Host '  Status: not installed' -ForegroundColor Yellow }
        Write-Host ''
        Write-Host '   [1] Install / reinstall     OptiScaler XeSS MFG, up to 4x'
        Write-Host '   [2] Uninstall               remove it and restore your files'
        Write-Host "   [3] Change frame gen source now: $(if ($feat.Input) { $feat.Input } else { 'none found' })"
        Write-Host "   [4] Change upscaler         now: $($UpscalerText[$feat.Upscaler])"
        Write-Host '   [0] Exit'
        switch (Read-Choice 'Select :' '1', '2', '3', '4', '0' '0') {
            '1' { Install-Pack $game $feat $scan; return }
            '2' { Uninstall-Pack $game.Dir; return }
            '3' { $feat.Input = Read-FgInput $feat.Input }
            '4' { $feat.Upscaler = Read-Upscaler $feat }
            '0' { return }
        }
    }
}

# The window versions (gui.ps1, bridge.ps1) load this file for its functions only
if ($env:XMFG_LIB) { return }

$oldEncoding = [Console]::OutputEncoding
$code = 0
try {
    try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch { }
    Invoke-Main
} catch [System.OperationCanceledException] {
    Write-Host ''; Write-Bad $_.Exception.Message; $code = 1
} catch {
    Write-Host ''; Write-Bad "$($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))"; $code = 1
} finally {
    try { [Console]::OutputEncoding = $oldEncoding } catch { }
}
exit $code
