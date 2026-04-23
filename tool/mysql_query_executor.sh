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

# 版本更新：V2.0 (2025-08-27 02:02) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# MySQL数据库实例数量查询脚本
# 功能：执行SQL查询并统计结果数量

# 配置信息
BASE_DIR="$NexusOrchPwd/NexusOrch"
LOG_FILE="$BASE_DIR/var/log/mysql_query.log"

# 日志函数
log_message() {
    local message_type=$1
    local message=$2
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 过滤密码
    local filtered_message=$(echo "$message" | sed -E 's/(-p)[^[:space:]]+/\1[FILTERED]/g')
    
    echo "[$timestamp] [$message_type] $filtered_message" | tee -a "$LOG_FILE"
}

# 查询并统计函数
query_and_count() {
    local mysql_path=$1
    local username=$2
    local password=$3
    local socket=$4
    local host=$5
    local port=$6
    local output_file=$7
    local sql_query=$8
    
    # 验证参数
    if [ -z "$mysql_path" ] || [ -z "$username" ] || [ -z "$password" ] || [ -z "$socket" ] || [ -z "$host" ] || [ -z "$port" ] || [ -z "$output_file" ] || [ -z "$sql_query" ]; then
        log_message "ERROR" "参数不完整。请提供所有必要参数。"
        return 1
    fi
    
    # 检查mysql命令是否存在且可执行
    if [ ! -x "$mysql_path" ]; then
        log_message "ERROR" "mysql命令不存在或不可执行: $mysql_path"
        return 1
    fi
    
    # 检查socket文件是否存在
    if [ ! -S "$socket" ]; then
        log_message "ERROR" "MySQL套接字文件不存在: $socket"
        return 1
    fi
    
    # 创建输出目录（如果不存在）
    local output_dir=$(dirname "$output_file")
    if [ ! -d "$output_dir" ]; then
        log_message "INFO" "创建输出目录: $output_dir"
        mkdir -p "$output_dir" || {
            log_message "ERROR" "无法创建输出目录: $output_dir"
            return 1
        }
    fi
    
    # 删除原文件（如果存在）
    if [ -e "$output_file" ]; then
        log_message "INFO" "删除原文件: $output_file"
        rm -f "$output_file" || {
            log_message "ERROR" "无法删除原文件: $output_file"
            return 1
        }
    fi
    
    log_message "INFO" "执行SQL查询: $sql_query"
    
    # 关键修改：使用base64编码传递SQL查询，避免所有引号问题
    local encoded_sql=$(echo "$sql_query" | base64 -w0)
    
    # 使用expect执行完整命令，确保密码正确输入
    # 使用base64解码SQL查询，避免引号问题
    expect -c "
        set timeout 30
        set encoded_sql \"$encoded_sql\"
        set decoded_sql [exec echo \$encoded_sql | base64 -d]
        
        # 构建MySQL命令
        set mysql_cmd \"$mysql_path -u$username -p -S $socket -h $host -P $port -e \\\"\$decoded_sql\\\" --batch --raw --silent --skip-column-names --default-character-set=utf8 > $output_file\"
        
        # 执行命令
        spawn sh -c \"\$mysql_cmd\"
        
        expect {
            \"Enter password:\" { send \"$password\r\"; exp_continue }
            timeout { puts \"超时: 无法连接到MySQL服务器\"; exit 1 }
            eof
        }
    "
    
    # 检查expect命令执行状态
    local expect_status=$?
    if [ $expect_status -ne 0 ]; then
        log_message "ERROR" "SQL查询执行失败，可能是密码错误或连接超时，expect返回状态: $expect_status"
        return 1
    fi
    
    # 验证输出文件是否生成
    if [ ! -e "$output_file" ]; then
        log_message "ERROR" "查询结果文件未生成: $output_file"
        log_message "INFO" "检查MySQL命令是否正确: $mysql_cmd"
        return 1
    fi
    
    # 检查输出文件是否为空
    if [ ! -s "$output_file" ]; then
        log_message "WARNING" "输出文件为空: $output_file"
        # 即使文件为空，也继续执行，因为可能是合法的查询结果
    fi
    
    # 统计结果数量
    local count=$(wc -l < "$output_file")
    
    # 仅当结果数量大于0时输出信息
    if [ $count -gt 0 ]; then
        echo "数据库实例数量: $count"
    fi
    
    log_message "INFO" "查询成功，结果数量: $count"
    
    return 0
}

# 使用帮助函数
show_help() {
    echo "使用方法: $0 [选项] [参数]"
    echo "执行SQL查询并统计结果数量"
    echo ""
    echo "参数:"
    echo "  mysql_path       mysql命令路径"
    echo "  username         MySQL用户名"
    echo "  password         MySQL密码"
    echo "  socket           MySQL套接字路径"
    echo "  host             MySQL主机"
    echo "  port             MySQL端口"
    echo "  output_file      输出文件路径"
    echo "  sql_query        SQL查询语句"
    echo ""
    echo "选项:"
    echo "  -h, --help       显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 /app/mysql-5.7.27/bin/mysql root CNtrust@123 /app/mysql-5.7.27/mysql.sock 127.0.0.1 3306 /app/mysqldbs/show_databases.csv \"show databases;\""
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
    log_message "INFO" "执行命令: $0 $1 $2 $masked_password $4 $5 $6 $7 \"$8\""
    
    # 调用查询函数
    query_and_count "$@"
    
    # 根据执行结果设置退出状态
    if [ $? -eq 0 ]; then
        exit 0
    else
        exit 1
    fi
}

# 启动主程序
main "$@"    
