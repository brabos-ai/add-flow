# Agent ADD user-level installer (Windows / PowerShell).
# Installs the kit into ~/.agent-add/ and links the Worker skill and the 3 core subagents into the provider.
# Never touches a target project repository. Never removes ~/.agent-add/cache, ~/.agent-add/wikis or ~/.agent-add/projects.
[CmdletBinding()]
param(
  [string]$From = "",
  [string]$Repo = "",
  [string]$Ref = "",
  [string]$Provider = "claude",
  [switch]$Uninstall,
  [switch]$CheckUpdate,
  [switch]$Update,
  [switch]$Help
)

$ErrorActionPreference = "Stop"

$DefaultRepo = "https://github.com/brabos-ai/agent-add.git"
$KitItems = @("README.md", "LICENSE", "roles", "contracts", "harnesses", "plugins", "bot-factory", "install.sh", "install.ps1", "subagents")
$Subagents = @("explorer", "reviewer", "implementer")
$SkillName = "agent-add-worker"
$CopyMarker = ".agent-add-copy"
$FileMarkerSuffix = ".agent-add-managed"

function Show-Usage {
  @"
Usage: install.ps1 [-From <dir>] [-Repo <url>] [-Ref <ref>] [-Provider <name>] [-Uninstall] [-CheckUpdate] [-Update]

  -From <dir>        Install from a local checkout (default: clone latest release tag, fallback to main)
  -Repo <url>        Repository to clone (default: https://github.com/brabos-ai/agent-add.git, env AGENT_ADD_REPO)
  -Ref <ref>         Tag, branch or commit SHA to install (default: latest vX.Y.Z release tag or main, env AGENT_ADD_REF)
  -Provider <name>   Provider: claude, codex, antigravity, cursor, opencode, zcode (default: claude)
  -Uninstall         Remove this provider's links (and the kit files if no other provider remains); keeps cache/, wikis/ and projects/
  -CheckUpdate       Report whether a newer release exists (changes nothing)
  -Update            Update the kit and every installed provider to the latest release
  -Help              Show this help
"@
}

if ($Help) { Show-Usage; exit 0 }

$HomeDir = $env:USERPROFILE
if (-not $HomeDir) { $HomeDir = $HOME }
if (-not $HomeDir) { throw "install.ps1: USERPROFILE is not set" }

$RepoExplicit = $PSBoundParameters.ContainsKey("Repo") -and $Repo
if (-not $Repo) {
  if ($env:AGENT_ADD_REPO) { $Repo = $env:AGENT_ADD_REPO; $RepoExplicit = $true } else { $Repo = $DefaultRepo }
}
if (-not $Ref -and $env:AGENT_ADD_REF) { $Ref = $env:AGENT_ADD_REF }

$Dest = Join-Path $HomeDir ".agent-add"
$Target = Join-Path (Join-Path $Dest "roles") "worker"
$AgentExt = "md"

switch ($Provider) {
  "claude" {
    $Link = Join-Path (Join-Path (Join-Path $HomeDir ".claude") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path $HomeDir ".claude") "agents"
  }
  "codex" {
    $Link = Join-Path (Join-Path (Join-Path $HomeDir ".agents") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path $HomeDir ".codex") "agents"
    $AgentExt = "toml"
  }
  "antigravity" {
    $Link = Join-Path (Join-Path (Join-Path (Join-Path $HomeDir ".gemini") "config") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path (Join-Path $HomeDir ".gemini") "config") "agents"
  }
  "cursor" {
    $Link = Join-Path (Join-Path (Join-Path $HomeDir ".cursor") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path $HomeDir ".cursor") "agents"
  }
  "opencode" {
    $Link = Join-Path (Join-Path (Join-Path (Join-Path $HomeDir ".config") "opencode") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path (Join-Path $HomeDir ".config") "opencode") "agents"
  }
  "zcode" {
    $Link = Join-Path (Join-Path (Join-Path $HomeDir ".agents") "skills") $SkillName
    $AgentsDir = Join-Path (Join-Path $HomeDir ".zcode") "agents"
  }
  default {
    throw "install.ps1: unknown provider '$Provider'. Supported providers: claude, codex, antigravity, cursor, opencode, zcode"
  }
}

# True for an existing file/directory AND for a broken symlink/junction (Test-Path alone is false on broken links).
function Test-Exists([string]$Path) {
  if (Test-Path -LiteralPath $Path) { return $true }
  try { $null = Get-Item -LiteralPath $Path -Force -ErrorAction Stop; return $true } catch { return $false }
}

function Test-ReparsePoint([string]$Path) {
  if (-not (Test-Exists $Path)) { return $false }
  $item = Get-Item -LiteralPath $Path -Force
  return (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Get-LinkTarget([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force
  $t = $item.Target
  if ($t -is [array]) { $t = $t[0] }
  if (-not $t) { return "" }
  return ([System.IO.Path]::GetFullPath($t)).TrimEnd('\').TrimEnd('/')
}

function Test-ManagedLink {
  if (-not (Test-Exists $Link)) { return $false }
  if (Test-ReparsePoint $Link) {
    return ((Get-LinkTarget $Link) -ieq ([System.IO.Path]::GetFullPath($Target)).TrimEnd('\').TrimEnd('/'))
  }
  return (Test-Path -LiteralPath (Join-Path $Link $CopyMarker))
}

function Remove-ManagedLink {
  if (-not (Test-Exists $Link)) { return }
  if (Test-ManagedLink) {
    if (Test-ReparsePoint $Link) {
      # Deletes the junction/symlink itself, never what it points to.
      [System.IO.Directory]::Delete($Link)
    } else {
      Remove-Item -LiteralPath $Link -Recurse -Force
    }
    Write-Host "removed link $Link"
  } else {
    Write-Host "kept ${Link}: not created by agent-add"
  }
}

function Get-AgentLink([string]$Name) { Join-Path $AgentsDir "agent-add-$Name.$AgentExt" }
function Get-AgentTarget([string]$Name) {
  if ($Provider -eq "claude") {
    return Join-Path (Join-Path $Dest "subagents") "$Name.md"
  }
  return Join-Path (Join-Path (Join-Path (Join-Path $Dest "subagents") ".rendered") $Provider) "agent-add-$Name.$AgentExt"
}
function Get-AgentMarker([string]$Name) { (Get-AgentLink $Name) + $FileMarkerSuffix }

function Test-ManagedAgent([string]$Name) {
  $link = Get-AgentLink $Name
  if (-not (Test-Exists $link)) { return $false }
  if (Test-ReparsePoint $link) {
    return ((Get-LinkTarget $link) -ieq ([System.IO.Path]::GetFullPath((Get-AgentTarget $Name))).TrimEnd('\').TrimEnd('/'))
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

function Unquote-YamlScalar([string]$Value) {
  $v = $Value.Trim()
  if ($v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) {
    $v = $v.Substring(1, $v.Length - 2)
    $v = $v.Replace('\"', '"').Replace('\\', '\')
  }
  return $v
}

function Escape-DoubleQuoted([string]$Value) {
  return $Value.Replace('\', '\\').Replace('"', '\"').Replace("`r", '').Replace("`n", ' ')
}

function Escape-TomlMultiline([string]$Value) {
  $s = $Value.Replace('\', '\\').Replace('"""', '\"\"\"')
  if ($s.EndsWith('"')) { $s = $s.Substring(0, $s.Length - 1) + '\"' }
  return $s
}

function Render-Agent([string]$Name, [string]$ForProvider = "") {
  if (-not $ForProvider) { $ForProvider = $Provider }
  $srcPath = Join-Path (Join-Path $Dest "subagents") "$Name.md"
  $outPath = Get-ProviderAgentTarget $ForProvider $Name
  $raw = (Get-Content -LiteralPath $srcPath -Raw -Encoding UTF8) -replace "`r`n", "`n"

  $agentName = ""
  $desc = ""
  $tools = ""
  $roField = ""
  $body = $raw

  $m = [regex]::Match($raw, '(?s)\A---\n(.*?)\n---\n?(.*)\z')
  if ($m.Success) {
    $fm = $m.Groups[1].Value
    $body = $m.Groups[2].Value.TrimStart("`n").TrimEnd("`n")
    foreach ($line in ($fm -split "`n")) {
      if ($line -match '^name:\s*(.*)$') { $agentName = Unquote-YamlScalar $Matches[1] }
      elseif ($line -match '^description:\s*(.*)$') { $desc = Unquote-YamlScalar $Matches[1] }
      elseif ($line -match '^tools:\s*(.*)$') { $tools = $Matches[1].Trim() }
      elseif ($line -match '^readonly:\s*(.*)$') { $roField = $Matches[1].Trim() }
    }
  } else {
    $body = $raw.TrimEnd("`n")
  }

  $isRo = ($roField -eq "true") -or (($tools -ne "") -and ($tools -notmatch '(^|[ ,])(Write|Edit|NotebookEdit|Bash)([ ,]|$)'))
  $declaresBash = ($tools -match '(^|[ ,])Bash([ ,]|$)')
  $escDesc = Escape-DoubleQuoted $desc

  $rendered = ""
  switch ($ForProvider) {
    "codex" {
      $escName = Escape-DoubleQuoted $agentName
      $escBody = Escape-TomlMultiline $body
      $rendered = "name = `"$escName`"`ndescription = `"$escDesc`"`ndeveloper_instructions = `"`"`"`n$escBody`n`"`"`"`n"
    }
    "antigravity" {
      $rendered = "---`nname: $agentName`ndescription: `"$escDesc`"`n---`n`n$body`n"
    }
    "cursor" {
      $lines = @("---", "name: $agentName", "description: `"$escDesc`"")
      if ($isRo) { $lines += "readonly: true" }
      $lines += "---"
      $rendered = ($lines -join "`n") + "`n`n$body`n"
    }
    "opencode" {
      $lines = @("---", "description: `"$escDesc`"", "mode: subagent")
      if ($isRo) {
        $lines += "permission:"
        $lines += "  edit: deny"
        if (-not $declaresBash) { $lines += "  bash: deny" }
        $lines += "  webfetch: allow"
      }
      $lines += "---"
      $rendered = ($lines -join "`n") + "`n`n$body`n"
    }
    "zcode" {
      $lines = @("---", "name: $agentName", "description: `"$escDesc`"")
      if ($tools -ne "") { $lines += "tools: $tools" }
      if ($isRo) { $lines += "disallowedTools: Write, Edit, NotebookEdit" }
      $lines += "---"
      $rendered = ($lines -join "`n") + "`n`n$body`n"
    }
  }

  New-Item -ItemType Directory -Path (Split-Path -Parent $outPath) -Force | Out-Null
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($outPath, $rendered, $utf8NoBom)
}

function Install-Agent([string]$Name) {
  if ($Provider -ne "claude") { Render-Agent $Name }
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
    if (Test-Exists $link) { Remove-AgentFile $link }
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

function Resolve-LatestTag([string]$RepoUrl) {
  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try {
    $raw = & git ls-remote --tags --refs $RepoUrl "v*" 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $raw) { return "" }
  } finally {
    $ErrorActionPreference = $prevEap
  }
  $versions = @()
  foreach ($line in $raw) {
    $parts = ($line -split '\s+')
    if ($parts.Length -ge 2 -and $parts[1] -match '^refs/tags/(v(\d+\.\d+\.\d+))$') {
      $versions += [PSCustomObject]@{ Tag = $Matches[1]; Ver = [version]$Matches[2] }
    }
  }
  if ($versions.Count -eq 0) { return "" }
  return ($versions | Sort-Object -Property Ver -Descending | Select-Object -First 1).Tag
}

function Get-GitShortSha([string]$Dir) {
  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try {
    $sha = & git -C $Dir rev-parse --short HEAD 2>$null
    if ($LASTEXITCODE -eq 0 -and $sha) { return ($sha | Select-Object -First 1).Trim() }
    return ""
  } finally {
    $ErrorActionPreference = $prevEap
  }
}


$AllProviders = @("claude", "codex", "antigravity", "cursor", "opencode", "zcode")

function Get-ProviderAgentsDir([string]$P) {
  switch ($P) {
    "claude"      { return Join-Path (Join-Path $HomeDir ".claude") "agents" }
    "codex"       { return Join-Path (Join-Path $HomeDir ".codex") "agents" }
    "antigravity" { return Join-Path (Join-Path (Join-Path $HomeDir ".gemini") "config") "agents" }
    "cursor"      { return Join-Path (Join-Path $HomeDir ".cursor") "agents" }
    "opencode"    { return Join-Path (Join-Path (Join-Path $HomeDir ".config") "opencode") "agents" }
    "zcode"       { return Join-Path (Join-Path $HomeDir ".zcode") "agents" }
  }
}

function Get-ProviderAgentExt([string]$P) { if ($P -eq "codex") { return "toml" } return "md" }

function Get-ProviderAgentTarget([string]$P, [string]$Name) {
  if ($P -eq "claude") { return Join-Path (Join-Path $Dest "subagents") "$Name.md" }
  return Join-Path (Join-Path (Join-Path (Join-Path $Dest "subagents") ".rendered") $P) ("agent-add-$Name." + (Get-ProviderAgentExt $P))
}

# True if provider $P still has at least one subagent (symlink or marked copy) created by agent-add.
function Test-ProviderInstalled([string]$P) {
  $dir = Get-ProviderAgentsDir $P
  $ext = Get-ProviderAgentExt $P
  foreach ($name in $Subagents) {
    $link = Join-Path $dir "agent-add-$name.$ext"
    if (-not (Test-Exists $link)) { continue }
    if (Test-ReparsePoint $link) {
      $want = ([System.IO.Path]::GetFullPath((Get-ProviderAgentTarget $P $name))).TrimEnd('\').TrimEnd('/')
      if ((Get-LinkTarget $link) -ieq $want) { return $true }
    } elseif (Test-Path -LiteralPath ($link + $FileMarkerSuffix)) {
      return $true
    }
  }
  return $false
}



# Local paths become absolute so a later check from another directory still finds them.
# scheme:// and scp-like git@host:path are left unchanged.
function ConvertTo-NormalizedRepo([string]$RepoUrl) {
  if ($RepoUrl -match '://') { return $RepoUrl }
  # Windows drive paths are local, not scp-like.
  if ($RepoUrl -match '^[A-Za-z]:[\\/]') { return $RepoUrl }
  # Git treats the URL as scp-like when a colon appears before the first slash.
  $prefix = ($RepoUrl -split '/', 2)[0]
  if ($prefix.Contains(':')) { return $RepoUrl }
  if ([System.IO.Path]::IsPathRooted($RepoUrl)) { return $RepoUrl }
  $base = (Get-Location).ProviderPath
  return [System.IO.Path]::GetFullPath((Join-Path $base $RepoUrl))
}

# Drop user:password credentials from scheme:// URLs. Keep git@host and ssh://git@host.
function ConvertTo-SafeRepo([string]$RepoUrl) {
  if ($RepoUrl -notmatch '^([A-Za-z][A-Za-z0-9+.-]*)://([^/]*)(/.*)?$') { return $RepoUrl }
  $scheme = $Matches[1]
  $authority = $Matches[2]
  $path = $Matches[3]
  $at = $authority.LastIndexOf('@')
  if ($at -lt 0) { return $RepoUrl }
  $userinfo = $authority.Substring(0, $at)
  $hostpart = $authority.Substring($at + 1)
  $schemeLc = $scheme.ToLowerInvariant()
  if (($schemeLc -eq 'ssh' -or $schemeLc -eq 'git+ssh') -and ($userinfo -notmatch ':')) {
    return $RepoUrl
  }
  return "$scheme" + "://" + $hostpart + $path
}

function Get-StoredRepo {
  $repoFile = Join-Path $Dest "REPO"
  if (-not (Test-Path -LiteralPath $repoFile -PathType Leaf)) { return "" }
  $line = ((Get-Content -LiteralPath $repoFile -TotalCount 1) | ForEach-Object { "$_".Trim() })
  if (-not $line) { return "" }
  return (ConvertTo-SafeRepo $line)
}

function Save-Repo {
  $repoFile = Join-Path $Dest "REPO"
  if ($From) {
    if (Test-Path -LiteralPath $repoFile) { Remove-Item -LiteralPath $repoFile -Force }
    return
  }
  $saved = ConvertTo-SafeRepo (ConvertTo-NormalizedRepo $Repo)
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($repoFile, "$saved`n", $utf8NoBom)
}

# ---- Update check and update -------------------------------------------------

# Latest vX.Y.Z tag, or "" when none. Throws when the remote cannot be reached.
function Get-LatestReleaseTag([string]$RepoUrl) {
  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try {
    $raw = & git ls-remote --tags --refs $RepoUrl "v*" 2>$null
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $prevEap
  }
  if ($code -ne 0) { throw "install.ps1: could not reach $RepoUrl to check the latest release (network?)" }
  $versions = @()
  foreach ($line in @($raw)) {
    $parts = ("$line" -split '\s+')
    if ($parts.Length -ge 2 -and $parts[1] -match '^refs/tags/(v(\d+\.\d+\.\d+))$') {
      $versions += [PSCustomObject]@{ Tag = $Matches[1]; Ver = [version]$Matches[2] }
    }
  }
  if ($versions.Count -eq 0) { return "" }
  return ($versions | Sort-Object -Property Ver -Descending | Select-Object -First 1).Tag
}

function Get-InstalledVersionLabel {
  $verFile = Join-Path $Dest "VERSION"
  if (-not (Test-Path -LiteralPath $verFile -PathType Leaf)) {
    throw "install.ps1: no agent-add installation found ($verFile is missing)"
  }
  return ((Get-Content -LiteralPath $verFile -TotalCount 1) | ForEach-Object { "$_".Trim() })
}

# The installed release tag, or "" when the install is not from a release.
function Get-InstalledRelease([string]$Label) {
  $first = ($Label -split '\s+')[0]
  if ($first -match '^v\d+\.\d+\.\d+$') { return $first }
  return ""
}

function Get-InstalledProviders {
  return @($AllProviders | Where-Object { Test-ProviderInstalled $_ })
}

function Set-ProviderPaths([string]$P) {
  $script:Provider = $P
  $script:AgentExt = "md"
  switch ($P) {
    "claude"      { $script:Link = Join-Path (Join-Path (Join-Path $HomeDir ".claude") "skills") $SkillName; $script:AgentsDir = Join-Path (Join-Path $HomeDir ".claude") "agents" }
    "codex"       { $script:Link = Join-Path (Join-Path (Join-Path $HomeDir ".agents") "skills") $SkillName; $script:AgentsDir = Join-Path (Join-Path $HomeDir ".codex") "agents"; $script:AgentExt = "toml" }
    "antigravity" { $script:Link = Join-Path (Join-Path (Join-Path (Join-Path $HomeDir ".gemini") "config") "skills") $SkillName; $script:AgentsDir = Join-Path (Join-Path (Join-Path $HomeDir ".gemini") "config") "agents" }
    "cursor"      { $script:Link = Join-Path (Join-Path (Join-Path $HomeDir ".cursor") "skills") $SkillName; $script:AgentsDir = Join-Path (Join-Path $HomeDir ".cursor") "agents" }
    "opencode"    { $script:Link = Join-Path (Join-Path (Join-Path (Join-Path $HomeDir ".config") "opencode") "skills") $SkillName; $script:AgentsDir = Join-Path (Join-Path (Join-Path $HomeDir ".config") "opencode") "agents" }
    "zcode"       { $script:Link = Join-Path (Join-Path (Join-Path $HomeDir ".agents") "skills") $SkillName; $script:AgentsDir = Join-Path (Join-Path $HomeDir ".zcode") "agents" }
  }
}

# Same third-party pre-check as install, for every installed provider, before changing anything.
function Assert-ProvidersAvailable([string[]]$Providers) {
  $saved = $Provider
  foreach ($p in $Providers) {
    Set-ProviderPaths $p
    if ((Test-Exists $Link) -and (-not (Test-ManagedLink))) {
      if (Test-ReparsePoint $Link) {
        throw "install.ps1: $Link is a link to $(Get-LinkTarget $Link), not created by agent-add; move it away and re-run"
      }
      throw "install.ps1: $Link exists and was not created by agent-add; move it away and re-run"
    }
    foreach ($name in $Subagents) { Assert-AgentAvailable $name }
  }
  Set-ProviderPaths $saved
}

if ($CheckUpdate -or $Update) {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "install.ps1: git is required to check releases" }
  if (-not $RepoExplicit) {
    $savedRepo = Get-StoredRepo
    if ($savedRepo) { $Repo = $savedRepo }
  }
  $Repo = ConvertTo-NormalizedRepo $Repo
  $label = Get-InstalledVersionLabel
  $current = Get-InstalledRelease $label
  $latest = Get-LatestReleaseTag $Repo

  if ($CheckUpdate) {
    Write-Host "installed: $label"
    if (-not $latest) {
      Write-Host "no release published yet"
    } elseif (-not $current) {
      Write-Host "latest release: $latest"
      Write-Host "installed from a non-release source; -Update will not switch automatically"
    } elseif ([version]$latest.Substring(1) -gt [version]$current.Substring(1)) {
      Write-Host "latest release: $latest"
      Write-Host "update available: $current -> $latest (run: ~/.agent-add/install.ps1 -Update)"
    } else {
      Write-Host "latest release: $latest"
      Write-Host "up to date"
    }
    exit 0
  }

  if (-not $current) {
    throw "install.ps1: installed from a non-release source ($label); not updating automatically. Reinstall explicitly, e.g. .\install.ps1 -Ref <tag> or .\install.ps1 -From <dir>"
  }
  if ((-not $latest) -or (-not ([version]$latest.Substring(1) -gt [version]$current.Substring(1)))) {
    Write-Host "already on the latest release ($label); nothing changed"
    exit 0
  }

  $providers = @(Get-InstalledProviders)
  if ($providers.Count -eq 0) { throw "install.ps1: no installed provider found in $Dest; reinstall explicitly" }
  Assert-ProvidersAvailable $providers

  # Fetch the latest release and run that release's own installer, so kit items
  # or subagents added by the new release are installed. -Ref keeps VERSION as the tag.
  # The fetched copy is outside ~/.agent-add, so replacing the kit cannot break this run.
  $updateTmp = Join-Path ([System.IO.Path]::GetTempPath()) ("agent-add-update-" + [System.Guid]::NewGuid().ToString("N"))
  New-Item -ItemType Directory -Path $updateTmp -Force | Out-Null
  try {
    $src = Join-Path $updateTmp "repo"
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
      $cloneErr = & git clone --quiet --depth 1 --branch $latest $Repo $src 2>&1
      $cloneCode = $LASTEXITCODE
    } finally {
      $ErrorActionPreference = $prevEap
    }
    if ($cloneCode -ne 0) {
      if ($cloneErr) { Write-Host ($cloneErr | Out-String) }
      throw "install.ps1: could not fetch release $latest from $Repo"
    }
    $releaseInstaller = Join-Path $src "install.ps1"
    if (-not (Test-Path -LiteralPath $releaseInstaller -PathType Leaf)) {
      throw "install.ps1: release $latest does not contain install.ps1"
    }
    $exe = (Get-Process -Id $PID).Path
    $policy = (Get-ExecutionPolicy).ToString()
    foreach ($p in $providers) {
      $prevEap = $ErrorActionPreference
      $ErrorActionPreference = "Continue"
      try {
        $childOut = & $exe -NoProfile -ExecutionPolicy $policy -File $releaseInstaller -Repo $Repo -Ref $latest -Provider $p 2>&1
        $childCode = $LASTEXITCODE
      } finally {
        $ErrorActionPreference = $prevEap
      }
      if ($childCode -ne 0) {
        if ($childOut) { Write-Host ($childOut | Out-String) }
        throw "install.ps1: update failed for provider $p (exit $childCode)"
      }
    }
  } finally {
    if (Test-Path -LiteralPath $updateTmp) { Remove-Item -LiteralPath $updateTmp -Recurse -Force -ErrorAction SilentlyContinue }
  }
  $newLabel = ((Get-Content -LiteralPath (Join-Path $Dest "VERSION") -TotalCount 1) | ForEach-Object { "$_".Trim() })
  Write-Host "updated agent-add: $label -> $newLabel (providers: $($providers -join ' '))"
  exit 0
}

if ($Uninstall) {
  # Provider-scoped: remove only this provider's managed links and rendered files.
  $sibling = ""
  if ($Provider -eq "codex") { $sibling = "zcode" } elseif ($Provider -eq "zcode") { $sibling = "codex" }
  if ($sibling -and (Test-ProviderInstalled $sibling)) {
    Write-Host "kept ${Link}: still used by $sibling"
  } else {
    Remove-ManagedLink
  }
  foreach ($name in $Subagents) { Remove-ManagedAgent $name }
  $renderedDir = Join-Path (Join-Path (Join-Path $Dest "subagents") ".rendered") $Provider
  if ($Provider -ne "claude" -and (Test-Path -LiteralPath $renderedDir)) {
    Remove-Item -LiteralPath $renderedDir -Recurse -Force
    Write-Host "removed $renderedDir"
  }
  $remaining = @($AllProviders | Where-Object { $_ -ne $Provider -and (Test-ProviderInstalled $_) })
  if ($remaining.Count -gt 0) {
    Write-Host "kept kit files in ${Dest}: still used by $($remaining -join ', ')"
    exit 0
  }
  if (Test-Path -LiteralPath $Dest) {
    foreach ($item in $KitItems) {
      $p = Join-Path $Dest $item
      if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
    }
    $verFile = Join-Path $Dest "VERSION"
    if (Test-Path -LiteralPath $verFile) { Remove-Item -LiteralPath $verFile -Force }
    $repoFile = Join-Path $Dest "REPO"
    if (Test-Path -LiteralPath $repoFile) { Remove-Item -LiteralPath $repoFile -Force }
    Write-Host "removed kit files from $Dest (kept cache/, wikis/ and projects/ if present)"
  }
  exit 0
}

# Pre-flight: refuse before changing anything if any target path belongs to someone else.
if ((Test-Exists $Link) -and (-not (Test-ManagedLink))) {
  if (Test-ReparsePoint $Link) {
    throw "install.ps1: $Link is a link to $(Get-LinkTarget $Link), not created by agent-add; move it away and re-run"
  }
  throw "install.ps1: $Link exists and was not created by agent-add; move it away and re-run"
}
foreach ($name in $Subagents) { Assert-AgentAvailable $name }

$Tmp = $null
try {
  $VersionLabel = ""
  if ($From) {
    if (-not (Test-Path -LiteralPath $From -PathType Container)) {
      throw "install.ps1: -From directory does not exist: $From"
    }
    $Src = $From
    $sha = Get-GitShortSha $Src
    if ($sha) { $VersionLabel = "local ($sha)" } else { $VersionLabel = "local" }
  } else {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
      throw "install.ps1: git is required to clone $Repo (or pass -From <dir>)"
    }
    $Tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("agent-add-" + [System.Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $Tmp -Force | Out-Null
    $Src = Join-Path $Tmp "repo"

    $ResolvedRef = $Ref
    if (-not $ResolvedRef) {
      $ResolvedRef = Resolve-LatestTag $Repo
      if (-not $ResolvedRef) { $ResolvedRef = "main" }
    }

    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & git clone --quiet --depth 1 --branch $ResolvedRef $Repo $Src 2>$null
    $cloneCode = $LASTEXITCODE
    $ErrorActionPreference = $prevEap

    if ($cloneCode -ne 0) {
      if (Test-Path -LiteralPath $Src) { Remove-Item -LiteralPath $Src -Recurse -Force }
      & git clone --quiet $Repo $Src
      if ($LASTEXITCODE -ne 0) { throw "install.ps1: git clone failed (exit $LASTEXITCODE)" }
      & git -C $Src checkout --quiet $ResolvedRef
      if ($LASTEXITCODE -ne 0) { throw "install.ps1: git checkout '$ResolvedRef' failed (exit $LASTEXITCODE)" }
    }

    $sha = Get-GitShortSha $Src
    if ($sha) { $VersionLabel = "$ResolvedRef ($sha)" } else { $VersionLabel = $ResolvedRef }
  }

  $workerSkill = Join-Path (Join-Path (Join-Path $Src "roles") "worker") "SKILL.md"
  if (-not (Test-Path -LiteralPath $workerSkill -PathType Leaf)) {
    throw "install.ps1: $Src does not look like an agent-add checkout (missing roles/worker/SKILL.md)"
  }
  foreach ($name in $Subagents) {
    $subFile = Join-Path (Join-Path $Src "subagents") "$name.md"
    if (-not (Test-Path -LiteralPath $subFile -PathType Leaf)) {
      throw "install.ps1: $Src does not look like an agent-add checkout (missing subagents/$name.md)"
    }
  }

  New-Item -ItemType Directory -Path $Dest -Force | Out-Null
  foreach ($item in $KitItems) {
    $s = Join-Path $Src $item
    if (Test-Path -LiteralPath $s) {
      $d = Join-Path $Dest $item
      if ($item -eq "subagents" -and (Test-Path -LiteralPath $d -PathType Container)) {
        # Keep subagents/.rendered/<other-provider>/ so other installed providers keep working.
        Get-ChildItem -LiteralPath $d -Force | Where-Object { $_.Name -ne ".rendered" } | ForEach-Object {
          Remove-Item -LiteralPath $_.FullName -Recurse -Force
        }
        Get-ChildItem -LiteralPath $s -Force | ForEach-Object {
          Copy-Item -LiteralPath $_.FullName -Destination $d -Recurse -Force
        }
      } else {
        if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
        Copy-Item -LiteralPath $s -Destination $d -Recurse -Force
      }
    }
  }
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText((Join-Path $Dest "VERSION"), "$VersionLabel`n", $utf8NoBom)
  Save-Repo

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

  # Refresh other providers' rendered files from the updated canonical subagents.
  $renderedRoot = Join-Path (Join-Path $Dest "subagents") ".rendered"
  if (Test-Path -LiteralPath $renderedRoot -PathType Container) {
    foreach ($p in $AllProviders) {
      if ($p -ne $Provider -and $p -ne "claude" -and (Test-Path -LiteralPath (Join-Path $renderedRoot $p) -PathType Container)) {
        foreach ($name in $Subagents) { Render-Agent $name $p }
      }
    }
  }

  Write-Host "installed agent-add ($VersionLabel) in $Dest for provider $Provider"
} finally {
  if ($Tmp -and (Test-Path -LiteralPath $Tmp)) { Remove-Item -LiteralPath $Tmp -Recurse -Force }
}
