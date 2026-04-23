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

# 版本更新：V2.0 (2025-08-16 14:36) - 创建
# 版本更新：V2.0 (2026-01-03 01:44) - 修复

# ==============================================
# 初始化变量 - 可根据实际环境修改以下路径
# ==============================================
source ~/.bash_profile
# 基础路径配置，优先使用环境变量NexusOrchPwd，默认值为/dzzz
NexusOrchPwd=${NexusOrchPwd:-"/dm"}
BASE_DIR="$NexusOrchPwd/NexusOrch"

# 前置处理脚本路径
PRE_SCRIPT_PATH="$BASE_DIR/tool/make_disql_non_escaped_sql.sh"
# 执行SQL的脚本完整路径
EXECUTOR_SCRIPT_NAME="$BASE_DIR/tool/disql_query_executor_non_escaped.sh"

# ==============================================
# 显示使用帮助
# ==============================================
show_help() {
    cat << EOF
用法: $0 <disql路径> <用户名> <密码> <主机名> <端口> [输出目录] [SQL目录]

功能: 批量执行指定目录下的SQL文件，将结果输出为CSV文件，包含失败重试机制

参数说明:
    <disql路径>      - disql执行程序的完整路径（例如：/dm/dmdba/dmdbms/bin/disql）
    <用户名>         - 数据库登录用户名（例如：LICENCE_AUTH）
    <密码>           - 数据库登录密码（日志会自动脱敏显示）
    <主机名>         - 数据库主机名或IP地址（例如：LOCALHOST）
    <端口>           - 数据库端口号（例如：5236）
    [输出目录]       - 结果CSV文件的输出目录（可选，默认：/dm/tongji/当前日期/）
    [SQL目录]        - 存放SQL脚本的目录（可选，默认：$BASE_DIR/etc/disql_query_executor_non_escaped/）

示例:
    $0 /dm/dmdba/dmdbms/bin/disql LICENCE_AUTH "CNtrust@123" LOCALHOST 5236
    或
    $0 /dm/dmdba/dmdbms/bin/disql LICENCE_AUTH "CNtrust@123" LOCALHOST 5236 /dm/tongji/custom_dir/

注意事项:
    1. 脚本会自动执行前置处理脚本：$PRE_SCRIPT_PATH
    2. 每个SQL文件执行失败后会重试，最多重试5次，每次间隔5秒
    3. 密码信息会在日志中自动替换为******进行脱敏
    4. 输出目录不存在时会自动创建
    5. 只会处理指定目录下所有以.sql结尾的文件（包括子目录）
    6. 使用的SQL执行器脚本路径：$EXECUTOR_SCRIPT_NAME
    7. 基础路径可通过环境变量NexusOrchPwd设置，当前值：$NexusOrchPwd
EOF
}

# ==============================================
# 参数处理与校验
# ==============================================
# 检查是否需要显示帮助
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_help
    exit 0
fi

