#!/bin/bash
# Copyright © 2025 Jinan Nexus InfoTech Co., Ltd. 济南圈子信息技术有限公司
# All Rights Reserved. 保留所有权利，未经授权禁止转载、修改、商用
#
# 软件名称: Nexus Orchestration 软件 V2.0
# 核心声明：本软件所有代码/逻辑/设计均为纯自研开发，未引用任何第三方开源/商业代码
# 软件著作权完整归属：济南圈子信息技术有限公司

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#         http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# 版本更新：V2.0 (2025-09-15 1:05) - 创建
# 版本更新：V2.0 (2025-10-08 0:43) - 修复

# 全局变量
CONFIG_FILE=""
LOG_FILE=""
TRANSFER_SCRIPT=""
SUCCESS_COUNT=0
FAILURE_COUNT=0
BASE_DIR=""

# 日志函数
log_message() {
    local level=$1
    local message=$2
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# 检查环境函数
check_environment() {
    # 检查NexusOrchPwd环境变量
    if [ -z "$NexusOrchPwd" ]; then
        log_message "ERROR" "未设置NexusOrchPwd环境变量"
        return 1
    fi

    # 设置基于环境变量的路径
    BASE_DIR="$NexusOrchPwd/NexusOrch"
    CONFIG_FILE=${1:-"$BASE_DIR/etc/batch_transfer_file.conf"}
    LOG_FILE="$BASE_DIR/var/log/batch_transfer_file.log"
    TRANSFER_SCRIPT="$BASE_DIR/tool/transfer_file.sh"

    # 创建必要的目录
    mkdir -p "$(dirname "$LOG_FILE")"
    mkdir -p "$(dirname "$CONFIG_FILE")"

    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在 - $CONFIG_FILE"
        return 1
    fi

    # 检查传输脚本是否存在
    if [ ! -f "$TRANSFER_SCRIPT" ]; then
        log_message "ERROR" "传输脚本不存在 - $TRANSFER_SCRIPT"
        return 1
    fi

    # 检查传输脚本是否可执行
    if [ ! -x "$TRANSFER_SCRIPT" ]; then
        log_message "WARNING" "传输脚本不可执行，尝试添加执行权限..."
        chmod +x "$TRANSFER_SCRIPT" || {
            log_message "ERROR" "无法添加执行权限，请手动设置"
            return 1
        }
    fi

    return 0
}

# 执行单个传输任务函数
execute_transfer_task() {
    local SOURCE_FILE="$1"
    local REMOTE_USER="$2"
    local REMOTE_IP="$3"
    local REMOTE_PORT="$4"
    local PASSWORD="$5"
    local DESTINATION_DIR="$6"

    log_message "INFO" "处理传输任务: $SOURCE_FILE -> $REMOTE_USER@$REMOTE_IP:$DESTINATION_DIR"

    # 调用传输脚本
    ${TRANSFER_SCRIPT} ${SOURCE_FILE} ${REMOTE_USER} ${REMOTE_IP} ${REMOTE_PORT} ${PASSWORD} ${DESTINATION_DIR}

    # 检查结果
    if [ $? -eq 0 ]; then
        log_message "INFO" "任务成功: $SOURCE_FILE"
        ((SUCCESS_COUNT++))
        return 0
    else
        log_message "ERROR" "任务失败: $SOURCE_FILE"
        ((FAILURE_COUNT++))
        return 1
    fi
}

# 处理配置文件函数
process_config_file() {
    log_message "INFO" "开始批量传输，从配置文件: $CONFIG_FILE"

    # 跳过注释行和空行，处理每一行配置
    while IFS=',' read -r SOURCE_FILE REMOTE_USER REMOTE_IP REMOTE_PORT PASSWORD DESTINATION_DIR || [ -n "$SOURCE_FILE" ]; do
        # 跳过注释行和空行
        if [[ "$SOURCE_FILE" =~ ^[[:space:]]*# ]] || [ -z "$SOURCE_FILE" ]; then
            continue
        fi

        # 执行单个传输任务
        execute_transfer_task "$SOURCE_FILE" "$REMOTE_USER" "$REMOTE_IP" "$REMOTE_PORT" "$PASSWORD" "$DESTINATION_DIR"

        # 为了避免连续传输导致的连接问题，添加短暂延迟
        sleep 1
    done < "$CONFIG_FILE"

    return 0
}

# 输出统计信息函数
print_statistics() {
    log_message "INFO" "批量传输完成"
    log_message "INFO" "成功: $SUCCESS_COUNT, 失败: $FAILURE_COUNT"

    # 如果有失败的任务，以非零状态退出
    if [ $FAILURE_COUNT -gt 0 ]; then
        log_message "WARNING" "有 $FAILURE_COUNT 个传输任务失败，请查看日志获取详情"
        return 1
    fi

    return 0
}

# 主函数
main() {
    # 检查参数
    if [ $# -lt 1 ]; then
        echo "用法: $0 <配置文件路径>"
        echo "示例: $0 batch_transfer_file.conf"
        exit 1
    fi

    # 初始化计数器
    SUCCESS_COUNT=0
    FAILURE_COUNT=0

    # 检查环境
    check_environment "$1" || exit 1

    # 处理配置文件
    process_config_file

    # 输出统计信息
    print_statistics

    return $?
}

# 脚本入口点
main "$@"
exit $?
