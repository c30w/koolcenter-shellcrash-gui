#!/bin/sh
# ShellCrash (Clash / Mihomo) KoolCenter SoftCenter Backend Script v1.1.0
source /koolshare/scripts/base.sh
eval $(dbus export shellcrash_)

CRASHDIR="/jffs/ShellCrash"
CFG="$CRASHDIR/configs/ShellCrash.cfg"
YAML_DIR="$CRASHDIR/yamls"
YAML_FILE="$YAML_DIR/config.yaml"
MAC_FILE="$CRASHDIR/configs/mac"
IP_FILE="$CRASHDIR/configs/ip_filter"
UI_CFG="$CRASHDIR/ui/config.js"
LOG_FILE="/tmp/upload/shellcrash_log.txt"
mkdir -p /tmp/upload "$YAML_DIR" "$CRASHDIR/configs" "$CRASHDIR/ui"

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

log_msg() {
	echo "【$(date '+%Y-%m-%d %H:%M:%S')】: $1" >> "$LOG_FILE"
}

set_cfg() {
	local key="$1"
	local val="$2"
	[ -f "$CFG" ] || touch "$CFG"
	sed -i "/^${key}=/d" "$CFG"
	echo "${key}=${val}" >> "$CFG"
}

write_ui_config() {
	local lang="${shellcrash_ui_lang:-zh}"
	local port="${shellcrash_db_port:-9999}"
	cat << EOF > "$UI_CFG"
(function() {
  var desiredLang = "${lang}";
  if (desiredLang && document.cookie.indexOf("metacubexd_lang=") === -1) {
    document.cookie = "metacubexd_lang=" + desiredLang + "; path=/; max-age=31536000";
  }
  window.__METACUBEXD_CONFIG__ = {
    defaultBackendURL: window.location.protocol + "//" + window.location.hostname + ":" + (window.location.port || "${port}"),
    githubToken: ""
  };
})();
EOF
}

apply_device_filter() {
	local mode="${shellcrash_filter_mode:-all}"
	local raw_list="${shellcrash_filter_list:-}"
	: > "$MAC_FILE"
	: > "$IP_FILE"

	if [ "$mode" = "all" ]; then
		set_cfg "macfilter_type" "'黑名单'"
		return 0
	fi

	if [ "$mode" = "whitelist" ]; then
		set_cfg "macfilter_type" "'白名单'"
	else
		set_cfg "macfilter_type" "'黑名单'"
	fi

	# Parse comma/newline/space separated MACs and IPs
	for item in $(echo "$raw_list" | tr ',;\r\n' '   '); do
		if echo "$item" | grep -qE '^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$'; then
			echo "$item" | tr 'A-F' 'a-f' >> "$MAC_FILE"
		elif echo "$item" | grep -qE '^[0-9]{1,3}(\.[0-9]{1,3}){3}(/[0-9]{1,2})?$'; then
			echo "$item" >> "$IP_FILE"
		fi
	done
	sort -u "$MAC_FILE" -o "$MAC_FILE" 2>/dev/null
	sort -u "$IP_FILE" -o "$IP_FILE" 2>/dev/null
}

apply_settings() {
	local cpucore="${shellcrash_cpucore:-$(detect_cpucore)}"
	local redir_mod="${shellcrash_redir_mod:-Redir}"
	[ "$redir_mod" = "Mixed" ] && redir_mod="Mix"
	local dns_mod="${shellcrash_dns_mod:-fake-ip}"
	local common_ports="${shellcrash_common_ports:-ON}"
	local cn_ip_route="${shellcrash_cn_ip_route:-ON}"
	local db_port="${shellcrash_db_port:-9999}"
	local secret="${shellcrash_secret:-}"
	local autostart="${shellcrash_autostart:-1}"
	local filter_mode="${shellcrash_filter_mode:-all}"
	local ui_lang="${shellcrash_ui_lang:-zh}"

	# Ensure TUN kernel module is loaded when using Tun or Mix
	if [ "$redir_mod" = "Tun" ] || [ "$redir_mod" = "Mix" ]; then
		modprobe tun >/dev/null 2>&1
	fi

	set_cfg "cpucore" "$cpucore"
	set_cfg "crashcore" "meta"
	set_cfg "zip_type" "tar.gz"
	sed -i "/^disoverride=/d" "$CFG" 2>/dev/null
	set_cfg "redir_mod" "$redir_mod"
	set_cfg "dns_mod" "$dns_mod"
	set_cfg "common_ports" "$common_ports"
	set_cfg "cn_ip_route" "$cn_ip_route"
	set_cfg "db_port" "$db_port"
	if [ -n "$secret" ]; then
		set_cfg "secret" "$secret"
	else
		sed -i "/^secret=/d" "$CFG" 2>/dev/null
	fi
	if [ -n "$shellcrash_sub_url" ]; then
		sed -i "/^Url=/d" "$CFG" 2>/dev/null
		echo "Url='${shellcrash_sub_url}'" >> "$CFG"
	fi
	if [ "$autostart" = "1" ]; then
		set_cfg "start_old" "ON"
		if [ -f /jffs/scripts/nat-start ] && ! grep -q "ShellCrash" /jffs/scripts/nat-start; then
			echo "/jffs/ShellCrash/starts/general_init.sh & #ShellCrash初始化脚本" >> /jffs/scripts/nat-start
		fi
	else
		set_cfg "start_old" "OFF"
	fi

	apply_device_filter
	write_ui_config

	local mac_cnt=$(wc -l < "$MAC_FILE" 2>/dev/null || echo 0)
	local ip_cnt=$(wc -l < "$IP_FILE" 2>/dev/null || echo 0)
	log_msg "配置已保存（模式: ${redir_mod}, DNS: ${dns_mod}, 设备分流: ${filter_mode} [MAC:${mac_cnt}/IP:${ip_cnt}], 面板语言: ${ui_lang}）"
}

