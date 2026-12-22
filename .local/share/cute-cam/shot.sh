#!/usr/bin/env bash
# Saves what cute-cam / CuteCam.qml picked (my own replacement for Serpantinum's screenshot.sh, same words):
#   shot.sh --geometry "X,Y WxH" --source IMG --crop "x,y wxh" --logical-size WxH [--edit | --ocr]
#   shot.sh --geometry "X,Y WxH" --monitor MON --record [--backend gpu-screen-recorder|wf-recorder]
#           [--desk-vol V --desk-mute B --mic-vol V --mic-mute B --mic-dev SOURCE]
#   shot.sh            (while recording) stops the recording
# Pictures: ~/Pictures/Screenshots (also copied), films: ~/Videos/Recordings. Recording state: ~/.cache/cute/recording/.
EDIT=false OCR=false REC=false GEOMETRY="" SOURCE="" CROP="" LOGICAL="" MON="" BACKEND=gpu-screen-recorder
DESK_VOL=1.0 DESK_MUTE=false MIC_VOL=1.0 MIC_MUTE=false MIC_DEV=""
while [ $# -gt 0 ]; do
    case "$1" in
        --edit) EDIT=true; shift ;; --ocr) OCR=true; shift ;; --record) REC=true; shift ;; --full) shift ;;
        --geometry) GEOMETRY=$2; shift 2 ;; --source) SOURCE=$2; shift 2 ;; --crop) CROP=$2; shift 2 ;; --logical-size) LOGICAL=$2; shift 2 ;;
        --monitor) MON=$2; shift 2 ;; --backend) BACKEND=$2; shift 2 ;;
        --desk-vol) DESK_VOL=$2; shift 2 ;; --desk-mute) DESK_MUTE=$2; shift 2 ;; --mic-vol) MIC_VOL=$2; shift 2 ;; --mic-mute) MIC_MUTE=$2; shift 2 ;; --mic-dev) MIC_DEV=$2; shift 2 ;;
        *) shift ;;
    esac
done
PICS="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"; FILMS="${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"
REC_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/cute/recording"; RUN="${XDG_RUNTIME_DIR:-/tmp}"
mkdir -p "$PICS" "$FILMS" "$REC_DIR"
openfolder() { if command -v ski >/dev/null; then ski "$1"; else xdg-open "$1"; fi; }
note() { notify-send -a "$1" ${3:+-i "$3"} -- "$2" "${4:-}"; }                       # app title [icon] [body]
ask() { notify-send -a "$1" ${3:+-i "$3"} -A "default=$5" -- "$2" "$4"; }             # prints the action if clicked

# ---- stop a recording that is running
if [ -s "$REC_DIR/rec_pid" ]; then
    pid=$(cat "$REC_DIR/rec_pid"); out=$(cat "$REC_DIR/final_file" 2>/dev/null)
    if kill -0 "$pid" 2>/dev/null; then
        [ -f "$REC_DIR/stopping" ] && exit 0; touch "$REC_DIR/stopping"
        kill -INT "$pid"; for _ in $(seq 30); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done; kill -9 "$pid" 2>/dev/null
        [ -f "$REC_DIR/rec_modules" ] && while read -r m; do [ -n "$m" ] && pactl unload-module "$m" 2>/dev/null; done < "$REC_DIR/rec_modules"
        rm -f "$REC_DIR"/{rec_pid,final_file,rec_start_epoch,rec_modules,stopping}
        if [ -s "$out" ]; then
            ( th="$RUN/cute_thumb_$$.png"; ffmpeg -loglevel quiet -ss 0.5 -i "$out" -vframes 1 -y "$th" 2>/dev/null
              [ "$(ask "Recorder" "Film saved ♡" "$th" "$(basename "$out")" "Open folder")" = default ] && openfolder "$FILMS"; rm -f "$th" ) &
        else note "Recorder" "The film didn't save, sorry"; fi
        exit 0
    fi
    rm -f "$REC_DIR"/{rec_pid,final_file,rec_start_epoch,rec_modules,stopping}
fi
[ -n "$GEOMETRY" ] || exit 0
now=$(date +%Y-%m-%d-%H%M%S)

