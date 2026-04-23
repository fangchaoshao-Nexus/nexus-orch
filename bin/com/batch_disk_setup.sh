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

# 版本更新：V2.0 (2025-10-08 0:43) - 创建
# 版本更新：V2.0 (2025-11-13 1:55) - 修复

# 配置文件路径
CONFIG_FILE="${1:-$NexusOrchPwd/NexusOrch/etc/batch_disk_setup.conf}"
SCRIPT_PATH="$NexusOrchPwd/NexusOrch/tool/disk_setup.sh"  # 修改为实际脚本路径

# 日志文件
LOG_FILE="$NexusOrchPwd/NexusOrch/var/log/batch_disk_setup.log"  # 修改日志文件路径

# 日志函数
log() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] $1" | tee -a "$LOG_FILE"
}

# 错误处理函数
handle_error() {
    log "错误: $1"
    exit 1
}

# 检查依赖文件函数
check_dependencies() {
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        handle_error "配置文件 $CONFIG_FILE 不存在"
    fi

    # 确保日志目录存在
    mkdir -p "$(dirname "$LOG_FILE")"

    # 检查disk_setup.sh脚本是否存在且可执行
    if [ ! -x "$SCRIPT_PATH" ]; then
        handle_error "脚本 $SCRIPT_PATH 不存在或不可执行"
    fi
}

# 处理单行配置函数
process_config_line() {
    local line="$1"
    # 跳过空行和注释行
    if [[ -z "$line" || "$line" =~ ^# ]]; then
        return
    fi
    
    # 分割参数
    read -r disk_device vg_name lv_name mount_point fs_type <<< "$line"
    
    # 验证参数数量
    if [ -z "$disk_device" ] || [ -z "$vg_name" ] || [ -z "$lv_name" ] || [ -z "$mount_point" ] || [ -z "$fs_type" ]; then
        log "跳过格式不正确的行: $line"
        return
    fi
    
    log "===== 开始处理配置行: $line ====="
    
    # 执行disk_setup.sh脚本
    log "执行命令: $SCRIPT_PATH $disk_device $vg_name $lv_name $mount_point $fs_type"
    if $SCRIPT_PATH "$disk_device" "$vg_name" "$lv_name" "$mount_point" "$fs_type"; then
        log "disk_setup.sh 执行成功"
        
        # 删除状态文件
        state_file="$NexusOrchPwd/NexusOrch/var/run/disk_setup.state"
        if [ -f "$state_file" ]; then
            log "删除状态文件: $state_file"
            rm -rf "$state_file" || log "警告: 无法删除状态文件 $state_file"
        else
            log "状态文件 $state_file 不存在，跳过删除"
        fi
    else
        log "错误: disk_setup.sh 执行失败，退出码: $?"
        log "继续处理下一行..."
    fi
    
    log "===== 配置行处理完成 ====="
}

# 主函数
main() {
    check_dependencies
    while IFS= read -r line; do
        process_config_line "$line"
    done < "$CONFIG_FILE"
    log "===== 所有配置行处理完成 ====="
}

# 调用主函数
main "$@"
