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
# 版本更新：V2.0 (2025-11-21 01-51) - 修复

# 显示帮助信息
show_help() {
    echo "用法: $0 <目录路径>"
    echo "删除指定目录下所有不以.enc结尾的文件"
    echo "示例：$0 /home/app/Applicatio_Log/CA-8080"
    exit 0
}

# 删除指定目录下所有不以.enc结尾的文件
# 参数: $1 - 目标目录路径
delete_non_enc_files() {
    local target_dir="$1"
    
    # 检查目录是否存在
    if [ ! -d "$target_dir" ]; then
        echo "错误: 目录 '$target_dir' 不存在"
        return 1
    fi
    
    # 遍历目录中的所有文件和子目录
    for item in "$target_dir"/*; do
        # 检查文件是否存在
        if [ ! -e "$item" ]; then
            continue
        fi
        
        # 如果是目录，则递归处理
        if [ -d "$item" ]; then
            delete_non_enc_files "$item"
        # 如果是文件且不以.enc结尾，则删除
        elif [ -f "$item" ] && [[ ! "$item" =~ \.enc$ ]]; then
            echo "删除: $item"
            rm -f "$item"
            
            if [ $? -ne 0 ]; then
                echo "错误: 删除文件 '$item' 失败"
            fi
        fi
    done
    
    return 0
}

# 主函数
main() {
    # 检查是否有参数
    if [ $# -eq 0 ]; then
        echo "错误: 缺少目录路径参数"
        show_help
    fi
    
    # 处理帮助选项
    case "$1" in
        -h|--help)
            show_help
            ;;
        *)
            # 检查参数是否为目录
            if [ ! -d "$1" ]; then
                echo "错误: '$1' 不是有效的目录路径"
                show_help
            fi
            ;;
    esac
    
    local target_dir="$1"
    
    # 确认操作
   # read -p "警告: 将删除 '$target_dir' 目录下所有不以.enc结尾的文件。确定继续? (y/n): " confirm
    #if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    #    echo "操作已取消"
    #    exit 0
    #fi
    
    # 调用删除函数
    delete_non_enc_files "$target_dir"
    
    if [ $? -eq 0 ]; then
        echo "删除操作完成!"
    else
        echo "删除过程中出现错误"
        exit 1
    fi
}

# 执行主函数
main "$@"

exit 0
