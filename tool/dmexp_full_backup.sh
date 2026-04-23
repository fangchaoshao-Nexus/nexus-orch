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

# 版本更新：V2.0 (2026-01-03 01:43) - 创建
# 版本更新：V2.0 (2026-01-03 03:33) - 修复

# 脚本名称：dmexp_full_backup.sh
# 功能：达梦数据库全库备份（expect模拟终端输入，解决覆盖提示+密码输入问题）
# 适配：dmdba用户执行，纯POSIX sh+expect，无硬编码，不初始化日志

# ============================ 加载dmdba环境变量（POSIX兼容） ============================
if [ -f /home/dmdba/.bash_profile ]; then
    . /home/dmdba/.bash_profile  # sh兼容的source写法
fi
export DM_HOME=/dm/dmdba/dmdbms
export PATH="${DM_HOME}/bin:${PATH}:/usr/bin:/bin"  # 确保expect在PATH中

# ============================ 初始化变量（纯变量，无硬编码） ============================
DM_USER=""
DM_PWD=""
DM_HOST=""
DM_PORT=""
BACKUP_PREFIX=""
BACKUP_DIR=""
LOG_DIR=""
RETENTION_DAYS=""
DEX_PATH=""
BASE_DIR=""

# ============================ 参数解析（POSIX sh兼容） ============================
usage() {
    echo "用法：$0 -u 用户名 -p 密码 -H 主机 -P 端口 -n 备份前缀 -b 备份目录 -l 日志目录 -r 保留天数 -x dexp路径 -B 基础目录" >&2
    exit 1
}

# 解析命令行参数（POSIX标准写法）
while [ $# -gt 0 ]; do
    case "$1" in
        -u) DM_USER="$2"; shift 2 ;;
        -p) DM_PWD="$2"; shift 2 ;;
        -H) DM_HOST="$2"; shift 2 ;;
        -P) DM_PORT="$2"; shift 2 ;;
        -n) BACKUP_PREFIX="$2"; shift 2 ;;
        -b) BACKUP_DIR="$2"; shift 2 ;;
        -l) LOG_DIR="$2"; shift 2 ;;
        -r) RETENTION_DAYS="$2"; shift 2 ;;
        -x) DEX_PATH="$2"; shift 2 ;;
        -B) BASE_DIR="$2"; shift 2 ;;
        *) echo "错误：无效参数 '$1'" >&2; usage ;;
    esac
done

# ============================ 参数校验（POSIX兼容） ============================
validate_params() {
    local error_flag=0
    local error_msg=""

    # 校验必传参数
    if [ -z "$DM_USER" ] || [ -z "$DM_PWD" ] || [ -z "$DM_HOST" ] || [ -z "$DM_PORT" ] || [ -z "$BACKUP_PREFIX" ] || [ -z "$BACKUP_DIR" ] || [ -z "$LOG_DIR" ] || [ -z "$RETENTION_DAYS" ] || [ -z "$DEX_PATH" ] || [ -z "$BASE_DIR" ]; then
        error_msg="错误：缺失必传参数\n$(usage)"
        error_flag=1
    fi

    # 校验参数格式
    if ! echo "$DM_PORT" | grep -q '^[0-9]\+$'; then
        error_msg="错误：端口(-P)必须为数字（当前值：$DM_PORT）"
        error_flag=1
    fi
    if ! echo "$RETENTION_DAYS" | grep -q '^[0-9]\+$'; then
        error_msg="错误：保留天数(-r)必须为数字（当前值：$RETENTION_DAYS）"
        error_flag=1
    fi
    if [ ! -x "$DEX_PATH" ]; then
        error_msg="错误：dexp路径(-x)不存在或不可执行（当前值：$DEX_PATH）"
        error_flag=1
    fi
    # 校验expect是否安装
    if ! command -v expect >/dev/null 2>&1; then
        error_msg="错误：未安装expect工具，请先执行 yum install -y expect 或 apt install -y expect"
        error_flag=1
    fi

    # 校验目录权限（POSIX兼容的mkdir）
    mkdir -p "$BACKUP_DIR" "$LOG_DIR" "${BASE_DIR}/var/log"
    if [ ! -w "$BACKUP_DIR" ]; then
        error_msg="错误：备份目录(-b)无写入权限（$BACKUP_DIR）"
        error_flag=1
    fi
    if [ ! -w "$LOG_DIR" ]; then
        error_msg="错误：日志目录(-l)无写入权限（$LOG_DIR）"
        error_flag=1
    fi
    if [ ! -w "${BASE_DIR}/var/log" ]; then
        error_msg="错误：基础日志目录无写入权限（${BASE_DIR}/var/log）"
        error_flag=1
    fi

    # 校验失败退出
    if [ $error_flag -eq 1 ]; then
        echo -e "$error_msg" >&2
        exit 1
    fi
}

# ============================ 日志函数（POSIX兼容） ============================
log_message() {
    local message_type="$1"
    local message="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    local LOG_FILE="${BASE_DIR}/var/log/dmexp_full_backup.log"
    
    # 过滤密码（POSIX sed兼容）
    local filtered_message=$(echo "$message" | sed "s/${DM_PWD}/[FILTERED]/g")
    echo "[$timestamp] [$message_type] $filtered_message" | tee -a "$LOG_FILE"
}

