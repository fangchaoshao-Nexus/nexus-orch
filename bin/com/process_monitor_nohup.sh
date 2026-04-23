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

# 版本更新：V2.0 (2025-08-29 01:33) - 创建
# 版本更新：V2.0 (2025-10-08 00:43) - 修复

# 全局变量定义
BASE_DIR="$NexusOrchPwd/NexusOrch"
CONFIG_FILE=${1:-"$BASE_DIR/etc/process_monitor.conf"}
LOG_FILE="$BASE_DIR/var/log/process_monitor.log"
cd ${NexusOrchPwd}/NexusOrch/bin/com/
nohup ./process_monitor.sh $CONFIG_FILE > $LOG_FILE 2>&1 &
