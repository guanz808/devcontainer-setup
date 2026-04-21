# setup-devcontainer.ps1
# Run once on Windows to create the .devcontainer folder structure
# and write all config files for a feature-based dev environment.
# Usage: .\setup-devcontainer.ps1 -GitName "Jane Doe" -GitEmail "jane@example.com"
#        .\setup-devcontainer.ps1 -ProjectPath "C:\Projects\my-project" -GitName "Jane Doe" -GitEmail "jane@example.com"
#        .\setup-devcontainer.ps1 -ProjectPath "C:\Projects\my-project" -GitName "Jane Doe" -GitEmail "jane@example.com" -ReposPath "C:\Users\me\_repos"
#        .\setup-devcontainer.ps1 -Variant "data-science" -GitName "Jane Doe" -GitEmail "jane@example.com"
#        .\setup-devcontainer.ps1 -Variant "data-science" -GitName "Jane Doe" -GitEmail "jane@example.com" -PreviewDevcontainerJson

param(
    [string]$ProjectPath,

    [string]$GitName,

    [string]$GitEmail,

    [string]$ReposPath,

    [string]$Variant,

    [switch]$PreviewDevcontainerJson
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Step { param([string]$msg) Write-Host "`n>> $msg" -ForegroundColor Cyan }
function Write-Ok { param([string]$msg) Write-Host "   $msg" -ForegroundColor Green }
function Write-Info { param([string]$msg) Write-Host "   $msg" -ForegroundColor Gray }

Add-Type -AssemblyName System.Windows.Forms | Out-Null

$KnownVariants = @("default", "python-only", "data-science")

function ConvertTo-ConfigObject {
  param([Parameter(Mandatory = $true)]$Value)

  if ($null -eq $Value) {
    return $null
  }

  if ($Value -is [System.Collections.IDictionary]) {
    $table = [ordered]@{}
    foreach ($key in $Value.Keys) {
      $table[$key] = ConvertTo-ConfigObject -Value $Value[$key]
    }
    return $table
  }

  if ($Value -is [System.Management.Automation.PSCustomObject]) {
    $table = [ordered]@{}
    foreach ($property in $Value.PSObject.Properties) {
      $table[$property.Name] = ConvertTo-ConfigObject -Value $property.Value
    }
    return $table
  }

  if (($Value -is [System.Collections.IEnumerable]) -and -not ($Value -is [string])) {
    $items = @()
    foreach ($item in $Value) {
      $items += @(ConvertTo-ConfigObject -Value $item)
    }
    # Preserve empty arrays as [] instead of collapsing to null on function return.
    Write-Output -NoEnumerate $items
    return
  }

  return $Value
}

function Merge-Config {
  param(
    [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Base,
    [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Overlay,
    [string]$Path = ""
  )

  foreach ($key in $Overlay.Keys) {
    $currentPath = if ($Path) { "$Path.$key" } else { "$key" }

    if (-not $Base.Contains($key)) {
      $Base[$key] = ConvertTo-ConfigObject -Value $Overlay[$key]
      continue
    }

    $baseValue = $Base[$key]
    $overlayValue = $Overlay[$key]

    if (($baseValue -is [System.Collections.IDictionary]) -and ($overlayValue -is [System.Collections.IDictionary])) {
      $Base[$key] = Merge-Config -Base $baseValue -Overlay $overlayValue -Path $currentPath
      continue
    }

    if (($baseValue -is [System.Collections.IEnumerable]) -and -not ($baseValue -is [string]) -and
        ($overlayValue -is [System.Collections.IEnumerable]) -and -not ($overlayValue -is [string])) {
      if ($currentPath -eq "customizations.vscode.extensions" -or $currentPath -eq "mounts") {
        $merged = @($baseValue)
        foreach ($item in @($overlayValue)) {
          if (-not ($merged -contains $item)) {
            $merged += @($item)
          }
        }
        $Base[$key] = $merged
      }
      else {
        $Base[$key] = @($overlayValue)
      }
      continue
    }

    $Base[$key] = ConvertTo-ConfigObject -Value $overlayValue
  }

  return $Base
}

function Read-ConfigJson {
  param([Parameter(Mandatory = $true)][string]$Path)

  if (-not (Test-Path $Path)) {
    throw "Config file not found: $Path"
  }

  $raw = Get-Content -Path $Path -Raw
  if (-not $raw.Trim()) {
    return [ordered]@{}
  }

  return ConvertTo-ConfigObject -Value ($raw | ConvertFrom-Json -Depth 100)
}

function Get-VariantPythonPackages {
  param([Parameter(Mandatory = $true)][string]$VariantName)

  switch ($VariantName) {
    "data-science" {
      return @("numpy", "pandas", "matplotlib", "jupyterlab")
    }
    default {
      return @()
    }
  }
}

function Show-SetupInputDialog {
  param(
    [string]$InitialProjectPath,
    [string]$InitialReposPath,
    [string]$InitialGitName,
    [string]$InitialGitEmail,
    [string]$InitialVariant,
    [string[]]$AllowedVariants
  )

  $form = New-Object System.Windows.Forms.Form
  $form.Text = "Dev Container Setup"
  $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
  $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
  $form.MaximizeBox = $false
  $form.MinimizeBox = $false
  $form.Width = 780
  $form.Height = 360

  $label = New-Object System.Windows.Forms.Label
  $label.Left = 12
  $label.Top = 12
  $label.Width = 740
  $label.Text = "Enter setup details. All fields are required."

  $projectLabel = New-Object System.Windows.Forms.Label
  $projectLabel.Left = 12
  $projectLabel.Top = 44
  $projectLabel.Width = 120
  $projectLabel.Text = "ProjectPath"

  $projectTextBox = New-Object System.Windows.Forms.TextBox
  $projectTextBox.Left = 138
  $projectTextBox.Top = 40
  $projectTextBox.Width = 520
  if ($InitialProjectPath) { $projectTextBox.Text = $InitialProjectPath }

  $projectBrowseButton = New-Object System.Windows.Forms.Button
  $projectBrowseButton.Left = 666
  $projectBrowseButton.Top = 38
  $projectBrowseButton.Width = 92
  $projectBrowseButton.Text = "Browse..."
  # Helper: load setup.config.json from a given project path and fill empty fields
  $loadConfigIntoDialog = {
    param([string]$path)
    $cfgPath = Join-Path $path.Trim() "setup.config.json"
    if (-not (Test-Path $cfgPath)) { return }
    try {
      $cfg = Read-ConfigJson -Path $cfgPath
      if (-not $reposTextBox.Text    -and $cfg.Contains("ReposPath")) { $reposTextBox.Text    = $cfg["ReposPath"] }
      if (-not $gitNameTextBox.Text  -and $cfg.Contains("GitName"))   { $gitNameTextBox.Text  = $cfg["GitName"] }
      if (-not $gitEmailTextBox.Text -and $cfg.Contains("GitEmail"))  { $gitEmailTextBox.Text = $cfg["GitEmail"] }
      if ($cfg.Contains("Variant") -and $AllowedVariants -contains $cfg["Variant"]) {
        $variantComboBox.SelectedItem = $cfg["Variant"]
      }
    } catch {}
  }

  $projectTextBox.Add_Leave({
    if ($projectTextBox.Text.Trim()) {
      & $loadConfigIntoDialog $projectTextBox.Text
    }
  })

  $projectBrowseButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Select project folder (ProjectPath)"
    $dialog.ShowNewFolderButton = $true
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
      $projectTextBox.Text = $dialog.SelectedPath
      & $loadConfigIntoDialog $dialog.SelectedPath
    }
  })

  $reposLabel = New-Object System.Windows.Forms.Label
  $reposLabel.Left = 12
  $reposLabel.Top = 84
  $reposLabel.Width = 120
  $reposLabel.Text = "ReposPath"

  $reposTextBox = New-Object System.Windows.Forms.TextBox
  $reposTextBox.Left = 138
  $reposTextBox.Top = 80
  $reposTextBox.Width = 520
  if ($InitialReposPath) { $reposTextBox.Text = $InitialReposPath }

  $reposBrowseButton = New-Object System.Windows.Forms.Button
  $reposBrowseButton.Left = 666
  $reposBrowseButton.Top = 78
  $reposBrowseButton.Width = 92
  $reposBrowseButton.Text = "Browse..."
  $reposBrowseButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Select repos/projects folder to mount inside the container using the folder name"
    $dialog.ShowNewFolderButton = $true
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
      $reposTextBox.Text = $dialog.SelectedPath
    }
  })

  $gitNameLabel = New-Object System.Windows.Forms.Label
  $gitNameLabel.Left = 12
  $gitNameLabel.Top = 124
  $gitNameLabel.Width = 120
  $gitNameLabel.Text = "GitName"

  $gitNameTextBox = New-Object System.Windows.Forms.TextBox
  $gitNameTextBox.Left = 138
  $gitNameTextBox.Top = 120
  $gitNameTextBox.Width = 620
  if ($InitialGitName) { $gitNameTextBox.Text = $InitialGitName }

  $gitEmailLabel = New-Object System.Windows.Forms.Label
  $gitEmailLabel.Left = 12
  $gitEmailLabel.Top = 164
  $gitEmailLabel.Width = 120
  $gitEmailLabel.Text = "GitEmail"

  $gitEmailTextBox = New-Object System.Windows.Forms.TextBox
  $gitEmailTextBox.Left = 138
  $gitEmailTextBox.Top = 160
  $gitEmailTextBox.Width = 620
  if ($InitialGitEmail) { $gitEmailTextBox.Text = $InitialGitEmail }

  $variantLabel = New-Object System.Windows.Forms.Label
  $variantLabel.Left = 12
  $variantLabel.Top = 204
  $variantLabel.Width = 120
  $variantLabel.Text = "Variant"

  $variantComboBox = New-Object System.Windows.Forms.ComboBox
  $variantComboBox.Left = 138
  $variantComboBox.Top = 200
  $variantComboBox.Width = 240
  $variantComboBox.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
  foreach ($variantName in $AllowedVariants) {
    [void]$variantComboBox.Items.Add($variantName)
  }
  if ($InitialVariant -and $AllowedVariants -contains $InitialVariant) {
    $variantComboBox.SelectedItem = $InitialVariant
  }
  else {
    $variantComboBox.SelectedItem = "default"
  }

  $okButton = New-Object System.Windows.Forms.Button
  $okButton.Left = 582
  $okButton.Top = 262
  $okButton.Width = 84
  $okButton.Text = "OK"
  $okButton.Add_Click({
    $projectValue = $projectTextBox.Text.Trim()
    $reposValue = $reposTextBox.Text.Trim()
    $gitNameValue = $gitNameTextBox.Text.Trim()
    $gitEmailValue = $gitEmailTextBox.Text.Trim()
    $variantValue = "$($variantComboBox.SelectedItem)".Trim()

    if (-not $projectValue -or -not $reposValue -or -not $gitNameValue -or -not $gitEmailValue -or -not $variantValue) {
      [System.Windows.Forms.MessageBox]::Show(
        "ProjectPath, ReposPath, GitName, GitEmail, and Variant are required.",
        "Missing Required Values",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Warning
      ) | Out-Null
      return
    }

    if (-not ($AllowedVariants -contains $variantValue)) {
      [System.Windows.Forms.MessageBox]::Show(
        "Variant must be one of: $($AllowedVariants -join ', ')",
        "Invalid Variant",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Warning
      ) | Out-Null
      return
    }

    $form.Tag = [ordered]@{
      ProjectPath = $projectValue
      ReposPath   = $reposValue
      GitName     = $gitNameValue
      GitEmail    = $gitEmailValue
      Variant     = $variantValue
    }
    $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Close()
  })

  $cancelButton = New-Object System.Windows.Forms.Button
  $cancelButton.Left = 674
  $cancelButton.Top = 262
  $cancelButton.Width = 84
  $cancelButton.Text = "Cancel"
  $cancelButton.Add_Click({
    $form.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Close()
  })

  $form.Controls.AddRange(@(
    $label,
    $projectLabel, $projectTextBox, $projectBrowseButton,
    $reposLabel, $reposTextBox, $reposBrowseButton,
    $gitNameLabel, $gitNameTextBox,
    $gitEmailLabel, $gitEmailTextBox,
    $variantLabel, $variantComboBox,
    $okButton, $cancelButton
  ))
  $form.AcceptButton = $okButton
  $form.CancelButton = $cancelButton

  $dialogResult = $form.ShowDialog()
  $result = $form.Tag
  $form.Dispose()

  if ($dialogResult -eq [System.Windows.Forms.DialogResult]::OK) {
    return $result
  }

  return $null
}

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition

