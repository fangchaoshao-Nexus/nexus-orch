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

# 版本更新：V2.0 (2025-10-07 22:07) - 创建
# 版本更新：V2.0 (2025-10-08 0:43) - 修复

# 批量参数提取入口脚本（支持 .properties 和 .yml 格式）
# 用法: $0 [配置文件路径]

# 日志输出函数
log_message() {
    level=$1
    message=$2
    timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message"
}

# 检查环境
if [ -z "$NexusOrchPwd" ]; then
    log_message "ERROR" "未设置NexusOrchPwd环境变量"
    exit 1
fi

BASE_DIR="$NexusOrchPwd/NexusOrch"
config_file=${1:-"$BASE_DIR/etc/batch_extract_params.conf"}
log_file="$BASE_DIR/var/log/batch_extract.log"
extract_script="$BASE_DIR/tool/extract_params.sh"

# 检查核心脚本是否存在
if [ ! -f "$extract_script" ]; then
    log_message "ERROR" "核心提取脚本不存在: $extract_script"
    exit 1
fi

# 检查配置文件是否存在
if [ ! -f "$config_file" ]; then
    log_message "ERROR" "配置文件不存在: $config_file"
    exit 1
fi

# 确保日志目录存在
mkdir -p "$(dirname "$log_file")" || {
    log_message "ERROR" "无法创建日志目录: $(dirname "$log_file")"
    exit 1
}

# 预读输出目录并创建
first_output=$(awk '/^[^#]/ && NF>=4 {gsub(/^[[:space:]]+|[[:space:]]+$/, "", $3); print $3; exit}' "$config_file")
if [ -n "$first_output" ]; then
    mkdir -p "$first_output" || log_message "WARN" "无法创建输出目录: $first_output，后续可能失败"
fi

log_message "INFO" "开始批量参数提取任务，配置文件: $config_file"

# 创建配置文件备份
cp "$config_file" "$config_file.bak" || log_message "WARN" "无法创建配置文件备份，但将继续执行"

temp_config=$(mktemp)
line_num=0
success_count=0
fail_count=0
skip_count=0

# 逐行处理配置文件
while IFS='' read -r line || [ -n "$line" ]; do
    line_num=`expr $line_num + 1`
    original_line="$line"
    
    # 修剪首尾空格
    line=$(echo "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    
    # 跳过空行和已注释行
    if [ -z "$line" ] || echo "$line" | grep -q '^#'; then
        echo "$original_line" >> "$temp_config"
        skip_count=`expr $skip_count + 1`
        continue
    fi

    log_message "INFO" "开始处理第 $line_num 行: $line"
    
    # 解析参数
    param_file=$(mktemp)
    echo "$line" | awk '{
        in_quote = 0
        current = ""
        for (i=1; i<=length($0); i++) {
            c = substr($0, i, 1)
            if (c == "\047") {
                in_quote = 1 - in_quote
                continue
            }
            if (c == " " && in_quote == 0) {
                if (current != "") {
                    print current > "'"$param_file"'"
                    current = ""
                }
            } else {
                current = current c
            }
        }
        if (current != "") print current > "'"$param_file"'"
    }'

    param_count=$(wc -l < "$param_file")
    
    # 验证参数数量
    if [ $param_count -ne 4 ] && [ $param_count -ne 5 ]; then
        rm -f "$param_file"
        log_message "WARN" "第 $line_num 行参数数量不正确（需要4-5个参数），实际获取: $param_count 个，跳过此行"
        echo "$original_line" >> "$temp_config"
        fail_count=`expr $fail_count + 1`
        continue
    fi

    # 读取参数
    dir=$(sed -n '1p' "$param_file")
    ext=$(sed -n '2p' "$param_file")
    output_dir=$(sed -n '3p' "$param_file")
    prefix=$(sed -n '4p' "$param_file")
    regex=$(sed -n '5p' "$param_file")
    
    rm -f "$param_file"

    # 检查目录是否存在
    if [ ! -d "$dir" ]; then
        log_message "ERROR" "第 $line_num 行目标目录不存在: $dir，跳过处理"
        echo "$original_line" >> "$temp_config"
        fail_count=`expr $fail_count + 1`
        continue
    fi
    
    # 创建输出目录
    mkdir -p "$output_dir" || {
        log_message "ERROR" "第 $line_num 行无法创建输出目录: $output_dir，跳过处理"
        echo "$original_line" >> "$temp_config"
        fail_count=`expr $fail_count + 1`
        continue
    }

    # 执行提取脚本（增加文件格式参数）
    log_message "INFO" "执行命令: $extract_script \"$dir\" \"$ext\" \"$output_dir\" \"$prefix\" \"$regex\""
    extract_log=$(mktemp)
    
    # 根据文件格式执行不同的提取逻辑
    if [ -n "$regex" ]; then
        "$extract_script" "$dir" "$ext" "$output_dir" "$prefix" "$regex" > "$extract_log" 2>&1
    else
        "$extract_script" "$dir" "$ext" "$output_dir" "$prefix" > "$extract_log" 2>&1
    fi
    
    exit_code=$?
    
    # 处理执行结果
    if [ -s "$extract_log" ]; then
        log_message "DEBUG" "第 $line_num 行提取脚本输出: $(cat "$extract_log" | tr '\n' ';')"
    fi
    rm -f "$extract_log"

    if [ $exit_code -eq 0 ]; then
        output_files=$(find "$output_dir" -name "${prefix}-*${ext}.txt" 2>/dev/null | wc -l)
        if [ $output_files -eq 0 ]; then
            log_message "WARN" "第 $line_num 行执行成功，但未生成任何输出文件"
        else
            log_message "INFO" "第 $line_num 行执行成功，生成 $output_files 个输出文件"
        fi
        echo "#$original_line" >> "$temp_config"
        success_count=`expr $success_count + 1`
    else
        log_message "ERROR" "第 $line_num 行执行失败，退出码: $exit_code"
        echo "$original_line" >> "$temp_config"
        fail_count=`expr $fail_count + 1`
    fi
done < "$config_file"

# 替换原配置文件
mv "$temp_config" "$config_file" || {
    log_message "ERROR" "无法更新配置文件，临时文件保留在: $temp_config"
    exit 1
}

# 输出统计信息
log_message "INFO" "批量处理完成 - 总计: $line_num 行"
log_message "INFO" "成功执行: $success_count 行（已注释）"
log_message "INFO" "执行失败: $fail_count 行（未注释）"
log_message "INFO" "跳过处理: $skip_count 行"
log_message "INFO" "配置文件已更新: $config_file"
log_message "INFO" "配置文件备份: $config_file.bak"
log_message "INFO" "===== 批量参数提取脚本结束 ====="

exit 0
    
