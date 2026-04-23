#!/bin/sh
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

# 版本更新：V2.0 (2025-10-08 0:14) - 创建

set -eo pipefail

# 设置基于环境变量的路径
BASE_DIR="$NexusOrchPwd/NexusOrch"
if [ $# -ge 1 ]; then
    CONFIG_FILE="$1"
else
    CONFIG_FILE="$BASE_DIR/etc/batch_psql_job_runner.conf"
fi
LOG_FILE="$BASE_DIR/var/log/batch_psql_job_runner.log"
TRANSFER_SCRIPT="$BASE_DIR/tool/psql_job_runner.sh"

# 检查环境变量是否设置
if [ -z "$NexusOrchPwd" ]; then
    echo "错误：环境变量 NexusOrchPwd 未设置！" >&2
    exit 1
fi

# 检查基础目录是否存在
if [ ! -d "$BASE_DIR" ]; then
    echo "错误：基础目录 $BASE_DIR 不存在！" >&2
    exit 1
fi

# 检查配置文件是否存在
if [ ! -f "$CONFIG_FILE" ]; then
    echo "错误：配置文件 $CONFIG_FILE 不存在！" >&2
    exit 1
fi

# 确保日志目录存在
mkdir -p "$(dirname "$LOG_FILE")"

# 检查psql_job_runner.sh是否可执行
if [ ! -x "$TRANSFER_SCRIPT" ]; then
    echo "错误：脚本 $TRANSFER_SCRIPT 不存在或不可执行！" >&2
    exit 1
fi

# 记录日志的函数，同时输出到控制台和日志文件
log() {
    timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    message="[$timestamp] $1"
    echo "$message"
    echo "$message" >> "$LOG_FILE"
}

# 解析带引号的参数
parse_parameters() {
    line="$1"
    # 使用临时文件存储参数
    temp_file=$(mktemp)
    
    in_quote=0
    current_param=""
    quote_char=""
    len=${#line}
    
    for i in $(seq 0 $((len - 1))); do
        char="${line:i:1}"
        
        # 处理引号
        if [ "$char" = "'" ] || [ "$char" = '"' ]; then
            if [ $in_quote -eq 1 ] && [ "$char" = "$quote_char" ]; then
                # 闭合引号
                in_quote=0
                quote_char=""
            elif [ $in_quote -eq 0 ]; then
                # 打开引号
                in_quote=1
                quote_char="$char"
            else
                # 不同类型的引号，作为普通字符处理
                current_param="$current_param$char"
            fi
        elif [ $in_quote -eq 1 ]; then
            # 在引号内，添加所有字符（包括空格）
            current_param="$current_param$char"
        elif [ "$char" = " " ]; then
            # 空格分隔符，完成当前参数
            if [ -n "$current_param" ]; then
                echo "$current_param" >> "$temp_file"
                current_param=""
            fi
        else
            # 普通字符
            current_param="$current_param$char"
        fi
    done
    
    # 添加最后一个参数
    if [ -n "$current_param" ]; then
        echo "$current_param" >> "$temp_file"
    fi
    
    # 输出参数
    cat "$temp_file"
    rm -f "$temp_file"
}

# 读取并解析配置文件，执行所有任务
run_jobs() {
    job_count=0
    success_count=0
    fail_count=0
    start_time=$(date +%s)
    
    log "开始执行批量PSQL任务..."
    log "配置文件: $CONFIG_FILE"
    log "日志文件: $LOG_FILE"
    log "执行脚本: $TRANSFER_SCRIPT"
    log "----------------------------------------"

    # 逐行读取配置文件，忽略注释和空行
    while IFS= read -r line; do
        # 跳过注释行和空行
        if echo "$line" | grep -q '^#' || [ -z "$line" ]; then
            continue
        fi
        
        # 增加任务计数
        job_count=$((job_count + 1))
        log "开始执行任务 $job_count"
        
        # 解析参数并存储到数组
        param_file=$(mktemp)
        parse_parameters "$line" > "$param_file"
        params=()
        while IFS= read -r param; do
            params+=("$param")
        done < "$param_file"
        rm -f "$param_file"
        
        # 显示解析后的参数数量
        log "解析到 ${#params[@]} 个参数"
        
        # 调用psql_job_runner.sh并传递参数
        if "$TRANSFER_SCRIPT" "${params[@]}"; then
            log "任务 $job_count 执行成功"
            success_count=$((success_count + 1))
        else
            log "错误：任务 $job_count 执行失败"
            fail_count=$((fail_count + 1))
            # 可以选择在这里设置是否继续执行后续任务
            # exit 1  # 取消注释此行，当有任务失败时立即退出
        fi
        
        log "----------------------------------------"
    done < "$CONFIG_FILE"

    end_time=$(date +%s)
    duration=$((end_time - start_time))
    
    log "批量任务执行完成"
    log "总任务数: $job_count"
    log "成功任务数: $success_count"
    log "失败任务数: $fail_count"
    log "总耗时: $duration 秒"
}

# 执行主函数
run_jobs

exit 0
