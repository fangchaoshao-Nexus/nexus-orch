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

# 版本更新：V2.0 (2025-07-03 01:45) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 递归清理旧文件脚本 - 删除指定目录下一年前修改且未被进程使用的文件

# 定义日志函数
log_message() {
    local level=$1
    local message=$2
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message"
}

# 检查文件是否被进程使用
is_file_in_use() {
    local file=$1
    
    # 使用lsof检查文件是否被任何进程打开
    if lsof "$file" > /dev/null 2>&1; then
        return 0  # 文件正在被使用
    else
        return 1  # 文件未被使用
    fi
}

# 获取一年前的日期作为时间戳
get_one_year_ago_timestamp() {
    # 根据系统支持的命令获取一年前的时间戳
    if command -v date > /dev/null 2>&1; then
        if date --version > /dev/null 2>&1; then
            # GNU date (Linux)
            date --date="1 year ago" +%s
        else
            # BSD date (macOS)
            date -v-1y +%s
        fi
    else
        log_message "ERROR" "无法找到date命令"
        exit 1
    fi
}

# 获取文件的最后修改时间戳
get_file_modification_time() {
    local file=$1
    
    # 根据系统支持的命令获取文件修改时间戳
    if command -v stat > /dev/null 2>&1; then
        if stat --version > /dev/null 2>&1; then
            # GNU stat (Linux)
            stat -c %Y "$file"
        else
            # BSD stat (macOS)
            stat -f %m "$file"
        fi
    elif command -v date > /dev/null 2>&1; then
        # 备选方案：使用date和ls
        date -d "$(ls -l --time-style=long-iso "$file" | awk '{print $6 " " $7}')" +%s
    else
        log_message "ERROR" "无法获取文件修改时间"
        return 1
    fi
}

# 检查文件是否超过一年
is_file_older_than_one_year() {
    local file=$1
    local file_time=$(get_file_modification_time "$file")
    local one_year_ago=$(get_one_year_ago_timestamp)
    
    if [[ -z "$file_time" ]] || [[ -z "$one_year_ago" ]]; then
        log_message "ERROR" "无法比较文件时间"
        return 1
    fi
    
    if [[ "$file_time" -lt "$one_year_ago" ]]; then
        return 0  # 文件超过一年
    else
        return 1  # 文件不到一年
    fi
}

# 递归删除符合条件的文件
delete_old_unused_files() {
    local directory=$1
    local dry_run=$2
    local recursive=${3:-"true"}
    
    # 检查目录是否存在
    if [[ ! -d "$directory" ]]; then
        log_message "ERROR" "目录不存在: $directory"
        return 1
    fi
    
    log_message "INFO" "处理目录: $directory"
    
    # 查找目录下的所有文件
    find "$directory" -maxdepth 1 -type f | while read -r file; do
        if is_file_older_than_one_year "$file"; then
            if ! is_file_in_use "$file"; then
                if [[ "$dry_run" == "true" ]]; then
                    log_message "INFO" "将要删除: $file"
                else
                    log_message "INFO" "正在删除: $file"
                    rm -f "$file"
                    if [[ $? -ne 0 ]]; then
                        log_message "ERROR" "删除失败: $file"
			return 1
                    fi
                fi
            else
                log_message "INFO" "跳过 - 文件正在被使用: $file"
            fi
        else
            log_message "INFO" "跳过 - 文件不够旧: $file"
        fi
    done
    
    # 如果启用递归，则处理子目录
    if [[ "$recursive" == "true" ]]; then
        find "$directory" -mindepth 1 -maxdepth 1 -type d | while read -r subdir; do
            delete_old_unused_files "$subdir" "$dry_run" "$recursive"
        done
    fi
}

# 主函数
main() {
    local directory=$1
    local dry_run=${2:-"false"}
    local recursive=${3:-"true"}
    
    log_message "INFO" "开始清理旧文件，目录: $directory"
    
    if [[ "$dry_run" == "true" ]]; then
        log_message "INFO" "执行模式: 模拟运行 (不会实际删除文件)"
    else
        log_message "INFO" "执行模式: 实际删除"
    fi
    
    if [[ "$recursive" == "true" ]]; then
        log_message "INFO" "递归模式: 启用 (将处理所有子目录)"
    else
        log_message "INFO" "递归模式: 禁用 (仅处理指定目录)"
    fi
    
    delete_old_unused_files "$directory" "$dry_run" "$recursive"
    # 检查传输结果
    if [ $? -eq 0 ]; then
        echo "删除成功!"
	log_message "INFO" "清理任务完成"
        return 0
    else
        echo "删除失败!"
	log_message "ERROR" "清理任务执行过程中有错误"
        return 1
    fi
}

# 检查参数
if [[ $# -lt 1 ]]; then
    echo "用法: $0 <目录路径> [--dry-run] [--no-recursive]"
    echo "  <目录路径>: 要清理的目录"
    echo "  --dry-run: 模拟运行，不实际删除文件"
    echo "  --no-recursive: 不递归处理子目录"
    exit 1
fi

# 设置参数
directory=$1
dry_run="false"
recursive="true"

for arg in "$@"; do
    case $arg in
        --dry-run)
            dry_run="true"
            ;;
        --no-recursive)
            recursive="false"
            ;;
    esac
done

# 执行主函数
main "$directory" "$dry_run" "$recursive"
# 检查传输结果
if [ $? -eq 0 ]; then
    echo "${0}执行成功!"
    exit 0
else
    echo "${0}执行失败!"
    exit 1
fi
