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

# 版本更新：V2.0 (2025-12) - 修复

# 脚本名称
SCRIPT_NAME=$(basename "$0")

# 检查是否已经有相同的脚本在运行
if pgrep -f "$SCRIPT_NAME" | grep -v $$ > /dev/null; then
    echo "脚本 $SCRIPT_NAME 已经在运行，不能重复启动。"
    exit 1
fi

# 检查NexusOrchPwd环境变量
if [ -z "$NexusOrchPwd" ]; then
    echo "ERROR: 未设置NexusOrchPwd环境变量"
    exit 1
fi

# 检查参数数量
if [ $# -ne 1 ]; then
    echo "用法: $0 <配置文件路径>"
    exit 1
fi

# 全局变量定义
BASE_DIR="$NexusOrchPwd/NexusOrch"
CONFIG_FILE=${1:-"$BASE_DIR/etc/process_monitor.conf"}
LOG_FILE="$BASE_DIR/var/log/process_monitor.log"
EXECUTE_SCRIPT="$BASE_DIR/tool/kill_processes.sh"
REMOTE_EXECUTE_SCRIPT="$BASE_DIR/tool/remote_execute.sh"
# 新增：进程启动后等待时间(秒)
STARTUP_WAIT_TIME=15
# 新增：应用进程关键字（更精确的匹配）
APP_PROCESS_KEYWORD="java"

# 日志函数
log_message() {
    local log_level=$1
    local message=$2
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$log_level] [$SCRIPT_NAME] $message" >> "$LOG_FILE"
}

# 解析配置行，处理双引号内的内容
parse_config_line() {
    local line="$1"
    local -a fields=()
    local field=""
    local in_quote=false
    local escaped=false
    
    # 遍历行中的每个字符
    for (( i=0; i<${#line}; i++ )); do
        char="${line:$i:1}"
        
        case "$char" in
            '"')
                if ! $escaped; then
                    in_quote=$([ "$in_quote" = "true" ] && echo "false" || echo "true")
                    continue
                fi
                escaped=false
                field+="$char"
                ;;
            '\\')
                if $escaped; then
                    field+="\\"
                    escaped=false
                else
                    escaped=true
                fi
                ;;
            ' ')
                if [ "$in_quote" = "true" ]; then
                    field+="$char"
                else
                    if [ -n "$field" ]; then
                        fields+=("$field")
                        field=""
                    fi
                fi
                ;;
            *)
                field+="$char"
                ;;
        esac
    done
    
    if [ -n "$field" ]; then
        fields+=("$field")
    fi
    
    echo "${fields[@]}"
}

# 精确检查应用进程
check_application_process() {
    local keyword=$1
    local app_keyword=$2
    
    # 查找同时匹配主关键字和应用关键字的进程
    local pids=$(ps aux | grep -i "$keyword" | grep -i "$app_keyword" | grep -v grep | grep -v "kill_processes.sh" | grep -v "process_monitor.sh" | awk '{print $2}')
    
    echo "$pids"
}

# 检查进程并处理
check_process() {
    local keyword=$1
    local start_command=$2
    local user=$3
    local remote_ip=$4
    local remote_port=$5
    local password=$6
    local retry=3
    local exit_status=1

    log_message "INFO" "检查进程: $keyword"

    # 执行精确的进程查询
    local pids=$(check_application_process "$keyword" "$APP_PROCESS_KEYWORD")
    
    # 也获取所有匹配主关键字的进程（用于日志）
    local all_pids=$(ps aux | grep -i "$keyword" | grep -v grep | grep -v "kill_processes.sh" | grep -v "process_monitor.sh" | awk '{print $2}')
    
    log_message "DEBUG" "匹配主关键字的所有进程: $all_pids"
    log_message "DEBUG" "匹配应用关键字的进程: $pids"
    
    # 增强的进程检查逻辑
    if [ -z "$pids" ]; then
        log_message "INFO" "未找到 $keyword 进程，准备启动..."
        
        # 尝试多次启动，避免网络波动导致的失败
        while [ $retry -gt 0 ]; do
            log_message "INFO" "第 $((4 - retry)) 次尝试启动 $keyword 进程"
            log_message "INFO" "正在以 $user 用户启动..."
            echo "未找到 $keyword 进程，正在以 $user 用户执行启动命令"
            
            "$REMOTE_EXECUTE_SCRIPT" "$user" "$remote_ip" "$remote_port" "$password" "$start_command"
            exit_status=$?
            
            if [ $exit_status -eq 0 ]; then
                log_message "INFO" "启动 $keyword 成功"
                break
            else
                log_message "WARNING" "启动 $keyword 失败，状态码: $exit_status，$retry 次重试机会"
                retry=$((retry - 1))
                sleep 5  # 重试间隔
            fi
        done
        
        if [ $exit_status -ne 0 ]; then
            log_message "ERROR" "启动 $keyword 失败，已达到最大重试次数"
            return $exit_status
        fi
        
        # 新增：启动后等待一段时间再检查
        log_message "INFO" "等待 $STARTUP_WAIT_TIME 秒让进程稳定..."
        sleep $STARTUP_WAIT_TIME
        
        # 再次检查进程
        pids=$(check_application_process "$keyword" "$APP_PROCESS_KEYWORD")
        if [ -z "$pids" ]; then
            log_message "ERROR" "启动后仍未找到 $keyword 进程"
            return 1
        else
            log_message "INFO" "$keyword 进程已启动，PID: $pids"
        fi
    elif [ $(echo "$pids" | wc -w) -gt 1 ]; then
        log_message "INFO" "找到多个 $keyword 应用进程，正在杀死并重新启动..."
        echo "找到多个 $keyword 应用进程，正在杀死并以 $user 用户重新启动"
        
        $EXECUTE_SCRIPT "$keyword"
        local kill_status=$?
        
        if [ $kill_status -ne 0 ]; then
            log_message "ERROR" "杀死 $keyword 进程失败，状态码: $kill_status"
            return $kill_status
        else
            log_message "INFO" "杀死 $keyword 进程成功，正在重新启动..."
            
            # 尝试多次启动，避免网络波动导致的失败
            while [ $retry -gt 0 ]; do
                log_message "INFO" "第 $((4 - retry)) 次尝试重启 $keyword 进程"
                "$REMOTE_EXECUTE_SCRIPT" "$user" "$remote_ip" "$remote_port" "$password" "$start_command"
                exit_status=$?
                
                if [ $exit_status -eq 0 ]; then
                    log_message "INFO" "重启 $keyword 成功"
                    break
                else
                    log_message "WARNING" "重启 $keyword 失败，状态码: $exit_status，$retry 次重试机会"
                    retry=$((retry - 1))
                    sleep 5  # 重试间隔
                fi
            done
            
            if [ $exit_status -ne 0 ]; then
                log_message "ERROR" "重启 $keyword 失败，已达到最大重试次数"
                return $exit_status
            fi
            
            # 新增：启动后等待一段时间再检查
            log_message "INFO" "等待 $STARTUP_WAIT_TIME 秒让进程稳定..."
            sleep $STARTUP_WAIT_TIME
            
            # 再次检查进程
            pids=$(check_application_process "$keyword" "$APP_PROCESS_KEYWORD")
            if [ -z "$pids" ]; then
                log_message "ERROR" "重启后仍未找到 $keyword 进程"
                return 1
            else
                log_message "INFO" "$keyword 进程已重启，PID: $pids"
            fi
        fi
    else
        log_message "INFO" "$keyword 进程正常运行，PID: $pids"
    fi
}

