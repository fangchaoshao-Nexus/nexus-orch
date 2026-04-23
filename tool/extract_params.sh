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
# 版本更新：V2.0 (2025-10-08 00:43) - 修复
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 核心参数提取脚本（支持 .properties 和 .yml 格式）
# 参数: 目录 文件扩展名 输出目录 前缀 [正则表达式]

# 检查参数
if [ $# -lt 4 ]; then
    echo "用法: $0 目录 文件扩展名 输出目录 前缀 [正则表达式]"
    exit 1
fi

dir="$1"
ext="$2"
output_dir="$3"
prefix="$4"
regex="${5:-'url|driver|username|password|http|https|([0-9]+\.){3}[0-9]+(:[0-9]{1,5})?|/[a-zA-Z0-9_./-]+'}"

# 日志输出函数
log_message() {
    level=$1
    message=$2
    timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message"
}

log_message "INFO" "提取参数开始 - 目录: $dir, 格式: $ext"
log_message "INFO" "使用正则: $regex"
log_message "INFO" "输出目录: $output_dir, 前缀: $prefix"

# 查找目标文件
files=$(find "$dir" -type f -name "*$ext" 2>/dev/null)
file_count=$(echo "$files" | wc -l | tr -d ' ')

if [ "$file_count" -eq 0 ]; then
    log_message "WARN" "未找到任何 '$ext' 格式的文件，无法提取参数"
    exit 0
fi

log_message "INFO" "在目录 '$dir' 中找到 $file_count 个 '$ext' 格式的文件"

total_params=0

# 处理每个文件
echo "$files" | while read -r file; do
    if [ -z "$file" ]; then
        continue
    fi

    filename=$(basename "$file")
    log_message "DEBUG" "处理文件: $file (大小: $(du -h "$file" | cut -f1))"
    
    # 根据文件格式选择解析方法
    if [ "$ext" = ".properties" ]; then
        # 处理 .properties 文件 (key=value 格式)
        content=$(grep -E "^[a-zA-Z0-9_.-]+[[:space:]]*=.*" "$file" | sed -e 's/[[:space:]]*=[[:space:]]*/=/' -e 's/[[:space:]]*$//')
        format_lines=$(echo "$content" | wc -l | tr -d ' ')
        match_lines=$(echo "$content" | grep -E -i "$regex" | wc -l | tr -d ' ')
        results=$(echo "$content" | grep -E -i "$regex")
        
    elif [ "$ext" = ".yml" ] || [ "$ext" = ".yaml" ]; then
        # 处理 YAML 文件 (key: value 格式，忽略注释和空行)
        # 排除列表项(-开头)和嵌套结构，只提取顶层键值对
        content=$(sed -e '/^#/d' -e '/^[[:space:]]*$/d' -e '/^[[:space:]]*-/d' "$file" | grep -E '^[a-zA-Z0-9_.-]+[[:space:]]*:')
        # 标准化格式 (去除冒号前后空格)
        content=$(echo "$content" | sed -e 's/[[:space:]]*:[[:space:]]*/:/' -e 's/[[:space:]]*$//')
        format_lines=$(echo "$content" | wc -l | tr -d ' ')
        match_lines=$(echo "$content" | grep -E -i "$regex" | wc -l | tr -d ' ')
        results=$(echo "$content" | grep -E -i "$regex")
        
    else
        log_message "WARN" "不支持的文件格式: $ext，跳过文件"
        continue
    fi

    log_message "DEBUG" "文件 '$filename' 中符合格式的行: $format_lines 行"
    log_message "DEBUG" "文件 '$filename' 中匹配正则的行: $match_lines 行"

    if [ "$match_lines" -eq 0 ]; then
        log_message "INFO" "文件 '$filename' 未提取到符合条件的参数（格式行: $format_lines, 匹配正则行: $match_lines）"
        continue
    fi

    # 保存提取结果
    output_file="${output_dir}/${prefix}-${filename}.txt"
    echo "$results" | while read -r line; do
        echo "${file}|${line}" >> "$output_file"
    done

    log_message "INFO" "文件 '$filename' 处理完成，提取参数: $match_lines 个 -> 保存到: $output_file"
    total_params=$((total_params + match_lines))
done

log_message "INFO" "提取完成 - 处理文件数: $file_count 个, 总参数: $total_params 个"
exit 0
    
