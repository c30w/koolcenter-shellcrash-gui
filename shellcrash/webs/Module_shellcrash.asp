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
#sc_log_area {
	width: 98%;
	height: 220px;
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
</style>
<script type="text/javascript">
var dbus = {};
var current_db_port = "9999";

function init() {
	show_menu(menu_hook);
	get_dbus_data();
	refresh_status();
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
			$("#shellcrash_redir_mod").val(dbus["shellcrash_redir_mod"] || "Redir");
			$("#shellcrash_dns_mod").val(dbus["shellcrash_dns_mod"] || "fake-ip");
			$("#shellcrash_common_ports").val(dbus["shellcrash_common_ports"] || "ON");
			$("#shellcrash_cn_ip_route").val(dbus["shellcrash_cn_ip_route"] || "ON");
			$("#shellcrash_db_port").val(dbus["shellcrash_db_port"] || "9999");
			$("#shellcrash_secret").val(dbus["shellcrash_secret"] || "");
			$("#shellcrash_autostart").val(dbus["shellcrash_autostart"] || "1");
			current_db_port = dbus["shellcrash_db_port"] || "9999";
		}
	});
}

function collect_fields() {
	return {
		"shellcrash_sub_url": $.trim($("#shellcrash_sub_url").val()),
		"shellcrash_redir_mod": $("#shellcrash_redir_mod").val(),
		"shellcrash_dns_mod": $("#shellcrash_dns_mod").val(),
		"shellcrash_common_ports": $("#shellcrash_common_ports").val(),
		"shellcrash_cn_ip_route": $("#shellcrash_cn_ip_route").val(),
		"shellcrash_db_port": $.trim($("#shellcrash_db_port").val()) || "9999",
		"shellcrash_secret": $.trim($("#shellcrash_secret").val()),
		"shellcrash_autostart": $("#shellcrash_autostart").val()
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
										华硕梅林 KoolCenter 软件中心原生集成的 ShellCrash (Clash / Mihomo) 图形管理界面，支持一键订阅更新、代理模式切换、实时日志监控与本地 MetaCubeXD 面板直达。
									</div>

									<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:10px;">
										<thead><tr><td colspan="2">运行状态看板</td></tr></thead>
										<tr>
											<th width="28%">服务状态</th>
											<td id="sc_run_state">检测中...</td>
										</tr>
										<tr>
											<th>内核架构</th>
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
												<button type="button" class="sc_btn sc_btn_green" onclick="call_action('restart','正在启动/重启 Clash，请稍候...');">启动 / 重启</button>
												<button type="button" class="sc_btn sc_btn_red" onclick="call_action('stop','正在停止 Clash...');">停止服务</button>
												<button type="button" class="sc_btn" onclick="call_action('update_sub','正在拉取并校验最新订阅，请稍候...');">更新订阅</button>
												<button type="button" class="sc_btn sc_btn_purple" onclick="open_dashboard();">打开 MetaCubeXD 节点面板</button>
												<div id="sc_action_msg" style="margin-top:6px;"></div>
											</td>
										</tr>
									</table>

									<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:12px;">
										<thead><tr><td colspan="2">核心参数与订阅配置</td></tr></thead>
										<tr>
											<th width="28%">Clash / Mihomo 订阅链接</th>
											<td>
												<input type="text" id="shellcrash_sub_url" class="input_ss_table" style="width:96%;" placeholder="在此粘贴你的 Clash / Mihomo YAML 订阅链接（https://...）"/>
												<div class="sc_tip">粘贴后点击上方【更新订阅】或【启动 / 重启】即可自动拉取生效。</div>
											</td>
										</tr>
										<tr>
											<th>开机自动启动</th>
											<td>
												<select id="shellcrash_autostart" class="input_option" style="width:200px;">
													<option value="1">开启（推荐）</option>
													<option value="0">关闭</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>代理运行模式</th>
											<td>
												<select id="shellcrash_redir_mod" class="input_option" style="width:280px;">
													<option value="Redir">Redir 透明代理（推荐，最省内存最稳）</option>
													<option value="Mixed">Mixed 混合模式（TCP Redir + UDP TUN）</option>
													<option value="Pure">Pure 纯净模式（仅开放代理端口，不劫持）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>DNS 解析模式</th>
											<td>
												<select id="shellcrash_dns_mod" class="input_option" style="width:280px;">
													<option value="fake-ip">fake-ip（推荐，防 DNS 污染且响应最快）</option>
													<option value="redir_host">redir-host（传统兼容模式）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>仅代理常用端口</th>
											<td>
												<select id="shellcrash_common_ports" class="input_option" style="width:280px;">
													<option value="ON">开启（推荐，跳过 BT/P2P 流量大幅省 CPU）</option>
													<option value="OFF">关闭（全端口代理）</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>跳过国内 IP 分流</th>
											<td>
												<select id="shellcrash_cn_ip_route" class="input_option" style="width:280px;">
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
										<input class="button_gen" type="button" onclick="call_action('restart','正在保存并启动/重启 Clash...');" value="保存并启动/重启"/>
									</div>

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
