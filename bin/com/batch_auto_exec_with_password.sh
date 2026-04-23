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

# 版本更新：V2.0 (2025-10-08 00:43) - 创建
# 版本更新：V2.0 (2025-11-03 00:53) - 修改

# 配置变量 - 使用提供的基础目录和日志路径
BASE_DIR="$NexusOrchPwd/NexusOrch"
TOOL_SCRIPT="$BASE_DIR/tool/auto_exec_with_password.sh"
LOG_FILE="$BASE_DIR/var/log/auto_exec_with_password.log"  # 日志文件路径
EXIT_ON_ERROR=true  # 遇到错误是否退出，可改为false继续执行

# 确保日志目录和临时目录存在
mkdir -p "$(dirname "$LOG_FILE")"
mkdir -p "$BASE_DIR/var/tmp"

# 显示使用帮助
show_help() {
    cat << EOF
用法: $0 <配置文件路径>

批量执行配置文件中的命令，调用工具脚本自动处理密码输入

选项:
    -h, --help      显示此帮助信息
    -v, --verbose   显示详细执行信息（同时输出到日志）
    -c, --continue  遇到错误时继续执行后续命令

配置文件格式:
    每行一条命令，格式为: "命令" "关键字" "密码"
    示例: "sh asadmin create-domain domain2" "password" "CNtrust@123$"
    空行和以#开头的注释行会被忽略
EOF
}

# 日志输出函数
log() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    local message="$1"
    echo "[$timestamp] $message"
    echo "[$timestamp] $message" >> "$LOG_FILE"
}

# 检查文件是否存在
check_file_exists() {
    local file_path="$1"
    local file_desc="$2"
    
    if [ ! -f "$file_path" ]; then
        log "错误: $file_desc $file_path 不存在"
        exit 1
    fi
    log "验证: $file_desc $file_path 存在"
}

# 执行单条命令（POSIX兼容版本）
execute_command() {
    local line_number="$1"
    local cmd="$2"
    local keyword="$3"
    local password="$4"
    
    log "=== 开始执行第 $line_number 行命令 ==="
    log "执行命令: $TOOL_SCRIPT \"$cmd\" \"$keyword\" \"$password\""
    
    # 执行命令并保存退出码
    "$TOOL_SCRIPT" "$cmd" "$keyword" "$password" > "$BASE_DIR/var/tmp/cmd_output.tmp" 2>&1
    local exit_code=$?
    
    # 输出命令结果到控制台和日志
    cat "$BASE_DIR/var/tmp/cmd_output.tmp"
    cat "$BASE_DIR/var/tmp/cmd_output.tmp" >> "$LOG_FILE"
    rm -f "$BASE_DIR/var/tmp/cmd_output.tmp"
    
    if [ $exit_code -eq 0 ]; then
        log "第 $line_number 行命令执行成功 (退出码: $exit_code)"
    else
        log "错误: 第 $line_number 行命令执行失败 (退出码: $exit_code)"
        if [ "$EXIT_ON_ERROR" = true ]; then
            log "根据配置，遇到错误将退出执行"
            exit $exit_code
        fi
    fi
    return $exit_code
}

# 处理配置文件（POSIX兼容版本）
process_config_file() {
    local config_file="$1"
    local line_number=0
    local valid_line_count=0
    
    log "开始处理配置文件: $config_file"
    
    # 使用临时文件处理配置行
    while read -r line; do
        line_number=$((line_number + 1))
        
        # 跳过空行和注释行
        if [ -z "$line" ] || echo "$line" | grep -q '^#'; then
            log "跳过第 $line_number 行: 空行或注释行"
            continue
        fi
        
        # 解析带引号的三个参数（POSIX兼容方式）
        # 移除首尾空格
        line=$(echo "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
        
        # 提取第一个引号内的内容（命令）
        cmd=$(echo "$line" | sed -n 's/^"//;s/".*$//p')
        # 移除已提取的部分
        remaining=$(echo "$line" | sed 's/^"[^"]*"//' | sed -e 's/^[[:space:]]*//')
        
        # 提取第二个引号内的内容（关键字）
        keyword=$(echo "$remaining" | sed -n 's/^"//;s/".*$//p')
        # 移除已提取的部分
        remaining=$(echo "$remaining" | sed 's/^"[^"]*"//' | sed -e 's/^[[:space:]]*//')
        
        # 提取第三个引号内的内容（密码）
        password=$(echo "$remaining" | sed -n 's/^"//;s/".*$//p')
        
        # 检查是否成功提取三个参数
        if [ -z "$cmd" ] || [ -z "$keyword" ] || [ -z "$password" ]; then
            log "错误: 第 $line_number 行参数格式错误，需要3个带引号的参数"
            if [ "$EXIT_ON_ERROR" = true ]; then
                exit 1
            else
                continue
            fi
        fi
        
        valid_line_count=$((valid_line_count + 1))
        execute_command "$line_number" "$cmd" "$keyword" "$password"
    done < "$config_file"
    
    log "配置文件处理完成，共处理 $valid_line_count 条有效命令"
}

# 主函数
main() {
    # 处理命令行选项
    while [ $# -gt 0 ]; do
        case "$1" in
            -h|--help) show_help; exit 0 ;;
            -v|--verbose) set -x; shift ;;  # 开启调试模式
            -c|--continue) EXIT_ON_ERROR=false; shift ;;
            --) shift; break ;;
            *) if [ -z "$CONFIG_FILE" ]; then
                   CONFIG_FILE="$1"
               else
                   echo "未知参数: $1"
                   show_help
                   exit 1
               fi
               shift ;;
        esac
    done
    
    # 检查配置文件参数
    if [ -z "$CONFIG_FILE" ]; then
        log "错误: 未指定配置文件路径"
        show_help
        exit 1
    fi
    
    # 检查BASE_DIR是否有效
    if [ ! -d "$BASE_DIR" ]; then
        echo "错误: 基础目录 $BASE_DIR 不存在或不是目录"
        exit 1
    fi
    
    log "===== 批量执行脚本启动 ====="
    log "基础目录: $BASE_DIR"
    log "日志文件: $LOG_FILE"
    log "配置文件: $CONFIG_FILE"
    log "工具脚本: $TOOL_SCRIPT"
    log "遇到错误时退出: $EXIT_ON_ERROR"
    
    # 验证文件存在性
    check_file_exists "$CONFIG_FILE" "配置文件"
    check_file_exists "$TOOL_SCRIPT" "工具脚本"
    
    # 处理配置文件
    process_config_file "$CONFIG_FILE"
    
    log "===== 批量执行脚本完成 ====="
    exit 0
}

# 启动主函数
main "$@"
    
