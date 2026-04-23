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
# 版本更新：V2.0 (2025-11-21 01:51) - 修复
# 版本更新：V2.0 (2026-01-03 02:53) - 修复

# MySQL数据库备份脚本
# 功能：备份指定MySQL数据库并记录日志

# 配置信息
LOG_FILE="$PHmonitorPwd/PHmonitor/var/log/mysql_backup.log"

# 日志函数
log_message() {
    local message_type=$1
    local message=$2
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 过滤密码
    local filtered_message=$(echo "$message" | sed 's/ Enter password:.*$/ Enter password: [FILTERED]/')
    
    echo "[$timestamp] [$message_type] $filtered_message" | tee -a "$LOG_FILE"
}

# 备份函数
backup_database() {
    local mysqldump_path=$1
    local username=$2
    local password=$3
    local port=$4
    local socket=$5
    local host=$6
    local database=$7
    # 去除备份目录末尾的斜杠
    local backup_dir=${8%/}
    
    # 验证参数
    if [ -z "$mysqldump_path" ] || [ -z "$username" ] || [ -z "$password" ] || [ -z "$port" ] || [ -z "$socket" ] || [ -z "$host" ] || [ -z "$database" ] || [ -z "$backup_dir" ]; then
        log_message "ERROR" "参数不完整。请提供所有必要参数。"
        return 1
    fi
    
    # 检查mysqldump是否存在且可执行
    if [ ! -x "$mysqldump_path" ]; then
        log_message "ERROR" "mysqldump命令不存在或不可执行: $mysqldump_path"
        return 1
    fi
    
    # 检查socket文件是否存在
    if [ ! -S "$socket" ]; then
        log_message "ERROR" "MySQL套接字文件不存在: $socket"
        return 1
    fi
    
    # 检查备份目录是否存在，不存在则创建
    if [ ! -d "$backup_dir" ]; then
        log_message "INFO" "创建备份目录: $backup_dir"
        mkdir -p "$backup_dir" || {
            log_message "ERROR" "无法创建备份目录: $backup_dir"
            return 1
        }
    fi
    
    # 生成备份文件名（包含日期）
    local backup_file="${backup_dir}/${database}$(date +%Y%m%d).sql"
    
    log_message "INFO" "开始备份数据库: $database 到 $backup_file"
    
    # 直接在命令行中传递密码参数（更安全的方式）
    $mysqldump_path -u"$username" -p"$password" -P "$port" -S "$socket" -h "$host" --databases "$database" > "$backup_file" 2>/tmp/mysqldump_error.log
    
    # 检查备份是否成功
    if [ $? -eq 0 ] && [ -s "$backup_file" ]; then
        log_message "INFO" "数据库备份成功: $backup_file"
        return 0
    else
        local error_msg=$(cat /tmp/mysqldump_error.log)
        log_message "ERROR" "数据库备份失败: $error_msg"
        return 1
    fi
}

# 使用帮助函数
show_help() {
    echo "使用方法: $0 [选项] [参数]"
    echo "备份MySQL数据库并记录日志"
    echo ""
    echo "参数:"
    echo "  mysqldump_path    mysqldump命令路径"
    echo "  username          MySQL用户名"
    echo "  password          MySQL密码"
    echo "  port              MySQL端口"
    echo "  socket            MySQL套接字路径"
    echo "  host              MySQL主机"
    echo "  database          要备份的数据库名"
    echo "  backup_dir        备份文件存储路径"
    echo ""
    echo "选项:"
    echo "  -h, --help        显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 /app/mysql-5.7.27/bin/mysqldump root CNtrust@123 3306 /app/mysql-5.7.27/mysql.sock 127.0.0.1 credit_info /app/mysqldbs/"
}

# 主程序
main() {
    # 检查是否有帮助选项
    for arg in "$@"; do
        if [ "$arg" = "-h" ] || [ "$arg" = "--help" ]; then
            show_help
            exit 0
        fi
    done
    
    # 确保有足够的参数
    if [ $# -ne 8 ]; then
        log_message "ERROR" "参数数量不正确。需要8个参数，提供了 $# 个。"
        show_help
        exit 1
    fi
    
    # 记录命令调用，但隐藏密码
    local masked_password="[FILTERED]"
    log_message "INFO" "执行命令: $0 $1 $2 $masked_password $4 $5 $6 $7 $8"
    
    # 调用备份函数
    backup_database "$@"
    
    # 根据备份结果设置退出状态
    if [ $? -eq 0 ]; then
        exit 0
    else
        exit 1
    fi
}

# 启动主程序
main "$@"

