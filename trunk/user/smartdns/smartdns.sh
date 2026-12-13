#!/bin/sh

STORAGE_DIR="/etc/storage/smartdns"
CONF_FILE="/tmp/smartdns.conf"
PID_FILE="/var/run/smartdns.pid"
LOG_FILE="/tmp/smartdns.log"
AUDIT_FILE="/tmp/smartdns-audit.log"
CACHE_FILE="/tmp/smartdns.cache"
ADBLOCK_FILE="/tmp/smartdns-adblock.conf"
ADBLOCK_META="/tmp/smartdns-adblock.meta"
ADBLOCK_LOCK="/tmp/smartdns-adblock.lock"
ADBLOCK_DEFAULT_URL="https://anti-ad.net/anti-ad-for-smartdns.conf"
BIN="/usr/bin/smartdns"

init_storage() {
	[ -d "$STORAGE_DIR" ] || mkdir -p "$STORAGE_DIR"

	if [ ! -f "$STORAGE_DIR/custom.conf" ]; then
		cat > "$STORAGE_DIR/custom.conf" << "EOC"
# SmartDNS custom configuration (included via conf-file)
# domain-rule /example.com/ -speed-check-mode none
# ipset /example.com/my_ipset
# proxy-server socks5://127.0.0.1:1080 -name proxy1
EOC
	fi

	if [ ! -f "$STORAGE_DIR/address.conf" ]; then
		cat > "$STORAGE_DIR/address.conf" << "EOA"
# SmartDNS address & custom block rules
# address /ad.example.com/#
# address /nas.lan/192.168.31.10
EOA
	fi

	if [ ! -f "$STORAGE_DIR/domain_rules.conf" ]; then
		cat > "$STORAGE_DIR/domain_rules.conf" << "EOD"
# SmartDNS domain routing rules
# nameserver /example.org/overseas
# domain-rule /example.org/ -no-cache
EOD
	fi
}

reset_servers() {
	local i=0
	local old_num="$(nvram get sdns_srv_num_x)"
	[ -z "$old_num" ] && old_num=0
	while [ "$i" -lt "$old_num" ]; do
		nvram unset "sdns_srv_enable_x$i"
		nvram unset "sdns_srv_name_x$i"
		nvram unset "sdns_srv_type_x$i"
		nvram unset "sdns_srv_addr_x$i"
		nvram unset "sdns_srv_port_x$i"
		nvram unset "sdns_srv_group_x$i"
		nvram unset "sdns_srv_flags_x$i"
		nvram unset "sdns_srv_args_x$i"
		i=$((i + 1))
	done

	nvram set sdns_srv_num_x=4

	nvram set sdns_srv_enable_x0=1
	nvram set sdns_srv_name_x0="AliDNS-Bootstrap"
	nvram set sdns_srv_type_x0="udp"
	nvram set sdns_srv_addr_x0="223.5.5.5"
	nvram set sdns_srv_port_x0="53"
	nvram set sdns_srv_group_x0=""
	nvram set sdns_srv_flags_x0="B"
	nvram set sdns_srv_args_x0=""

	nvram set sdns_srv_enable_x1=1
	nvram set sdns_srv_name_x1="AliDNS-DoH"
	nvram set sdns_srv_type_x1="https"
	nvram set sdns_srv_addr_x1="https://223.5.5.5/dns-query"
	nvram set sdns_srv_port_x1="443"
	nvram set sdns_srv_group_x1=""
	nvram set sdns_srv_flags_x1=""
	nvram set sdns_srv_args_x1="-host-name dns.alidns.com -tls-host-verify dns.alidns.com"

	nvram set sdns_srv_enable_x2=1
	nvram set sdns_srv_name_x2="DNSPod-DoT"
	nvram set sdns_srv_type_x2="tls"
	nvram set sdns_srv_addr_x2="1.12.12.12"
	nvram set sdns_srv_port_x2="853"
	nvram set sdns_srv_group_x2=""
	nvram set sdns_srv_flags_x2=""
	nvram set sdns_srv_args_x2="-host-name dot.pub -tls-host-verify dot.pub"

	nvram set sdns_srv_enable_x3=1
	nvram set sdns_srv_name_x3="114DNS-Fallback"
	nvram set sdns_srv_type_x3="udp"
	nvram set sdns_srv_addr_x3="114.114.114.114"
	nvram set sdns_srv_port_x3="53"
	nvram set sdns_srv_group_x3=""
	nvram set sdns_srv_flags_x3="F"
	nvram set sdns_srv_args_x3=""

	nvram commit
}

