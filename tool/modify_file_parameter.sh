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

# 版本更新：V2.0 (2025-10-08 00:43) - 创建
# 版本更新：V2.0 (2025-11-12 18:25) - 修复
# 版本更新：V2.0 (2025-11-21 01:51) - 修复
# 版本更新：V2.0 (2025-01-03 01:50) - 修复
# 版本更新：V2.0 (2025-01-03 02:44) - 修复

# =====================【核心修改1：日志路径依赖环境变量$NexusOrchPwd】=====================
# 配置日志文件路径（可根据需要修改，日志路径依赖环境变量 NexusOrchPwd，不可直接修改BASE_DIR）
BASE_DIR="$NexusOrchPwd/NexusOrch"
LOG_FILE="$BASE_DIR/var/log/modify_file_parameter.log"

# 显示帮助信息（整合两种查找模式说明，全中文详细提示，同步更新日志路径说明）
show_help() {
    cat << EOF
用途: $0 [选项] <文件路径> <查找内容> <替换内容>

功能: 修改指定文件中符合条件的行，支持两种查找模式：
      1. 正则表达式模式（如"auth[ ]+required[ ]+pam_tally2.so[ ]+"）
      2. 简单参数名模式（如"PASS_MAX_DAYS"，自动匹配参数名开头的行）
      仅修改非注释行（不以#开头），支持处理含空格/特殊字符的字符串，
      输出修改详情并记录日志，自动生成.bak备份文件。

选项:
    -h, --help    显示此帮助并退出

参数要求:
    <文件路径>    目标文件的完整路径（必须存在、是文件且可读写）
    <查找内容>    正则表达式（需用单引号包裹）或简单参数名（无需引号）
    <替换内容>    替换后的字符串（含特殊字符请用引号包裹，不能为空）

日志位置:
    操作日志会保存到: $LOG_FILE  (依赖环境变量 NexusOrchPwd = $NexusOrchPwd)

示例用法:
    1. 正则匹配PAM配置行（非注释行）：
       $0 /etc/pam.d/system-auth 'auth[ ]+required[ ]+pam_tally2.so[ ]+' 'auth        required      pam_tally2.so    deny=5    unlock_time=1800'
    2. 参数名匹配login.defs（自动匹配参数名开头的行）：
       $0 /etc/login.defs "PASS_MAX_DAYS" "PASS_MAX_DAYS   90"
    3. 处理含特殊字符的配置：
       $0 "/app/conf/logging.properties" "log.pattern = %d{yyyy-MM-dd}" "log.pattern = %d{yyyy/MM/dd HH:mm:ss}"

注意事项:
    1. 正则表达式需用单引号包裹，避免Shell解析特殊字符（如[、]、+、$）
    2. 含空格/特殊字符的字符串（如{、}、/）必须用引号包裹
    3. 脚本会生成 .bak 备份文件，如需自动删除可取消对应注释
    4. 仅修改非注释行（不以#开头），避免误改注释内容
    5. 确保对目标文件有读写权限（可执行 chmod +w 赋予权限）
    6. 脚本运行前必须定义环境变量 NexusOrchPwd，否则会执行失败
EOF
}

# 日志记录函数（中文提示，同时输出到控制台和日志文件，保留自动创建日志目录）
log_message() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    local level="$1"
    local message="$2"
    
    # 确保日志目录存在，不存在则自动创建（无需手动mkdir）
    local log_dir=$(dirname "$LOG_FILE")
    [ ! -d "$log_dir" ] && mkdir -p "$log_dir"
    
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# =====================【核心修改2：新增 环境变量NexusOrchPwd 合法性校验】=====================
# 校验环境变量是否已定义，必须前置校验，防止路径异常
check_env_var() {
    if [ -z "$NexusOrchPwd" ]; then
        error_msg="错误：环境变量 NexusOrchPwd 未定义或为空！请先执行 export NexusOrchPwd=你的目录 再运行脚本。"
        echo -e "\033[31m$error_msg\033[0m"
        # 日志目录不存在时，直接控制台输出，不写日志
        [ -d "$(dirname "$LOG_FILE")" ] && log_message "FATAL" "$error_msg"
        exit 1
    fi
}

# 入参校验函数（整合细致校验逻辑，全中文错误提示，保留所有校验规则）
validate_parameters() {
    local file_path="$1"
    local search_str="$2"
    local replace_str="$3"

    # 检查文件路径非空
    if [ -z "$file_path" ]; then
        error_msg="错误：文件路径参数不能为空！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    # 检查文件存在
    if [ ! -e "$file_path" ]; then
        error_msg="错误：路径 '$file_path' 不存在！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    # 检查是文件而非目录
    if [ ! -f "$file_path" ]; then
        error_msg="错误：'$file_path' 是目录，不是文件！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    # 检查文件可读
    if [ ! -r "$file_path" ]; then
        error_msg="错误：文件 '$file_path' 不可读，请检查权限！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    # 检查文件可写
    if [ ! -w "$file_path" ]; then
        error_msg="错误：文件 '$file_path' 不可写，请执行 chmod +w 赋予权限！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    # 检查查找内容非空
    if [ -z "$search_str" ]; then
        error_msg="错误：查找内容不能为空！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    # 检查替换内容非空
    if [ -z "$replace_str" ]; then
        error_msg="错误：替换内容不能为空！"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi

    return 0  # 校验通过
}

