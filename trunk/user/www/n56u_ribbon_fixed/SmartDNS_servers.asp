<!DOCTYPE html>
<html>
<head>
<title><#Web_Title#> - <#SDNS_Menu#></title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">

<link rel="shortcut icon" href="images/favicon.ico">
<link rel="icon" href="images/favicon.png">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/bootstrap.min.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/main.css">

<style type="text/css">
.sdns-srv-table th,
.sdns-srv-table td {
	vertical-align: middle !important;
	padding: 8px 6px !important;
}
.sdns-srv-table thead tr.sdns-col-head th {
	white-space: nowrap;
	background-color: #f5f5f5;
	font-size: 12px;
	color: #444;
	border-bottom: 1px solid #ddd;
}
.sdns-srv-name {
	font-weight: bold;
	white-space: nowrap;
	color: #333;
}
.sdns-srv-addr {
	font-family: Consolas, Monaco, 'Courier New', monospace;
	font-size: 12px;
	color: #222;
	line-height: 1.4;
	word-break: normal;
	overflow-wrap: break-word;
}
.sdns-srv-args {
	display: block;
	margin-top: 2px;
	font-family: Consolas, Monaco, 'Courier New', monospace;
	font-size: 11px;
	color: #777;
	line-height: 1.35;
	word-break: normal;
	overflow-wrap: break-word;
}
.sdns-col-c {
	text-align: center !important;
	white-space: nowrap;
}
.sdns-muted {
	color: #aaa;
}
</style>

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/popup.js"></script>

<script>
var $j = jQuery.noConflict();
<% smartdns_servers(); %>
var editIndex = -1;

var PRESETS = {
	"alidns_doh":  {name:"AliDNS-DoH",  type:"https", addr:"https://223.5.5.5/dns-query", port:"443", group:"", flags:"", args:"-host-name dns.alidns.com -tls-host-verify dns.alidns.com"},
	"alidns_dot":  {name:"AliDNS-DoT",  type:"tls",   addr:"223.5.5.5", port:"853", group:"", flags:"", args:"-host-name dns.alidns.com -tls-host-verify dns.alidns.com"},
	"dnspod_doh":  {name:"DNSPod-DoH",  type:"https", addr:"https://1.12.12.12/dns-query", port:"443", group:"", flags:"", args:"-host-name doh.pub -tls-host-verify doh.pub"},
	"dnspod_dot":  {name:"DNSPod-DoT",  type:"tls",   addr:"1.12.12.12", port:"853", group:"", flags:"", args:"-host-name dot.pub -tls-host-verify dot.pub"},
	"cf_doh":      {name:"Cloudflare-DoH", type:"https", addr:"https://1.1.1.1/dns-query", port:"443", group:"overseas", flags:"E", args:"-host-name cloudflare-dns.com -tls-host-verify cloudflare-dns.com"},
	"google_doh":  {name:"Google-DoH",  type:"https", addr:"https://8.8.8.8/dns-query", port:"443", group:"overseas", flags:"E", args:"-host-name dns.google -tls-host-verify dns.google"},
	"quad9_doh":   {name:"Quad9-DoH",   type:"https", addr:"https://9.9.9.9/dns-query", port:"443", group:"overseas", flags:"E", args:"-host-name dns.quad9.net -tls-host-verify dns.quad9.net"},
	"alidns_boot": {name:"AliDNS-Bootstrap", type:"udp", addr:"223.5.5.5", port:"53", group:"", flags:"B", args:""},
	"dns114_fb":   {name:"114DNS-Fallback",  type:"udp", addr:"114.114.114.114", port:"53", group:"", flags:"F", args:""}
};

function initial(){
	show_banner(2);
	show_menu(5,15,2);
	show_footer();
	renderTable();
}

function escHtml(s){
	return String(s || "").replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");
}