get_nv() {
	local val="$(nvram get "$1")"
	if [ -z "$val" ]; then
		echo "$2"
	else
		echo "$val"
	fi
}

write_adblock_meta() {
	local st="$1"
	local cnt="$2"
	local tm="$3"
	local msg="$4"
	cat > "${ADBLOCK_META}.tmp" <<EOM
state=${st}
count=${cnt}
time=${tm}
msg=${msg}
EOM
	mv -f "${ADBLOCK_META}.tmp" "$ADBLOCK_META"
}

sync_adblock_cron() {
	local en="$(get_nv sdns_enable 0)"
	local ab_en="$(get_nv sdns_adblock_enable 0)"
	local interval="$(get_nv sdns_adblock_auto_update 1)"
	local user="$(get_nv http_username admin)"
	local cdir="/etc/storage/cron/crontabs"
	local cfile="${cdir}/${user}"
	local tag="/usr/bin/smartdns.sh update_adblock"
	local want=""

	if [ "$en" = "1" ] && [ "$ab_en" = "1" ]; then
		case "$interval" in
			1) want="30 4 * * * ${tag} >/dev/null 2>&1" ;;
			3) want="30 4 */3 * * ${tag} >/dev/null 2>&1" ;;
			7) want="30 4 * * 0 ${tag} >/dev/null 2>&1" ;;
			*) want="" ;;
		esac
	fi

	mkdir -p "$cdir"
	local old=""
	[ -f "$cfile" ] && old="$(grep "$tag" "$cfile" 2>/dev/null | head -n 1)"
	if [ "$old" = "$want" ]; then
		return 0
	fi

	if [ -f "$cfile" ]; then
		grep -v "$tag" "$cfile" > "${cfile}.tmp" 2>/dev/null || : > "${cfile}.tmp"
	else
		: > "${cfile}.tmp"
	fi
	[ -n "$want" ] && echo "$want" >> "${cfile}.tmp"
	mv -f "${cfile}.tmp" "$cfile"
	chmod 600 "$cfile" 2>/dev/null || true

	if pidof crond >/dev/null 2>&1; then
		killall -HUP crond 2>/dev/null || true
	fi
}

adblock_kill_existing() {
	if [ -f "$ADBLOCK_LOCK" ]; then
		local lpid="$(cat "$ADBLOCK_LOCK" 2>/dev/null)"
		if [ -n "$lpid" ] && [ "$lpid" != "$$" ] && kill -0 "$lpid" 2>/dev/null; then
			kill -TERM "$lpid" 2>/dev/null || true
		fi
		rm -f "$ADBLOCK_LOCK"
	fi
	if [ -f /tmp/smartdns-adblock.dl.pid ]; then
		local dpid="$(cat /tmp/smartdns-adblock.dl.pid 2>/dev/null)"
		[ -n "$dpid" ] && kill -TERM "$dpid" 2>/dev/null || true
		rm -f /tmp/smartdns-adblock.dl.pid
	fi
}

adblock_lock_acquire() {
	local force="$1"
	if [ -f "$ADBLOCK_LOCK" ]; then
		local lpid="$(cat "$ADBLOCK_LOCK" 2>/dev/null)"
		if [ -n "$lpid" ] && kill -0 "$lpid" 2>/dev/null; then
			if [ "$force" = "force" ]; then
				adblock_kill_existing
				usleep 200000 2>/dev/null || sleep 1
			else
				return 1
			fi
		else
			rm -f "$ADBLOCK_LOCK"
		fi
	fi
	echo "$$" > "$ADBLOCK_LOCK"
	return 0
}

