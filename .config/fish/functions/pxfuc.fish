function pxfuc
    set -l port 9050
    set -l proto socks5
    set -l quiet 1
    set -l cmd

    set -l i 1
    while test $i -le (count $argv)
        switch $argv[$i]
            case -p --port
                set i (math $i + 1)
                if test $i -le (count $argv)
                    set port $argv[$i]
                end
            case --socks4
                set proto socks4
            case --socks5
                set proto socks5
            case -v --verbose
                set quiet 0
            case '*'
                set cmd $argv[$i..-1]
                break
        end
        set i (math $i + 1)
    end

    if test (count $cmd) -eq 0
        echo "usage: pxfuc [-p PORT] [--socks4|--socks5] [-v] <command...>"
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

    set -l q_opt ""
    if test $quiet -eq 1
        set q_opt "quiet_mode\n"
    end

    set -l tmp_conf (mktemp /tmp/pxfuc.XXXXXX.conf)
    printf "strict_chain\n%sproxy_dns\ntcp_read_time_out 15000\ntcp_connect_time_out 8000\n[ProxyList]\n%s 127.0.0.1 %s\n" "$q_opt" "$proto" "$port" >"$tmp_conf"

    $px_bin -f "$tmp_conf" $cmd
    set -l status_code $status

    rm -f "$tmp_conf"
    return $status_code
end
