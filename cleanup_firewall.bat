@echo off
setlocal enabledelayedexpansion
REM ============================================================
REM FortressX Firewall Rules Cleanup Script
REM Run this as Administrator to remove all FortressX firewall rules
REM ============================================================

echo.
echo ============================================================
echo IDS FIREWALL RULES CLEANUP
echo ============================================================
echo.
echo WARNING: This will remove ALL IDS firewall rules.
echo This may be necessary if the IDS has blocked critical IPs.
echo.
pause

echo.
echo Searching for IDS firewall rules...
echo.

REM Get all firewall rules and save to temp file
set "tempfile=%temp%\ids_rules_%random%.txt"
netsh advfirewall firewall show rule name=all > "%tempfile%"

set "count=0"
set "deleted=0"
set "failed=0"

REM Parse the output to find rule names containing IDS_Block
for /f "usebackq tokens=*" %%a in ("%tempfile%") do (
    set "line=%%a"
    REM Check if line contains "Rule Name:" and "IDS_Block"
    echo !line! | findstr /i /c:"Rule Name:" >nul
    if !errorlevel!==0 (
        echo !line! | findstr /i "IDS_Block" >nul
        if !errorlevel!==0 (
            REM Extract rule name (everything after "Rule Name:")
            for /f "tokens=3*" %%b in ("!line!") do (
                set "rulename=%%b"
                REM Handle multi-word rule names
                if "%%c" neq "" set "rulename=!rulename! %%c"
                REM Remove any trailing spaces
                set "rulename=!rulename: =!"
                if not "!rulename!"=="" (
                    set /a count+=1
                    echo Found: !rulename!
                    
                    REM Delete the rule
                    netsh advfirewall firewall delete rule name="!rulename!" >nul 2>&1
                    if !errorlevel!==0 (
                        echo   [OK] Deleted: !rulename!
                        set /a deleted+=1
                    ) else (
                        echo   [FAILED] Could not delete: !rulename! - May need Administrator
                        set /a failed+=1
                    )
                )
            )
        )
    )
)

REM Clean up temp file
del "%tempfile%" >nul 2>&1

echo.
echo ============================================================
echo SUMMARY
echo ============================================================
echo Found: %count% rules
echo Deleted: %deleted% rules
if %failed% gtr 0 (
    echo Failed: %failed% rules - Run as Administrator to delete these
)
echo.

if %deleted% gtr 0 (
    echo Cleanup completed! Your internet should work now.
    echo Please restart your IDS if it's running.
) else if %count%==0 (
    echo No IDS firewall rules found.
) else (
    echo No rules were deleted. Please run this script as Administrator.
)

echo.
pause
