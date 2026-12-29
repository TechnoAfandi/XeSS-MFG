# XeSS MFG installer, window version - By Techno Afandi
# All install logic lives in installer.ps1. This file only draws the window and replaces its console output.
# Keep this file plain ASCII: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

try {
    $env:XMFG_LIB = '1'; $env:XMFG_ACTION = ''
    . (Join-Path $PSScriptRoot 'installer.ps1')
} catch {
    [void][Windows.MessageBox]::Show("files\installer.ps1 could not be loaded. Extract the whole pack.`n`n$($_.Exception.Message)", 'XeSS MFG')
    exit 1
} finally { $env:XMFG_LIB = $null }

# ------------------------------------------------------------------ look
$Styles = @'
<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <SolidColorBrush x:Key="Ink" Color="#241763"/>
  <SolidColorBrush x:Key="Panel" Color="#33238A"/>
  <SolidColorBrush x:Key="Line" Color="#6A58CF"/>
  <SolidColorBrush x:Key="Soft" Color="#CFC7FF"/>
  <SolidColorBrush x:Key="Coral" Color="#FF6B7D"/>
  <SolidColorBrush x:Key="Sun" Color="#FFC145"/>
  <SolidColorBrush x:Key="Mint" Color="#35E3AC"/>
  <Style x:Key="Focus">
    <Setter Property="Control.Template"><Setter.Value><ControlTemplate>
      <Rectangle Margin="-4" StrokeThickness="2" Stroke="White" RadiusX="9" RadiusY="9"/>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="Button">
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="Background" Value="Transparent"/>
    <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
    <Setter Property="BorderThickness" Value="2"/>
    <Setter Property="Padding" Value="18,9"/>
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="FontWeight" Value="SemiBold"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
      <Border x:Name="b" CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
        <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="White"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Main" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
    <Setter Property="Background" Value="{StaticResource Mint}"/>
    <Setter Property="BorderBrush" Value="{StaticResource Mint}"/>
    <Setter Property="Foreground" Value="{StaticResource Ink}"/>
  </Style>
  <Style TargetType="RadioButton">
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="FontSize" Value="13"/>
    <Setter Property="Margin" Value="0,0,8,0"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
      <Border x:Name="b" CornerRadius="6" BorderThickness="2" BorderBrush="{StaticResource Line}" Background="Transparent" Padding="11,6"><ContentPresenter/></Border>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="White"/></Trigger>
        <Trigger Property="IsChecked" Value="True">
          <Setter TargetName="b" Property="Background" Value="{StaticResource Sun}"/>
          <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Sun}"/>
          <Setter Property="Foreground" Value="{StaticResource Ink}"/>
        </Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="ListBoxItem">
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
    <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem">
      <Border x:Name="b" Background="Transparent" BorderThickness="4,0,0,0" BorderBrush="Transparent" Padding="10,6"><ContentPresenter/></Border>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Line}"/></Trigger>
        <Trigger Property="IsSelected" Value="True">
          <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Mint}"/>
          <Setter TargetName="b" Property="Background" Value="#4A38AB"/>
        </Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="White"/></Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
</ResourceDictionary>
'@

$MainXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="XeSS MFG by Techno Afandi" Width="960" Height="750" MinWidth="880" MinHeight="680"
        WindowStartupLocation="CenterScreen" Background="#241763" FontFamily="Segoe UI" FontSize="14" Foreground="White"
        AllowDrop="True" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Grid Margin="28,22,28,18">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel VerticalAlignment="Center">
        <TextBlock Text="XeSS MFG" FontFamily="Bahnschrift, Segoe UI" FontWeight="Bold" FontSize="46"/>
        <TextBlock Text="Intel frame generation for PC ports and games" Foreground="{DynamicResource Soft}" FontSize="15"/>
      </StackPanel>
      <StackPanel Grid.Column="1">
        <StackPanel Orientation="Horizontal">
          <Border Width="92" Height="54" CornerRadius="4" Background="White">
            <TextBlock Text="Real" Foreground="{DynamicResource Ink}" FontFamily="Bahnschrift, Segoe UI" FontSize="18" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <Button x:Name="F2" Content="2x" Width="92" Height="54" Margin="8,0,0,0" Padding="0" FontFamily="Bahnschrift, Segoe UI" FontSize="20"/>
          <Button x:Name="F3" Content="3x" Width="92" Height="54" Margin="8,0,0,0" Padding="0" FontFamily="Bahnschrift, Segoe UI" FontSize="20"/>
          <Button x:Name="F4" Content="4x" Width="92" Height="54" Margin="8,0,0,0" Padding="0" FontFamily="Bahnschrift, Segoe UI" FontSize="20"/>
        </StackPanel>
        <TextBlock x:Name="FrameText" Foreground="{DynamicResource Soft}" FontSize="13" Margin="0,8,0,0" HorizontalAlignment="Right"/>
      </StackPanel>
    </Grid>

    <Grid Grid.Row="1" Margin="0,22,0,18">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <Border Background="White" CornerRadius="6" Height="42">
        <Grid>
          <TextBlock x:Name="PathHint" Text="Drop the game folder or exe anywhere here, or paste its path" Foreground="#6B6296" Margin="14,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
          <TextBox x:Name="PathBox" AutomationProperties.Name="Game folder or exe path" Background="Transparent" BorderThickness="0" Foreground="#241763" Margin="10,0" VerticalContentAlignment="Center"/>
        </Grid>
      </Border>
      <Button x:Name="PickFolder" Grid.Column="1" Content="Choose folder" Margin="10,0,0,0"/>
      <Button x:Name="PickExe" Grid.Column="2" Content="Choose exe" Margin="10,0,0,0"/>
    </Grid>

    <Grid Grid.Row="2">
      <Grid.ColumnDefinitions><ColumnDefinition Width="11*"/><ColumnDefinition Width="24"/><ColumnDefinition Width="10*"/></Grid.ColumnDefinitions>
      <Grid>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock x:Name="GameName" Text="No game chosen yet" FontFamily="Bahnschrift, Segoe UI" FontSize="26" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
        <TextBlock x:Name="GameInfo" Grid.Row="1" Text="Choose the main game folder. The real game exe is found for you." Foreground="{DynamicResource Soft}" TextWrapping="Wrap" Margin="0,2,0,12"/>
        <ListBox x:Name="ExeList" AutomationProperties.Name="Game exes" Grid.Row="2" Background="{DynamicResource Panel}" BorderThickness="0" Padding="0,6" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
        <StackPanel Grid.Row="3" Margin="0,14,0,0">
          <TextBlock Text="Upscale with" Foreground="{DynamicResource Soft}" Margin="0,0,0,7"/>
          <StackPanel x:Name="Upscalers" Orientation="Horizontal" IsEnabled="False" Margin="0,0,0,14">
            <RadioButton Tag="dlss" Content="DLSS" GroupName="up"/>
            <RadioButton Tag="fsr31" Content="FSR 4.1" GroupName="up" ToolTip="Works on all recent GPUs, not just AMD"/>
            <RadioButton Tag="xess" Content="XeSS" GroupName="up"/>
          </StackPanel>
          <TextBlock Text="Make frames from the game's" Foreground="{DynamicResource Soft}" Margin="0,0,0,7"/>
          <StackPanel x:Name="Sources" Orientation="Horizontal" IsEnabled="False">
            <RadioButton Tag="dlssg" Content="DLSS frame gen"/>
            <RadioButton Tag="fsrfg" Content="FSR 3.1"/>
            <RadioButton Tag="fsrfg30" Content="FSR 3.0"/>
            <RadioButton Tag="upscaler" Content="Upscaler only"/>
          </StackPanel>
        </StackPanel>
      </Grid>
      <ScrollViewer x:Name="LogScroll" Grid.Column="2" VerticalScrollBarVisibility="Auto" Background="{DynamicResource Panel}" Padding="16,10" Focusable="False">
        <StackPanel x:Name="Log"/>
      </ScrollViewer>
    </Grid>

    <StackPanel Grid.Row="3" Orientation="Horizontal" Margin="0,20,0,0">
      <Button x:Name="Install" Content="Install 4x" MinWidth="170" FontSize="16" IsEnabled="False"/>
      <Button x:Name="Uninstall" Content="Uninstall" Margin="12,0,0,0" FontSize="16" IsEnabled="False"/>
      <TextBlock x:Name="Status" VerticalAlignment="Center" Margin="18,0,0,0" FontWeight="SemiBold"/>
    </StackPanel>

    <TextBlock Grid.Row="4" Margin="0,18,0,0" FontFamily="Bahnschrift, Segoe UI" FontSize="15" Foreground="{DynamicResource Sun}" Text="Made by Techno Afandi"/>
  </Grid>
</Window>
'@

$AskXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="XeSS MFG" Width="560" SizeToContent="Height" MaxHeight="640" ResizeMode="NoResize" WindowStartupLocation="CenterOwner"
        ShowInTaskbar="False" Background="#33238A" FontFamily="Segoe UI" FontSize="14" Foreground="White">
  <DockPanel Margin="24,20">
    <StackPanel x:Name="Buttons" DockPanel.Dock="Bottom" Margin="0,18,0,0"/>
    <TextBlock x:Name="Question" DockPanel.Dock="Top" FontFamily="Bahnschrift, Segoe UI" FontSize="20" TextWrapping="Wrap" Margin="0,0,0,8"/>
    <ScrollViewer VerticalScrollBarVisibility="Auto"><TextBlock x:Name="Detail" TextWrapping="Wrap" Foreground="#CFC7FF"/></ScrollViewer>
  </DockPanel>
</Window>
'@

function New-Window($xaml) {
    $w = [Windows.Markup.XamlReader]::Parse($xaml)
    $w.Resources.MergedDictionaries.Add([Windows.Markup.XamlReader]::Parse($Styles))
    $w
}

$Win = New-Window $MainXaml
$Ui = @{}
foreach ($n in 'F2','F3','F4','FrameText','PathHint','PathBox','PickFolder','PickExe','GameName','GameInfo','ExeList','Sources','Upscalers','LogScroll','Log','Install','Uninstall','Status') { $Ui[$n] = $Win.FindName($n) }
$Ui.Install.Style = $Win.FindResource('Main')

# ------------------------------------------------------------------ console output of installer.ps1, shown in the window
$Notes = [Collections.Generic.List[string]]::new()    # since the last section, shown with a question
$HostLine = ''

function Update-Screen { $Win.Dispatcher.Invoke([Action] { }, [Windows.Threading.DispatcherPriority]::Background) }

function Add-Log($text, $color, [switch]$Head) {
    $row = [Windows.Controls.DockPanel]::new()
    $row.Margin = if ($Head) { '0,10,0,4' } else { '0,3,0,3' }
    if (-not $Head) {
        $dot = [Windows.Shapes.Rectangle]::new()
        $dot.Width = 8; $dot.Height = 8; $dot.Margin = '0,6,10,0'; $dot.VerticalAlignment = 'Top'
        if ($color) { $dot.Fill = $Win.FindResource($color) }
        $row.Children.Add($dot) | Out-Null
    }
    $t = [Windows.Controls.TextBlock]::new()
    $t.Text = $text; $t.TextWrapping = 'Wrap'
    if ($Head) { $t.FontSize = 17; $t.FontFamily = 'Bahnschrift, Segoe UI' }
    elseif (-not $color) { $t.Foreground = $Win.FindResource('Soft') }
    $row.Children.Add($t) | Out-Null
    $Ui.Log.Children.Add($row) | Out-Null
    $Ui.LogScroll.ScrollToEnd()
    Update-Screen
}
function Write-Ok($t)      { Add-Log $t 'Mint' }
function Write-Note($t)    { $Notes.Add($t); Add-Log $t 'Sun' }
function Write-Bad($t)     { Add-Log $t 'Coral' }
function Write-Dim($t)     { Add-Log $t }
function Write-Section($t) { $Notes.Clear(); Add-Log $t -Head }
$DlBar = $null
function Show-Download($done, $total, $speed, [switch]$Final) {
    if (-not $script:DlBar) {
        $row = [Windows.Controls.StackPanel]::new(); $row.Margin = '18,4,0,6'
        $pb = [Windows.Controls.ProgressBar]::new()
        $pb.Height = 10; $pb.Maximum = 100; $pb.BorderThickness = 0
        $pb.Foreground = $Win.FindResource('Sun'); $pb.Background = $Win.FindResource('Ink')
        $tx = [Windows.Controls.TextBlock]::new(); $tx.Margin = '0,5,0,0'; $tx.Foreground = $Win.FindResource('Soft')
        $row.Children.Add($pb) | Out-Null; $row.Children.Add($tx) | Out-Null
        $Ui.Log.Children.Add($row) | Out-Null
        $script:DlBar = @{ Bar = $pb; Text = $tx }
    }
    $pct = if ($total -gt 0) { [int][Math]::Floor(100 * $done / $total) } else { 0 }
    $DlBar.Bar.Value = $pct
    $DlBar.Text.Text = '{0}%    {1:N1} of {2:N1} MB    {3:N1} MB/s' -f $pct, ($done / 1MB), ($total / 1MB), ($speed / 1MB)
    if ($Final) { $DlBar.Bar.Foreground = $Win.FindResource('Mint'); $script:DlBar = $null }
    $Ui.LogScroll.ScrollToEnd()
    Update-Screen
}
function Write-Host {
    param([Parameter(Position = 0)]$Object = '', $ForegroundColor, [switch]$NoNewline)
    $script:HostLine += "$Object"
    if ($NoNewline) { return }
    $line = $script:HostLine.Trim(); $script:HostLine = ''
    if ($line) { Add-Log $line }
}

