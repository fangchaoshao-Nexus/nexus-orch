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

# 版本更新：V2.0 (2025-07-08 1:40) - 创建
# 版本更新：V2.0 (2025-10-08 0:43) - 修改

# 全局变量定义
NexusOrchPwd=${NexusOrchPwd:-"/dzzz"}  # 默认路径，如果未设置环境变量
BASE_DIR="$NexusOrchPwd/NexusOrch"

# 日志函数
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message"
}

# 使用帮助函数
show_help() {
    echo "用法: $0 <配置文件>"
    echo ""
    echo "功能: 从配置文件读取目录和天数参数，批量执行文件清理任务"
    echo ""
    echo "配置文件格式:"
    echo "  每行包含两个参数，用空格分隔："
    echo "  <目录路径> <天数阈值>"
    echo "  例如:"
    echo "  /app/mysqldbs 60"
    echo "  /var/log 30"
    echo ""
    echo "选项:"
    echo "  -h, --help  显示此帮助信息"
}

# 验证配置文件
validate_config() {
    if [ -z "$1" ]; then
        log_message "ERROR" "请提供配置文件路径作为参数"
        show_help
        exit 1
    fi

    CONFIG_FILE="$1"

    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件 '$CONFIG_FILE' 不存在"
        exit 1
    fi
}

# 准备环境
prepare_environment() {
    DELETE_SCRIPT="$BASE_DIR/tool/delete_old_files.sh"

    if [ ! -f "$DELETE_SCRIPT" ]; then
        log_message "ERROR" "删除脚本 '$DELETE_SCRIPT' 不存在"
        exit 1
    fi

    chmod 755 "$DELETE_SCRIPT"
    log_message "INFO" "已设置 '$DELETE_SCRIPT' 权限为 755"
}

# 解析配置行并直接执行任务
process_config_line() {
    local line="$1"
    
    # 跳过空行和注释行
    if [[ -z "$line" || "$line" =~ ^# ]]; then
        return 0
    fi

    local directory=$(echo "$line" | awk '{print $1}')
    local days=$(echo "$line" | awk '{print $2}')

    if [ -z "$directory" ] || [ -z "$days" ]; then
        log_message "ERROR" "配置行格式错误: '$line'"
        return 1
    fi

    # 执行清理任务
    execute_cleanup_task "$directory" "$days"
    return $?
}

# 执行单个清理任务
execute_cleanup_task() {
    local directory="$1"
    local days="$2"

    log_message "INFO" "开始执行任务: 目录='$directory', 天数='$days'"
    if sh "$DELETE_SCRIPT" "$directory" "$days"; then
        log_message "INFO" "任务执行成功: 目录='$directory', 天数='$days'"
        return 0
    else
        log_message "ERROR" "任务执行失败: 目录='$directory', 天数='$days'"
        return 1
    fi
}

# 主函数
main() {
    # 处理帮助选项
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
        show_help
        exit 0
    fi

    validate_config "$1"
    prepare_environment

    local total_tasks=0
    local success_tasks=0
    local failed_tasks=0

    while IFS= read -r line || [ -n "$line" ]; do
        if process_config_line "$line"; then
            ((success_tasks++))
        else
            ((failed_tasks++))
        fi
        ((total_tasks++))
    done < "$CONFIG_FILE"

    # 输出执行总结
    log_message "INFO" "批量清理任务执行完毕"
    log_message "INFO" "总任务数: $total_tasks"
    log_message "INFO" "成功: $success_tasks"
    log_message "INFO" "失败: $failed_tasks"
}

# 执行主函数
main "$@"    
