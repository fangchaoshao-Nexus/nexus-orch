#!/bin/sh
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

# 版本更新：V2.0 (2025-08-16 11:59) - 创建

# 日志函数，不记录密码和查询结果
log() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] $1"
}

# 显示使用帮助
usage() {
    echo "达梦数据库数据导出工具"
    echo "用法: $0 <DISQL_PATH> <USER> <PASSWORD> <HOST> <PORT> <OUTPUT_FILE> <SQL_QUERY> [-- <VAR1=VALUE1> <VAR2=VALUE2> ...]"
    echo "参数说明:"
    echo "  DISQL_PATH   disql工具路径 (必需，如/dm/dmdba/dmdbms/bin/disql)"
    echo "  USER         数据库用户名 (必需)"
    echo "  PASSWORD     数据库密码 (必需)"
    echo "  HOST         数据库主机地址 (必需，如localhost或IP)"
    echo "  PORT         数据库端口号 (必需，1-65535之间的整数)"
    echo "  OUTPUT_FILE  导出文件路径 (必需，支持变量如\${DATE}和命令替换\$(date))"
    echo "  SQL_QUERY    要执行的SQL查询语句 (必需，注意用单引号包裹)"
    echo "               如果SQL中包含单引号，请使用'\''转义（例如：'select '\''value'\'' from table'）"
    echo "  --           变量分隔符，之后跟随键值对形式的变量（如name=test date=20250813）"
    echo "示例:"
    echo "  $0 /dm/dmdba/dmdbms/bin/disql LICENCE_AUTH \"CNtrust@123\" LOCALHOST 5236 \
'/home/dmdba/result_\$(date +%Y%m%d).csv' 'SELECT * FROM LICENCE_AUTH.LICENCE_LOGIN_LOG WHERE user=\${USER};' \
-- USER=admin"
}

# 处理命令替换 $(...)
process_command_substitution() {
    local content="$1"
    
    # 查找所有$(...)格式的命令替换
    while echo "$content" | grep -q '\$(.*)'; do
        # 提取第一个命令替换
        local cmd=$(echo "$content" | sed -n 's/.*\$\(([^)]*)\).*/\1/p')
        
        if [ -n "$cmd" ]; then
            # 执行命令并获取结果
            local result=$(eval "$cmd" 2>/dev/null)
            
            if [ $? -eq 0 ] && [ -n "$result" ]; then
                # 转义特殊字符
                local escaped_result=$(echo "$result" | sed -e 's/[\/&]/\\&/g')
                # 替换命令替换为执行结果
                content=$(echo "$content" | sed "s|\$\($cmd\)|$escaped_result|")
            else
                log "警告: 命令替换执行失败或返回空结果: \$($cmd)"
                # 移除无法执行的命令替换以避免错误
                content=$(echo "$content" | sed "s|\$\($cmd\)||")
            fi
        else
            break
        fi
    done
    
    echo "$content"
}

# 变量替换函数：将内容中的${VAR}替换为实际值，确保完全替换为常量
replace_vars() {
    local content="$1"
    shift
    local vars=("$@")

    # 先处理变量替换
    for var in "${vars[@]}"; do
        # 分割键值对（处理值中包含=的情况）
        local key="${var%%=*}"
        local value="${var#*=}"
        
        # 转义sed特殊字符（/ & \）
        local escaped_value=$(echo "$value" | sed -e 's/[\/&]/\\&/g')
        
        # 替换内容中的${key}为实际常量值（全局替换）
        content=$(echo "$content" | sed "s|\${$key}|$escaped_value|g")
    done

    # 再处理命令替换 $(...)
    content=$(process_command_substitution "$content")

    # 检查是否还有未替换的变量
    if echo "$content" | grep -q '\${[A-Za-z0-9_]*}'; then
        log "警告: 存在未替换的变量，请检查变量定义: $(echo "$content" | grep -o '\${[A-Za-z0-9_]*}' | sort -u | tr '\n' ' ')"
    fi

    echo "$content"
}

