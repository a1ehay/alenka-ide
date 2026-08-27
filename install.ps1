#Requires -RunAsAdministrator

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "a1enka - Установка"

function Write-Step($msg) { Write-Host "`n[==>]" -ForegroundColor Cyan -NoNewline; Write-Host " $msg" -ForegroundColor White }
function Write-Ok($msg)   { Write-Host "[OK]"  -ForegroundColor Green -NoNewline; Write-Host " $msg" -ForegroundColor White }
function Write-Err($msg)  { Write-Host "[!!]"  -ForegroundColor Red   -NoNewline; Write-Host " $msg" -ForegroundColor White }
function Write-Warn($msg) { Write-Host "[?]"   -ForegroundColor Yellow-NoNewline; Write-Host " $msg" -ForegroundColor White }

Clear-Host
Write-Host "╔══════════════════════════════════════════╗" -ForegroundColor Magenta
Write-Host "║        a1enka - AI Code Assistant        ║" -ForegroundColor Magenta
Write-Host "║        Автоматическая установка          ║" -ForegroundColor Magenta
Write-Host "╚══════════════════════════════════════════╝" -ForegroundColor Magenta
Write-Host ""

$ErrorActionPreference = "Stop"

# ============================================
# ШАГ 1: Node.js
# ============================================
Write-Step "Проверка Node.js..."

$nodeInstalled = $false
try {
    $nodeVersion = node --version 2>$null
    if ($nodeVersion) {
        Write-Ok "Node.js уже установлен: $nodeVersion"
        $nodeInstalled = $true
    }
} catch {}

