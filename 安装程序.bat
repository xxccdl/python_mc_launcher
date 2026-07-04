@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

:: ============================================================================
:: Python MC Pro Launcher 安装程序 (v9 Renaissance)
:: 适用于 Windows 10 / 11
:: ============================================================================

:: --- 脚本配置 ---
set "LAUNCHER_NAME=Python MC Pro Launcher"
set "PYTHON_SCRIPT_NAME=start_launcher.py"
set "ZIP_FILE_NAME=data.zip"
set "SCRIPT_DIR=%~dp0"
set "LOG_FILE=%TEMP%\Python_MC_Pro_Launcher_install.log"
set "BACKUP_SUFFIX=.bak_old_install"

:: 清空旧日志
echo. > "%LOG_FILE%"

:: --- 日志辅助函数 ---
goto :main

:log
echo   %~1
echo   [%date% %time%] %~1>> "%LOG_FILE%"
goto :eof

:log_error
echo   [错误] %~1
echo   [%date% %time%] [错误] %~1>> "%LOG_FILE%"
goto :eof

:: --- 失败退出：清理临时目录并暂停 ---
:fail
if defined TEMP_DIR if exist "%TEMP_DIR%" rmdir /S /Q "%TEMP_DIR%" 2>nul
echo.
echo  安装失败，请查看日志: "%LOG_FILE%"
echo.
pause
exit /b 1

:: ============================================================================

:main
:: 检查是否以管理员身份运行（使用 net session，比 cacls 在现代 Windows 上更可靠）
net session >nul 2>&1
if !errorlevel! NEQ 0 (
    echo. & echo  错误：请以管理员身份运行此安装程序！ & echo.
    echo  请右键点击安装程序，然后选择 "以管理员身份运行"。 & echo.
    pause & exit /b 1
)

call :log "管理员权限检查通过。"

:start
cls
echo. & echo  =========================================================================
echo   欢迎使用 %LAUNCHER_NAME% 安装向导 (v9 Renaissance)
echo  ========================================================================= & echo.
echo   此版本将创建最稳定可靠的快捷方式。
echo   启动时可能会闪过一个黑色窗口，这是正常现象。
echo   安装日志将保存到: "%LOG_FILE%"
echo. & pause

:: ============================================================================
:: [步骤 1/4] 检查 Python 环境
:: ============================================================================
:check_python
cls
echo. & echo  --- [步骤 1/4] 正在检查 Python 环境 --- & echo.

where python >nul 2>nul
if !errorlevel! neq 0 ( goto :python_not_found )

call :log "检测到 Python 已安装。"
where python
echo.

:: 检查 Python 主版本（需 >= 3）
set "PY_MAJOR="
for /f "tokens=2 delims=. " %%v in ('python --version 2^>^&1') do set "PY_MAJOR=%%v"
if "!PY_MAJOR!"=="" (
    call :log "警告：无法解析 Python 版本，继续尝试。"
) else if "!PY_MAJOR!"=="2" (
    call :log_error "检测到 Python 2，本启动器需要 Python 3.8+。"
    echo   请前往 Microsoft Store 或 python.org 安装新版 Python。 & echo.
    pause & exit /b 1
)

echo   正在检查 Pip...
python -m pip --version >nul 2>nul
if !errorlevel! neq 0 (
    call :log_error "检测到 Python，但 Pip 模块无法使用。"
    echo   请尝试运行: python -m ensurepip --upgrade & echo.
    pause & exit /b 1
)
call :log "Pip 环境正常。"
echo. & pause
goto :install_dependencies