function applyPreset(){
	var k = E('srv_preset').value;
	if (!k || !PRESETS[k]) return;
	var p = PRESETS[k];
	E('f_name').value = p.name;
	E('f_type').value = p.type;
	E('f_addr').value = p.addr;
	E('f_port').value = p.port;
	E('f_group').value = p.group;
	E('f_args').value = p.args;
	E('f_flag_B').checked = (p.flags.indexOf('B') >= 0);
	E('f_flag_F').checked = (p.flags.indexOf('F') >= 0);
	E('f_flag_E').checked = (p.flags.indexOf('E') >= 0);
	E('f_flag_N').checked = (p.flags.indexOf('N') >= 0);
}

function onTypeChange(){
	var t = E('f_type').value;
	var p = E('f_port');
	if (!p.value || p.value == "53" || p.value == "853" || p.value == "443") {
		if (t == "https") p.value = "443";
		else if (t == "tls") p.value = "853";
		else p.value = "53";
	}
}

function clearEditor(){
	editIndex = -1;
	E('srv_preset').value = "";
	E('f_name').value = "";
	E('f_type').value = "https";
	E('f_addr').value = "";
	E('f_port').value = "443";
	E('f_group').value = "";
	E('f_args').value = "";
	E('f_flag_B').checked = false;
	E('f_flag_F').checked = false;
	E('f_flag_E').checked = false;
	E('f_flag_N').checked = false;
	E('btn_cancel_edit').style.display = "none";
}

function addOrUpdateServer(){
	var addr = E('f_addr').value.replace(/^\s+|\s+$/g, '');
	if (!addr) {
		alert("Server address is required.");
		E('f_addr').focus();
		return;
	}
	if (editIndex < 0 && sdns_servers.length >= 32) {
		alert("Maximum 32 upstream servers supported.");
		return;
	}
	var flags = "";
	if (E('f_flag_B').checked) flags += "B";
	if (E('f_flag_F').checked) flags += "F";
	if (E('f_flag_E').checked) flags += "E";
	if (E('f_flag_N').checked) flags += "N";

	var item = {
		en: (editIndex >= 0) ? sdns_servers[editIndex].en : "1",
		name: E('f_name').value.replace(/^\s+|\s+$/g, '') || addr,
		type: E('f_type').value,
		addr: addr,
		port: E('f_port').value.replace(/^\s+|\s+$/g, ''),
		group: E('f_group').value.replace(/^\s+|\s+$/g, ''),
		flags: flags,
		args: E('f_args').value.replace(/^\s+|\s+$/g, '')
	};
	if (editIndex >= 0) {
		sdns_servers[editIndex] = item;
	} else {
		sdns_servers.push(item);
	}
	clearEditor();
	renderTable();
}

function editRow(idx){
	var s = sdns_servers[idx];
	editIndex = idx;
	E('f_name').value = s.name;
	E('f_type').value = s.type || "udp";
	E('f_addr').value = s.addr;
	E('f_port').value = s.port;
	E('f_group').value = s.group;
	E('f_args').value = s.args;
	E('f_flag_B').checked = (s.flags.indexOf('B') >= 0);
	E('f_flag_F').checked = (s.flags.indexOf('F') >= 0);
	E('f_flag_E').checked = (s.flags.indexOf('E') >= 0);
	E('f_flag_N').checked = (s.flags.indexOf('N') >= 0);
	E('btn_cancel_edit').style.display = "";
	E('f_name').focus();
}

function toggleRow(idx, chk){
	sdns_servers[idx].en = chk.checked ? "1" : "0";
}

function delRow(idx){
	sdns_servers.splice(idx, 1);
	if (editIndex == idx) clearEditor();
	else if (editIndex > idx) editIndex--;
	renderTable();
}

function moveRow(idx, dir){
	var n = idx + dir;
	if (n < 0 || n >= sdns_servers.length) return;
	var tmp = sdns_servers[idx];
	sdns_servers[idx] = sdns_servers[n];
	sdns_servers[n] = tmp;
	renderTable();
}