# ── Load setup.config.json defaults from the project folder ───────────────────
# If ProjectPath is provided on the command line, look for a config file there.
# Command-line args always take priority over config file values.
if ($PSBoundParameters.ContainsKey('ProjectPath') -and $ProjectPath) {
  $setupConfigPath = Join-Path $ProjectPath.Trim() "setup.config.json"
  if (Test-Path $setupConfigPath) {
    Write-Info "Loading defaults from $setupConfigPath"
    $setupConfig = Read-ConfigJson -Path $setupConfigPath
    if (-not $PSBoundParameters.ContainsKey('GitName')   -and $setupConfig.Contains("GitName"))   { $GitName = $setupConfig["GitName"] }
    if (-not $PSBoundParameters.ContainsKey('GitEmail')  -and $setupConfig.Contains("GitEmail"))  { $GitEmail = $setupConfig["GitEmail"] }
    if (-not $PSBoundParameters.ContainsKey('ReposPath') -and $setupConfig.Contains("ReposPath")) { $ReposPath = $setupConfig["ReposPath"] }
    if (-not $PSBoundParameters.ContainsKey('Variant')   -and $setupConfig.Contains("Variant"))   { $Variant = $setupConfig["Variant"] }
  }
}

if ($ProjectPath) { $ProjectPath = $ProjectPath.Trim() }
if ($ReposPath)   { $ReposPath = $ReposPath.Trim() }
if ($GitName)     { $GitName = $GitName.Trim() }
if ($GitEmail)    { $GitEmail = $GitEmail.Trim() }
if ($Variant)     { $Variant = $Variant.Trim() }
if (-not $Variant) { $Variant = "default" }