# 参数验证函数
validate_args() {
    local DISQL_PATH="$1"
    local USER="$2"
    local PASSWORD="$3"
    local HOST="$4"
    local PORT="$5"
    local OUTPUT_FILE="$6"
    local SQL_QUERY="$7"

    # 检查disql路径非空
    if [ -z "$DISQL_PATH" ]; then
        log "错误: disql工具路径不能为空"
        return 1
    fi

    # 检查disql工具是否存在且可执行
    if [ ! -f "$DISQL_PATH" ]; then
        log "错误: disql工具不存在 - $DISQL_PATH"
        return 1
    fi
    if [ ! -x "$DISQL_PATH" ]; then
        log "错误: disql工具没有执行权限 - $DISQL_PATH"
        return 1
    fi

    # 检查用户名非空
    if [ -z "$USER" ]; then
        log "错误: 数据库用户名不能为空"
        return 1
    fi

    # 检查密码非空
    if [ -z "$PASSWORD" ]; then
        log "错误: 数据库密码不能为空"
        return 1
    fi

    # 检查主机地址非空
    if [ -z "$HOST" ]; then
        log "错误: 数据库主机地址不能为空"
        return 1
    fi

    # 检查端口有效性
    if [ -z "$PORT" ]; then
        log "错误: 数据库端口号不能为空"
        return 1
    fi
    if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
        log "错误: 端口号必须是1-65535之间的整数，当前值: $PORT"
        return 1
    fi

    # 检查输出文件路径非空
    if [ -z "$OUTPUT_FILE" ]; then
        log "错误: 导出文件路径不能为空"
        return 1
    fi

    # 检查输出文件目录是否可写（先获取替换变量后的目录）
    local OUTPUT_DIR=$(dirname "$OUTPUT_FILE")
    if [ ! -d "$OUTPUT_DIR" ]; then
        log "错误: 输出文件目录不存在: $OUTPUT_DIR"
        return 1
    fi
    if [ ! -w "$OUTPUT_DIR" ]; then
        log "错误: 输出文件目录没有写入权限: $OUTPUT_DIR"
        return 1
    fi

    # 检查SQL语句非空
    if [ -z "$SQL_QUERY" ]; then
        log "错误: SQL查询语句不能为空"
        return 1
    fi

    # 检查SQL语句是否包含基本关键字（简单验证）
    if ! echo "$SQL_QUERY" | grep -qiE 'select|insert|update|delete'; then
        log "警告: SQL语句可能不包含有效操作关键字，建议检查"
    fi

    return 0
}

# 打印参数信息（隐藏密码）
print_args() {
    local DISQL_PATH="$1"
    local USER="$2"
    local HOST="$4"
    local PORT="$5"
    local OUTPUT_FILE="$6"
    local PROCESSED_OUTPUT="$7"
    local SQL_QUERY="$8"
    local PROCESSED_SQL="$9"
    local vars_count=${10}

    log "===== 参数信息 ====="
    log "disql工具路径: $DISQL_PATH"
    log "数据库用户名: $USER"
    log "数据库主机: $HOST"
    log "数据库端口: $PORT"
    log "原始输出路径: $OUTPUT_FILE"
    log "处理后输出路径: $PROCESSED_OUTPUT"
    log "原始SQL长度: ${#SQL_QUERY} 字符"
    log "处理后SQL（常量替换后）长度: ${#PROCESSED_SQL} 字符"
    log "替换变量数量: $vars_count"
    log "===================="
}

