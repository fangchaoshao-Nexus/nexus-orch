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

# 版本更新：V2.0 (2025-11-13 01:55) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 设置错误处理，确保命令顺序执行
set -euo pipefail

# 定义日志文件位置
LOG_FILE="$NexusOrchPwd/NexusOrch/var/log/disk_setup.log"
# 定义状态文件位置
STATE_FILE="$NexusOrchPwd/NexusOrch/var/run/disk_setup.state"
mkdir -p "$(dirname "$LOG_FILE")" "$(dirname "$STATE_FILE")"

# 日志函数 - 记录时间戳和消息
log() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] $1" | tee -a "$LOG_FILE"
}

# 错误日志函数 - 记录错误信息并显示到终端
error() {
    local message=$1
    log "ERROR: $message"
    echo -e "\033[31m错误: $message\033[0m" >&2
}

# 显示帮助信息
show_help() {
    echo "用法: $0 [选项] <磁盘设备> <卷组名称> <逻辑卷名称> <挂载点> <文件系统类型>"
    echo "自动化配置LVM磁盘的脚本"
    echo
    echo "必需参数:"
    echo "  <磁盘设备>       要配置的磁盘设备 (例如: /dev/vdc)"
    echo "  <卷组名称>       LVM卷组名称 (例如: dzzzvg)"
    echo "  <逻辑卷名称>     LVM逻辑卷名称 (例如: dzzzlv)"
    echo "  <挂载点>         文件系统挂载点 (例如: /dzzz)"
    echo "  <文件系统类型>   文件系统类型 (例如: ext4)"
    echo
    echo "选项:"
    echo "  -h, --help       显示此帮助信息"
    echo
    echo "示例:"
    echo "  $0 /dev/vdc dzzzvg dzzzlv /dzzz ext4"
}

# 检查命令是否已执行的函数
check_state() {
    log "检查状态: $1"
    grep -q "^$1$" "$STATE_FILE" 2>/dev/null
}

# 标记命令已执行的函数
mark_done() {
    echo "$1" >> "$STATE_FILE"
    log "[$1] 操作已完成"
}

# 执行命令并在成功后标记状态的函数
execute_if_needed() {
    local step_name=$1
    local command_str=$2
    local verification=$3
    
    log "检查 $step_name 状态..."
    if ! check_state "$step_name"; then
        log "验证命令: $verification"
        if eval "$verification"; then
            log "$step_name 已完成，跳过重执行"
        else
            log "正在执行: $step_name"
            log "执行命令: $command_str"
            
            local start_time=$(date +%s)
            if eval "$command_str"; then
                local end_time=$(date +%s)
                local duration=$((end_time - start_time))
                log "命令执行成功 | 耗时: ${duration}s"
                mark_done "$step_name"
            else
                local exit_code=$?
                log "命令执行失败 | 退出码: $exit_code"
                error "步骤 '$step_name' 执行失败，退出码: $exit_code"
                exit $exit_code
            fi
        fi
    else
        log "$step_name 已标记为完成，跳过重执行"
    fi
}

# 定义验证函数
is_pv_created() {
    local disk_partition="${1}1"
    pvs | grep -q "$disk_partition"
}

is_vg_created() {
    local vg_name=$1
    vgs | grep -q "$vg_name"
}

is_lv_created() {
    local lv_name=$1
    local vg_name=$2
    lvs | grep -q "$lv_name $vg_name"
}

is_lv_extended() {
    local vg_name=$1
    local lv_name=$2
    local expected_size=$3
    #log "正在检查逻辑卷 $lv_name 是否扩展到 $expected_size GiB..."
    lvs | grep "$lv_name $vg_name" | awk '{print $4}' | grep -q "$expected_size"
    if [ $? -eq 0 ]; then
        #log "逻辑卷 $lv_name 已扩展到 $expected_size GiB"
        return 0
    else
        #log "逻辑卷 $lv_name 未扩展到 $expected_size GiB"
        return 1
    fi
}

is_fs_created() {
    local vg_name=$1
    local lv_name=$2
    local fs_type=$3
    blkid /dev/"$vg_name"/"$lv_name" | grep -q "$fs_type"
}

is_mounted() {
    local vg_name=$1
    local lv_name=$2
    local mount_point=$3
    mount | grep -q "/dev/mapper/$vg_name-$lv_name on $mount_point"
}

add_to_fstab() {
    local vg_name=$1
    local lv_name=$2
    local mount_point=$3
    local uuid=$(blkid /dev/"$vg_name"/"$lv_name" | awk -F'"' '/UUID/ {print $2}')
    echo "UUID=$uuid  $mount_point  ext4  defaults  1 1" >> /etc/fstab
}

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

