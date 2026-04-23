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

# 版本更新：V2.0 (2025-07-03 01:45) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 按日期分割nohup.out日志文件的函数
split_logs_by_date() {
    local input_file="${1:-nohup.out}"
    local output_prefix="${2:-seal-cv}"
    local temp_dir=$(mktemp -d)
    
    echo "开始分割日志文件: $input_file"
    
    # 检查输入文件是否存在
    if [ ! -f "$input_file" ]; then
        echo "错误: 文件 $input_file 不存在!"
        rm -rf "$temp_dir"
        return 1
    fi
    
    # 使用awk按日期分割日志
    awk -v temp_dir="$temp_dir" -v prefix="$output_prefix" '
    {
        # 尝试从行中提取YYYY-MM-DD格式的日期
        if (match($0, /[0-9]{4}-[0-9]{2}-[0-9]{2}/)) {
            current_date=substr($0, RSTART, RLENGTH)
        }
        
        # 如果找到了日期，将行写入对应的临时文件
        if (current_date != "") {
            print > (temp_dir "/" prefix "-" current_date ".log.tmp")
        }
    }' "$input_file"
    
    # 检查是否找到任何日期
    if [ -z "$(ls "$temp_dir"/*.tmp 2>/dev/null)" ]; then
        echo "警告: 在日志文件中未找到任何日期格式的行"
        rm -rf "$temp_dir"
        return 1
    fi
    
    # 移动临时文件到当前目录并重命名
    for temp_file in "$temp_dir"/*.tmp; do
        final_file=$(basename "$temp_file" .tmp)
        mv "$temp_file" "$final_file"
        echo "创建日志文件: $final_file"
    done
    
    # 清理临时目录
    rm -rf "$temp_dir"
    
    echo "日志分割完成!"
    return 0
}

# 显示帮助信息
show_help() {
    echo "按日期分割日志文件脚本"
    echo "用法: $0 [选项] [输入文件] [输出前缀]"
    echo "选项:"
    echo "  -h, --help        显示此帮助信息并退出"
    echo "  -i, --input FILE  指定输入日志文件 (默认: nohup.out)"
    echo "  -p, --prefix NAME 指定输出文件前缀 (默认: seal-cv)"
    echo "示例:"
    echo "  $0                     处理当前目录下的nohup.out文件"
    echo "  $0 /path/to/log.out    处理指定的日志文件"
    echo "  $0 -p myapp            使用myapp作为输出文件前缀"
    echo "  $0 --input app.log -p app 处理app.log并使用app作为前缀"
    exit 0
}

# 主函数，用于调用分割函数并处理参数
main() {
    local input_file="nohup.out"
    local output_prefix="seal-cv"
    
    # 处理命令行选项
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                ;;
            -i|--input)
                input_file="$2"
                shift 2
                ;;
            -p|--prefix)
                output_prefix="$2"
                shift 2
                ;;
            *)
                # 处理位置参数
                if [[ -z "$input_file" || "$input_file" == "nohup.out" ]]; then
                    input_file="$1"
                elif [[ -z "$output_prefix" || "$output_prefix" == "seal-cv" ]]; then
                    output_prefix="$1"
                else
                    echo "错误: 未知参数 '$1'"
                    show_help
                fi
                shift
                ;;
        esac
    done
    
    # 调用分割函数
    split_logs_by_date "$input_file" "$output_prefix"
    
    # 返回分割函数的退出状态
    return $?
}

# 如果脚本直接运行，则调用主函数
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
    # 检查传输结果
    if [ $? -eq 0 ]; then
        echo "执行成功!"
        exit 0
    else
        echo "执行失败!"
        exit 1
    fi
fi
