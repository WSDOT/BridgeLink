Release Procedures
==================
This whitepaper documents the procedures for releasing the BridgeLink application suite.

**Building source for release**

Before BridgeLink can be released, the source files must be updated with version information and built.

***Unit and Regression Tests***

Before publishing a release, run the WBFL unit tests and the regression tests for all of the BridgeLink applications. Verify all tests pass and all issues are resolved.

***Update Copyright Notice***

Once a year, the copyright notice must be updated to the current year. Every source file contains the copyright notice and must be updated. Additionally, the DLL and EXE resources must have their copyright data updated as well (`LegalCopyright` in each `res\<name>.rc2` file, and copyright text in About dialogs). The easiest way to update the copyright date is to search and replace "Copyright © 1999-2026" with the correct ending year (of course, the ending year range will change so you actually need to search for the year range 1999-yyyy). Do this in both the WBFL and BridgeLinkComplete solutions. Don't change the files in `WBFL\Depreciated`, third-party code, or the license texts.

Keep each file's encoding when replacing. Most source files, and all `.rc` and `.rc2` files, are ANSI (code page 1252), where © is the byte A9; an editor that saves such a file as UTF-8 turns © into the replacement character, which then shows up as `ï¿½` (in 2026, about 270 files had it, including several version resources).

Commit the copyright update to GIT.

***Version Numbers***

Before releasing, the version number must be incremented (see `Version Numbers.md` for the x.y.z.b scheme). It is set in one place, `\ARP\WBFL\Include\WBFLVersion.h`. Change the four numbers and the string together:

    #define WBFL_VERSION_MAJOR   10
    #define WBFL_VERSION_MINOR   0
    #define WBFL_VERSION_HOTFIX  0
    #define WBFL_VERSION_BUILD   1
    #define WBFL_VERSION_STRING  "10.0.0.1"

The compile stops (a `static_assert` in the header) when the string doesn't match the numbers. As an example, when releasing the third beta of version 7.1.0, change `WBFL_VERSION_BUILD` to 3 and `WBFL_VERSION_STRING` to "7.1.0.3". Nothing else needs to be changed; everything gets the version from this header:

* **C++ code:** `_WBFL_VERSION` (major.minor.hotfix as one number, e.g. 1000 for 10.0.0) is computed from the numbers.
* **Version resources:** each project's `VS_VERSION_INFO` is in its `res\<name>.rc2` file and uses the macros (`FILEVERSION WBFL_VERSION_MAJOR,...` and `VALUE "FileVersion", WBFL_VERSION_STRING`). The resource editor doesn't open `.rc2` files, so it can't replace the macros with numbers. Edit a version resource in its `.rc2` file, in a text editor. A new project gets its version resource the same way (see `WBFL\FEA2D\FEA2D.rc` for a project with only a version resource).
* **Scripts:** `BuildRelease.bat`, `PublishDocumentation.bat`, `Tag.bat`, `PGSuper\Configurations\PublishConfigurations.bat`, and each documentation set's `BuildDocumentation.bat` call `\ARP\BridgeLink\GetVersion.bat`, which reads `WBFL_VERSION_STRING` and sets `ARP_VERSION` (x.y.z.b), `ARP_RELEASE_VERSION` (x.y.z), and `ARP_DOCUMENTATION_VERSION` (x.y). It also sets `ARP_RELEASE_KIND` (`beta` or `release`) from `_BETA_VERSION` in `BridgeLinkVersion.h`, by the same rule as `Installer\Version.props`.
* **Installer:** `Installer\BridgeLinkInstaller.wixproj` imports `Installer\Version.props`, which reads the header and `_BETA_VERSION` (see Beta/Production Releases) and defines the versions for the package name, the MSI product version (x.y.z), the release file tree folders (x.y.z.b), and the documentation folders (x.y). The installer's fragment scripts (`Installer\Scripts\Build*Fragments.js`) read the header too. Other installers built on BridgeLink can import `Version.props` the same way (its header lists what it defines).
* **Documentation:** each Doxygen configuration has `PROJECT_NUMBER = $(ARP_DOCUMENTATION_VERSION)` (Doxygen reads it from the environment, which `BuildDocumentation.bat` sets), and the links in `Documentation\src\index.md` to the other documentation sets have the placeholder `$(ARP_DOCUMENTATION_VERSION)`, which `Documentation\VersionFilter.ps1` replaces (a Doxygen input filter). Run `BuildDocumentation.bat` to build a documentation set; Doxygen run on its own leaves the version out.

`BuildRelease.bat` lists the binaries in the release file tree that don't have the version in `WBFLVersion.h` (`\ARP\BridgeLink\CheckVersions.ps1`; the tree can also hold old files that no installer uses), and the installer build does the same for the package it built (warnings in the build output). A binary that keeps its own version on purpose is listed in the script's `-Exclude` parameter (`Convert.dll`).

****Versioning the Installer Package****