get_lan_devices() {
	local out=""
	local tmp="/tmp/sc_lan_devs.txt"
	: > "$tmp"

	# 1. From dnsmasq DHCP leases (mac ip hostname)
	if [ -f /var/lib/misc/dnsmasq.leases ]; then
		awk '{
			mac=tolower($2); ip=$3; host=$4;
			if (host == "*" || host == "") host="未知设备";
			print ip "|" mac "|" host
		}' /var/lib/misc/dnsmasq.leases >> "$tmp"
	fi

	# 2. Supplement from br0 ARP table
	arp -a 2>/dev/null | grep " on br0" | while read -r line; do
		local ip=$(echo "$line" | sed -n 's/.*(\([0-9.]*\)).*/\1/p')
		local mac=$(echo "$line" | sed -n 's/.*at \([0-9a-fA-F:]*\).*/\1/p' | tr 'A-F' 'a-f')
		if [ -n "$ip" ] && [ -n "$mac" ] && ! grep -qi "$mac" "$tmp"; then
			echo "${ip}|${mac}|局域网设备" >> "$tmp"
		fi
	done

	out=$(sort -u "$tmp" | tr '\n' ';' | sed 's/;$//')
	rm -f "$tmp"
	http_response "${out:-EMPTY}"
}

download_sub() {
	if [ -z "$shellcrash_sub_url" ]; then
		log_msg "[错误] 订阅链接为空，请先填写 Clash/Mihomo 订阅链接！"
		return 1
	fi
	log_msg "开始拉取 Clash 订阅配置..."
	rm -f /tmp/sc_sub_new.yaml
	curl -kfsSL --connect-timeout 15 -m 60 -A "clash.meta/mihomo" "$shellcrash_sub_url" -o /tmp/sc_sub_new.yaml 2>>"$LOG_FILE"
	if [ $? -ne 0 ] || [ ! -s /tmp/sc_sub_new.yaml ]; then
		log_msg "[错误] 订阅下载失败，请检查网络连接或订阅链接是否有效！"
		rm -f /tmp/sc_sub_new.yaml
		return 1
	fi
	if grep -qE "^(proxies|proxy-providers|proxy-groups):" /tmp/sc_sub_new.yaml; then
		mv -f /tmp/sc_sub_new.yaml "$YAML_FILE"
		local sz=$(ls -lh "$YAML_FILE" | awk '{print $5}')
		local now=$(date '+%Y-%m-%d %H:%M:%S')
		dbus set shellcrash_sub_updated="$now ($sz)"
		log_msg "[成功] 订阅已更新并校验通过！大小: $sz"
		return 0
	else
		log_msg "[错误] 下载的内容不是标准 Clash YAML 格式（未检测到 proxies/proxy-groups），请确认使用 Clash/Mihomo 专用订阅链接！"
		rm -f /tmp/sc_sub_new.yaml
		return 1
	fi
}