:python_not_found
cls
echo. & echo  --- [错误] 未检测到 Python 环境 --- & echo.
echo   启动器需要 Python 3.8+ 才能运行。
echo   在 Windows 11 上，推荐通过 Microsoft Store 安装。 & echo.
echo   您想现在打开 Microsoft Store 的 Python 页面吗？
set /p "choice= (Y/N): "
if /i "!choice!"=="Y" ( start ms-windows-store://pdp/?productid=9P7QFQMJRFP7 )
echo. & echo   请在安装完 Python 后，重新运行此安装程序。 & echo. & pause & exit /b 1

:: ============================================================================
:: [步骤 2/4] 安装/更新依赖库
:: ============================================================================
:install_dependencies
cls
echo. & echo  --- [步骤 2/4] 正在安装/更新依赖库 --- & echo.
echo   这将需要一些时间，请保持网络连接... & echo.
set "dependencies=customtkinter requests packaging psutil minecraft-launcher-lib"
set "deps_failed="
for %%d in (%dependencies%) do (
    echo   正在处理 %%d...
    call :log "安装依赖: %%d"
    python -m pip install --upgrade %%d
    if !errorlevel! neq 0 (
        call :log_error "安装 %%d 失败"
        set "deps_failed=1"
    )
)
if defined deps_failed (
    call :log_error "部分依赖库安装失败，请检查网络或手动安装。"
    pause & exit /b 1
)
call :log "所有依赖库均已成功安装或更新。"
echo. & echo   所有依赖库均已成功安装或更新！ & echo. & pause

:: ============================================================================
:: [步骤 3/4] 选择安装路径
:: ============================================================================
:select_path
cls
echo. & echo  --- [步骤 3/4] 请选择安装路径 --- & echo.
set "DEFAULT_INSTALL_PATH=%ProgramFiles%\%LAUNCHER_NAME%"
echo   默认安装路径为: & echo   %DEFAULT_INSTALL_PATH% & echo.
set "INSTALL_PATH="
set /p "INSTALL_PATH=请直接按回车使用默认路径，或输入新路径: "
if not defined INSTALL_PATH ( set "INSTALL_PATH=%DEFAULT_INSTALL_PATH%" )

:: 去除可能的两侧引号，再统一加引号保护
set "INSTALL_PATH=!INSTALL_PATH:"=!"
if "!INSTALL_PATH!"=="" (
    call :log_error "安装路径为空。"
    goto :fail
)
echo. & echo   将安装到: "!INSTALL_PATH!" & echo. & pause

:: ============================================================================
:: [步骤 4/4] 部署核心文件
:: ============================================================================
:deploy_files
cls
echo. & echo  --- [步骤 4/4] 正在部署核心文件 --- & echo.

if not exist "%SCRIPT_DIR%%ZIP_FILE_NAME%" (
    call :log_error "找不到核心资源包: %SCRIPT_DIR%%ZIP_FILE_NAME%"
    goto :fail
)
call :log "找到核心资源包: %SCRIPT_DIR%%ZIP_FILE_NAME%"

set "TEMP_DIR=%TEMP%\%LAUNCHER_NAME%_install_%RANDOM%"
mkdir "%TEMP_DIR%" 2>nul
if !errorlevel! neq 0 (
    call :log_error "无法创建临时目录: %TEMP_DIR%"
    goto :fail
)
call :log "临时目录: %TEMP_DIR%"

echo   正在解压核心文件...
powershell -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%SCRIPT_DIR%%ZIP_FILE_NAME%' -DestinationPath '%TEMP_DIR%' -Force"
if !errorlevel! neq 0 (
    call :log_error "解压文件到临时目录失败。"
    goto :fail
)
call :log "解压成功。"

if not exist "%TEMP_DIR%\%PYTHON_SCRIPT_NAME%" (
    call :log_error "解压后未找到 %PYTHON_SCRIPT_NAME%，资源包可能已损坏。"
    goto :fail
)

echo   正在部署到最终安装路径...
:: 备份旧安装目录（若存在）
if exist "%INSTALL_PATH%" (
    call :log "检测到已存在安装目录，备份中..."
    if exist "%INSTALL_PATH%%BACKUP_SUFFIX%" rmdir /S /Q "%INSTALL_PATH%%BACKUP_SUFFIX%" 2>nul
    rename "%INSTALL_PATH%" "%LAUNCHER_NAME%%BACKUP_SUFFIX%" 2>nul
    :: rename 后备份目录的完整路径
    set "BACKUP_DIR=%INSTALL_PATH%%BACKUP_SUFFIX%"
    if not exist "!BACKUP_DIR!" (
        call :log_error "备份旧安装目录失败。"
        goto :fail
    )
    call :log "旧安装目录已备份到: !BACKUP_DIR!"
)

:: 使用 xcopy 部署（跨盘符可靠，比 move 更稳健）
echo   正在复制文件...
xcopy "%TEMP_DIR%\*" "%INSTALL_PATH%\" /E /I /H /Y /C /Q >nul
if !errorlevel! neq 0 (
    call :log_error "复制文件到安装路径失败。"
    :: 尝试恢复备份
    if exist "!BACKUP_DIR!" (
        call :log "正在尝试恢复旧安装目录..."
        rmdir /S /Q "%INSTALL_PATH%" 2>nul
        rename "!BACKUP_DIR!" "%LAUNCHER_NAME%" 2>nul
    )
    goto :fail
)

:: 部署成功，清理临时目录和备份
rmdir /S /Q "%TEMP_DIR%" 2>nul
if exist "!BACKUP_DIR!" rmdir /S /Q "!BACKUP_DIR!" 2>nul
call :log "文件部署成功。"
echo. & echo   文件部署成功！ & echo. & pause

:: ============================================================================
:: [最终步骤] 创建快捷方式和卸载程序
:: ============================================================================
:create_shortcuts
cls
echo. & echo  --- [最终步骤] 正在创建快捷方式和卸载程序 --- & echo.

echo   正在查找 pythonw.exe...
set "PYTHONW_PATH="
for /f "delims=" %%i in ('where pythonw.exe 2^>nul') do (
    if not defined PYTHONW_PATH set "PYTHONW_PATH=%%i"
)

if not defined PYTHONW_PATH (
    call :log_error "在系统中找不到 pythonw.exe。"
    echo   这通常意味着 Python 安装不完整或路径未正确配置。
    echo   请重新安装 Python（勾选 "Add to PATH"）后重试。
    pause & exit /b 1
)
call :log "找到 pythonw.exe: %PYTHONW_PATH%"
echo   找到 pythonw.exe 位于: %PYTHONW_PATH%

set "PYTHON_SCRIPT_FULL_PATH=%INSTALL_PATH%\%PYTHON_SCRIPT_NAME%"
set "SHORTCUT_PATH=%USERPROFILE%\Desktop\%LAUNCHER_NAME%.lnk"
set "TARGET_PATH=%PYTHONW_PATH%"
set "ARGUMENTS_PATH=%PYTHON_SCRIPT_FULL_PATH%"
set "WORKING_DIR=%INSTALL_PATH%"
set "ICON_LOCATION=%SystemRoot%\System32\imageres.dll,15"

echo   正在创建桌面快捷方式...
set "ps_command=$ws = New-Object -ComObject WScript.Shell; $s = $ws.CreateShortcut('%SHORTCUT_PATH%'); $s.TargetPath = '%TARGET_PATH%'; $s.Arguments = '\"%ARGUMENTS_PATH%\"'; $s.IconLocation = '%ICON_LOCATION%'; $s.WorkingDirectory = '%WORKING_DIR%'; $s.Save()"
powershell -ExecutionPolicy Bypass -Command "& {%ps_command%}"
if !errorlevel! neq 0 (
    call :log_error "创建快捷方式失败。"
    goto :fail
)
call :log "桌面快捷方式创建成功。"

echo   正在创建卸载程序...
(
    echo @echo off
    echo setlocal
    echo title %LAUNCHER_NAME% 卸载程序
    echo set /p "confirm=您确定要卸载吗？(Y/N): "
    echo if /i "%%confirm%%" neq "Y" exit /b 0
    echo del /F /Q "%USERPROFILE%\Desktop\%LAUNCHER_NAME%.lnk" 2>nul
    echo if exist "%INSTALL_PATH%" rmdir /S /Q "%INSTALL_PATH%"
    echo echo %LAUNCHER_NAME% 已成功卸载。
    echo pause
    echo endlocal
    echo exit /b 0
) > "%INSTALL_PATH%\uninstall.bat"
if !errorlevel! neq 0 (
    call :log_error "创建卸载程序失败。"
    goto :fail
)
call :log "卸载程序创建成功。"

:: 拷贝安装日志到安装目录留档
copy "%LOG_FILE%" "%INSTALL_PATH%\install.log" >nul 2>&1

:finish
cls
echo. & echo  =========================================================================
echo   安装完成！
echo  ========================================================================= & echo.
echo   %LAUNCHER_NAME% 已成功安装到您的计算机。
echo   您现在可以从桌面上的快捷方式启动它。 & echo.
echo   安装路径: "%INSTALL_PATH%" & echo.
echo   如果需要卸载，请运行该目录下的 uninstall.bat 文件。 & echo.
echo   安装日志: "%INSTALL_PATH%\install.log" & echo.
pause
exit /b 0
