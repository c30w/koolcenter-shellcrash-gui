<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta http-equiv="X-UA-Compatible" content="IE=Edge"/>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta HTTP-EQUIV="Pragma" CONTENT="no-cache"/>
<meta HTTP-EQUIV="Expires" CONTENT="-1"/>
<link rel="shortcut icon" href="images/favicon.png"/>
<link rel="icon" href="images/favicon.png"/>
<title>软件中心 - ShellCrash (Clash)</title>
<link rel="stylesheet" type="text/css" href="index_style.css"/>
<link rel="stylesheet" type="text/css" href="form_style.css"/>
<link rel="stylesheet" type="text/css" href="usp_style.css"/>
<link rel="stylesheet" type="text/css" href="css/icon.css"/>
<link rel="stylesheet" type="text/css" href="css/element.css"/>
<link rel="stylesheet" type="text/css" href="/res/softcenter.css"/>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script type="text/javascript" src="/help.js"></script>
<script type="text/javascript" src="/js/jquery.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/res/softcenter.js"></script>
<style>
.sc_badge_run { display:inline-block; padding:2px 10px; border-radius:4px; background:#2e7d32; color:#fff; font-weight:bold; }
.sc_badge_stop { display:inline-block; padding:2px 10px; border-radius:4px; background:#b71c1c; color:#fff; font-weight:bold; }
.sc_btn { cursor:pointer; padding:6px 14px; margin:4px 6px 4px 0; border:1px solid #3c8dbc; border-radius:4px; background:#1c6ea4; color:#fff; font-size:13px; }
.sc_btn:hover { background:#2788c9; }
.sc_btn_green { background:#2e7d32; border-color:#43a047; }
.sc_btn_green:hover { background:#388e3c; }
.sc_btn_red { background:#c62828; border-color:#e53935; }
.sc_btn_red:hover { background:#d32f2f; }
.sc_btn_purple { background:#6a1b9a; border-color:#8e24aa; }
.sc_btn_purple:hover { background:#7b1fa2; }
.sc_btn_sm { padding:3px 10px; font-size:12px; }
#sc_log_area {
	width: 98%;
	height: 200px;
	background: #11181c;
	color: #7ee787;
	font-family: Consolas, Monaco, monospace;
	font-size: 12px;
	line-height: 1.5;
	border: 1px solid #2c3e50;
	border-radius: 4px;
	padding: 8px;
	resize: vertical;
}
.sc_tip { color: #90caf9; font-size: 12px; margin-top: 4px; }
.dev_table { width: 100%; border-collapse: collapse; margin-top: 6px; background: #2c3a40; }
.dev_table th, .dev_table td { border: 1px solid #4f6773; padding: 5px 8px; text-align: left; font-size: 12px; }
.dev_table th { background: #3b4f59; color: #b3e5fc; }
.dev_table tr:hover { background: #364952; }
</style>
<script type="text/javascript">
var dbus = {};
var current_db_port = "9999";

function init() {
	show_menu(menu_hook);
	get_dbus_data();
	refresh_status();
	load_lan_devices();
	refresh_log();
	setInterval(refresh_status, 8000);
}

function menu_hook(title, tab) {
	tabtitle[tabtitle.length - 1] = new Array("", "ShellCrash (Clash)");
	tablink[tablink.length - 1] = new Array("", "Module_shellcrash.asp");
}

function get_dbus_data() {
	$.ajax({
		type: "GET",
		url: "/_api/shellcrash_",
		dataType: "json",
		async: false,
		success: function(data) {
			dbus = data.result[0] || {};
			$("#shellcrash_sub_url").val(dbus["shellcrash_sub_url"] || "");
			var rm = dbus["shellcrash_redir_mod"] || "Redir";
			if (rm === "Mixed") rm = "Mix";
			$("#shellcrash_redir_mod").val(rm);
			$("#shellcrash_dns_mod").val(dbus["shellcrash_dns_mod"] || "fake-ip");
			$("#shellcrash_common_ports").val(dbus["shellcrash_common_ports"] || "ON");
			$("#shellcrash_cn_ip_route").val(dbus["shellcrash_cn_ip_route"] || "ON");
			$("#shellcrash_db_port").val(dbus["shellcrash_db_port"] || "9999");
			$("#shellcrash_secret").val(dbus["shellcrash_secret"] || "");
			$("#shellcrash_autostart").val(dbus["shellcrash_autostart"] || "1");
			$("#shellcrash_filter_mode").val(dbus["shellcrash_filter_mode"] || "all");
			$("#shellcrash_filter_list").val((dbus["shellcrash_filter_list"] || "").replace(/,/g, "\n"));
			$("#shellcrash_ui_lang").val(dbus["shellcrash_ui_lang"] || "zh");
			current_db_port = dbus["shellcrash_db_port"] || "9999";
			toggle_filter_box();
		}
	});
}

function toggle_filter_box() {
	var m = $("#shellcrash_filter_mode").val();
	if (m === "all") {
		$("#tr_device_table").hide();
		$("#tr_filter_list").hide();
	} else {
		$("#tr_device_table").show();
		$("#tr_filter_list").show();
		if (m === "whitelist") {
			$("#filter_hint").html("当前为 <b style='color:#81c784;'>白名单模式</b>：<b>仅下方勾选或填写的设备走代理</b>，其余手机/电视全部直连。");
		} else {
			$("#filter_hint").html("当前为 <b style='color:#ffb74d;'>黑名单模式</b>：<b>下方勾选或填写的设备不走代理（直连）</b>，其余设备正常走代理。");
		}
	}
}

function get_selected_set() {
	var raw = $("#shellcrash_filter_list").val() || "";
	var parts = raw.split(/[\s,;]+/);
	var set = {};
	for (var i = 0; i < parts.length; i++) {
		if (parts[i]) set[parts[i].toLowerCase()] = true;
	}
	return set;
}

function sync_device_checkbox(cb, mac, ip) {
	var raw = $("#shellcrash_filter_list").val() || "";
	var items = raw.split(/[\s,;]+/).filter(function(x) { return x.length > 0; });
	var mLow = mac.toLowerCase();
	if (cb.checked) {
		var exists = false;
		for (var i = 0; i < items.length; i++) {
			if (items[i].toLowerCase() === mLow) exists = true;
		}
		if (!exists) items.push(mLow);
	} else {
		items = items.filter(function(x) { return x.toLowerCase() !== mLow && x !== ip; });
	}
	$("#shellcrash_filter_list").val(items.join("\n"));
}

function load_lan_devices() {
	$("#dev_tbody").html("<tr><td colspan='4'>正在扫描在线局域网设备...</td></tr>");
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "shellcrash_config.sh", "params": ["devices"], "fields": {}};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		success: function(resp) {
			var res = (resp && resp.result) ? resp.result : "EMPTY";
			if (res === "EMPTY" || res === "") {
				$("#dev_tbody").html("<tr><td colspan='4'>暂未检测到局域网在线设备</td></tr>");
				return;
			}
			var sel = get_selected_set();
			var rows = res.split(";");
			var html = "";
			for (var i = 0; i < rows.length; i++) {
				var c = rows[i].split("|");
				if (c.length < 3) continue;
				var ip = c[0], mac = c[1], host = c[2];
				var checked = (sel[mac.toLowerCase()] || sel[ip]) ? "checked='checked'" : "";
				html += "<tr>"
					+ "<td style='text-align:center;'><input type='checkbox' " + checked + " onclick=\"sync_device_checkbox(this,'" + mac + "','" + ip + "');\"/></td>"
					+ "<td>" + host + "</td>"
					+ "<td><code>" + ip + "</code></td>"
					+ "<td><code>" + mac + "</code></td>"
					+ "</tr>";
			}
			$("#dev_tbody").html(html || "<tr><td colspan='4'>暂无设备</td></tr>");
		}
	});
}

function collect_fields() {
	var listClean = ($("#shellcrash_filter_list").val() || "").split(/[\s,;]+/).filter(function(x){ return x.length > 0; }).join(",");
	return {
		"shellcrash_sub_url": $.trim($("#shellcrash_sub_url").val()),
		"shellcrash_redir_mod": $("#shellcrash_redir_mod").val(),
		"shellcrash_dns_mod": $("#shellcrash_dns_mod").val(),
		"shellcrash_common_ports": $("#shellcrash_common_ports").val(),
		"shellcrash_cn_ip_route": $("#shellcrash_cn_ip_route").val(),
		"shellcrash_db_port": $.trim($("#shellcrash_db_port").val()) || "9999",
		"shellcrash_secret": $.trim($("#shellcrash_secret").val()),
		"shellcrash_autostart": $("#shellcrash_autostart").val(),
		"shellcrash_filter_mode": $("#shellcrash_filter_mode").val(),
		"shellcrash_filter_list": listClean,
		"shellcrash_ui_lang": $("#shellcrash_ui_lang").val()
	};
}

function call_action(action, msg_wait) {
	$("#sc_action_msg").html("<span style='color:#ffd54f;'>" + (msg_wait || "正在执行，请稍候...") + "</span>");
	var id = parseInt(Math.random() * 100000000);
	var fields = (action === "status" || action === "clear_log") ? {} : collect_fields();
	var postData = {"id": id, "method": "shellcrash_config.sh", "params": [action], "fields": fields};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		timeout: 90000,
		success: function(resp) {
			var r = resp.result || "操作完成";
			$("#sc_action_msg").html("<span style='color:#81c784;'>" + r + "</span>");
			refresh_status();
			refresh_log();
		},
		error: function() {
			$("#sc_action_msg").html("<span style='color:#ef9a9a;'>请求超时或连接中断，请点击刷新状态查看结果。</span>");
			refresh_log();
		}
	});
}

function refresh_status() {
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "shellcrash_config.sh", "params": ["status"], "fields": {}};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		success: function(resp) {
			if (!resp || !resp.result) return;
			var p = resp.result.split("@@");
			if (p[0] === "RUNNING") {
				$("#sc_run_state").html("<span class='sc_badge_run'>运行中 (PID: " + p[1] + " / 占用 " + p[2] + ")</span>");
			} else {
				$("#sc_run_state").html("<span class='sc_badge_stop'>已停止</span>");
			}
			$("#sc_sys_mem").text(p[3] || "-");
			$("#sc_core_ver").text(p[4] || "-");
			current_db_port = p[5] || "9999";
			$("#sc_sub_state").text(p[6] || "-");
		}
	});
}

function refresh_log() {
	$.ajax({
		url: "/_temp/shellcrash_log.txt?t=" + new Date().getTime(),
		type: "GET",
		dataType: "text",
		success: function(data) {
			var box = document.getElementById("sc_log_area");
			box.value = data || "暂无运行日志。";
			box.scrollTop = box.scrollHeight;
		},
		error: function() {
			document.getElementById("sc_log_area").value = "暂无运行日志（首次启动或更新订阅后将在此显示实时日志）。";
		}
	});
}

function open_dashboard() {
	var lang = $("#shellcrash_ui_lang").val() || "zh";
	document.cookie = "metacubexd_lang=" + lang + "; path=/; max-age=31536000";
	var host = window.location.hostname;
	var url = "http://" + host + ":" + current_db_port + "/ui/";
	window.open(url, "_blank");
}
</script>
</head>
<body onload="init();">
<div id="TopBanner"></div>
<div id="Loading" class="popup_bg"></div>
<iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>
<table class="content" align="center" cellpadding="0" cellspacing="0">
	<tr>
		<td width="17">&nbsp;</td>
		<td valign="top" width="202">
			<div id="mainMenu"></div>
			<div id="subMenu"></div>
		</td>
		<td valign="top">
			<div id="tabMenu" class="submenuBlock"></div>
			<table width="98%" border="0" align="left" cellpadding="0" cellspacing="0">
				<tr>
					<td align="left" valign="top">
						<table width="760px" border="0" cellpadding="5" cellspacing="0" bordercolor="#6b8fa3" class="FormTitle" id="FormTitle">
							<tr>
								<td bgcolor="#4D595D" colspan="3" valign="top">
									<div>&nbsp;</div>
									<div class="formfonttitle">ShellCrash (Clash / Mihomo) 控制中心</div>
									<div style="float:right; width:15px; height:25px; margin-top:-20px;">
										<img id="return_btn" onclick="window.location.href='/Module_Softcenter.asp';" align="right" style="cursor:pointer;" title="返回软件中心" src="/images/backprev.png"/>
									</div>
									<div style="margin:10px 0 10px 5px;" class="splitLine"></div>
									<div class="SimpleNote">
										华硕梅林 KoolCenter 软件中心原生集成的 ShellCrash (Clash / Mihomo) 图形管理界面，支持局域网按设备精准分流（黑/白名单）、TUN / Mix / Redir 模式切换、订阅更新及多语言 MetaCubeXD 面板自动直连。
									</div>

									<!-- 状态看板 -->
									<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:10px;">
										<thead><tr><td colspan="2">运行状态看板</td></tr></thead>
										<tr>
											<th width="28%">服务状态</th>
											<td id="sc_run_state">检测中...</td>
										</tr>
										<tr>
											<th>内核架构与 TUN 支持</th>
											<td id="sc_core_ver">检测中...</td>
										</tr>
										<tr>
											<th>订阅配置状态</th>
											<td id="sc_sub_state">检测中...</td>
										</tr>
										<tr>
											<th>路由器内存 / 虚拟内存</th>
											<td id="sc_sys_mem">检测中...</td>
										</tr>
										<tr>
											<th>快捷操作</th>
											<td>
												<button type="button" class="sc_btn sc_btn_green" onclick="call_action('restart','正在启动/重启 Clash（约需 15 秒），请稍候...');">启动 / 重启</button>
												<button type="button" class="sc_btn sc_btn_red" onclick="call_action('stop','正在停止 Clash...');">停止服务</button>
												<button type="button" class="sc_btn" onclick="call_action('update_sub','正在拉取并校验最新订阅，请稍候...');">更新订阅</button>
												<button type="button" class="sc_btn sc_btn_purple" onclick="open_dashboard();">打开 MetaCubeXD 节点面板</button>
												<div id="sc_action_msg" style="margin-top:6px;"></div>
											</td>
										</tr>
									</table>

									<!-- 局域网设备分流控制 -->
									<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:12px;">
										<thead><tr><td colspan="2">局域网设备代理分流（按设备 / IP / MAC 精准控制）</td></tr></thead>
										<tr>
											<th width="28%">设备分流策略</th>
											<td>
												<select id="shellcrash_filter_mode" class="input_option" style="width:320px;" onchange="toggle_filter_box();">
													<option value="all">全部局域网设备走代理（默认）</option>
													<option value="whitelist">白名单模式（仅勾选/填写的设备走代理，其余直连）</option>
													<option value="blacklist">黑名单模式（勾选/填写的设备不走代理/直连，其余走代理）</option>
												</select>
												<div id="filter_hint" class="sc_tip"></div>
											</td>
										</tr>
										<tr id="tr_device_table" style="display:none;">
											<th>
												在线局域网设备<br/>
												<button type="button" class="sc_btn sc_btn_sm" style="margin-top:6px;" onclick="load_lan_devices();">刷新设备列表</button>
											</th>
											<td>
												<table class="dev_table">
													<thead><tr><th width="42" style="text-align:center;">选中</th><th>设备名称</th><th>IP 地址</th><th>MAC 地址</th></tr></thead>
													<tbody id="dev_tbody"><tr><td colspan="4">加载中...</td></tr></tbody>
												</table>
												<div class="sc_tip">直接勾选电脑/手机/电视即可自动加入下方名单（修改后请点击底部【保存并启动/重启】生效）。</div>
											</td>
										</tr>
										<tr id="tr_filter_list" style="display:none;">
											<th>生效名单（MAC / IP）</th>
											<td>
												<textarea id="shellcrash_filter_list" style="width:96%;height:70px;background:#1e2a30;color:#fff;border:1px solid #4f6773;font-family:Consolas,monospace;font-size:12px;padding:4px;" placeholder="每行一个 MAC 地址（如 aa:bb:cc:dd:ee:ff）或 IP 地址（如 192.168.50.100）"></textarea>
											</td>
										</tr>
									</table>

									<!-- 核心参数配置 -->
									<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:12px;">
										<thead><tr><td colspan="2">核心参数、TUN 模式与面板多语言配置</td></tr></thead>
										<tr>
											<th width="28%">Clash / Mihomo 订阅链接</th>
											<td>
												<input type="text" id="shellcrash_sub_url" class="input_ss_table" style="width:96%;" placeholder="在此粘贴你的 Clash / Mihomo YAML 订阅链接（https://...）"/>
											</td>
										</tr>
										<tr>
											<th>代理运行模式（支持 TUN）</th>
											<td>
												<select id="shellcrash_redir_mod" class="input_option" style="width:360px;">
													<option value="Redir">Redir 透明代理（推荐，TCP 性能最稳、内存最低）</option>
													<option value="Mix">Mix 混合模式（TCP Redir + UDP TUN，兼顾速度与 UDP 游戏/语音）</option>
													<option value="Tun">Tun 纯虚拟网卡模式（TCP + UDP 全协议 TUN 接管）</option>
													<option value="Pure">Pure 纯净模式（仅开放 7890 代理端口，不劫持局域网）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>DNS 解析模式</th>
											<td>
												<select id="shellcrash_dns_mod" class="input_option" style="width:320px;">
													<option value="fake-ip">fake-ip（推荐，防 DNS 污染且响应最快）</option>
													<option value="redir_host">redir-host（传统兼容模式）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>MetaCubeXD 面板默认语言</th>
											<td>
												<select id="shellcrash_ui_lang" class="input_option" style="width:220px;" onchange="call_action('set_lang','正在切换面板语言...');">
													<option value="zh">简体中文 (zh)</option>
													<option value="en">English (en)</option>
													<option value="ja">日本語 (ja)</option>
													<option value="ko">한국어 (ko)</option>
													<option value="ru">Русский (ru)</option>
													<option value="fr">Français (fr)</option>
													<option value="fa">فارسی (fa)</option>
													<option value="ar">العربية (ar)</option>
												</select>
												<span class="sc_tip" style="margin-left:8px;">打开 MetaCubeXD 后亦可在右上角设置随时切换语言。</span>
											</td>
										</tr>
										<tr>
											<th>开机自动启动</th>
											<td>
												<select id="shellcrash_autostart" class="input_option" style="width:220px;">
													<option value="1">开启（推荐）</option>
													<option value="0">关闭</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>仅代理常用端口</th>
											<td>
												<select id="shellcrash_common_ports" class="input_option" style="width:320px;">
													<option value="ON">开启（推荐，跳过 BT/P2P 流量大幅省 CPU）</option>
													<option value="OFF">关闭（全端口代理）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>跳过国内 IP 分流</th>
											<td>
												<select id="shellcrash_cn_ip_route" class="input_option" style="width:320px;">
													<option value="ON">开启（推荐，国内直连不经内核，提速降载）</option>
													<option value="OFF">关闭（全部流量交由规则判断）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>MetaCubeXD 面板端口 / 密码</th>
											<td>
												端口：<input type="text" id="shellcrash_db_port" class="input_ss_table" style="width:70px;" value="9999"/>
												&nbsp;&nbsp;密码（选填）：<input type="text" id="shellcrash_secret" class="input_ss_table" style="width:160px;" placeholder="留空则局域网免密"/>
											</td>
										</tr>
									</table>

									<div class="apply_gen" style="margin-top:12px;">
										<input class="button_gen" type="button" onclick="call_action('save','正在保存配置...');" value="仅保存配置"/>
										&nbsp;&nbsp;
										<input class="button_gen" type="button" onclick="call_action('restart','正在保存并重启 Clash（约需 15 秒）...');" value="保存并启动/重启"/>
									</div>

									<!-- 实时日志 -->
									<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:12px;">
										<thead>
											<tr>
												<td>
													实时运行日志
													<span style="float:right;">
														<a href="javascript:void(0);" onclick="refresh_log();" style="color:#81d4fa;margin-right:10px;">[刷新日志]</a>
														<a href="javascript:void(0);" onclick="call_action('clear_log','正在清空日志...');" style="color:#ffab91;">[清空]</a>
													</span>
												</td>
											</tr>
										</thead>
										<tr>
											<td><textarea id="sc_log_area" readonly="readonly"></textarea></td>
										</tr>
									</table>
								</td>
							</tr>
						</table>
					</td>
				</tr>
			</table>
		</td>
		<td width="10" align="center" valign="top"></td>
	</tr>
</table>
<div id="footer"></div>
</body>
</html>