# 转义grep特殊字符（处理正则冲突，支持复杂字符串）
escape_grep() {
    # 转义正则元字符：[]\.|$(){}?+*
    printf "%s" "$1" | sed 's/[][\.|$(){}?+*]/\\&/g'
}

# 转义sed特殊字符（处理分隔符冲突，使用#作为分隔符）
escape_sed() {
    # 转义/和&，避免与sed分隔符冲突
    printf "%s" "$1" | sed 's/[\/&]/\\&/g'
}

# 核心修改函数（整合两种查找模式，仅处理非注释行，保留备份，所有最优逻辑不变）
modify_file_parameter() {
    local file_path="$1"
    local search_str="$2"
    local replace_str="$3"

    # 入参校验
    if ! validate_parameters "$file_path" "$search_str" "$replace_str"; then
        return 1
    fi

    log_message "INFO" "开始执行文件参数修改操作"
    log_message "INFO" "目标文件: $file_path"
    log_message "INFO" "查找内容: '$search_str'"
    log_message "INFO" "替换内容: '$replace_str'"

    # 构建查找规则（区分正则模式和参数名模式）
    local grep_pattern
    if [[ "$search_str" =~ [\[\]\+\*\.\$\(\)\|] ]]; then
        # 正则模式：直接匹配非注释行中的正则
        grep_pattern="^[^#]*$(escape_grep "$search_str")"
    else
        # 参数名模式：匹配以参数名开头（允许前导空白和等号/空格分隔）
        grep_pattern="^[^#]*[[:space:]]*$(escape_grep "$search_str")[[:space:]=]"
    fi

    # 查找非注释行中符合条件的行（带行号）
    local original_lines=$(grep -nE -- "$grep_pattern" "$file_path" | grep -v '^[[:space:]]*$')
    local change_count=$(echo "$original_lines" | wc -l | tr -d ' ')

    if [ "$change_count" -eq 0 ]; then
        info_msg="未找到匹配 '$search_str' 的非注释行，无需修改。"
        echo "$info_msg"
        log_message "INFO" "$info_msg"
        return 0
    fi

    # 展示待修改内容
    echo "发现 $change_count 处需要修改的配置行："
    echo "----------------------------------------"
    echo "$original_lines" | while IFS= read -r line; do
        if [ -n "$line" ]; then
            echo "行号 ${line%:*}: 原始内容 -> '${line#*:}'"
            log_message "INFO" "发现待修改行 - 行号 ${line%:*}: '${line#*:}'"
        fi
    done
    echo "----------------------------------------"

    # 构建sed替换规则（仅处理非注释行，保留行前空白）
    local sed_search
    local sed_replace
    if [[ "$search_str" =~ [\[\]\+\*\.\$\(\)\|] ]]; then
        # 正则模式：替换匹配部分（保留行前非注释内容）
        sed_search="(^[^#]*)$(escape_sed "$search_str")"
        sed_replace="\1$(escape_sed "$replace_str")"
    else
        # 参数名模式：替换整行参数（保留行前空白，适合配置文件参数修改）
        sed_search="(^[^#]*[[:space:]]*)$(escape_sed "$search_str")[[:space:]]*=?.*"
        sed_replace="\1$(escape_sed "$replace_str")"
    fi

    # 执行替换（生成.bak备份，仅处理非注释行）
    log_message "INFO" "开始替换操作，共 $change_count 处需要修改。"
    sed -i.bak -E "/^#/!s#$sed_search#$sed_replace#g" "$file_path"

    # 检查替换结果
    if [ $? -eq 0 ] && grep -qE -- "$(escape_grep "$replace_str")" "$file_path"; then
        success_msg="修改完成！共修改 $change_count 处配置行。"
        echo "$success_msg"
        log_message "INFO" "$success_msg"
        
        echo "修改详情："
        echo "----------------------------------------"
        echo "$original_lines" | while IFS= read -r line; do
            if [ -n "$line" ]; then
                echo "行号 ${line%:*}："
                echo "  修改前: '${line#*:}' "
                echo "  修改后: '$(grep -n "^" "$file_path" | grep "^${line%:*}:" | cut -d: -f2-)' "
                echo "----------------------------------------"
                log_message "INFO" "行号 ${line%:*} 修改完成 - 前: '${line#*:}' 后: '$(grep -n "^" "$file_path" | grep "^${line%:*}:" | cut -d: -f2-)'"
            fi
        done
        
        # 如需自动删除备份，取消以下注释：
        # rm -f "${file_path}.bak"
        # log_message "INFO" "已删除备份文件: ${file_path}.bak"
        
        log_message "INFO" "文件参数修改操作完成。"
        return 0
    else
        error_msg="替换失败！文件中未找到预期的替换内容 '$replace_str'。"
        echo "$error_msg"
        log_message "ERROR" "$error_msg"
        return 1
    fi
}

# 主程序入口
# =====================【核心修改3：优先执行环境变量校验】=====================
check_env_var

if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_help
    exit 0
fi

if [ $# -ne 3 ]; then
    error_msg="错误：参数数量不对！需要3个参数（文件路径、查找内容、替换内容）。"
    echo "$error_msg"
    echo "请运行 '$0 -h' 查看正确用法。"
    log_message "ERROR" "$error_msg"
    exit 1
fi

modify_file_parameter "$1" "$2" "$3"
exit $?
