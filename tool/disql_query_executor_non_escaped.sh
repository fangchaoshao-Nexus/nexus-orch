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
    echo "用法: $0 <DISQL_PATH> <USER> <PASSWORD> <HOST> <PORT> <OUTPUT_FILE> <SQL_SOURCE> [-- <VAR1=VALUE1> ...]"
    echo "参数说明:"
    echo "  DISQL_PATH   disql工具路径 (必需)"
    echo "  USER         数据库用户名 (必需)"
    echo "  PASSWORD     数据库密码 (必需)"
    echo "  HOST         数据库主机地址 (必需)"
    echo "  PORT         数据库端口号 (必需，1-65535)"
    echo "  OUTPUT_FILE  导出文件路径 (支持变量\${VAR}和命令替换\$(cmd))"
    echo "  SQL_SOURCE   SQL来源: 直接写SQL语句或用@指定SQL文件路径（如@/path/to/query.sql）"
    echo "               建议复杂SQL使用文件方式传入"
    echo "  --           变量分隔符，之后跟随键值对变量（如name=test）"
    echo "示例1 (简单SQL):"
    echo "  $0 /dm/bin/disql user pass localhost 5236 \
\"result.csv\" \"SELECT * FROM t WHERE id > \${ID};\" -- ID=100"
    echo "示例2 (复杂SQL文件):"
    echo "  $0 /dm/bin/disql user pass localhost 5236 \
\"result.csv\" @/opt/sql/complex_query.sql -- DATE=2024-01-01"
}

# 处理命令替换 $(...)
process_command_substitution() {
    local content="$1"
    
    # 使用更安全的命令替换处理，避免嵌套替换问题
    local processed=$(awk '
    {
        while (match($0, /\$\([^)]*\)/)) {
            cmd = substr($0, RSTART+2, RLENGTH-2)
            cmd = "echo \"" cmd "\" | bash 2>/dev/null"
            cmd | getline result
            close(cmd)
            if (result != "") {
                gsub(/\$\([^)]*\)/, result, $0)
            } else {
                gsub(/\$\([^)]*\)/, "", $0)
            }
        }
        print
    }' <<< "$content")
    
    echo "$processed"
}

