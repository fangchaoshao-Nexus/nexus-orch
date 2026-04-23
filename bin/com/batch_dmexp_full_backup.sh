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

# 版本更新：V2.0 (2026-01-03 1:43) - 创建

# 脚本名称: batch_dmexp_full_backup.sh
# 功能: 读取配置文件参数，批量执行 dmexp_full_backup.sh（数组传递参数，避免解析异常）
# 核心适配：解决参数含@时read解析失败，导致子脚本无用户名/密码的问题

# ==================== 配置项 ====================
BASE_DIR="$NexusOrchPwd/NexusOrch"
CONF_FILE="${BASE_DIR}/etc/batch_dmexp_full_backup.conf"
DMEXP_SCRIPT="${BASE_DIR}/tool/dmexp_full_backup.sh"
LOG_FILE="${BASE_DIR}/var/log/batch_dmexp_full_backup_$(date +%Y%m%d).log"
# ================================================

# 日志函数
log_info() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] [INFO] $1" | tee -a ${LOG_FILE}
}
log_error() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] [ERROR] $1" | tee -a ${LOG_FILE}
}
log_warn() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] [WARN] $1" | tee -a ${LOG_FILE}
}

# 前置检查
if [ ! -f "${CONF_FILE}" ]; then
    log_error "配置文件不存在：${CONF_FILE}"
    exit 1
fi
if [ ! -x "${DMEXP_SCRIPT}" ]; then
    log_error "dmexp_full_backup.sh 无执行权限：${DMEXP_SCRIPT}"
    exit 1
fi

# 确保日志目录存在
LOG_DIR=$(dirname "${LOG_FILE}")
[ ! -d "${LOG_DIR}" ] && mkdir -p "${LOG_DIR}" && log_info "创建日志目录：${LOG_DIR}"

# 读取有效配置行（关键：用cat读取，避免read解析异常）
log_info "读取配置文件：${CONF_FILE}"
VALID_LINES=$(grep -vE '^#|^$' "${CONF_FILE}")
if [ -z "${VALID_LINES}" ]; then
    log_warn "配置文件无有效参数行"
    exit 0
fi

# 核心修改：将参数行转为数组，避免空格/特殊字符解析错误
# 遍历每一行有效参数
while IFS= read -r line; do
    [ -z "${line}" ] && continue
    log_info "准备执行：${DMEXP_SCRIPT} ${line}"

    # 将参数行转为数组（bash 4+ 兼容）
    eval "args=($line)"
    
    # 执行子脚本（数组传递参数，确保getopts正确识别）
    bash "${DMEXP_SCRIPT}" "${args[@]}" </dev/null
    EXIT_CODE=$?

    if [ ${EXIT_CODE} -eq 0 ]; then
        log_info "执行成功：${DMEXP_SCRIPT} ${line}"
    else
        log_error "执行失败（退出码${EXIT_CODE}）：${DMEXP_SCRIPT} ${line}"
        # 可选：失败终止（取消注释）
        # exit ${EXIT_CODE}
    fi
done <<< "${VALID_LINES}"

log_info "批量执行完成，日志文件：${LOG_FILE}"
exit 0
