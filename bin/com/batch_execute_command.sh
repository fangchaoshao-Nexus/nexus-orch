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

# 版本更新：V2.0 (2025-10-08 0:43) - 创建
# 版本更新：V2.0 (2025-11-12 18:25) - 修复

# 全局变量
CONFIG_FILE=""
LOG_FILE=""
EXECUTE_SCRIPT=""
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
    CONFIG_FILE=${1:-"$BASE_DIR/etc/batch_execute_command.conf"}
    LOG_FILE="$BASE_DIR/var/log/batch_execute_command.log"
    EXECUTE_SCRIPT="$BASE_DIR/tool/remote_execute.sh"

    # 创建必要的目录
    mkdir -p "$(dirname "$LOG_FILE")"
    mkdir -p "$(dirname "$CONFIG_FILE")"

    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在 - $CONFIG_FILE"
        return 1
    fi

    # 检查执行脚本是否存在
    if [ ! -f "$EXECUTE_SCRIPT" ]; then
        log_message "ERROR" "执行脚本不存在 - $EXECUTE_SCRIPT"
        return 1
    fi

    # 检查执行脚本是否可执行
    if [ ! -x "$EXECUTE_SCRIPT" ]; then
        log_message "WARNING" "执行脚本不可执行，尝试添加执行权限..."
        chmod +x "$EXECUTE_SCRIPT" || {
            log_message "ERROR" "无法添加执行权限，请手动设置"
            return 1
        }
    fi

    return 0
}

# 执行单个远程命令任务函数
execute_remote_command_task() {
    local REMOTE_USER="$1"
    local REMOTE_IP="$2"
    local REMOTE_PORT="$3"
    local PASSWORD="$4"
    shift 4
    local REMOTE_COMMAND="$*"

    log_message "INFO" "处理远程命令任务: $REMOTE_COMMAND on $REMOTE_USER@$REMOTE_IP"

    # 调用执行脚本
    ${EXECUTE_SCRIPT} "$REMOTE_USER" "$REMOTE_IP" "$REMOTE_PORT" "$PASSWORD" "$REMOTE_COMMAND"

    # 检查结果
    if [ $? -eq 0 ]; then
        log_message "INFO" "任务成功: $REMOTE_COMMAND"
        ((SUCCESS_COUNT++))
        return 0
    else
        log_message "ERROR" "任务失败: $REMOTE_COMMAND"
        ((FAILURE_COUNT++))
        return 1
    fi
}

# 处理配置文件函数
process_config_file() {
    log_message "INFO" "开始批量执行命令，从配置文件: $CONFIG_FILE"

    # 使用临时文件存储解析后的配置
    TEMP_CONFIG=$(mktemp)

    # 处理配置文件中的每一行
    while IFS= read -r line || [ -n "$line" ]; do
        # 跳过注释行和空行
        if [[ "$line" =~ ^[[:space:]]*# ]] || [ -z "$line" ]; then
            echo "$line" >> "$TEMP_CONFIG"
            continue
        fi

        # 使用bash的分词功能解析参数，同时保留引号内的内容作为一个整体
        args=()
        while [[ $line =~ [^[:space:]]+ ]]; do
            if [[ $line =~ ^\" ]]; then
                # 处理带引号的参数
                line="${line#\"}"
                quoted_part="${line%%\"*}"
                args+=("$quoted_part")
                line="${line#*\"}"
            else
                # 处理不带引号的参数
                arg="${line%%[[:space:]]*}"
                args+=("$arg")
                line="${line#$arg}"
            fi
            # 去除前导空格
            line="${line#"${line%%[![:space:]]*}"}"
        done

        # 检查参数数量是否至少为 5（用户 + IP + 端口 + 密码 + 启动命令）
        if [ ${#args[@]} -ge 5 ]; then
            # 提取用户、IP、端口、密码和启动命令
            user="${args[0]}"
            ip="${args[1]}"
            port="${args[2]}"
            password="${args[3]}"
            command="${args[@]:4}"  # 从第4个索引开始的所有参数作为命令
            echo "$user,$ip,$port,$password,$command" >> "$TEMP_CONFIG"
        else
            log_message "WARNING" "跳过格式错误的行: $line (参数数量: ${#args[@]}, 至少应为 5)"
        fi
    done < "$CONFIG_FILE"

    # 使用解析后的配置文件执行任务
    while IFS=',' read -r REMOTE_USER REMOTE_IP REMOTE_PORT PASSWORD REMOTE_COMMAND || [ -n "$REMOTE_COMMAND" ]; do
        # 跳过注释行和空行
        if [[ "$REMOTE_USER" =~ ^[[:space:]]*# ]] || [ -z "$REMOTE_USER" ]; then
            continue
        fi

        # 执行单个远程命令任务
        execute_remote_command_task "$REMOTE_USER" "$REMOTE_IP" "$REMOTE_PORT" "$PASSWORD" "$REMOTE_COMMAND"

        # 为了避免连续传输导致的连接问题，添加短暂延迟
        sleep 1
    done < "$TEMP_CONFIG"

    # 清理临时文件
    rm -f "$TEMP_CONFIG"

    return 0
}

# 输出统计信息函数
print_statistics() {
    log_message "INFO" "批量执行命令完成"
    log_message "INFO" "成功: $SUCCESS_COUNT, 失败: $FAILURE_COUNT"

    # 如果有失败的任务，以非零状态退出
    if [ $FAILURE_COUNT -gt 0 ]; then
        log_message "WARNING" "有 $FAILURE_COUNT 个执行任务失败，请查看日志获取详情"
        return 1
    fi

    return 0
}

# 主函数
main() {
    # 检查参数
    if [ $# -lt 1 ]; then
        echo "用法: $0 <配置文件路径>"
        echo "示例: $0 batch_execute_command.conf"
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
