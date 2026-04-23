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

# 版本更新：V2.0 (2025-10-08 0:43) - 创建
# 版本更新：V2.0 (2025-11-12 18:25) - 修复
# 版本更新：V2.0 (2026-01-03 01:50) - 修复

# 批量调用modify_file_parameter.sh脚本，根据配置文件内容批量修改文件参数

# 初始化变量
BASE_DIR="$NexusOrchPwd/NexusOrch"
CONFIG_FILE=""
LOG_FILE="$BASE_DIR/var/log/batch_modify_file_parameter.log"
MODIFY_SCRIPT="$BASE_DIR/tool/modify_file_parameter.sh"
VERBOSE=0

# 确保日志目录存在
mkdir -p "$(dirname "${LOG_FILE}")"

# 日志函数
log() {
    local level=$1
    local message=$2
    local location=${3:-main}
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 输出到控制台
    echo "[$timestamp] [$level] $message (位置: $location)"
    
    # 同时写入日志文件
    echo "[$timestamp] [$level] $message (位置: $location)" >> "${LOG_FILE}"
}

# 显示帮助信息
show_help() {
    cat << EOF
用法: $(basename "$0") [选项] <配置文件路径>
批量调用modify_file_parameter.sh脚本，根据配置文件内容批量修改文件参数

选项:
  -h, --help          显示此帮助信息并退出
  -v, --verbose       显示详细输出

配置文件格式:
  每行包含三个参数，用空格分隔：
  <文件路径> <查找字符串> <替换字符串>
  注意：包含空格的字符串需要用引号包裹（单引号或双引号均可）

环境变量:
  BATCH_MODIFY_LOG_PATH  自定义日志文件路径
                        示例: export BATCH_MODIFY_LOG_PATH="/var/log/batch_modify.log"
                        
  MODIFY_SCRIPT_PATH     自定义modify_file_parameter.sh脚本路径
                        示例: export MODIFY_SCRIPT_PATH="/opt/scripts/modify_file.sh"

示例:
  $(basename "$0") batch_config.conf
  按照batch_config.conf中的配置批量修改文件参数
  
  BATCH_MODIFY_LOG_PATH=/tmp/mylog.log $(basename "$0") myconfig.conf
  使用自定义日志路径执行批量修改
EOF
}

# 解析命令行参数
parse_arguments() {
    log "INFO" "开始解析命令行参数" "parse_arguments"
    
    # 处理参数
    while [ $# -gt 0 ]; do
        log "DEBUG" "原始参数列表: [$*]，参数数量: $#" "parse_arguments"
        log "DEBUG" "当前处理参数: [$1]，剩余参数数量: $#" "parse_arguments"
        
        case "$1" in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--verbose)
                VERBOSE=1
                log "DEBUG" "启用详细输出模式" "parse_arguments"
                shift
                ;;
            --)  # 结束选项解析
                shift
                break
                ;;
            -*)  # 未知选项
                log "ERROR" "未知选项: $1" "parse_arguments"
                show_help
                exit 1
                ;;
            *)   # 配置文件路径
                if [ -z "${CONFIG_FILE}" ]; then
                    CONFIG_FILE="$1"
                    log "DEBUG" "设置配置文件路径: ${CONFIG_FILE}" "parse_arguments"
                    shift
                else
                    log "ERROR" "参数数量过多，已设置配置文件: ${CONFIG_FILE}，多余参数: $1" "parse_arguments"
                    show_help
                    exit 1
                fi
                ;;
        esac
    done

    # 检查是否提供了配置文件
    if [ -z "${CONFIG_FILE}" ]; then
        log "ERROR" "未提供配置文件路径" "parse_arguments"
        show_help
        exit 1
    fi

    # 检查配置文件是否存在
    if [ ! -f "${CONFIG_FILE}" ]; then
        log "ERROR" "配置文件不存在: ${CONFIG_FILE}" "parse_arguments"
        exit 1
    fi
    
    log "DEBUG" "参数解析完成，配置文件: ${CONFIG_FILE}" "parse_arguments"
}

