FROM nginx:alpine

# 创建普通用户
RUN addgroup -g 1001 appgroup && \
    adduser -G appgroup -g "appuser" -u 1001 -D appuser

# 把报告目录挂载到nginx站点目录
RUN mkdir -p /usr/share/nginx/html/out
COPY ./out /usr/share/nginx/html/out

EXPOSE 80
HEALTHCHECK --interval=5s --timeout=3s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:80 || exit 1
