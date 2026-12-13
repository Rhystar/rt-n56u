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

<script>
var $j = jQuery.noConflict();
<% smartdns_status(); %>

var ADBLOCK_PRESETS = {
	"anti_ad":        "https://anti-ad.net/anti-ad-for-smartdns.conf",
	"adrules_gcore":  "https://gcore.jsdelivr.net/gh/Cats-Team/AdRules@main/smart-dns.conf",
	"awavenue_gcore": "https://gcore.jsdelivr.net/gh/TG-Twilight/AWAvenue-Ads-Rule@main/Filters/AWAvenue-Ads-Rule-SmartDNS.conf",
	"adrules":        "https://adrules.top/smart-dns.conf",
	"anti_ad_gh":     "https://raw.githubusercontent.com/privacy-protection-tools/anti-AD/master/anti-ad-for-smartdns.conf"
};

$j(document).ready(function(){
	init_itoggle('sdns_adblock_enable', updateAdblockVisibility);
});

function initial(){
	show_banner(2);
	show_menu(5,15,3);
	show_footer();
	renderAdblockStatus();
	updateAdblockVisibility();
}

function escHtml(s){
	return String(s || "").replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");
}

function updateAdblockVisibility(){
	var on = document.form.sdns_adblock_enable[0].checked;
	var rows = ['row_ab_status', 'row_ab_preset', 'row_ab_url', 'row_ab_auto'];
	for (var i = 0; i < rows.length; i++) {
		showhide_div(rows[i], on ? 1 : 0);
	}
}

function renderAdblockStatus(){
	var el = E('ab_status_badge');
	var ab = (typeof sdns_adblock !== 'undefined') ? sdns_adblock : {state:"none", count:"0", time:"", msg:""};
	var cnt = parseInt(ab.count, 10) || 0;
	var html = '';

	if (ab.state == "updating") {
		html = '<span class="label label-info"><#SDNS_Adblock_StUpdating#></span>';
		if (cnt > 0) html += ' <span style="color:#666; font-size:12px;">(' + cnt + ' <#SDNS_Adblock_Entries#>)</span>';
		setTimeout(function(){ location.reload(); }, 4000);
	} else if (ab.state == "ok" && cnt > 0) {
		html = '<span class="label label-success"><#SDNS_Adblock_StOk#></span>';
		html += ' <span style="color:#444; font-size:12px; margin-left:4px;">' + cnt + ' <#SDNS_Adblock_Entries#></span>';
		if (ab.time) html += ' <span style="color:#888; font-size:11px; margin-left:4px;">(' + escHtml(ab.time) + ')</span>';
	} else if (ab.state == "fail") {
		html = '<span class="label label-important"><#SDNS_Adblock_StFail#></span>';
		if (ab.msg) html += ' <span style="color:#b94a48; font-size:12px; margin-left:4px;">' + escHtml(ab.msg) + '</span>';
		if (cnt > 0) html += ' <span style="color:#777; font-size:11px; margin-left:4px;">(' + cnt + ' <#SDNS_Adblock_Entries#>)</span>';
	} else {
		html = '<span class="label"><#SDNS_Adblock_StNone#></span>';
	}
	el.innerHTML = html;
}

function applyAdblockPreset(){
	var k = E('ab_preset').value;
	if (k && ADBLOCK_PRESETS[k]) {
		document.form.sdns_adblock_url.value = ADBLOCK_PRESETS[k];
	}
}

function doAdblockAction(act){
	if (act == "update_adblock") {
		var u = document.form.sdns_adblock_url.value.replace(/^\s+|\s+$/g, '');
		if (!/^https?:\/\/\S+$/i.test(u)) {
			alert("Please enter a valid http:// or https:// URL.");
			document.form.sdns_adblock_url.focus();
			return;
		}
		document.actForm.sdns_adblock_url.value = u;
		document.actForm.sdns_adblock_enable.value = document.form.sdns_adblock_enable[0].checked ? "1" : "0";
		document.actForm.sdns_adblock_auto_update.value = document.form.sdns_adblock_auto_update.value;
	}
	showLoading();
	document.actForm.sdns_action.value = act;
	document.actForm.next_page.value = "/SmartDNS_rules.asp";
	document.actForm.submit();
}

