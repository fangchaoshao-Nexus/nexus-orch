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

# 版本更新：V2.0 (2025-11-13 02:41) - 创建

# 配置基础路径和日志
BASE_DIR="${NexusOrchPwd:-/dzzz/NexusOrch}"
LOG_DIR="$BASE_DIR/var/log"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/batch_kill_processes.log"

# 日志记录函数
log_message() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] $1" | tee -a "$LOG_FILE"
}

# 进程杀死核心函数
kill_process() {
    local line="$1"
    # 配置格式：[远程用户@]IP 进程关键字 [信号量]
    local target=$(echo "$line" | awk '{print $1}')
    local keyword=$(echo "$line" | awk '{print $2}')
    local signal=$(echo "$line" | awk '{print $3}')
    signal="${signal:-9}"  # 默认强制杀死

    # 参数校验
    if [ -z "$target" ] || [ -z "$keyword" ]; then
        log_message "ERROR: 目标或进程关键字不能为空 - $line"
        return 1
    fi

    # 构建命令（支持本地和远程）
    local kill_cmd="ps aux | grep '$keyword' | grep -v grep | awk '{print \$2}' | xargs -r kill -$signal"
    if [[ "$target" =~ @ ]]; then
        # 远程进程：user@ip
        log_message "INFO: 远程杀死 $target 中关键字为 $keyword 的进程"
        eval "ssh $target '$kill_cmd'"
    else
        # 本地进程
        log_message "INFO: 本地杀死关键字为 $keyword 的进程"
        eval "$kill_cmd"
    fi

    local result=$?
    # 验证是否杀死成功
    local check_cmd="ps aux | grep '$keyword' | grep -v grep | wc -l"
    if [[ "$target" =~ @ ]]; then
        local remaining=$(ssh "$target" "$check_cmd")
    else
        local remaining=$(eval "$check_cmd")
    fi

    if [ "$remaining" -eq 0 ]; then
        log_message "INFO: 进程杀死成功（关键字: $keyword）"
        return 0
    else
        log_message "ERROR: 进程杀死失败，仍有 $remaining 个进程残留"
        return 1
    fi
}

# 配置文件处理函数
process_config() {
    local config_file="$1"
    if [ ! -f "$config_file" ]; then
        log_message "ERROR: 配置文件不存在 - $config_file"
        exit 1
    fi

    # 备份配置文件
    cp "$config_file" "${config_file}.bak"
    log_message "INFO: 已备份配置文件到 ${config_file}.bak"

    local temp_file=$(mktemp)
    local line_num=0

    echo "开始处理配置文件: $config_file"
    echo "----------------------------------------"

    # 逐行处理
    while IFS= read -r line; do
        line_num=$((line_num + 1))
        # 空行和注释行直接保留
        if [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]]; then
            echo "$line" >> "$temp_file"
            continue
        fi

        echo "处理第 $line_num 行: $line"
        if kill_process "$line"; then
            echo "✅ 第 $line_num 行执行成功，已添加注释"
            # 执行成功的行添加#
            echo "#$line" >> "$temp_file"
        else
            echo "❌ 第 $line_num 行执行失败，保持原样"
            # 失败的行保持原样
            echo "$line" >> "$temp_file"
        fi
    done < "$config_file"

    # 替换原配置文件
    mv "$temp_file" "$config_file"
    echo "----------------------------------------"
    echo "配置文件处理完成: $config_file"
    log_message "INFO: 配置文件处理完成 - $config_file"
}

# 主程序入口
if [ $# -ne 1 ]; then
    echo "用法: $0 <配置文件路径>"
    echo "示例: $0 /dzzz/NexusOrch/etc/batch_kill_processes.conf"
    exit 1
fi

process_config "$1"
exit 0
    
