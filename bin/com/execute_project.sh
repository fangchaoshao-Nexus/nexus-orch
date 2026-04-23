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

# 版本更新：V2.0 (2026-01-03 01:44) - 创建

set -eo pipefail

# --------------------------
# 环境变量与路径初始化
# --------------------------
init_paths() {
    if [ -z "$NexusOrchPwd" ]; then
        error "环境变量 NexusOrchPwd 未设置，请先执行 export NexusOrchPwd=/path/to/parent/dir"
    fi

    BASE_DIR="${NexusOrchPwd}/NexusOrch"
    ETC_DIR="${BASE_DIR}/etc"
    LOG_DIR="${BASE_DIR}/var/log"
    # 状态文件目录
    STATUS_DIR="${BASE_DIR}/var/status"
    # 项目执行日志（按项目名+日期命名）
    EXEC_LOG_FILE="${LOG_DIR}/execute_project_$(date +'%Y%m%d_%H%M%S').log"

    if [ ! -d "$BASE_DIR" ]; then
        error "NexusOrch目录不存在：${BASE_DIR}（请确认NexusOrchPwd是否正确）"
    fi

    # 创建日志和状态目录
    mkdir -p "$LOG_DIR" "$STATUS_DIR"
    export BASE_DIR ETC_DIR LOG_DIR STATUS_DIR EXEC_LOG_FILE
}

# --------------------------
# 输出函数（带执行日志）
# --------------------------
info() {
    local msg="[INFO] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$EXEC_LOG_FILE"
}

warn() {
    local msg="[WARN] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$EXEC_LOG_FILE"
}

error() {
    local msg="[ERROR] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$EXEC_LOG_FILE"
    exit 1
}

# 调试日志函数（更详细的执行过程）
debug() {
    local msg="[DEBUG] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$EXEC_LOG_FILE"
}

# --------------------------
# 状态文件操作函数
# --------------------------
# 保存执行状态到文件
# 参数1: 项目名称
# 参数2: 活动名
# 参数3: 状态（PENDING/SUCCESS/FAILED）
save_exec_status() {
    local proj_name="$1"
    local act_name="$2"
    local status="$3"
    local status_file="${STATUS_DIR}/${proj_name}.status"
    
    # 替换或添加活动状态
    if [ -f "$status_file" ]; then
        # 先删除原有记录
        sed -i "/^${act_name}=/d" "$status_file"
    fi
    echo "${act_name}=${status}" >> "$status_file"
    debug "已保存状态：${act_name}=${status}（文件：${status_file}）"
}

# 加载执行状态从文件
# 参数1: 项目名称
# 返回：LAST_FAILED_ACT 全局变量（上次失败的活动名）
load_exec_status() {
    local proj_name="$1"
    local status_file="${STATUS_DIR}/${proj_name}.status"
    declare -g LAST_FAILED_ACT=""
    
    if [ ! -f "$status_file" ]; then
        debug "状态文件不存在（${status_file}），将从头执行"
        return 0
    fi

    # 读取状态文件，查找失败的活动
    while IFS='=' read -r act status; do
        if [ "$status" = "FAILED" ]; then
            LAST_FAILED_ACT="$act"
            info "检测到上次失败的活动：${act}，本次将从该活动开始执行"
            break
        fi
    done < "$status_file"

    # 如果没有失败活动，但有成功活动，说明上次执行到某个成功点
    if [ -z "$LAST_FAILED_ACT" ]; then
        debug "未检测到失败活动，检查是否有已成功的活动..."
        local has_success=0
        while IFS='=' read -r act status; do
            if [ "$status" = "SUCCESS" ]; then
                has_success=1
                break
            fi
        done < "$status_file"
        if [ $has_success -eq 1 ]; then
            info "上次执行无失败活动，所有已执行活动均成功，将从头执行"
            # 清理旧状态文件
            rm -f "$status_file"
        fi
    fi
}

# 初始化状态文件（首次执行时）
# 参数1: 项目名称
init_status_file() {
    local proj_name="$1"
    local status_file="${STATUS_DIR}/${proj_name}.status"
    
    # 如果已有状态文件且有失败活动，不初始化
    if [ -f "$status_file" ] && [ -n "$LAST_FAILED_ACT" ]; then
        return 0
    fi

    # 创建新的状态文件，所有活动初始化为PENDING
    rm -f "$status_file"
    for act in "${ACT_LIST[@]}"; do
        save_exec_status "$proj_name" "$act" "PENDING"
    done
    debug "已初始化状态文件：${status_file}，所有活动状态为PENDING"
}

