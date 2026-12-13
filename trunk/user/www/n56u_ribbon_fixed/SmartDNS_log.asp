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

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/popup.js"></script>

<script>
var $j = jQuery.noConflict();

function initial(){
	show_banner(2);
	show_menu(5,15,4);
	show_footer();
	switchView('runtime');
}

function switchView(v){
	E('pane_runtime').style.display = (v == 'runtime') ? '' : 'none';
	E('pane_audit').style.display   = (v == 'audit')   ? '' : 'none';
	E('pane_conf').style.display    = (v == 'conf')    ? '' : 'none';
	E('btn_v_runtime').className = 'btn ' + (v == 'runtime' ? 'btn-info' : '');
	E('btn_v_audit').className   = 'btn ' + (v == 'audit'   ? 'btn-info' : '');
	E('btn_v_conf').className    = 'btn ' + (v == 'conf'    ? 'btn-info' : '');
	if (v == 'runtime') {
		var ta = E('ta_runtime');
		ta.scrollTop = ta.scrollHeight;
	} else if (v == 'audit') {
		var ta2 = E('ta_audit');
		ta2.scrollTop = ta2.scrollHeight;
	}
}

function doLogAction(act){
	showLoading();
	document.actForm.sdns_action.value = act;
	document.actForm.next_page.value = "/SmartDNS_log.asp";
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
		<input type="hidden" name="next_page" value="/SmartDNS_log.asp">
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
					<h2 class="box_head round_top"><#SDNS_Menu#> - <#SDNS_Tab_Log#></h2>
					<div class="round_bottom">
						<div class="row-fluid">
							<div id="tabMenu" class="submenuBlock"></div>

							<div style="padding: 10px;">
								<div class="btn-group">
									<button type="button" id="btn_v_runtime" class="btn btn-info" onclick="switchView('runtime');"><#SDNS_Log_Runtime#></button>
									<button type="button" id="btn_v_audit" class="btn" onclick="switchView('audit');"><#SDNS_Log_Audit#></button>
									<button type="button" id="btn_v_conf" class="btn" onclick="switchView('conf');"><#SDNS_Log_Conf#></button>
								</div>
								<div style="float:right;">
									<button type="button" class="btn btn-primary" onclick="location.reload();"><#SDNS_Log_Refresh#></button>
									<button type="button" class="btn btn-warning" onclick="doLogAction('clear_log');"><#SDNS_Log_Clear#></button>
								</div>
							</div>

							<table width="100%" cellpadding="4" cellspacing="0" class="table">
								<tr id="pane_runtime">
									<td>
										<textarea id="ta_runtime" rows="24" class="span12" style="font-family:'Courier New'; font-size:12px;" readonly="readonly" wrap="off"><% nvram_dump("smartdns.log",""); %></textarea>
									</td>
								</tr>
								<tr id="pane_audit" style="display:none;">
									<td>
										<textarea id="ta_audit" rows="24" class="span12" style="font-family:'Courier New'; font-size:12px;" readonly="readonly" wrap="off"><% nvram_dump("smartdns-audit.log",""); %></textarea>
									</td>
								</tr>
								<tr id="pane_conf" style="display:none;">
									<td>
										<textarea id="ta_conf" rows="24" class="span12" style="font-family:'Courier New'; font-size:12px;" readonly="readonly" wrap="off"><% nvram_dump("smartdns.conf",""); %></textarea>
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