$needsInputDialog = (-not $ProjectPath) -or (-not $GitName) -or (-not $GitEmail) -or (-not $ReposPath)
if ($needsInputDialog) {
  Write-Step "Collecting setup values in one dialog"
  $inputValues = Show-SetupInputDialog -InitialProjectPath $ProjectPath -InitialReposPath $ReposPath -InitialGitName $GitName -InitialGitEmail $GitEmail -InitialVariant $Variant -AllowedVariants $KnownVariants
  if ($null -eq $inputValues) {
    throw "Setup canceled by user."
  }

  $ProjectPath = $inputValues.ProjectPath
  $ReposPath = $inputValues.ReposPath
  $GitName = $inputValues.GitName
  $GitEmail = $inputValues.GitEmail
  $Variant = $inputValues.Variant
}

if (-not $ProjectPath) {
  throw "Setup canceled: ProjectPath is required and was not provided."
}

if (-not $GitName) {
  throw "Setup canceled: GitName is required and was not provided."
}

if (-not $GitEmail) {
  throw "Setup canceled: GitEmail is required and was not provided."
}

if (-not ($KnownVariants -contains $Variant)) {
  throw "Invalid Variant '$Variant'. Valid values: $($KnownVariants -join ', ')"
}

Write-Ok "Variant selected: $Variant"

