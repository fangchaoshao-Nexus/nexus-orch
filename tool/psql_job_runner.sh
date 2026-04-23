#!/bin/sh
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

# 版本更新：V2.0 (2025-08-12 16:50) - 创建
# 版本更新：V2.0 (2025-11-15 04:07) - 修复
# 版本更新：V2.0 (2025-11-21 01:51) - 修复
# 版本更新：V2.0 (2026-01-03 02:54) - 修复

# 解决环境变量依赖：检查NexusOrchPwd，允许通过环境变量覆盖BASE_DIR
if [ -z "$NexusOrchPwd" ] && [ -z "$BASE_DIR" ]; then
    echo "ERROR: 未设置NexusOrchPwd环境变量，且未通过BASE_DIR指定基础目录" >&2
    exit 1
fi

# 优先使用BASE_DIR环境变量，其次使用NexusOrchPwd
BASE_DIR="${BASE_DIR:-$NexusOrchPwd/NexusOrch}"

# 增强目录创建与权限检查
ensure_dir() {
    local dir=$1
    # 尝试创建目录，若失败则报错退出
    if ! mkdir -p "$dir"; then
        echo "[$(date +"%Y-%m-%d %H:%M:%S")] [ERROR] 无法创建目录: $dir（权限不足或路径无效）" >&2
        exit 1
    fi
    # 检查目录是否可写，若不可写则报错退出
    if [ ! -w "$dir" ]; then
        echo "[$(date +"%Y-%m-%d %H:%M:%S")] [ERROR] 目录无写入权限: $dir" >&2
        exit 1
    fi
}

# 创建必要目录并检查权限
ensure_dir "$BASE_DIR/tmp"
ensure_dir "$BASE_DIR/var/logs"
ensure_dir "$BASE_DIR/var/lock"

# 定义锁文件和日志文件
# 允许通过环境变量覆盖锁文件路径，适应远程共享存储
LOCK_FILE="${PSQL_LOCK_FILE:-$BASE_DIR/var/lock/psql_job_runner.lock}"
LOG_FILE="$BASE_DIR/var/logs/psql_job_$(date +%Y%m%d).log"
TIMESTAMP_FORMAT="%Y-%m-%d %H:%M:%S"

# 日志打印函数
# 确保日志目录可写，即使写入失败也会在控制台输出
log() {
    local level=$1
    local message=$2
    local timestamp=$(date +"$TIMESTAMP_FORMAT")
    local log_line="[$timestamp] [$level] $message"
    echo "$log_line"
    # 即使日志文件写入失败，也确保控制台有输出
    echo "$log_line" >> "$LOG_FILE" 2>/dev/null || true
}

# 检查并设置进程锁
# 兼容远程执行的跨用户/跨实例场景
check_and_set_lock() {
    # 若锁文件已存在
    if [ -f "$LOCK_FILE" ]; then
        local pid=$(cat "$LOCK_FILE" 2>/dev/null)
        # 处理锁文件损坏的情况（无PID内容）
        if [ -z "$pid" ]; then
            log "WARN" "锁文件损坏（无PID），清除锁文件"
            rm -f "$LOCK_FILE"
            return 0
        fi
        # 跨用户可能无法通过ps -p检测，放宽检查条件
        if ps -p "$pid" >/dev/null 2>&1; then
            log "ERROR" "检测到脚本正在运行（PID: $pid），禁止重复执行"
            return 1
        else
            log "WARN" "残留锁文件对应进程（PID: $pid）已退出，清除锁文件"
            rm -f "$LOCK_FILE"
        fi
    fi
    
    # 创建锁文件（确保目录可写）
    if ! echo "$$" > "$LOCK_FILE"; then
        log "ERROR" "无法创建锁文件: $LOCK_FILE（检查路径权限）"
        return 1
    fi
    log "INFO" "已创建进程锁（PID: $$，锁文件: $LOCK_FILE）"
    return 0
}

# 释放进程锁
# 增强安全性，只释放当前进程创建的锁
release_lock() {
    if [ -f "$LOCK_FILE" ]; then
        local pid=$(cat "$LOCK_FILE" 2>/dev/null)
        # 仅释放当前进程的锁
        if [ "$pid" = "$$" ]; then
            rm -f "$LOCK_FILE"
            log "INFO" "已释放进程锁（PID: $$）"
        else
            log "WARN" "跳过释放非当前进程的锁（当前PID: $$, 锁文件PID: ${pid:-未知}）"
        fi
    fi
}

# 帮助信息函数
usage() {
    echo "用途: $0 [超时时间(秒)] [psql绝对路径及连接参数] [密码] [SQL命令]"
    echo "示例: $0 30 '/opt/highgo/hgdb-see-4.5.8/bin/psql -h 100.84.0.107 -p 5866 -d dzzz -U dzzzdsg' 'your_password' 'CALL oper_convert_everyminute_job();'"
    echo "      （先通过 'which psql' 查看psql绝对路径）"
    echo
    echo "功能:"
    echo "  1. 执行指定的psql连接命令"
    echo "  2. 自动输入密码"
    echo "  3. 等待SQL命令执行完成后退出"
    echo "  4. 打印SQL命令的执行结果"
    echo "  5. 超时时间设置：0表示永不超时"
}