# Turns the prompts of installer.ps1 into a dialog with real buttons
function New-Ask($prompt, $default) {
    $p = Split-Prompt $prompt
    $w = New-Window $AskXaml
    if ($Win.IsVisible) { $w.Owner = $Win }
    $w.FindName('Question').Text = if ($p.Question) { $p.Question } else { 'What should happen?' }
    $w.FindName('Detail').Text = $Notes -join "`n"
    foreach ($o in $p.Options) {
        $b = [Windows.Controls.Button]::new()
        $b.Content = $o.Text; $b.Tag = $o.Key; $b.Margin = '0,8,0,0'
        if ($o.Key -eq $default) { $b.Style = $w.FindResource('Main'); $b.IsDefault = $true }
        if ($o.Key -eq '0') { $b.IsCancel = $true }
        $b.Add_Click({ $w = [Windows.Window]::GetWindow($this); $w.Tag = $this.Tag; $w.Close() })
        $w.FindName('Buttons').Children.Add($b) | Out-Null
    }
    $w
}
function Read-Choice($prompt, [string[]]$valid, $default) {
    $w = New-Ask $prompt $default
    [void]$w.ShowDialog()
    if ($w.Tag) { return $w.Tag }
    if ($valid -contains '0') { return '0' }
    Stop-Tool 'Cancelled. Nothing was changed.'
}

# ------------------------------------------------------------------ actions
$Scan = $null; $Games = @(); $Game = $null; $Feat = $null; $Busy = $false

function Set-Status($text, $color = 'Mint') { $Ui.Status.Text = $text; $Ui.Status.Foreground = $Win.FindResource($color) }

function Set-Frames($times) {
    $script:FgCount = $times - 1
    $colors = @{ 2 = 'Coral'; 3 = 'Sun'; 4 = 'Mint' }
    foreach ($i in 2, 3, 4) {
        $b = $Ui["F$i"]; $on = $i -le $times
        $b.Background = if ($on) { $Win.FindResource($colors[$i]) } else { [Windows.Media.Brushes]::Transparent }
        $b.BorderBrush = $Win.FindResource($(if ($on) { $colors[$i] } else { 'Line' }))
        $b.Foreground = if ($on) { $Win.FindResource('Ink') } else { [Windows.Media.Brushes]::White }
    }
    $Ui.FrameText.Text = "$times" + "x: $($times - 1) generated frame$(if ($times -gt 2) { 's' }) for every real one"
    Update-Buttons
}

function Update-Buttons {
    $st = if ($Game) { Get-Install $Game.Dir }
    $Ui.Install.Content = "$(if ($st) { 'Reinstall' } else { 'Install' }) $($FgCount + 1)x"
    $Ui.Install.IsEnabled = [bool]$Game
    $Ui.Sources.IsEnabled = [bool]$Game
    $Ui.Upscalers.IsEnabled = [bool]$Game
    # Only offer what this game has the files for
    foreach ($r in $Ui.Upscalers.Children) { $r.IsEnabled = [bool]($Feat -and $Feat.Upscalers -contains $r.Tag) }
    $Ui.Uninstall.IsEnabled = [bool]($st -or ($Game -and (Test-Any (Join-Path $Game.Dir $BackupDir))))
}

# Runs a step, shows problems in the window instead of crashing it
function Invoke-Step([scriptblock]$step) {
    if ($Busy) { return }
    $script:Busy = $true
    $Win.Cursor = [Windows.Input.Cursors]::Wait
    try { & $step }
    catch [System.OperationCanceledException] { Write-Bad $_.Exception.Message; Set-Status 'Not done, see the messages above' 'Coral' }
    catch { Write-Bad "$($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))"; Set-Status 'Something went wrong, see the messages above' 'Coral' }
    finally {
        $script:HostLine = ''
        $script:Busy = $false; $Win.Cursor = $null
        try { Update-Buttons } catch { Write-Bad $_.Exception.Message }
    }
}