# 检查输入参数数量，至少需要5个必要参数
if [ $# -lt 5 ]; then
    echo "错误：参数数量不正确"
    echo "使用 -h 或 --help 查看帮助信息"
    exit 1
fi

# 解析输入参数（前5个为必选参数）
DISQL_PATH="$1"
USERNAME="$2"
PASSWORD="$3"
HOST="$4"
PORT="$5"

# 处理可选参数，设置默认值
DEFAULT_OUTPUT_DIR="/dm/tongji/$(date +%Y-%m-%d)/"
DEFAULT_SQL_DIR="$BASE_DIR/etc/disql_query_executor_non_escaped/"

OUTPUT_BASE_DIR="${6:-$DEFAULT_OUTPUT_DIR}"
SQL_DIR="${7:-$DEFAULT_SQL_DIR}"

# ==============================================
# 其他配置与初始化
# ==============================================
# 密码脱敏字符串
MASKED_PASSWORD="******"

# 初始化统计变量
SUCCESS_COUNT=0
FAIL_COUNT=0
FAILED_FILES=()

# 重试配置
MAX_RETRIES=5
RETRY_DELAY=5  # 秒

# ==============================================
# 日志函数，自动脱敏密码
# ==============================================
log() {
    local message="$1"
    # 替换密码为脱敏字符串
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] ${message//$PASSWORD/$MASKED_PASSWORD}"
}

# ==============================================
# 主执行流程
# ==============================================
log "开始执行SQL脚本处理流程"
log "环境变量信息："
log "NexusOrchPwd: $NexusOrchPwd"
log "BASE_DIR: $BASE_DIR"
log "参数信息："
log "disql路径: $DISQL_PATH"
log "用户名: $USERNAME"
log "密码: $PASSWORD"
log "主机名: $HOST"
log "端口: $PORT"
log "输出目录: $OUTPUT_BASE_DIR"
log "SQL目录: $SQL_DIR"
log "前置脚本路径: $PRE_SCRIPT_PATH"
log "执行器脚本路径: $EXECUTOR_SCRIPT_NAME"

# 检查基础目录是否存在
if [ ! -d "$BASE_DIR" ]; then
    log "错误：基础目录不存在 - $BASE_DIR"
    log "请检查NexusOrchPwd环境变量设置是否正确，当前值: $NexusOrchPwd"
    exit 1
fi

# 检查执行器脚本是否存在
if [ ! -f "$EXECUTOR_SCRIPT_NAME" ]; then
    log "错误：执行器脚本不存在 - $EXECUTOR_SCRIPT_NAME"
    exit 1
fi

# 检查执行器脚本是否可执行
if [ ! -x "$EXECUTOR_SCRIPT_NAME" ]; then
    log "警告：执行器脚本没有可执行权限，将尝试添加权限 - $EXECUTOR_SCRIPT_NAME"
    chmod +x "$EXECUTOR_SCRIPT_NAME"
    if [ $? -ne 0 ]; then
        log "错误：无法为执行器脚本添加可执行权限 - $EXECUTOR_SCRIPT_NAME"
        exit 1
    fi
fi

# 检查前置脚本是否存在
if [ ! -f "$PRE_SCRIPT_PATH" ]; then
    log "错误：前置处理脚本不存在 - $PRE_SCRIPT_PATH"
    exit 1
fi

# 执行前置脚本
log "执行前置脚本: $PRE_SCRIPT_PATH"
sh "$PRE_SCRIPT_PATH"

# 检查前置脚本执行结果
if [ $? -ne 0 ]; then
    log "错误：前置脚本执行失败，无法继续处理"
    exit 1
fi

# 创建输出目录（如果不存在）
log "创建输出目录: $OUTPUT_BASE_DIR"
mkdir -p "$OUTPUT_BASE_DIR"
if [ $? -ne 0 ]; then
    log "错误：无法创建输出目录 $OUTPUT_BASE_DIR"
    exit 1
fi

# 递归查找所有.sql文件
log "开始查找SQL目录下的所有.sql文件: $SQL_DIR"
SQL_FILES=$(find "$SQL_DIR" -type f -name "*.sql")

# 检查是否找到SQL文件
if [ -z "$SQL_FILES" ]; then
    log "警告：在 $SQL_DIR 目录下未找到任何.sql文件"
    log "执行完成 - 成功: 0, 失败: 0"
    exit 0
fi

# 处理每个SQL文件
log "开始处理SQL文件，共找到 $(echo "$SQL_FILES" | wc -l | tr -d ' ') 个文件"

while IFS= read -r sql_file; do
    # 提取文件名（不含路径和扩展名）
    filename=$(basename "$sql_file" .sql)
    # 输出CSV文件路径
    csv_file="$OUTPUT_BASE_DIR/$filename.csv"
    
    log "开始处理SQL文件: $sql_file，输出到: $csv_file"
    
    # 执行命令，最多重试MAX_RETRIES次
    retry_count=0
    success=0
    
    while [ $retry_count -lt $MAX_RETRIES ]; do
        # 执行SQL文件的命令
        sh "$EXECUTOR_SCRIPT_NAME" \
            "$DISQL_PATH" \
            "$USERNAME" \
            "$PASSWORD" \
            "$HOST" \
            "$PORT" \
            "$csv_file" \
            "@$sql_file"
        
        # 检查命令执行结果
        if [ $? -eq 0 ]; then
            log "SQL文件执行成功: $sql_file"
            success=1
            break
        else
            retry_count=$((retry_count + 1))
            if [ $retry_count -lt $MAX_RETRIES ]; then
                log "SQL文件执行失败，将在$RETRY_DELAY秒后进行第 $retry_count 次重试: $sql_file"
                sleep $RETRY_DELAY
            fi
        fi
    done
    
    # 更新统计信息
    if [ $success -eq 1 ]; then
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    else
        FAIL_COUNT=$((FAIL_COUNT + 1))
        FAILED_FILES+=("$sql_file")
        log "错误：SQL文件经 $MAX_RETRIES 次尝试后仍执行失败: $sql_file"
    fi

done <<< "$SQL_FILES"

# 输出最终统计结果
log "====================================="
log "执行结果统计："
log "成功执行的SQL文件数量: $SUCCESS_COUNT"
log "执行失败的SQL文件数量: $FAIL_COUNT"

if [ $FAIL_COUNT -gt 0 ]; then
    log "失败的SQL文件列表："
    for file in "${FAILED_FILES[@]}"; do
        log "  - $file"
    done
fi

log "所有SQL文件处理完毕"