function renderFlags(f){
	var out = [];
	if (f.indexOf('B') >= 0) out.push('<span class="label label-info">Boot</span>');
	if (f.indexOf('F') >= 0) out.push('<span class="label label-warning">Fallback</span>');
	if (f.indexOf('E') >= 0) out.push('<span class="label">Excl</span>');
	if (f.indexOf('N') >= 0) out.push('<span class="label label-important">NoVerify</span>');
	return out.join(' ');
}

function renderTypeBadge(t){
	if (t == "https") return '<span class="label label-success">DoH</span>';
	if (t == "tls") return '<span class="label label-info">DoT</span>';
	if (t == "tcp") return '<span class="label label-warning">TCP</span>';
	return '<span class="label">UDP</span>';
}

function renderTable(){
	var tb = E('srv_tbody');
	if (!sdns_servers.length) {
		tb.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#888;padding:16px;"><#SDNS_Srv_Empty#></td></tr>';
		return;
	}
	var html = '';
	for (var i = 0; i < sdns_servers.length; i++) {
		var s = sdns_servers[i];
		var addrDisp = escHtml(s.addr);
		if (s.type != "https" && s.port && s.addr.indexOf(':') < 0)
			addrDisp += ':' + escHtml(s.port);
		var flgHtml = renderFlags(s.flags);
		html += '<tr>';
		html += '<td class="sdns-col-c"><input type="checkbox" style="margin:0;" ' + (s.en == "1" ? 'checked' : '') + ' onchange="toggleRow(' + i + ', this);"></td>';
		html += '<td class="sdns-srv-name">' + escHtml(s.name) + '</td>';
		html += '<td class="sdns-col-c">' + renderTypeBadge(s.type) + '</td>';
		html += '<td><div class="sdns-srv-addr">' + addrDisp + '</div>' + (s.args ? '<span class="sdns-srv-args">' + escHtml(s.args) + '</span>' : '') + '</td>';
		html += '<td class="sdns-col-c">' + (s.group ? '<span class="label label-inverse">' + escHtml(s.group) + '</span>' : '<span class="sdns-muted">-</span>') + '</td>';
		html += '<td class="sdns-col-c">' + (flgHtml ? flgHtml : '<span class="sdns-muted">-</span>') + '</td>';
		html += '<td class="sdns-col-c"><div class="btn-group">' +
			'<button type="button" class="btn btn-mini" onclick="editRow(' + i + ');" title="Edit"><i class="icon-pencil"></i></button>' +
			'<button type="button" class="btn btn-mini" onclick="moveRow(' + i + ',-1);" title="Up"' + (i == 0 ? ' disabled' : '') + '><i class="icon-arrow-up"></i></button>' +
			'<button type="button" class="btn btn-mini" onclick="moveRow(' + i + ',1);" title="Down"' + (i == sdns_servers.length - 1 ? ' disabled' : '') + '><i class="icon-arrow-down"></i></button>' +
			'<button type="button" class="btn btn-mini btn-danger" onclick="delRow(' + i + ');" title="Delete"><i class="icon-trash icon-white"></i></button>' +
			'</div></td>';
		html += '</tr>';
	}
	tb.innerHTML = html;
}

