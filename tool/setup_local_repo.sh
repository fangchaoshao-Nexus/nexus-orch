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

# 设置错误处理，确保命令顺序执行
set -euo pipefail
# 定义状态文件位置
STATE_FILE="/var/log/setup_local_repo.state"
mkdir -p "$(dirname "$STATE_FILE")"
# 检查命令是否已执行的函数
check_state() {
  grep -q "^$1$" "$STATE_FILE" 2>/dev/null
}
# 标记命令已执行的函数
mark_done() {
  echo "$1" >> "$STATE_FILE"
  echo "[$1] 操作已完成"
}
# 创建挂载点（如果不存在）
echo "检查挂载点状态..."
if ! check_state "MKDIR_CDROM"; then
  if [ ! -d "/mnt/cdrom" ]; then
    echo "正在创建挂载点..."
    mkdir /mnt/cdrom
  else
    echo "挂载点已存在，跳过创建"
  fi
  mark_done "MKDIR_CDROM"
fi
# 挂载ISO文件（如果未挂载）
echo "检查ISO挂载状态..."
if ! check_state "MOUNT_ISO"; then
  if ! mountpoint -q /mnt/cdrom; then
    echo "正在挂载ISO镜像..."
    mount -o loop /root/Kylin-Server-10-SP2-aarch64-Release-Build09-20210524.iso /mnt/cdrom
  else
    echo "ISO已挂载，跳过挂载操作"
  fi
  mark_done "MOUNT_ISO"
fi
# 创建repo文件（如果不存在）
echo "检查yum源配置文件状态..."
if ! check_state "CREATE_REPO"; then
  if [ ! -f "/etc/yum.repos.d/kylin_x86_64.repo" ]; then
    echo "正在创建yum源配置文件..."
    touch /etc/yum.repos.d/kylin_x86_64.repo
  else
    echo "repo文件已存在，跳过创建"
  fi
  mark_done "CREATE_REPO"
fi
# 注释掉原有repo内容并备份（如果未处理，跳过[ks10-adv-local]整个段落）
echo "检查repo文件注释状态..."
if ! check_state "COMMENT_REPO"; then
  if [ ! -f "/etc/yum.repos.d/kylin_x86_64.repo.bak" ]; then
    echo "正在备份并注释原有yum源配置..."
    sed -i.bak '/^\[ks10-adv-local\]/,/^\[.*\]/! s/^/#/' /etc/yum.repos.d/kylin_x86_64.repo
  else
    echo "repo文件已处理，跳过注释操作"
  fi
  mark_done "COMMENT_REPO"
fi
# 添加新的本地源配置（如果未添加）
echo "检查本地ISO源配置状态..."
if ! check_state "ADD_LOCAL_REPO"; then
  if ! grep -q "\[ks10-adv-local\]" /etc/yum.repos.d/kylin_x86_64.repo; then
    echo "正在添加本地ISO源配置..."
    cat << EOF >> /etc/yum.repos.d/kylin_x86_64.repo
[ks10-adv-local]
name=Kylin Linux Advanced Server 10 - Local
baseurl=file:///mnt/cdrom
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-kylin
enabled=1
EOF
  else
    echo "本地源配置已存在，跳过重写"
  fi
  mark_done "ADD_LOCAL_REPO"
fi
echo "脚本执行完成！已成功配置本地ISO源（或已完成配置）。"
