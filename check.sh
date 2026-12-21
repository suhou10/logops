#!/bin/bash
set -euo pipefail

PROJ_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ENV_FILE="${PROJ_ROOT}/.env"
ALERT_LOG="${PROJ_ROOT}/out/alert.log"

# 加载环境变量
# shellcheck source=.env
source "${ENV_FILE}"

ALERT=0
NOW=$(date '+%Y-%m-%d %H:%M:%S')

echo "[INFO] 巡检开始 ${NOW}"

# 内存使用率
MEM_USED=$(free | awk '/Mem/{printf("%.0f", $3/$2*100)}')
if (( MEM_USED >= MEM_THRESHOLD )); then
    echo "[ALERT ${NOW}] 内存使用率 ${MEM_USED}%，超过阈值 ${MEM_THRESHOLD}%" >> "${ALERT_LOG}"
    ALERT=1
fi

# 磁盘使用率
DISK_USED=$(df -P "${PROJ_ROOT}" | awk 'NR==2 {print $5}' | tr -d '%')
if (( DISK_USED >= DISK_THRESHOLD )); then
    echo "[ALERT ${NOW}] 磁盘使用率 ${DISK_USED}%，超过阈值 ${DISK_THRESHOLD}%" >> "${ALERT_LOG}"
    ALERT=1
fi

# 检查web容器状态
if ! docker compose ps web | grep -q "healthy"; then
    echo "[ALERT ${NOW}] web容器状态异常，非healthy" >> "${ALERT_LOG}"
    ALERT=1
fi

if [[ ${ALERT} -eq 1 ]]; then
    echo "[WARN] 检测到告警，详情见 ${ALERT_LOG}"
    exit 1
else
    echo "[OK] 全部巡检项正常"
    exit 0
fi

