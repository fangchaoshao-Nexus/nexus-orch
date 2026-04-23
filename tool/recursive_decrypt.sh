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
# 版本更新：V2.0 (2025-01-03 02:55) - 修复

# 递归解密目录下以.enc结尾的文件
# 参数: $1 - 要解密的目录路径
recursive_decrypt() {
    local dir_path="$1"
    
    # 检查目录是否存在
    if [ ! -d "$dir_path" ]; then
        echo "错误: 目录 '$dir_path' 不存在"
        return 1
    fi
    
    # 读取密钥和IV
    local key=$(</home/app/NexusOrch/Key/RK_AES_32.txt)
    local iv=$(</home/app/NexusOrch/Key/IV.txt)
    
    # 检查密钥和IV是否有效
    if [ -z "$key" ] || [ -z "$iv" ]; then
        echo "错误: 密钥或IV文件为空"
        return 1
    fi
    
    # 遍历目录中的所有文件和子目录
    for item in "$dir_path"/*; do
        # 检查文件是否存在
        if [ ! -e "$item" ]; then
            continue
        fi
        
        # 如果是目录，则递归处理
        if [ -d "$item" ]; then
            recursive_decrypt "$item"
        # 如果是文件且以.enc结尾，则解密
        elif [ -f "$item" ] && [[ "$item" =~ \.enc$ ]]; then
            # 移除.enc后缀
            local decrypted_file="${item%.enc}"
            
            echo "正在解密: $item -> $decrypted_file"
            /usr/local/bin/openssl enc -d -aes-256-cbc -in "$item" -out "$decrypted_file" -K "$key" -iv "$iv" -pbkdf2
            
            if [ $? -ne 0 ]; then
                echo "错误: 解密文件 '$item' 失败"
            else
                echo "成功解密: $item"
            fi
        fi
    done
    
    return 0
}

# 主函数
main() {
    # 检查命令行参数
    if [ $# -ne 1 ]; then
        echo "用法: $0 <目录路径>"
        exit 1
    fi
    
    local target_dir="$1"
    
    # 调用递归解密函数
    recursive_decrypt "$target_dir"
    
    if [ $? -eq 0 ]; then
        echo "所有文件解密完成!"
	return 0
    else
        echo "解密过程中出现错误"
        exit 1
    fi
}

# 执行主函数
main "$@"
# 检查传输结果
if [ $? -eq 0 ]; then
    echo "${0}执行成功!"
    exit 0
else
    echo "${0}执行失败!"
    exit 1
fi

