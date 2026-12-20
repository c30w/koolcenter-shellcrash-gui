#!/bin/sh
# ShellCrash KoolCenter SoftCenter GUI Uninstaller
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'

echo_date "正在卸载 ShellCrash 软件中心 GUI 插件..."
[ -x /jffs/ShellCrash/start.sh ] && /jffs/ShellCrash/start.sh stop >/dev/null 2>&1

rm -f /koolshare/webs/Module_shellcrash.asp
rm -f /koolshare/scripts/shellcrash_config.sh
rm -f /koolshare/scripts/uninstall_shellcrash.sh
rm -f /koolshare/res/icon-shellcrash.png
rm -f /tmp/upload/shellcrash_log.txt

for key in $(dbus list softcenter_module_shellcrash | cut -d "=" -f1); do
	dbus remove "$key"
done

echo_date "GUI 插件已卸载（/jffs/ShellCrash 核心目录已保留，如需彻底清除请手动删除 /jffs/ShellCrash）。"
exit 0
