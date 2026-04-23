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

# batch_conf-commenter.sh - 批量处理配置文件目录的脚本

# 默认路径，如果未设置环境变量
NexusOrchPwd=${NexusOrchPwd:-"/dzzz"}
BASE_DIR="$NexusOrchPwd/NexusOrch"

# 日志配置
LOG_LEVEL="INFO"      # 可选: DEBUG, INFO, WARNING, ERROR
LOG_FILE="$BASE_DIR/var/log/batch_conf-commenter.log"  # 固定日志文件名

# 创建日志目录（如果不存在）
LOG_DIR="$(dirname "$LOG_FILE")"
mkdir -p "$LOG_DIR" 2>/dev/null

# 日志函数
log() {
    local level=$1
    local message=$2
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 根据日志级别过滤
    case "$LOG_LEVEL" in
        DEBUG) [[ "$level" =~ ^(DEBUG|INFO|WARNING|ERROR)$ ]] ;;
        INFO) [[ "$level" =~ ^(INFO|WARNING|ERROR)$ ]] ;;
        WARNING) [[ "$level" =~ ^(WARNING|ERROR)$ ]] ;;
        ERROR) [[ "$level" == "ERROR" ]] ;;
        *) return 1 ;;
    esac || return 0
    
    # 构建日志行
    local log_line="[$timestamp] [$level] $message"
    
    # 输出到控制台
    echo "$log_line"
    
    # 输出到日志文件
    echo "$log_line" >> "$LOG_FILE"
}

# 显示帮助信息
show_help() {
    echo "用法: $0 [选项] <配置文件路径>"
    echo "从配置文件读取目录列表，对每个目录执行conf-commenter.sh脚本"
    echo ""
    echo "选项:"
    echo "  -h, --help            显示此帮助信息"
    echo "  -v, --verbose         启用详细日志输出 (DEBUG级别)"
    echo "  -q, --quiet           只显示错误信息 (ERROR级别)"
    echo "  -c, --conf-script     指定conf-commenter.sh脚本路径 (默认: 与本脚本同目录)"
    echo "  -l, --log-file        指定日志文件路径 (默认: $LOG_FILE)"
    echo ""
    echo "配置文件格式:"
    echo "  每行一个目录路径"
    echo "  空行和以#开头的行将被忽略"
    echo ""
    echo "示例:"
    echo "  $0 directories.conf"
    echo "  $0 --verbose --log-file /var/log/batch.log directories.conf"
    exit 0
}

# 检查配置文件
check_config_file() {
    local file="$1"
    
    log INFO "检查配置文件: $file"
    
    # 检查文件是否存在
    if [ ! -f "$file" ]; then
        log ERROR "配置文件 '$file' 不存在"
        return 1
    fi
    
    # 检查文件是否可读
    if [ ! -r "$file" ]; then
        log ERROR "配置文件 '$file' 不可读"
        return 1
    fi
    
    # 检查文件是否为空
    if [ ! -s "$file" ]; then
        log WARNING "配置文件 '$file' 为空"
        return 1
    fi
    
    return 0
}

# 检查注释脚本
check_commenter_script() {
    local script_path="$1"
    
    log INFO "检查注释脚本: $script_path"
    
    # 检查脚本是否存在
    if [ ! -f "$script_path" ]; then
        log ERROR "conf-commenter.sh 脚本 '$script_path' 不存在"
        return 1
    fi
    
    # 检查脚本是否可执行
    if [ ! -x "$script_path" ]; then
        log WARNING "conf-commenter.sh 脚本 '$script_path' 不可执行，尝试添加执行权限..."
        chmod +x "$script_path" || {
            log ERROR "无法添加执行权限，请手动设置: chmod +x $script_path"
            return 1
        }
        log INFO "已成功添加执行权限"
    fi
    
    return 0
}

# 处理单个目录
process_directory() {
    local dir_path="$1"
    local commenter_script="$2"
    
    log INFO "开始处理目录: $dir_path"
    
    # 执行conf-commenter.sh脚本
    "$commenter_script" "$dir_path"
    
    local exit_status=$?
    
    if [ $exit_status -eq 0 ]; then
        log INFO "✓ 目录 '$dir_path' 处理完成"
        return 0
    else
        log ERROR "✗ 处理目录 '$dir_path' 时出错 (状态码: $exit_status)"
        return $exit_status
    fi
}

# 主函数
main() {
    # 默认配置
    commenter_script="$BASE_DIR/tool/conf-commenter.sh"
    
    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                ;;
            -v|--verbose)
                LOG_LEVEL="DEBUG"
                shift
                ;;
            -q|--quiet)
                LOG_LEVEL="ERROR"
                shift
                ;;
            -c|--conf-script)
                if [ -z "$2" ]; then
                    log ERROR "选项 --conf-script 需要指定脚本路径"
                    exit 1
                fi
                commenter_script="$2"
                shift 2
                ;;
            -l|--log-file)
                if [ -z "$2" ]; then
                    log ERROR "选项 --log-file 需要指定日志文件路径"
                    exit 1
                fi
                LOG_FILE="$2"
                shift 2
                ;;
            *)
                config_file="$1"
                shift
                ;;
        esac
    done
    
    # 检查是否提供配置文件参数
    if [ -z "$config_file" ]; then
        log ERROR "请提供配置文件路径"
        show_help
        exit 1
    fi
    
    # 记录日志配置
    log INFO "=== 开始执行配置目录注释任务 ==="
    log INFO "日志级别: $LOG_LEVEL"
    log INFO "日志文件: $LOG_FILE"
    
    # 检查配置文件
    if ! check_config_file "$config_file"; then
        exit 1
    fi
    
    # 检查注释脚本
    if ! check_commenter_script "$commenter_script"; then
        exit 1
    fi
    
    # 统计信息
    total_dirs=0
    success_dirs=0
    failed_dirs=0
    
    # 读取配置文件并处理每个目录
    log INFO "开始读取配置文件: $config_file"
    
    while IFS= read -r line || [ -n "$line" ]; do
        # 跳过空行
        if [[ -z "$line" ]]; then
            log DEBUG "跳过空行"
            continue
        fi
        
        # 跳过以#开头的注释行
        if [[ "$line" =~ ^# ]]; then
            log DEBUG "跳过注释行: $line"
            continue
        fi
        
        directory_path="$line"
        
        # 增加目录计数
        ((total_dirs++))
        
        echo "==== 处理目录 ($total_dirs): $directory_path ===="
        
        # 处理目录
        if process_directory "$directory_path" "$commenter_script"; then
            ((success_dirs++))
        else
            ((failed_dirs++))
        fi
        
        echo
    done < "$config_file"
    
    # 输出处理结果摘要
    echo "=== 处理结果摘要 ==="
    echo "总目录数: $total_dirs"
    echo "成功: $success_dirs"
    echo "失败: $failed_dirs"
    
    if [ $failed_dirs -eq 0 ]; then
        log INFO "✓ 所有目录处理完成，没有错误"
        exit 0
    else
        log ERROR "✗ 处理完成，但有 $failed_dirs 个目录处理失败"
        exit 1
    fi
}

# 脚本入口
main "$@"
