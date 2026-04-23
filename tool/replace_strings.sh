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

# 版本更新：V2.0 (2025-11-13 02:32) - 创建
# 版本更新：V2.0 (2025-11-21 01-51) - 修复

# 全局变量定义
NexusOrchPwd=${NexusOrchPwd:-"/dzzz"}  # 默认路径，如果未设置环境变量
BASE_DIR="$NexusOrchPwd/NexusOrch"
# 帮助函数
show_help() {
    echo "replace_strings.sh - 递归替换目录中所有文件的指定字符串"
    echo ""
    echo "用法: $0 [选项] <源字符串> <目标字符串> <目录路径>"
    echo ""
    echo "参数:"
    echo "  <源字符串>      需要被替换的字符串"
    echo "  <目标字符串>    替换后的字符串"
    echo "  <目录路径>      要处理的目录路径"
    echo ""
    echo "选项:"
    echo "  -h, --help      显示此帮助信息并退出"
    echo "  -v, --verbose   显示详细的处理信息"
    echo "  -q, --quiet     只显示错误信息"
    echo "  -d, --dry-run   测试运行，不实际修改文件"
    echo ""
    echo "示例:"
    echo "  $0 /root /dzzz /path/to/directory"
    echo "  $0 --dry-run /old /new /test"
    echo ""
    echo "日志文件:"
    echo "  详细日志会保存在 /var/log/replace_strings.log"
    exit 0
}

# 初始化选项变量
VERBOSE=0
QUIET=0
DRY_RUN=0

# 解析命令行选项
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            show_help
            ;;
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        -q|--quiet)
            QUIET=1
            shift
            ;;
        -d|--dry-run)
            DRY_RUN=1
            shift
            ;;
        *)
            # 非选项参数，视为位置参数
            break
            ;;
    esac
done

# 检查是否提供了三个位置参数
if [ "$#" -ne 3 ]; then
    echo "错误: 请提供源字符串、目标字符串和目录路径" >&2
    echo "使用 '$0 --help' 查看使用帮助" >&2
    exit 1
fi

SOURCE="$1"
TARGET="$2"
DIR_PATH="$3"
SCRIPT_PATH="$(realpath "$0")"  # 获取脚本的绝对路径
LOG_FILE="$BASE_DIR/var/log/replace_strings.log"  # 日志文件路径

# 日志函数
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 输出到日志文件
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
        "DEBUG")
            if [ "$VERBOSE" -eq 1 ]; then
                echo "[$level] $message"
            fi
            ;;
        *)
            # 默认输出所有其他级别的日志
            echo "[$level] $message"
            ;;
    esac
}

# 检查目录是否存在
if [ ! -d "$DIR_PATH" ]; then
    log_message "ERROR" "目录 '$DIR_PATH' 不存在"
    exit 1
fi

# 创建日志文件（如果不存在）
touch "$LOG_FILE"
log_message "INFO" "开始处理目录: $DIR_PATH"
log_message "INFO" "替换规则: $SOURCE -> $TARGET"
log_message "INFO" "运行模式: $(if [ "$DRY_RUN" -eq 1 ]; then echo "测试运行（不修改文件）"; else echo "实际执行"; fi)"

# 递归处理目录中的所有文件
process_directory() {
    local dir="$1"
    
    # 遍历当前目录下的所有文件和子目录
    for item in "$dir"/*; do
        if [ -e "$item" ]; then  # 检查文件或目录是否存在
            # 排除脚本本身
            if [ "$(realpath "$item")" = "$SCRIPT_PATH" ]; then
                log_message "DEBUG" "跳过脚本自身: $SCRIPT_PATH"
                continue
            fi
            
            if [ -d "$item" ]; then
                # 如果是目录，递归处理
                log_message "DEBUG" "进入目录: $item"
                process_directory "$item"
            elif [ -f "$item" ]; then
                # 如果是文件，执行替换
                log_message "INFO" "处理文件: $item"
                if [ "$DRY_RUN" -eq 1 ]; then
                    log_message "DEBUG" "[测试] 本应替换文件内容: $item"
                else
                    if sed -i "s|$SOURCE|$TARGET|g" "$item"; then
                        log_message "DEBUG" "成功替换文件内容: $item"
                    else
                        log_message "ERROR" "替换失败: $item"
                    fi
                fi
            fi
        fi
    done
}

# 从指定目录开始处理
process_directory "$DIR_PATH"

log_message "INFO" "替换完成！"
