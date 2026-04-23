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

# 版本更新：V2.0 (2025-11-12 18:25) - 创建

# 全局变量
CONFIG_FILE=""
LOG_FILE=""
KILL_SCRIPT=""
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
    CONFIG_FILE=${1:-"$BASE_DIR/etc/batch_kill_processes.conf"}
    LOG_FILE="$BASE_DIR/var/log/batch_kill_processes.log"
    KILL_SCRIPT="$BASE_DIR/tool/kill_processes.sh"

    # 创建必要的目录
    mkdir -p "$(dirname "$LOG_FILE")"
    mkdir -p "$(dirname "$CONFIG_FILE")"

    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在 - $CONFIG_FILE"
        return 1
    fi

    # 检查执行脚本是否存在
    if [ ! -f "$KILL_SCRIPT" ]; then
        log_message "ERROR" "执行脚本不存在 - $KILL_SCRIPT"
        return 1
    fi

    # 检查执行脚本是否可执行
    if [ ! -x "$KILL_SCRIPT" ]; then
        log_message "WARNING" "执行脚本不可执行，尝试添加执行权限..."
        chmod +x "$KILL_SCRIPT" || {
            log_message "ERROR" "无法添加执行权限，请手动设置"
            return 1
        }
    fi

    return 0
}

# 执行单个杀死进程任务函数
execute_kill_process_task() {
    local KEYWORD="$1"

    log_message "INFO" "处理杀死进程任务: $KEYWORD"

    # 调用执行脚本
    ${KILL_SCRIPT} "$KEYWORD"

    # 检查结果
    if [ $? -eq 0 ]; then
        log_message "INFO" "任务成功: $KEYWORD"
        ((SUCCESS_COUNT++))
        return 0
    else
        log_message "ERROR" "任务失败: $KEYWORD"
        ((FAILURE_COUNT++))
        return 1
    fi
}

# 处理配置文件函数
process_config_file() {
    log_message "INFO" "开始批量杀死进程，从配置文件: $CONFIG_FILE"

    # 使用临时文件存储解析后的配置
    TEMP_CONFIG=$(mktemp)

    # 处理配置文件中的每一行，去除注释和空行
    while IFS= read -r line || [ -n "$line" ]; do
        # 跳过注释行和空行
        if [[ "$line" =~ ^[[:space:]]*# ]] || [ -z "$line" ]; then
            continue
        fi

        echo "$line" >> "$TEMP_CONFIG"
    done < "$CONFIG_FILE"

    # 使用解析后的配置文件执行任务
    while IFS= read -r KEYWORD || [ -n "$KEYWORD" ]; do
        # 执行单个杀死进程任务
        execute_kill_process_task "$KEYWORD"

        # 为了避免连续操作导致的问题，添加短暂延迟
        sleep 1
    done < "$TEMP_CONFIG"

    # 清理临时文件
    rm -f "$TEMP_CONFIG"

    return 0
}

# 输出统计信息函数
print_statistics() {
    log_message "INFO" "批量杀死进程完成"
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
        echo "示例: $0 batch_kill_processes.conf"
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
