#!/bin/bash
# N1 首次启动一键初始化脚本（写入 eMMC 后执行，无 Docker 纯净旁路网关版）：
#   1. 固定本机公共 DNS (223.5.5.5 / 119.29.29.29) 与 sysctl 网关参数
#   2. 校验并启动 mihomo 服务与应用幂等防火墙规则
#   3. 安装 oexi/uu-plugin-linux 主机加速插件 (源码已预置在 /opt/uu-plugin-linux)
#   4. 如传入 --apply-ip，自动将 eth0 静态 IP 切换至 192.168.88.2/24 + 心跳副 IP 192.168.88.202/24
set -euo pipefail

GH_PROXY="https://ghfast.top/"

echo "[1/3] 固定本机公共 DNS 并加载 sysctl..."
rm -f /etc/resolv.conf
cat << 'EOF' > /etc/resolv.conf
nameserver 223.5.5.5
nameserver 119.29.29.29
EOF
sysctl --system >/dev/null

echo "[2/3] 校验并启动 Mihomo 服务..."
/usr/local/bin/mihomo -t -d /etc/mihomo || echo "⚠️ 请先在 /etc/mihomo/config.yaml 填入真实订阅链接 (REPLACE_WITH_SUB_URL_1) 后执行 systemctl restart mihomo"
systemctl daemon-reload
systemctl enable --now mihomo || true

echo "[3/3] 安装 oexi/uu-plugin-linux 主机加速插件并按旁路架构调优 /etc/uu/uu.conf..."
if [ -d /opt/uu-plugin-linux ]; then
  cd /opt/uu-plugin-linux
  sed -i "s|https://github.com|${GH_PROXY}https://github.com|g" install.sh 2>/dev/null || true
  sed -i "s|https://raw.githubusercontent.com|${GH_PROXY}https://raw.githubusercontent.com|g" install.sh 2>/dev/null || true
  chmod +x install.sh
  ./install.sh

  # 关闭 UU 默认对 eth0 的 MASQUERADE（防止破坏游戏机原源 IP 回主路由与 UPnP/FullCone NAT1；tun+ SNAT 由 n1-fw-init.sh 精准接管）
  # 关闭 UU 内置 dnsmasq（游戏机 DNS 统一由主路由 AX6000 AGH -> AtomDNS :5336 屏蔽 AAAA/HTTPS 后提供真实 IP）
  if [ -f /etc/uu/uu.conf ]; then
    sed -i 's/^GATEWAY=.*/GATEWAY=1/' /etc/uu/uu.conf
    sed -i 's/^MASQUERADE=.*/MASQUERADE=0/' /etc/uu/uu.conf
    sed -i 's/^DNS=.*/DNS=0/' /etc/uu/uu.conf
    systemctl disable --now uu-dns 2>/dev/null || true
    systemctl restart uu || true
  fi
fi

if [ "${1:-}" = "--apply-ip" ]; then
  echo "[可选] 切换 eth0 静态 IP 至 192.168.88.2/24 + 心跳副 IP 192.168.88.202/24..."
  CONN_NAME=$(nmcli -t -f NAME,DEVICE con show --active | awk -F: '$2=="eth0"{print $1; exit}')
  CONN_NAME="${CONN_NAME:-Wired connection 1}"
  nohup sh -c "sleep 2 && nmcli connection modify \"${CONN_NAME}\" ipv4.method manual ipv4.addresses \"192.168.88.2/24,192.168.88.202/24\" ipv4.gateway 192.168.88.1 ipv4.dns \"223.5.5.5,119.29.29.29\" && nmcli connection up \"${CONN_NAME}\"" >/dev/null 2>&1 &
  echo "✅ 网络切换命令已后台触发，2 秒后请通过 192.168.88.2 重新 SSH 连接。"
fi

echo "🎉 N1 纯净旁路网关初始化完成！MetaCubeXD 面板：http://192.168.88.2:9090/ui"
