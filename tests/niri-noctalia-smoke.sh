#!/usr/bin/env bash
set -euo pipefail
package=${1:?Usage: bash tests/niri-noctalia-smoke.sh /nix/store/...-noctalia}
cd "$(dirname "${BASH_SOURCE[0]}")/.."
root=$(mktemp -d /tmp/niri-noctalia-check.XXXXXX)
chmod 700 "$root"
printf '%s' "$root" > /tmp/niri-noctalia-final-path
mkdir -p "$root"/{config,state/noctalia,data,cache,runtime}
chmod 700 "$root/runtime"
cp dotfiles/noctalia/settings.toml "$root/state/noctalia/settings.toml"
# Keep optional plugin catalogs out of this desktop-core test.
printf '\n[plugins]\nsource = []\nauto_update = "none"\n' >> "$root/state/noctalia/settings.toml"
cp dotfiles/niri/config.kdl "$root/niri.kdl"
export XDG_CONFIG_HOME="$root/config" XDG_STATE_HOME="$root/state" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache"
# A nested Wayland window can be frame-throttled by the host while unfocused.
: "${DISPLAY:?Run this GUI test in a session with Xwayland/X11 available}"
unset WAYLAND_DISPLAY
export WINIT_UNIX_BACKEND=x11
export XDG_RUNTIME_DIR="$root/runtime" CHECK_ROOT="$root" PATH="$package/bin:$PATH"
noctalia config validate "$root/state/noctalia/settings.toml" > "$root/config.log" 2>&1
# No activation directories: do not spawn keyring prompts or desktop services.
cat > "$root/bus.conf" <<'BUS'
<busconfig>
  <type>session</type><listen>unix:tmpdir=/tmp</listen><auth>EXTERNAL</auth>
  <policy context="default"><allow send_destination="*"/><allow receive_sender="*"/><allow own="*"/></policy>
</busconfig>
BUS
cat > "$root/check-ipc.sh" <<'INNER'
#!/usr/bin/env bash
set -euo pipefail
exec > "$CHECK_ROOT/driver.log" 2>&1
noctalia > "$CHECK_ROOT/noctalia.log" 2>&1 &
shell_pid=$!
cleanup() {
  kill "$shell_pid" 2>/dev/null || true
  niri msg action quit --skip-confirmation >/dev/null 2>&1 || true
}
trap cleanup EXIT
# Cold settings initialization can exceed the stock client's 2s receive limit.
settings_toggle() {
  python3 - <<'IPC'
import os, socket, time
path = os.path.join(os.environ["XDG_RUNTIME_DIR"], "noctalia-" + os.environ["WAYLAND_DISPLAY"] + ".sock")
start = time.monotonic()
with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as client:
    client.settimeout(20)
    client.connect(path)
    client.sendall(b"settings-toggle")
    client.shutdown(socket.SHUT_WR)
    response = b""
    while chunk := client.recv(4096):
        response += chunk
assert response.strip() == b"ok", response
print(f"settings-toggle: {time.monotonic() - start:.2f}s, ok")
IPC
}
ready=false
for attempt in {1..40}; do
  kill -0 "$shell_pid"
  if noctalia msg status > "$CHECK_ROOT/status.json" 2>/dev/null; then ready=true; break; fi
  sleep 0.5
done
[[ $ready == true ]]
niri msg --json outputs > "$CHECK_ROOT/outputs.json"
for panel in launcher control-center; do
  noctalia msg panel-toggle "$panel"
  sleep 0.5
  noctalia msg panel-close
done
settings_toggle
sleep 0.5
settings_toggle
niri msg action screenshot-screen --path "$CHECK_ROOT/screenshot.png"
for attempt in {1..20}; do
  [[ -s $CHECK_ROOT/screenshot.png ]] && break
  sleep 0.5
done
[[ -s $CHECK_ROOT/screenshot.png ]]
noctalia msg window-switcher
sleep 0.5
gdbus call --session --timeout 5 --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.GetCapabilities > "$CHECK_ROOT/notifications.txt"
kill -0 "$shell_pid"
kill "$shell_pid"
wait "$shell_pid" || [[ $? == 143 ]]
touch "$CHECK_ROOT/PASS"
INNER
chmod +x "$root/check-ipc.sh"
timeout --kill-after=3 55 dbus-run-session --config-file "$root/bus.conf" -- niri -c "$root/niri.kdl" -- bash "$root/check-ipc.sh" > "$root/session.log" 2>&1
[[ -f $root/PASS ]]
printf 'PASS: isolated Niri + Noctalia IPC/UI, screenshot, notifications and shell shutdown\nLogs: %s\n' "$root"