# 主函数
main() {
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        echo "错误: 配置文件 '$CONFIG_FILE' 不存在"
        log_message "ERROR" "配置文件 '$CONFIG_FILE' 不存在"
        exit 1
    fi

    # 检查日志目录是否存在，不存在则创建
    LOG_DIR=$(dirname "$LOG_FILE")
    if [ ! -d "$LOG_DIR" ]; then
        mkdir -p "$LOG_DIR"
        local mkdir_status=$?
        if [ $mkdir_status -ne 0 ]; then
            echo "错误: 无法创建日志目录 '$LOG_DIR'"
            exit 1
        fi
    fi

    # 检查执行脚本是否存在
    if [ ! -f "$EXECUTE_SCRIPT" ]; then
        log_message "ERROR" "执行脚本不存在 - $EXECUTE_SCRIPT"
        return 1
    fi

    # 检查执行脚本是否可执行
    if [ ! -x "$EXECUTE_SCRIPT" ]; then
        log_message "WARNING" "执行脚本不可执行，尝试添加执行权限..."
        chmod +x "$EXECUTE_SCRIPT" || {
            log_message "ERROR" "无法添加执行权限，请手动设置"
            return 1
        }
    fi

    # 检查远程执行脚本是否存在
    if [ ! -f "$REMOTE_EXECUTE_SCRIPT" ]; then
        log_message "ERROR" "远程执行脚本不存在 - $REMOTE_EXECUTE_SCRIPT"
        return 1
    fi

    # 检查远程执行脚本是否可执行
    if [ ! -x "$REMOTE_EXECUTE_SCRIPT" ]; then
        log_message "WARNING" "远程执行脚本不可执行，尝试添加执行权限..."
        chmod +x "$REMOTE_EXECUTE_SCRIPT" || {
            log_message "ERROR" "无法为远程执行脚本添加执行权限，请手动设置"
            return 1
        }
    fi

    log_message "INFO" "守护进程已启动，监控配置文件: $CONFIG_FILE"
    echo "守护进程已启动，监控配置文件: $CONFIG_FILE"

    # 每十分钟执行一次的循环
    while true; do
        log_message "INFO" "开始新一轮检查"

        # 读取配置文件的每一行
        while IFS= read -r line; do
            # 跳过空行和注释行
            if [[ -z "$line" || "$line" =~ ^# ]]; then
                continue
            fi
            
            # 解析配置行
            line=$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
            
            # 提取关键字和参数
            local keyword=$(echo "$line" | awk '{print $1}')
            local rest=$(echo "$line" | cut -d' ' -f2-)
            
            # 解析剩余参数
            read -ra fields <<< "$(parse_config_line "$rest")"
            
            # 确保至少有五个字段
            if [ ${#fields[@]} -lt 5 ]; then
                log_message "ERROR" "配置行格式错误，至少需要6个字段: $line"
                continue
            fi
            
            # 提取参数
            local user="${fields[0]}"
            local remote_ip="${fields[1]}"
            local remote_port="${fields[2]}"
            local password="${fields[3]}"
            local start_command=""
            for (( i=4; i<${#fields[@]}; i++ )); do
                if [ -z "$start_command" ]; then
                    start_command="${fields[i]}"
                else
                    start_command+=" ${fields[i]}"
                fi
            done

            log_message "DEBUG" "解析参数: keyword=$keyword, start_command='$start_command', user=$user, remote_ip=$remote_ip, remote_port=$remote_port, password=*****"
            
            # 检查并处理进程，增加错误处理
            check_process "$keyword" "$start_command" "$user" "$remote_ip" "$remote_port" "$password" || {
                log_message "ERROR" "处理 $keyword 进程时发生错误"
            }
        done < "$CONFIG_FILE"

        log_message "INFO" "本轮检查完成，等待下一次检查 (10分钟)"
        sleep 60
    done
}

# 执行主函数
main "$@"