The installer package name comes from `WBFLVersion.h` and `_BETA_VERSION` in `BridgeLinkVersion.h` (see Beta/Production Releases): `BridgeLink_x.y.z_Beta_b_<platform>_<configuration>.msi` for beta releases and `BridgeLink_x.y.z_<platform>_<configuration>.msi` for official releases. The installer (EXE) has the same name with `.exe`. Nothing needs to be changed in the installer project.

Don't change the output name on the project's Installer property page: Visual Studio saves `$(...)` typed there as `%24%28...%29`, and the packages are then named `BridgeLink_..._$(Platform)_$(Configuration).msi`.

****Documentation versioning****

The documentation version numbers use only the major and minor version numbers (x.y): the documentation for version 10.0.0 is the same as for 10.0.1, so it only changes with the major or minor version number. The documentation sets are built into `\ARP\BridgeLink\Docs\<set>\<x.y>`, the installer's fragment scripts install them from there, and `PublishDocumentation.bat` publishes them to the WSDOT server. All of it follows `WBFLVersion.h`; nothing needs to be changed by hand.

***Beta/Production Releases***

If this is a production (final) release, comment out the `_BETA_VERSION` macro in `BridgeLinkVersion.h`.

This macro causes certain debugging features to be compiled into Beta releases. We do not want these features in the final production release of the software. It also names the installer package (`_Beta_b` in the name for a beta release).

***Compile***

Once the version numbers are updated, rebuild the WBFL solution and then the BridgeLinkComplete solution (Release, x64). Use Build > Rebuild Solution, not Build Solution, and make sure that both finish without failed projects.

Build Solution only compiles the source files that Visual Studio finds to be out of date, and it can miss some. Before the 10.0.0 release, it didn't compile `BridgeAgent.cpp` after a member was added to a class in `BridgeAgentImp.h`, because the header was missing from the dependencies that Visual Studio had recorded for that file. `PGSuperBridgeAgent.dll` then had code for two different layouts of the class, and BridgeLink crashed when a PGSuper project was created. The version number checks can't find this problem.

**Preparing the installer build environment**

