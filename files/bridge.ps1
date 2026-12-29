# XeSS MFG installer, engine side of the Electron app - By Techno Afandi
# Reads one JSON request per line on stdin and writes one JSON message per line on stdout.
# All install logic lives in installer.ps1. Keep this file plain ASCII.

$Utf8 = [Text.UTF8Encoding]::new($false)
$StdIn  = [IO.StreamReader]::new([Console]::OpenStandardInput(), $Utf8)
$StdOut = [IO.StreamWriter]::new([Console]::OpenStandardOutput(), $Utf8)
$StdOut.AutoFlush = $true
function Send($message) { $StdOut.WriteLine((ConvertTo-Json $message -Compress -Depth 6)) }

$env:XMFG_LIB = '1'; $env:XMFG_ACTION = ''
try { . (Join-Path $PSScriptRoot 'installer.ps1') }
catch { Send @{ t = 'fatal'; text = $_.Exception.Message }; exit 1 }

# ------------------------------------------------------------------ console output of installer.ps1 as messages
$Notes = [Collections.Generic.List[string]]::new()
$HostLine = ''
function Send-Log($kind, $text) { Send @{ t = 'log'; kind = $kind; text = "$text" } }
function Write-Ok($t)      { Send-Log 'ok' $t }
function Write-Note($t)    { $Notes.Add($t); Send-Log 'warn' $t }
function Write-Bad($t)     { Send-Log 'bad' $t }
function Write-Dim($t)     { Send-Log 'info' $t }
function Write-Section($t) { $Notes.Clear(); Send-Log 'section' $t }
function Show-Download($done, $total, $speed, [switch]$Final) {
    Send @{ t = 'progress'; done = [long]$done; total = [long]$total; speed = [long]$speed; final = [bool]$Final }
}
function Write-Host {
    param([Parameter(Position = 0)]$Object = '', $ForegroundColor, [switch]$NoNewline)
    $script:HostLine += "$Object"
    if ($NoNewline) { return }
    $line = $script:HostLine.Trim(); $script:HostLine = ''
    if ($line -match '^\d+\. (.+)$') { Send-Log 'step' $Matches[1] } elseif ($line) { Send-Log 'info' $line }
}
function Read-Choice($prompt, [string[]]$valid, $default) {
    $p = Split-Prompt $prompt
    Send @{ t = 'ask'; question = $p.Question; options = @($p.Options); default = "$default"; notes = @($Notes) }
    $line = $StdIn.ReadLine()
    if ($null -eq $line) { Stop-Tool 'The window was closed.' }
    $a = "$((ConvertFrom-Json $line).answer)"
    if ($valid -contains $a) { return $a }
    if ($valid -contains '0') { return '0' }
    Stop-Tool 'Cancelled. Nothing was changed.'
}

# ------------------------------------------------------------------ requests
$Scan = $null; $Games = @(); $Game = $null; $Feat = $null

