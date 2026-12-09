REM - Builds the BridgeLink installers (EXE), for WSDOT (Release) and TxDOT, as Build > Batch Build does in Visual Studio:
REM - Rebuild of Installer\BridgeLinkInstaller.sln, which builds the BridgeLink package (MSI) and then the installer
REM - (BootStrapper project) for each configuration.
REM -
REM - BuildRelease.bat runs this after it prepares the installer build environment. Run it on its own to build the
REM - installers again from the files already staged in \ARP_RELEASE.
REM -
REM - The installers are in Installer\BootStrapper\bin\x64\Release and Installer\BootStrapper\bin\x64\TxDOT.
REM - Nothing is copied to \ARP_INSTALLERS and nothing is tagged (see Release Procedures.md).


REM - MSBuild of the newest Visual Studio (the one with the WiX Toolset extension)
SET VSWHERE="%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
SET MSBUILD=
for /f "usebackq delims=" %%m in (`%VSWHERE% -latest -prerelease -products * -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do if not defined MSBUILD SET MSBUILD="%%m"
if not defined MSBUILD (
   echo *** MSBuild was not found in Visual Studio. The installers were not built. ***
   exit /B 1
)


for %%c in (Release TxDOT) do (
   echo.
   echo ===== Building the %%c installer =====
   %MSBUILD% %ARPDIR%\BridgeLink\Installer\BridgeLinkInstaller.sln /t:Rebuild /p:Configuration=%%c /p:Platform=x64 /nologo /v:minimal
   if errorlevel 1 (
      echo *** The %%c installer could not be built; see the errors above. ***
      exit /B 1
   )
)

echo.
echo The installers are in %ARPDIR%\BridgeLink\Installer\BootStrapper\bin\x64\Release and %ARPDIR%\BridgeLink\Installer\BootStrapper\bin\x64\TxDOT
