#!/bin/bash
# ============================================================
# 甲骨文云开启 root 密码登录脚本
# 适用于 Ubuntu / Debian / CentOS / Oracle Linux
# 作者: ChatGPT（晓龙定制版）
# ============================================================

set -e

echo "=== 🚀 正在启用 root 密码登录... ==="

# 检查是否是 root
if [ "$(id -u)" -ne 0 ]; then
  echo "请使用 root 或 sudo 运行此脚本。"
  exit 1
fi

# 检测系统类型
if [ -f /etc/os-release ]; then
  . /etc/os-release
  OS=$ID
else
  OS=$(uname -s)
fi

echo "检测到系统: $OS"

# 设置 root 密码
echo "请输入要设置的 root 密码（输入后不会显示）："
read -s ROOT_PASS
echo "root:$ROOT_PASS" | chpasswd
echo "✅ root 密码已更新。"

# 修改 SSH 配置
SSHD_CONFIG="/etc/ssh/sshd_config"
if [ ! -f "$SSHD_CONFIG" ]; then
  echo "❌ 找不到 SSH 配置文件: $SSHD_CONFIG"
  exit 1
fi

sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' $SSHD_CONFIG
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' $SSHD_CONFIG
sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' $SSHD_CONFIG

# Ubuntu 特殊情况：部分版本 SSHD 配置在 sshd_config.d/ 目录下
if [ -d /etc/ssh/sshd_config.d ]; then
  echo "PermitRootLogin yes" > /etc/ssh/sshd_config.d/01-root-login.conf
  echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config.d/01-root-login.conf
fi

# 重启 SSH 服务
if systemctl list-units --type=service | grep -q sshd; then
  systemctl restart sshd
else
  systemctl restart ssh
fi

# 开放 22 端口
if command -v firewall-cmd &>/dev/null; then
  firewall-cmd --permanent --add-service=ssh || true
  firewall-cmd --reload || true
fi

# 输出结果
echo "=== ✅ 设置完成 ==="
echo "您现在可以使用以下方式登录："
echo ""
echo "ssh root@<实例公网IP>"
echo "密码：$ROOT_PASS"
echo ""
echo "⚠️ 请务必妥善保管密码，并确保 Oracle 控制台安全组已开放 TCP 22 端口。"