function applyRule(){
	if (document.form.sdns_adblock_enable[0].checked) {
		var u = document.form.sdns_adblock_url.value.replace(/^\s+|\s+$/g, '');
		if (!/^https?:\/\/\S+$/i.test(u)) {
			alert("Please enter a valid http:// or https:// URL.");
			document.form.sdns_adblock_url.focus();
			return;
		}
		document.form.sdns_adblock_url.value = u;
	}
	showLoading();
	document.form.action_mode.value = " Apply ";
	document.form.current_page.value = "/SmartDNS_rules.asp";
	document.form.next_page.value = "";
	document.form.submit();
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
		<input type="hidden" name="next_page" value="/SmartDNS_rules.asp">
		<input type="hidden" name="sdns_adblock_url" value="">
		<input type="hidden" name="sdns_adblock_enable" value="">
		<input type="hidden" name="sdns_adblock_auto_update" value="">
	</form>

	<form method="post" name="form" action="/start_apply.htm" target="hidden_frame">
		<input type="hidden" name="current_page" value="SmartDNS_rules.asp">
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
						<ul class="clearfix"><li><div id="subMenu" class="accordion"></div></li></ul>
					</div>
				</div>

				<div class="span9">
					<div class="box well grad_colour_dark_blue">
						<h2 class="box_head round_top"><#SDNS_Menu#> - <#SDNS_Tab_Rules#></h2>
						<div class="round_bottom">
							<div class="row-fluid">
								<div id="tabMenu" class="submenuBlock"></div>

								<table width="100%" cellpadding="4" cellspacing="0" class="table">
									<tr><th colspan="2" style="background-color: #E3E3E3;"><#SDNS_Sec_Adblock#></th></tr>
									<tr>
										<th width="30%"><#SDNS_Adblock_Enable#></th>
										<td>
											<div class="main_itoggle">
												<div id="sdns_adblock_enable_on_of">
													<input type="checkbox" id="sdns_adblock_enable_fake" <% nvram_match_x("", "sdns_adblock_enable", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_adblock_enable", "0", "value=0"); %>>
												</div>
											</div>
											<div style="position: absolute; margin-left: -10000px;">
												<input type="radio" value="1" name="sdns_adblock_enable" id="sdns_adblock_enable_1" <% nvram_match_x("", "sdns_adblock_enable", "1", "checked"); %>><#checkbox_Yes#>
												<input type="radio" value="0" name="sdns_adblock_enable" id="sdns_adblock_enable_0" <% nvram_match_x("", "sdns_adblock_enable", "0", "checked"); %>><#checkbox_No#>
											</div>
										</td>
									</tr>
									<tr id="row_ab_status">
										<th><#SDNS_Adblock_Status#></th>
										<td>
											<span id="ab_status_badge"></span>
											<div style="float:right;">
												<input type="button" class="btn btn-mini btn-info" value="<#SDNS_Adblock_UpdateNow#>" onclick="doAdblockAction('update_adblock');">
												<input type="button" class="btn btn-mini btn-warning" value="<#SDNS_Adblock_Clear#>" onclick="doAdblockAction('clear_adblock');">
											</div>
										</td>
									</tr>
									<tr id="row_ab_preset">
										<th><#SDNS_Adblock_Preset#></th>
										<td>
											<select id="ab_preset" class="input" style="width: 300px;" onchange="applyAdblockPreset();">
												<option value=""><#SDNS_Srv_PresetSel#></option>
												<option value="anti_ad">anti-AD (anti-ad.net)</option>
												<option value="adrules_gcore">AdRules (jsDelivr GCore)</option>
												<option value="awavenue_gcore">AWAvenue Ads Rule (jsDelivr GCore)</option>
												<option value="adrules">AdRules (adrules.top)</option>
												<option value="anti_ad_gh">anti-AD (GitHub)</option>
											</select>
										</td>
									</tr>
									<tr id="row_ab_url">
										<th><#SDNS_Adblock_Url#></th>
										<td>
											<input type="text" maxlength="256" class="input span11" name="sdns_adblock_url" value="<% nvram_get_x("", "sdns_adblock_url"); %>" placeholder="https://anti-ad.net/anti-ad-for-smartdns.conf">
										</td>
									</tr>
									<tr id="row_ab_auto">
										<th><#SDNS_Adblock_Auto#></th>
										<td>
											<select name="sdns_adblock_auto_update" class="input" style="width: 180px;">
												<option value="0" <% nvram_match_x("", "sdns_adblock_auto_update", "0", "selected"); %>><#SDNS_Adblock_Auto0#></option>
												<option value="1" <% nvram_match_x("", "sdns_adblock_auto_update", "1", "selected"); %>><#SDNS_Adblock_Auto1#></option>
												<option value="3" <% nvram_match_x("", "sdns_adblock_auto_update", "3", "selected"); %>><#SDNS_Adblock_Auto3#></option>
												<option value="7" <% nvram_match_x("", "sdns_adblock_auto_update", "7", "selected"); %>><#SDNS_Adblock_Auto7#></option>
											</select>
										</td>
									</tr>
								</table>

								<table width="100%" cellpadding="4" cellspacing="0" class="table">
									<tr><th style="background-color: #E3E3E3;"><#SDNS_Rules_Addr#></th></tr>
									<tr>
										<td>
											<textarea rows="7" wrap="off" spellcheck="false" maxlength="32768" class="span12" name="sdnscfg.address.conf" style="font-family:'Courier New'; font-size:12px;"><% nvram_dump("sdnscfg.address.conf",""); %></textarea>
										</td>
									</tr>

									<tr><th style="background-color: #E3E3E3;"><#SDNS_Rules_Domain#></th></tr>
									<tr>
										<td>
											<textarea rows="7" wrap="off" spellcheck="false" maxlength="32768" class="span12" name="sdnscfg.domain_rules.conf" style="font-family:'Courier New'; font-size:12px;"><% nvram_dump("sdnscfg.domain_rules.conf",""); %></textarea>
										</td>
									</tr>

									<tr><th style="background-color: #E3E3E3;"><#SDNS_Rules_Custom#></th></tr>
									<tr>
										<td>
											<textarea rows="9" wrap="off" spellcheck="false" maxlength="32768" class="span12" name="sdnscfg.custom.conf" style="font-family:'Courier New'; font-size:12px;"><% nvram_dump("sdnscfg.custom.conf",""); %></textarea>
										</td>
									</tr>

									<tr>
										<td style="border-top: 0 none;">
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
