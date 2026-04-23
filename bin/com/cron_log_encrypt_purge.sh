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

# 版本更新：V2.0 (2025-07-08 01:13) - 创建
# 版本更新：V2.0 (2025-10-08 00:43) - 修复

# 全局变量
CONFIG_FILE=""
LOG_FILE=""
TOOL_DIR=""
BASE_DIR=""
SUCCESS_COUNT=0
FAILURE_COUNT=0

# 日志函数
log_message() {
    local level=$1
    local message=$2
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# 检查环境函数
check_environment() {
    # 检查NexusOrchPwd环境变量
    if [ -z "$NexusOrchPwd" ]; then
        log_message "ERROR" "未设置NexusOrchPwd环境变量"
        return 1
    fi
    
    # 设置基于环境变量的路径
    BASE_DIR="$NexusOrchPwd/NexusOrch"
    CONFIG_FILE=${1:-"$BASE_DIR/etc/cron_log_encrypt_purge.conf"}
    LOG_FILE="$BASE_DIR/var/log/cron_log_encrypt_purge.log"
    TOOL_DIR="$BASE_DIR/tool"
    
    # 创建必要的目录
    mkdir -p "$(dirname "$LOG_FILE")"
    mkdir -p "$(dirname "$CONFIG_FILE")"
    
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_FILE" ]; then
        log_message "ERROR" "配置文件不存在 - $CONFIG_FILE"
        log_message "INFO" "创建示例配置文件..."
        
        cat > "$CONFIG_FILE" << EOF
# 日志目录配置文件
# 格式: 源目录 目标目录

# 示例:
# /path/to/source/logs /path/to/destination/logs
EOF
        
        log_message "INFO" "已创建示例配置文件: $CONFIG_FILE"
        log_message "INFO" "请编辑配置文件并重新启动脚本"
        return 1
    fi
    
    # 检查工具目录是否存在
    if [ ! -d "$TOOL_DIR" ]; then
        log_message "ERROR" "工具目录不存在 - $TOOL_DIR"
        return 1
    fi
    
    # 检查必要的工具脚本
    for script in can_move_pwd.sh recursive_encrypt.sh delete_non_enc.sh clean_old_files.sh; do
        if [ ! -f "$TOOL_DIR/$script" ]; then
            log_message "ERROR" "工具脚本不存在 - $TOOL_DIR/$script"
            return 1
        fi
        
        if [ ! -x "$TOOL_DIR/$script" ]; then
            log_message "WARNING" "工具脚本不可执行，尝试添加执行权限: $script"
            chmod +x "$TOOL_DIR/$script" || {
                log_message "ERROR" "无法添加执行权限，请手动设置: $script"
                return 1
            }
        fi
    done
    
    return 0
}

# 处理单个源目录和目标目录的操作
process_directories() {
    local SOURCE_DIR="$1"
    local TARGET_DIR="$2"
    
    log_message "INFO" "处理目录对: $SOURCE_DIR -> $TARGET_DIR"
    
    # 检查源目录是否存在
    if [ ! -d "$SOURCE_DIR" ]; then
        log_message "ERROR" "源目录不存在 - $SOURCE_DIR"
        ((FAILURE_COUNT++))
        return 1
    fi
    
    # 创建目标目录（如果不存在）
    mkdir -p "$TARGET_DIR"
    
    # 执行一系列操作
    log_message "INFO" "执行文件移动: $SOURCE_DIR -> $TARGET_DIR"
    sh "$TOOL_DIR/can_move_pwd.sh" "$SOURCE_DIR" "$TARGET_DIR"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "文件移动失败: $SOURCE_DIR -> $TARGET_DIR"
        ((FAILURE_COUNT++))
        return 1
    fi
    
    sleep 1
    
    log_message "INFO" "执行递归加密: $TARGET_DIR"
    sh "$TOOL_DIR/recursive_encrypt.sh" "$TARGET_DIR"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "递归加密失败: $TARGET_DIR"
        ((FAILURE_COUNT++))
        return 1
    fi
    
    sleep 1
    
    log_message "INFO" "删除非加密文件: $TARGET_DIR"
    sh "$TOOL_DIR/delete_non_enc.sh" "$TARGET_DIR"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "删除非加密文件失败: $TARGET_DIR"
        ((FAILURE_COUNT++))
        return 1
    fi
    
    sleep 1
    
    log_message "INFO" "清理旧文件: $TARGET_DIR"
    sh "$TOOL_DIR/clean_old_files.sh" "$TARGET_DIR"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "清理旧文件失败: $TARGET_DIR"
        ((FAILURE_COUNT++))
        return 1
    fi
    
    log_message "INFO" "成功处理目录对: $SOURCE_DIR -> $TARGET_DIR"
    ((SUCCESS_COUNT++))
    return 0
}

# 读取配置文件并处理所有目录对
process_config_file() {
    log_message "INFO" "开始处理配置文件: $CONFIG_FILE"
    
    # 逐行读取配置文件
    while IFS= read -r line; do
        # 跳过空行和注释行
        if [[ -z "$line" || "$line" =~ ^# ]]; then
            continue
        fi

        # 分割源目录和目标目录
        local SOURCE_DIR=$(echo "$line" | awk '{print $1}')
        local TARGET_DIR=$(echo "$line" | awk '{print $2}')

        # 处理当前目录对
        process_directories "$SOURCE_DIR" "$TARGET_DIR"
    done < "$CONFIG_FILE"
    
    log_message "INFO" "完成处理配置文件: $CONFIG_FILE"
}

# 输出统计信息函数
print_statistics() {
    log_message "INFO" "任务统计信息"
    log_message "INFO" "成功处理: $SUCCESS_COUNT 个目录对"
    log_message "INFO" "处理失败: $FAILURE_COUNT 个目录对"
    
    # 如果有失败的任务，以非零状态退出
    if [ $FAILURE_COUNT -gt 0 ]; then
        log_message "WARNING" "有 $FAILURE_COUNT 个目录对处理失败，请查看日志获取详情"
        return 1
    fi
    
    return 0
}

# 主函数
main() {
    # 检查参数
    if [ $# -gt 0 ]; then
        CONFIG_FILE="$1"
    fi
    
    # 初始化计数器
    SUCCESS_COUNT=0
    FAILURE_COUNT=0
    
    # 检查环境
    check_environment "$CONFIG_FILE" || exit 1
    
    # 处理配置文件
    process_config_file
    
    # 输出统计信息
    print_statistics
    
    return $?
}

# 脚本入口点
main "$@"
exit $?
