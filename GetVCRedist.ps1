<#
   Gets the VC++ run time installer (vc_redist.x64.exe) that a bootstrapper installs, and checks that it is the correct one.

   It downloads the latest version from Microsoft and also looks at the copies in the installed versions of Visual Studio
   (so a release can be built when the download fails). The newest one that passes these checks replaces -Destination:
      - it has a valid signature from Microsoft
      - it is the Visual C++ x64 redistributable
      - it is at least as new as the tools the binaries are built with. The minimum version is the newer of the version of
        the platform toolset in Visual Studio and the newest 14.x linker version of the binaries
        (every .dll and .exe) in the -Path folders
   When none passes, -Destination isn't changed and the exit code is 1.

   With -VerifyOnly, nothing is downloaded or copied: it only checks -Destination (exit code 1 when a check fails).

   Used by BuildRelease.bat (get) and Installer\BootStrapper\BootStrapper.wixproj (verify), and by the BridgeLink Professional
   installer (UpdateBinFiles.bat and its BootStrapper.wixproj).

   The platform toolset is the one BridgeLink is built with (PlatformToolset of -Project, Release|x64), so nothing needs to be
   changed here for another toolset. The toolset must be installed on this computer. The download is for all of the toolsets
   with version 14.x tools (v140, v141, v142, v143, v145, ...); the script stops when the tools have another major version.

   powershell -NoProfile -ExecutionPolicy Bypass -File GetVCRedist.ps1 -Path "\ARP_RELEASE\*\10.0.0.1\bin" -Destination Installer\BootStrapper\bin\x64\Release\vc_redist.x64.exe [-VerifyOnly]
#>
param(
   [Parameter(Mandatory = $true)][string]$Path,          # folders of the binaries, separated by semicolons (wildcards allowed)
   [Parameter(Mandatory = $true)][string]$Destination,   # the vc_redist.x64.exe the bootstrapper uses
   [string]$Project,                                     # default: BridgeLink.vcxproj, next to this script
   [string]$Toolset,                                     # default: PlatformToolset of -Project
   [string]$Url = 'https://aka.ms/vc14/vc_redist.x64.exe',
   [switch]$VerifyOnly
)

$ErrorActionPreference = 'Stop'
# Not a parameter default: with -File, $PSScriptRoot is empty there in Windows PowerShell 5.1
if (-not $Project) { $Project = Join-Path $PSScriptRoot 'BridgeLink.vcxproj' }
# The module isn't found by name when this is started from PowerShell 7 (it passes on its PSModulePath)
Import-Module "$PSHOME\Modules\Microsoft.PowerShell.Security\Microsoft.PowerShell.Security.psd1"

# The linker version in a binary's PE header, or $null when it isn't a PE file
function Get-LinkerVersion([string]$Path)
{
   $stream = [System.IO.File]::OpenRead($Path)
   try
   {
      $reader = New-Object System.IO.BinaryReader($stream)
      if ($stream.Length -lt 64 -or $reader.ReadUInt16() -ne 0x5A4D) { return $null }
      $stream.Position = 0x3C
      $pe = $reader.ReadInt32()
      if ($pe -lt 0 -or $pe + 28 -gt $stream.Length) { return $null }
      $stream.Position = $pe
      if ($reader.ReadUInt32() -ne 0x4550) { return $null }
      $stream.Position = $pe + 26   # signature (4), file header (20), magic (2)
      $major = $reader.ReadByte()
      $minor = $reader.ReadByte()
      return New-Object System.Version($major, $minor)
   }
   finally { $stream.Dispose() }
}

# The version of a vc_redist.x64.exe, without its revision
function Get-RedistVersion([string]$Path)
{
   $info = (Get-Item -LiteralPath $Path).VersionInfo
   return New-Object System.Version($info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart)
}

# Why a file isn't the correct redistributable, or nothing when it is
function Get-RedistProblem([string]$Path, [System.Version]$Minimum)
{
   if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return 'the file was not found' }
   $signature = Get-AuthenticodeSignature -LiteralPath $Path
   if ($signature.Status -ne 'Valid') { return "its signature is not valid ($($signature.Status))" }
   if ($signature.SignerCertificate.Subject -notmatch '(^|, )O=Microsoft Corporation(,|$)') { return "it is not signed by Microsoft ($($signature.SignerCertificate.Subject))" }
   # The program itself is always 32-bit; the platform of the run time it installs is in its description
   $description = (Get-Item -LiteralPath $Path).VersionInfo.FileDescription
   if ($description -notmatch 'Visual C\+\+.*Redistributable.*\(x64\)') { return "it is not the Visual C++ x64 redistributable ($description)" }
   $found = Get-RedistVersion $Path
   if ($found -lt $Minimum) { return "its version, $found, is older than $Minimum" }
}

# The platform toolset of a C++ project (Release|x64). MSBuild evaluates the project, so it can be set in a property sheet too.
function Get-PlatformToolset([string]$Path, [string]$VsWhere)
{
   if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "$Path was not found" }
   $msbuild = & $VsWhere -latest -prerelease -products * -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
   if (-not $msbuild) { throw 'MSBuild was not found in Visual Studio' }
   $output = @(& $msbuild $Path /nologo /p:Configuration=Release /p:Platform=x64 -getProperty:PlatformToolset)
   $value = "$output".Trim()
   if ($LASTEXITCODE -ne 0 -or $value -notmatch '^\w+$') { throw "The platform toolset of $Path could not be read: $value" }
   return $value
}