function Clear-Game {
    $script:Game = $null; $script:Feat = $null
    foreach ($r in @($Ui.Sources.Children) + @($Ui.Upscalers.Children)) { $r.IsChecked = $false }
}

function Select-Exe($c) {
    Clear-Game
    $script:Game = $c
    $Ui.GameName.Text = $c.Name
    $Ui.GameInfo.Text = (@($(if ($c.Version) { "Version $($c.Version)" }), "Graphics: $($c.Api)", "Installs to $($c.Dir)") | Where-Object { $_ }) -join "`n"
    $Ui.Log.Children.Clear()
    Write-Section 'Game check'
    $script:Feat = Get-Features $c $Scan
    Show-Checks $c $Feat $Scan
    $src = $Feat.Input
    $up = $Feat.Upscaler
    $st = Get-Install $c.Dir
    if ($st) {
        if ($st.Input) { $src = $st.Input }
        if ($Feat.Upscalers -contains $st.Upscaler) { $up = $st.Upscaler }
        $ini = Join-Path $c.Dir 'OptiScaler.ini'
        if ((Test-Any $ini) -and [IO.File]::ReadAllText($ini) -match '(?m)^InterpolationCount=([123])\s*$') { Set-Frames ([int]$Matches[1] + 1) }
        Set-Status "Installed for $($st.Exe)"
    } else { Set-Status 'Not installed yet' 'Sun' }
    foreach ($r in $Ui.Sources.Children) { $r.IsChecked = $r.Tag -eq $src }
    foreach ($r in $Ui.Upscalers.Children) { $r.IsChecked = $r.Tag -eq $up }
}

function Open-Path($raw) {
    $path = Get-CleanPath $raw
    if (-not $path) { return }
    Clear-Game
    $script:Games = @()
    $Ui.ExeList.Items.Clear(); $Ui.Log.Children.Clear(); $Ui.PathBox.Text = $path
    $Ui.GameName.Text = 'Searching...'; $Ui.GameInfo.Text = $path; Set-Status ''
    Update-Buttons; Update-Screen
    try {
        if (-not (Test-Any $path)) { Stop-Tool "Folder not found: $path" }
        $target = Get-Target $path
        $script:Scan = Get-Scan $target.Root
        $found = @(Get-Games $target $Scan)
    } catch { $Ui.GameName.Text = 'No game found'; $Ui.GameInfo.Text = 'Choose another folder, or the game exe itself.'; throw }
    if ($Scan.Truncated) { Write-Note 'Very large folder, only part of it was searched. Choose the game folder itself for a better result.' }
    $script:Games = $found
    foreach ($c in $found) {
        $sp = [Windows.Controls.StackPanel]::new()
        $a = [Windows.Controls.TextBlock]::new(); $a.Text = $c.Rel; $a.TextTrimming = 'CharacterEllipsis'; $a.FontWeight = 'SemiBold'
        $kind = if ($c.Launcher) { 'Launcher, ' } elseif ($c.Backup) { 'Backup copy, ' } else { '' }
        $b = [Windows.Controls.TextBlock]::new(); $b.FontSize = 12; $b.Foreground = $Win.FindResource('Soft')
        $b.Text = '{0}{1}, {2:N0} MB' -f $kind, $(if ($c.Api -eq 'unknown') { 'no graphics found' } else { $c.Api }), [Math]::Max(1, $c.Size / 1MB)
        [void]$sp.Children.Add($a); [void]$sp.Children.Add($b)
        $item = [Windows.Controls.ListBoxItem]::new(); $item.Content = $sp; $item.ToolTip = $c.Path
        [Windows.Automation.AutomationProperties]::SetName($item, $c.Rel)
        [void]$Ui.ExeList.Items.Add($item)
    }
    $rivals = @($found | Where-Object { $_.Score -ge $found[0].Score - 25 })
    if ($rivals.Count -eq 1) {
        $Ui.ExeList.SelectedIndex = 0    # Busy: the selection handler stays out
        Select-Exe $found[0]
        if ($found.Count -gt 1) { Write-Dim 'Not the right exe? Pick another one in the list.' }
    } else {
        $Ui.GameName.Text = 'Which exe runs the game?'
        $Ui.GameInfo.Text = "$($rivals.Count) of these could be the real one. Pick the exe you play with."
        Set-Status 'Pick an exe in the list' 'Sun'
        Write-Section 'How to tell'
        Write-Dim 'Start the game and open Task Manager. The exe using the most GPU is the right one.'
        Write-Dim 'Close the game again, then pick that exe in the list.'
        Write-Dim 'Picked the wrong one? The Insert menu will not open in game. Come back and install to the other exe.'
    }
}

