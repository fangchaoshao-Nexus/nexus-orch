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

# 版本更新：V2.0 (2025-07-08 1:36) - 创建
# 版本更新：V2.0 (2025-10-08 0:43) - 修复

# 配置信息
BASE_DIR="$NexusOrchPwd/NexusOrch"
CONFIG_FILE="$BASE_DIR/etc/batch_command_logger.conf"  # 配置文件路径
LOG_FILE="$BASE_DIR/var/log/batch_command_logger.log"  # 日志文件路径

# 设置command_logger.sh的路径变量
COMMAND_LOGGER_PATH="${COMMAND_LOGGER_PATH:-$BASE_DIR/tool/command_logger.sh}"

# 使用帮助函数
show_help() {
    echo "用法: $0 [配置文件路径]"
    echo ""
    echo "功能: 从配置文件中读取命令并调用command_logger.sh执行"
    echo ""
    echo "参数:"
    echo "  [配置文件路径] - 包含命令列表的配置文件，默认为$CONFIG_FILE"
    echo ""
    echo "配置文件格式:"
    echo "  每行包含两个参数，用空格分隔："
    echo "  1. 输出文件路径（支持变量展开）"
    echo "  2. 要执行的命令（包含引号）"
    echo ""
    echo "示例配置文件内容:"
    echo '"/app/command_logger/$(date +'\''%Y-%m-%d'\''.txt)" '\''df -h | awk '\''\''\''NR==11{print $2"/"$5}'\''\''\'''
    echo '"/app/command_logger/$(date +'\''%Y-%m-%d'\''.txt)" '\''free -m | awk '\''\''\''NR==2{print $2"M/"$3"M"}'\''\''\'''
}

# 验证配置文件
validate_config_file() {
    if [ ! -f "$CONFIG_FILE" ]; then
        echo "错误: 配置文件 '$CONFIG_FILE' 不存在!" >&2
        show_help
        exit 1
    fi

    if [ ! -r "$CONFIG_FILE" ]; then
        echo "错误: 配置文件 '$CONFIG_FILE' 不可读!" >&2
        exit 1
    fi
}

# 验证并设置command_logger.sh权限
validate_command_logger() {
    if [ ! -f "$COMMAND_LOGGER_PATH" ]; then
        echo "错误: command_logger.sh脚本 '$COMMAND_LOGGER_PATH' 不存在!" >&2
        exit 1
    fi

    # 检查是否有可执行权限，如果没有则添加
    if [ ! -x "$COMMAND_LOGGER_PATH" ]; then
        echo "警告: command_logger.sh脚本 '$COMMAND_LOGGER_PATH' 不可执行，尝试添加执行权限..." | tee -a "$LOG_FILE"
        chmod 755 "$COMMAND_LOGGER_PATH" 2>> "$LOG_FILE"
        
        # 再次检查是否成功添加权限
        if [ ! -x "$COMMAND_LOGGER_PATH" ]; then
            echo "错误: 无法为command_logger.sh脚本 '$COMMAND_LOGGER_PATH' 添加执行权限!" >&2
            exit 1
        else
            echo "成功为command_logger.sh脚本添加执行权限" | tee -a "$LOG_FILE"
        fi
    fi
}

# 执行命令
execute_commands() {
    echo "开始执行配置文件中的命令..." | tee -a "$LOG_FILE"
    
    # 逐行读取配置文件
    while IFS= read -r line; do
        # 跳过空行和注释
        if [[ -z "$line" || "$line" == \#* ]]; then
            continue
        fi
        
        # 使用更精确的方法解析双引号内的内容作为第一个参数
        if [[ $line =~ ^\"([^\"]*)\"[[:space:]]+(.*)$ ]]; then
            first_part="${BASH_REMATCH[1]}"
            rest_part="${BASH_REMATCH[2]}"
        else
            echo "错误: 无法解析配置行: $line" | tee -a "$LOG_FILE" >&2
            continue
        fi
        
        # 处理输出文件路径 - 安全地展开变量
        OUTPUT_FILE="$first_part"
        
        # 使用更健壮的方法展开变量
        # 捕获错误并提供更详细的信息
        TEMP_FILE=$(bash -c "echo \"$OUTPUT_FILE\"" 2>/dev/null)
        if [ $? -ne 0 ]; then
            echo "错误: 输出文件路径变量展开失败: $OUTPUT_FILE" | tee -a "$LOG_FILE" >&2
            echo "提示: 请确保配置文件中的路径变量格式正确，例如: /path/$(date +'%Y-%m-%d').txt" | tee -a "$LOG_FILE" >&2
            continue
        fi
        
        # 检查展开后的路径是否为空
        if [ -z "$TEMP_FILE" ]; then
            echo "错误: 展开后的输出文件路径为空: $OUTPUT_FILE" | tee -a "$LOG_FILE" >&2
            continue
        fi
        
        OUTPUT_FILE="$TEMP_FILE"
        
        # 处理命令部分 - 保留原始引号结构
        COMMAND="$rest_part"
        
        # 修改：不再为第二个参数添加单引号
        echo "执行命令: $COMMAND_LOGGER_PATH \"$OUTPUT_FILE\" $COMMAND" | tee -a "$LOG_FILE"
        
        # 使用更安全的方式执行命令，避免eval
        # 使用数组保存参数，确保参数被正确传递
        cmd=("$COMMAND_LOGGER_PATH" "$OUTPUT_FILE" "$COMMAND")
        "${cmd[@]}" 2>&1 | tee -a "$LOG_FILE"
        
        # 检查执行状态
        if [ $? -ne 0 ]; then
            echo "警告: 命令执行失败: $line" | tee -a "$LOG_FILE" >&2
        fi
        
        echo "---" | tee -a "$LOG_FILE"
    done < "$CONFIG_FILE"
    
    echo "所有命令执行完毕!" | tee -a "$LOG_FILE"
}

# 主函数
main() {
    # 处理帮助选项
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
        show_help
        exit 0
    fi
    
    # 如果提供了参数，覆盖默认配置文件
    if [ -n "$1" ]; then
        CONFIG_FILE="$1"
    fi
    
    # 创建日志目录（如果不存在）
    mkdir -p "$(dirname "$LOG_FILE")"
    
    validate_command_logger
    validate_config_file
    execute_commands
}

# 执行主函数
main "$@"    
