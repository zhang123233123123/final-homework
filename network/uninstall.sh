#!/bin/bash

###########################################
# Hyperledger Fabric 网络清理脚本
# 版本: 2.0 (Fabric v3.1.4)
###########################################

set -e
set -u

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO] $1${NC}"; }
log_success() { echo -e "${GREEN}[SUCCESS] $1${NC}"; }
log_error()   { echo -e "${RED}[ERROR] $1${NC}"; }

check_docker() {
    docker info &>/dev/null || { log_error "Docker 服务未运行"; exit 1; }
    log_success "Docker 服务运行正常"
}

clean_containers() {
    log_info "清理相关 Docker 容器..."
    docker compose down --volumes --remove-orphans 2>/dev/null || true
    docker rm -f $(docker ps -a | grep "dev-peer" | awk '{print $1}') 2>/dev/null || true
    log_success "Docker 容器清理完成"
}

clean_chaincode() {
    log_info "清理链码相关容器和镜像..."
    docker rmi -f $(docker images -a | grep "dev-peer" | awk '{print $3}') 2>/dev/null || true
    log_success "链码清理完成"
}

clean_files() {
    log_info "清理数据文件..."
    rm -rf config crypto-config data
    log_success "数据文件清理完成"
}

main() {
    log_info "开始清理 Fabric 网络环境..."
    check_docker
    clean_containers
    clean_chaincode
    clean_files
    log_success "Fabric 网络环境清理完成！"
}

main "$@"