$temp = $null
try
{
   # The minimum version: first, the platform toolset's tools in Visual Studio
   $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
   if (-not (Test-Path $vswhere)) { throw "$vswhere was not found (is Visual Studio installed?)" }
   $vsFolders = @(& $vswhere -all -prerelease -products * -property installationPath)
   if (-not $Toolset)
   {
      $Toolset = Get-PlatformToolset $Project $vswhere
      Write-Host "VC++ run time: $Project is built with the $Toolset toolset"
   }
   # Not MSBuild's VCToolsVersion: for a toolset that isn't installed, that is the version of another toolset
   $minimum = $null
   foreach ($folder in $vsFolders)
   {
      $file = Join-Path $folder "VC\Auxiliary\Build\Microsoft.VCToolsVersion.$Toolset.default.txt"
      if (Test-Path $file)
      {
         $toolsVersion = [System.Version](Get-Content $file -Raw).Trim()
         if ($null -eq $minimum -or $toolsVersion -gt $minimum) { $minimum = $toolsVersion }
      }
   }
   if ($null -eq $minimum) { throw "The $Toolset platform toolset was not found in Visual Studio" }
   if ($minimum.Major -ne 14) { throw "The $Toolset toolset is version $minimum, and this script and Bundle.wxs are for the version 14 run time: update them for the new run time" }
   Write-Host "VC++ run time: the $Toolset toolset is version $minimum"

   # then the binaries. Other linkers (.NET, for example) have other major versions.
   $binaries = @()
   foreach ($p in ($Path -split ';' | Where-Object { $_ }))
   {
      $folders = @(Get-Item $p -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer })
      $found = @($folders | Get-ChildItem -Recurse -File | Where-Object { $_.Extension -in '.dll', '.exe' })
      if ($found.Count -eq 0) { throw "No binaries were found in $p (run the script that prepares the release: BuildRelease.bat, or UpdateBinFiles.bat for BridgeLink Professional)" }
      $binaries += $found
   }
   $newest = $binaries |
      ForEach-Object { [pscustomobject]@{ Name = $_.Name; Linker = Get-LinkerVersion $_.FullName } } |
      Where-Object { $_.Linker -and $_.Linker.Major -eq 14 } |
      Sort-Object Linker -Descending | Select-Object -First 1
   if ($newest)
   {
      Write-Host "VC++ run time: the newest linker version of $($binaries.Count) binaries is $($newest.Linker) ($($newest.Name))"
      if ($newest.Linker -gt $minimum) { $minimum = $newest.Linker }
   }
   Write-Host "VC++ run time: version $minimum or newer is needed"

   if (-not $VerifyOnly)
   {
      $candidates = @()

      $temp = Join-Path ([System.IO.Path]::GetTempPath()) ([System.IO.Path]::GetRandomFileName())
      New-Item -ItemType Directory $temp | Out-Null
      $download = Join-Path $temp 'vc_redist.x64.exe'
      Write-Host "VC++ run time: downloading $Url"
      & "$env:SystemRoot\System32\curl.exe" --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 20 --max-time 300 --output $download $Url
      if ($LASTEXITCODE -eq 0) { $candidates += [pscustomobject]@{ Path = $download; Source = $Url } }
      else { Write-Host "VC++ run time: warning: the download failed (curl exit code $LASTEXITCODE); using Visual Studio's copy" }

      foreach ($folder in $vsFolders)
      {
         Get-ChildItem (Join-Path $folder 'VC\Redist\MSVC\*\vc_redist.x64.exe') -ErrorAction SilentlyContinue |
            ForEach-Object { $candidates += [pscustomobject]@{ Path = $_.FullName; Source = $_.FullName } }
      }

      # The newest correct one; the download when a copy in Visual Studio has the same version
      $best = $null
      foreach ($candidate in $candidates)
      {
         $problem = Get-RedistProblem $candidate.Path $minimum
         if ($problem) { Write-Host "VC++ run time: not using $($candidate.Source): $problem"; continue }
         $found = Get-RedistVersion $candidate.Path
         if ($null -eq $best -or $found -gt $best.Found) { $best = [pscustomobject]@{ Path = $candidate.Path; Source = $candidate.Source; Found = $found } }
      }
      if ($null -eq $best) { throw "No correct vc_redist.x64.exe was found. Check the internet connection, or update Visual Studio." }

      New-Item -ItemType Directory -Force (Split-Path $Destination) | Out-Null
      Copy-Item -LiteralPath $best.Path -Destination $Destination -Force
      Write-Host "VC++ run time: using version $($best.Found) from $($best.Source)"
   }

   # Check the file the bootstrapper uses
   $problem = Get-RedistProblem $Destination $minimum
   if ($problem) { throw "$Destination can't be used: $problem. Run the script that prepares the release (BuildRelease.bat, or UpdateBinFiles.bat for BridgeLink Professional)." }
   Write-Host "VC++ run time: $Destination is correct (version $(Get-RedistVersion $Destination), signed by Microsoft)"
   exit 0
}
catch
{
   # In the format Visual Studio shows in its Error List
   Write-Host "GetVCRedist.ps1 : error VCREDIST: $($_.Exception.Message)"
   exit 1
}
finally
{
   if ($temp -and (Test-Path $temp)) { Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue }
}