# 主函数
export_data() {
    local DISQL_PATH="$1"
    local USER="$2"
    local PASSWORD="$3"
    local HOST="$4"
    local PORT="$5"
    local ORIGINAL_OUTPUT="$6"
    local ORIGINAL_SQL="$7"
    shift 7
    local VARS=("$@")
    
    # 变量替换处理（同时处理输出路径和SQL语句，确保替换为常量）
    local PROCESSED_OUTPUT=$(replace_vars "$ORIGINAL_OUTPUT" "${VARS[@]}")
    local PROCESSED_SQL=$(replace_vars "$ORIGINAL_SQL" "${VARS[@]}")
    
    # 验证参数（使用替换后的输出路径进行目录检查）
    if ! validate_args "$DISQL_PATH" "$USER" "$PASSWORD" "$HOST" "$PORT" "$PROCESSED_OUTPUT" "$ORIGINAL_SQL"; then
        return 1
    fi

    # 打印参数信息
    print_args "$DISQL_PATH" "$USER" "$PASSWORD" "$HOST" "$PORT" "$ORIGINAL_OUTPUT" "$PROCESSED_OUTPUT" "$ORIGINAL_SQL" "$PROCESSED_SQL" "${#VARS[@]}"
    
    # 记录开始时间
    local START_TIME=$(date +%s)
    log "开始执行数据导出任务"
    log "执行的SQL（已替换为常量）: ${PROCESSED_SQL}"
    
    # 执行SQL命令并导出结果（使用printf避免here-document的变量解析问题）
    printf "%s\n" "SET HEADING ON" \
                  "SET COLSEP ','" \
                  "SET PAGESIZE 0" \
                  "SET LINESIZE 2000" \
                  "SET TRIMSPOOL ON" \
                  "SPOOL ${PROCESSED_OUTPUT}" \
                  "${PROCESSED_SQL}" \
                  "SPOOL OFF" \
                  "EXIT;" | "$DISQL_PATH" ${USER}/\"${PASSWORD}\"@${HOST}:${PORT} > /dev/null 2>&1
    
    # 记录结束时间并计算耗时
    local END_TIME=$(date +%s)
    local ELAPSED_TIME=$((END_TIME - START_TIME))
    
    # 检查执行结果
    if [ $? -eq 0 ]; then
        # 获取导出的行数
        if [ -f "${PROCESSED_OUTPUT}" ]; then
            local ROW_COUNT=$(wc -l < "${PROCESSED_OUTPUT}")
            # 减去表头行
            if [ ${ROW_COUNT} -gt 0 ]; then
                ROW_COUNT=$((ROW_COUNT - 1))
            fi
        else
            local ROW_COUNT="未知"
        fi
        log "数据导出成功！"
        log "文件路径: ${PROCESSED_OUTPUT}"
        log "导出记录数: ${ROW_COUNT}行"
        log "执行时间: ${ELAPSED_TIME}秒"
        return 0
    else
        log "数据导出失败"
        # 尝试捕获错误信息（临时开启错误输出）
        log "错误详情: "
        "$DISQL_PATH" ${USER}/\"${PASSWORD}\"@${HOST}:${PORT} << EOF 2>&1 | grep -v "Disconnected"
${PROCESSED_SQL}
EXIT;
EOF
        return 1
    fi
}

# 解析参数（支持变量分隔符--）
parse_args() {
    local args=("$@")
    local sep_index=-1
    local num_args=$#
    
    # 查找--分隔符位置
    for i in "${!args[@]}"; do
        if [ "${args[$i]}" = "--" ]; then
            sep_index=$i
            break
        fi
    done
    
    # 检查基础参数
    if [ $sep_index -eq -1 ]; then
        # 无变量情况
        if [ $num_args -lt 7 ]; then
            log "错误: 参数数量不足，期望至少7个基础参数，实际收到$num_args个"
            usage
            exit 1
        elif [ $num_args -gt 7 ]; then
            log "错误: 参数数量过多，未使用--分隔符但收到了$num_args个参数"
            log "提示: SQL语句中包含单引号时，需使用'\''进行转义"
            usage
            exit 1
        else
            export_data "${args[@]}"
        fi
    else
        # 有变量情况
        if [ $sep_index -lt 7 ]; then
            log "错误: --分隔符位置不正确，需在7个基础参数之后"
            usage
            exit 1
        fi
        # 提取前7个基础参数（包含DISQL_PATH）
        local base_args=("${args[@]:0:7}")
        # 提取变量（排除--本身）
        local vars=("${args[@]:$((sep_index + 1))}")
        export_data "${base_args[@]}" "${vars[@]}"
    fi
}

# 处理帮助请求
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage
    exit 0
fi

# 解析参数并执行
parse_args "$@"
exit $?
