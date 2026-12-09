@echo off
REM - Commits, tags, and pushes every git repository in a BridgeLink release.
REM -
REM - The tag is beta_x.y.z.b for a beta release and release_x.y.z.b for a production release (releases before 10.0.0
REM - were tagged version_x.y.z.b). GetVersion.bat gets x.y.z.b from WBFL_VERSION_STRING in WBFL\Include\WBFLVersion.h,
REM - and beta or release from _BETA_VERSION in BridgeLink\Include\BridgeLinkVersion.h, as the installer name does.
REM - Run it after building the installers, on the branch they were built from: the tag goes on each
REM - repository's current commit.
REM -
REM - Nothing is changed until every repository passes these checks and you confirm:
REM -   the repository exists, is on a branch that tracks origin, is not behind origin,
REM -   all repositories are on the same branch, and the tag doesn't exist locally or on origin.
REM - Changes to tracked files (for example new version numbers) are listed, then committed before tagging.
REM - It pushes each branch and only the new tag (not every local tag), and stops at the first failure.

setlocal EnableExtensions

if not defined ARPDIR (
   echo *** ARPDIR isn't set ***
   exit /B 1
)

call "%ARPDIR%\BridgeLink\GetVersion.bat"
if errorlevel 1 exit /B 1

if not defined ARP_RELEASE_KIND exit /B 1
set TAG=%ARP_RELEASE_KIND%_%ARP_VERSION%
set MESSAGE=Updated version numbers for %ARP_VERSION% %ARP_RELEASE_KIND%
set REPOSITORIES=BEToolbox BEToolboxExtensions Barlist PGSuper PGSuperIfcExtensions XBeamRate WBFL BridgeLink

echo.
echo Checking the repositories for tag %TAG% ...
set FAILED=
set CHANGES=
set RELEASE_BRANCH=
for %%r in (%REPOSITORIES%) do call :Check %%r
if defined FAILED (
   echo.
   echo *** Nothing was changed. Fix the problems above and run Tag.bat again. ***
   exit /B 1
)

echo.
echo All repositories are on branch %RELEASE_BRANCH%.
echo This is a %ARP_RELEASE_KIND% release, from _BETA_VERSION in BridgeLinkVersion.h.
if defined CHANGES echo The changes listed above will be committed with the message "%MESSAGE%".
choice /C YN /M "Commit, tag %TAG%, and push"
if errorlevel 2 (
   echo Nothing was changed.
   exit /B 1
)

for %%r in (%REPOSITORIES%) do call :CommitAndTag %%r || goto :Stopped
for %%r in (%REPOSITORIES%) do call :Push %%r || goto :Stopped

echo.
echo Tagged %TAG% and pushed every repository.
exit /B 0

:Stopped
echo.
echo *** Stopped. Repositories before the one that failed are done; the rest are not. ***
echo *** A tag that was made but not pushed can be pushed with: git push origin %TAG% ***
exit /B 1


REM - Checks one repository and changes nothing (fetch only updates what is known about origin)
:Check
set REPOSITORY=%ARPDIR%\%1
set BRANCH=
if not exist "%REPOSITORY%\.git" (
   echo *** %1: %REPOSITORY% isn't a git repository ***
   set FAILED=1
   exit /B 0
)

for /f "delims=" %%b in ('git -C "%REPOSITORY%" branch --show-current') do set BRANCH=%%b
if not defined BRANCH (
   echo *** %1: not on a branch ***
   set FAILED=1
   exit /B 0
)
echo %1: branch %BRANCH%

if not defined RELEASE_BRANCH set RELEASE_BRANCH=%BRANCH%
if not "%BRANCH%" == "%RELEASE_BRANCH%" (
   echo *** %1: on branch %BRANCH%, but the other repositories are on %RELEASE_BRANCH% ***
   set FAILED=1
)

git -C "%REPOSITORY%" rev-parse --abbrev-ref "@{upstream}" >nul 2>&1
if errorlevel 1 (
   echo *** %1: branch %BRANCH% doesn't track a branch on origin ***
   set FAILED=1
   exit /B 0
)

git -C "%REPOSITORY%" fetch -q origin
if errorlevel 1 (
   echo *** %1: can't reach origin ***
   set FAILED=1
   exit /B 0
)

set BEHIND=0
for /f %%n in ('git -C "%REPOSITORY%" rev-list --count "HEAD..@{upstream}"') do set BEHIND=%%n
if not "%BEHIND%" == "0" (
   echo *** %1: %BEHIND% commits behind origin; pull them, build again, then tag ***
   set FAILED=1
)

git -C "%REPOSITORY%" rev-parse -q --verify "refs/tags/%TAG%" >nul
if not errorlevel 1 (
   echo *** %1: tag %TAG% already exists here ***
   set FAILED=1
)

git -C "%REPOSITORY%" ls-remote --exit-code --tags origin "refs/tags/%TAG%" >nul 2>&1
set LSREMOTE=%errorlevel%
if "%LSREMOTE%" == "0" (
   echo *** %1: tag %TAG% already exists on origin ***
   set FAILED=1
)
if not "%LSREMOTE%" == "0" if not "%LSREMOTE%" == "2" (
   echo *** %1: can't read the tags on origin ***
   set FAILED=1
)

git -C "%REPOSITORY%" diff --quiet HEAD
if errorlevel 1 (
   echo    changes to commit:
   git -C "%REPOSITORY%" status --short --untracked-files=no
   set CHANGES=1
)
exit /B 0


REM - Commits the changes to tracked files, if any, and tags the current commit
:CommitAndTag
set REPOSITORY=%ARPDIR%\%1
git -C "%REPOSITORY%" diff --quiet HEAD
if errorlevel 1 (
   git -C "%REPOSITORY%" commit -q -a -m "%MESSAGE%"
   if errorlevel 1 (
      echo *** %1: commit failed ***
      exit /B 1
   )
)
git -C "%REPOSITORY%" tag -a "%TAG%" -m "BridgeLink %ARP_VERSION% %ARP_RELEASE_KIND%"
if errorlevel 1 (
   echo *** %1: tag failed ***
   exit /B 1
)
echo %1: tagged %TAG%
exit /B 0


REM - Pushes the branch and the new tag
:Push
set REPOSITORY=%ARPDIR%\%1
git -C "%REPOSITORY%" push -q
if errorlevel 1 (
   echo *** %1: push of the branch failed ***
   exit /B 1
)
git -C "%REPOSITORY%" push -q origin "refs/tags/%TAG%"
if errorlevel 1 (
   echo *** %1: push of tag %TAG% failed ***
   exit /B 1
)
echo %1: pushed
exit /B 0