adblock_lock_release() {
	rm -f "$ADBLOCK_LOCK"
}

fetch_and_convert_adblock() {
	local url="$1"
	local dl_file="/tmp/smartdns-adblock.dl"
	local out_file="/tmp/smartdns-adblock.out"
	local now="$(date '+%Y-%m-%d %H:%M:%S')"

	case "$url" in
		http://*|https://*) ;;
		*)
			write_adblock_meta "fail" "0" "$now" "Invalid URL"
			return 1
			;;
	esac
	case "$url" in
		*[[:space:]]*)
			write_adblock_meta "fail" "0" "$now" "Invalid URL"
			return 1
			;;
	esac

	rm -f "$dl_file" "$out_file"

	local rc=1
	if [ -x /usr/bin/curl ]; then
		# Prefer IPv4 first (avoids slow/blackholed CDN IPv6 routes), fallback to dual-stack
		/usr/bin/curl -4 -fsSL --compressed --connect-timeout 10 --max-time 45 --speed-limit 2048 --speed-time 15 -A "SmartDNS-Padavan" "$url" -o "$dl_file" 2>/dev/null &
		local cpid=$!
		echo "$cpid" > /tmp/smartdns-adblock.dl.pid
		wait "$cpid"
		rc=$?
		rm -f /tmp/smartdns-adblock.dl.pid
		if [ "$rc" -ne 0 ] || [ ! -s "$dl_file" ]; then
			rm -f "$dl_file"
			/usr/bin/curl -fsSL --compressed --connect-timeout 10 --max-time 45 --speed-limit 2048 --speed-time 15 -A "SmartDNS-Padavan" "$url" -o "$dl_file" 2>/dev/null &
			cpid=$!
			echo "$cpid" > /tmp/smartdns-adblock.dl.pid
			wait "$cpid"
			rc=$?
			rm -f /tmp/smartdns-adblock.dl.pid
		fi
	elif [ -x /usr/bin/wget ]; then
		/usr/bin/wget -q -T 45 -O "$dl_file" "$url" 2>/dev/null
		rc=$?
	fi

	if [ "$rc" -ne 0 ] || [ ! -s "$dl_file" ]; then
		rm -f "$dl_file"
		write_adblock_meta "fail" "0" "$now" "Download failed (rc=$rc)"
		return 1
	fi

	# Reject HTML error pages
	if head -n 5 "$dl_file" | grep -iqE '<html|<!doctype'; then
		rm -f "$dl_file"
		write_adblock_meta "fail" "0" "$now" "Invalid rule format (HTML)"
		return 1
	fi

	# Normalize SmartDNS conf / hosts / plain domain list into SmartDNS address rules
	awk '
	{
		sub(/\r$/, "")
		if ($0 ~ /^[[:space:]]*$/ || $0 ~ /^[[:space:]]*[#!]/) next
		if ($0 ~ /^[[:space:]]*(address|domain-rules|domain-rule|nameserver|bogus-nxdomain|domain-set)[[:space:]]+/) {
			print $0
			cnt++
			next
		}
		if ($0 ~ /^[[:space:]]*(0\.0\.0\.0|127\.0\.0\.1|::)[[:space:]]+([A-Za-z0-9_-]+\.)+[A-Za-z]{2,}([[:space:]]|$)/) {
			d = $2
			if (d != "localhost" && d != "localhost.localdomain" && d != "broadcasthost" && d != "local") {
				print "address /" d "/#"
				cnt++
			}
			next
		}
		if ($0 ~ /^[[:space:]]*([A-Za-z0-9_-]+\.)+[A-Za-z]{2,}[[:space:]]*$/) {
			gsub(/^[[:space:]]+|[[:space:]]+$/, "")
			print "address /" $0 "/#"
			cnt++
			next
		}
	}
	END {
		if (cnt + 0 < 1) exit 2
	}
	' "$dl_file" > "$out_file"
	local awk_rc=$?
	rm -f "$dl_file"

	if [ "$awk_rc" -ne 0 ] || [ ! -s "$out_file" ]; then
		rm -f "$out_file"
		write_adblock_meta "fail" "0" "$now" "No valid rules found"
		return 1
	fi

	local count="$(wc -l < "$out_file" | tr -d ' ')"
	mv -f "$out_file" "$ADBLOCK_FILE"
	write_adblock_meta "ok" "$count" "$now" ""
	logger -t smartdns "adblock rules updated: ${count} entries"
	return 0
}

notify_rc_restart() {
	mkdir -p /tmp/rc_notification
	touch /tmp/rc_notification/restart_smartdns
	killall -SIGUSR1 rc 2>/dev/null || true
}

func_update_adblock() {
	local force_mode="$1"
	local url="$(get_nv sdns_adblock_url "$ADBLOCK_DEFAULT_URL")"
	local now="$(date '+%Y-%m-%d %H:%M:%S')"
	local prev_cnt="0"
	local prev_time=""

	if ! adblock_lock_acquire "$force_mode"; then
		return 0
	fi
	trap 'rm -f /tmp/smartdns-adblock.dl.pid; adblock_lock_release' EXIT

	if [ -f "$ADBLOCK_META" ]; then
		prev_cnt="$(sed -n 's/^count=//p' "$ADBLOCK_META" 2>/dev/null | head -n 1)"
		prev_time="$(sed -n 's/^time=//p' "$ADBLOCK_META" 2>/dev/null | head -n 1)"
	fi
	write_adblock_meta "updating" "${prev_cnt:-0}" "$prev_time" ""

	if fetch_and_convert_adblock "$url"; then
		if [ "$(get_nv sdns_enable 0)" = "1" ] && [ "$(get_nv sdns_adblock_enable 0)" = "1" ]; then
			notify_rc_restart
		fi
	else
		# Preserve old working rule count/time if an existing file is still active
		if [ -s "$ADBLOCK_FILE" ] && [ -n "$prev_cnt" ] && [ "$prev_cnt" != "0" ]; then
			local err_msg="$(sed -n 's/^msg=//p' "$ADBLOCK_META" 2>/dev/null | head -n 1)"
			write_adblock_meta "fail" "$prev_cnt" "$prev_time" "$err_msg"
		fi
	fi

	adblock_lock_release
	trap - EXIT
}

func_update_adblock_bg() {
	local tries=0
	while [ "$tries" -lt 3 ]; do
		[ "$(get_nv sdns_enable 0)" = "1" ] || exit 0
		[ "$(get_nv sdns_adblock_enable 0)" = "1" ] || exit 0
		[ -s "$ADBLOCK_FILE" ] && exit 0
		if func_update_adblock; then
			[ -s "$ADBLOCK_FILE" ] && exit 0
		fi
		tries=$((tries + 1))
		sleep 15
	done
}

func_clear_adblock() {
	adblock_kill_existing
	rm -f "$ADBLOCK_FILE" "$ADBLOCK_META" /tmp/smartdns-adblock.dl /tmp/smartdns-adblock.out
}

gen_conf() {
	init_storage

	local redirect="$(get_nv sdns_redirect 1)"
	local port="$(get_nv sdns_port 6053)"
	local srv_name="$(get_nv sdns_server_name smartdns)"
	local ipv6_srv="$(get_nv sdns_ipv6_server 1)"
	local tcp_srv="$(get_nv sdns_tcp_server 1)"
	local bind_all="$(get_nv sdns_bind_all 0)"
	local speed_mode="$(get_nv sdns_speed_check_mode tcp-syn:443,ping)"
	local resp_mode="$(get_nv sdns_response_mode first-ping)"
	local cache_size="$(get_nv sdns_cache_size 4096)"
	local cache_persist="$(get_nv sdns_cache_persist 0)"
	local prefetch="$(get_nv sdns_prefetch_domain 1)"
	local serve_exp="$(get_nv sdns_serve_expired 1)"
	local serve_exp_ttl="$(get_nv sdns_serve_expired_ttl 86400)"
	local ttl_min="$(get_nv sdns_rr_ttl_min 60)"
	local ttl_max="$(get_nv sdns_rr_ttl_max 86400)"
	local ttl_reply_max="$(get_nv sdns_rr_ttl_reply_max 0)"
	local dualstack="$(get_nv sdns_dualstack_ip_selection 1)"
	local ds_thresh="$(get_nv sdns_dualstack_threshold 10)"
	local force_aaaa="$(get_nv sdns_force_aaaa_soa 0)"
	local force_https="$(get_nv sdns_force_https_soa 1)"
	local mdns_lookup="$(get_nv sdns_mdns_lookup 0)"
	local expand_ptr="$(get_nv sdns_expand_ptr 1)"
	local read_leases="$(get_nv sdns_read_leases 1)"
	local log_level="$(get_nv sdns_log_level info)"
	local audit_en="$(get_nv sdns_audit_enable 0)"
	local adblock_en="$(get_nv sdns_adblock_enable 0)"

	local second_en="$(get_nv sdns_second_enable 0)"
	local second_port="$(get_nv sdns_second_port 7053)"
	local second_group="$(nvram get sdns_second_group)"
	local second_no_speed="$(get_nv sdns_second_no_speed 1)"
	local second_no_cache="$(get_nv sdns_second_no_cache 0)"
	local second_no_ds="$(get_nv sdns_second_no_dualstack 1)"
	local second_no_rule="$(get_nv sdns_second_no_rule 0)"
	local second_no_aaaa="$(get_nv sdns_second_force_aaaa 0)"

	# Determine listen address and port
	local listen_port="$port"
	local bind_addr="127.0.0.1"
	if [ "$redirect" = "2" ]; then
		listen_port="53"
		if [ "$ipv6_srv" = "1" ] && [ -d /proc/sys/net/ipv6 ]; then
			bind_addr="[::]"
		else
			bind_addr=""
		fi
	elif [ "$redirect" = "0" ] || [ "$bind_all" = "1" ]; then
		if [ "$ipv6_srv" = "1" ] && [ -d /proc/sys/net/ipv6 ]; then
			bind_addr="[::]"
		else
			bind_addr=""
		fi
	fi

	{
		echo "# Auto-generated by /usr/bin/smartdns.sh - do not edit directly"
		echo "server-name $srv_name"
		echo "bind ${bind_addr}:${listen_port}"
		if [ "$tcp_srv" = "1" ]; then
			echo "bind-tcp ${bind_addr}:${listen_port}"
		fi

		if [ "$second_en" = "1" ] && [ -n "$second_port" ] && [ "$second_port" != "$listen_port" ]; then
			local s_bind=""
			if [ "$ipv6_srv" = "1" ] && [ -d /proc/sys/net/ipv6 ]; then
				s_bind="[::]"
			fi
			local s_opts=""
			[ -n "$second_group" ] && s_opts="$s_opts -group $second_group"
			[ "$second_no_speed" = "1" ] && s_opts="$s_opts -no-speed-check"
			[ "$second_no_cache" = "1" ] && s_opts="$s_opts -no-cache"
			[ "$second_no_ds" = "1" ] && s_opts="$s_opts -no-dualstack-selection"
			if [ "$second_no_rule" = "1" ]; then
				s_opts="$s_opts -no-rule-addr -no-rule-nameserver -no-rule-ipset -no-rule-soa"
			fi
			[ "$second_no_aaaa" = "1" ] && s_opts="$s_opts -force-aaaa-soa"
			echo "bind ${s_bind}:${second_port}${s_opts}"
			if [ "$tcp_srv" = "1" ]; then
				echo "bind-tcp ${s_bind}:${second_port}${s_opts}"
			fi
		fi

		echo "speed-check-mode $speed_mode"
		echo "response-mode $resp_mode"

		echo "cache-size $cache_size"
		if [ "$cache_persist" = "1" ]; then
			echo "cache-persist yes"
			echo "cache-file $CACHE_FILE"
		else
			echo "cache-persist no"
		fi
		if [ "$prefetch" = "1" ]; then
			echo "prefetch-domain yes"
		else
			echo "prefetch-domain no"
		fi
		if [ "$serve_exp" = "1" ]; then
			echo "serve-expired yes"
			echo "serve-expired-ttl $serve_exp_ttl"
		else
			echo "serve-expired no"
		fi

		[ -n "$ttl_min" ] && [ "$ttl_min" != "0" ] && echo "rr-ttl-min $ttl_min"
		[ -n "$ttl_max" ] && [ "$ttl_max" != "0" ] && echo "rr-ttl-max $ttl_max"
		[ -n "$ttl_reply_max" ] && [ "$ttl_reply_max" != "0" ] && echo "rr-ttl-reply-max $ttl_reply_max"

		if [ "$dualstack" = "1" ]; then
			echo "dualstack-ip-selection yes"
			[ -n "$ds_thresh" ] && echo "dualstack-ip-selection-threshold $ds_thresh"
		else
			echo "dualstack-ip-selection no"
		fi

		[ "$force_aaaa" = "1" ] && echo "force-AAAA-SOA yes"
		[ "$force_https" = "1" ] && echo "force-qtype-SOA 65"
		[ "$mdns_lookup" = "1" ] && echo "mdns-lookup yes"
		[ "$expand_ptr" = "1" ] && echo "expand-ptr-from-address yes"

		if [ "$read_leases" = "1" ]; then
			[ -f /etc/hosts ] && echo "hosts-file /etc/hosts"
			[ -f /tmp/dnsmasq.leases ] && echo "dnsmasq-lease-file /tmp/dnsmasq.leases"
		fi

		echo "log-level $log_level"
		echo "log-file $LOG_FILE"
		echo "log-size 256k"
		echo "log-num 1"

		if [ "$audit_en" = "1" ]; then
			echo "audit-enable yes"
			echo "audit-file $AUDIT_FILE"
			echo "audit-size 256k"
			echo "audit-num 1"
		else
			echo "audit-enable no"
		fi

		echo ""
		echo "# Upstream DNS servers"
		local num="$(get_nv sdns_srv_num_x 0)"
		local i=0
		local added=0
		while [ "$i" -lt "$num" ]; do
			local en="$(nvram get sdns_srv_enable_x$i)"
			local stype="$(nvram get sdns_srv_type_x$i)"
			local saddr="$(nvram get sdns_srv_addr_x$i)"
			local sport="$(nvram get sdns_srv_port_x$i)"
			local sgrp="$(nvram get sdns_srv_group_x$i)"
			local sflg="$(nvram get sdns_srv_flags_x$i)"
			local sargs="$(nvram get sdns_srv_args_x$i)"

			if [ "$en" = "1" ] && [ -n "$saddr" ]; then
				local cmd="server"
				local target="$saddr"
				case "$stype" in
					tcp)
						cmd="server-tcp"
						case "$saddr" in *:*) ;; *) [ -n "$sport" ] && [ "$sport" != "53" ] && target="${saddr}:${sport}" ;; esac
						;;
					tls)
						cmd="server-tls"
						case "$saddr" in *:*) ;; *) [ -n "$sport" ] && [ "$sport" != "53" ] && target="${saddr}:${sport}" ;; esac
						;;
					https)
						cmd="server-https"
						target="$saddr"
						;;
					*)
						cmd="server"
						case "$saddr" in *:*) ;; *) [ -n "$sport" ] && [ "$sport" != "53" ] && target="${saddr}:${sport}" ;; esac
						;;
				esac
				local line="$cmd $target"
				[ -n "$sgrp" ] && line="$line -group $sgrp"
				case "$sflg" in *E*) line="$line -exclude-default-group" ;; esac
				case "$sflg" in *B*) line="$line -bootstrap-dns" ;; esac
				case "$sflg" in *F*) line="$line -fallback" ;; esac
				case "$sflg" in *N*) line="$line -no-check-certificate" ;; esac
				[ -n "$sargs" ] && line="$line $sargs"
				echo "$line"
				added=$((added + 1))
			fi
			i=$((i + 1))
		done

		if [ "$added" -eq 0 ]; then
			echo "# Fallback safety upstream when no servers are enabled"
			echo "server 223.5.5.5"
			echo "server 119.29.29.29"
		fi

		if [ "$adblock_en" = "1" ] && [ -s "$ADBLOCK_FILE" ]; then
			echo ""
			echo "# Ad-blocking subscription"
			echo "conf-file $ADBLOCK_FILE"
		fi

		echo ""
		echo "# Persistent user rules"
		[ -s "$STORAGE_DIR/address.conf" ] && echo "conf-file $STORAGE_DIR/address.conf"
		[ -s "$STORAGE_DIR/domain_rules.conf" ] && echo "conf-file $STORAGE_DIR/domain_rules.conf"
		[ -s "$STORAGE_DIR/custom.conf" ] && echo "conf-file $STORAGE_DIR/custom.conf"
	} > "$CONF_FILE"
}

