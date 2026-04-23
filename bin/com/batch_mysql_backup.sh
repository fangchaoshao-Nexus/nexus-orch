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

# 版本更新：V2.0 (2025-07-08 01:13) - 创建
# 版本更新：V2.0 (2025-10-08 00:43) - 修复

# MySQL批量备份脚本
# 功能：从配置文件读取参数，批量执行MySQL数据库备份

# 配置信息
BASE_DIR="$NexusOrchPwd/NexusOrch"
CONFIG_FILE="$BASE_DIR/etc/mysql_backup.conf"  # 配置文件路径
LOG_FILE="$BASE_DIR/var/log/mysql_batch_backup.log"  # 日志文件路径
BACKUP_SCRIPT="$BASE_DIR/tool/mysql_backup.sh"  # 备份脚本路径

# 日志函数
log_message() {
    local message_type=$1
    local message=$2
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [$message_type] $message" | tee -a "$LOG_FILE"
}

# 调试函数
debug_message() {
    # 只有当DEBUG环境变量设置为1时才输出调试信息
    if [ "$DEBUG" = "1" ]; then
        log_message "DEBUG" "$1"
    fi
}

# 使用帮助函数
show_help() {
    echo "MySQL批量备份脚本"
    echo "用法: $0 [选项] [配置文件]"
    echo ""
    echo "选项:"
    echo "  -c, --config FILE   指定配置文件路径 (默认: $CONFIG_FILE)"
    echo "  -l, --log FILE      指定日志文件路径 (默认: $LOG_FILE)"
    echo "  -s, --script PATH   指定备份脚本路径 (默认: $BACKUP_SCRIPT)"
    echo "  -h, --help          显示此帮助信息"
    echo ""
    echo "配置文件格式:"
    echo "每行包含8个参数，用空格分隔:"
    echo "mysqldump_path username password port socket host database backup_dir"
}

# 验证配置函数
validate_config() {
    # 检查NexusOrchPwd是否设置
    if [ -z "$NexusOrchPwd" ]; then
        log_message "ERROR" "NexusOrchPwd环境变量未设置"
        return 1
    fi
    
    # 调试信息：显示基础目录
    debug_message "基础目录: $BASE_DIR"
    
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在: $CONFIG_FILE"
        
        # 额外的调试信息
        debug_message "检查配置文件路径:"
        debug_message "  NexusOrchPwd = $NexusOrchPwd"
        debug_message "  BASE_DIR = $BASE_DIR"
        debug_message "  CONFIG_FILE = $CONFIG_FILE"
        debug_message "  文件是否存在: $(test -f "$CONFIG_FILE" && echo "是" || echo "否")"
        debug_message "  文件权限: $(ls -l "$(dirname "$CONFIG_FILE")" 2>/dev/null || echo "目录不存在")"
        
        return 1
    fi
    
    # 检查备份脚本是否存在且可执行
    if [ ! -x "$BACKUP_SCRIPT" ]; then
        if [ -f "$BACKUP_SCRIPT" ]; then
            # 文件存在但不可执行，尝试赋予755权限
            log_message "INFO" "备份脚本不可执行，尝试赋予755权限: $BACKUP_SCRIPT"
            chmod 755 "$BACKUP_SCRIPT"
            
            # 再次检查是否可执行
            if [ ! -x "$BACKUP_SCRIPT" ]; then
                log_message "ERROR" "无法赋予备份脚本执行权限，请检查文件权限"
                debug_message "  文件权限: $(ls -l "$BACKUP_SCRIPT" 2>/dev/null || echo "文件不存在")"
                return 1
            else
                log_message "INFO" "成功赋予备份脚本执行权限"
            fi
        else
            log_message "ERROR" "备份脚本不存在: $BACKUP_SCRIPT"
            debug_message "  文件是否存在: $(test -f "$BACKUP_SCRIPT" && echo "是" || echo "否")"
            debug_message "  文件权限: $(ls -l "$(dirname "$BACKUP_SCRIPT")" 2>/dev/null || echo "目录不存在")"
            return 1
        fi
    fi
    
    return 0
}

# 执行批量备份函数
execute_batch_backup() {
    # 初始化成功和失败计数器
    local success_count=0
    local failure_count=0
    
    # 读取配置文件并执行备份
    log_message "INFO" "开始批量备份MySQL数据库"
    while IFS= read -r line; do
        # 跳过空行和注释行
        if [[ -z "$line" || "$line" =~ ^# ]]; then
            continue
        fi
        
        # 分割参数
        read -r -a params <<< "$line"
        
        # 验证参数数量
        if [ "${#params[@]}" -ne 8 ]; then
            log_message "ERROR" "配置行参数数量不正确: $line"
            ((failure_count++))
            continue
        fi
        
        log_message "INFO" "处理备份配置: ${params[6]} (${params[0]})"
        
        # 执行备份脚本
        debug_message "执行命令: $BACKUP_SCRIPT ${params[0]} ${params[1]} [FILTERED] ${params[3]} ${params[4]} ${params[5]} ${params[6]} ${params[7]}"
        "$BACKUP_SCRIPT" "${params[@]}"
        
        # 检查执行状态
        if [ $? -eq 0 ]; then
            ((success_count++))
        else
            ((failure_count++))
        fi
        
        # 短暂休眠，避免过于频繁的备份操作
        sleep 1
    done < "$CONFIG_FILE"
    
    # 输出统计结果
    log_message "INFO" "批量备份完成 - 成功: $success_count, 失败: $failure_count"
    
    # 返回失败数量
    return $failure_count
}

# 主函数
main() {
    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -c|--config)
                CONFIG_FILE="$2"
                shift 2
                ;;
            -l|--log)
                LOG_FILE="$2"
                shift 2
                ;;
            -s|--script)
                BACKUP_SCRIPT="$2"
                shift 2
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                # 如果参数不是选项，则视为配置文件路径
                CONFIG_FILE="$1"
                shift
                ;;
        esac
    done
    
    # 创建日志目录（如果不存在）
    mkdir -p "$(dirname "$LOG_FILE")"
    
    # 验证配置
    if ! validate_config; then
        exit 1
    fi
    
    # 执行批量备份
    execute_batch_backup
    local backup_status=$?
    
    # 根据总体结果设置退出状态
    if [ "$backup_status" -eq 0 ]; then
        exit 0
    else
        exit 1
    fi
}

# 启动主程序
main "$@"    
