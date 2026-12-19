# 斐讯 N1 (`s905d`) 纯净旁路网关 Armbian 云编译仓库

基于 [ophub/amlogic-s9xxx-armbian](https://github.com/ophub/amlogic-s9xxx-armbian) 为家庭双宽带旁路网关节点 **Phicomm N1 (`s905d`)** 构建开箱即用的**无 Docker 极简纯净版**定制 Armbian（Debian Bookworm）固件。

> **架构设计**：业务容器统一交由 NAS（如群晖 DS420+）承载；N1 本机**不安装 Docker**，仅专注运行 **Mihomo + 网易 UU 主机加速插件**，极致降低内存占用并彻底杜绝 8GB eMMC 高频擦写磨损。

## 镜像已预置内容（对齐 `NETWORK_DEPLOY_SPEC.md`）
- **内核转发与防非对称路由调优**：`/etc/sysctl.d/99-n1-gateway.conf`（仅开启 IPv4 转发、关闭 IPv6 转发、关闭 `rp_filter` 与 `send_redirects`）
- **Mihomo 核心 + 面板 + Geo 数据库 + Systemd 服务**：
  - `/usr/local/bin/mihomo`（最新版 `linux-arm64`）、`/etc/mihomo/ui/metacubexd`（`:9090/ui`）、`country.mmdb` / `geoip.dat` / `geosite.dat` / `GeoLite2-ASN.mmdb`
  - `/etc/mihomo/config.yaml`（`0.0.0.0:1053` Fake-IP、`auto-redirect: false`、`Meta` TUN 精准接管 `198.18.0.0/15` 与 Telegram 5 段 CIDR、`exclude-interface` 避让 UU `tun163`、内置 `100.64.0.0/10` 及 Headscale/Tailscale 域名直连防打洞干扰）
  - `/usr/local/bin/n1-fw-init.sh`（幂等防火墙放行，仅对 `tun+` 做 SNAT，不对 `eth0` 游戏机裸连流量做 `MASQUERADE` 以保护主路由 UPnP 与 FullCone NAT1）
- **网易 UU 主机加速插件源码**：已预置至 `/opt/uu-plugin-linux`，`n1-firstboot-init.sh` 安装后自动写入 `/etc/uu/uu.conf`（`MASQUERADE=0`、`DNS=0`）并停用 `uu-dns`，防止 `UU_GW_NAT` 覆写游戏机真实源 IP
- **一键首启脚本**：`/usr/local/bin/n1-firstboot-init.sh`

## 刷机后使用步骤
1. 从本仓库 **Releases** 下载最新镜像写入 U 盘启动 N1（默认账号 `root` / `1234`），执行 `armbian-install` 写入内置 eMMC（选 `101` Phicomm N1 + `ext4`）。
2. 编辑 `/etc/mihomo/config.yaml` 替换 `REPLACE_WITH_SUB_URL_1` 为你的真实订阅链接。
3. 执行一键初始化脚本启动 Mihomo 并完成 UU 插件安装（若主路由已切换至 `192.168.88.1`，加 `--apply-ip` 即可同时切至 `192.168.88.2` + 心跳副 IP `192.168.88.202`）：
   ```bash
   n1-firstboot-init.sh
   # 或连同静态 IP 一步切换：
   n1-firstboot-init.sh --apply-ip
   ```

## 云编译与发布策略
- **仅手动触发**（`workflow_dispatch`，无定时编译）。
- **GitHub Releases 仅保留最新制品**，每次发布新版本后自动清理旧 Release 与对应 Git Tag。
