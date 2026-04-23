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
# 版本更新：V2.0 (2026-01-03 02:55 ) - 修复
# 版本更新：V2.0 (2026-01-XX XX:XX) - 新增支持输出目录参数，支持目录创建

# 递归加密目录下不以.enc结尾的文件
# 参数1: 要加密的源目录路径
# 参数2: 加密文件的输出目录路径（可选）
recursive_encrypt() {
    local src_dir="$1"
    local dest_dir="$2"
    
    # 检查源目录是否存在
    if [ ! -d "$src_dir" ]; then
        echo "错误: 源目录 '$src_dir' 不存在"
        return 1
    fi

    # 如果未指定输出目录，使用源目录作为输出目录
    if [ -z "$dest_dir" ]; then
        dest_dir="$src_dir"
    fi

    # 创建输出目录（如果不存在）
    if [ ! -d "$dest_dir" ]; then
        echo "创建输出目录: $dest_dir"
        mkdir -p "$dest_dir"
        if [ $? -ne 0 ]; then
            echo "错误: 无法创建输出目录 '$dest_dir'"
            return 1
        fi
    fi
    
    # 读取密钥和IV
    local key=$(</dm/NexusOrch/Key/RK_AES_32.txt)
    local iv=$(</dm/NexusOrch/Key/IV.txt)
    
    # 检查密钥和IV是否有效
    if [ -z "$key" ] || [ -z "$iv" ]; then
        echo "错误: 密钥或IV文件为空"
        return 1
    fi
    
    # 遍历目录中的所有文件和子目录
    for item in "$src_dir"/*; do
        # 检查文件/目录是否存在
        if [ ! -e "$item" ]; then
            continue
        fi
        
        # 获取当前项的相对路径（相对于源目录）
        local rel_path="${item#$src_dir/}"
        
        # 如果是目录，则递归处理
        if [ -d "$item" ]; then
            # 构建目标目录路径
            local target_subdir="$dest_dir/$rel_path"
            # 创建子目录（如果不存在）
            mkdir -p "$target_subdir" >/dev/null 2>&1
            # 递归加密子目录
            recursive_encrypt "$item" "$target_subdir"
        # 如果是文件且不以.enc结尾，则加密
        elif [ -f "$item" ] && [[ ! "$item" =~ \.enc$ ]]; then
            # 构建加密文件的目标路径
            local encrypted_file="$dest_dir/${rel_path}.enc"
            
            echo "正在加密: $item -> $encrypted_file"
            /usr/local/bin/openssl enc -aes-256-cbc -in "$item" -out "$encrypted_file" -K "$key" -iv "$iv" -pbkdf2
            
            if [ $? -ne 0 ]; then
                echo "错误: 加密文件 '$item' 失败"
            else
                echo "成功加密: $item"
            fi
        fi
    done
    
    return 0
}

# 主函数
main() {
    # 检查命令行参数（至少1个，最多2个）
    if [ $# -lt 1 ] || [ $# -gt 2 ]; then
        echo "用法: $0 <源目录路径> [输出目录路径]"
        echo "示例1: $0 /dm/tongji/sdggzydzzz$(date +%Y-%m-%d)"
        echo "示例2: $0 /dm/tongji/sdggzydzzz$(date +%Y-%m-%d) /dm/tongji/sdggzydzzz$(date +%Y-%m-%d)_enc"
        exit 1
    fi
    
    local src_dir="$1"
    local dest_dir="$2"
    
    # 调用递归加密函数
    recursive_encrypt "$src_dir" "$dest_dir"
    
    if [ $? -eq 0 ]; then
        echo "所有文件加密完成!"
        return 0
    else
        echo "加密过程中出现错误"
        exit 1
    fi
}

# 执行主函数
main "$@"

# 检查执行结果
if [ $? -eq 0 ]; then
    echo "${0}执行成功!"
    exit 0
else
    echo "${0}执行失败!"
    exit 1
fi
