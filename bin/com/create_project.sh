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

# 版本更新：V2.0 (2025-11-13 03:19) - 创建
# 版本更新：V2.0 (2026-01-03 01:43) - 修复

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
    TOOL_DIR="${BASE_DIR}/tool"
    BIN_COM_DIR="${BASE_DIR}/bin/com"
    LOG_FILE="${BASE_DIR}/var/log/create_project.log"

    if [ ! -d "$BASE_DIR" ]; then
        error "NexusOrch目录不存在：${BASE_DIR}（请确认NexusOrchPwd是否正确）"
    fi

    mkdir -p "$ETC_DIR" "$TOOL_DIR" "$(dirname "$LOG_FILE")"
    export BASE_DIR ETC_DIR TOOL_DIR BIN_COM_DIR LOG_FILE
}

# --------------------------
# 输出函数
# --------------------------
info() {
    local msg="[INFO] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$LOG_FILE"
}

warn() {
    local msg="[WARN] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$LOG_FILE"
}

error() {
    local msg="[ERROR] $(date +'%Y-%m-%d %H:%M:%S') $*"
    echo "${msg}"
    echo "${msg}" >> "$LOG_FILE"
    exit 1
}

# --------------------------
# 辅助函数：检查活动是否在列表中
# --------------------------
act_in_list() {
    local act="$1"
    shift
    local list="$*"
    if echo " $list " | grep -w " $act " >/dev/null; then
        return 0
    else
        return 1
    fi
}

# --------------------------
# 辅助函数：检查脚本是否存在
# --------------------------
check_script_exists() {
    local script_path="$1"
    if [ -f "$script_path" ]; then
        info "脚本已存在：${script_path}"
        return 0
    fi

    local find_result=$(find "$TOOL_DIR" "$BIN_COM_DIR" -name "$(basename "$script_path")" -type f 2>/dev/null)
    if [ -n "$find_result" ]; then
        warn "未找到指定路径的脚本，但在以下位置发现同名脚本："
        echo "$find_result"
        warn "建议确认脚本绝对路径是否正确"
    fi

    warn "脚本不存在：${script_path}"
    return 1
}

# --------------------------
# 辅助函数：创建空脚本
# --------------------------
create_empty_script() {
    local script_path="$1"
    mkdir -p "$(dirname "$script_path")"
    if touch "$script_path" && chmod 755 "$script_path"; then
        echo "#!/bin/sh" > "$script_path"
        echo "# 活动脚本：$(basename "$script_path" .sh)" >> "$script_path"
        info "已创建空脚本：${script_path}"
        return 0
    else
        error "创建空脚本失败：${script_path}（权限不足？）"
        return 1
    fi
}

# --------------------------
# 辅助函数：处理脚本执行方式（新增核心逻辑）
# 参数1: 脚本路径
# 参数2: 活动名称
# 参数3: 配置根目录（activity_config_xxx）
# 返回值：
#   script_exec_type: 全局变量，A=参数/B=配置文件
#   script_args: 全局变量，参数内容或配置文件路径
# --------------------------
handle_script_exec_mode() {
    local script_path="$1"
    local act_name="$2"
    local config_root_dir="$3"
    script_exec_type=""
    script_args=""

    # 选择执行方式
    while :; do
        printf "脚本执行方式？[A=参数执行/B=配置文件执行] "
        read script_exec_type

        case "$script_exec_type" in
            [aA])
                script_exec_type="A"
                # 输入脚本参数
                while :; do
                    printf "请输入${act_name}脚本的执行参数（多个参数用空格分隔）："
                    read script_args
                    if [ -z "$script_args" ]; then
                        warn "参数不能为空，请重新输入（无参数请输入空格）"
                    else
                        break
                    fi
                done
                info "已配置${act_name}脚本参数：${script_args}"
                break
                ;;
            [bB])
                script_exec_type="B"
                # 创建活动配置目录
                local act_config_dir="${config_root_dir}/${act_name}"
                mkdir -p "$act_config_dir"
                # 提取配置文件名（脚本名去掉.sh）
                local conf_filename=$(basename "$script_path" .sh)
                local conf_file_path="${act_config_dir}/${conf_filename}.conf"
                # 输入配置文件内容
                printf "请输入${act_name}脚本的配置文件内容（输入完成后按Ctrl+D结束）：\n"
                cat > "$conf_file_path"
                # 验证内容是否写入
                if [ -s "$conf_file_path" ]; then
                    info "已创建${act_name}配置文件：${conf_file_path}"
                    script_args="$conf_file_path"  # 脚本参数列记录配置文件路径
                else
                    warn "配置文件内容为空，已创建空配置文件：${conf_file_path}"
                    script_args="$conf_file_path"
                fi
                break
                ;;
            *)
                warn "无效输入，请输入 A 或 B"
                ;;
        esac
    done
}

