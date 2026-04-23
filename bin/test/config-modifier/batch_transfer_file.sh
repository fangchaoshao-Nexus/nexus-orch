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

# 版本更新：V2.0 (2025-11-13 02:41) - 创建

# 配置基础路径和日志
BASE_DIR="${NexusOrchPwd:-/dzzz/NexusOrch}"
LOG_DIR="$BASE_DIR/var/log"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/batch_transfer_file.log"

# 日志记录函数 - 自动屏蔽密码
log_message() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    # 替换密码为***
    local masked_msg=$(echo "$1" | sed -E 's/(password:|密码:|pwd=)[[:space:]]*[^[:space:]]+/\1*** /g')
    echo "[$timestamp] $masked_msg" | tee -a "$LOG_FILE"
}

# 密码屏蔽辅助函数
mask_password() {
    # 假设密码是第5个字段，替换为***
    echo "$1" | awk '{if(NF>=5) $5="***";}1'
}

# 单个文件传输核心函数
transfer_single_file() {
    local line="$1"
    # 配置格式：源文件 目标用户 目标IP 目标端口 密码 [目标路径]
    local source_file=$(echo "$line" | awk '{print $1}')
    local remote_user=$(echo "$line" | awk '{print $2}')
    local remote_ip=$(echo "$line" | awk '{print $3}')
    local remote_port=$(echo "$line" | awk '{print $4}')
    local password=$(echo "$line" | awk '{print $5}')
    local dest_dir=$(echo "$line" | awk '{print $6}')
    dest_dir="${dest_dir:-$(dirname "$source_file")}"

    # 参数校验
    if [ -z "$source_file" ] || [ ! -f "$source_file" ]; then
        log_message "ERROR: 源文件不存在 - $source_file"
        return 1
    fi
    if [ -z "$remote_user" ] || [ -z "$remote_ip" ] || [ -z "$remote_port" ] || [ -z "$password" ]; then
        log_message "ERROR: 配置参数不完整 - $(mask_password "$line")"
        return 1
    fi

    # 确保目标路径以/结尾
    if [[ "$dest_dir" != */ ]]; then
        dest_dir="$dest_dir/"
    fi

    # 创建临时expect脚本
    local expect_script="$BASE_DIR/tmp/transfer_$(date +%s).exp"
    cat > "$expect_script" << EOF
#!/usr/bin/expect -f
set timeout 300
set source "$source_file"
set user "$remote_user"
set ip "$remote_ip"
set port "$remote_port"
set pwd "$password"
set dest "$dest_dir"

spawn scp -P \$port \$source \$user@\$ip:\$dest
expect {
    "Are you sure you want to continue connecting" { send "yes\r"; exp_continue }
    "password:" { send "\$pwd\r" }
    timeout { exit 1 }
}
expect eof
set exitcode [catch wait]
exit \$exitcode
EOF
    chmod +x "$expect_script"

    # 执行传输
    log_message "INFO: 开始传输 $source_file 到 $remote_user@$remote_ip:$dest_dir"
    expect "$expect_script"
    local result=$?
    rm -f "$expect_script"

    if [ $result -eq 0 ]; then
        log_message "INFO: 传输成功 - $source_file"
        return 0
    else
        log_message "ERROR: 传输失败 - $source_file"
        return 1
    fi
}

# 配置文件处理函数
process_config() {
    local config_file="$1"
    if [ ! -f "$config_file" ]; then
        log_message "ERROR: 配置文件不存在 - $config_file"
        exit 1
    fi

    # 备份配置文件
    cp "$config_file" "${config_file}.bak"
    log_message "INFO: 已备份配置文件到 ${config_file}.bak"

    local temp_file=$(mktemp)
    local line_num=0

    echo "开始处理配置文件: $config_file"
    echo "----------------------------------------"

    # 逐行处理
    while IFS= read -r line; do
        line_num=$((line_num + 1))
        # 空行和注释行直接保留
        if [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]]; then
            echo "$line" >> "$temp_file"
            continue
        fi

        # 显示时屏蔽密码
        echo "处理第 $line_num 行: $(mask_password "$line")"
        if transfer_single_file "$line"; then
            echo "✅ 第 $line_num 行执行成功，已添加注释"
            # 执行成功的行添加#
            echo "#$line" >> "$temp_file"
        else
            echo "❌ 第 $line_num 行执行失败，保持原样"
            # 失败的行保持原样
            echo "$line" >> "$temp_file"
        fi
    done < "$config_file"

    # 替换原配置文件
    mv "$temp_file" "$config_file"
    echo "----------------------------------------"
    echo "配置文件处理完成: $config_file"
    log_message "INFO: 配置文件处理完成 - $config_file"
}

# 主程序入口
if [ $# -ne 1 ]; then
    echo "用法: $0 <配置文件路径>"
    echo "示例: $0 /dzzz/NexusOrch/etc/batch_transfer_file.conf"
    exit 1
fi

process_config "$1"
exit 0
    