# 清理状态文件（项目完全执行成功后）
# 参数1: 项目名称
clean_status_file() {
    local proj_name="$1"
    local status_file="${STATUS_DIR}/${proj_name}.status"
    
    if [ -f "$status_file" ]; then
        rm -f "$status_file"
        info "项目执行成功，已清理状态文件：${status_file}"
    fi
}

# --------------------------
# 计算时间差（秒）的工具函数
# 参数1: 开始时间（格式：YYYY-MM-DD HH:MM:SS）
# 参数2: 结束时间（格式：YYYY-MM-DD HH:MM:SS）
# 返回值：时间差（秒）
# --------------------------
calculate_time_diff() {
    local start_time="$1"
    local end_time="$2"
    # 将时间转为时间戳（秒）
    local start_ts=$(date -d "$start_time" +%s)
    local end_ts=$(date -d "$end_time" +%s)
    # 计算时间差（秒）
    local diff=$(( end_ts - start_ts ))
    # 确保时间差至少为1秒（避免0秒）
    if [ $diff -lt 1 ]; then
        diff=1
    fi
    echo "$diff"
}

# --------------------------
# 计算CPM参数（使用实际执行时长作为时历，修复负值问题）
# 参数：无（使用全局 ACT_LIST/ACT_INFO）
# --------------------------
calculate_cpm_parameters() {
    info "===== 开始计算CPM参数（时历/ES/EF/LF/LS）====="
    debug "初始化每个活动的时历（使用实际执行时长）"

    # 第一步：初始化时历（Duration）+ 清空旧的CPM参数（核心修复）
    for act in "${ACT_LIST[@]}"; do
        # 获取活动的实际开始/结束时间
        local start_time="${ACT_INFO["${act}_START_TIME"]}"
        local end_time="${ACT_INFO["${act}_END_TIME"]}"
        
        # 计算实际执行时长（秒）
        if [ -n "$start_time" ] && [ -n "$end_time" ]; then
            local duration=$(calculate_time_diff "$start_time" "$end_time")
            debug "活动 ${act} 实际执行时长：${duration}秒（开始：${start_time}，结束：${end_time}）"
        else
            # 无实际执行时间时，使用默认1秒
            local duration=1
            debug "活动 ${act} 无实际执行时间，设默认时历：${duration}秒"
        fi
        
        # 覆盖时历为实际执行时长 + 清空旧的CPM参数（关键修复：避免复用旧值）
        ACT_INFO["${act}_DURATION"]="$duration"
        ACT_INFO["${act}_ES"]=""   # 清空旧ES值
        ACT_INFO["${act}_EF"]=""   # 清空旧EF值
        ACT_INFO["${act}_LF"]=""   # 清空旧LF值
        ACT_INFO["${act}_LS"]=""   # 清空旧LS值
    done

    # 第二步：正向推导 - 计算ES（最早开始）、EF（最早完成）
    debug "===== 正向推导：计算ES/EF ====="
    # 先处理无紧前活动的活动（起点活动）
    for act in "${ACT_LIST[@]}"; do
        local preds="${ACT_INFO["${act}_PREDS"]}"
        if [ -z "$preds" ]; then
            # 无紧前活动，ES=0，EF=ES+实际时历
            ACT_INFO["${act}_ES"]=0
            local duration="${ACT_INFO["${act}_DURATION"]}"
            ACT_INFO["${act}_EF"]=$(( ${ACT_INFO["${act}_ES"]} + duration ))
            debug "活动 ${act}（起点）：ES=${ACT_INFO["${act}_ES"]}, EF=${ACT_INFO["${act}_EF"]}, 时历=${duration}秒（实际执行时长）"
        fi
    done

    # 处理有紧前活动的活动（循环直到所有活动的ES/EF计算完成）
    local uncalculated=1
    while [ $uncalculated -eq 1 ]; do
        uncalculated=0
        for act in "${ACT_LIST[@]}"; do
            local preds="${ACT_INFO["${act}_PREDS"]}"
            # 跳过无紧前活动的活动（已处理）
            if [ -z "$preds" ]; then
                continue
            fi

            # 检查所有紧前活动是否已计算EF
            local all_preds_calculated=1
            local max_pred_ef=0
            for pred in $(echo "$preds" | tr ',' ' '); do
                if [ -z "${ACT_INFO["${pred}_EF"]}" ]; then
                    all_preds_calculated=0
                    break
                fi
                # 取紧前活动EF的最大值
                if [ "${ACT_INFO["${pred}_EF"]}" -gt "$max_pred_ef" ]; then
                    max_pred_ef="${ACT_INFO["${pred}_EF"]}"
                fi
            done

            # 所有紧前活动EF已计算，开始计算当前活动
            if [ $all_preds_calculated -eq 1 ] && [ -z "${ACT_INFO["${act}_ES"]}" ]; then
                ACT_INFO["${act}_ES"]="$max_pred_ef"
                local duration="${ACT_INFO["${act}_DURATION"]}"
                ACT_INFO["${act}_EF"]=$(( max_pred_ef + duration ))
                debug "活动 ${act}：ES=${max_pred_ef}, EF=${ACT_INFO["${act}_EF"]}, 时历=${duration}（紧前活动EF最大值：${max_pred_ef}秒）"
                uncalculated=1  # 标记有新计算的活动，需要再次循环
            fi
        done
    done

    # 第三步：反向推导 - 计算LF（最晚完成）、LS（最晚开始）
    debug "===== 反向推导：计算LF/LS ====="
    # 重新计算项目总工期（基于新的EF值，核心修复：用实际计算的EF最大值）
    local project_total_ef=0
    for act in "${ACT_LIST[@]}"; do
        local ef="${ACT_INFO["${act}_EF"]}"
        if [ "$ef" -gt "$project_total_ef" ]; then
            project_total_ef="$ef"
        fi
    done
    debug "项目总工期（基于实际时历）：${project_total_ef}秒"

    # 处理无紧后活动的活动（终点活动）
    for act in "${ACT_LIST[@]}"; do
        local succ="${ACT_INFO["${act}_SUCC"]}"
        if [ -z "$succ" ]; then
            # 无紧后活动，LF=项目总工期，LS=LF-实际时历
            ACT_INFO["${act}_LF"]="$project_total_ef"
            local duration="${ACT_INFO["${act}_DURATION"]}"
            ACT_INFO["${act}_LS"]=$(( project_total_ef - duration ))
            debug "活动 ${act}（终点）：LF=${project_total_ef}, LS=${ACT_INFO["${act}_LS"]}, 时历=${duration}秒（实际执行时长）"
        fi
    done

    # 处理有紧后活动的活动（循环直到所有活动的LF/LS计算完成）
    uncalculated=1
    while [ $uncalculated -eq 1 ]; do
        uncalculated=0
        for act in "${ACT_LIST[@]}"; do
            local succ="${ACT_INFO["${act}_SUCC"]}"
            # 跳过无紧后活动的活动（已处理）
            if [ -z "$succ" ]; then
                continue
            fi

            # 检查所有紧后活动是否已计算LS
            local all_succ_calculated=1
            local min_succ_ls=$(( project_total_ef + 100 ))  # 初始值设为远大于总工期
            for s in $(echo "$succ" | tr ',' ' '); do
                if [ -z "${ACT_INFO["${s}_LS"]}" ]; then
                    all_succ_calculated=0
                    break
                fi
                # 取紧后活动LS的最小值
                if [ "${ACT_INFO["${s}_LS"]}" -lt "$min_succ_ls" ]; then
                    min_succ_ls="${ACT_INFO["${s}_LS"]}"
                fi
            done

            # 所有紧后活动LS已计算，开始计算当前活动
            if [ $all_succ_calculated -eq 1 ] && [ -z "${ACT_INFO["${act}_LF"]}" ]; then
                ACT_INFO["${act}_LF"]="$min_succ_ls"
                local duration="${ACT_INFO["${act}_DURATION"]}"
                ACT_INFO["${act}_LS"]=$(( min_succ_ls - duration ))
                debug "活动 ${act}：LF=${min_succ_ls}, LS=${ACT_INFO["${act}_LS"]}, 时历=${duration}（紧后活动LS最小值：${min_succ_ls}秒）"
                uncalculated=1  # 标记有新计算的活动，需要再次循环
            fi
        done
    done

    # 输出最终CPM参数（基于实际时历）
    info "===== CPM参数计算完成（基于实际执行时长）====="
    for act in "${ACT_LIST[@]}"; do
        info "活动 ${act} CPM参数（实际执行时长版）："
        info "  时历（实际执行时长）：${ACT_INFO["${act}_DURATION"]}秒"
        info "  ES（最早开始）：${ACT_INFO["${act}_ES"]}秒"
        info "  EF（最早完成）：${ACT_INFO["${act}_EF"]}秒"
        info "  LF（最晚完成）：${ACT_INFO["${act}_LF"]}秒"
        info "  LS（最晚开始）：${ACT_INFO["${act}_LS"]}秒"
    done
}

