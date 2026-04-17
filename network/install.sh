#!/bin/bash

###########################################
# Hyperledger Fabric 网络部署脚本
# 版本: 2.0 (Fabric v3.1.4)
# 描述: 自动部署三组织六节点的 Fabric 网络
#       使用 Channel Participation API（osnadmin）代替系统通道
###########################################

set -e
set -u

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO] $1${NC}"; }
log_success() { echo -e "${GREEN}[SUCCESS] $1${NC}"; }
log_error()   { echo -e "${RED}[ERROR] $1${NC}"; }

time_elapsed() {
    local elapsed=$(( $(date +%s) - $1 ))
    local h=$((elapsed/3600)) m=$(((elapsed%3600)/60)) s=$((elapsed%60))
    [ $h -gt 0 ] && printf "%d小时%d分钟%d秒" $h $m $s && return
    [ $m -gt 0 ] && printf "%d分钟%d秒" $m $s && return
    printf "%d秒" $s
}

execute_with_timer() {
    local name=$1 cmd=$2 t=$(date +%s)
    echo -e "${BLUE}[开始] $name...${NC}"
    eval "$cmd"
    echo -e "${GREEN}[完成] $name (耗时: $(time_elapsed $t))${NC}"
}

wait_for() {
    local op=$1 sec=$2 t=$(date +%s)
    echo -e "${BLUE}[等待] $op...${NC}"
    sleep $sec
    echo -e "${GREEN}[完成] $op (耗时: $(time_elapsed $t))${NC}"
}

