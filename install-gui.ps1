#Requires -Version 5.1
<#
.SYNOPSIS
  LMU Mods - graphical installer with mod selector.
  Launch via "Install Mods.bat" (runs with -STA -ExecutionPolicy Bypass).
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$PluginRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $PluginRoot "mod-core.ps1")

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="LMU Mod Installer" Width="640" Height="600"
        WindowStartupLocation="CenterScreen" ResizeMode="CanMinimize"
        Background="#FF1B1F27" Foreground="#FFF0F0F0"
        FontFamily="Segoe UI" FontSize="13">
  <Grid Margin="16">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <TextBlock Grid.Row="0" Text="LMU Mod Installer" FontSize="24" FontWeight="Bold" Margin="0,0,0,4"/>
    <TextBlock Grid.Row="0" Text="Quit Le Mans Ultimate before installing." Foreground="#FF9AA3B2"
               Margin="0,38,0,0" FontSize="12"/>

    <Grid Grid.Row="1" Margin="0,20,0,0">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="Auto"/>
      </Grid.ColumnDefinitions>
      <StackPanel Grid.Column="0">
        <TextBlock Text="Game folder (auto-detected, change if wrong):" Margin="0,0,0,4"/>
        <TextBox Name="txtGameRoot" Height="26" VerticalContentAlignment="Center"
                 Background="#FF262B35" Foreground="#FFF0F0F0" BorderBrush="#FF3A4150"/>
      </StackPanel>
      <Button Name="btnBrowse" Grid.Column="1" Content="Browse..." Width="90" Height="26"
              Margin="8,22,0,0" VerticalAlignment="Bottom"/>
    </Grid>

    <GroupBox Grid.Row="2" Header="Mods to install" Margin="0,16,0,0" Padding="10"
              BorderBrush="#FF3A4150" Foreground="#FFF0F0F0">
      <StackPanel>
        <CheckBox Name="chkRank" IsChecked="True" Margin="0,0,0,6">
          <StackPanel>
            <TextBlock Text="Rank Percent" FontWeight="Bold"/>
            <TextBlock Text="DR/SR percentages on rank badges and post-race cards." Foreground="#FF9AA3B2" TextWrapping="Wrap"/>
          </StackPanel>
        </CheckBox>
        <CheckBox Name="chkRwc" IsChecked="True">
          <StackPanel>
            <TextBlock Text="Race Weekend Conditions" FontWeight="Bold"/>
            <TextBlock TextWrapping="Wrap" Foreground="#FF9AA3B2"
                       Text="Adds 'Practice offline' button to the online event overview (before Join Practice): copies event conditions, jumps to Race Weekend, preselects the event's track and your registered car, and applies weather + session lengths automatically."/>
          </StackPanel>
        </CheckBox>
      </StackPanel>
    </GroupBox>

    <StackPanel Grid.Row="3" Orientation="Horizontal" Margin="0,16,0,0">
      <Button Name="btnInstall" Content="Install selected mods" Width="160" Height="30" FontWeight="Bold"/>
      <Button Name="btnRestore" Content="Restore original UI" Width="140" Height="30" Margin="10,0,0,0"/>
      <Button Name="btnClose" Content="Close" Width="80" Height="30" Margin="10,0,0,0"/>
    </StackPanel>

    <TextBox Name="txtLog" Grid.Row="4" Margin="0,16,0,0" IsReadOnly="True"
             VerticalScrollBarVisibility="Auto" TextWrapping="Wrap"
             FontFamily="Consolas" FontSize="12"
             Background="#FF12151B" Foreground="#FFC8D0DC" BorderBrush="#FF3A4150"/>

    <TextBlock Name="lblStatus" Grid.Row="5" Margin="0,8,0,0" Foreground="#FF9AA3B2" Text="Ready."/>
  </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader ([xml]$xaml)
$window = [System.Windows.Markup.XamlReader]::Load($reader)

$txtGameRoot = $window.FindName("txtGameRoot")
$btnBrowse = $window.FindName("btnBrowse")
$chkRank = $window.FindName("chkRank")
$chkRwc = $window.FindName("chkRwc")
$btnInstall = $window.FindName("btnInstall")
$btnRestore = $window.FindName("btnRestore")
$btnClose = $window.FindName("btnClose")
$txtLog = $window.FindName("txtLog")
$lblStatus = $window.FindName("lblStatus")

# Auto-detect the game folder on startup.
try {
  $txtGameRoot.Text = Find-LmuRoot -Hint ""
  $lblStatus.Text = "Game found."
} catch {
  $lblStatus.Text = "Game not auto-detected. Browse to your Le Mans Ultimate folder."
}

function Add-Log([string]$Text) {
  $txtLog.AppendText($Text + "`r`n")
  $txtLog.ScrollToEnd()
}

