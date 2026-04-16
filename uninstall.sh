#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1"; }

export PATH="/usr/local/bin:/opt/homebrew/bin:$HOME/.docker/bin:$PATH"

echo -e "\n${RED}================================${NC}"
echo -e "${RED}   Fabric-Realty 一键卸载脚本   ${NC}"
echo -e "${RED}================================${NC}\n"

read -p "$(echo -e "${YELLOW}警告：此操作将清除所有相关容器、网络和数据。确定继续吗？[y/N] ${NC}")" confirm
if [[ $confirm != [yY] ]]; then
    log_info "操作已取消"
    exit 0
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── 停止应用服务 ─────────────────────────────────────────────────
log_info "停止应用服务..."
cd "$SCRIPT_DIR/application"
if [ -f "docker-compose.yml" ]; then
    docker compose down -v || log_warning "应用服务清理时出现错误，继续执行..."
fi

# ── 清理区块链网络 ────────────────────────────────────────────────
log_info "清理区块链网络..."
cd "$SCRIPT_DIR/network"
if [ ! -f "./uninstall.sh" ]; then
    log_error "network/uninstall.sh 不存在"
    exit 1
fi
bash ./uninstall.sh

echo -e "\n${GREEN}================================${NC}"
echo -e "${GREEN}   卸载完成！${NC}"
echo -e "${GREEN}================================${NC}\n"
log_success "所有组件已成功清理"
log_info "若需重新安装，请运行 ./install.sh"