# --------------------------
# 辅助函数：处理脚本配置
# --------------------------
handle_script_config() {
    local script_path="$1"
    local act_name="$2"
    local config_root_dir="$3"
    local user_choice=""

    check_script_exists "$script_path"
    local script_exist=$?

    if [ $script_exist -eq 0 ]; then
        # 脚本存在，处理执行方式（新增逻辑）
        handle_script_exec_mode "$script_path" "$act_name" "$config_root_dir"
        return 0
    fi

    # 脚本不存在，提示用户选择
    while :; do
        printf "是否立即创建空脚本？[y=创建/N=跳过/b=退到上一步] "
        read user_choice

        case "$user_choice" in
            [yY])
                create_empty_script "$script_path"
                # 创建后处理执行方式
                handle_script_exec_mode "$script_path" "$act_name" "$config_root_dir"
                return 0
                ;;
            [nN])
                warn "请手动创建脚本 ${script_path}，否则执行时会报错"
                # 未创建脚本也需配置执行方式（默认参数为空）
                script_exec_type="A"
                script_args=""
                warn "默认配置${act_name}脚本无执行参数"
                return 0
                ;;
            [bB])
                warn "用户选择退到上一步（脚本路径配置）"
                return 1
                ;;
            *)
                warn "无效输入，请输入 y/N/b"
                ;;
        esac
    done
}

