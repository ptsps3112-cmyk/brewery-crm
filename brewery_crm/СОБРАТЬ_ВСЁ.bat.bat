@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
cd /d "%~dp0"

echo ═══════════════════════════════════════════════════════════
echo   Пивоварня CRM/ERP — автоматическая сборка
echo ═══════════════════════════════════════════════════════════
echo.

:: ── 1. Python ──────────────────────────────────────
echo [1/7] Проверка Python…
where python >nul 2>&1
if errorlevel 1 (
    echo   Python не найден. Устанавливаю через winget…
    where winget >nul 2>&1
    if errorlevel 1 (
        echo ОШИБКА: ни Python, ни winget не найдены.
        echo Скачайте Python 3.10+ с https://www.python.org/downloads/
        echo При установке: отметьте "Add Python to PATH"
        pause & exit /b 1
    )
    winget install Python.Python.3.10 --silent --accept-package-agreements --accept-source-agreements
    set "PATH=%LOCALAPPDATA%\Programs\Python\Python310;%LOCALAPPDATA%\Programs\Python\Python310\Scripts;%PATH%"
    where python >nul 2>&1
    if errorlevel 1 (
        echo Python установлен, но нужна перезагрузка консоли.
        echo Закройте это окно и запустите .bat ещё раз.
        pause & exit /b 1
    )
)
for /f "tokens=2" %%i in ('python --version 2^>^&1') do set PYVER=%%i
echo   Python !PYVER! — OK
echo.

:: ── 2. Зависимости ─────────────────────────────────
echo [2/7] Установка зависимостей (2-3 мин)…
python -m pip install --upgrade pip >nul 2>&1
if exist requirements.txt (
    python -m pip install -r requirements.txt
) else (
    python -m pip install fastapi uvicorn sqlalchemy pyjwt pydantic httpx python-multipart apscheduler pywebview pyinstaller pillow
)
if errorlevel 1 ( echo ОШИБКА pip & pause & exit /b 1 )
echo   Зависимости OK
echo.

:: ── 3. Иконка ──────────────────────────────────────
echo [3/7] Создание иконки…
if exist bokal.png (
    python make_icon.py bokal.png
    if errorlevel 1 (
        echo   Не удалось создать icon.ico — продолжаю без иконки.
    )
) else (
    echo   bokal.png не найден — без иконки.
)
echo.

:: ── 4. Очистка ─────────────────────────────────────
echo [4/7] Очистка старых артефактов…
if exist build rmdir /s /q build
if exist dist  rmdir /s /q dist
if exist installer rmdir /s /q installer
echo.

:: ── 5. PyInstaller ─────────────────────────────────
echo [5/7] Сборка BreweryCRM.exe (3-5 мин)…
if exist build.spec (
    pyinstaller build.spec --clean --noconfirm
) else (
    pyinstaller --onefile --windowed --name BreweryCRM ^
        --add-data "crm.py;." ^
        --add-data "worker.py;." ^
        --add-data "splash.html;." ^
        --add-data "icon.ico;." ^
        --hidden-import uvicorn ^
        --hidden-import webview ^
        --hidden-import apscheduler ^
        --icon icon.ico ^
        launcher.py
)
if not exist dist\BreweryCRM.exe (
    echo ОШИБКА: dist\BreweryCRM.exe не создан.
    pause & exit /b 1
)
for %%F in (dist\BreweryCRM.exe) do set EXE_SIZE=%%~zF
set /a EXE_MB=!EXE_SIZE!/1048576
echo   BreweryCRM.exe: !EXE_MB! МБ
echo.

:: ── 6. Inno Setup ──────────────────────────────────
echo [6/7] Установщик Inno Setup…
where iscc >nul 2>&1
if errorlevel 1 (
    echo   Inno Setup не найден — пробую через winget…
    where winget >nul 2>&1
    if not errorlevel 1 (
        winget install JRSoftware.InnoSetup --silent --accept-package-agreements --accept-source-agreements
        set "PATH=%PROGRAMFILES(X86)%\Inno Setup 6;%LOCALAPPDATA%\Programs\Inno Setup 6;%PATH%"
    )
)
where iscc >nul 2>&1
if errorlevel 1 (
    echo   Inno Setup недоступен — установщик пропущен.
    echo   Готовый .exe: dist\BreweryCRM.exe (запуск напрямую)
) else (
    if exist installer.iss (
        iscc installer.iss
        if exist installer\BreweryCRM_Setup_v8.exe (
            for %%F in (installer\BreweryCRM_Setup_v8.exe) do set INST_SIZE=%%~zF
            set /a INST_MB=!INST_SIZE!/1048576
            echo   Установщик: installer\BreweryCRM_Setup_v8.exe ^(!INST_MB! МБ^)
        )
    ) else (
        echo   installer.iss не найден — установщик пропущен.
    )
)
echo.

:: ── 7. Готово ──────────────────────────────────────
echo [7/7] Готово!
echo ═══════════════════════════════════════════════════════════
echo   Папка dist\: BreweryCRM.exe (запуск напрямую)
if exist installer\BreweryCRM_Setup_v8.exe (
    echo   Папка installer\: BreweryCRM_Setup_v8.exe (с ярлыками)
)
echo.
echo   Логин: admin   Пароль: admin123
echo.
echo   Открыть папку dist? (y/N)
set /p OPEN=
if /i "!OPEN!"=="y" start "" explorer "%~dp0dist"
pause