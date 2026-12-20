#!/bin/sh
# ShellCrash (Clash / Mihomo) KoolCenter SoftCenter Installer
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'
DIR=$(cd $(dirname $0); pwd)
CRASHDIR="/jffs/ShellCrash"

detect_cpucore() {
	local arch=$(uname -m)
	case "$arch" in
		aarch64|arm64) echo "arm64" ;;
		armv7*)
			if grep -qiE "vfp|neon" /proc/cpuinfo 2>/dev/null; then
				echo "armv7"
			else
				echo "armv5"
			fi
			;;
		armv5*|armv6*) echo "armv5" ;;
		x86_64) echo "amd64" ;;
		*) echo "armv5" ;;
	esac
}

echo_date "开始安装 ShellCrash (Clash / Mihomo) 软件中心 GUI 插件..."

# 1. Install KoolCenter GUI files
cp -rf "$DIR/webs/"* /koolshare/webs/
cp -rf "$DIR/scripts/"* /koolshare/scripts/
cp -rf "$DIR/res/"* /koolshare/res/
cp -f "$DIR/uninstall.sh" /koolshare/scripts/uninstall_shellcrash.sh
chmod 755 /koolshare/scripts/shellcrash_config.sh /koolshare/scripts/uninstall_shellcrash.sh
chmod 644 /koolshare/webs/Module_shellcrash.asp /koolshare/res/icon-shellcrash.png

# 2. Detect CPU architecture
CPUCORE=$(detect_cpucore)
echo_date "检测到路由器架构: $(uname -m) -> 自动匹配内核架构: ${CPUCORE}"

# 3. Auto-install ShellCrash core framework if missing
if [ ! -f "$CRASHDIR/start.sh" ]; then
	echo_date "未检测到 /jffs/ShellCrash，正在自动下载初始化 ShellCrash 框架..."
	mkdir -p "$CRASHDIR"
	curl -kfsSL --connect-timeout 15 -m 60 "https://fastly.jsdelivr.net/gh/juewuy/ShellCrash@master/ShellCrash.tar.gz" -o /tmp/ShellCrash.tar.gz
	if [ $? -eq 0 ] && [ -s /tmp/ShellCrash.tar.gz ]; then
		tar -zxf /tmp/ShellCrash.tar.gz -C "$CRASHDIR"
		rm -f /tmp/ShellCrash.tar.gz
		chmod +x "$CRASHDIR"/*.sh "$CRASHDIR"/menus/*.sh "$CRASHDIR"/starts/*.sh 2>/dev/null
		CRASHDIR="$CRASHDIR" systype="asusrouter" initdir="/jffs/scripts/nat-start" my_alias="crash" \
			url="https://fastly.jsdelivr.net/gh/juewuy/ShellCrash@master" language="chs" \
			sh "$CRASHDIR/init.sh" >/dev/null 2>&1
		echo_date "ShellCrash 框架初始化完成！"
	else
		echo_date "[提示] ShellCrash 框架在线下载失败，您可稍后通过 SSH 手动安装。"
	fi
fi

# 4. Auto-download Mihomo core & MetaCubeXD dashboard if missing
if [ ! -f "$CRASHDIR/CrashCore.tar.gz" ] && [ ! -f "$CRASHDIR/CrashCore" ]; then
	echo_date "正在下载 Mihomo (${CPUCORE}) 内核..."
	curl -kfsSL --connect-timeout 15 -m 90 "https://fastly.jsdelivr.net/gh/juewuy/ShellCrash@update/bin/meta/clash-linux-${CPUCORE}.tar.gz" -o "$CRASHDIR/CrashCore.tar.gz"
	if [ $? -eq 0 ] && [ -s "$CRASHDIR/CrashCore.tar.gz" ]; then
		echo_date "Mihomo (${CPUCORE}) 内核下载成功！"
	else
		rm -f "$CRASHDIR/CrashCore.tar.gz"
		echo_date "[提示] 内核下载失败，请检查外网连接后在 SSH 中运行 crash 下载。"
	fi
fi

if [ ! -d "$CRASHDIR/ui" ] || [ -z "$(ls -A $CRASHDIR/ui 2>/dev/null)" ]; then
	echo_date "正在下载 MetaCubeXD 本地 Web 节点面板..."
	mkdir -p "$CRASHDIR/ui"
	curl -kfsSL --connect-timeout 15 -m 60 "https://fastly.jsdelivr.net/gh/juewuy/ShellCrash@update/bin/dashboard/meta_xd.tar.gz" -o /tmp/meta_xd.tar.gz
	if [ $? -eq 0 ] && [ -s /tmp/meta_xd.tar.gz ]; then
		tar -zxf /tmp/meta_xd.tar.gz -C "$CRASHDIR/ui"
		rm -f /tmp/meta_xd.tar.gz
		echo_date "MetaCubeXD 面板安装完成！"
	fi
fi

# 5. Register SoftCenter metadata & default dbus config
VER=$(cat "$DIR/version" 2>/dev/null || echo "1.0.0")
dbus set softcenter_module_shellcrash_name=shellcrash
dbus set softcenter_module_shellcrash_title="ShellCrash"
dbus set softcenter_module_shellcrash_description="路由器版Clash与Mihomo图形管理中心"
dbus set softcenter_module_shellcrash_version="$VER"
dbus set softcenter_module_shellcrash_install="1"
dbus set softcenter_module_shellcrash_home_url="Module_shellcrash.asp"

[ -z "$(dbus get shellcrash_autostart)" ] && dbus set shellcrash_autostart="1"
[ -z "$(dbus get shellcrash_redir_mod)" ] && dbus set shellcrash_redir_mod="Redir"
[ -z "$(dbus get shellcrash_dns_mod)" ] && dbus set shellcrash_dns_mod="fake-ip"
[ -z "$(dbus get shellcrash_common_ports)" ] && dbus set shellcrash_common_ports="ON"
[ -z "$(dbus get shellcrash_cn_ip_route)" ] && dbus set shellcrash_cn_ip_route="ON"
[ -z "$(dbus get shellcrash_db_port)" ] && dbus set shellcrash_db_port="9999"
dbus set shellcrash_cpucore="$CPUCORE"

echo_date "ShellCrash 软件中心 GUI 插件 (v${VER}) 安装完成！请刷新软件中心页面使用。"
rm -rf /tmp/shellcrash* >/dev/null 2>&1
exit 0
