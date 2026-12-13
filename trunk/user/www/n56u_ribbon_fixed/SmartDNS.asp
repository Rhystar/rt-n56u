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
<link rel="stylesheet" type="text/css" href="/bootstrap/css/engage.itoggle.css">

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/bootstrap/js/engage.itoggle.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/itoggle.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script type="text/javascript" src="/help.js"></script>

<script>
var $j = jQuery.noConflict();
<% smartdns_status(); %>

var SPEED_PRESETS = [
	"tcp-syn:443,ping",
	"ping,tcp:80,tcp:443",
	"tcp:443,tcp:80,ping",
	"ping",
	"none"
];

$j(document).ready(function(){
	var toggles = [
		'sdns_enable', 'sdns_ipv6_server', 'sdns_tcp_server', 'sdns_bind_all',
		'sdns_read_leases', 'sdns_cache_persist', 'sdns_prefetch_domain',
		'sdns_serve_expired', 'sdns_dualstack_ip_selection', 'sdns_force_aaaa_soa',
		'sdns_force_https_soa', 'sdns_mdns_lookup', 'sdns_expand_ptr',
		'sdns_audit_enable', 'sdns_second_enable', 'sdns_second_no_speed',
		'sdns_second_no_cache', 'sdns_second_no_dualstack', 'sdns_second_no_rule',
		'sdns_second_force_aaaa'
	];
	for (var i = 0; i < toggles.length; i++) {
		init_itoggle(toggles[i], onToggleChange);
	}
});

function onToggleChange(){
	updateVisibility();
}

function initial(){
	show_banner(2);
	show_menu(5,15,1);
	show_footer();
	fill_status();
	init_speed_preset();
	updateVisibility();
}

function fill_status(){
	var running = smartdns_status();
	var pid = smartdns_pid();
	var ver = smartdns_version();
	var el = E('sdns_status_badge');
	if (running == 1) {
		el.innerHTML = '<span class="label label-success"><#Running#></span> &nbsp; <span class="label label-info">PID: ' + pid + '</span> &nbsp; <span class="label">' + ver + '</span>';
	} else {
		el.innerHTML = '<span class="label label-important"><#Stopped#></span> &nbsp; <span class="label">' + ver + '</span>';
	}
}

function init_speed_preset(){
	var cur = document.form.sdns_speed_check_mode.value || "tcp-syn:443,ping";
	var sel = E('speed_preset');
	var matched = false;
	for (var i = 0; i < SPEED_PRESETS.length; i++) {
		if (cur === SPEED_PRESETS[i]) {
			sel.value = cur;
			matched = true;
			break;
		}
	}
	if (!matched) {
		sel.value = "__custom__";
	}
	onSpeedPresetChange();
}

function onSpeedPresetChange(){
	var sel = E('speed_preset').value;
	var inp = document.form.sdns_speed_check_mode;
	if (sel === "__custom__") {
		showhide_div('row_speed_custom', 1);
	} else {
		inp.value = sel;
		showhide_div('row_speed_custom', 0);
	}
}

function updateVisibility(){
	var redir = document.form.sdns_redirect.value;
	var isMode2 = (redir == "2");
	var isMode1 = (redir == "1");
	document.form.sdns_port.disabled = isMode2;
	showhide_div('port_mode2_hint', isMode2 ? 1 : 0);
	showhide_div('row_bind_all', isMode1 ? 1 : 0);

	var secOn = document.form.sdns_second_enable[0].checked;
	var secRows = ['row_sec_port', 'row_sec_group', 'row_sec_nospeed', 'row_sec_nocache', 'row_sec_nods', 'row_sec_norule', 'row_sec_noaaaa'];
	for (var i = 0; i < secRows.length; i++) {
		showhide_div(secRows[i], secOn ? 1 : 0);
	}

	var expOn = document.form.sdns_serve_expired[0].checked;
	showhide_div('row_expired_ttl', expOn ? 1 : 0);

	var dsOn = document.form.sdns_dualstack_ip_selection[0].checked;
	showhide_div('row_ds_thresh', dsOn ? 1 : 0);
}