# 主函数
run_psql_job() {
    log "INFO" "脚本开始执行（远程执行兼容模式）"
    
    # 检查进程锁，若失败则退出
    if ! check_and_set_lock; then
        return 1
    fi
    
    # 注册退出信号处理（确保锁释放）
    # 覆盖EXIT、INT、TERM、HUP信号
    trap release_lock EXIT INT TERM HUP
    
    # 检查参数数量，预期4个参数
    if [ $# -ne 4 ]; then
        log "ERROR" "参数数量不正确，预期4个参数，实际收到$#个"
        usage
        return 1
    fi

    local timeout_seconds="$1"
    local psql_cmd="$2"
    # 需包含psql绝对路径，如/opt/highgo/hgdb-see-4.5.8/bin/psql
    local password="$3"
    local sql_cmd="$4"
    # 增加PID避免临时文件冲突
    local output_file="$BASE_DIR/tmp/psql_output_$$.tmp"
    
    # 记录参数信息（隐藏密码）
    log "INFO" "超时时间设置: $timeout_seconds 秒"
    log "INFO" "PSQL连接命令: $psql_cmd"
    log "INFO" "执行的SQL命令: $sql_cmd"
    
    # 验证超时参数是否为非负整数
    if ! echo "$timeout_seconds" | grep -q '^[0-9]\+$'; then
        log "ERROR" "超时时间必须是非负整数，实际值: $timeout_seconds"
        usage
        return 1
    fi
    
    # 检查psql命令是否存在（提取绝对路径部分）
    local psql_path=$(echo "$psql_cmd" | awk '{print $1}')
    if [ ! -x "$psql_path" ]; then
        log "ERROR" "psql命令不存在或不可执行：$psql_path，请使用绝对路径（通过which psql查询）"
        return 1
    fi
    
    # 清理临时文件（防止残留）
    rm -f "$output_file"
    log "INFO" "临时输出文件: $output_file"

    # 检查expect依赖是否安装
    if ! command -v expect >/dev/null 2>&1; then
        log "ERROR" "未找到expect命令，请安装：yum install expect 或 apt install expect"
        return 1
    fi

    # 处理超时设置
    local expect_timeout_cmd
    if [ "$timeout_seconds" -eq 0 ]; then
        expect_timeout_cmd="set timeout -1"
        log "INFO" "已设置为永不超时模式"
    else
        expect_timeout_cmd="set timeout $timeout_seconds"
        log "INFO" "已设置超时时间: $timeout_seconds 秒"
    fi

    log "INFO" "开始执行PSQL交互操作"
    
    # 核心逻辑：使用expect自动处理psql交互
    # 1. 处理密码输入
    # 2. 发送SQL命令并等待执行完成
    # 3. 退出psql并等待进程结束
    expect -c '
        '"$expect_timeout_cmd"'
        set password {'"$password"'}
        set sql_cmd {'"$sql_cmd"'}
        set output_file {'"$output_file"'}
        
        # 记录psql输出到临时文件
        log_file -noappend $output_file
        # 启动psql进程
        spawn '"$psql_cmd"'
        
        # 第一阶段：处理登录并等待第一个命令提示符
        expect {
            "Password for user dzzzdsg:" {
                # 发送密码
                send "$password\r"
                # 继续等待登录后的提示符
                exp_continue
            }
            -re "dzzz=>\\s*" {
                # 匹配到第一个提示符，发送SQL命令
                send "$sql_cmd\r"
                
                # 第二阶段：等待SQL命令执行完成（匹配第二个提示符）
                expect {
                    -re "dzzz=>\\s*" {
                        # 命令执行完成，发送退出命令
                        send "quit\r"
                    }
                    timeout {
                        puts "错误: SQL执行超时（超过$timeout_seconds秒）"
                        exit 1
                    }
                    eof {
                        puts "错误: SQL执行中psql意外终止"
                        exit 1
                    }
                }
            }
            timeout {
                puts "错误: 登录超时（超过$timeout_seconds秒）"
                exit 1
            }
            eof {
                puts "错误: 登录阶段psql意外终止"
                exit 1
            }
        }
        
        # 等待psql完全退出
        expect eof
        # 关闭日志文件
        log_file
    ' >/dev/null 2>&1

    # 检查命令执行结果
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        log "ERROR" "PSQL交互操作失败，退出码: $exit_code"
        # 若临时文件存在，输出内容帮助调试
        if [ -f "$output_file" ]; then
            log "ERROR" "PSQL完整输出:\n$(cat "$output_file" 2>/dev/null)"
        fi
        return $exit_code
    fi

    log "INFO" "PSQL交互操作完成，提取结果"
    
    # 提取执行结果（两个"dzzz=>"之间的内容）
    echo "SQL命令执行结果:"
    echo "----------------------------------------"
    local result_content=$(awk '
        /dzzz=>/ { 
            count++ 
            if (count == 1) next 
            if (count == 2) exit 
        } 
        count == 1 { print }
    ' "$output_file" 2>/dev/null)
    
    echo "$result_content"
    log "INFO" "命令执行结果: $result_content"
    log "DEBUG" "PSQL完整输出:\n$(cat "$output_file" 2>/dev/null)"
    
    echo "----------------------------------------"

    # 清理临时文件
    rm -f "$output_file"
    log "INFO" "临时文件已清理"
    log "INFO" "脚本执行完成"
    return 0
}

# 调用主函数，传递所有参数
run_psql_job "$@"
