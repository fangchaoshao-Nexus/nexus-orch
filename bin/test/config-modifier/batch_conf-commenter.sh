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
LOG_FILE="$LOG_DIR/batch_conf-commenter.log"

# 日志记录函数
log_message() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] $1" | tee -a "$LOG_FILE"
}

# 配置文件注释核心函数
comment_config_files() {
    local line="$1"
    # 配置格式：目录路径 [文件后缀，默认.conf]
    local dir_path=$(echo "$line" | awk '{print $1}')
    local suffix=$(echo "$line" | awk '{print $2}')
    suffix="${suffix:-conf}"  # 默认处理.conf文件

    # 参数校验
    if [ ! -d "$dir_path" ]; then
        log_message "ERROR: 目录不存在 - $dir_path"
        return 1
    fi

    # 查找目标文件并注释非注释行
    log_message "INFO: 开始注释 $dir_path 下所有.$suffix 文件的非注释行"
    local files=$(find "$dir_path" -type f -name "*.$suffix")
    if [ -z "$files" ]; then
        log_message "WARNING: 未找到.$suffix 文件 - $dir_path"
        return 0  # 无文件视为成功
    fi

    local result=0
    for file in $files; do
        local temp_file=$(mktemp)
        while IFS= read -r l; do
            # 仅注释非空且非注释行
            if [[ -n "$l" && ! "$l" =~ ^[[:space:]]*# ]]; then
                echo "#[COMMENTED] $l" >> "$temp_file"
            else
                echo "$l" >> "$temp_file"
            fi
        done < "$file"
        mv "$temp_file" "$file"
        if [ $? -ne 0 ]; then
            log_message "ERROR: 注释文件失败 - $file"
            result=1
        else
            log_message "INFO: 注释文件成功 - $file"
        fi
    done

    return $result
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
        if comment_config_files "$line"; then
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
    echo "示例: $0 /dzzz/NexusOrch/etc/batch_conf-commenter.conf"
    exit 1
fi

process_config "$1"
exit 0
    
