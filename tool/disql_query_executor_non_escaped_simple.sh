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

# 版本更新：V2.0 (2025-11-21 01:51) - 创建

# 日志函数，不记录密码和查询结果
log() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] $1"
}

# 显示使用帮助
usage() {
    echo "达梦数据库数据导出工具"
    echo "用法: $0 <DISQL_PATH> <USER> <PASSWORD> <HOST> <PORT> <OUTPUT_FILE> <SQL_QUERY> [-- <VAR1=VALUE1> ...]"
    echo "参数说明:"
    echo "  DISQL_PATH   disql工具路径 (必需)"
    echo "  USER         数据库用户名 (必需)"
    echo "  PASSWORD     数据库密码 (必需)"
    echo "  HOST         数据库主机地址 (必需)"
    echo "  PORT         数据库端口号 (必需，1-65535)"
    echo "  OUTPUT_FILE  导出文件路径 (支持变量\${VAR}和命令替换\$(cmd))"
    echo "  SQL_QUERY    要执行的SQL查询语句 (必需，建议用双引号包裹以保留原始格式)"
    echo "               示例: \"SELECT '测试' FROM table WHERE id > 100;\""  # 无需转义单引号
    echo "  --           变量分隔符，之后跟随键值对变量（如name=test）"
    echo "示例:"
    #echo "  $0 /dm/dmdba/dmdbms/bin/disql LICENCE_AUTH \"CNtrust@123\" localhost 5236 "/dm/tongji/$(date +%Y-%m-%d)/15.csv" "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '20230101' and id < '$(date +%Y%m%d)' and interface_name='businessLicenceVerifySign' and access_name NOT LIKE '%测试%';"
}

# 处理命令替换 $(...)
process_command_substitution() {
    local content="$1"
    
    while echo "$content" | grep -q '\$(.*)'; do
        local cmd=$(echo "$content" | sed -n 's/.*\$\(([^)]*)\).*/\1/p')
        if [ -n "$cmd" ]; then
            local result=$(eval "$cmd" 2>/dev/null)
            if [ $? -eq 0 ] && [ -n "$result" ]; then
                local escaped_result=$(echo "$result" | sed -e 's/[\/&]/\\&/g')
                content=$(echo "$content" | sed "s|\$\($cmd\)|$escaped_result|")
            else
                log "警告: 命令替换执行失败: \$($cmd)"
                content=$(echo "$content" | sed "s|\$\($cmd\)||")
            fi
        else
            break
        fi
    done
    
    echo "$content"
}