# 变量替换函数：不使用eval，提高兼容性
replace_vars() {
    local content="$1"
    shift
    local vars=("$@")

    # 使用awk循环处理变量替换（不依赖eval）
    local processed=$(awk -v vars_str="${vars[*]}" '
    BEGIN {
        # 分割变量字符串为数组
        n = split(vars_str, vars_arr, " ")
        
        # 循环处理每个变量
        for (i = 1; i <= n; i++) {
            var = vars_arr[i]
            eq_pos = index(var, "=")
            if (eq_pos > 0) {
                key = substr(var, 1, eq_pos - 1)
                value = substr(var, eq_pos + 1)
                # 转义value中的特殊字符
                gsub(/\\/, "\\\\", value)
                gsub(/\//, "\\/", value)
                gsub(/\$/, "\\$", value)
                gsub(/"/, "\\\"", value)
                # 保存键值对
                keys[i] = key
                values[i] = value
            }
        }
    }
    {
        line = $0
        # 对每行应用所有变量替换
        for (i = 1; i <= n; i++) {
            if (keys[i] != "") {
                pattern = "\\${" keys[i] "}"
                gsub(pattern, values[i], line)
            }
        }
        print line
    }' <<< "$content")

    # 处理命令替换
    processed=$(process_command_substitution "$processed")

    # 检查未替换的变量
    if echo "$processed" | grep -q '\${[A-Za-z0-9_]*}'; then
        log "警告: 存在未替换的变量: $(echo "$processed" | grep -o '\${[A-Za-z0-9_]*}' | sort -u | tr '\n' ' ')"
    fi

    echo "$processed"
}

# 读取SQL内容（支持直接输入或文件路径）
read_sql_content() {
    local sql_source="$1"
    if [[ "$sql_source" == @* ]]; then
        local sql_file="${sql_source:1}"
        if [ ! -f "$sql_file" ]; then
            log "错误: SQL文件不存在 - $sql_file"
            return 1
        fi
        if [ ! -r "$sql_file" ]; then
            log "错误: 无SQL文件读取权限 - $sql_file"
            return 1
        fi
        # 读取文件内容，保留原始格式
        cat "$sql_file"
        return 0
    else
        # 直接返回SQL字符串
        echo "$sql_source"
        return 0
    fi
}

# 参数验证函数
validate_args() {
    local DISQL_PATH="$1"
    local USER="$2"
    local PASSWORD="$3"
    local HOST="$4"
    local PORT="$5"
    local OUTPUT_FILE="$6"
    local SQL_CONTENT="$7"

    # 基础参数非空检查
    [ -z "$DISQL_PATH" ] && log "错误: disql路径不能为空" && return 1
    [ -z "$USER" ] && log "错误: 用户名不能为空" && return 1
    [ -z "$PASSWORD" ] && log "错误: 密码不能为空" && return 1
    [ -z "$HOST" ] && log "错误: 主机地址不能为空" && return 1
    [ -z "$PORT" ] && log "错误: 端口不能为空" && return 1
    [ -z "$OUTPUT_FILE" ] && log "错误: 输出文件路径不能为空" && return 1
    [ -z "$SQL_CONTENT" ] && log "错误: SQL内容不能为空" && return 1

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
    # 目录不存在则尝试创建
    if [ ! -d "$OUTPUT_DIR" ]; then
        mkdir -p "$OUTPUT_DIR" || { log "错误: 输出目录不存在且无法创建 - $OUTPUT_DIR"; return 1; }
    fi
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
    local SQL_SOURCE="$8"
    local PROCESSED_SQL="$9"
    local vars_count=${10}

    log "===== 参数信息 ====="
    log "disql路径: $DISQL_PATH"
    log "用户名: $USER"
    log "主机: $HOST"
    log "端口: $PORT"
    log "原始输出路径: $OUTPUT_FILE"
    log "处理后输出路径: $PROCESSED_OUTPUT"
    log "SQL来源: $SQL_SOURCE"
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
    local SQL_SOURCE="$7"  # SQL来源（字符串或@文件路径）
    shift 7
    local VARS=("$@")
    
    # 读取SQL原始内容
    local ORIGINAL_SQL=$(read_sql_content "$SQL_SOURCE")
    if [ $? -ne 0 ]; then
        return 1
    fi
    
    # 处理输出路径和SQL中的变量/命令替换
    local PROCESSED_OUTPUT=$(replace_vars "$ORIGINAL_OUTPUT" "${VARS[@]}")
    local PROCESSED_SQL=$(replace_vars "$ORIGINAL_SQL" "${VARS[@]}")
    
    # 参数验证
    if ! validate_args "$DISQL_PATH" "$USER" "$PASSWORD" "$HOST" "$PORT" "$PROCESSED_OUTPUT" "$ORIGINAL_SQL"; then
        return 1
    fi

    # 打印参数信息
    print_args "$DISQL_PATH" "$USER" "$PASSWORD" "$HOST" "$PORT" "$ORIGINAL_OUTPUT" "$PROCESSED_OUTPUT" "$SQL_SOURCE" "$PROCESSED_SQL" "${#VARS[@]}"
    
    # 执行导出
    local START_TIME=$(date +%s)
    log "开始执行数据导出"
    
    # 使用here-document传递SQL，更好支持多行和特殊字符
    {
        echo "SET HEADING ON"
        echo "SET COLSEP ','"
        echo "SET PAGESIZE 0"
        echo "SET LINESIZE 2000"
        echo "SET TRIMSPOOL ON"
        echo "SPOOL ${PROCESSED_OUTPUT}"
        echo "${PROCESSED_SQL}"
        echo "SPOOL OFF"
        echo "EXIT;"
    } | "$DISQL_PATH" ${USER}/\"${PASSWORD}\"@${HOST}:${PORT} > /dev/null 2>&1
    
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
        log "导出失败，错误详情:"
        # 输出错误信息（不含敏感信息）
        {
            echo "${PROCESSED_SQL}"
            echo "EXIT;"
        } | "$DISQL_PATH" ${USER}/\"${PASSWORD}\"@${HOST}:${PORT} 2>&1 | grep -v "Disconnected"
        return 1
    fi
}

# 解析参数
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
