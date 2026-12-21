#!/bin/bash

set -euo pipefail

PROJ_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
LOG_PATH="${PROJ_ROOT}/data/logs/access.log"
OUT_MD="${PROJ_ROOT}/out/report.md"
OUT_CSV="${PROJ_ROOT}/out/summary.csv"
TOP_N=10

usage() {
cat <<EOF
Usage: $0 [OPTIONS]
  --log FILE   指定日志文件，默认 ${LOG_PATH}
  --top N      TOP-N 页面，默认 ${TOP_N}
  --out DIR    输出目录，默认 ${PROJ_ROOT}/out
  --help       打印帮助
EOF
    exit 2
}

# 参数解析
while [[ $# -gt 0 ]]; do
    case "$1" in
        --log) LOG_PATH="$2"; shift 2 ;;
        --top) TOP_N="$2"; shift 2 ;;
        --out) OUT_DIR="$2"; shift 2 ;;
        --help) usage ;;
        *) echo "[ERROR] 未知参数 $1"; usage ;;
    esac
done

OUT_DIR=${OUT_DIR:-"${PROJ_ROOT}/out"}
OUT_MD="${OUT_DIR}/report.md"
OUT_CSV="${OUT_DIR}/summary.csv"

if [[ ! -f "${LOG_PATH}" ]]; then
    echo "[ERROR] 日志文件 ${LOG_PATH} 不存在"
    exit 1
fi

mkdir -p "${OUT_DIR}"

echo "[INFO] 开始分析日志：${LOG_PATH}"

# 指标计算
TOTAL=$(wc -l < "${LOG_PATH}")
UNIQ_IP=$(awk '{print $1}' "${LOG_PATH}" | sort -u | wc -l)
TOP_PAGE=$(awk '{print $7}' "${LOG_PATH}" | sort | uniq -c | sort -nr | head -n "${TOP_N}")
CODE_STAT=$(awk '{print $9}' "${LOG_PATH}" | grep -E '^[0-9]+$' | sort | uniq -c | sort -nr)
ERR_5XX=$(awk '$9 ~ /^5[0-9][0-9]$/ {print $0}' "${LOG_PATH}")
HOUR_STAT=$(awk '{print substr($4,14,2)}' "${LOG_PATH}" | sort | uniq -c)

# 写入 Markdown 报告
cat > "${OUT_MD}" <<MD
# 访问日志分析报告
日志文件：\`${LOG_PATH}\`
统计时间：$(date '+%Y-%m-%d %H:%M:%S')

## 基础统计
| 指标 | 数值 |
| ---- | ---- |
| 总请求 | ${TOTAL} |
| 独立IP | ${UNIQ_IP} |

## 状态码分布
\`\`\`
${CODE_STAT}
\`\`\`

## TOP-${TOP_N} 访问页面
\`\`\`
${TOP_PAGE}
\`\`\`

## 按小时访问量
\`\`\`
${HOUR_STAT}
\`\`\`

## 5xx错误明细
\`\`\`
${ERR_5XX}
\`\`\`
MD

# 写入CSV摘要
cat > "${OUT_CSV}" <<CSV
item,value
total_req,${TOTAL}
unique_ip,${UNIQ_IP}
CSV

echo "[SUCCESS] 分析完成！"
echo "MD报告：${OUT_MD}"
echo "CSV摘要：${OUT_CSV}"
exit 0

