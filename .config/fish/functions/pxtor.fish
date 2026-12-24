function pxtor
    if test (count $argv) -eq 0
        echo "usage: pxtor <command...>"
        return 1
    end

    set -l px_bin ""
    if command -q proxychains4
        set px_bin proxychains4
    else if command -q proxychains
        set px_bin proxychains
    else
        echo "proxychains not found"
        return 1
    end

    set -l tmp_conf (mktemp /tmp/pxtor.XXXXXX.conf)
    printf "strict_chain\nquiet_mode\nproxy_dns\ntcp_read_time_out 15000\ntcp_connect_time_out 8000\n[ProxyList]\nsocks5 127.0.0.1 9050\n" >"$tmp_conf"

    $px_bin -f "$tmp_conf" $argv
    set -l status_code $status

    rm -f "$tmp_conf"
    return $status_code
end