# ============================ 核心备份函数（移除日志初始化+处理覆盖提示） ============================
dm_db_backup() {
    local today=$(date +%Y%m%d)
    local backup_file="${BACKUP_DIR}/${BACKUP_PREFIX}${today}.dmp"
    local backup_log="${LOG_DIR}/${BACKUP_PREFIX}${today}.log"
    local compress_file="${backup_file}.tar.gz"

    # 前置删除旧文件（彻底避免覆盖提示，核心！）
    log_message "INFO" "===== 达梦数据库全库备份开始 ====="
    log_message "INFO" "前置操作：删除已存在的同名备份/日志文件"
    rm -f "$backup_file" "$backup_log"
    if [ $? -eq 0 ]; then
        log_message "INFO" "成功删除旧文件：$backup_file | $backup_log"
    else
        log_message "WARN" "无旧文件需要删除（不影响后续操作）"
    fi

    # 【关键删除】移除日志初始化代码（> "${backup_log}"），避免提前创建日志文件

    # 打印配置
    log_message "INFO" "备份配置："
    log_message "INFO" "  数据库: ${DM_USER}@${DM_HOST}:${DM_PORT}"
    log_message "INFO" "  备份文件: ${backup_file}"
    log_message "INFO" "  日志文件: ${backup_log}"
    log_message "INFO" "  保留天数: ${RETENTION_DAYS}天"
    log_message "INFO" "  dexp路径: ${DEX_PATH}"

    # 核心：expect模拟终端输入（新增处理覆盖提示的分支）
    log_message "INFO" "开始执行dexp全库备份（expect模拟终端输入）..."
    expect -c "
        set timeout 300;  # 设置超时时间（5分钟，适配大库备份）
        spawn ${DEX_PATH} USERID=${DM_USER}@${DM_HOST}:${DM_PORT} FILE=${backup_file} LOG=${backup_log} FULL=Y;
        expect {
            \"用户名:\" { send \"${DM_USER}\r\"; exp_continue; }  # 匹配用户名提示
            \"密码:\" { send \"${DM_PWD}\r\"; exp_continue; }    # 匹配密码提示，继续监听
            \"是否覆盖(y/n, 1/0):\" { send \"y\r\"; exp_continue; }  # 匹配覆盖提示，自动输入y
            timeout { puts \"[ERROR] dexp交互超时\"; exit 1; }
        }
        expect eof;  # 等待dexp执行完成
        exit [lindex [wait] 3];  # 返回dexp的退出码
    " 2>> "${backup_log}"

    # 获取expect执行的退出码（即dexp的退出码）
    local dexp_exit_code=$?

    # 检查备份结果
    if [ $dexp_exit_code -ne 0 ]; then
        log_message "ERROR" "===== 备份失败 ====="
        log_message "ERROR" "失败详情：查看专属日志 ${backup_log}"
        log_message "ERROR" "手动测试expect命令：expect -c 'spawn ${DEX_PATH} USERID=${DM_USER}@${DM_HOST}:${DM_PORT} FILE=${BACKUP_DIR}/test.dmp LOG=${LOG_DIR}/test.log FULL=Y; expect {\"密码:\" { send \"${DM_PWD}\r\"; }; \"是否覆盖(y/n, 1/0):\" { send \"y\r\"; }; }; expect eof;'"
        return 1
    fi

    # 压缩文件（POSIX兼容）
    log_message "INFO" "备份成功，开始压缩文件..."
    tar -zcf "${compress_file}" "${backup_file}" >> "${backup_log}" 2>&1
    if [ $? -eq 0 ]; then
        rm -f "${backup_file}"
        log_message "INFO" "压缩成功：${compress_file}（原始dmp文件已删除）"
    else
        log_message "WARN" "压缩失败，保留原始备份文件：${backup_file}"
    fi

    # 清理过期备份（POSIX兼容）
    log_message "INFO" "开始清理${RETENTION_DAYS}天前的过期备份..."
    find "$BACKUP_DIR" -name "${BACKUP_PREFIX}*.tar.gz" -type f -mtime +${RETENTION_DAYS} -print -delete >> "${backup_log}" 2>&1
    find "$LOG_DIR" -name "${BACKUP_PREFIX}*.log" -type f -mtime +${RETENTION_DAYS} -print -delete >> "${backup_log}" 2>&1
    find "$BACKUP_DIR" -name "${BACKUP_PREFIX}*.dmp" -type f -mtime +${RETENTION_DAYS} -print -delete >> "${backup_log}" 2>&1

    # 备份完成
    log_message "INFO" "===== 达梦数据库全库备份完成 ====="
    log_message "INFO" "最终备份文件：${compress_file:-$backup_file}"
    log_message "INFO" "备份日志文件：${backup_log}"
    return 0
}

# ============================ 主程序入口（POSIX兼容） ============================
validate_params
dm_db_backup
exit $?