# 兼容sh的带引号参数解析函数（支持单引号和双引号）
parse_line() {
    local line="$1"
    local -a parts=()
    local in_quotes=0
    local current_part=""
    local char=""
    local quote_type=""  # 记录当前引号类型（单引号或双引号）
    
    # 遍历每个字符
    for ((i=0; i<${#line}; i++)); do
        char="${line:i:1}"
        
        # 处理引号：单引号或双引号
        if [ "$char" = "\"" ] || [ "$char" = "'" ]; then
            if [ $in_quotes -eq 0 ]; then
                # 进入引号模式，记录引号类型
                in_quotes=1
                quote_type="$char"
            else
                # 检查是否是相同类型的引号闭合
                if [ "$char" = "$quote_type" ]; then
                    in_quotes=0
                    quote_type=""
                else
                    # 不同类型的引号视为普通字符
                    current_part="${current_part}${char}"
                fi
            fi
            continue  # 跳过引号本身
        fi
        
        # 处理空格：引号内的空格保留，引号外的空格作为分隔符
        if [ "$char" = " " ] && [ $in_quotes -eq 0 ]; then
            if [ -n "$current_part" ]; then
                parts+=("$current_part")
                current_part=""
            fi
        else
            current_part="${current_part}${char}"
        fi
    done
    
    # 添加最后一个部分
    if [ -n "$current_part" ]; then
        parts+=("$current_part")
    fi
    
    # 输出解析结果（用换行分隔）
    printf "%s\n" "${parts[@]}"
}

# 处理配置文件并执行修改
process_config() {
    log "INFO" "开始处理配置文件: ${CONFIG_FILE}" "process_config"
    
    local line_number=0
    local line=""
    local file_path=""
    local search_str=""
    local replace_str=""
    
    # 读取配置文件
    while IFS= read -r line; do
        line_number=$((line_number + 1))
        
        # 跳过空行和注释行
        if [ -z "$line" ] || echo "$line" | grep -q '^[[:space:]]*#'; then
            continue
        fi
        
        log "DEBUG" "处理行 ${line_number}: ${line}" "process_config"
        
        # 使用自定义解析函数解析行内容
        parsed=$(parse_line "$line")
        # 统计解析出的参数数量
        param_count=$(echo "$parsed" | wc -l | awk '{print $1}')
        
        # 检查是否有3个参数
        if [ "$param_count" -ne 3 ]; then
            log "WARNING" "行 ${line_number} 格式不正确，需要3个参数，实际解析到${param_count}个，跳过此行" "process_config"
            continue
        fi
        
        # 提取三个参数
        file_path=$(echo "$parsed" | sed -n '1p')
        search_str=$(echo "$parsed" | sed -n '2p')
        replace_str=$(echo "$parsed" | sed -n '3p')
        
        log "INFO" "处理文件: ${file_path}，查找: '${search_str}'，替换为: '${replace_str}'" "process_config"
        
        # 检查文件是否存在
        if [ ! -f "${file_path}" ]; then
            log "WARNING" "文件不存在: ${file_path}，跳过" "process_config"
            continue
        fi
        
        # 检查修改脚本是否存在且可执行
        if [ ! -x "${MODIFY_SCRIPT}" ]; then
            log "ERROR" "修改脚本不存在或不可执行: ${MODIFY_SCRIPT}" "process_config"
            exit 1
        fi
        
        # 执行修改脚本
        log "DEBUG" "执行命令: ${MODIFY_SCRIPT} ${file_path} '${search_str}' '${replace_str}'" "process_config"
        
        if [ ${VERBOSE} -eq 1 ]; then
            ${MODIFY_SCRIPT} "${file_path}" "${search_str}" "${replace_str}"
        else
            ${MODIFY_SCRIPT} "${file_path}" "${search_str}" "${replace_str}" >> "${LOG_FILE}" 2>&1
        fi
        
        exit_code=$?
        if [ ${exit_code} -ne 0 ]; then
            log "ERROR" "修改文件 ${file_path} 失败，退出码: ${exit_code}" "process_config"
        else
            log "INFO" "成功修改文件: ${file_path}" "process_config"
        fi
    done < "${CONFIG_FILE}"
    
    log "INFO" "配置文件处理完成" "process_config"
}

# 主函数
main() {
    log "INFO" "===== 脚本启动 ====="
    
    log "INFO" "接收的参数数量: $#"
    log "INFO" "接收的参数列表: [$*]"
    
    # 解析参数
    parse_arguments "$@"
    
    # 检查修改脚本
    if [ ! -f "${MODIFY_SCRIPT}" ]; then
        log "ERROR" "修改脚本不存在: ${MODIFY_SCRIPT}"
        exit 1
    fi
    
    if [ ! -x "${MODIFY_SCRIPT}" ]; then
        log "WARNING" "修改脚本不可执行，尝试添加执行权限: ${MODIFY_SCRIPT}"
        chmod +x "${MODIFY_SCRIPT}"
        if [ $? -ne 0 ]; then
            log "ERROR" "无法为修改脚本添加执行权限: ${MODIFY_SCRIPT}"
            exit 1
        fi
    fi
    
    # 处理配置文件
    process_config
    
    log "INFO" "===== 脚本执行完成 ====="
}

# 启动主函数
main "$@"