get_disk_size_minus_1() {
    local disk_device="${1}"
    #log "正在获取磁盘 $disk_device 的大小并减去1GB..."
    local size_gib=$(/usr/bin/lsblk -d -b -o SIZE "$disk_device" 2>/dev/null | tail -n 1)
    local size_GiB_1=$(echo "scale=2; $size_gib / (1024^3) - 1" | bc -l)

    if [ -n "$size_gib" ] && [ "$size_gib" -gt 0 ]; then
        # 将字节转换为 GiB 并减去1
        #log "磁盘 $disk_device 的调整后大小为 $size_GiB_1 GiB"
        echo "$size_GiB_1"
    else
        #log "未找到磁盘 $disk_device 的信息或计算失败，调整后大小设为 0.00 GiB"
        echo "$size_GiB_1"  # 未找到磁盘信息或计算失败
    fi
}

get_free_pe_count() {
    local vg_name="${1}"
    # 使用更精确的 awk 脚本匹配 Free PE / Size 行
    local vgdisplay_output=$(vgdisplay "$vg_name" 2>&1)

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
        echo $free_pe_count
    else
        #echo "未找到卷组 $vg_name 的信息或计算失败，空闲 PE 数量设为 0"
        echo "0"  # 未找到卷组信息或计算失败
    fi
}

# 检查磁盘设备是否存在
check_disk_device() {
    local device=$1
    if [ ! -e "$device" ]; then
        error "磁盘设备 '$device' 不存在"
        return 1
    fi
    
    # 检查是否是块设备
    if [ ! -b "$device" ]; then
        error "'$device' 不是块设备"
        return 1
    fi
    
    return 0
}

# 检查挂载点是否有效
check_mount_point() {
    local mount_point=$1
    
    # 检查是否以斜杠开头
    if [[ ! "$mount_point" =~ ^/ ]]; then
        error "挂载点 '$mount_point' 必须以斜杠 '/' 开头"
        return 1
    fi
    
    # 检查是否包含非法字符
    if [[ "$mount_point" =~ [^a-zA-Z0-9_/.-] ]]; then
        error "挂载点 '$mount_point' 包含非法字符"
        return 1
    fi
    
    return 0
}

# 检查文件系统类型是否有效
check_fs_type() {
    local fs_type=$1
    local valid_types=("ext2" "ext3" "ext4" "xfs" "btrfs")
    
    for type in "${valid_types[@]}"; do
        if [ "$type" == "$fs_type" ]; then
            return 0
        fi
    done
    
    error "不支持的文件系统类型 '$fs_type'，支持的类型: ${valid_types[*]}"
    return 1
}

# 检查卷组是否已扩展
is_vg_extended() {
    local vg_name=$1
    local disk_partition="${2}1"
    vgs -o pv_name "$vg_name" | grep -q "$disk_partition"
}

# 调整文件系统大小
resize_fs() {
    local vg_name=$1
    local lv_name=$2
    local fs_type=$3
    local mount_point=$4

    case "$fs_type" in
        ext2|ext3|ext4)
            execute_if_needed "RESIZE_FS_EXT" "resize2fs /dev/$vg_name/$lv_name" "false"
            ;;
        xfs)
            execute_if_needed "RESIZE_FS_XFS" "xfs_growfs $mount_point" "false"
            ;;
        btrfs)
            execute_if_needed "RESIZE_FS_BTRFS" "btrfs filesystem resize max $mount_point" "false"
            ;;
        *)
            error "不支持的文件系统类型 '$fs_type' 进行调整"
            return 1
            ;;
    esac
}

