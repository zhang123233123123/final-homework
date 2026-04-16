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

# 补全 Mac 上 Docker Desktop 常见安装路径
export PATH="/usr/local/bin:/opt/homebrew/bin:$HOME/.docker/bin:$PATH"

check_command() {
    if ! command -v "$1" &> /dev/null; then
        log_error "$1 命令未找到，请确保已安装 Docker Desktop 并已启动"
        log_error "下载地址: https://www.docker.com/products/docker-desktop/"
        exit 1
    fi
}

echo -e "\n${GREEN}================================${NC}"
echo -e "${GREEN}   Fabric-Realty 一键安装脚本   ${NC}"
echo -e "${GREEN}================================${NC}\n"

log_info "检查必要依赖..."
check_command docker
docker compose version &> /dev/null || { log_error "docker compose 插件未安装，请升级 Docker Desktop"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── 第一步：部署 Fabric 区块链网络 ──────────────────────────────
log_info "【1/2】部署区块链网络..."
cd "$SCRIPT_DIR/network"
if [ ! -f "./install.sh" ]; then
    log_error "network/install.sh 不存在"
    exit 1
fi
bash ./install.sh
log_success "区块链网络部署完成"

# ── 第二步：构建并启动应用服务 ──────────────────────────────────
log_info "【2/2】构建并启动应用服务（首次构建镜像较慢，请耐心等待）..."
cd "$SCRIPT_DIR/application"
docker compose build
docker compose up -d
log_success "应用服务已启动"

# ── 获取 Cloudflare 公网 URL ────────────────────────────────────
log_info "等待 Cloudflare Tunnel 获取公网地址（最多 60 秒）..."
CF_URL=""
for i in $(seq 1 30); do
    CF_URL=$(docker logs fabric-realty.cloudflared 2>&1 \
        | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' \
        | head -1)
    [ -n "$CF_URL" ] && break
    sleep 2
done

echo -e "\n${GREEN}================================${NC}"
echo -e "${GREEN}   安装部署完成！${NC}"
echo -e "${GREEN}================================${NC}"
echo -e "  本地访问:     ${BLUE}http://localhost:8000${NC}"
if [ -n "$CF_URL" ]; then
    echo -e "  公网访问:     ${GREEN}${CF_URL}${NC}"
else
    log_warning "未能获取 Cloudflare 公网地址，可稍后运行:"
    echo -e "  docker logs fabric-realty.cloudflared 2>&1 | grep trycloudflare"
fi
echo -e "${GREEN}================================${NC}\n"
