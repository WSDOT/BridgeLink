REM - Script to prepare for Release


REM - The version number comes from WBFL_VERSION_STRING in WBFL\Include\WBFLVersion.h
call %ARPDIR%\BridgeLink\GetVersion.bat
if errorlevel 1 exit /B 1
SET VERSION=%ARP_VERSION%

REM - Step 1. Update the documentation

cd %ARPDIR%\BridgeLink

call PublishDocumentation.bat



REM - Step 2. Update the binary files

cd %ARPDIR%\BridgeLink

call UpdateBinFiles.bat



REM - Step 3. Copy binaries to the release file tree

cd \ARP_RELEASE


mkdir Barlist\%VERSION%\bin

xcopy /E /I /Y %ARPDIR%\Barlist\bin\* Barlist\%VERSION%\bin

REM - The standalone Barlist program isn't installed. Remove copies that were staged before (xcopy doesn't delete files)
for %%f in (Barlist.exe BarlistDriver.exe) do if exist Barlist\%VERSION%\bin\x64\%%f del /F /Q Barlist\%VERSION%\bin\x64\%%f



mkdir BEToolbox\%VERSION%\bin

xcopy /E /I /Y %ARPDIR%\BEToolbox\bin\* BEToolbox\%VERSION%\bin



mkdir BridgeLink\%VERSION%\bin

xcopy /E /I /Y  %ARPDIR%\BridgeLink\bin\* BridgeLink\%VERSION%\bin



mkdir PGSuper\%VERSION%\bin

xcopy /E /I /Y  %ARPDIR%\PGSuper\bin\* PGSuper\%VERSION%\bin
xcopy /E /I /Y  %ARPDIR%\PGSuperIfcExtensions\bin\* PGSuper\%VERSION%\bin



mkdir XBeamRate\%VERSION%\bin

xcopy /E /I /Y  %ARPDIR%\XBeamRate\bin\* XBeamRate\%VERSION%\bin



mkdir WBFL\%VERSION%\bin

xcopy /E /I /Y  %ARPDIR%\WBFL\bin\* WBFL\%VERSION%\bin



REM - Step 4. Check that our binaries in the release file tree have the version number in WBFLVersion.h
REM -         (warnings only: the tree can hold old files the installers don't use; the installer build checks its package)

powershell -NoProfile -ExecutionPolicy Bypass -File %ARPDIR%\BridgeLink\CheckVersions.ps1 -WarnOnly -Path "\ARP_RELEASE\Barlist\%VERSION%\bin;\ARP_RELEASE\BEToolbox\%VERSION%\bin;\ARP_RELEASE\BridgeLink\%VERSION%\bin;\ARP_RELEASE\PGSuper\%VERSION%\bin;\ARP_RELEASE\XBeamRate\%VERSION%\bin;\ARP_RELEASE\WBFL\%VERSION%\bin"



REM - Step 5. Get the VC++ run time, which the bootstrapper installs: downloads the latest version from Microsoft (or uses
REM -         Visual Studio's copy) and checks that it is signed by Microsoft and is new enough for the toolset BridgeLink is
REM -         built with and for the binaries in the release file tree

cd %ARPDIR%\BridgeLink

powershell -NoProfile -ExecutionPolicy Bypass -File %ARPDIR%\BridgeLink\GetVCRedist.ps1 -Path "\ARP_RELEASE\*\%VERSION%\bin" -Destination %ARPDIR%\BridgeLink\Installer\BootStrapper\bin\x64\Release\vc_redist.x64.exe
if errorlevel 1 (
   echo *** The VC++ run time could not be updated; see the error above. Don't build the installer. ***
   exit /B 1
)

REM - Step 6. Get the WebView2 run time bootstrapper, which the bootstrapper installs when a computer doesn't have the run time:
REM -         downloads it from Microsoft (or keeps the copy from an earlier release when the download fails) and checks that it
REM -         is signed by Microsoft

powershell -NoProfile -ExecutionPolicy Bypass -File %ARPDIR%\BridgeLink\GetWebView2.ps1 -Destination %ARPDIR%\BridgeLink\Installer\BootStrapper\bin\x64\Release\MicrosoftEdgeWebView2Setup.exe
if errorlevel 1 (
   echo *** The WebView2 run time could not be updated; see the error above. Don't build the installer. ***
   exit /B 1
)



REM - Step 7. Build the installers (EXE) for WSDOT and TxDOT (BuildInstallers.bat). The repositories aren't tagged: run Tag.bat
REM -         for a release (see Release Procedures.md)

call %ARPDIR%\BridgeLink\BuildInstallers.bat
if errorlevel 1 exit /B 1