TOTAL_STEPS=13
NETWORK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
show_progress() {
    local step=$1 name=$2 start=${3:-}
    local tags=("" "🔧[环境]" "🧹[清理]" "🛠️[工具]" "🔑[证书]" "📦[通道块]"
                "🚀[启动]" "⚓[Orderer加入]" "🔗[Peer加入]"
                "📦[打包]" "💾[安装]" "✅[批准]" "📤[提交]" "🔍[验证]")
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log_info "${tags[$step]} [步骤 $step/$TOTAL_STEPS] $name"
    [ -n "$start" ] && echo -e "${BLUE}已耗时: $(time_elapsed $start)${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

check_prerequisites() {
    for cmd in docker; do
        command -v $cmd &>/dev/null || { log_error "未找到命令: $cmd"; exit 1; }
    done
    docker compose version &>/dev/null || { log_error "未找到 docker compose 插件"; exit 1; }
    docker info &>/dev/null || { log_error "Docker 服务未运行"; exit 1; }
    log_success "前置条件检查通过"
}

###########################################
# 配置参数
###########################################

NETWORK_STARTUP_WAIT=15
CHAINCODE_INIT_WAIT=5
RAFT_ELECTION_WAIT=20

DOMAIN="togettoyou.com"
ORG1_DOMAIN="org1.${DOMAIN}"
ORG2_DOMAIN="org2.${DOMAIN}"
ORG3_DOMAIN="org3.${DOMAIN}"
CLI_CONTAINER="cli.${DOMAIN}"
CLI_CMD="docker exec ${CLI_CONTAINER} bash -c"

HYPERLEDGER_PATH="/etc/hyperledger"
CONFIG_PATH="${HYPERLEDGER_PATH}/config"
CRYPTO_PATH="${HYPERLEDGER_PATH}/crypto-config"

ChannelName="mychannel"
ChainCodeName="mychaincode"
Version="1.0.0"
Sequence="1"
CHAINCODE_PATH="/opt/gopath/src/chaincode"
CHAINCODE_PACKAGE="${CHAINCODE_PATH}/chaincode_${Version}.tar.gz"

# 使用 fabric-peer:3.1.4 镜像运行需要与 Fabric 3.x 兼容的命令（approve/commit/invoke/query）
PEER_CMD="docker run --rm --network fabric_togettoyou_network -v ${NETWORK_DIR}/crypto-config:${CRYPTO_PATH} -v ${NETWORK_DIR}/../chaincode:${CHAINCODE_PATH} -v ${NETWORK_DIR}/config:${CONFIG_PATH} hyperledger/fabric-peer:3.1.4 bash -c"

ORDERER1_ADDRESS="orderer1.${DOMAIN}:7050"
ORDERER_CA="${CRYPTO_PATH}/ordererOrganizations/${DOMAIN}/orderers/orderer1.${DOMAIN}/msp/tlscacerts/tlsca.${DOMAIN}-cert.pem"

# Orderer admin API（osnadmin 使用）
ORDERER_ADMIN_CA="${CRYPTO_PATH}/ordererOrganizations/${DOMAIN}/tlsca/tlsca.${DOMAIN}-cert.pem"

PEER_ORGS_MSP_PATH="${CRYPTO_PATH}/peerOrganizations"
CORE_PEER_TLS_ENABLED=true

generate_peer_config() {
    local org=$1 peer=$2
    local org_domain="org${org}.${DOMAIN}"
    local peer_name="peer${peer}.${org_domain}"
    eval "ORG${org}_PEER${peer}_ADDRESS=\"${peer_name}:7051\""
    eval "ORG${org}_PEER${peer}_LOCALMSPID=\"Org${org}MSP\""
    eval "ORG${org}_PEER${peer}_MSPCONFIGPATH=\"${PEER_ORGS_MSP_PATH}/${org_domain}/users/Admin@${org_domain}/msp\""
    eval "ORG${org}_PEER${peer}_TLS_ROOTCERT_FILE=\"${PEER_ORGS_MSP_PATH}/${org_domain}/peers/${peer_name}/tls/ca.crt\""
    eval "ORG${org}_PEER${peer}_TLS_CERT_FILE=\"${PEER_ORGS_MSP_PATH}/${org_domain}/peers/${peer_name}/tls/server.crt\""
    eval "ORG${org}_PEER${peer}_TLS_KEY_FILE=\"${PEER_ORGS_MSP_PATH}/${org_domain}/peers/${peer_name}/tls/server.key\""
}

generate_cli_config() {
    local org=$1 peer=$2
    eval "Org${org}Peer${peer}Cli=\"CORE_PEER_ADDRESS=\${ORG${org}_PEER${peer}_ADDRESS} \\
CORE_PEER_LOCALMSPID=\${ORG${org}_PEER${peer}_LOCALMSPID} \\
CORE_PEER_MSPCONFIGPATH=\${ORG${org}_PEER${peer}_MSPCONFIGPATH} \\
CORE_PEER_TLS_ENABLED=\${CORE_PEER_TLS_ENABLED} \\
CORE_PEER_TLS_ROOTCERT_FILE=\${ORG${org}_PEER${peer}_TLS_ROOTCERT_FILE} \\
CORE_PEER_TLS_CERT_FILE=\${ORG${org}_PEER${peer}_TLS_CERT_FILE} \\
CORE_PEER_TLS_KEY_FILE=\${ORG${org}_PEER${peer}_TLS_KEY_FILE}\""
}

for org in 1 2 3; do
    for peer in 0 1; do
        generate_peer_config $org $peer
        generate_cli_config $org $peer
    done
done

# 生成 osnadmin 加入通道命令（使用各 orderer 自身的 TLS 证书作为 mTLS 客户端证书）
osnadmin_join() {
    local orderer_num=$1
    local admin_port=$2
    local orderer_name="orderer${orderer_num}.${DOMAIN}"
    local cert_base="${CRYPTO_PATH}/ordererOrganizations/${DOMAIN}/orderers/${orderer_name}/tls"
    $CLI_CMD "osnadmin channel join \
        --channelID ${ChannelName} \
        --config-block ${CONFIG_PATH}/${ChannelName}.block \
        -o ${orderer_name}:9443 \
        --ca-file ${ORDERER_ADMIN_CA} \
        --client-cert ${cert_base}/server.crt \
        --client-key ${cert_base}/server.key"
}

###########################################
# 主程序
###########################################

main() {
    local start_time=$(date +%s)
    log_info "Hyperledger Fabric v3.1.4 网络部署脚本启动"

    # 步骤 1: 检查环境
    show_progress 1 "检查环境依赖" $start_time
    execute_with_timer "检查前置条件" "check_prerequisites"

    # 确认
    echo -e "${RED}注意：倘若您之前已经部署过了 network，执行该脚本会丢失之前的数据！${NC}"
    read -p "你确定要继续执行吗？请输入 Y 或 y 继续执行：" confirm
    [[ "$confirm" != "Y" && "$confirm" != "y" ]] && { log_info "用户取消执行"; exit 2; }

    # 步骤 2: 清理环境
    show_progress 2 "清理环境" $start_time
    execute_with_timer "清理环境" "./uninstall.sh"
    mkdir -p config crypto-config data

    # 步骤 3: 启动工具容器
    show_progress 3 "部署工具容器" $start_time
    execute_with_timer "部署工具容器" "docker compose up -d ${CLI_CONTAINER}"

    # 步骤 4: 生成证书
    show_progress 4 "生成证书和密钥（MSP 材料）" $start_time
    execute_with_timer "生成证书和密钥" \
        "$CLI_CMD \"cryptogen generate --config=${HYPERLEDGER_PATH}/crypto-config.yaml --output=${CRYPTO_PATH}\""

    # 步骤 5: 生成通道创世区块（Fabric v3：直接生成应用通道块，无需系统通道）
    show_progress 5 "生成通道创世区块" $start_time
    execute_with_timer "生成通道块" \
        "$CLI_CMD \"configtxgen -configPath ${HYPERLEDGER_PATH} -profile SampleChannel \
        -outputBlock ${CONFIG_PATH}/${ChannelName}.block -channelID ${ChannelName}\""

    # 步骤 6: 启动所有节点
    show_progress 6 "启动所有节点" $start_time
    execute_with_timer "启动节点" "docker compose up -d"
    wait_for "等待节点启动（${NETWORK_STARTUP_WAIT}秒）" $NETWORK_STARTUP_WAIT

    # 步骤 7: Orderer 通过 Channel Participation API 加入通道（Fabric v3 新方式）
    show_progress 7 "Orderer 加入通道（osnadmin）" $start_time
    execute_with_timer "orderer1 加入通道" "osnadmin_join 1 9443"
    execute_with_timer "orderer2 加入通道" "osnadmin_join 2 9443"
    execute_with_timer "orderer3 加入通道" "osnadmin_join 3 9443"
    wait_for "等待 Raft 选举完成（${RAFT_ELECTION_WAIT}秒）" $RAFT_ELECTION_WAIT

    # 步骤 8: Peer 加入通道
    show_progress 8 "Peer 加入通道" $start_time
    execute_with_timer "Org1Peer0 加入通道" "$CLI_CMD \"$Org1Peer0Cli peer channel join -b ${CONFIG_PATH}/${ChannelName}.block\""
    execute_with_timer "Org1Peer1 加入通道" "$CLI_CMD \"$Org1Peer1Cli peer channel join -b ${CONFIG_PATH}/${ChannelName}.block\""
    execute_with_timer "Org2Peer0 加入通道" "$CLI_CMD \"$Org2Peer0Cli peer channel join -b ${CONFIG_PATH}/${ChannelName}.block\""
    execute_with_timer "Org2Peer1 加入通道" "$CLI_CMD \"$Org2Peer1Cli peer channel join -b ${CONFIG_PATH}/${ChannelName}.block\""
    execute_with_timer "Org3Peer0 加入通道" "$CLI_CMD \"$Org3Peer0Cli peer channel join -b ${CONFIG_PATH}/${ChannelName}.block\""
    execute_with_timer "Org3Peer1 加入通道" "$CLI_CMD \"$Org3Peer1Cli peer channel join -b ${CONFIG_PATH}/${ChannelName}.block\""

    # 步骤 9: 打包链码
    show_progress 9 "打包链码" $start_time
    execute_with_timer "打包链码" \
        "$CLI_CMD \"peer lifecycle chaincode package ${CHAINCODE_PACKAGE} \
        --path ${CHAINCODE_PATH} --lang golang --label chaincode_${Version}\""

    # 步骤 10: 安装链码（预先拉取链码构建镜像，避免 peer 内部拉取失败）
    show_progress 10 "安装链码" $start_time
    log_info "预拉取链码构建镜像及 peer 工具镜像..."
    docker pull hyperledger/fabric-ccenv:3.1.4 || { log_error "拉取 fabric-ccenv:3.1.4 失败，请检查网络后重试"; exit 1; }
    docker pull hyperledger/fabric-baseos:3.1.4 || { log_error "拉取 fabric-baseos:3.1.4 失败，请检查网络后重试"; exit 1; }
    docker pull hyperledger/fabric-peer:3.1.4 || { log_error "拉取 fabric-peer:3.1.4 失败，请检查网络后重试"; exit 1; }
    execute_with_timer "Org1Peer0 安装" "$CLI_CMD \"$Org1Peer0Cli peer lifecycle chaincode install ${CHAINCODE_PACKAGE}\""
    execute_with_timer "Org1Peer1 安装" "$CLI_CMD \"$Org1Peer1Cli peer lifecycle chaincode install ${CHAINCODE_PACKAGE}\""
    execute_with_timer "Org2Peer0 安装" "$CLI_CMD \"$Org2Peer0Cli peer lifecycle chaincode install ${CHAINCODE_PACKAGE}\""
    execute_with_timer "Org2Peer1 安装" "$CLI_CMD \"$Org2Peer1Cli peer lifecycle chaincode install ${CHAINCODE_PACKAGE}\""
    execute_with_timer "Org3Peer0 安装" "$CLI_CMD \"$Org3Peer0Cli peer lifecycle chaincode install ${CHAINCODE_PACKAGE}\""
    execute_with_timer "Org3Peer1 安装" "$CLI_CMD \"$Org3Peer1Cli peer lifecycle chaincode install ${CHAINCODE_PACKAGE}\""

    # 步骤 11: 批准链码
    show_progress 11 "批准链码" $start_time
    PackageID=$($CLI_CMD "$Org1Peer0Cli peer lifecycle chaincode calculatepackageid ${CHAINCODE_PACKAGE}")
    execute_with_timer "Org1 批准" \
        "$PEER_CMD \"$Org1Peer0Cli peer lifecycle chaincode approveformyorg \
        -o $ORDERER1_ADDRESS --channelID $ChannelName --name $ChainCodeName \
        --version $Version --package-id $PackageID --sequence $Sequence \
        --tls --cafile $ORDERER_CA --waitForEvent --waitForEventTimeout 60s\""
    execute_with_timer "Org2 批准" \
        "$PEER_CMD \"$Org2Peer0Cli peer lifecycle chaincode approveformyorg \
        -o $ORDERER1_ADDRESS --channelID $ChannelName --name $ChainCodeName \
        --version $Version --package-id $PackageID --sequence $Sequence \
        --tls --cafile $ORDERER_CA --waitForEvent --waitForEventTimeout 60s\""
    execute_with_timer "Org3 批准" \
        "$PEER_CMD \"$Org3Peer0Cli peer lifecycle chaincode approveformyorg \
        -o $ORDERER1_ADDRESS --channelID $ChannelName --name $ChainCodeName \
        --version $Version --package-id $PackageID --sequence $Sequence \
        --tls --cafile $ORDERER_CA --waitForEvent --waitForEventTimeout 60s\""

    # 检查各组织批准情况
    log_info "检查批准状态..."
    $PEER_CMD "$Org1Peer0Cli peer lifecycle chaincode checkcommitreadiness \
        --channelID $ChannelName --name $ChainCodeName \
        --version $Version --sequence $Sequence \
        --tls --cafile $ORDERER_CA --output json" || true

    # 步骤 12: 提交链码
    show_progress 12 "提交链码" $start_time
    execute_with_timer "提交链码定义" \
        "$PEER_CMD \"$Org1Peer0Cli peer lifecycle chaincode commit \
        -o $ORDERER1_ADDRESS --channelID $ChannelName --name $ChainCodeName \
        --version $Version --sequence $Sequence --tls --cafile $ORDERER_CA \
        --peerAddresses $ORG1_PEER0_ADDRESS --tlsRootCertFiles $ORG1_PEER0_TLS_ROOTCERT_FILE \
        --peerAddresses $ORG2_PEER0_ADDRESS --tlsRootCertFiles $ORG2_PEER0_TLS_ROOTCERT_FILE \
        --peerAddresses $ORG3_PEER0_ADDRESS --tlsRootCertFiles $ORG3_PEER0_TLS_ROOTCERT_FILE \
        --waitForEvent --waitForEventTimeout 120s\""

    # 步骤 13: 初始化并验证
    show_progress 13 "初始化并验证" $start_time
    execute_with_timer "初始化链码" \
        "$PEER_CMD \"$Org1Peer0Cli peer chaincode invoke \
        -o $ORDERER1_ADDRESS -C $ChannelName -n $ChainCodeName \
        -c '{\\\"function\\\":\\\"InitLedger\\\",\\\"Args\\\":[]}' \
        --tls --cafile $ORDERER_CA \
        --peerAddresses $ORG1_PEER0_ADDRESS --tlsRootCertFiles $ORG1_PEER0_TLS_ROOTCERT_FILE \
        --peerAddresses $ORG2_PEER0_ADDRESS --tlsRootCertFiles $ORG2_PEER0_TLS_ROOTCERT_FILE \
        --peerAddresses $ORG3_PEER0_ADDRESS --tlsRootCertFiles $ORG3_PEER0_TLS_ROOTCERT_FILE\""

    wait_for "等待链码初始化（${CHAINCODE_INIT_WAIT}秒）" $CHAINCODE_INIT_WAIT

    if $PEER_CMD "$Org1Peer0Cli peer chaincode query -C $ChannelName -n $ChainCodeName -c '{\"Args\":[\"Hello\"]}'" 2>&1 | grep -q "hello"; then
        log_success "【恭喜！】network 部署成功 (总耗时: $(time_elapsed $start_time))"
        exit 0
    fi

    log_error "【警告】network 未部署成功，请检查日志。(总耗时: $(time_elapsed $start_time))"
    exit 1
}

main "$@"