# 变量替换函数：仅替换显式定义的变量，不处理SQL内部的特殊字符
replace_vars() {
    local content="$1"
    shift
    local vars=("$@")

    # 替换${VAR}形式的变量
    for var in "${vars[@]}"; do
        local key="${var%%=*}"
        local value="${var#*=}"
        local escaped_value=$(echo "$value" | sed -e 's/[\/&]/\\&/g')
        content=$(echo "$content" | sed "s|\${$key}|$escaped_value|g")
    done

    # 处理命令替换
    content=$(process_command_substitution "$content")

    # 检查未替换的变量（可选）
    if echo "$content" | grep -q '\${[A-Za-z0-9_]*}'; then
        log "警告: 存在未替换的变量: $(echo "$content" | grep -o '\${[A-Za-z0-9_]*}' | sort -u | tr '\n' ' ')"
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

    # 基础参数非空检查
    [ -z "$DISQL_PATH" ] && log "错误: disql路径不能为空" && return 1
    [ -z "$USER" ] && log "错误: 用户名不能为空" && return 1
    [ -z "$PASSWORD" ] && log "错误: 密码不能为空" && return 1
    [ -z "$HOST" ] && log "错误: 主机地址不能为空" && return 1
    [ -z "$PORT" ] && log "错误: 端口不能为空" && return 1
    [ -z "$OUTPUT_FILE" ] && log "错误: 输出文件路径不能为空" && return 1
    [ -z "$SQL_QUERY" ] && log "错误: SQL语句不能为空" && return 1

    # disql工具检查
    [ ! -f "$DISQL_PATH" ] && log "错误: disql不存在 - $DISQL_PATH" && return 1
    [ ! -x "$DISQL_PATH" ] && log "错误: disql无执行权限 - $DISQL_PATH" && return 1

    # 端口有效性检查
    if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
        log "错误: 端口必须是1-65535的整数，当前值: $PORT"
        return 1
    fi

    # 输出目录检查
    local OUTPUT_DIR=$(dirname "$OUTPUT_FILE")
    [ ! -d "$OUTPUT_DIR" ] && log "错误: 输出目录不存在 - $OUTPUT_DIR" && return 1
    [ ! -w "$OUTPUT_DIR" ] && log "错误: 输出目录无写入权限 - $OUTPUT_DIR" && return 1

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
    log "disql路径: $DISQL_PATH"
    log "用户名: $USER"
    log "主机: $HOST"
    log "端口: $PORT"
    log "原始输出路径: $OUTPUT_FILE"
    log "处理后输出路径: $PROCESSED_OUTPUT"
    log "原始SQL: $SQL_QUERY"  # 显示原始未转义的SQL
    log "处理后SQL: $PROCESSED_SQL"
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
    local ORIGINAL_SQL="$7"  # 接收原始SQL（未转义）
    shift 7
    local VARS=("$@")
    
    # 处理输出路径和SQL中的变量/命令替换（但保留SQL原始格式）
    local PROCESSED_OUTPUT=$(replace_vars "$ORIGINAL_OUTPUT" "${VARS[@]}")
    local PROCESSED_SQL=$(replace_vars "$ORIGINAL_SQL" "${VARS[@]}")  # 仅替换变量，不修改原始字符
    
    # 参数验证
    if ! validate_args "$DISQL_PATH" "$USER" "$PASSWORD" "$HOST" "$PORT" "$PROCESSED_OUTPUT" "$ORIGINAL_SQL"; then
        return 1
    fi

    # 打印参数（包含原始SQL）
    print_args "$DISQL_PATH" "$USER" "$PASSWORD" "$HOST" "$PORT" "$ORIGINAL_OUTPUT" "$PROCESSED_OUTPUT" "$ORIGINAL_SQL" "$PROCESSED_SQL" "${#VARS[@]}"
    
    # 执行导出
    local START_TIME=$(date +%s)
    log "开始执行数据导出"
    log "执行的SQL: ${PROCESSED_SQL}"
    
    # 关键：用printf传递SQL，确保原始格式保留
    printf "%s\n" "SET HEADING ON" \
                  "SET COLSEP ','" \
                  "SET PAGESIZE 0" \
                  "SET LINESIZE 2000" \
                  "SET TRIMSPOOL ON" \
                  "SPOOL ${PROCESSED_OUTPUT}" \
                  "${PROCESSED_SQL}" \
                  "SPOOL OFF" \
                  "EXIT;" | "$DISQL_PATH" ${USER}/\"${PASSWORD}\"@${HOST}:${PORT} > /dev/null 2>&1
    
    # 结果处理
    local END_TIME=$(date +%s)
    local ELAPSED_TIME=$((END_TIME - START_TIME))
    
    if [ $? -eq 0 ]; then
        local ROW_COUNT="未知"
        [ -f "${PROCESSED_OUTPUT}" ] && ROW_COUNT=$(($(wc -l < "${PROCESSED_OUTPUT}") - 1))
        log "导出成功！"
        log "文件路径: ${PROCESSED_OUTPUT}"
        log "记录数: ${ROW_COUNT}行"
        log "耗时: ${ELAPSED_TIME}秒"
        return 0
    else
        log "导出失败"
        log "错误详情: "
        "$DISQL_PATH" ${USER}/\"${PASSWORD}\"@${HOST}:${PORT} << EOF 2>&1 | grep -v "Disconnected"
${PROCESSED_SQL}
EXIT;
EOF
        return 1
    fi
}

# 解析参数（保留原始SQL格式）
parse_args() {
    local args=("$@")
    local sep_index=-1
    local num_args=$#
    
    # 查找--分隔符
    for i in "${!args[@]}"; do
        if [ "${args[$i]}" = "--" ]; then
            sep_index=$i
            break
        fi
    done
    
    # 检查参数数量
    if [ $sep_index -eq -1 ]; then
        # 无变量：必须 exactly 7个参数
        if [ $num_args -ne 7 ]; then
            log "错误: 需7个基础参数，实际收到$num_args个"
            usage
            exit 1
        fi
        export_data "${args[@]}"
    else
        # 有变量：--必须在第7个参数后
        if [ $sep_index -ne 7 ]; then
            log "错误: --必须位于第7个参数后"
            usage
            exit 1
        fi
        local base_args=("${args[@]:0:7}")
        local vars=("${args[@]:8}")  # 跳过--
        export_data "${base_args[@]}" "${vars[@]}"
    fi
}

# 帮助请求处理
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage
    exit 0
fi

# 执行
parse_args "$@"
exit $?