function Set-Busy([bool]$Busy) {
  $script:busy = $Busy
  $btnInstall.IsEnabled = -not $Busy
  $btnRestore.IsEnabled = -not $Busy
  $btnBrowse.IsEnabled = -not $Busy
  $chkRank.IsEnabled = -not $Busy
  $chkRwc.IsEnabled = -not $Busy
  $txtGameRoot.IsEnabled = -not $Busy
}

$script:busy = $false
$script:sync = $null
$script:ps = $null
$script:rs = $null

$workerScript = {
  param($corePath, $syncBag, $gameRoot, $mods, $mode)
  try {
    . $corePath
    $global:LMUModLogSink = { param($m) $syncBag.Log.Enqueue([string]$m) }
    if ($mode -eq "install") {
      Install-LmuMods -GameRoot $gameRoot -Mods $mods
    } else {
      Restore-LmuMods
    }
  } catch {
    $syncBag.Error = $_.Exception.Message
  } finally {
    $syncBag.Done = $true
  }
}

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(150)
$timer.Add_Tick({
  $sync = $script:sync
  if ($null -eq $sync) { return }
  while ($sync.Log.Count -gt 0) {
    Add-Log ($sync.Log.Dequeue())
  }
  if ($sync.Done) {
    $timer.Stop()
    Set-Busy $false
    if ($sync.Error) {
      Add-Log ("ERROR: " + $sync.Error)
      $lblStatus.Text = "Failed."
      [System.Windows.MessageBox]::Show($window, $sync.Error, "LMU Mod Installer", "OK", "Error") | Out-Null
    } else {
      $lblStatus.Text = "Done."
    }
    if ($script:ps) { $script:ps.Dispose(); $script:ps = $null }
    if ($script:rs) { $script:rs.Dispose(); $script:rs = $null }
  }
})

function Start-ModJob {
  param([string]$Mode, [string[]]$Mods)

  $script:sync = [hashtable]::Synchronized(@{
    Log = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    Done = $false
    Error = $null
  })
  Set-Busy $true
  $txtLog.Clear()
  $lblStatus.Text = "Working..."

  $script:rs = [runspacefactory]::CreateRunspace()
  $script:rs.Open()
  $script:ps = [powershell]::Create()
  $script:ps.Runspace = $script:rs
  $script:ps.AddScript($workerScript.ToString()) | Out-Null
  $script:ps.AddArgument((Join-Path $PluginRoot "mod-core.ps1")) | Out-Null
  $script:ps.AddArgument($script:sync) | Out-Null
  $script:ps.AddArgument($txtGameRoot.Text) | Out-Null
  $script:ps.AddArgument([string[]]$Mods) | Out-Null
  $script:ps.AddArgument($Mode) | Out-Null
  $script:ps.BeginInvoke() | Out-Null
  $timer.Start()
}

$btnBrowse.Add_Click({
  $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
  $dlg.Description = "Select your Le Mans Ultimate folder (contains Bin\UI.zip)"
  if (Test-Path $txtGameRoot.Text) { $dlg.SelectedPath = $txtGameRoot.Text }
  if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
    $txtGameRoot.Text = $dlg.SelectedPath
  }
})

$btnInstall.Add_Click({
  if ($script:busy) { return }
  $mods = @()
  if ($chkRank.IsChecked) { $mods += "rank" }
  if ($chkRwc.IsChecked) { $mods += "raceweekend" }
  if ($mods.Count -eq 0) {
    [System.Windows.MessageBox]::Show($window, "Select at least one mod.", "LMU Mod Installer", "OK", "Warning") | Out-Null
    return
  }
  if (-not (Test-Path (Join-Path $txtGameRoot.Text "Bin\UI.zip"))) {
    [System.Windows.MessageBox]::Show($window, "Bin\UI.zip not found in that folder. Point to your Le Mans Ultimate install folder.", "LMU Mod Installer", "OK", "Warning") | Out-Null
    return
  }
  Start-ModJob -Mode "install" -Mods $mods
})

$btnRestore.Add_Click({
  if ($script:busy) { return }
  $answer = [System.Windows.MessageBox]::Show($window, "Restore the original, unmodded game UI?`n`nAll mods will be removed.", "LMU Mod Installer", "YesNo", "Question")
  if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return }
  Start-ModJob -Mode "restore" -Mods @()
})

$btnClose.Add_Click({ $window.Close() })

$window.Add_Closing({
  if ($script:busy) {
    $_.Cancel = $true
    [System.Windows.MessageBox]::Show($window, "Please wait until the current operation finishes.", "LMU Mod Installer", "OK", "Warning") | Out-Null
  }
})

$window.ShowDialog() | Out-Null
