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

# 版本更新：V2.0 (2025-08-27 02:03) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 定义日志文件路径
# 配置信息
BASE_DIR="$NexusOrchPwd/NexusOrch"
LOG_FILE="$BASE_DIR/var/log/get_adjusted_disk_size.log"

# 函数用于记录日志
log_message() {
    local message="$1"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "$timestamp - $message" >> "$LOG_FILE"
    # 同时将日志信息打印到控制台
    echo "$timestamp - $message"
}

get_free_pe_count() {
    local vg_name="${1}"
    log_message "开始获取卷组 $vg_name 的信息"
    # 使用更精确的 awk 脚本匹配 Free PE / Size 行
    local vgdisplay_output=$(vgdisplay "$vg_name" 2>&1)
    log_message "vgdisplay $vg_name 的执行结果: $vgdisplay_output"
    # 将 vgdisplay 的执行结果打印到控制台
    echo "vgdisplay $vg_name 的执行结果: $vgdisplay_output"
    
    # 修改后的 awk 脚本，更灵活地匹配 Free PE 行
    local free_pe_count=$(echo "$vgdisplay_output" | awk -v vg="$vg_name" '
        # 匹配 VG Name 行，支持不同的缩进格式
        $1 == "VG" && $2 == "Name" && ($3 == vg || $4 == vg) {found=1}
        
        # 改进的 Free PE 行匹配 - 查找包含 "Free" 和 "PE" 的行，并提取数字
        found && $0 ~ /Free/ && $0 ~ /PE/ && $0 ~ /[0-9]+/ {
            # 提取 Free PE 行中的第一个数字
            for (i=1; i<=NF; i++) {
                if ($i ~ /^[0-9]+$/) {
                    print $i;
                    exit;
                }
            }
        }
    ')

    if [ -n "$free_pe_count" ]; then
        log_message "成功获取卷组 $vg_name 的空闲 PE 数量: $free_pe_count"
        # 将成功获取的空闲 PE 数量打印到控制台
        echo "成功获取卷组 $vg_name 的空闲 PE 数量: $free_pe_count"
        echo "$free_pe_count"
    else
        log_message "未找到卷组 $vg_name 的信息或计算失败，空闲 PE 数量设为 0"
        # 将失败信息打印到控制台
        echo "未找到卷组 $vg_name 的信息或计算失败，空闲 PE 数量设为 0"
        echo "0"  # 未找到卷组信息或计算失败
    fi
}

# 检查是否提供了参数
if [ $# -eq 0 ]; then
    log_message "未提供卷组名作为参数，脚本退出"
    echo "未提供卷组名作为参数，脚本退出"
    echo "请提供卷组名作为参数。"
    exit 1
fi

# 获取参数
vg_name="$1"
log_message "接收到的卷组名参数: $vg_name"
# 将接收到的参数打印到控制台
echo "接收到的卷组名参数: $vg_name"

# 调用函数获取空闲 PE 数量
free_pe_count=$(get_free_pe_count "$vg_name")
echo "卷组 ${vg_name} 的空闲 PE 数量: ${free_pe_count}"