get_status() {
	local pid=$(pidof CrashCore 2>/dev/null | awk '{print $1}')
	local state="STOPPED"
	local rss="0"
	if [ -n "$pid" ]; then
		state="RUNNING"
		rss=$(awk '/VmRSS/{printf "%.1f", $2/1024}' "/proc/$pid/status" 2>/dev/null)
		[ -z "$rss" ] && rss="?"
	fi
	local mem_free=$(free -m | awk '/-\/\+/{print $4}')
	[ -z "$mem_free" ] && mem_free=$(free -m | awk '/Mem:/{print $4}')
	local swap_total=$(free -m | awk '/Swap:/{print $2}')
	local swap_used=$(free -m | awk '/Swap:/{print $3}')
	local db_port="${shellcrash_db_port:-9999}"
	local cpucore="${shellcrash_cpucore:-$(detect_cpucore)}"
	local tun_ok="支持"
	[ ! -c /dev/net/tun ] && tun_ok="不支持"
	local sub_stat="未导入订阅"
	if [ -s "$YAML_FILE" ]; then
		local sz=$(ls -lh "$YAML_FILE" | awk '{print $5}')
		sub_stat="已就绪 (${sz})"
		[ -n "$shellcrash_sub_updated" ] && sub_stat="已就绪 (${shellcrash_sub_updated})"
	fi
	http_response "${state}@@${pid:-无}@@${rss}MB@@内存空闲 ${mem_free}MB / Swap ${swap_used}/${swap_total}MB@@Mihomo Meta (${cpucore} / TUN:${tun_ok})@@${db_port}@@${sub_stat}"
}

ACTION="$2"
[ -z "$ACTION" ] && ACTION="$1"

case "$ACTION" in
	status)
		get_status
		;;
	devices)
		get_lan_devices
		;;
	save)
		apply_settings
		http_response "配置已保存！"
		;;
	set_lang)
		write_ui_config
		http_response "面板语言已切换为 ${shellcrash_ui_lang:-zh}！"
		;;
	update_sub)
		apply_settings
		if download_sub; then
			if [ -n "$(pidof CrashCore 2>/dev/null)" ]; then
				log_msg "检测到 Clash 正在运行，正在重载新订阅..."
				killall -9 CrashCore 2>/dev/null
				"$CRASHDIR/start.sh" start >>"$LOG_FILE" 2>&1
				log_msg "Clash 已重载完成！"
			fi
			http_response "订阅更新成功！"
		else
			http_response "订阅更新失败，请查看下方日志！"
		fi
		;;
	start|restart)
		apply_settings
		if [ ! -s "$YAML_FILE" ]; then
			log_msg "尚未检测到本地订阅文件，尝试自动拉取订阅..."
			if ! download_sub; then
				http_response "启动失败：请先填写有效 Clash 订阅链接！"
				exit 0
			fi
		fi
		log_msg "正在清理旧进程并启动 ShellCrash (Mihomo) 服务..."
		killall -9 CrashCore 2>/dev/null
		for p in $(ps | grep -E "ShellCrash/(start|starts/afstart)" | grep -v grep | awk '{print $1}'); do
			kill -9 "$p" 2>/dev/null
		done
		"$CRASHDIR/start.sh" start >>"$LOG_FILE" 2>&1
		local i=0
		local db_port="${shellcrash_db_port:-9999}"
		local ready=0
		while [ $i -lt 25 ]; do
			if [ -n "$(pidof CrashCore 2>/dev/null)" ] && netstat -tulnp 2>/dev/null | grep -q ":${db_port}.*CrashCore\|CrashCore.*:${db_port}"; then
				ready=1
				break
			fi
			sleep 1
			i=$((i + 1))
		done
		if [ "$ready" = "1" ] || [ -n "$(pidof CrashCore 2>/dev/null)" ]; then
			log_msg "[成功] Clash 服务已启动运行（耗时 ${i}s）！可点击上方按钮打开 MetaCubeXD 控制面板。"
			http_response "Clash 启动成功！"
		else
			[ -s /tmp/ShellCrash/core_test.log ] && tail -n 5 /tmp/ShellCrash/core_test.log >> "$LOG_FILE"
			log_msg "[警告] 未检测到 CrashCore 进程，请检查上方日志或确认订阅内容有效。"
			http_response "启动异常，请查看下方运行日志！"
		fi
		;;
	stop)
		log_msg "正在停止 ShellCrash (Mihomo) 服务..."
		"$CRASHDIR/start.sh" stop >>"$LOG_FILE" 2>&1
		log_msg "[完成] Clash 服务已停止。"
		http_response "Clash 已停止！"
		;;
	clear_log)
		: > "$LOG_FILE"
		log_msg "日志已清空。"
		http_response "日志已清空！"
		;;
	*)
		get_status
		;;
esac