function saveServers(){
	var box = E('hidden_fields');
	var html = '<input type="hidden" name="sdns_action" value="save_servers">';
	html += '<input type="hidden" name="next_page" value="/SmartDNS_servers.asp">';
	html += '<input type="hidden" name="sdns_srv_num_x" value="' + sdns_servers.length + '">';
	for (var i = 0; i < sdns_servers.length; i++) {
		var s = sdns_servers[i];
		html += '<input type="hidden" name="sdns_srv_enable_x' + i + '" value="' + escHtml(s.en) + '">';
		html += '<input type="hidden" name="sdns_srv_name_x' + i + '" value="' + escHtml(s.name) + '">';
		html += '<input type="hidden" name="sdns_srv_type_x' + i + '" value="' + escHtml(s.type) + '">';
		html += '<input type="hidden" name="sdns_srv_addr_x' + i + '" value="' + escHtml(s.addr) + '">';
		html += '<input type="hidden" name="sdns_srv_port_x' + i + '" value="' + escHtml(s.port) + '">';
		html += '<input type="hidden" name="sdns_srv_group_x' + i + '" value="' + escHtml(s.group) + '">';
		html += '<input type="hidden" name="sdns_srv_flags_x' + i + '" value="' + escHtml(s.flags) + '">';
		html += '<input type="hidden" name="sdns_srv_args_x' + i + '" value="' + escHtml(s.args) + '">';
	}
	box.innerHTML = html;
	showLoading();
	document.saveForm.submit();
}

function resetServers(){
	if (!confirm("<#SDNS_Srv_ResetBtn#>?")) return;
	E('hidden_fields').innerHTML =
		'<input type="hidden" name="sdns_action" value="reset_servers">' +
		'<input type="hidden" name="next_page" value="/SmartDNS_servers.asp">';
	showLoading();
	document.saveForm.submit();
}
</script>
</head>

