#Requires -Version 5.1
<#
.SYNOPSIS
  LMU Mods - command line installer.

.DESCRIPTION
  Installs the selected mods into Le Mans Ultimate (Bin\UI.zip):
  - "rank"        : Rank Percent - DR/SR percentages on badges and post-race cards.
  - "raceweekend" : Race Weekend Conditions - button on the online event screen that
                    copies event conditions into a new singleplayer Race Weekend.

.EXAMPLE
  .\install.ps1
  Installs both mods.

.EXAMPLE
  .\install.ps1 -Mods rank
  Installs only Rank Percent.

.EXAMPLE
  .\install.ps1 -Mods raceweekend -GameRoot "E:\SteamLibrary\steamapps\common\Le Mans Ultimate"

  For a graphical installer with a mod selector, run "Install Mods.bat" instead.
#>
[CmdletBinding()]
param(
  [string]$GameRoot = "",
  [string[]]$Mods = @("rank", "raceweekend"),
  [switch]$WhatIf,
  [switch]$Force
)

$ErrorActionPreference = "Stop"
. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "mod-core.ps1")
Install-LmuMods -GameRoot $GameRoot -Mods $Mods -WhatIf:$WhatIf -Force:$Force
