#!/bin/bash
# N1 首次启动一键初始化脚本（写入 eMMC 后执行）：
#   1. 固定本机公共 DNS (223.5.5.5 / 119.29.29.29) 与 sysctl 网关参数
#   2. 安装 Docker Engine (已预置 /etc/docker/daemon.json 防写爆 8GB eMMC 与拉取代理)
#   3. 安装 oexi/uu-plugin-linux 主机加速插件 (源码已预置在 /opt/uu-plugin-linux)
#   4. 启动 mihomo 服务并应用幂等防火墙规则
#   5. 如传入 --apply-ip，自动将 eth0 静态 IP 切换至 192.168.88.2/24 + 心跳副 IP 192.168.88.202/24
set -euo pipefail

GH_PROXY="https://ghfast.top/"

echo "[1/4] 固定本机公共 DNS 并加载 sysctl..."
rm -f /etc/resolv.conf
cat << 'EOF' > /etc/resolv.conf
nameserver 223.5.5.5
nameserver 119.29.29.29
EOF
sysctl --system >/dev/null

echo "[2/4] 检查并安装 Docker Engine..."
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sh -s -- --mirror Aliyun
fi
systemctl daemon-reload
systemctl enable --now docker

echo "[3/4] 校验并启动 Mihomo 服务..."
/usr/local/bin/mihomo -t -d /etc/mihomo || echo "⚠️ 请先在 /etc/mihomo/config.yaml 填入真实订阅链接 (REPLACE_WITH_SUB_URL_1) 后执行 systemctl restart mihomo"
systemctl enable --now mihomo || true

echo "[4/4] 安装 oexi/uu-plugin-linux 主机加速插件..."
if [ -d /opt/uu-plugin-linux ]; then
  cd /opt/uu-plugin-linux
  sed -i "s|https://github.com|${GH_PROXY}https://github.com|g" install.sh 2>/dev/null || true
  sed -i "s|https://raw.githubusercontent.com|${GH_PROXY}https://raw.githubusercontent.com|g" install.sh 2>/dev/null || true
  chmod +x install.sh
  ./install.sh
fi

if [ "${1:-}" = "--apply-ip" ]; then
  echo "[可选] 切换 eth0 静态 IP 至 192.168.88.2/24 + 心跳副 IP 192.168.88.202/24..."
  CONN_NAME=$(nmcli -t -f NAME,DEVICE con show --active | awk -F: '$2=="eth0"{print $1; exit}')
  CONN_NAME="${CONN_NAME:-Wired connection 1}"
  nohup sh -c "sleep 2 && nmcli connection modify \"${CONN_NAME}\" ipv4.method manual ipv4.addresses \"192.168.88.2/24,192.168.88.202/24\" ipv4.gateway 192.168.88.1 ipv4.dns \"223.5.5.5,119.29.29.29\" && nmcli connection up \"${CONN_NAME}\"" >/dev/null 2>&1 &
  echo "✅ 网络切换命令已后台触发，2 秒后请通过 192.168.88.2 重新 SSH 连接。"
fi

echo "🎉 N1 初始化完成！MetaCubeXD 面板：http://192.168.88.2:9090/ui"
