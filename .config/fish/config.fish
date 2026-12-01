if status is-interactive
    set -g fish_greeting ""

    alias nv="nvim"
    alias v="vim"
    alias yz="yazi"

    alias mpv-term="mpv -vo=tct --really-quiet"
    alias mpv-play="mpv --no-video --really-quiet"

    alias yt-dlp-video="yt-dlp -f 'bv+ba/ba' --no-playlist --merge-output-format mp4"
    alias yt-dlp-video-playlist='yt-dlp -P . -f "bv+ba/b" --merge-output-format mp4'
    alias yt-dlp-audio="yt-dlp -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --no-playlist"
    alias yt-dlp-audio-playlist="yt-dlp -x --audio-format mp3 --audio-quality 0 --embed-thumbnail"
    alias yt-sub='yt-dlp --skip-download --write-subs --write-auto-subs --sub-format srt --sub-lang "ru,en"'

    alias icat="kitty +kitten icat"
    alias csakura="csakura -c sky"
    alias cbonsai="cbonsai -li -k 4,3,12,11"
    alias pokego="pokego -r 1-8"
    alias matrix="neo-matrix -D -c blue -S 10"
    alias cmatrix="cmatrix -C blue"
    alias clock="tty-clock -c -C 4 -b"
    alias lavat="lavat -c blue"

	alias clamscan-full='sudo mkdir -p /tmp/quarantine && 
	sudo clamscan -r -i --exclude-dir="^/sys" --exclude-dir="^/proc" --exclude-dir="^/dev" --move=/tmp/quarantine /'
	alias clamscan-full-home='sudo mkdir -p /tmp/quarantine; and sudo clamscan -r -i --move=/tmp/quarantine ~'

	alias pxtor="proxychains -f ~/.config/proxychains/tor.conf"
	alias pxzap="proxychains -f ~/.config/proxychains/zap.conf"
	alias pxburp="proxychains -f ~/.config/proxychains/burp.conf"

	if test -f "$HOME/.config/fish/pokego_autostart"
        pokego
    end

    set -gx EDITOR nvim
    set -gx VISUAL nvim
	set -gx TERM xterm-kitty
end
