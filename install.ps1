# Agent ADD user-level installer (Windows PowerShell).
# Installs the kit into ~/.agent-add/ and links the Worker skill (junction) and the 3 core subagents into the provider.
# Never touches a target project repository. Never removes ~/.agent-add/cache or ~/.agent-add/wikis.
[CmdletBinding()]
param(
  [string]$From = "",
  [string]$Repo = "",
  [string]$Ref = "",
  [string]$Provider = "claude",
  [switch]$Uninstall,
  [switch]$Help
)

$ErrorActionPreference = "Stop"

$DefaultRepo = "https://github.com/brabos-ai/agent-add.git"
$KitItems = @("README.md", "roles", "contracts", "harnesses", "plugins", "bot-factory", "install.sh", "install.ps1", "subagents")
$Subagents = @("explorer", "reviewer", "implementer")
$SkillName = "agent-add-worker"
$CopyMarker = ".agent-add-copy"
$FileMarkerSuffix = ".agent-add-managed"

function Show-Usage {
  @"
Usage: install.ps1 [-From <dir>] [-Repo <url>] [-Ref <ref>] [-Provider claude] [-Uninstall]

  -From <dir>        Install from a local checkout (default: clone the repository)
  -Repo <url>        Repository to clone (default: https://github.com/brabos-ai/agent-add.git, env AGENT_ADD_REPO)
  -Ref <ref>         Branch or tag to clone (default: the repository default branch, env AGENT_ADD_REF)
  -Provider <name>   Provider to expose the Worker skill and subagents to (default: claude)
  -Uninstall         Remove the provider links and the installed kit files; keeps ~/.agent-add/cache and ~/.agent-add/wikis
  -Help              Show this help
"@
}

if ($Help) { Show-Usage; exit 0 }

$HomeDir = $env:USERPROFILE
if (-not $HomeDir) { $HomeDir = $HOME }
if (-not $HomeDir) { throw "install.ps1: USERPROFILE is not set" }

if (-not $Repo) { if ($env:AGENT_ADD_REPO) { $Repo = $env:AGENT_ADD_REPO } else { $Repo = $DefaultRepo } }
if (-not $Ref -and $env:AGENT_ADD_REF) { $Ref = $env:AGENT_ADD_REF }

$Dest = Join-Path $HomeDir ".agent-add"
$Target = Join-Path (Join-Path $Dest "roles") "worker"

switch ($Provider) {
  "claude" {
    $Link = Join-Path (Join-Path (Join-Path $HomeDir ".claude") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path $HomeDir ".claude") "agents"
  }
  default {
    Show-Usage
    [Console]::Error.WriteLine("install.ps1: unknown provider '$Provider'. Supported providers: claude")
    exit 1
  }
}

function Test-Exists([string]$Path) {
  # True for files, directories, junctions and symlinks (including dangling ones).
  return (Test-Path -LiteralPath $Path) -or ($null -ne (Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue))
}

function Test-ReparsePoint([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
  if ($null -eq $item) { return $false }
  return [bool]($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
}

function Get-LinkTarget([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force
  $t = $item.Target
  if ($t -is [array]) { $t = $t[0] }
  if (-not $t) { return "" }
  return ([System.IO.Path]::GetFullPath([string]$t)).TrimEnd('\')
}

function Remove-ProviderLink {
  if (-not (Test-Exists $Link)) { return }
  if (Test-ReparsePoint $Link) {
    $current = Get-LinkTarget $Link
    if ($current -ieq ([System.IO.Path]::GetFullPath($Target)).TrimEnd('\')) {
      # Non-recursive delete removes the junction/symlink itself, never the files it points to.
      [System.IO.Directory]::Delete($Link)
      Write-Host "removed link $Link"
    } else {
      Write-Host "kept ${Link}: link not created by agent-add (points to $current)"
    }
  } elseif (Test-Path -LiteralPath (Join-Path $Link $CopyMarker)) {
    Remove-Item -LiteralPath $Link -Recurse -Force
    Write-Host "removed copied skill $Link"
  } else {
    Write-Host "kept ${Link}: not created by agent-add"
  }
}


function Get-AgentLink([string]$Name) { return (Join-Path $AgentsDir "agent-add-$Name.md") }
function Get-AgentTarget([string]$Name) { return (Join-Path (Join-Path $Dest "subagents") "$Name.md") }
function Get-AgentMarker([string]$Name) { return ((Get-AgentLink $Name) + $FileMarkerSuffix) }

# A subagent file is ours if it is a link to our installed file, or a copy with our marker beside it.
function Test-ManagedAgent([string]$Name) {
  $link = Get-AgentLink $Name
  if (-not (Test-Exists $link)) { return $false }
  if (Test-ReparsePoint $link) {
    return ((Get-LinkTarget $link) -ieq ([System.IO.Path]::GetFullPath((Get-AgentTarget $Name))).TrimEnd('\'))
  }
  return (Test-Path -LiteralPath (Get-AgentMarker $Name))
}

function Remove-AgentFile([string]$Path) {
  # Deletes the link itself or the copied file, never what a link points to.
  if (Test-ReparsePoint $Path) { [System.IO.File]::Delete($Path) } else { Remove-Item -LiteralPath $Path -Force }
}

function Remove-ManagedAgent([string]$Name) {
  $link = Get-AgentLink $Name
  if (-not (Test-Exists $link)) {
    if (Test-Path -LiteralPath (Get-AgentMarker $Name)) { Remove-Item -LiteralPath (Get-AgentMarker $Name) -Force }
    return
  }
  if (Test-ManagedAgent $Name) {
    Remove-AgentFile $link
    if (Test-Path -LiteralPath (Get-AgentMarker $Name)) { Remove-Item -LiteralPath (Get-AgentMarker $Name) -Force }
    Write-Host "removed subagent $link"
  } else {
    Write-Host "kept ${link}: not created by agent-add"
  }
}

function Assert-AgentAvailable([string]$Name) {
  $link = Get-AgentLink $Name
  if (-not (Test-Exists $link)) { return }
  if (Test-ManagedAgent $Name) { return }
  if (Test-ReparsePoint $link) {
    throw "install.ps1: $link is a link to $(Get-LinkTarget $link), not created by agent-add; move it away and re-run"
  }
  throw "install.ps1: $link exists and was not created by agent-add; move it away and re-run"
}

function Install-Agent([string]$Name) {
  $link = Get-AgentLink $Name
  $target = Get-AgentTarget $Name
  $marker = Get-AgentMarker $Name
  if (Test-Exists $link) { Remove-AgentFile $link }
  if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker -Force }
  $linked = $false
  try {
    # File symlinks need Developer Mode or Admin on Windows; fall back to a marked copy otherwise.
    New-Item -ItemType SymbolicLink -Path $link -Target $target -ErrorAction Stop | Out-Null
    if ((Test-Exists $link) -and (Test-Path -LiteralPath $link)) { $linked = $true }
  } catch {
    $linked = $false
  }
  if ($linked) {
    Write-Host "symlink $link -> $target"
  } else {
    if (Test-Exists $link) { Remove-AgentFile $link }
    Copy-Item -LiteralPath $target -Destination $link -Force
    Set-Content -LiteralPath $marker -Value "copied by install.ps1; re-run the installer to refresh"
    Write-Host "copied $target -> $link"
  }
}

if ($Uninstall) {
  Remove-ProviderLink
  foreach ($name in $Subagents) { Remove-ManagedAgent $name }
  if (Test-Path -LiteralPath $Dest) {
    foreach ($item in $KitItems) {
      $p = Join-Path $Dest $item
      if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
    }
    $left = @(Get-ChildItem -LiteralPath $Dest -Force)
    if ($left.Count -eq 0) {
      Remove-Item -LiteralPath $Dest -Force
      Write-Host "removed empty $Dest"
    } else {
      Write-Host "kept $Dest (preserved: $(($left | ForEach-Object { $_.Name }) -join ' '))"
    }
  }
  Write-Host "agent-add uninstalled"
  exit 0
}

# Resolve the source: local checkout or shallow clone.
$Tmp = $null
try {
  if ($From) {
    if (-not (Test-Path -LiteralPath $From -PathType Container)) { throw "install.ps1: -From: directory not found: $From" }
    $Src = (Resolve-Path -LiteralPath $From).Path
  } else {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "install.ps1: git is required to clone $Repo (or use -From <dir>)" }
    $Tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("agent-add-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $Tmp | Out-Null
    $Src = Join-Path $Tmp "src"
    $gitArgs = @("clone", "--quiet", "--depth", "1")
    if ($Ref) { $gitArgs += @("--branch", $Ref) }
    $gitArgs += @($Repo, $Src)
    if ($Ref) { Write-Host "cloning $Repo ($Ref)" } else { Write-Host "cloning $Repo" }
    & git @gitArgs
    if ($LASTEXITCODE -ne 0) { throw "install.ps1: clone failed (private repository? use -From <dir> with a local checkout)" }
  }

  if (-not (Test-Path -LiteralPath (Join-Path (Join-Path (Join-Path $Src "roles") "worker") "SKILL.md"))) {
    throw "install.ps1: $Src does not look like an agent-add checkout (roles/worker/SKILL.md missing)"
  }
  foreach ($name in $Subagents) {
    if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $Src "subagents") "$name.md"))) {
      throw "install.ps1: $Src does not look like an agent-add checkout (subagents/$name.md missing)"
    }
  }

  if (Test-Exists $Link) {
    if (Test-ReparsePoint $Link) {
      $current = Get-LinkTarget $Link
      if ($current -ine ([System.IO.Path]::GetFullPath($Target)).TrimEnd('\')) {
        throw "install.ps1: $Link is a link to $current, not created by agent-add; move it away and re-run"
      }
    } elseif (-not (Test-Path -LiteralPath (Join-Path $Link $CopyMarker))) {
      throw "install.ps1: $Link exists and was not created by agent-add; move it away and re-run"
    }
  }
  foreach ($name in $Subagents) { Assert-AgentAvailable $name }

  # Copy kit files. Only kit items are replaced, so cache/ and wikis/ are never touched.
  New-Item -ItemType Directory -Path $Dest -Force | Out-Null
  $sameDir = ([System.IO.Path]::GetFullPath($Src)).TrimEnd('\') -ieq ([System.IO.Path]::GetFullPath($Dest)).TrimEnd('\')
  if (-not $sameDir) {
    foreach ($item in $KitItems) {
      $s = Join-Path $Src $item
      if (-not (Test-Path -LiteralPath $s)) { continue }
      $d = Join-Path $Dest $item
      if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
      Copy-Item -LiteralPath $s -Destination $d -Recurse -Force
    }
  }

  New-Item -ItemType Directory -Path (Split-Path -Parent $Link) -Force | Out-Null
  if (Test-Exists $Link) {
    if (Test-ReparsePoint $Link) {
      [System.IO.Directory]::Delete($Link)
    } else {
      Remove-Item -LiteralPath $Link -Recurse -Force
    }
  }

  $linked = $false
  try {
    New-Item -ItemType Junction -Path $Link -Target $Target -ErrorAction Stop | Out-Null
    # On some hosts New-Item reports success without creating the junction; verify it exists.
    if ((Test-Exists $Link) -and (Test-Path -LiteralPath (Join-Path $Link "SKILL.md"))) {
      $linked = $true
      Write-Host "junction $Link -> $Target"
    } else {
      Write-Host "junction was not created"
    }
  } catch {
    Write-Host "junction failed ($($_.Exception.Message)); falling back to a copy"
    if (Test-Exists $Link) {
      if (Test-ReparsePoint $Link) { [System.IO.Directory]::Delete($Link) } else { Remove-Item -LiteralPath $Link -Recurse -Force }
    }
  }
  if (-not $linked) {
    # Drop anything the failed junction attempt left behind, so the copy does not nest worker/worker.
    if (Test-Exists $Link) {
      if (Test-ReparsePoint $Link) { [System.IO.Directory]::Delete($Link) } else { Remove-Item -LiteralPath $Link -Recurse -Force }
    }
    Copy-Item -LiteralPath $Target -Destination $Link -Recurse -Force
    Set-Content -LiteralPath (Join-Path $Link $CopyMarker) -Value "copied by install.ps1; re-run the installer to refresh"
    Write-Host "copied $Target -> $Link"
  }

  New-Item -ItemType Directory -Path $AgentsDir -Force | Out-Null
  foreach ($name in $Subagents) { Install-Agent $name }

  Write-Host "installed agent-add in $Dest"
} finally {
  if ($Tmp -and (Test-Path -LiteralPath $Tmp)) { Remove-Item -LiteralPath $Tmp -Recurse -Force }
}
