#!/usr/bin/env bash
# ============================================================
# AIwenda / aipro —— 本地 Ollama 模型部署脚本 (Linux / macOS)
# ------------------------------------------------------------
# 用途:
#   本项目默认使用云端 SiliconFlow API,无需下载任何模型。
#   本脚本为可选的"本地化部署"方案,通过 Ollama 拉取本地大模型,
#   使程序在完全离线环境下也能运行。
#
# 使用方法:
#   1. 安装 Ollama:
#        macOS:   brew install ollama
#        Linux:   curl -fsSL https://ollama.com/install.sh | sh
#   2. 赋予执行权限并运行:
#        chmod +x scripts/setup-local-ollama.sh
#        ./scripts/setup-local-ollama.sh
#   3. 拉取完成后,将 config.ini 的 endpoint 改为:
#        endpoint=http://localhost:11434/v1/chat/completions
#      并将 model 改为脚本中拉取的模型名(如 deepseek-r1:7b)
# ============================================================

set -e

# ---- 颜色输出 ----------------------------------------------
info()  { printf "\033[36m[INFO]  %s\033[0m\n"  "$1"; }
ok()    { printf "\033[32m[OK]    %s\033[0m\n"  "$1"; }
warn()  { printf "\033[33m[WARN]  %s\033[0m\n"  "$1"; }
err()   { printf "\033[31m[ERROR] %s\033[0m\n"  "$1"; }

# ---- 待拉取的本地模型列表(可按需增删)----------------------
# 体积从小到大排列,显存 < 8GB 建议用 1.5B / 7B;>= 16GB 可选 14B
MODELS=(
    "qwen2.5:7b-instruct"          # 通义千问 7B 中文友好 (~4.7GB)
    "deepseek-r1:7b"               # DeepSeek R1 蒸馏版 (~4.7GB)
    "llama3.1:8b"                  # Meta Llama 3.1 8B (~4.9GB)
    "qwen2.5:14b-instruct"         # 通义千问 14B 显存要求更高 (~9GB)
)

# ---- 1. 检测 Ollama 是否已安装 ------------------------------
info "检测 Ollama 安装状态..."
if ! command -v ollama >/dev/null 2>&1; then
    warn "未检测到 ollama 命令。"
    echo ""
    echo "请先安装 Ollama:"
    echo "  macOS: brew install ollama"
    echo "  Linux: curl -fsSL https://ollama.com/install.sh | sh"
    echo ""
    echo "安装完成后再次运行本脚本。"
    exit 1
fi
ok "已检测到 ollama: $(command -v ollama)"

# ---- 2. 检测 Ollama 服务是否运行 ----------------------------
info "检测 Ollama 服务状态..."
if ! curl -s --max-time 3 http://localhost:11434/api/tags >/dev/null 2>&1; then
    warn "Ollama 服务未运行,正在后台启动..."
    nohup ollama serve >/tmp/ollama.log 2>&1 &
    sleep 3
    if ! curl -s --max-time 3 http://localhost:11434/api/tags >/dev/null 2>&1; then
        err "Ollama 服务启动失败,请手动运行 'ollama serve' 后重试"
        exit 1
    fi
fi
ok "Ollama 服务正在运行"

# ---- 3. 拉取模型 --------------------------------------------
info "开始拉取本地模型,首次拉取体积较大,请耐心等待..."
echo ""
for model in "${MODELS[@]}"; do
    info "拉取模型: $model"
    if ollama pull "$model"; then
        ok "成功拉取: $model"
    else
        warn "拉取 $model 失败,跳过,继续下一个"
    fi
    echo ""
done

# ---- 4. 列出当前已安装模型 ----------------------------------
info "当前已安装的本地模型:"
ollama list
echo ""

# ---- 5. 输出 config.ini 配置提示 ----------------------------
ok "全部完成!请将 config.ini 修改为以下内容以切换到本地模型:"
echo ""
printf "\033[33m[api]\033[0m\n"
printf "\033[33mkey=ollama                       # 本地模式无需真实 Key\033[0m\n"
printf "\033[33mendpoint=http://localhost:11434/v1/chat/completions\033[0m\n"
printf "\033[33mmodel=qwen2.5:7b-instruct        # 改为上面列表中的任意模型\033[0m\n"
printf "\033[33mtranslate_endpoint=http://localhost:11434/v1/chat/completions\033[0m\n"
printf "\033[33msentiment_endpoint=http://localhost:11434/v1/chat/completions\033[0m\n"
echo ""