Before the installer can be built, the build environment must be prepared. This is made easy through script files. `BuildRelease.bat` builds and publishes the complete BridgeLink end user documentation set (`PublishDocumentation.bat`), copies all the files for the release into predefined locations for the BridgeLinkInstaller project (each repository's `UpdateBinFiles.bat` stages its files in its `bin` folder, and `BuildRelease.bat` copies them to `\ARP_RELEASE\<application>\<x.y.z.b>\bin`), checks the version numbers of the binaries there, gets the Visual C++ and WebView2 run times, and then builds the installers (see Building the installer). It doesn't copy the installers to `\ARP_INSTALLERS` or tag the repositories, so it can be used for test installers. The batch script does not publish PGSuper or PGSplice configurations (`PGSuper\Configurations\PublishConfigurations.bat`).

* Using a command prompt or PowerShell (as administrator), navigate to `\ARP\BridgeLink` and run `BuildRelease.bat`

The documentation is built from scratch each time, and only the files whose content changed are copied: `\ARP\BridgeLink\Docs` is updated with `\ARP\BridgeLink\SyncFolder.ps1`, and the WSDOT server is made the same as `\ARP\BridgeLink\Docs` with `robocopy /MIR` (it copies new and changed files and deletes the files the local copy doesn't have). Run `PublishDocumentation.bat /b` to build the documentation without publishing it.

When a release adds a run-time file (a DLL, a manifest, a data file), add it to the repository's `UpdateBinFiles.bat` and to the installer's `.wxs` file together. For example, the IFC import and export (the optional Experimental Features, `Installer\ExperimentalExtensions.wxs`) needs IfcOpenShell, PROJ and its EPSG database (`proj\proj.db`), and the mapping tables, staged by `PGSuperIfcExtensions\UpdateBinFiles.bat`.

**Building the installer**

After the installer build environment is prepared, the BridgeLinkInstaller solution is used to build the installers. For each of WSDOT and TxDOT, it builds the BridgeLink package (MSI) and then the installer (EXE, the BootStrapper project), which contains the package, the Visual C++ run time and the WebView2 run time bootstrapper. The TxDOT package differs from the WSDOT package in that it has defaults set for the TxDOT engineering environment.

`BuildRelease.bat` builds the installers as its last step with `BuildInstallers.bat`, which rebuilds the solution for the Release and TxDOT x64 configurations with MSBuild (from the newest Visual Studio). Run `BuildInstallers.bat` on its own to build the installers again from the files already in the release file tree, for example after a change to the installer project. In Visual Studio, Build > Batch Build with the Release and TxDOT x64 Solution Configurations does the same. The resulting installers (EXE) are located in:

* WSDOT - `\ARP\BridgeLink\Installer\BootStrapper\bin\x64\Release`
* TxDOT - `\ARP\BridgeLink\Installer\BootStrapper\bin\x64\TxDOT`

The MSI packages they contain are in `\ARP\BridgeLink\Installer\bin\x64\Release` and `\ARP\BridgeLink\Installer\bin\x64\TxDOT`. Release the EXE, not the MSI: the MSI doesn't install the Visual C++ or WebView2 run times.

The build output lists, as warnings, the binaries in the package that don't have the version in `WBFLVersion.h` (see Version Numbers).

The Visual C++ run time is installed by the installer (`Installer\BootStrapper\Bundle.wxs`), which runs Microsoft's `vc_redist.x64.exe` before it installs the package. It must be at least as new as the tools the binaries are built with. `BuildRelease.bat` gets it with `GetVCRedist.ps1`, which downloads the latest version from Microsoft (or uses Visual Studio's copy when that is newer or the download fails), checks its signature and version, and copies it to `Installer\BootStrapper\bin\x64\Release`. If no correct version is found, `BuildRelease.bat` stops with an error. The installer build checks the file again, and stops when it isn't correct; run `BuildRelease.bat` again, for example after updating Visual Studio.

The script gets the platform toolset from `BridgeLink.vcxproj` (Release, x64), so it needs no changes when the toolset changes. The toolset must be installed on the computer. It also checks the linker versions of the binaries in the release file tree. The script and `Bundle.wxs` are for the version 14 run time (the v140 to v145 toolsets); the script stops when the toolset has another major version, and both must then be updated. The BridgeLink Professional installer uses the same script.

The WebView2 run time, which the report browser uses, is installed by the installer too, when the computer doesn't have it (Windows 11 and most Windows 10 computers have it). The installer contains Microsoft's small WebView2 bootstrapper, `MicrosoftEdgeWebView2Setup.exe`, which downloads and installs the run time, so the computer needs an internet connection when BridgeLink is installed. When the run time can't be installed, BridgeLink is installed anyway: reports can be shown with the IE browser (a BridgeLink option) until the run time is installed. `BuildRelease.bat` gets the bootstrapper with `GetWebView2.ps1`, which downloads it from Microsoft (or keeps the copy from an earlier release when the download fails), checks its signature, and copies it to `Installer\BootStrapper\bin\x64\Release`. The installer build checks the file again. The BridgeLink Professional installer uses the same script.

To install without user interaction, run the installer with `/quiet /norestart`. If the MSI is deployed on its own, `vc_redist.x64.exe` and the WebView2 run time must be installed first.

If the resulting file names contain `$(Platform)` and `$(Configuration)`, the output name was changed on the Installer property page (see "Versioning the Installer Package"). Open the .wixproj file in a text editor and restore the line

    <OutputName>BridgeLink_$(ArpPackageVersion)_$(Platform)_$(Configuration)</OutputName>

**Retain official copy of the installer**

Copy the resulting installers (EXE) to `\ARP_INSTALLERS`.

**Test the installer**

Test the installer packages before deploying them. A good way to test them is to start Windows Sandbox (a virtual machine) and install the software and try it out.

**Tag and commit**

The various repositories need to be tagged at the point of release. `Tag.bat` commits, tags, and pushes every repository in the release; it needs no changes. The tag is `beta_x.y.z.b` for a beta release and `release_x.y.z.b` for a production release: the version comes from `WBFLVersion.h` and the kind from `_BETA_VERSION` in `BridgeLinkVersion.h` (see Beta/Production Releases), the same as the installer name. Releases before 10.0.0 were tagged `version_x.y.z.b`.

Run `Tag.bat` right after building the installers, with every repository on the branch they were built from: the tag goes on each repository's current commit. It first checks every repository and changes nothing if one fails: each must be on the same branch, track a branch on origin and not be behind it, and not have the tag yet, locally or on origin. It lists any changes to tracked files (for example new version numbers), which it commits before tagging, and asks before it changes anything. It then commits and tags every repository, and pushes each branch and only the new tag (not other local tags). It stops at the first failure and says how to finish.

**Release Notes**

Update the release notes in `\ARP_INSTALLER\Release Notes`. Wherever possible append the Mantis issue number to the note with "(Mnnnn)" where nnnn is the issue number.

**Deploying the WSDOT installer**

BridgeLink must be deployed to WSDOT engineers (internal) and to the public via the WSDOT web site (external).

***Internal deployment***

Copy the installer to `J:\installs\BridgeLink`. Rename the installer to BridgeLink_x.y.z.exe. Submit a help desk ticket and request office-wide deployment.

***External deployment***

Copy the WSDOT installer to `\\wsdot\Resources\Topics\Publish\Web\ProdCF\EESC\Bridge\software\Downloads\BridgeLink_x.y` (where x.y is the version number). Rename the installer to BridgeLink_x.y.z.exe.

Using the Admin interface of the Bridge Office Software Download site, add the new release, change the previous release to archival status, and update the release history with the release notes.
