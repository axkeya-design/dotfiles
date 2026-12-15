if status is-interactive
    set -g fish_greeting ""

	abbr -a nv nvim
	abbr -a v vim
	abbr -a yz yazi

	abbr -a ssh "kitty +kitten ssh"

	abbr -a mpv-term 'mpv -vo=tct --really-quiet'
	abbr -a mpv-play 'mpv --no-video --really-quiet'

	abbr -a yt-dlp-video "yt-dlp -f 'bv+ba/ba' --no-playlist --merge-output-format mp4"
	abbr -a yt-dlp-video-playlist 'yt-dlp -P . -f "bv+ba/b" --merge-output-format mp4'
	abbr -a yt-dlp-audio 'yt-dlp -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --no-playlist'
	abbr -a yt-dlp-audio-playlist 'yt-dlp -x --audio-format mp3 --audio-quality 0 --embed-thumbnail'
	abbr -a yt-sub 'yt-dlp --skip-download --write-subs --write-auto-subs --sub-format srt --sub-lang "ru,en"'

	abbr -a icat 'kitty +kitten icat'
	abbr -a csakura 'csakura -c sky'
	abbr -a cbonsai 'cbonsai -li -k 4,3,12,11'
	abbr -a pokego 'pokego -r 1-8'
	abbr -a matrix 'neo-matrix -D -c cyan -S 10'
	abbr -a cmatrix 'cmatrix -C cyan'
	abbr -a clock 'tty-clock -c -C 4 -b'
	abbr -a lavat 'lavat -c cyan'

	if test -f "$HOME/.config/fish/pokego_autostart"
        pokego -r 1-8
    end

    set -gx EDITOR nvim
    set -gx VISUAL nvim
end
