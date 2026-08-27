@echo off
chcp 65001 >nul
title a1enka Server

echo ============================================
echo   a1enka - AI Code Assistant
echo ============================================
echo.

:: Проверяем, установлен ли Node.js
where node >nul 2>&1
if errorlevel 1 (
    echo [ОШИБКА] Node.js не найден!
    echo Запустите install.ps1 сначала
    pause
    exit /b 1
)

:: Проверяем зависимости
if not exist "server\node_modules" (
    echo [ОШИБКА] Зависимости не установлены!
    echo Запустите install.ps1 сначала
    pause
    exit /b 1
)

:: Запускаем Ollama если не запущена
tasklist /FI "IMAGENAME eq ollama.exe" 2>NUL | find /I /N "ollama.exe">NUL
if errorlevel 1 (
    echo [INFO] Запуск Ollama...
    start "" "ollama" serve
    timeout /t 3 /nobreak >nul
)

:: Устанавливаем CORS
set OLLAMA_ORIGINS=*

echo [OK] Запуск сервера a1enka на порту 3000...
echo.
echo Не закрывайте это окно!
echo Для остановки нажмите Ctrl+C
echo.
echo ============================================
echo.

cd /d "%~dp0server"
node server.js

pause