function rdp
    set -l host ""
    set -l user ""
    set -l domain ""
    set -l pass ""
    set -l drive_path ""
    set -l extra_args
    set -l pos_index 1
    set -l i 1

    while test $i -le (count $argv)
        set -l arg $argv[$i]
        switch $arg
            case -h --host
                set i (math $i + 1)
                if test $i -gt (count $argv)
                    echo "Error: $arg requires a value" >&2
                    return 1
                end
                set host $argv[$i]
            case -u --user
                set i (math $i + 1)
                if test $i -gt (count $argv)
                    echo "Error: $arg requires a value" >&2
                    return 1
                end
                set user $argv[$i]
            case -D --domain
                set i (math $i + 1)
                if test $i -gt (count $argv)
                    echo "Error: $arg requires a value" >&2
                    return 1
                end
                set domain $argv[$i]
            case -p --pass
                set i (math $i + 1)
                if test $i -gt (count $argv)
                    echo "Error: $arg requires a value" >&2
                    return 1
                end
                set pass $argv[$i]
            case -d --drive
                set i (math $i + 1)
                if test $i -gt (count $argv)
                    echo "Error: $arg requires a value" >&2
                    return 1
                end
                set drive_path $argv[$i]
            case '-*' '/*'
                set -a extra_args $arg
            case '*'
                switch $pos_index
                    case 1
                        set host $arg
                    case 2
                        set user $arg
                    case 3
                        set pass $arg
                    case 4
                        set domain $arg
                    case '*'
                        set -a extra_args $arg
                end
                set pos_index (math $pos_index + 1)
        end
        set i (math $i + 1)
    end

    if test -z "$host"
        echo "Error: host is required" >&2
        return 1
    end

    set -l cmd_args
    set -a cmd_args "/v:$host"
    test -n "$user"; and set -a cmd_args "/u:$user"
    test -n "$domain"; and set -a cmd_args "/d:$domain"
    test -n "$pass"; and set -a cmd_args "/p:$pass"
    test -n "$drive_path"; and set -a cmd_args "/drive:share,$drive_path"

    sdl-freerdp3 \
        $cmd_args \
        /cert:ignore \
        +dynamic-resolution \
        +clipboard \
        -grab-keyboard \
        /kbd:remap:0x15B=0x46 \
        $extra_args
end
