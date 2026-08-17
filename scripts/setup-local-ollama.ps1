# ============================================================
# AIwenda / aipro —— 本地 Ollama 模型部署脚本 (Windows PowerShell)
# ------------------------------------------------------------
# 用途:
#   本项目默认使用云端 SiliconFlow API,无需下载任何模型。
#   本脚本为可选的"本地化部署"方案,通过 Ollama 拉取本地大模型,
#   使程序在完全离线环境下也能运行。
#
# 使用方法:
#   1. 先安装 Ollama: https://ollama.com/download/windows
#   2. 以普通用户身份运行 PowerShell,执行本脚本:
#        pwsh -ExecutionPolicy Bypass -File scripts\setup-local-ollama.ps1
#   3. 拉取完成后,将 config.ini 的 endpoint 改为:
#        endpoint=http://localhost:11434/v1/chat/completions
#      并将 model 改为脚本中拉取的模型名(如 deepseek-r1:7b)
# ============================================================

#Requires -Version 5.1

$ErrorActionPreference = "Stop"

# ---- 待拉取的本地模型列表(可按需增删)----------------------
# 体积从小到大排列,显存 < 8GB 建议用 1.5B / 7B;>= 16GB 可选 14B
$Models = @(
    "qwen2.5:7b-instruct",          # 通义千问 7B 中文友好 (~4.7GB)
    "deepseek-r1:7b",               # DeepSeek R1 蒸馏版 (~4.7GB)
    "llama3.1:8b",                  # Meta Llama 3.1 8B (~4.9GB)
    "qwen2.5:14b-instruct"          # 通义千问 14B 显存要求更高 (~9GB)
)

# ---- 工具函数 ----------------------------------------------
function Write-Info  { param([string]$msg) Write-Host "[INFO]  $msg" -ForegroundColor Cyan }
function Write-Ok    { param([string]$msg) Write-Host "[OK]    $msg" -ForegroundColor Green }
function Write-Warn  { param([string]$msg) Write-Host "[WARN]  $msg" -ForegroundColor Yellow }
function Write-Err   { param([string]$msg) Write-Host "[ERROR] $msg" -ForegroundColor Red }

# ---- 1. 检测 Ollama 是否已安装 ------------------------------
Write-Info "检测 Ollama 安装状态..."
$ollamaCmd = Get-Command ollama -ErrorAction SilentlyContinue
if (-not $ollamaCmd) {
    Write-Warn "未检测到 ollama 命令。"
    Write-Host ""
    Write-Host "请先从 https://ollama.com/download/windows 下载并安装 Ollama,"
    Write-Host "安装完成后重新打开 PowerShell,再次运行本脚本。"
    Write-Host ""
    exit 1
}
Write-Ok "已检测到 ollama: $($ollamaCmd.Source)"

# ---- 2. 检测 Ollama 服务是否运行 ----------------------------
Write-Info "检测 Ollama 服务状态..."
$serviceRunning = $false
try {
    $resp = Invoke-WebRequest -Uri "http://localhost:11434/api/tags" -UseBasicParsing -TimeoutSec 3
    if ($resp.StatusCode -eq 200) {
        $serviceRunning = $true
        Write-Ok "Ollama 服务正在运行"
    }
} catch {
    Write-Warn "Ollama 服务未运行,正在尝试启动..."
    Start-Process -FilePath "ollama" -ArgumentList "serve" -WindowStyle Hidden
    Start-Sleep -Seconds 3
    try {
        $resp = Invoke-WebRequest -Uri "http://localhost:11434/api/tags" -UseBasicParsing -TimeoutSec 3
        if ($resp.StatusCode -eq 200) {
            $serviceRunning = $true
            Write-Ok "Ollama 服务已启动"
        }
    } catch {
        Write-Err "Ollama 服务启动失败,请手动运行 'ollama serve' 后重试"
        exit 1
    }
}

if (-not $serviceRunning) {
    Write-Err "Ollama 服务不可用,退出"
    exit 1
}

# ---- 3. 拉取模型 --------------------------------------------
Write-Info "开始拉取本地模型,首次拉取体积较大,请耐心等待..."
Write-Host ""
foreach ($model in $Models) {
    Write-Info "拉取模型: $model"
    & ollama pull $model
    if ($LASTEXITCODE -ne 0) {
        Write-Warn "拉取 $model 失败,跳过,继续下一个"
        continue
    }
    Write-Ok "成功拉取: $model"
    Write-Host ""
}

# ---- 4. 列出当前已安装模型 ----------------------------------
Write-Info "当前已安装的本地模型:"
& ollama list
Write-Host ""

# ---- 5. 输出 config.ini 配置提示 ----------------------------
Write-Ok "全部完成!请将 config.ini 修改为以下内容以切换到本地模型:"
Write-Host ""
Write-Host "[api]" -ForegroundColor Yellow
Write-Host "key=ollama                       # 本地模式无需真实 Key" -ForegroundColor Yellow
Write-Host "endpoint=http://localhost:11434/v1/chat/completions" -ForegroundColor Yellow
Write-Host "model=qwen2.5:7b-instruct        # 改为上面列表中的任意模型" -ForegroundColor Yellow
Write-Host "translate_endpoint=http://localhost:11434/v1/chat/completions" -ForegroundColor Yellow
Write-Host "sentiment_endpoint=http://localhost:11434/v1/chat/completions" -ForegroundColor Yellow
Write-Host ""