if ($ReposPath) {
  Write-Ok "ReposPath selected: $ReposPath"
}
else {
  throw "ReposPath is required. Provide a Windows folder path to mount inside the container."
}

$reposPathTrimmedForLeaf = $ReposPath.TrimEnd([char]'\', [char]'/')
$reposFolderName = Split-Path -Leaf $reposPathTrimmedForLeaf
if (-not $reposFolderName) {
  throw "ReposPath must end with a valid folder name. Example: C:\Users\me\repos"
}
$reposContainerPath = "/$reposFolderName"
Write-Ok "Repos mount target inside container: $reposContainerPath"

# ── 1. Create project + .devcontainer folder ──────────────────────────────────
Write-Step "Creating project structure at $ProjectPath"
$devcontainerPath = Join-Path $ProjectPath ".devcontainer"
New-Item -ItemType Directory -Force -Path $devcontainerPath | Out-Null
Write-Ok "Created $devcontainerPath"

# ── 2. Write devcontainer.json (image + features, no Dockerfile) ─────────────
Write-Step "Writing .devcontainer/devcontainer.json"

$baseTemplatePath = Join-Path $scriptDir "templates\devcontainer.base.json"
$variantTemplatePath = Join-Path $scriptDir ("templates\variants\{0}.json" -f $Variant)

$baseConfig = Read-ConfigJson -Path $baseTemplatePath
$variantConfig = Read-ConfigJson -Path $variantTemplatePath
$devcontainerConfig = Merge-Config -Base $baseConfig -Overlay $variantConfig

$mounts = @()
if ($devcontainerConfig.Contains("mounts") -and $devcontainerConfig["mounts"]) {
  $mounts = @($devcontainerConfig["mounts"])
}

if ($ReposPath) {
  $reposPathForward = $ReposPath -replace '\\', '/'
  $reposMount = "source=$reposPathForward,target=$reposContainerPath,type=bind"
  if (-not ($mounts -contains $reposMount)) {
    $mounts += @($reposMount)
  }
  Write-Ok "Repos mount: $ReposPath -> $reposContainerPath"
}

$devcontainerConfig["mounts"] = $mounts
$devcontainerConfig["workspaceFolder"] = $reposContainerPath

if (-not $devcontainerConfig.Contains("customizations") -or -not ($devcontainerConfig["customizations"] -is [System.Collections.IDictionary])) {
  $devcontainerConfig["customizations"] = [ordered]@{}
}
$customizations = $devcontainerConfig["customizations"]

if (-not $customizations.Contains("vscode") -or -not ($customizations["vscode"] -is [System.Collections.IDictionary])) {
  $customizations["vscode"] = [ordered]@{}
}
$vscodeCustomization = $customizations["vscode"]

if (-not $vscodeCustomization.Contains("settings") -or -not ($vscodeCustomization["settings"] -is [System.Collections.IDictionary])) {
  $vscodeCustomization["settings"] = [ordered]@{}
}
$vscodeSettings = $vscodeCustomization["settings"]
$vscodeSettings["terminal.integrated.cwd"] = $reposContainerPath

$devcontainerJson = $devcontainerConfig | ConvertTo-Json -Depth 100

if ($PreviewDevcontainerJson) {
  Write-Step "Effective devcontainer.json preview"
  Write-Host $devcontainerJson
  Write-Info "Preview mode enabled. Exiting without writing files."
  return
}

$devcontainerJsonBytes = [System.Text.Encoding]::UTF8.GetBytes(($devcontainerJson -replace "`r`n", "`n"))
[System.IO.File]::WriteAllBytes((Join-Path $devcontainerPath "devcontainer.json"), $devcontainerJsonBytes)
Write-Ok "Written devcontainer.json (LF line endings)"

# ── 3. Write setup.sh ─────────────────────────────────────────────────────────
Write-Step "Writing .devcontainer/setup.sh"
$variantPackages = @(Get-VariantPythonPackages -VariantName $Variant)
$variantPipLine = ""
if ($variantPackages.Count -gt 0) {
  $variantPipLine = "python -m pip install " + ($variantPackages -join " ")
  Write-Ok "Variant Python packages: $($variantPackages -join ', ')"
}
$setupSh = @"
#!/bin/bash
set -euo pipefail

echo 'Setting up dev container...'

# Ensure mounted config volumes are writable by vscode.
mkdir -p /home/vscode/.config/gh
if command -v sudo >/dev/null 2>&1; then
  sudo chown -R vscode:vscode /home/vscode/.config/gh /home/vscode/.gitconfig-data 2>/dev/null || true
fi

git config --global user.name  "$GitName"
git config --global user.email "$GitEmail"
git config --global core.autocrlf false
git config --global core.eol lf

# Install Python developer packages for this workspace.
python -m pip install --upgrade pip
python -m pip install black pylint pytest
$variantPipLine

# Configure gh as Git credential helper (may fail if not yet logged in)
gh auth setup-git 2>/dev/null || echo 'gh auth setup-git skipped - run gh auth login first'

echo ''
echo 'Setup complete!'
echo 'NEXT STEP: run gh auth login in the container terminal'
"@
$setupShBytes = [System.Text.Encoding]::UTF8.GetBytes(($setupSh -replace "`r`n", "`n"))
[System.IO.File]::WriteAllBytes((Join-Path $devcontainerPath "setup.sh"), $setupShBytes)
Write-Ok "Written setup.sh (LF line endings)"

# ── 4. Write .gitattributes ───────────────────────────────────────────────────
Write-Step "Writing .gitattributes"
$gitattributes = @'
# Force LF for all text files
* text=auto eol=lf

*.py    text eol=lf
*.js    text eol=lf
*.ts    text eol=lf
*.json  text eol=lf
*.md    text eol=lf
*.yml   text eol=lf
*.yaml  text eol=lf
*.sh    text eol=lf

# Windows files keep CRLF
*.bat   text eol=crlf
*.cmd   text eol=crlf

# Binary - no conversion
*.png   binary
*.jpg   binary
*.gif   binary
*.ico   binary
*.zip   binary
*.whl   binary
'@
$gitattributesBytes = [System.Text.Encoding]::UTF8.GetBytes(($gitattributes -replace "`r`n", "`n"))
[System.IO.File]::WriteAllBytes((Join-Path $ProjectPath ".gitattributes"), $gitattributesBytes)
Write-Ok "Written .gitattributes (LF line endings)"

# ── 5. Write VS Code settings ─────────────────────────────────────────────────
Write-Step "Writing .vscode/settings.json"
$vscodePath = Join-Path $ProjectPath ".vscode"
New-Item -ItemType Directory -Force -Path $vscodePath | Out-Null
$vscodeSettings = @'
{
  "files.eol": "\n",
  "editor.formatOnSave": true,
  "editor.defaultFormatter": "ms-python.black-formatter",
  "[python]": {
    "editor.defaultFormatter": "ms-python.black-formatter"
  }
}
'@
$vscodeSettingsBytes = [System.Text.Encoding]::UTF8.GetBytes(($vscodeSettings -replace "`r`n", "`n"))
[System.IO.File]::WriteAllBytes((Join-Path $vscodePath "settings.json"), $vscodeSettingsBytes)
Write-Ok "Written .vscode/settings.json (LF line endings)"

# ── 6. Copy README to project folder ──────────────────────────────────────────
Write-Step "Copying README.md to project"
$sourceReadme = Join-Path $scriptDir "devcontainer-setup-readme.md"
if (Test-Path $sourceReadme) {
    Copy-Item -Path $sourceReadme -Destination (Join-Path $ProjectPath "README.md") -Force
    Write-Ok "Copied devcontainer-setup-readme.md -> README.md"
}
else {
    Write-Info "devcontainer-setup-readme.md not found next to script - skipping README"
}

# ── 7. Write setup.config.json to project folder ─────────────────────────────
Write-Step "Writing setup.config.json to project"
$setupConfigObj = [ordered]@{
  ProjectPath = $ProjectPath
  GitName     = $GitName
  GitEmail    = $GitEmail
  ReposPath   = $ReposPath
  Variant     = $Variant
}
$setupConfigJson = $setupConfigObj | ConvertTo-Json -Depth 5
$setupConfigBytes = [System.Text.Encoding]::UTF8.GetBytes(($setupConfigJson -replace "`r`n", "`n"))
[System.IO.File]::WriteAllBytes((Join-Path $ProjectPath "setup.config.json"), $setupConfigBytes)
Write-Ok "Written setup.config.json (re-run the script with -ProjectPath to restore these defaults)"

# ── Done ──────────────────────────────────────────────────────────────────────
Write-Step "All done!"
Write-Ok "Project scaffolded at $ProjectPath"
Write-Ok "This setup uses dev container features (no Dockerfile required)."
Write-Ok "Open the folder in VS Code and reopen in container."