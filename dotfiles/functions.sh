#!/bin/bash

PATH_TO_SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

# Usage:
# `alert "Hello world"`
function alert {
    osascript -e 'display notification "'"$1"'"'
}

# Usage:
# `proxy on`
# `proxy off`
function proxy {
    is_proxy_on=$(networksetup -getsocksfirewallproxy wi-fi | grep "No")
    if [ -n "$is_proxy_on" ] || [ "$1" == "on" ]; then
        echo "Turning proxy on"
        sudo networksetup -setsocksfirewallproxystate wi-fi on
        ssh -D 9000 -p2200 root@home.nicolasbouliane.com
    else
        echo "Turning proxy off"
        sudo networksetup -setsocksfirewallproxystate wi-fi off
    fi
}

# Usage:
# `project HomeServer`
function project {
    python3 "$PATH_TO_SCRIPT_DIR/../scripts/project.py" "$@"
}

function serve {
    python3 -m http.server 9000 -d "$1"
}

# Usage:
# `webclip screencap.mov output.mp4 [--mute]`
function webclip {
    local mute=0
    local args=()
    for arg in "$@"; do
        if [[ "$arg" == "--mute" ]]; then
            mute=1
        else
            args+=("$arg")
        fi
    done
    local input="${args[0]}"
    local output="${args[1]}"
    local transfer
    transfer=$(ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of default=nw=1:nk=1 "$input" 2>/dev/null)
    local vf="scale='min(1200,iw)':-2"
    # HDR (PQ or HLG) needs tone mapping to SDR, otherwise the output looks washed out.
    if [[ "$transfer" == "smpte2084" || "$transfer" == "arib-std-b67" ]]; then
        vf="zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p,$vf"
    fi
    local audio_flag=()
    if [[ "$mute" == "1" ]]; then
        audio_flag=(-an)
    fi
    ffmpeg "${audio_flag[@]}" -i "$input" -vf "$vf" -vcodec libx264 -pix_fmt yuv420p -profile:v baseline -level 3 "$output"
}

# Convert an HDR video (e.g. iPhone HLG/Dolby Vision) to SDR using Apple's
# AVFoundation, which handles tone mapping natively.
# Usage:
# `hdr-to-sdr IMG_4949.MOV IMG_4949_SDR.MOV`
function hdr-to-sdr {
    avconvert -s "$1" -p PresetHighestQuality -o "$2"
}

# Convert a black-and-white image to black-on-transparent.
# Dark pixels stay opaque, white pixels become fully transparent, greys get
# proportional alpha — useful for stamps, signatures, line art.
# Usage:
# `to-transparent signature.png signature-transparent.png`
function to-transparent-png {
    magick "$1" -alpha set \( +clone -colorspace gray -negate \) -compose CopyOpacity -composite "$2"
}


function release-to-pypi {
    rm -rf dist/*
    python3 -m build
    twine check dist/*
    twine upload dist/*
}