<#
   Gets the WebView2 run time bootstrapper (MicrosoftEdgeWebView2Setup.exe) that a bootstrapper installs, and checks that it is
   the correct one. The report browser of WBFL::ReportManager (EAF) uses the WebView2 (Evergreen) run time.

   It is Microsoft's small "Evergreen Bootstrapper": when it runs, it downloads and installs the latest WebView2 run time for
   the computer's platform, so the computer needs an internet connection then. It isn't tied to a version of the run time, so
   it doesn't have to be the newest one; the script gets a new copy each time so the installer has a recent one.

   It downloads the file from Microsoft. When the download fails, the copy already at -Destination is used if it passes the
   checks (so a release can be built when the download fails):
      - it has a valid signature from Microsoft
      - it is Microsoft's Edge Update setup program (the WebView2 bootstrapper is one)
   When none passes, the exit code is 1.

   With -VerifyOnly, nothing is downloaded or copied: it only checks -Destination (exit code 1 when a check fails).

   Used by BuildRelease.bat (get) and Installer\BootStrapper\BootStrapper.wixproj (verify), and by the BridgeLink Professional
   installer (UpdateBinFiles.bat and its BootStrapper.wixproj).

   powershell -NoProfile -ExecutionPolicy Bypass -File GetWebView2.ps1 -Destination Installer\BootStrapper\bin\x64\Release\MicrosoftEdgeWebView2Setup.exe [-VerifyOnly]
#>
param(
   [Parameter(Mandatory = $true)][string]$Destination,   # the MicrosoftEdgeWebView2Setup.exe the bootstrapper uses
   [string]$Url = 'https://go.microsoft.com/fwlink/p/?LinkId=2124703',   # Microsoft's link to the Evergreen Bootstrapper
   [switch]$VerifyOnly
)

$ErrorActionPreference = 'Stop'
# The module isn't found by name when this is started from PowerShell 7 (it passes on its PSModulePath)
Import-Module "$PSHOME\Modules\Microsoft.PowerShell.Security\Microsoft.PowerShell.Security.psd1"

# Why a file isn't the WebView2 bootstrapper, or nothing when it is
function Get-WebView2Problem([string]$Path)
{
   if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return 'the file was not found' }
   $signature = Get-AuthenticodeSignature -LiteralPath $Path
   if ($signature.Status -ne 'Valid') { return "its signature is not valid ($($signature.Status))" }
   if ($signature.SignerCertificate.Subject -notmatch '(^|, )O=Microsoft Corporation(,|$)') { return "it is not signed by Microsoft ($($signature.SignerCertificate.Subject))" }
   $description = (Get-Item -LiteralPath $Path).VersionInfo.FileDescription
   if ($description -notmatch '^Microsoft Edge Update Setup$') { return "it is not the WebView2 bootstrapper ($description)" }
}

function Get-FileVersionText([string]$Path) { return (Get-Item -LiteralPath $Path).VersionInfo.FileVersion }

$temp = $null
try
{
   if (-not $VerifyOnly)
   {
      $temp = Join-Path ([System.IO.Path]::GetTempPath()) ([System.IO.Path]::GetRandomFileName())
      New-Item -ItemType Directory $temp | Out-Null
      $download = Join-Path $temp 'MicrosoftEdgeWebView2Setup.exe'
      Write-Host "WebView2 run time: downloading $Url"
      & "$env:SystemRoot\System32\curl.exe" --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 20 --max-time 300 --output $download $Url
      if ($LASTEXITCODE -eq 0)
      {
         $problem = Get-WebView2Problem $download
         if ($problem) { Write-Host "WebView2 run time: warning: not using the download: $problem" }
         else
         {
            New-Item -ItemType Directory -Force (Split-Path $Destination) | Out-Null
            Copy-Item -LiteralPath $download -Destination $Destination -Force
            Write-Host "WebView2 run time: using the download (version $(Get-FileVersionText $Destination))"
         }
      }
      else { Write-Host "WebView2 run time: warning: the download failed (curl exit code $LASTEXITCODE); using the copy from an earlier release, if there is one" }
   }

   # Check the file the bootstrapper uses
   $problem = Get-WebView2Problem $Destination
   if ($problem) { throw "$Destination can't be used: $problem. Run the script that prepares the release (BuildRelease.bat, or UpdateBinFiles.bat for BridgeLink Professional), with an internet connection." }
   Write-Host "WebView2 run time: $Destination is correct (version $(Get-FileVersionText $Destination), signed by Microsoft)"
   exit 0
}
catch
{
   # In the format Visual Studio shows in its Error List
   Write-Host "GetWebView2.ps1 : error WEBVIEW2: $($_.Exception.Message)"
   exit 1
}
finally
{
   if ($temp -and (Test-Path $temp)) { Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue }
}
