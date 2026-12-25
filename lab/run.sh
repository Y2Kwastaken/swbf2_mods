# run.sh <lab folder> <Proton> <folder for sockets>: the copy of the game, off screen, in its own space (no network, own /tmp, everything ends with it)
lab=$1 proton=$2 files=$2/files
unset WAYLAND_DISPLAY DISPLAY DBUS_SESSION_BUS_ADDRESS PULSE_SERVER
export HOME=$lab/home XDG_RUNTIME_DIR=$3 WINEPREFIX=$lab/wine/pfx WINEDEBUG=warn+debugstr,err+all
export WINEDLLPATH=$files/lib/vkd3d:$files/lib/wine PATH=$files/bin:$PATH
export LD_LIBRARY_PATH=$files/lib64:$files/lib:$files/lib/x86_64-linux-gnu:$files/lib/i386-linux-gnu
# (no Steam: with the number the game does not try to start it, sees that it is not running, and plays offline)
export SteamAppId=6060 SteamGameId=6060
export WINEDLLOVERRIDES="dsound=n,b;d3d9,dxgi,d3d11=n;lsteamclient,steamclient,steamclient64,winebth.sys,winemenubuilder.exe=d"
mkdir -p "$HOME"
cd "$lab/GameData" || exit 1
echo 6060 > steam_appid.txt
mkdir -p "$lab/tmp"
# (when the lab program is gone, however it ended, the game goes too: a game left behind keeps its files open, and the next run reads old ones)
owner=$PPID
(while kill -0 "$owner" 2>/dev/null; do sleep 1; done; kill -9 -- "-$$") &
exec unshare -rnm --pid --fork --kill-child --mount-proc bash -c '
# (a /tmp of its own, with the folder for sockets in it: the X server leaves a lock file behind each time, and after 33 none starts)
mount -t tmpfs tmpfs "$0/tmp" && mkdir -p "$0/tmp/.X11-unix" "$0$1" && chmod 1777 "$0/tmp/.X11-unix" && mount --bind "$1" "$0$1" && mount --rbind "$0/tmp" /tmp || exit 1
exec gamescope --backend headless -W ${LAB_W:-1280} -H ${LAB_H:-720} -- wine BattlefrontII.exe /win /resolution ${LAB_W:-1280} ${LAB_H:-720}' "$lab" "$3"
