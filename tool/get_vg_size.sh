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

# 定义函数 get_vg_size
get_vg_size() {
    local vg_name="$1"
    local vgdisplay_output=$(vgdisplay)
    local vg_size=$(echo "$vgdisplay_output" | awk -v vg="$vg_name" '
        $1 == "VG" && $2 == "Name" {
            found = $3 == vg
        }
        found && $1 == "VG" && $2 == "Size" {
            print $3
            exit
        }
    ')
    echo "$vg_size"
}

# 调用函数并传入 VG Name
#vg_size=$(get_vg_size "dzzzvg")
#echo "VG Name 为 dzzzvg 时，VG Size 的值为: $vg_size"

get_vg_size dzzzvg
