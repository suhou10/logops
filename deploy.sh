#!/bin/bash
set -euo pipefail

PROJ_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ENV_FILE="${PROJ_ROOT}/.env"

if [[ ! -f "${ENV_FILE}" ]]; then
    echo "[ERROR] .env 不存在，请先执行 ./init.sh"
    exit 1
fi
# shellcheck source=.env
source "${ENV_FILE}"

cd "${PROJ_ROOT}"

echo "[STEP1] 构建镜像"
docker compose build

echo "[STEP2] 启动服务"
docker compose up -d

echo "[STEP3] 等待web容器变为healthy，超时120s"
WAIT_SEC=0
while true; do
    if docker compose ps web | grep -q "healthy"; then
        break
    fi
    sleep 3
    WAIT_SEC=$((WAIT_SEC+3))
    if [[ ${WAIT_SEC} -ge 120 ]]; then
        echo "[ERROR] 健康检查超时！"
        exit 1
    fi
done

echo "[STEP4] 执行日志分析"
"${PROJ_ROOT}/analyze.sh"

echo "[SUCCESS] 部署完成！"
echo "访问地址：http://127.0.0.1:${WEB_PORT}"
exit 0