# --------------------------
# 核心函数：创建单个项目（完整功能）
# --------------------------
create_project() {
    local proj_name="$1"
    local parent_schedule_dir="${2:-$ETC_DIR}"
    local parent_config_dir="${3:-$ETC_DIR}"

    # 路径定义
    local schedule_dir="${parent_schedule_dir}/project_schedule_${proj_name}"
    local schedule_file="${schedule_dir}/${proj_name}.txt"
    local config_dir="${parent_config_dir}/activity_config_${proj_name}"
    local config_file="${config_dir}/${proj_name}.conf"

    # 检查项目是否已存在
    local overwrite=""
    while :; do
        if [ -f "$schedule_file" ]; then
            warn "项目 ${proj_name} 已存在（进度文件：${schedule_file}）"
            printf "是否覆盖？[y=覆盖/N=取消/b=退到上一步] "
            read overwrite
        else
            break
        fi

        case "$overwrite" in
            [yY])
                info "用户选择覆盖项目 ${proj_name}"
                break
                ;;
            [nN])
                info "已取消创建项目 ${proj_name}"
                return 0
                ;;
            [bB])
                warn "用户选择退到上一步（项目名称配置）"
                return 1
                ;;
            *)
                warn "无效输入，请输入 y/N/b"
                ;;
        esac
    done

    # 创建目录
    mkdir -p "$schedule_dir" "$config_dir"
    info "已创建项目目录：进度目录=${schedule_dir}，配置目录=${config_dir}"
    info "===== 开始创建项目：${proj_name} ====="

    # 临时文件存储活动数据（新增脚本执行类型、脚本参数字段）
    local act_temp_file=$(mktemp)
    local act_count=0

    # 输入活动数量
    while :; do
        printf "请输入活动数量（如3）："
        read act_count
        if echo "$act_count" | grep -q '^[1-9][0-9]*$'; then
            info "项目 ${proj_name} 活动数量：${act_count}"
            break
        else
            warn "活动数量必须为正整数，请重新输入"
        fi
    done

    # 循环配置每个活动
    local i=1
    while [ $i -le $act_count ]; do
        info "\n----- 配置活动 $i / $act_count -----"
        local act_name=""
        local script_path=""
        local preds=""
        local is_nested=""
        local nested_proj=""
        local nested_step_back=0
        local script_step_back=0
        local step_retry=0
        # 新增变量：脚本执行类型、脚本参数
        local script_exec_type=""
        local script_args=""

        # 步骤1：输入活动名称
        while :; do
            printf "活动名称（如A001）："
            read act_name
            if [ -z "$act_name" ]; then
                warn "活动名称不能为空，请重新输入"
            elif echo "$act_name" | grep -q '[| *'\''"\\;]'; then
                warn "活动名不能包含 | 空格 * ' \" \  ; 等特殊字符，请重新输入"
            else
                if grep -q "^${act_name}|" "$act_temp_file"; then
                    warn "活动名 ${act_name} 已存在，请输入新名称"
                else
                    break
                fi
            fi
        done

        # 步骤2：输入脚本绝对路径
        while :; do
            printf "请输入${act_name}对应的脚本绝对路径（如/dm/NexusOrch/bin/com/xxx.sh）："
            read script_path
            if [ -z "$script_path" ]; then
                warn "脚本绝对路径不能为空，请重新输入"
            elif [ "${script_path:0:1}" != "/" ]; then
                warn "请输入绝对路径（以/开头）"
            else
                break
            fi
        done

        # 步骤3：处理脚本配置（新增传递活动名、配置根目录）
        handle_script_config "$script_path" "$act_name" "$config_dir"
        script_step_back=$?
        if [ $script_step_back -eq 1 ]; then
            warn "退回到活动名称配置步骤"
            step_retry=1
            break
        fi

        # 步骤4：输入紧前活动
        printf "紧前活动（多个用逗号分隔，无则回车）："
        read preds
        if [ -n "$preds" ]; then
            local pred_list=$(echo "$preds" | tr ',' ' ')
            for p in $pred_list; do
                if ! grep -q "^${p}|" "$act_temp_file"; then
                    warn "警告：紧前活动 $p 未在已配置的活动列表中"
                fi
            done
        fi

        # 步骤5：处理嵌套项目
        local nested=""
        while :; do
            printf "是否为嵌套活动？[y=是/N=否/b=退到上一步] "
            read is_nested
            case "$is_nested" in
                [yY])
                    printf "请输入嵌套项目名称（如B）："
                    read nested_proj
                    if [ -z "$nested_proj" ]; then
                        warn "嵌套项目名称不能为空，请重新输入"
                        continue
                    fi
                    create_project "$nested_proj" "$schedule_dir" "$config_dir"
                    nested_step_back=$?
                    if [ $nested_step_back -eq 1 ]; then
                        warn "从嵌套项目退回到当前活动配置"
                        continue
                    fi
                    nested="$nested_proj"
                    break
                    ;;
                [nN])
                    nested=""
                    break
                    ;;
                [bB])
                    warn "用户选择退到活动名称配置"
                    nested_step_back=1
                    step_retry=1
                    break
                    ;;
                *)
                    warn "无效输入，请输入 y/N/b"
                    ;;
            esac
        done

        # 若需要重试当前活动，跳过保存
        if [ $step_retry -eq 1 ]; then
            continue
        fi

        # 保存活动数据到临时文件（新增脚本执行类型、脚本参数字段）
        echo "${act_name}|${script_path}|${script_exec_type}|${script_args}|${preds}|${nested}" >> "$act_temp_file"
        info "活动 ${act_name} 配置完成（脚本路径：${script_path}，执行方式：${script_exec_type}）"
        i=$((i + 1))
    done

    # --------------------------
    # 生成进度文件（新增脚本参数列）
    # --------------------------
    # 新表头：增加"脚本参数"列（第3列）
    echo "活动名|脚本路径|脚本参数|时历|紧前活动|ES|EF|LF|LS|紧后活动|嵌套项目路径" > "$schedule_file"
    info "已生成进度文件表头（含脚本参数列）：${schedule_file}"

    # 生成紧前→紧后映射
    local succ_temp_file=$(mktemp)
    while IFS='|' read -r act_name script_path script_exec_type script_args preds nested; do
        if [ -n "$preds" ]; then
            local pred_list=$(echo "$preds" | tr ',' ' ')
            for p in $pred_list; do
                echo "${p}|${act_name}" >> "$succ_temp_file"
            done
        fi
    done < "$act_temp_file"

    # 遍历所有活动写入进度文件（适配新列结构）
    while IFS='|' read -r act_name script_path script_exec_type script_args preds nested; do
        # 计算紧后活动
        local succ=$(grep "^${act_name}|" "$succ_temp_file" | cut -d'|' -f2 | tr '\n' ',' | sed 's/,$//')
        # 嵌套项目路径
        local nested_path=""
        if [ -n "$nested" ]; then
            nested_path="project_schedule_${nested}/${nested}.txt"
        fi
        # 新格式：活动名|脚本路径|脚本参数|时历|紧前活动|ES|EF|LF|LS|紧后活动|嵌套路径（11列）
        echo "${act_name}|${script_path}|${script_args}||${preds}|||||${succ}|${nested_path}" >> "$schedule_file"
        info "已写入活动 ${act_name} 到进度文件（脚本参数：${script_args}）"
    done < "$act_temp_file"

    # 清理临时文件
    rm -f "$succ_temp_file"

    # --------------------------
    # 生成配置文件（修正为脚本路径+参数/配置文件）
    # --------------------------
    > "$config_file"
    while IFS='|' read -r act_name script_path script_exec_type script_args preds nested; do
        echo "# 活动：${act_name}" >> "$config_file"
        echo "ACT_NAME=${act_name}" >> "$config_file"
        echo "SCRIPT_PATH=${script_path}" >> "$config_file"
        echo "EXEC_TYPE=${script_exec_type}" >> "$config_file"
        echo "# 执行参数/配置文件路径" >> "$config_file"
        echo "${script_path} ${script_args}" >> "$config_file"  # 核心修改：替换原仅活动名
        echo >> "$config_file"
    done < "$act_temp_file"
    rm -f "$act_temp_file"

    info "已生成进度文件内容：${schedule_file}"
    info "已生成配置文件（conf后缀）：${config_file}"
    info "===== 项目 ${proj_name} 创建完成 ====="
    return 0
}

# --------------------------
# 主函数
# --------------------------
main() {
    init_paths
    info "===== NexusOrch 项目创建引导程序启动（支持参数/配置文件执行）====="
    local main_proj=""
    while :; do
        printf "请输入项目名称（如A，输入b退出程序）："
        read main_proj
        if [ -z "$main_proj" ]; then
            warn "项目名称不能为空，请重新输入"
        elif [ "$main_proj" = "b" ] || [ "$main_proj" = "B" ]; then
            info "用户选择退出程序"
            exit 0
        else
            info "用户输入的主项目名称：${main_proj}"
            create_project "$main_proj"
            local proj_step_back=$?
            if [ $proj_step_back -ne 1 ]; then
                break
            fi
            warn "退回到项目名称输入步骤"
        fi
    done

    info "所有操作完成！可在以下目录查看生成的文件："
    info "  进度文件目录：${ETC_DIR}/project_schedule_${main_proj}（含脚本参数列）"
    info "  配置文件目录：${ETC_DIR}/activity_config_${main_proj}（后缀为conf，含脚本路径+参数）"
    info "===== NexusOrch 项目创建引导程序结束 ====="
}

# 启动程序
main "$@"