function validNum(obj, minv, maxv){
	var v = parseInt(obj.value, 10);
	if (isNaN(v) || v < minv || v > maxv) {
		alert("Invalid value (" + minv + " - " + maxv + "): " + obj.name);
		obj.focus();
		return false;
	}
	return true;
}

function validForm(){
	var redir = document.form.sdns_redirect.value;
	if (redir != "2") {
		if (!validNum(document.form.sdns_port, 1, 65535)) return false;
	}
	if (!validNum(document.form.sdns_cache_size, 0, 1000000)) return false;
	if (!validNum(document.form.sdns_rr_ttl_min, 0, 86400)) return false;
	if (!validNum(document.form.sdns_rr_ttl_max, 0, 604800)) return false;
	if (!validNum(document.form.sdns_rr_ttl_reply_max, 0, 86400)) return false;
	if (document.form.sdns_serve_expired[0].checked) {
		if (!validNum(document.form.sdns_serve_expired_ttl, 0, 2592000)) return false;
	}
	if (document.form.sdns_dualstack_ip_selection[0].checked) {
		if (!validNum(document.form.sdns_dualstack_threshold, 0, 1000)) return false;
	}
	if (document.form.sdns_second_enable[0].checked) {
		if (!validNum(document.form.sdns_second_port, 1, 65535)) return false;
		var mainPort = (redir == "2") ? "53" : document.form.sdns_port.value;
		if (document.form.sdns_second_port.value == mainPort) {
			alert("Second DNS port cannot be the same as main port (" + mainPort + ").");
			document.form.sdns_second_port.focus();
			return false;
		}
	}
	return true;
}

function applyRule(){
	if (validForm()) {
		document.form.sdns_port.disabled = false;
		showLoading();
		document.form.action_mode.value = " Apply ";
		document.form.current_page.value = "/SmartDNS.asp";
		document.form.next_page.value = "";
		document.form.submit();
	}
}