function Get-GameState {
    $st = Get-Install $Game.Dir
    $frames = 4
    $installed = $null
    $ini = Join-Path $Game.Dir 'OptiScaler.ini'
    if ($st -and (Test-Any $ini) -and [IO.File]::ReadAllText($ini) -match '(?m)^InterpolationCount=([123])\s*$') { $frames = [int]$Matches[1] + 1 }
    if ($st) { $installed = @{ exe = $st.Exe; input = $st.Input; upscaler = $st.Upscaler; frames = $frames } }
    @{
        index = [array]::IndexOf($Games, $Game)
        name = $Game.Name; version = $Game.Version; company = $Game.Company; file = $Game.File; dir = $Game.Dir; api = $Game.Api
        input = $Feat.Input; inputFound = $Feat.Input
        upscaler = $Feat.Upscaler; upscalers = @($Feat.Upscalers)
        rayReconstruction = [bool]$Feat.Own['nvngx_dlssd.dll']
        installed = $installed
        canUninstall = [bool]($st -or (Test-Any (Join-Path $Game.Dir $BackupDir)))
    }
}
function Select-Exe($i) {
    if ($i -lt 0 -or $i -ge $Games.Count) { Stop-Tool 'That exe is not in the list.' }
    $script:Game = $Games[$i]
    $script:Feat = Get-Features $Game $Scan
    Show-Checks $Game $Feat $Scan
    Get-GameState
}
function Open-Path($raw) {
    $script:Game = $null; $script:Feat = $null; $script:Games = @()
    $path = Get-CleanPath $raw
    if (-not $path -or -not (Test-Any $path)) { Stop-Tool "Folder not found: $raw" }
    $target = Get-Target $path
    $script:Scan = Get-Scan $target.Root
    $script:Games = @(Get-Games $target $Scan)
    if ($Scan.Truncated) { Write-Note 'Very large folder, only part of it was searched. Choose the game folder itself for a better result.' }
    $rivals = @($Games | Where-Object { $_.Score -ge $Games[0].Score - 25 }).Count
    $first = $null
    if ($rivals -eq 1) { $first = Select-Exe 0 }
    @{
        path = $path; rivals = $rivals
        games = @($Games | ForEach-Object { @{ rel = $_.Rel; name = $_.Name; api = $_.Api; mb = [int][Math]::Max(1, $_.Size / 1MB); launcher = $_.Launcher; backup = $_.Backup } })
        game = $first
    }
}
function Install-Game($r) {
    if (-not $Game) { Stop-Tool 'Choose a game first.' }
    if ($r.input) { if (-not $InputText.ContainsKey("$($r.input)")) { Stop-Tool 'Unknown frame source.' }; $Feat.Input = "$($r.input)" }
    if ($Feat.Upscalers -notcontains "$($r.upscaler)") { Stop-Tool 'That upscaler cannot be used with this game.' }
    $Feat.Upscaler = "$($r.upscaler)"
    if ([int]$r.frames -notin 2, 3, 4) { Stop-Tool 'Choose 2x, 3x or 4x.' }
    $script:FgCount = [int]$r.frames - 1
    Write-Section 'Before installing'
    Wait-Closed $Game $Scan
    if ($Scan.AntiCheat) { Write-Note 'Anti-cheat files found. Injected DLLs can get you banned online.' }
    if ($Game.Api -eq 'Vulkan') { Write-Note 'This exe looks Vulkan only. XeSS frame gen needs DirectX 12.' }
    if (-not $Feat.Input) { Write-Note 'No DLSS, FSR 3 or XeSS files found in this game.' }
    Install-Pack $Game $Feat $Scan | Out-Null
    if (-not $Scan.Marks.Contains($Game.Dir)) { $Scan.Marks.Add($Game.Dir) }
    Get-GameState
}
function Uninstall-Game {
    if (-not $Game) { Stop-Tool 'Choose a game first.' }
    Wait-Closed $Game $Scan
    Uninstall-Pack $Game.Dir | Out-Null
    [void]$Scan.Marks.Remove($Game.Dir)
    Get-GameState
}

Send @{ t = 'ready' }
while ($null -ne ($line = $StdIn.ReadLine())) {
    if (-not $line.Trim()) { continue }
    $Notes.Clear(); $HostLine = ''
    try {
        $r = ConvertFrom-Json $line
        $data = switch ("$($r.cmd)") {
            'open'      { Open-Path "$($r.path)" }
            'select'    { Select-Exe ([int]$r.index) }
            'install'   { Install-Game $r }
            'uninstall' { Uninstall-Game }
            default     { Stop-Tool "Unknown request: $($r.cmd)" }
        }
        Send @{ t = 'done'; ok = $true; data = $data }
    } catch [System.OperationCanceledException] {
        Send @{ t = 'done'; ok = $false; error = $_.Exception.Message }
    } catch {
        Send @{ t = 'done'; ok = $false; error = "$($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))" }
    }
}
