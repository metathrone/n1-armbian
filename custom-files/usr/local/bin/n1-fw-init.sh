#!/bin/sh
iptables -C FORWARD -i eth0 -j ACCEPT 2>/dev/null || iptables -I FORWARD -i eth0 -j ACCEPT
iptables -C FORWARD -o eth0 -j ACCEPT 2>/dev/null || iptables -I FORWARD -o eth0 -j ACCEPT
iptables -C FORWARD -i tun+ -j ACCEPT 2>/dev/null || iptables -I FORWARD -i tun+ -j ACCEPT
iptables -C FORWARD -o tun+ -j ACCEPT 2>/dev/null || iptables -I FORWARD -o tun+ -j ACCEPT
iptables -C DOCKER-USER -j ACCEPT 2>/dev/null || iptables -I DOCKER-USER -j ACCEPT 2>/dev/null || true
# 仅对命中 UU 加速进入 tun163 等隧道接口的流量做 SNAT；绝不对 eth0 直转回主路由的未加速游戏机流量做 MASQUERADE
iptables -t nat -C POSTROUTING -o tun+ -j MASQUERADE 2>/dev/null || iptables -t nat -A POSTROUTING -o tun+ -j MASQUERADE
