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

# 版本更新：V2.0 (2025-07-06 15:57) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 日志函数
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message"
}

# 使用帮助函数
show_help() {
    echo "用法: $0 <目录路径> <天数>"
    echo ""
    echo "功能: 递归删除指定目录下修改时间超过指定天数的所有文件"
    echo ""
    echo "参数:"
    echo "  <目录路径>  - 要扫描的目录路径(必须存在且不能是一级目录)"
    echo "  <天数>      - 指定天数阈值(正整数)"
    echo ""
    echo "示例:"
    echo "  $0/app/mysqldbs 60"
}

# 验证参数
validate_args() {
    # 检查参数数量
    if [ "$#" -ne 2 ]; then
        log_message "ERROR" "参数数量不正确"
        show_help
        exit 1
    fi

    # 检查目录是否存在
    if [ ! -d "$1" ]; then
        log_message "ERROR" "目录 '$1' 不存在"
        exit 1
    fi

    # 规范化目录路径（去除尾部斜杠）
    local dir="${1%/}"
    
    # 禁止根目录
    if [ "$dir" = "/" ]; then
        log_message "ERROR" "禁止操作根目录'/'，此操作太危险！"
        exit 1
    fi
    
    # 禁止一级目录（路径中不含/）
    if [[ ! "$dir" =~ / ]]; then
        log_message "ERROR" "禁止操作一级目录'$dir'，此操作太危险！"
        exit 1
    fi

    # 检查天数是否为正整数
    if ! [[ "$2" =~ ^[0-9]+$ ]]; then
        log_message "ERROR" "天数必须是正整数"
        exit 1
    fi
}

# 主函数
main() {
    # 处理帮助选项
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
        show_help
        exit 0
    fi

    # 验证参数
    validate_args "$@"

    local directory="$1"
    local days_threshold="$2"

    log_message "INFO" "开始执行脚本，目录: '$directory'，天数阈值: $days_threshold"
    log_message "INFO" "开始扫描文件..."

    # 查找并删除符合条件的文件（使用管道替代进程替换）
    local deleted_count=0
    find "$directory" -type f -mtime "+$days_threshold" -print0 2>/dev/null | 
    while IFS= read -r -d '' file; do
        log_message "INFO" "删除文件: '$file'"
        rm -f "$file"
        ((deleted_count++))
    done

    log_message "INFO" "扫描完成，共删除 $deleted_count 个文件"
    log_message "INFO" "操作完成!"
}

# 执行主函数
main "$@"    