# --------------------------
# 更新进度文件（填充时历/ES/EF/LF/LS）
# 参数：项目名称
# --------------------------
update_schedule_file() {
    local proj_name="$1"
    local schedule_file="${ETC_DIR}/project_schedule_${proj_name}/${proj_name}.txt"
    local temp_file="${schedule_file}.tmp"

    info "===== 开始更新进度文件：${schedule_file} ====="
    debug "创建临时文件：${temp_file}"

    # 读取原文件，替换空字段为计算后的值
    local line_num=0
    while IFS= read -r line; do
        line_num=$((line_num + 1))
        # 保留表头行
        if [ $line_num -eq 1 ]; then
            echo "$line" > "$temp_file"
            continue
        fi

        # 处理空行
        if [ -z "$line" ]; then
            echo "$line" >> "$temp_file"
            continue
        fi

        # 按|分割行
        IFS='|' read -r act_name script_path script_args shili preds ES EF LF LS succ nested_path <<< "$line"
        
        # 替换为空的字段（使用计算后的真实值）
        local new_duration="${ACT_INFO["${act_name}_DURATION"]}"
        local new_es="${ACT_INFO["${act_name}_ES"]}"
        local new_ef="${ACT_INFO["${act_name}_EF"]}"
        local new_lf="${ACT_INFO["${act_name}_LF"]}"
        local new_ls="${ACT_INFO["${act_name}_LS"]}"

        # 重新拼接行
        local new_line="${act_name}|${script_path}|${script_args}|${new_duration}|${preds}|${new_es}|${new_ef}|${new_lf}|${new_ls}|${succ}|${nested_path}"
        debug "更新行 ${line_num}：${new_line}"
        echo "$new_line" >> "$temp_file"
    done < "$schedule_file"

    # 替换原文件（先备份）
    cp "$schedule_file" "${schedule_file}.bak_$(date +'%Y%m%d_%H%M%S')"
    mv "$temp_file" "$schedule_file"
    info "进度文件更新完成（已备份原文件）：${schedule_file}"
    debug "进度文件更新后内容："
    cat "$schedule_file" | while read -r line; do
        debug "更新后行：${line}"
    done
}