func_start() {
	[ ! -x "$BIN" ] && exit 1
	local mode="$1"
	func_stop
	sync_adblock_cron
	gen_conf
	touch "$LOG_FILE"
	"$BIN" -p "$PID_FILE" -c "$CONF_FILE"

	if [ "$mode" != "no_bg_adblock" ] && [ "$(get_nv sdns_adblock_enable 0)" = "1" ] && [ ! -s "$ADBLOCK_FILE" ]; then
		/usr/bin/smartdns.sh update_adblock_bg >/dev/null 2>&1 &
	fi
}

func_stop() {
	if [ -f "$PID_FILE" ]; then
		local pid="$(cat "$PID_FILE" 2>/dev/null)"
		if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
			kill -TERM "$pid" 2>/dev/null || true
			local t=0
			while [ "$t" -lt 20 ] && kill -0 "$pid" 2>/dev/null; do
				usleep 100000 2>/dev/null || sleep 1
				t=$((t + 1))
			done
			kill -KILL "$pid" 2>/dev/null || true
		fi
		rm -f "$PID_FILE"
	fi
	killall -q smartdns 2>/dev/null || true
}

func_flush_cache() {
	rm -f "$CACHE_FILE"
	if [ "$(nvram get sdns_enable)" = "1" ]; then
		notify_rc_restart
	fi
}

func_clear_log() {
	: > "$LOG_FILE"
	[ -f "$AUDIT_FILE" ] && : > "$AUDIT_FILE"
}

case "$1" in
start)
	func_start
	;;
stop)
	func_stop
	sync_adblock_cron
	;;
restart)
	func_start
	;;
flush_cache)
	func_flush_cache
	;;
clear_log)
	func_clear_log
	;;
reset_servers)
	reset_servers
	;;
update_adblock)
	func_update_adblock
	;;
update_adblock_now)
	func_update_adblock "force"
	;;
update_adblock_bg)
	func_update_adblock_bg
	;;
clear_adblock)
	func_clear_adblock
	;;
init_storage)
	init_storage
	;;
gen_conf)
	gen_conf
	;;
*)
	echo "Usage: $0 {start|stop|restart|flush_cache|clear_log|reset_servers|update_adblock|clear_adblock|gen_conf}"
	exit 1
	;;
esac

exit 0
