<!DOCTYPE html>
<html>
<head>
<title></title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">
<script>
var restart_time = 2;
var redirect_url = "/SmartDNS.asp";
function restart_needed_time(second){
	restart_time = second;
}
function Callback(){
	if (parent && parent.showLoading) {
		parent.showLoading(restart_time, "waiting");
	}
	setTimeout(function(){
		window.top.location.href = redirect_url;
	}, restart_time * 1000);
}
</script>
</head>
<body onload="Callback();">
<% smartdns_action(); %>
</body>
</html>