function doQuickAction(act){
	showLoading();
	document.actForm.sdns_action.value = act;
	document.actForm.next_page.value = "/SmartDNS.asp";
	document.actForm.submit();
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

	<form method="post" name="actForm" action="/SmartDNS_action.asp" target="hidden_frame">
		<input type="hidden" name="sdns_action" value="">
		<input type="hidden" name="next_page" value="/SmartDNS.asp">
	</form>

	<form method="post" name="form" id="ruleForm" action="/start_apply.htm" target="hidden_frame">
		<input type="hidden" name="current_page" value="SmartDNS.asp">
		<input type="hidden" name="next_page" value="">
		<input type="hidden" name="next_host" value="">
		<input type="hidden" name="sid_list" value="SmartDNSConf;">
		<input type="hidden" name="group_id" value="">
		<input type="hidden" name="action_mode" value="">
		<input type="hidden" name="action_script" value="">

		<div class="container-fluid">
			<div class="row-fluid">
				<div class="span3">
					<div class="well sidebar-nav side_nav" style="padding: 0px;">
						<ul id="mainMenu" class="clearfix"></ul>
						<ul class="clearfix">
							<li>
								<div id="subMenu" class="accordion"></div>
							</li>
						</ul>
					</div>
				</div>

				<div class="span9">
					<div class="box well grad_colour_dark_blue">
						<h2 class="box_head round_top"><#SDNS_Menu#> - <#SDNS_Tab_Basic#></h2>
						<div class="round_bottom">
							<div class="row-fluid">
								<div id="tabMenu" class="submenuBlock"></div>
								<div class="alert alert-info" style="margin: 10px;"><#SDNS_Desc#></div>

								<table width="100%" cellpadding="4" cellspacing="0" class="table">
									<tr>
										<th width="42%"><#SDNS_Status#></th>
										<td>
											<span id="sdns_status_badge"></span>
											<div style="float:right;">
												<input type="button" class="btn btn-mini btn-info" value="<#SDNS_Restart#>" onclick="doQuickAction('restart');">
												<input type="button" class="btn btn-mini btn-warning" value="<#SDNS_FlushCache#>" onclick="doQuickAction('flush_cache');">
											</div>
										</td>
									</tr>

									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Core#></th></tr>
									<tr>
										<th><#SDNS_Enable#></th>
										<td>
											<div class="main_itoggle">
												<div id="sdns_enable_on_of">
													<input type="checkbox" id="sdns_enable_fake" <% nvram_match_x("", "sdns_enable", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_enable", "0", "value=0"); %>>
												</div>
											</div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_enable" id="sdns_enable_1" <% nvram_match_x("", "sdns_enable", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_enable" id="sdns_enable_0" <% nvram_match_x("", "sdns_enable", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_Redirect#></th>
										<td>
											<select name="sdns_redirect" class="input" style="width: 260px;" onchange="updateVisibility();">
												<option value="1" <% nvram_match_x("", "sdns_redirect", "1", "selected"); %>><#SDNS_Redirect_1#></option>
												<option value="2" <% nvram_match_x("", "sdns_redirect", "2", "selected"); %>><#SDNS_Redirect_2#></option>
												<option value="0" <% nvram_match_x("", "sdns_redirect", "0", "selected"); %>><#SDNS_Redirect_0#></option>
											</select>
										</td>
									</tr>
									<tr>
										<th><#SDNS_Port#></th>
										<td>
											<input type="text" maxlength="5" class="input" size="10" name="sdns_port" value="<% nvram_get_x("", "sdns_port"); %>">
											<span id="port_mode2_hint" style="color:#b94a48; margin-left:8px; display:none;"><#SDNS_Port_Mode2_Hint#></span>
										</td>
									</tr>
									<tr id="row_bind_all">
										<th><#SDNS_BindAll#></th>
										<td>
											<div class="main_itoggle">
												<div id="sdns_bind_all_on_of">
													<input type="checkbox" id="sdns_bind_all_fake" <% nvram_match_x("", "sdns_bind_all", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_bind_all", "0", "value=0"); %>>
												</div>
											</div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_bind_all" id="sdns_bind_all_1" <% nvram_match_x("", "sdns_bind_all", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_bind_all" id="sdns_bind_all_0" <% nvram_match_x("", "sdns_bind_all", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_ServerName#></th>
										<td><input type="text" maxlength="32" class="input" name="sdns_server_name" value="<% nvram_get_x("", "sdns_server_name"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_IPv6Server#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_ipv6_server_on_of"><input type="checkbox" id="sdns_ipv6_server_fake" <% nvram_match_x("", "sdns_ipv6_server", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_ipv6_server", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_ipv6_server" id="sdns_ipv6_server_1" <% nvram_match_x("", "sdns_ipv6_server", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_ipv6_server" id="sdns_ipv6_server_0" <% nvram_match_x("", "sdns_ipv6_server", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_TCPServer#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_tcp_server_on_of"><input type="checkbox" id="sdns_tcp_server_fake" <% nvram_match_x("", "sdns_tcp_server", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_tcp_server", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_tcp_server" id="sdns_tcp_server_1" <% nvram_match_x("", "sdns_tcp_server", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_tcp_server" id="sdns_tcp_server_0" <% nvram_match_x("", "sdns_tcp_server", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_ReadLeases#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_read_leases_on_of"><input type="checkbox" id="sdns_read_leases_fake" <% nvram_match_x("", "sdns_read_leases", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_read_leases", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_read_leases" id="sdns_read_leases_1" <% nvram_match_x("", "sdns_read_leases", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_read_leases" id="sdns_read_leases_0" <% nvram_match_x("", "sdns_read_leases", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>

									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Speed#></th></tr>
									<tr>
										<th><#SDNS_SpeedMode#></th>
										<td>
											<select id="speed_preset" class="input" style="width: 260px;" onchange="onSpeedPresetChange();">
												<option value="tcp-syn:443,ping">tcp-syn:443,ping (<#SDNS_Speed_Rec#>)</option>
												<option value="ping,tcp:80,tcp:443">ping,tcp:80,tcp:443</option>
												<option value="tcp:443,tcp:80,ping">tcp:443,tcp:80,ping</option>
												<option value="ping">ping</option>
												<option value="none">none (<#SDNS_Speed_None#>)</option>
												<option value="__custom__"><#SDNS_SpeedCustom#></option>
											</select>
										</td>
									</tr>
									<tr id="row_speed_custom" style="display:none;">
										<th><#SDNS_SpeedCustom#></th>
										<td><input type="text" maxlength="64" class="input" style="width: 260px;" name="sdns_speed_check_mode" value="<% nvram_get_x("", "sdns_speed_check_mode"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_RespMode#></th>
										<td>
											<select name="sdns_response_mode" class="input" style="width: 260px;">
												<option value="first-ping" <% nvram_match_x("", "sdns_response_mode", "first-ping", "selected"); %>><#SDNS_Resp_FirstPing#></option>
												<option value="fastest-ip" <% nvram_match_x("", "sdns_response_mode", "fastest-ip", "selected"); %>><#SDNS_Resp_FastestIP#></option>
												<option value="fastest-response" <% nvram_match_x("", "sdns_response_mode", "fastest-response", "selected"); %>><#SDNS_Resp_FastestResp#></option>
											</select>
										</td>
									</tr>

									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Cache#></th></tr>
									<tr>
										<th><#SDNS_CacheSize#></th>
										<td><input type="text" maxlength="7" class="input" name="sdns_cache_size" value="<% nvram_get_x("", "sdns_cache_size"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_CachePersist#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_cache_persist_on_of"><input type="checkbox" id="sdns_cache_persist_fake" <% nvram_match_x("", "sdns_cache_persist", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_cache_persist", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_cache_persist" id="sdns_cache_persist_1" <% nvram_match_x("", "sdns_cache_persist", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_cache_persist" id="sdns_cache_persist_0" <% nvram_match_x("", "sdns_cache_persist", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_Prefetch#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_prefetch_domain_on_of"><input type="checkbox" id="sdns_prefetch_domain_fake" <% nvram_match_x("", "sdns_prefetch_domain", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_prefetch_domain", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_prefetch_domain" id="sdns_prefetch_domain_1" <% nvram_match_x("", "sdns_prefetch_domain", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_prefetch_domain" id="sdns_prefetch_domain_0" <% nvram_match_x("", "sdns_prefetch_domain", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_ServeExpired#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_serve_expired_on_of"><input type="checkbox" id="sdns_serve_expired_fake" <% nvram_match_x("", "sdns_serve_expired", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_serve_expired", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_serve_expired" id="sdns_serve_expired_1" <% nvram_match_x("", "sdns_serve_expired", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_serve_expired" id="sdns_serve_expired_0" <% nvram_match_x("", "sdns_serve_expired", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_expired_ttl">
										<th><#SDNS_ServeExpiredTTL#></th>
										<td><input type="text" maxlength="7" class="input" name="sdns_serve_expired_ttl" value="<% nvram_get_x("", "sdns_serve_expired_ttl"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_TTLMin#></th>
										<td><input type="text" maxlength="6" class="input" name="sdns_rr_ttl_min" value="<% nvram_get_x("", "sdns_rr_ttl_min"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_TTLMax#></th>
										<td><input type="text" maxlength="6" class="input" name="sdns_rr_ttl_max" value="<% nvram_get_x("", "sdns_rr_ttl_max"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_TTLReplyMax#></th>
										<td><input type="text" maxlength="6" class="input" name="sdns_rr_ttl_reply_max" value="<% nvram_get_x("", "sdns_rr_ttl_reply_max"); %>"></td>
									</tr>

									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Filter#></th></tr>
									<tr>
										<th><#SDNS_Dualstack#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_dualstack_ip_selection_on_of"><input type="checkbox" id="sdns_dualstack_ip_selection_fake" <% nvram_match_x("", "sdns_dualstack_ip_selection", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_dualstack_ip_selection", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_dualstack_ip_selection" id="sdns_dualstack_ip_selection_1" <% nvram_match_x("", "sdns_dualstack_ip_selection", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_dualstack_ip_selection" id="sdns_dualstack_ip_selection_0" <% nvram_match_x("", "sdns_dualstack_ip_selection", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_ds_thresh">
										<th><#SDNS_DualstackThresh#></th>
										<td><input type="text" maxlength="4" class="input" name="sdns_dualstack_threshold" value="<% nvram_get_x("", "sdns_dualstack_threshold"); %>"></td>
									</tr>
									<tr>
										<th><#SDNS_ForceAAAA#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_force_aaaa_soa_on_of"><input type="checkbox" id="sdns_force_aaaa_soa_fake" <% nvram_match_x("", "sdns_force_aaaa_soa", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_force_aaaa_soa", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_force_aaaa_soa" id="sdns_force_aaaa_soa_1" <% nvram_match_x("", "sdns_force_aaaa_soa", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_force_aaaa_soa" id="sdns_force_aaaa_soa_0" <% nvram_match_x("", "sdns_force_aaaa_soa", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_ForceHTTPS#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_force_https_soa_on_of"><input type="checkbox" id="sdns_force_https_soa_fake" <% nvram_match_x("", "sdns_force_https_soa", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_force_https_soa", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_force_https_soa" id="sdns_force_https_soa_1" <% nvram_match_x("", "sdns_force_https_soa", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_force_https_soa" id="sdns_force_https_soa_0" <% nvram_match_x("", "sdns_force_https_soa", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_MDNS#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_mdns_lookup_on_of"><input type="checkbox" id="sdns_mdns_lookup_fake" <% nvram_match_x("", "sdns_mdns_lookup", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_mdns_lookup", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_mdns_lookup" id="sdns_mdns_lookup_1" <% nvram_match_x("", "sdns_mdns_lookup", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_mdns_lookup" id="sdns_mdns_lookup_0" <% nvram_match_x("", "sdns_mdns_lookup", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr>
										<th><#SDNS_ExpandPTR#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_expand_ptr_on_of"><input type="checkbox" id="sdns_expand_ptr_fake" <% nvram_match_x("", "sdns_expand_ptr", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_expand_ptr", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_expand_ptr" id="sdns_expand_ptr_1" <% nvram_match_x("", "sdns_expand_ptr", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_expand_ptr" id="sdns_expand_ptr_0" <% nvram_match_x("", "sdns_expand_ptr", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>

									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Second#></th></tr>
									<tr>
										<th><#SDNS_SecondEnable#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_second_enable_on_of"><input type="checkbox" id="sdns_second_enable_fake" <% nvram_match_x("", "sdns_second_enable", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_second_enable", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_second_enable" id="sdns_second_enable_1" <% nvram_match_x("", "sdns_second_enable", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_second_enable" id="sdns_second_enable_0" <% nvram_match_x("", "sdns_second_enable", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_sec_port">
										<th><#SDNS_SecondPort#></th>
										<td><input type="text" maxlength="5" class="input" name="sdns_second_port" value="<% nvram_get_x("", "sdns_second_port"); %>"></td>
									</tr>
									<tr id="row_sec_group">
										<th><#SDNS_SecondGroup#></th>
										<td><input type="text" maxlength="32" class="input" name="sdns_second_group" value="<% nvram_get_x("", "sdns_second_group"); %>"></td>
									</tr>
									<tr id="row_sec_nospeed">
										<th><#SDNS_SecondNoSpeed#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_second_no_speed_on_of"><input type="checkbox" id="sdns_second_no_speed_fake" <% nvram_match_x("", "sdns_second_no_speed", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_second_no_speed", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_second_no_speed" id="sdns_second_no_speed_1" <% nvram_match_x("", "sdns_second_no_speed", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_second_no_speed" id="sdns_second_no_speed_0" <% nvram_match_x("", "sdns_second_no_speed", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_sec_nocache">
										<th><#SDNS_SecondNoCache#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_second_no_cache_on_of"><input type="checkbox" id="sdns_second_no_cache_fake" <% nvram_match_x("", "sdns_second_no_cache", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_second_no_cache", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_second_no_cache" id="sdns_second_no_cache_1" <% nvram_match_x("", "sdns_second_no_cache", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_second_no_cache" id="sdns_second_no_cache_0" <% nvram_match_x("", "sdns_second_no_cache", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_sec_nods">
										<th><#SDNS_SecondNoDS#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_second_no_dualstack_on_of"><input type="checkbox" id="sdns_second_no_dualstack_fake" <% nvram_match_x("", "sdns_second_no_dualstack", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_second_no_dualstack", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_second_no_dualstack" id="sdns_second_no_dualstack_1" <% nvram_match_x("", "sdns_second_no_dualstack", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_second_no_dualstack" id="sdns_second_no_dualstack_0" <% nvram_match_x("", "sdns_second_no_dualstack", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_sec_norule">
										<th><#SDNS_SecondNoRule#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_second_no_rule_on_of"><input type="checkbox" id="sdns_second_no_rule_fake" <% nvram_match_x("", "sdns_second_no_rule", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_second_no_rule", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_second_no_rule" id="sdns_second_no_rule_1" <% nvram_match_x("", "sdns_second_no_rule", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_second_no_rule" id="sdns_second_no_rule_0" <% nvram_match_x("", "sdns_second_no_rule", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_sec_noaaaa">
										<th><#SDNS_SecondForceAAAA#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_second_force_aaaa_on_of"><input type="checkbox" id="sdns_second_force_aaaa_fake" <% nvram_match_x("", "sdns_second_force_aaaa", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_second_force_aaaa", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_second_force_aaaa" id="sdns_second_force_aaaa_1" <% nvram_match_x("", "sdns_second_force_aaaa", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_second_force_aaaa" id="sdns_second_force_aaaa_0" <% nvram_match_x("", "sdns_second_force_aaaa", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>

									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Log#></th></tr>
									<tr>
										<th><#SDNS_LogLevel#></th>
										<td>
											<select name="sdns_log_level" class="input">
												<option value="off" <% nvram_match_x("", "sdns_log_level", "off", "selected"); %>>off</option>
												<option value="fatal" <% nvram_match_x("", "sdns_log_level", "fatal", "selected"); %>>fatal</option>
												<option value="error" <% nvram_match_x("", "sdns_log_level", "error", "selected"); %>>error</option>
												<option value="warn" <% nvram_match_x("", "sdns_log_level", "warn", "selected"); %>>warn</option>
												<option value="notice" <% nvram_match_x("", "sdns_log_level", "notice", "selected"); %>>notice</option>
												<option value="info" <% nvram_match_x("", "sdns_log_level", "info", "selected"); %>>info</option>
												<option value="debug" <% nvram_match_x("", "sdns_log_level", "debug", "selected"); %>>debug</option>
											</select>
										</td>
									</tr>
									<tr>
										<th><#SDNS_AuditEnable#></th>
										<td>
											<div class="main_itoggle"><div id="sdns_audit_enable_on_of"><input type="checkbox" id="sdns_audit_enable_fake" <% nvram_match_x("", "sdns_audit_enable", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_audit_enable", "0", "value=0"); %>></div></div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_audit_enable" id="sdns_audit_enable_1" <% nvram_match_x("", "sdns_audit_enable", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_audit_enable" id="sdns_audit_enable_0" <% nvram_match_x("", "sdns_audit_enable", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>

									<tr>
										<td colspan="2" style="border-top: 0 none;">
											<br/>
											<center><input class="btn btn-primary" style="width: 219px" type="button" value="<#CTL_apply#>" onclick="applyRule();"></center>
										</td>
									</tr>
								</table>
							</div>
						</div>
					</div>
				</div>
			</div>
		</div>
	</form>
	<div id="footer"></div>
</div>
</body>
</html>
