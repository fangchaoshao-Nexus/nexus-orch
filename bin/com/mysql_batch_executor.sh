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

# 版本更新：V2.0 (2025-10-08 00:43) - 创建
# 版本更新：V2.0 (2025-11-13 02:38) - 修复

# MySQL批量查询执行器
# 功能：从配置文件读取参数，批量执行SQL查询

# 配置信息
# 全局变量定义
NexusOrchPwd=${NexusOrchPwd:-"/dzzz"}  # 默认路径，如果未设置环境变量
BASE_DIR="$NexusOrchPwd/NexusOrch"
# 修正：添加缺失的左引号
CONFIG_FILE="${1:-"$BASE_DIR/etc/mysql_batch_executor.conf"}"
LOG_FILE="$BASE_DIR/var/log/mysql_batch_executor.log"
EXECUTOR_SCRIPT="$BASE_DIR/tool/mysql_query_executor.sh"
VERBOSE=false
DRY_RUN=false

# 日志函数
log_message() {
    local message_type=$1
    local message=$2
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [$message_type] $message" | tee -a "$LOG_FILE"
    
    # 如果是详细模式，同时输出到控制台
    if [ "$VERBOSE" = true ]; then
        echo "[$message_type] $message"
    fi
}

# 检查命令是否存在
check_command() {
    command -v "$1" >/dev/null 2>&1 || { log_message "ERROR" "需要 $1 命令，但未找到。请安装后再试。"; return 1; }
    return 0
}

# 确保执行器脚本具有正确的权限
ensure_executor_permissions() {
    # 检查执行器脚本是否存在
    if [ -f "$EXECUTOR_SCRIPT" ]; then
        # 检查文件权限是否为 755，如果不是则修改
        if [ "$(stat -c %a "$EXECUTOR_SCRIPT")" != "755" ]; then
            log_message "INFO" "设置执行器脚本权限为 755: $EXECUTOR_SCRIPT"
            chmod 755 "$EXECUTOR_SCRIPT" || {
                log_message "ERROR" "无法设置执行器脚本权限: $EXECUTOR_SCRIPT"
                return 1
            }
        fi
    else
        log_message "ERROR" "执行器脚本不存在: $EXECUTOR_SCRIPT"
        return 1
    fi
    return 0
}