# --------------------------
# 解析项目配置（读取进度文件+配置文件）
# 参数1: 项目名称
# 返回值：
#   关联数组 ACT_INFO：存储每个活动的关键信息
#   数组 ACT_LIST：所有活动名列表
# --------------------------
parse_project_config() {
    local proj_name="$1"
    local schedule_file="${ETC_DIR}/project_schedule_${proj_name}/${proj_name}.txt"
    local config_file="${ETC_DIR}/activity_config_${proj_name}/${proj_name}.conf"

    # 检查进度文件是否存在
    if [ ! -f "$schedule_file" ]; then
        error "项目进度文件不存在：${schedule_file}（请先创建项目）"
    fi
    # 检查配置文件是否存在
    if [ ! -f "$config_file" ]; then
        error "项目配置文件不存在：${config_file}"
    fi

    info "开始解析项目 ${proj_name} 配置文件..."
    info "进度文件路径：${schedule_file}"
    info "配置文件路径：${config_file}"

    # 输出进度文件的完整内容（调试用）
    debug "===== 进度文件 ${schedule_file} 完整内容 ====="
    cat "$schedule_file" | while read -r line; do
        debug "进度文件行：${line}"
    done
    debug "===== 进度文件内容结束 ====="

    # 初始化关联数组（存储活动信息）
    declare -gA ACT_INFO
    declare -ga ACT_LIST

    # 第一步：读取进度文件总行数，确认表头行数
    local total_lines=$(wc -l < "$schedule_file")
    debug "进度文件总行数：${total_lines}"
    if [ "$total_lines" -lt 2 ]; then
        warn "进度文件行数不足（仅${total_lines}行），无数据行可解析"
    fi

    # 读取进度文件（跳过表头，处理数据行）
    local line_num=0
    while IFS= read -r line; do
        line_num=$((line_num + 1))
        # 跳过表头行（第1行）
        if [ "$line_num" -eq 1 ]; then
            debug "跳过表头行（行号${line_num}）：${line}"
            continue
        fi

        # 处理空行
        if [ -z "$line" ]; then
            debug "跳过空行（行号${line_num}）"
            continue
        fi

        debug "处理数据行（行号${line_num}）：${line}"
        # 按|分割行内容
        IFS='|' read -r act_name script_path script_args shili preds ES EF LF LS succ nested_path <<< "$line"
        
        # 输出分割后的字段（调试）
        debug "分割后字段："
        debug "  活动名(act_name)：[${act_name}]"
        debug "  脚本路径(script_path)：[${script_path}]"
        debug "  脚本参数(script_args)：[${script_args}]"
        debug "  时历(shili)：[${shili}]"
        debug "  紧前活动(preds)：[${preds}]"
        debug "  ES：[${ES}]"
        debug "  EF：[${EF}]"
        debug "  LF：[${LF}]"
        debug "  LS：[${LS}]"
        debug "  紧后活动(succ)：[${succ}]"

        # 校验关键字段
        if [ -z "$act_name" ] || [ -z "$script_path" ]; then
            warn "跳过无效行（行号${line_num}）：活动名/脚本路径为空"
            continue
        fi

        # 存储基础信息（仅存储原始值，CPM参数后续会重新计算）
        ACT_INFO["${act_name}_SCRIPT_PATH"]="$script_path"
        ACT_INFO["${act_name}_SCRIPT_ARGS"]="$script_args"
        ACT_INFO["${act_name}_PREDS"]="$preds"
        ACT_INFO["${act_name}_SUCC"]="$succ"
        ACT_INFO["${act_name}_STATUS"]="PENDING"  # 初始状态：待执行
        # 临时存储原始CPM值（后续会被清空并重新计算）
        ACT_INFO["${act_name}_DURATION"]="$shili"
        ACT_INFO["${act_name}_ES"]="$ES"
        ACT_INFO["${act_name}_EF"]="$EF"
        ACT_INFO["${act_name}_LF"]="$LF"
        ACT_INFO["${act_name}_LS"]="$LS"
        
        ACT_LIST+=("$act_name")
        debug "成功解析活动：${act_name}（已加入ACT_LIST，当前ACT_LIST数量：${#ACT_LIST[@]}）"
    done < "$schedule_file"

    # 输出当前解析到的活动列表（调试）
    debug "解析进度文件后，ACT_LIST内容：${ACT_LIST[*]}"
    debug "解析进度文件后，ACT_LIST数量：${#ACT_LIST[@]}"

    # 第二步：从配置文件读取执行类型（EXEC_TYPE）
    debug "===== 开始解析配置文件 ${config_file} ====="
    local current_act=""
    # 解析配置文件，提取每个活动的EXEC_TYPE
    while IFS= read -r line; do
        debug "配置文件行（原始）：${line}"
        # 跳过注释行和空行
        if echo "$line" | grep -q '^#' || [ -z "$line" ]; then
            debug "跳过配置文件行：注释/空行"
            continue
        fi

        # 匹配 ACT_NAME=xxx 行
        if echo "$line" | grep -q '^ACT_NAME='; then
            current_act=$(echo "$line" | cut -d'=' -f2)
            debug "匹配到ACT_NAME：${current_act}"
        fi
        # 匹配 EXEC_TYPE=xxx 行
        if echo "$line" | grep -q '^EXEC_TYPE='; then
            exec_type=$(echo "$line" | cut -d'=' -f2)
            debug "匹配到EXEC_TYPE：${exec_type}（对应活动：${current_act}）"
            if [ -n "$current_act" ]; then
                ACT_INFO["${current_act}_EXEC_TYPE"]="$exec_type"
                debug "已存储 ${current_act}_EXEC_TYPE = ${exec_type}"
            fi
        fi
    done < "$config_file"
    debug "===== 配置文件解析结束 ====="

    # 验证所有活动的执行类型是否存在
    debug "开始验证所有活动的EXEC_TYPE..."
    for act in "${ACT_LIST[@]}"; do
        debug "验证活动：${act}"
        if [ -z "${ACT_INFO["${act}_EXEC_TYPE"]}" ]; then
            error "活动 ${act} 未找到执行类型（EXEC_TYPE），配置文件异常"
        fi
        info "解析活动 ${act} 完成："
        info "  脚本路径：${ACT_INFO["${act}_SCRIPT_PATH"]}"
        info "  执行类型：${ACT_INFO["${act}_EXEC_TYPE"]}"
        info "  脚本参数/配置文件路径：${ACT_INFO["${act}_SCRIPT_ARGS"]}"
        info "  紧前活动：${ACT_INFO["${act}_PREDS"]:-无}"
    done

    info "项目 ${proj_name} 配置解析完成，共 ${#ACT_LIST[@]} 个活动"
    # 输出最终解析结果（调试）
    debug "最终解析结果："
    debug "  活动列表(ACT_LIST)：${ACT_LIST[*]}"
    debug "  活动数量：${#ACT_LIST[@]}"
    for act in "${ACT_LIST[@]}"; do
        debug "  ${act} - SCRIPT_PATH: ${ACT_INFO["${act}_SCRIPT_PATH"]}"
        debug "  ${act} - EXEC_TYPE: ${ACT_INFO["${act}_EXEC_TYPE"]}"
        debug "  ${act} - SCRIPT_ARGS: ${ACT_INFO["${act}_SCRIPT_ARGS"]}"
    done
}