if (-not $nodeInstalled) {
    Write-Warn "Node.js не найден. Скачиваю..."
    $nodeInstaller = "$env:TEMP\node-installer.msi"
    
    try {
        $url = "https://nodejs.org/dist/v20.11.1/node-v20.11.1-x64.msi"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $url -OutFile $nodeInstaller -UseBasicParsing
        Write-Ok "Скачано"
        
        Write-Host "  Устанавливаю Node.js (может потребоваться подтверждение)..."
        Start-Process msiexec.exe -ArgumentList "/i `"$nodeInstaller`" /quiet /norestart" -Wait
        Write-Ok "Node.js установлен"
        
        # Обновляем PATH для текущей сессии
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    } catch {
        Write-Err "Не удалось установить Node.js: $_"
        Write-Host "Скачайте вручную: https://nodejs.org/" -ForegroundColor Yellow
        pause
        exit 1
    }
}

# ============================================
# ШАГ 2: Ollama
# ============================================
Write-Step "Проверка Ollama..."

$ollamaInstalled = $false
try {
    $ollamaVersion = ollama --version 2>$null
    if ($ollamaVersion) {
        Write-Ok "Ollama уже установлен: $ollamaVersion"
        $ollamaInstalled = $true
    }
} catch {}

if (-not $ollamaInstalled) {
    Write-Warn "Ollama не найден. Скачиваю..."
    $ollamaInstaller = "$env:TEMP\ollama-installer.exe"
    
    try {
        $url = "https://ollama.com/download/OllamaSetup.exe"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $url -OutFile $ollamaInstaller -UseBasicParsing
        Write-Ok "Скачано"
        
        Write-Host "  Устанавливаю Ollama..."
        Start-Process $ollamaInstaller -Wait
        Write-Ok "Ollama установлен"
        
        # Обновляем PATH
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    } catch {
        Write-Err "Не удалось установить Ollama: $_"
        Write-Host "Скачайте вручную: https://ollama.com/download" -ForegroundColor Yellow
        pause
        exit 1
    }
}

# ============================================
# ШАГ 3: Модель qwen2.5-coder:7b
# ============================================
Write-Step "Проверка модели qwen2.5-coder:7b..."

$modelExists = $false
try {
    $models = ollama list 2>$null | Out-String
    if ($models -match "qwen2.5-coder:7b") {
        Write-Ok "Модель уже скачана"
        $modelExists = $true
    }
} catch {}

if (-not $modelExists) {
    Write-Warn "Скачиваю модель qwen2.5-coder:7b (~5 ГБ)..."
    Write-Host "  Это может занять 5-15 минут в зависимости от интернета" -ForegroundColor Gray
    
    # Запускаем Ollama если не запущена
    try { ollama list | Out-Null } catch { Start-Process "ollama" -ArgumentList "serve" }
    Start-Sleep -Seconds 3
    
    ollama pull qwen2.5-coder:7b
    
    if ($LASTEXITCODE -eq 0) {
        Write-Ok "Модель скачана"
    } else {
        Write-Err "Не удалось скачать модель"
        Write-Host "Запустите вручную: ollama pull qwen2.5-coder:7b" -ForegroundColor Yellow
    }
}

# ============================================
# ШАГ 4: Зависимости сервера
# ============================================
Write-Step "Установка зависимостей сервера..."

$serverPath = Join-Path $PSScriptRoot "server"
if (-not (Test-Path $serverPath)) {
    Write-Err "Папка server не найдена!"
    pause
    exit 1
}

Set-Location $serverPath
npm install
if ($LASTEXITCODE -eq 0) {
    Write-Ok "Зависимости установлены"
} else {
    Write-Err "Ошибка установки зависимостей"
    pause
    exit 1
}
Set-Location $PSScriptRoot

# ============================================
# ШАГ 5: Настройка CORS для Ollama
# ============================================
Write-Step "Настройка Ollama для работы с браузером..."

$userVar = [System.Environment]::GetEnvironmentVariable("OLLAMA_ORIGINS", "User")
if ($userVar -ne "*") {
    [System.Environment]::SetEnvironmentVariable("OLLAMA_ORIGINS", "*", "User")
    Write-Ok "Переменная OLLAMA_ORIGINS установлена"
} else {
    Write-Ok "OLLAMA_ORIGINS уже настроена"
}

# ============================================
# ШАГ 6: Создание ярлыка запуска
# ============================================
Write-Step "Создание ярлыка быстрого запуска..."

$startBat = Join-Path $PSScriptRoot "start.bat"
if (Test-Path $startBat) {
    $desktop = [Environment]::GetFolderPath("Desktop")
    $shortcutPath = Join-Path $desktop "a1enka.lnk"
    
    $WshShell = New-Object -ComObject WScript.Shell
    $shortcut = $WshShell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $startBat
    $shortcut.WorkingDirectory = $PSScriptRoot
    $shortcut.IconLocation = Join-Path $PSScriptRoot "extension\icon128.png"
    $shortcut.Description = "a1enka - AI Code Assistant"
    $shortcut.Save()
    
    Write-Ok "Ярлык создан на рабочем столе"
}

# ============================================
# ФИНАЛ
# ============================================
Write-Host ""
Write-Host "╔══════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║         УСТАНОВКА ЗАВЕРШЕНА!             ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""
Write-Host "Осталось установить расширение в Firefox:" -ForegroundColor Cyan
Write-Host ""
Write-Host "  1. Откройте Firefox" -ForegroundColor White
Write-Host "  2. Перейдите: about:debugging#/runtime/this-firefox" -ForegroundColor White
Write-Host "  3. Нажмите 'Загрузить временное дополнение'" -ForegroundColor White
Write-Host "  4. Выберите: extension\manifest.json" -ForegroundColor White
Write-Host ""
Write-Host "После этого запускайте a1enka через ярлык на рабочем столе!" -ForegroundColor Yellow
Write-Host ""

# Спрашиваем, открыть ли Firefox
$openFirefox = Read-Host "Открыть Firefox для установки расширения? (y/n)"
if ($openFirefox -eq "y" -or $openFirefox -eq "Y") {
    Start-Process "firefox" "about:debugging#/runtime/this-firefox"
}

pause