# 解析配置文件并执行查询
parse_and_execute() {
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在: $CONFIG_FILE"
        return 1
    fi
    
    # 确保执行器脚本有正确的权限
    ensure_executor_permissions || return 1
    
    # 创建日志目录（如果不存在）
    local log_dir=$(dirname "$LOG_FILE")
    if [ ! -d "$log_dir" ]; then
        mkdir -p "$log_dir" || {
            log_message "ERROR" "无法创建日志目录: $log_dir"
            return 1
        }
    fi
    
    # 初始化计数器
    local total_queries=0
    local successful_queries=0
    local failed_queries=0
    
    # 逐行读取配置文件
    local line_number=0
    while IFS= read -r line || [ -n "$line" ]; do
        ((line_number++))
        
        # 跳过空行和注释行
        if [ -z "$line" ] || [[ "$line" =~ ^\s*# ]]; then
            continue
        fi
        
        log_message "INFO" "处理第 $line_number 行: $line"
        ((total_queries++))
        
        # 解析参数
        # 使用高级分词，处理带引号的SQL查询
        local args=()
        local in_quote=false
        local current_arg=""
        
        for (( i=0; i<${#line}; i++ )); do
            char="${line:$i:1}"
            
            if [ "$char" = "\"" ]; then
                in_quote=!$in_quote
                continue
            fi
            
            if [ "$char" = " " ] && [ "$in_quote" = false ]; then
                if [ -n "$current_arg" ]; then
                    args+=("$current_arg")
                    current_arg=""
                fi
                continue
            fi
            
            current_arg+="$char"
        done
        
        # 添加最后一个参数
        if [ -n "$current_arg" ]; then
            args+=("$current_arg")
        fi
        
        # 验证参数数量
        if [ ${#args[@]} -ne 8 ]; then
            log_message "ERROR" "第 $line_number 行参数数量不正确。需要8个参数，提供了 ${#args[@]} 个。"
            ((failed_queries++))
            continue
        fi
        
        # 预演模式下只打印命令，不执行
        if [ "$DRY_RUN" = true ]; then
            log_message "INFO" "[预演] 命令: $EXECUTOR_SCRIPT ${args[0]} ${args[1]} [PASSWORD_HIDDEN] ${args[3]} ${args[4]} ${args[5]} ${args[6]} \"${args[7]}\""
            continue
        fi
        
        # 调用执行器脚本
        log_message "INFO" "执行命令: $EXECUTOR_SCRIPT ${args[0]} ${args[1]} [PASSWORD_HIDDEN] ${args[3]} ${args[4]} ${args[5]} ${args[6]} \"${args[7]}\""
        
        # 执行命令并捕获输出和状态
        output=$("$EXECUTOR_SCRIPT" "${args[@]}" 2>&1)
        status=$?
        
        if [ $status -eq 0 ]; then
            log_message "INFO" "查询执行成功: 第 $line_number 行"
            log_message "INFO" "执行输出: $output"
            ((successful_queries++))
        else
            log_message "ERROR" "查询执行失败: 第 $line_number 行，状态码 $status"
            log_message "ERROR" "错误输出: $output"
            ((failed_queries++))
        fi
        
    done < "$CONFIG_FILE"
    
    # 输出统计结果
    log_message "INFO" "执行统计: 总共 $total_queries 个查询，成功 $successful_queries 个，失败 $failed_queries 个"
    
    if [ $failed_queries -eq 0 ]; then
        return 0
    else
        return 1
    fi
}

# 使用帮助函数
show_help() {
    echo "MySQL批量查询执行器 - 从配置文件读取参数，批量执行SQL查询"
    echo "------------------------------------------------------------------------"
    echo "使用方法: $0 [选项] [配置文件路径]"
    echo ""
    echo "选项:"
    echo "  -h, --help       显示此帮助信息"
    echo "  -v, --verbose    启用详细输出模式"
    echo "  -d, --dry-run    预演模式，不实际执行查询"
    echo "  -l, --log-file   指定日志文件路径（默认: $LOG_FILE）"
    echo ""
    echo "配置文件格式:"
    echo "  每行包含8个参数，用空格分隔，SQL查询建议用双引号包裹"
    echo ""
    echo "参数顺序:"
    echo "  1. MySQL客户端路径      2. 用户名"
    echo "  3. 密码                4. Socket文件路径"
    echo "  5. 主机地址            6. 端口号"
    echo "  7. 输出文件路径        8. SQL查询语句"
    echo ""
    echo "示例配置文件内容:"
    echo "  # MySQL客户端配置"
    echo "  /app/mysql/bin/mysql root securepass /var/run/mysqld/mysqld.sock localhost 3306 /data/query1.csv \"SELECT * FROM table1\""
    echo "  /app/mysql/bin/mysql root securepass /var/run/mysqld/mysqld.sock localhost 3306 /data/query2.csv \"SELECT COUNT(*) FROM table2\""
    echo ""
    echo "执行示例:"
    echo "  $0  # 使用默认配置文件: $CONFIG_FILE"
    echo "  $0 /path/to/config.txt"
    echo "  $0 -v -d /path/to/config.txt  # 详细预演模式"
    echo ""
    echo "注意事项:"
    echo "  1. 配置文件中的SQL查询包含空格时必须用双引号包裹"
    echo "  2. 确保执行器脚本 $EXECUTOR_SCRIPT 存在且可执行"
    echo "  3. 日志文件将记录所有执行信息和错误详情"
}

# 解析命令行参数
parse_arguments() {
    # 处理选项参数
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -l|--log-file)
                LOG_FILE="$2"
                shift 2
                ;;
            *)
                # 如果有非选项参数，覆盖默认配置文件路径
                if [ -n "$1" ]; then
                    CONFIG_FILE="$1"
                    shift
                fi
                ;;
        esac
    done
    
    # 验证配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在: $CONFIG_FILE"
        show_help
        exit 1
    fi
}

# 主函数
main() {
    # 解析命令行参数
    parse_arguments "$@"
    
    # 检查必要的命令
    check_command "mysql" || exit 1
    check_command "expect" || exit 1
    
    # 记录开始信息
    log_message "INFO" "开始批量执行MySQL查询，配置文件: $CONFIG_FILE"
    if [ "$DRY_RUN" = true ]; then
        log_message "INFO" "预演模式已启用，不会执行实际查询"
    fi
    
    # 执行主功能
    parse_and_execute
    local exit_status=$?
    
    # 记录结束信息
    if [ $exit_status -eq 0 ]; then
        log_message "INFO" "批量执行完成，所有查询已成功执行。"
        exit 0
    else
        log_message "ERROR" "批量执行过程中出现错误，请检查日志。"
        exit 1
    fi
}

# 调用主函数
main "$@"
