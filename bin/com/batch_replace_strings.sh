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
# 版本更新：V2.0 (2025-11-13 2:32) - 修复

# 默认路径，如果未设置环境变量
NexusOrchPwd=${NexusOrchPwd:-"/dzzz"}
BASE_DIR="$NexusOrchPwd/NexusOrch"

# 替换脚本路径
REPLACE_SCRIPT="$BASE_DIR/tool/replace_strings.sh"  # 替换脚本路径

# 日志文件
LOG_FILE="$BASE_DIR/var/log/batch_replace_strings.log"

# 帮助函数
show_help() {
    echo "batch_replace_strings.sh - 批量执行字符串替换脚本"
    echo ""
    echo "用法: $0 [选项] <配置文件>"
    echo ""
    echo "选项:"
    echo "  -h, --help          显示此帮助信息并退出"
    echo "  -q, --quiet         只显示错误信息"
    echo ""
    echo "配置文件格式:"
    echo "  每行包含三个参数: 源字符串 目标字符串 目录路径"
    echo "  例如:"
    echo "  /root /dzzz /path/to/directory"
    echo ""
    exit 0
}

# 日志函数
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 确保日志目录存在
    mkdir -p "$(dirname "$LOG_FILE")"
    
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
    
    # 根据日志级别和选项决定是否输出到标准输出
    case "$level" in
        "INFO")
            if [ "$QUIET" -eq 0 ]; then
                echo "[$level] $message"
            fi
            ;;
        "ERROR")
            echo "[$level] $message" >&2
            ;;
        *)
            # 默认输出所有其他级别的日志
            echo "[$level] $message"
            ;;
    esac
}

# 验证配置文件和替换脚本
validate_environment() {
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件 '$CONFIG_FILE' 不存在！"
        exit 1
    fi
    
    # 检查替换脚本是否存在且可执行
    if [ ! -x "$REPLACE_SCRIPT" ]; then
        log_message "ERROR" "替换脚本 '$REPLACE_SCRIPT' 不存在或不可执行！"
        exit 1
    fi
}

# 处理配置文件
process_config_file() {
    # 创建日志文件
    mkdir -p "$(dirname "$LOG_FILE")"
    touch "$LOG_FILE"
    log_message "INFO" "开始处理配置文件: $CONFIG_FILE"
    
    # 逐行读取配置文件并执行替换脚本
    while IFS= read -r line; do
        # 跳过空行和注释行
        if [[ -z "$line" || "$line" =~ ^\s*# ]]; then
            continue
        fi
        
        # 分割行内容为三个参数
        read -r source target path <<< "$(echo "$line" | awk '{print $1, $2, $3}')"
        
        # 验证参数是否存在
        if [ -z "$source" ] || [ -z "$target" ] || [ -z "$path" ]; then
            log_message "ERROR" "无效的配置行: $line"
            continue
        fi
        
        log_message "INFO" "处理行: $line"
        
        # 执行替换脚本
        log_message "INFO" "执行命令: $REPLACE_SCRIPT $source $target $path"
        if "$REPLACE_SCRIPT" "$source" "$target" "$path" >> "$LOG_FILE" 2>&1; then
            log_message "INFO" "命令执行成功"
        else
            log_message "ERROR" "命令执行失败"
            # 可选：失败时是否继续处理后续行
            # exit 1  # 取消注释此行将在失败时终止整个脚本
        fi
    done < "$CONFIG_FILE"
    
    log_message "INFO" "配置文件处理完成"
}

# 主函数
main() {
    # 初始化选项变量
    QUIET=0
    CONFIG_FILE=""
    
    # 解析命令行选项
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                ;;
            -q|--quiet)
                QUIET=1
                shift
                ;;
            *)
                # 如果不是选项，则视为配置文件路径
                if [ -z "$CONFIG_FILE" ]; then
                    CONFIG_FILE="$1"
                    shift
                else
                    echo "错误: 只能指定一个配置文件" >&2
                    show_help
                fi
                ;;
        esac
    done
    
    # 检查是否指定了配置文件
    if [ -z "$CONFIG_FILE" ]; then
        echo "错误: 请指定配置文件" >&2
        show_help
    fi
    
    # 验证环境
    validate_environment
    
    # 处理配置文件
    process_config_file
}

# 脚本入口点
main "$@"
