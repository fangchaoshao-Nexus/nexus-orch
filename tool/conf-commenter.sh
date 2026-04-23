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
# 版本更新：V2.0 (2025-11:21 01:51) - 修复

# conf-commenter.sh - 递归注释配置文件中非注释行的脚本

# 配置日志级别
LOG_LEVEL=INFO  # 可选: DEBUG, INFO, WARNING, ERROR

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
    
    # 输出日志
    echo "[$timestamp] [$level] $message"
}

# 显示帮助信息
show_help() {
    echo "用法: $0 [选项] <目录路径>"
    echo "递归处理目录下所有.conf文件，注释非注释行"
    echo ""
    echo "选项:"
    echo "  -h, --help      显示此帮助信息"
    echo "  -v, --verbose   启用详细日志输出 (DEBUG级别)"
    echo ""
    echo "示例:"
    echo "  $0 /etc/conf.d"
    echo "  $0 --verbose /usr/local/config"
    exit 0
}

# 处理单个配置文件
process_config_file() {
    local file="$1"
    
    log INFO "处理文件: $file"
    
    # 临时文件
    local temp_file="${file}.tmp"
    
    # 处理文件，注释非注释行
    while IFS= read -r line; do
        if [[ ! $line =~ ^# ]]; then
            log DEBUG "注释行: $line"
            echo "#$line" >> "$temp_file"
        else
            echo "$line" >> "$temp_file"
        fi
    done < "$file"
    
    # 替换原文件
    if mv "$temp_file" "$file"; then
        log INFO "已处理: $file"
    else
        log ERROR "无法替换文件: $file"
        return 1
    fi
    
    return 0
}

# 主函数
main() {
    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                ;;
            -v|--verbose)
                LOG_LEVEL=DEBUG
                shift
                ;;
            *)
                directory="$1"
                shift
                ;;
        esac
    done
    
    # 检查是否提供目录参数
    if [ -z "$directory" ]; then
        log ERROR "请提供一个目录参数"
        show_help
        exit 1
    fi
    
    # 检查目录是否存在
    if [ ! -d "$directory" ]; then
        log ERROR "目录 '$directory' 不存在或不是有效目录"
        exit 1
    fi
    
    # 检查目录是否可读
    if [ ! -r "$directory" ]; then
        log ERROR "目录 '$directory' 不可读"
        exit 1
    fi
    
    # 检查目录是否可写
    if [ ! -w "$(dirname "$directory")" ]; then
        log ERROR "目录 '$directory' 不可写"
        exit 1
    fi
    
    # 检查目录是否为空
    if [ -z "$(find "$directory" -type f -name "*.conf" -print -quit)" ]; then
        log WARNING "目录 '$directory' 下没有找到.conf文件"
        exit 0
    fi
    
    log INFO "开始处理目录: $directory"
    
    # 查找并处理所有.conf文件（兼容sh的写法）
    find "$directory" -type f -name "*.conf" -print0 | while IFS= read -r -d '' file; do
        process_config_file "$file" || log WARNING "处理失败: $file"
    done
    
    # 统计处理的文件数量
    files_count=$(find "$directory" -type f -name "*.conf" | wc -l)
    log INFO "处理完成，共处理 $files_count 个文件"
}

# 脚本入口
main "$@"
