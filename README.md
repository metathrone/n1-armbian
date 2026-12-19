# 斐讯 N1 (`s905d`) 纯净旁路网关 Armbian 云编译仓库

基于 [ophub/amlogic-s9xxx-armbian](https://github.com/ophub/amlogic-s9xxx-armbian) 为家庭双宽带旁路网关节点 **Phicomm N1 (`s905d`)** 构建开箱即用的**无 Docker 极简纯净版**定制 Armbian（**Debian 13 Trixie** + `6.12.y` LTS 内核）固件。

> **架构设计**：业务容器（含 Caddy、自建国内 DERP 等）统一交由群晖 DS420+ 承载；N1 本机**不安装 Docker**，仅专注运行 **Mihomo + 网易 UU 主机加速插件**，极致降低内存占用并彻底杜绝 8GB eMMC 高频擦写磨损。

## 镜像已预置内容（对齐 `NETWORK_DEPLOY_SPEC.md`）
- **底层系统与内核**：默认基于 **Debian 13 (`trixie`)** + `6.12.y` LTS 内核，文件系统 `ext4`（兼容 `armbian-install` 写入内置 eMMC）。
- **内核转发与防非对称路由调优**：`/etc/sysctl.d/99-n1-gateway.conf`（仅开启 IPv4 转发 `ip_forward=1`、关闭 IPv6 转发、启用 `fq_codel`、关闭 `rp_filter` 与 `send_redirects`）。
- **Mihomo 核心 + 面板 + Geo 数据库 + Systemd 服务**：
  - `/usr/local/bin/mihomo`（最新版 `linux-arm64`）、`/etc/mihomo/ui/metacubexd`（`:9090/ui`）、`country.mmdb` / `geoip.dat` / `geosite.dat` / `GeoLite2-ASN.mmdb`。
  - `/etc/mihomo/config.yaml`：监听 `0.0.0.0:1053` 提供 IPv4 Fake-IP、`auto-redirect: false`、`Meta` TUN 精准接管 `198.18.0.0/15` 与 Telegram 5 段 CIDR、`exclude-interface` 避让 UU `tun163`；已内置 **`100.64.0.0/10` Tailnet 网段直连**及 **Headscale / DERP / Tailscale / `*.home.rushia.eu.org` / `*.tailnet.internal` `fake-ip-filter` 与直连白名单**，不干扰 P2P 打洞。
  - `/usr/local/bin/n1-fw-init.sh`：幂等防火墙放行，仅对 `tun+` 加速隧道做 SNAT，绝不对 `eth0` 游戏机未加速裸连流量做 `MASQUERADE`，保留真实源 IP 保护主路由 UPnP 与 FullCone NAT1。
- **网易 UU 主机加速插件源码**：已预置至 `/opt/uu-plugin-linux`（移除 `.git` 省空间）；`n1-firstboot-init.sh` 安装后自动写入 `/etc/uu/uu.conf`（`GATEWAY=1`、`MASQUERADE=0`、`DNS=0`）并停用 `uu-dns`，防止 `UU_GW_NAT` 覆写游戏机真实源 IP 及重复监听 `:53`。
- **一键首启脚本**：`/usr/local/bin/n1-firstboot-init.sh`（自动固定公共 DNS `223.5.5.5`/`119.29.29.29`、加载 sysctl、校验并启动 Mihomo、安装并调优 UU 插件，可选 `--apply-ip` 切换业务 IP `192.168.88.2/24` + 心跳副 IP `192.168.88.202/24`）。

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
