function rdp
    set -l host ""
    set -l user ""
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
                test $i -le (count $argv); and set host $argv[$i]
            case -u --user
                set i (math $i + 1)
                test $i -le (count $argv); and set user $argv[$i]
            case -p --pass
                set i (math $i + 1)
                test $i -le (count $argv); and set pass $argv[$i]
            case -d --drive
                set i (math $i + 1)
                test $i -le (count $argv); and set drive_path $argv[$i]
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
                    case '*'
                        set -a extra_args $arg
                end
                set pos_index (math $pos_index + 1)
        end
        set i (math $i + 1)
    end

    set -l cmd_args

    if test -n "$host"
        set -a cmd_args "/v:$host"
    end

    if test -n "$user"
        set -a cmd_args "/u:$user"
    end

    if test -n "$pass"
        set -a cmd_args "/p:$pass"
    end

    if test -n "$drive_path"
        set -a cmd_args "/drive:share,$drive_path"
    end

    sdl-freerdp3 \
        $cmd_args \
        /cert:ignore \
        +dynamic-resolution \
        +clipboard \
        -grab-keyboard \
        /kbd:remap:0x15B=0x46 \
        $extra_args
end