function Install-Game {
    $src = $Ui.Sources.Children | Where-Object IsChecked | Select-Object -First 1
    if ($src) { $Feat.Input = $src.Tag }
    $up = $Ui.Upscalers.Children | Where-Object IsChecked | Select-Object -First 1
    if ($up) { $Feat.Upscaler = $up.Tag }
    Write-Section 'Before installing'
    Set-Status 'Installing...' 'Sun'
    Wait-Closed $Game $Scan
    if ($Scan.AntiCheat) { Write-Note 'Anti-cheat files found. Injected DLLs can get you banned online.' }
    if ($Game.Api -eq 'Vulkan') { Write-Note 'This exe looks Vulkan only. XeSS frame gen needs DirectX 12.' }
    if (-not $Feat.Input) { Write-Note 'No DLSS, FSR 3 or XeSS files found in this game.' }
    Install-Pack $Game $Feat $Scan
    if (-not $Scan.Marks.Contains($Game.Dir)) { $Scan.Marks.Add($Game.Dir) }
    Set-Status "Installed for $($Game.File)"
}

function Uninstall-Game {
    Set-Status 'Uninstalling...' 'Sun'
    Wait-Closed $Game $Scan
    Uninstall-Pack $Game.Dir
    [void]$Scan.Marks.Remove($Game.Dir)
    Set-Status 'Uninstalled'
}

# ------------------------------------------------------------------ events
$Ui.F2.Add_Click({ Set-Frames 2 }); $Ui.F3.Add_Click({ Set-Frames 3 }); $Ui.F4.Add_Click({ Set-Frames 4 })
$Ui.PathBox.Add_TextChanged({ $Ui.PathHint.Visibility = if ($Ui.PathBox.Text) { 'Collapsed' } else { 'Visible' } })
$Ui.PathBox.Add_KeyDown({ if ($_.Key -eq 'Return') { Invoke-Step { Open-Path $Ui.PathBox.Text } } })
$Ui.PickFolder.Add_Click({
    $d = [Windows.Forms.FolderBrowserDialog]::new()
    $d.Description = 'Choose the main game folder'; $d.ShowNewFolderButton = $false
    if ($d.ShowDialog() -eq 'OK') { Invoke-Step { Open-Path $d.SelectedPath } }
})
$Ui.PickExe.Add_Click({
    $d = [Microsoft.Win32.OpenFileDialog]::new()
    $d.Title = 'Choose the game exe'; $d.Filter = 'Game exe (*.exe)|*.exe'
    if ($d.ShowDialog($Win)) { Invoke-Step { Open-Path $d.FileName } }
})
$Ui.ExeList.Add_SelectionChanged({
    $i = $Ui.ExeList.SelectedIndex
    if (-not $Busy -and $i -ge 0) { Invoke-Step { Select-Exe $Games[$i] } }
})
$Ui.Install.Add_Click({ Invoke-Step { Install-Game } })
$Ui.Uninstall.Add_Click({ Invoke-Step { Uninstall-Game } })
# Preview events, so the text box does not swallow the drop
$onDrag = { if ($_.Data.GetDataPresent('FileDrop')) { $_.Effects = 'Copy'; $_.Handled = $true } }
$Win.Add_PreviewDragEnter($onDrag); $Win.Add_PreviewDragOver($onDrag)
$Win.Add_PreviewDrop({
    if (-not $_.Data.GetDataPresent('FileDrop')) { return }
    $_.Handled = $true
    $dropped = $_.Data.GetData('FileDrop')[0]
    Invoke-Step { Open-Path $dropped }
})
$Win.Add_Closing({ if ($Busy) { $_.Cancel = $true } })

Set-Frames 4
Write-Section 'How it works'
Write-Dim 'Close the game, then choose its main folder.'
Write-Dim 'Check that the right game is shown, then press Install.'
Write-Dim 'Your old files are backed up. Uninstall puts them back.'

if (-not $env:XMFG_TEST) {
    $start = $env:XMFG_PATH
    if ($start) { $Win.Add_ContentRendered({ Invoke-Step { Open-Path $start } }) }
    [void]$Win.ShowDialog()
}
