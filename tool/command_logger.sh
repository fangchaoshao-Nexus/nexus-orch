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

# 版本更新：V2.0 (2025-07-08 01:36) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 使用帮助函数
show_help() {
    echo "用法: $0 <输出文件> <要执行的命令>"
    echo ""
    echo "功能: 执行指定命令，并将命令及其结果按shell格式记录到文件"
    echo ""
    echo "参数:"
    echo "  <输出文件>     - 记录命令和结果的文件路径"
    echo "  <要执行的命令> - 需要执行的命令，可以是单个命令或多个命令的组合"
    echo ""
    echo "示例:"
    echo "  $0 \"\$(date +'%Y-%m-%d').txt\" \"date && df -h && free -g && vmstat 1 1\""
    echo "  $0 \"output.log\" \"ls -l && pwd\""
}

# 验证参数
validate_args() {
    # 检查参数数量
    if [ "$#" -ne 2 ]; then
        show_help
        exit 1
    fi

    OUTPUT_FILE="$1"
    COMMAND="$2"
}

# 执行并记录命令
execute_and_log() {
    # 获取主机名和当前用户
    local HOSTNAME=$(hostname)
    local USER=$(whoami)

    # 创建带前缀的命令行
    local PREFIXED_COMMAND="[${USER}@${HOSTNAME} ~]# ${COMMAND}"

    # 将带前缀的命令写入文件
    echo "$PREFIXED_COMMAND" >> "$OUTPUT_FILE"

    # 使用双引号直接传递命令，避免过度转义
    bash -c "$COMMAND" >> "$OUTPUT_FILE" 2>&1

    # 输出执行成功信息
    echo "命令已执行并记录到文件: $OUTPUT_FILE"
}

# 主函数
main() {
    # 处理帮助选项
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
        show_help
        exit 0
    fi

    validate_args "$@"
    execute_and_log
}

# 执行主函数
main "$@"    