# --------------------------
# 拓扑排序（按依赖关系确定执行顺序）
# 参数：无（使用全局 ACT_LIST 和 ACT_INFO）
# 返回值：数组 EXEC_ORDER：按执行顺序排列的活动名
# --------------------------
topological_sort() {
    declare -ga EXEC_ORDER
    # 临时数组：存储待处理的活动（无紧前活动或紧前活动已执行）
    local todo_list=()
    # 关联数组：存储每个活动的未完成紧前活动数
    declare -A pred_count

    debug "开始拓扑排序，原始活动列表：${ACT_LIST[*]}"

    # 初始化未完成紧前活动数
    for act in "${ACT_LIST[@]}"; do
        preds="${ACT_INFO["${act}_PREDS"]}"
        debug "活动 ${act} 紧前活动：${preds:-无}"
        if [ -z "$preds" ]; then
            pred_count["$act"]=0
            todo_list+=("$act")
            debug "活动 ${act} 无紧前活动，加入待执行列表"
        else
            # 统计紧前活动数量
            pred_num=$(echo "$preds" | tr ',' ' ' | wc -w)
            pred_count["$act"]=$pred_num
            debug "活动 ${act} 紧前活动数量：${pred_num}"
        fi
    done

    # 拓扑排序核心逻辑
    while [ ${#todo_list[@]} -gt 0 ]; do
        debug "当前待执行列表：${todo_list[*]}"
        # 取出第一个待执行活动
        current_act="${todo_list[0]}"
        todo_list=("${todo_list[@]:1}")  # 移除第一个元素
        EXEC_ORDER+=("$current_act")
        debug "将活动 ${current_act} 加入执行顺序，当前执行顺序：${EXEC_ORDER[*]}"

        # 获取当前活动的紧后活动
        succ_acts="${ACT_INFO["${current_act}_SUCC"]}"
        if [ -n "$succ_acts" ]; then
            debug "活动 ${current_act} 紧后活动：${succ_acts}"
            # 遍历所有紧后活动，减少其未完成紧前活动数
            for succ in $(echo "$succ_acts" | tr ',' ' '); do
                pred_count["$succ"]=$(( ${pred_count["$succ"]} - 1 ))
                debug "活动 ${succ} 未完成紧前活动数减1，当前值：${pred_count["$succ"]}"
                # 若未完成紧前活动数为0，加入待执行列表
                if [ ${pred_count["$succ"]} -eq 0 ]; then
                    todo_list+=("$succ")
                    debug "活动 ${succ} 未完成紧前活动数为0，加入待执行列表"
                fi
            done
        fi
    done

    # 验证是否所有活动都排序完成（避免循环依赖）
    if [ ${#EXEC_ORDER[@]} -ne ${#ACT_LIST[@]} ]; then
        error "项目存在循环依赖，无法完成拓扑排序！已排序活动数：${#EXEC_ORDER[@]}，总活动数：${#ACT_LIST[@]}"
    fi

    info "拓扑排序完成，执行顺序：${EXEC_ORDER[*]}"
    debug "最终执行顺序：${EXEC_ORDER[*]}"
}

# --------------------------
# 执行单个活动
# 参数1: 活动名
# 参数2: 项目名称
# 返回值：0=成功，1=失败
# --------------------------
execute_single_activity() {
    local act_name="$1"
    local proj_name="$2"
    local script_path="${ACT_INFO["${act_name}_SCRIPT_PATH"]}"
    local exec_type="${ACT_INFO["${act_name}_EXEC_TYPE"]}"
    local script_args="${ACT_INFO["${act_name}_SCRIPT_ARGS"]}"
    local start_time=$(date +'%Y-%m-%d %H:%M:%S')

    info "===== 开始执行活动 ${act_name}（${start_time}）====="
    info "执行类型：${exec_type}（A=参数执行/B=配置文件路径执行）"
    debug "活动 ${act_name} 执行参数："
    debug "  脚本路径：${script_path}"
    debug "  执行类型：${exec_type}"
    debug "  脚本参数/配置文件路径：${script_args}"

    # 检查脚本是否存在
    if [ ! -f "$script_path" ]; then
        # 保存失败状态
        save_exec_status "$proj_name" "$act_name" "FAILED"
        error "活动 ${act_name} 的脚本不存在：${script_path}"
    fi
    # 检查脚本是否可执行
    if [ ! -x "$script_path" ]; then
        warn "脚本 ${script_path} 无执行权限，尝试添加..."
        chmod +x "$script_path" || {
            save_exec_status "$proj_name" "$act_name" "FAILED"
            error "添加执行权限失败：${script_path}"
        }
    fi

    # 核心逻辑：A/B类型统一使用 script_args 作为参数
    local final_args="$script_args"
    if [ "$exec_type" = "B" ]; then
        # B类型：仅检查配置文件路径是否存在
        if [ ! -f "$final_args" ]; then
            save_exec_status "$proj_name" "$act_name" "FAILED"
            error "配置文件不存在：${final_args}"
        fi
        info "配置文件路径：${final_args}"
        debug "验证配置文件存在：${final_args}（存在）"
    fi
    
    # 统一执行逻辑：脚本路径 + 参数/配置文件路径
    info "执行命令：${script_path} ${final_args}"
    debug "最终执行命令：bash -c '${script_path} ${final_args}'"

    # 执行脚本（捕获执行结果）
    if bash -c "${script_path} ${final_args}" >> "$EXEC_LOG_FILE" 2>&1; then
        local end_time=$(date +'%Y-%m-%d %H:%M:%S')
        ACT_INFO["${act_name}_STATUS"]="SUCCESS"
        ACT_INFO["${act_name}_START_TIME"]="$start_time"
        ACT_INFO["${act_name}_END_TIME"]="$end_time"
        # 保存成功状态
        save_exec_status "$proj_name" "$act_name" "SUCCESS"
        info "===== 活动 ${act_name} 执行成功（结束时间：${end_time}）====="
        debug "活动 ${act_name} 执行成功，退出码：0"
        return 0
    else
        local end_time=$(date +'%Y-%m-%d %H:%M:%S')
        local exit_code=$?
        ACT_INFO["${act_name}_STATUS"]="FAILED"
        ACT_INFO["${act_name}_START_TIME"]="$start_time"
        ACT_INFO["${act_name}_END_TIME"]="$end_time"
        # 保存失败状态
        save_exec_status "$proj_name" "$act_name" "FAILED"
        error "===== 活动 ${act_name} 执行失败（结束时间：${end_time}，退出码：${exit_code}）====="
        debug "活动 ${act_name} 执行失败，退出码：${exit_code}"
        return 1
    fi
}

# --------------------------
# 输出执行汇总报告
# 参数：无（使用全局 ACT_INFO 和 EXEC_ORDER）
# --------------------------
output_exec_summary() {
    info "===== 项目执行汇总报告 ====="
    debug "开始生成执行汇总报告，执行顺序：${EXEC_ORDER[*]}"
    echo -e "\n==================== 执行汇总 ===================="
    echo "执行日志文件：${EXEC_LOG_FILE}"
    echo "----------------------------------------"
    echo "活动名 | 执行状态 | 开始时间 | 结束时间"
    echo "----------------------------------------"
    for act in "${EXEC_ORDER[@]}"; do
        local status="${ACT_INFO["${act}_STATUS"]}"
        local start="${ACT_INFO["${act}_START_TIME"]:-未执行}"
        local end="${ACT_INFO["${act}_END_TIME"]:-未执行}"
        debug "汇总活动 ${act}：状态=${status}，开始=${start}，结束=${end}"
        echo "${act} | ${status} | ${start} | ${end}"
    done
    echo "----------------------------------------"

    # 统计成功/失败数量
    local success_count=0
    local failed_count=0
    for act in "${EXEC_ORDER[@]}"; do
        if [ "${ACT_INFO["${act}_STATUS"]}" = "SUCCESS" ]; then
            success_count=$((success_count + 1))
        elif [ "${ACT_INFO["${act}_STATUS"]}" = "FAILED" ]; then
            failed_count=$((failed_count + 1))
        fi
    done

    echo "总计活动数：${#EXEC_ORDER[@]}"
    echo "成功数：${success_count}"
    echo "失败数：${failed_count}"
    echo "========================================\n"

    # 失败时退出脚本
    if [ $failed_count -gt 0 ]; then
        error "项目执行失败：共 ${failed_count} 个活动执行出错，详见日志：${EXEC_LOG_FILE}"
    fi
}

# --------------------------
# 主函数
# --------------------------
main() {
    init_paths
    info "===== NexusOrch 项目执行程序启动 ======"
    info "执行日志文件：${EXEC_LOG_FILE}"
    debug "环境变量信息："
    debug "  NexusOrchPwd: ${NexusOrchPwd}"
    debug "  BASE_DIR: ${BASE_DIR}"
    debug "  ETC_DIR: ${ETC_DIR}"
    debug "  LOG_DIR: ${LOG_DIR}"
    debug "  STATUS_DIR: ${STATUS_DIR}"

    # 输入项目名称
    local proj_name=""
    while :; do
        printf "请输入要执行的项目名称（如sdggzydzzz，输入b退出）："
        read proj_name
        debug "用户输入项目名称：${proj_name}"
        if [ -z "$proj_name" ]; then
            warn "项目名称不能为空，请重新输入"
        elif [ "$proj_name" = "b" ] || [ "$proj_name" = "B" ]; then
            info "用户选择退出程序"
            exit 0
        else
            break
        fi
    done

    # 解析项目配置
    parse_project_config "$proj_name"

    # 拓扑排序确定执行顺序
    topological_sort

    # 加载上次执行状态，检测失败活动
    load_exec_status "$proj_name"
    
    # 初始化状态文件（首次执行或无失败活动时）
    init_status_file "$proj_name"

    # 确定执行起始点
    local start_exec=1  # 1=开始执行，0=跳过
    if [ -n "$LAST_FAILED_ACT" ]; then
        info "将从上次失败的活动 ${LAST_FAILED_ACT} 开始执行"
    else
        info "未检测到失败活动，将从头执行所有活动"
    fi

    # 按顺序执行所有活动（断点续跑逻辑）
    info "===== 开始执行项目 ${proj_name}（共 ${#EXEC_ORDER[@]} 个活动）====="
    debug "准备执行活动列表：${EXEC_ORDER[*]}"
    for act in "${EXEC_ORDER[@]}"; do
        # 如果有上次失败的活动，先跳过前面的活动
        if [ -n "$LAST_FAILED_ACT" ] && [ $start_exec -eq 1 ] && [ "$act" != "$LAST_FAILED_ACT" ]; then
            info "跳过已执行/待执行活动：${act}（将从 ${LAST_FAILED_ACT} 开始）"
            continue
        fi
        # 找到失败活动，开始执行
        start_exec=0
        execute_single_activity "$act" "$proj_name" || exit 1  # 单个活动失败则终止
    done

    # 输出执行汇总
    output_exec_summary

    # 计算CPM参数并更新进度文件（使用修复后的逻辑）
    calculate_cpm_parameters
    update_schedule_file "$proj_name"

    # 项目执行成功，清理状态文件
    clean_status_file "$proj_name"

    info "===== 项目 ${proj_name} 执行完成！====="
    info "执行日志：${EXEC_LOG_FILE}"
    info "更新后的进度文件：${ETC_DIR}/project_schedule_${proj_name}/${proj_name}.txt"
}

# 启动程序
main "$@"
