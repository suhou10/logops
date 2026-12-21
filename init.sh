#!/bin/bash
set -euo pipefail

# 项目根目录
PROJ_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ENV_FILE="${PROJ_ROOT}/.env"
ENV_EXAMPLE="${PROJ_ROOT}/.env.example"

# 依赖检查
check_dep(){
	if ! command -v "$1" &> /dev/null; then
		echo "[ERROR] 缺少依赖: $1 , 请先安装"
		exit 1
	fi


}


echo "[INFO] checking system dependencies..."
check_dep docker
check_dep awk
check_dep curl

if ! docker compose version &> /dev/null; then
	echo "[ERROR] lack docker compose plugin,please install docker-compose-plugin"
	exit 1
fi

# create directory
echo "[INFO] creating directory structure"
mkdir -p "${PROJ_ROOT}/data/logs"
mkdir -p "${PROJ_ROOT}/out"
mkdir -p "${PROJ_ROOT}/conf"

# Idempotent generation of .env; skip if already exists
if [[ -f "${ENV_FILE}" ]]; then
	echo "[INFO] .env file already exitsting,skip generation"
else
	echo "[INFO] generate .env file"
	# Copy template and fill in random password
	cp "${ENV_EXAMPLE}" "${ENV_FILE}"
	RAND_PASS=$(head -c 16 /dev/urandom.*| base 64 | tr -dr 'a-zA-Z0-9')
	sed -i.bak "s|WEB_PASSWORD=.*|WEB_PASSWORD=${RAND_PASS}|g" "${ENV_FILE}"
	rm -f "${ENV_FILE}.bak"
fi

echo "[SUCCESS] Initialization finished!"
echo "[TIP] configure file: ${ENV_FILE}"
exit 0