<body onload="initial();" onunLoad="return unload_body();">
<div class="wrapper">
	<div class="container-fluid" style="padding-right: 0px">
		<div class="row-fluid">
			<div class="span3"><center><div id="logo"></div></center></div>
			<div class="span9"><div id="TopBanner"></div></div>
		</div>
	</div>

	<div id="Loading" class="popup_bg"></div>
	<iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>

	<form method="post" name="saveForm" action="/SmartDNS_action.asp" target="hidden_frame">
		<div id="hidden_fields"></div>
	</form>

	<div class="container-fluid">
		<div class="row-fluid">
			<div class="span3">
				<div class="well sidebar-nav side_nav" style="padding: 0px;">
					<ul id="mainMenu" class="clearfix"></ul>
					<ul class="clearfix"><li><div id="subMenu" class="accordion"></div></li></ul>
				</div>
			</div>

			<div class="span9">
				<div class="box well grad_colour_dark_blue">
					<h2 class="box_head round_top"><#SDNS_Menu#> - <#SDNS_Tab_Servers#></h2>
					<div class="round_bottom">
						<div class="row-fluid">
							<div id="tabMenu" class="submenuBlock"></div>

							<table width="100%" cellpadding="4" cellspacing="0" class="table">
								<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Srv_AddTitle#></th></tr>
								<tr>
									<th width="26%"><#SDNS_Srv_Preset#></th>
									<td>
										<select id="srv_preset" class="input" style="width: 280px;" onchange="applyPreset();">
											<option value=""><#SDNS_Srv_PresetSel#></option>
											<option value="alidns_doh">AliDNS DoH (223.5.5.5)</option>
											<option value="alidns_dot">AliDNS DoT (223.5.5.5:853)</option>
											<option value="dnspod_doh">DNSPod DoH (1.12.12.12)</option>
											<option value="dnspod_dot">DNSPod DoT (1.12.12.12:853)</option>
											<option value="cf_doh">Cloudflare DoH (1.1.1.1)</option>
											<option value="google_doh">Google DoH (8.8.8.8)</option>
											<option value="quad9_doh">Quad9 DoH (9.9.9.9)</option>
											<option value="alidns_boot">AliDNS Bootstrap (223.5.5.5)</option>
											<option value="dns114_fb">114DNS Fallback (114.114.114.114)</option>
										</select>
									</td>
								</tr>
								<tr>
									<th><#SDNS_Srv_Name#></th>
									<td><input type="text" id="f_name" maxlength="32" class="input" style="width: 240px;" placeholder="AliDNS-DoH"></td>
								</tr>
								<tr>
									<th><#SDNS_Srv_Type#> / <#SDNS_Srv_Port#></th>
									<td>
										<select id="f_type" class="input" style="width: 140px;" onchange="onTypeChange();">
											<option value="https">DoH (HTTPS)</option>
											<option value="tls">DoT (TLS)</option>
											<option value="udp">UDP</option>
											<option value="tcp">TCP</option>
										</select>
										&nbsp;&nbsp;<#SDNS_Srv_Port#>:
										<input type="text" id="f_port" maxlength="5" class="input" style="width: 68px;" value="443">
									</td>
								</tr>
								<tr>
									<th><#SDNS_Srv_Addr#></th>
									<td><input type="text" id="f_addr" maxlength="128" class="input" style="width: 360px;" placeholder="https://223.5.5.5/dns-query"></td>
								</tr>
								<tr>
									<th><#SDNS_Srv_Group#></th>
									<td><input type="text" id="f_group" maxlength="32" class="input" style="width: 180px;" placeholder="overseas"></td>
								</tr>
								<tr>
									<th><#SDNS_Srv_Flags#></th>
									<td>
										<label class="checkbox inline"><input type="checkbox" id="f_flag_B"> <#SDNS_Srv_Flag_B#></label>
										<label class="checkbox inline"><input type="checkbox" id="f_flag_F"> <#SDNS_Srv_Flag_F#></label>
										<label class="checkbox inline"><input type="checkbox" id="f_flag_E"> <#SDNS_Srv_Flag_E#></label>
										<label class="checkbox inline"><input type="checkbox" id="f_flag_N"> <#SDNS_Srv_Flag_N#></label>
									</td>
								</tr>
								<tr>
									<th><#SDNS_Srv_Args#></th>
									<td><input type="text" id="f_args" maxlength="160" class="input" style="width: 360px;" placeholder="-host-name dns.alidns.com"></td>
								</tr>
								<tr>
									<td colspan="2" style="text-align:center;">
										<input type="button" class="btn btn-success" value="<#SDNS_Srv_AddBtn#>" onclick="addOrUpdateServer();">
										<input type="button" id="btn_cancel_edit" class="btn" style="display:none; margin-left:6px;" value="<#SDNS_Srv_CancelBtn#>" onclick="clearEditor();">
									</td>
								</tr>
							</table>

							<table width="100%" cellpadding="4" cellspacing="0" class="table table-striped sdns-srv-table">
								<thead>
									<tr><th colspan="7" style="background-color: #E3E3E3;"><#SDNS_Srv_ListTitle#></th></tr>
									<tr class="sdns-col-head">
										<th class="sdns-col-c" style="width:36px;"><#SDNS_Srv_On#></th>
										<th style="width:128px;"><#SDNS_Srv_Name#></th>
										<th class="sdns-col-c" style="width:48px;"><#SDNS_Srv_Type#></th>
										<th><#SDNS_Srv_Addr#></th>
										<th class="sdns-col-c" style="width:64px;"><#SDNS_Srv_Group#></th>
										<th class="sdns-col-c" style="width:68px;"><#SDNS_Srv_Flags#></th>
										<th class="sdns-col-c" style="width:116px;"><#SDNS_Srv_Action#></th>
									</tr>
								</thead>
								<tbody id="srv_tbody"></tbody>
								<tr>
									<td colspan="7" style="border-top: 0 none; text-align:center; padding-top: 14px !important;">
										<input class="btn btn-primary" style="width: 170px;" type="button" value="<#SDNS_Srv_ApplyBtn#>" onclick="saveServers();">
										&nbsp;
										<input class="btn btn-warning" type="button" value="<#SDNS_Srv_ResetBtn#>" onclick="resetServers();">
									</td>
								</tr>
							</table>
						</div>
					</div>
				</div>
			</div>
		</div>
	</div>
	<div id="footer"></div>
</div>
</body>
</html>