# ---- start a recording
if $REC; then
    film="$FILMS/Recording_$now.mp4"
    desk=""; mic=""
    [ "$DESK_MUTE" != true ] && { s=$(pactl get-default-sink 2>/dev/null); desk=${s:+$s.monitor}; desk=${desk:-default_output}; }
    [ "$MIC_MUTE" != true ] && { mic=$MIC_DEV; [ -z "$mic" ] || [ "$mic" = null ] && mic=$(pactl get-default-source 2>/dev/null); mic=${mic:-default_input}; }
    if [ "$BACKEND" = wf-recorder ]; then
        a=(-f "$film" -g "$GEOMETRY"); mods=()
        if [ -n "$desk" ] && [ -n "$mic" ]; then          # both: mix them in a little sink, with their volumes
            sink="cute_rec_mix_$$"
            m=$(pactl load-module module-null-sink sink_name="$sink" sink_properties=device.description="$sink" 2>/dev/null)
            if [ -n "$m" ]; then
                mods+=("$m")
                for pair in "$desk $DESK_VOL" "$mic $MIC_VOL"; do set -- $pair
                    l=$(pactl load-module module-loopback source="$1" sink="$sink" volume="$(awk -v v="$2" 'BEGIN{printf "%d", (v > 0 ? v : 1) * 65536}')" 2>/dev/null); [ -n "$l" ] && mods+=("$l"); done
                a+=(--audio="$sink.monitor")
            else a+=(--audio); fi
        elif [ -n "$desk" ]; then a+=(--audio="$desk")
        elif [ -n "$mic" ]; then a+=(--audio="$mic"); fi
        [ ${#mods[@]} -gt 0 ] && printf '%s\n' "${mods[@]}" > "$REC_DIR/rec_modules"
        setsid wf-recorder "${a[@]}" >/dev/null 2>&1 & pid=$!
    else
        a=(-w "${MON:-screen}" -c mp4 -f 60 -ac aac)
        if [ -n "$desk" ] && [ -n "$mic" ]; then a+=(-a "$desk|$mic"); elif [ -n "$desk$mic" ]; then a+=(-a "$desk$mic"); fi
        setsid gpu-screen-recorder "${a[@]}" -o "$film" >/dev/null 2>&1 & pid=$!
    fi
    date +%s > "$REC_DIR/rec_start_epoch"; echo "$film" > "$REC_DIR/final_file"; echo "$pid" > "$REC_DIR/rec_pid"
    exit 0
fi

# ---- a picture
tmp="$RUN/cute_shot_$$.png"; trap 'rm -f "$tmp"' EXIT
cropped=false
if [ -s "$SOURCE" ] && [ -n "$CROP" ] && [ -n "$LOGICAL" ]; then
    read -r iw ih < <(magick identify -format '%w %h' "$SOURCE" 2>/dev/null)
    IFS=', x' read -r x y w h <<< "$CROP"; IFS=x read -r lw lh <<< "$LOGICAL"
    r=$(awk -v x="$x" -v y="$y" -v w="$w" -v h="$h" -v lw="$lw" -v lh="$lh" -v iw="$iw" -v ih="$ih" 'BEGIN { if (lw <= 0 || lh <= 0) exit 1
        sx = iw / lw; sy = ih / lh; x0 = int(x * sx + .5); y0 = int(y * sy + .5); x1 = int((x + w) * sx + .5); y1 = int((y + h) * sy + .5)
        if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > iw) x1 = iw; if (y1 > ih) y1 = ih; if (x1 - x0 < 1 || y1 - y0 < 1) exit 1
        printf "%dx%d+%d+%d", x1 - x0, y1 - y0, x0, y0 }') && magick "$SOURCE" -crop "$r" +repage "$tmp" 2>/dev/null && [ -s "$tmp" ] && cropped=true
fi
$cropped || grim -l 0 -g "$GEOMETRY" "$tmp" || { note "Screenshot" "Couldn't take the picture, sorry"; exit 1; }
rm -f "$SOURCE"

if $OCR; then
    langs=$(tesseract --list-langs 2>/dev/null | tail -n +2 | grep -Ex 'eng|ind|jpn|chi_sim|kor' | paste -sd+); langs=${langs:-eng}
    text=$(tesseract "$tmp" stdout -l "$langs" 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')
    if [ -n "$(printf '%s' "$text" | tr -d '[:space:]')" ]; then
        printf '%s' "$text" | wl-copy; note "Text from screen" "Text copied ♡" "" "$(printf '%s' "$text" | head -c 160 | tr -d '<>')"
    else note "Text from screen" "No text found there" "" "Try again around clearer letters"; fi
    exit 0
fi

file="$PICS/Screenshot_$now.png"
if $EDIT; then
    satty --filename "$tmp" --output-filename "$file" --init-tool brush --copy-command "wl-copy --type image/png" >/dev/null 2>&1   # cute-cam puts my drawing desk first as "satty"
    [ -s "$file" ] || exit 0
else
    cp "$tmp" "$file"
fi
wl-copy --type image/png < "$file"
"$HOME/.local/bin/snip" found "$file" &
[ "$(ask "Screenshot" "Screenshot saved ♡" "$file" "$(basename "$file") · copied too" "Open folder")" = default ] && openfolder "$PICS"