# 主函数：磁盘配置自动化脚本
# 参数:
# $1 - 磁盘设备 (例如: /dev/vdc)
# $2 - 卷组名称 (例如: dzzzvg)
# $3 - 逻辑卷名称 (例如: dzzzlv)
# $4 - 挂载点 (例如: /dzzz)
# $5 - 文件系统类型 (例如: ext4)
disk_setup() {
    local disk_device=$1
    local vg_name=$2
    local lv_name=$3
    local mount_point=$4
    local fs_type=$5

    # 参数验证
    log "开始参数验证..."
    
    if ! check_disk_device "$disk_device"; then
        return 1
    fi
    
    if ! check_mount_point "$mount_point"; then
        return 1
    fi
    
    if ! check_fs_type "$fs_type"; then
        return 1
    fi
    
    # 检查卷组名称是否合法
    if ! [[ "$vg_name" =~ ^[a-zA-Z0-9_.-]+$ ]]; then
        error "卷组名称 '$vg_name' 包含非法字符"
        return 1
    fi
    
    # 检查逻辑卷名称是否合法
    if ! [[ "$lv_name" =~ ^[a-zA-Z0-9_.-]+$ ]]; then
        error "逻辑卷名称 '$lv_name' 包含非法字符"
        return 1
    fi
    
    log "参数验证通过"

    # 计算调整后的磁盘大小（总大小减1GB）
    adjusted_size=$(get_disk_size_minus_1 "$disk_device")
    log "调整后的磁盘大小: ${adjusted_size} GiB"

    # 获取卷组中可用的物理扩展区数量
    free_pe=$(get_free_pe_count "$vg_name")
    log "当前可用 PE 数量: $free_pe"

    # 定义磁盘配置步骤数组
    # 格式: "步骤名称 '执行命令' '验证命令'"
    steps=(
        # 1. 创建磁盘分区 (使用fdisk交互式命令创建主分区并设置为LVM类型)
        "CREATE_PARTITION 'printf \"n\np\n1\n\n\nt\n8e\nw\n\" | fdisk $disk_device' '[ -e ${disk_device}1 ]'"
        
        # 2. 更新分区表
        "UPDATE_PART_TABLE 'partprobe' 'parted -s $disk_device print | grep -q \"Linux LVM\"'"
        
        # 3. 创建物理卷
        "CREATE_PV 'pvcreate ${disk_device}1' 'is_pv_created $disk_device'"
        
        # 4. 根据卷组是否存在，选择扩展或创建卷组
        "MANAGE_VG 'if is_vg_created \"$vg_name\"; then execute_if_needed \"EXTEND_VG\" \"vgextend $vg_name ${disk_device}1\" \"is_vg_extended $vg_name $disk_device\"; else execute_if_needed \"CREATE_VG\" \"vgcreate $vg_name ${disk_device}1\" \"is_vg_created $vg_name\"; fi' 'is_vg_created $vg_name && is_vg_extended $vg_name $disk_device'"
        
        # 5. 创建逻辑卷 (使用调整后的大小)
        "CREATE_LV 'lvcreate -L $(get_disk_size_minus_1 "$disk_device")G -n $lv_name $vg_name' 'is_lv_created $lv_name $vg_name'"
        
        # 6. 扩展逻辑卷至最大可用空间
        # 修改此处，增加判断逻辑
	"EXTEND_LV 'if [ $(get_free_pe_count $vg_name) -gt 0 ]; then lvresize -l +$(get_free_pe_count $vg_name) /dev/$vg_name/$lv_name; else log \"可用PE数量为0，跳过逻辑卷扩展\"; fi' 'is_lv_extended $vg_name $lv_name $(get_vg_size $vg_name)'"
        
        # 7. 创建文件系统
        "CREATE_FS 'mkfs.$fs_type /dev/$vg_name/$lv_name' 'is_fs_created $vg_name $lv_name $fs_type'"
        
        # 8. 创建挂载点目录
        "CREATE_MOUNT_POINT 'mkdir -p $mount_point' '[ -d $mount_point ]'"
        
        # 9. 挂载文件系统
        "MOUNT_FS 'mount /dev/$vg_name/$lv_name $mount_point' 'is_mounted $vg_name $lv_name $mount_point'"
        
        # 新增：调整文件系统大小
        "RESIZE_FS 'resize_fs $vg_name $lv_name $fs_type $mount_point' 'false'"
        
        # 10. 更新分区表（操作后）
        "UPDATE_PART_TABLE_AFTER 'partprobe' 'parted -s $disk_device print | grep -q \"Linux LVM\"'"
        
        # 11. 添加到fstab实现开机自动挂载
        "ADD_TO_FSTAB 'add_to_fstab $vg_name $lv_name $mount_point' 'grep -q \"$mount_point\" /etc/fstab'"
    )

    # 脚本执行开始
    log "===== 开始执行磁盘设置脚本 ====="

    # 遍历执行所有步骤
    for step in "${steps[@]}"; do
        # 解析步骤信息
        step_name="${step%% *}"  # 获取步骤名称
        echo "获取步骤名称" ${step%% *}

        remaining="${step#* }"   # 剩余部分
        echo "剩余部分" ${step#* }

        # 使用IFS分隔命令和验证部分
        IFS=\' read -r -a parts <<< "$remaining"
        command="${parts[1]}"    # 提取执行命令
        echo "提取执行命令" ${parts[1]}

        verification="${parts[3]}"  # 提取验证命令
        echo "提取验证命令" ${parts[3]}

        # 执行步骤（带状态检查和日志记录）
        execute_if_needed "$step_name" "$command" "$verification"
    done

    # 显示最终卷组信息
    log "显示卷组信息..."
    vgdisplay | tee -a "$LOG_FILE"

    log "===== 脚本执行完成！所有磁盘操作已完成（或已验证存在） ====="
}

# 主程序入口
main() {
    # 检查是否提供了帮助选项
    for arg in "$@"; do
        case "$arg" in
            -h|--help)
                show_help
                exit 0
                ;;
        esac
    done
    
    # 检查参数数量
    if [ $# -ne 5 ]; then
        error "参数数量错误，需要5个参数"
        show_help
        exit 1
    fi
    
    # 检查是否有root权限
    if [ "$(id -u)" -ne 0 ]; then
        error "此脚本需要root权限执行"
        exit 1
    fi
    
    # 执行磁盘设置
    disk_setup "$@"
}

# 调用主程序
main "$@"
