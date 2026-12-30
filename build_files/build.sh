#!/bin/bash
# GuakaPlayzOS customizations on top of Bazzite
set -ouex pipefail
 
# System name
sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="GuakaPlayzOS"/' /usr/lib/os-release
 
# Install Heroic once, on the first boot with internet
cat > /usr/libexec/guakaplayz-apps <<'EOF'
#!/bin/bash
set -e
flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --system -y flathub com.heroicgameslauncher.hgl com.discordapp.Discord
touch /var/lib/guakaplayz-apps.done
EOF
chmod +x /usr/libexec/guakaplayz-apps
 
cat > /usr/lib/systemd/system/guakaplayz-apps.service <<'EOF'
[Unit]
Description=Install GuakaPlayzOS apps
Wants=network-online.target
After=network-online.target
ConditionPathExists=!/var/lib/guakaplayz-apps.done
 
[Service]
Type=oneshot
ExecStart=/usr/libexec/guakaplayz-apps
Restart=on-failure
RestartSec=60
 
[Install]
WantedBy=multi-user.target
EOF
 
systemctl enable guakaplayz-apps.service
 
# ---- Look: orange, glass taskbar, custom widgets (KDE Plasma) ----
W=/usr/share/plasma/plasmoids/org.guakaplayz.clock
mkdir -p "$W/contents/ui"
 
cat > "$W/metadata.json" <<'EOF'
{
  "KPackageStructure": "Plasma/Applet",
  "KPlugin": {
    "Id": "org.guakaplayz.clock",
    "Name": "GuakaPlayz Clock",
    "Description": "Orange glass clock",
    "Icon": "clock",
    "Category": "Date and Time"
  },
  "X-Plasma-API-Minimum-Version": "6.0"
}
EOF
 
cat > "$W/contents/ui/main.qml" <<'EOF'
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
 
PlasmoidItem {
    id: root
    property date now: new Date()
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
 
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
 
    fullRepresentation: Rectangle {
        Layout.minimumWidth: 220
        Layout.minimumHeight: 120
        radius: 24
        color: "#66201008"
        border.color: "#88ff7a00"
        border.width: 1
 
        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "HH:mm")
                color: "#ff7a00"
                font.pixelSize: 56
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "dddd d MMMM")
                color: "white"
                font.pixelSize: 15
            }
        }
    }
}
EOF
 
# Make your own widget: guakaplayz-new-widget NAME
cat > /usr/bin/guakaplayz-new-widget <<'EOF'
#!/bin/bash
set -e
name="$1"
if [[ ! "$name" =~ ^[a-z0-9]+$ ]]; then
  echo "Usage: guakaplayz-new-widget name (lowercase letters and numbers)"
  exit 1
fi
src=/usr/share/plasma/plasmoids/org.guakaplayz.clock
dst="$HOME/.local/share/plasma/plasmoids/org.guakaplayz.$name"
if [ -e "$dst" ]; then echo "Already exists: $dst"; exit 1; fi
mkdir -p "$(dirname "$dst")"
cp -r "$src" "$dst"
sed -i "s/org\.guakaplayz\.clock/org.guakaplayz.$name/; s/GuakaPlayz Clock/$name/" "$dst/metadata.json"
echo "Edit $dst/contents/ui/main.qml, then log out and in, and use Add Widgets."
EOF
chmod +x /usr/bin/guakaplayz-new-widget
 
# Apply the look once per user
cat > /usr/libexec/guakaplayz-look <<'EOF'
#!/bin/bash
done_file="$HOME/.config/guakaplayz-look.done"
[ -e "$done_file" ] && exit 0
sleep 10
plasma-apply-colorscheme BreezeDark
plasma-apply-colorscheme --accent-color "#ff7a00"
plasma-apply-wallpaperimage /usr/share/wallpapers/guakaplayz-avocado.svg
script='
panels().forEach(function (p) { p.floating = true; p.opacity = "translucent"; });
panels().forEach(function (p) { p.widgets("org.kde.plasma.kickoff").forEach(function (w) { w.currentConfigGroup = ["General"]; w.writeConfig("icon", "guakaplayz-logo"); }); });
var d = desktops()[0];
if (d) d.addWidget("org.guakaplayz.numberclock");
'
busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$script" && touch "$done_file"
EOF
chmod +x /usr/libexec/guakaplayz-look
 
cat > /etc/xdg/autostart/guakaplayz-look.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=GuakaPlayzOS look
Exec=/usr/libexec/guakaplayz-look
OnlyShowIn=KDE;
NoDisplay=true
EOF
 
# ---- Glass clock with numbers 1-12 ----
N=/usr/share/plasma/plasmoids/org.guakaplayz.numberclock
mkdir -p "$N/contents/ui"
sed 's/org\.guakaplayz\.clock/org.guakaplayz.numberclock/; s/GuakaPlayz Clock/GuakaPlayz Numbered Clock/' \
  /usr/share/plasma/plasmoids/org.guakaplayz.clock/metadata.json > "$N/metadata.json"
 
cat > "$N/contents/ui/main.qml" <<'EOF'
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
 
PlasmoidItem {
    id: root
    property date now: new Date()
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
 
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
 
    fullRepresentation: Item {
        Layout.minimumWidth: 220
        Layout.minimumHeight: 220
 
        Rectangle {
            id: face
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            radius: width / 2
            color: "#66201008"
            border.color: "#88ff7a00"
            border.width: 2
 
            Repeater {
                model: 12
                Text {
                    required property int index
                    readonly property real a: (index + 1) * Math.PI / 6
                    x: face.width / 2 + Math.sin(a) * face.width * 0.39 - width / 2
                    y: face.height / 2 - Math.cos(a) * face.height * 0.39 - height / 2
                    text: index + 1
                    color: "white"
                    font.pixelSize: face.width * 0.09
                    font.bold: true
                }
            }
 
            component Hand: Rectangle {
                property real angle: 0
                property real len: 0.3
                x: face.width / 2 - width / 2
                y: face.height / 2 - height
                height: face.height * len
                radius: width / 2
                antialiasing: true
                transformOrigin: Item.Bottom
                rotation: angle
            }
 
            Hand { width: 7; len: 0.22; color: "white"; angle: (root.now.getHours() % 12) * 30 + root.now.getMinutes() / 2 }
            Hand { width: 5; len: 0.31; color: "white"; angle: root.now.getMinutes() * 6 }
            Hand { width: 2; len: 0.33; color: "#ff7a00"; angle: root.now.getSeconds() * 6 }
 
            Rectangle {
                anchors.centerIn: parent
                width: 12
                height: 12
                radius: 6
                color: "#ff7a00"
            }
        }
    }
}
EOF
 
# ---- Avocado wallpaper ----
mkdir -p /usr/share/wallpapers
cat > /usr/share/wallpapers/guakaplayz-avocado.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="3840" height="2160" viewBox="0 0 1920 1080">
  <defs>
    <radialGradient id="bg" cx="50%" cy="45%" r="75%">
      <stop offset="0" stop-color="#ff9a2e"/><stop offset="0.55" stop-color="#c74e00"/><stop offset="1" stop-color="#1c0b02"/>
    </radialGradient>
    <radialGradient id="pit" cx="38%" cy="32%" r="75%">
      <stop offset="0" stop-color="#c98a4b"/><stop offset="1" stop-color="#5a2d0c"/>
    </radialGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#bg)"/>
  <path d="M960 210 C1055 210 1100 310 1125 400 C1150 490 1225 540 1225 665 C1225 810 1105 900 960 900 C815 900 695 810 695 665 C695 540 770 490 795 400 C820 310 865 210 960 210 Z" fill="#2f4a16"/>
  <path d="M960 245 C1035 245 1070 330 1092 410 C1117 500 1190 553 1190 665 C1190 787 1088 866 960 866 C832 866 730 787 730 665 C730 553 803 500 828 410 C850 330 885 245 960 245 Z" fill="#d9e87a"/>
  <circle cx="960" cy="675" r="125" fill="url(#pit)"/>
  <ellipse cx="920" cy="635" rx="32" ry="20" fill="#fff" opacity="0.3" transform="rotate(-35 920 635)"/>
</svg>
EOF
 
# ---- Avocado logo and boot screen ----
mkdir -p /usr/share/icons/hicolor/scalable/apps
cat > /usr/share/icons/hicolor/scalable/apps/guakaplayz-logo.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="600 190 720 720">
<defs>    <radialGradient id="pit" cx="38%" cy="32%" r="75%">
      <stop offset="0" stop-color="#c98a4b"/><stop offset="1" stop-color="#5a2d0c"/>
    </radialGradient></defs>
  <path d="M960 210 C1055 210 1100 310 1125 400 C1150 490 1225 540 1225 665 C1225 810 1105 900 960 900 C815 900 695 810 695 665 C695 540 770 490 795 400 C820 310 865 210 960 210 Z" fill="#2f4a16"/>
  <path d="M960 245 C1035 245 1070 330 1092 410 C1117 500 1190 553 1190 665 C1190 787 1088 866 960 866 C832 866 730 787 730 665 C730 553 803 500 828 410 C850 330 885 245 960 245 Z" fill="#d9e87a"/>
  <circle cx="960" cy="675" r="125" fill="url(#pit)"/>
  <ellipse cx="920" cy="635" rx="32" ry="20" fill="#fff" opacity="0.3" transform="rotate(-35 920 635)"/>
</svg>
EOF
if [ -d /usr/share/plymouth/themes/spinner ]; then
T=/usr/share/plymouth/themes/guakaplayz
cp -r /usr/share/plymouth/themes/spinner "$T"
mv "$T/spinner.plymouth" "$T/guakaplayz.plymouth"
sed -i 's|themes/spinner|themes/guakaplayz|; s|^Name=.*|Name=GuakaPlayzOS|; s|^VerticalAlignment=.*|VerticalAlignment=.75|; s|^WatermarkVerticalAlignment=.*|WatermarkVerticalAlignment=.45|' "$T/guakaplayz.plymouth"
base64 -d > "$T/watermark.png" <<'EOF'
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
nlEAAAAASUVORK5CYII=
EOF
plymouth-set-default-theme guakaplayz
 
# Rebuild the startup image so it contains the new boot screen
KVER=$(ls /usr/lib/modules | sort -V | tail -n 1)
DRACUT_NO_XATTR=1 dracut --no-hostonly --kver "$KVER" --reproducible --zstd --add ostree -f "/usr/lib/modules/$KVER/initramfs.img"
chmod 0600 "/usr/lib/modules/$KVER/initramfs.img"
else
  echo "WARNING: boot screen skipped"
fi
 
# ---- Avocado greeting in the terminal ----
cat > /etc/profile.d/guakaplayz-avocado.sh <<'EOF'
case $- in
*i*)
  if [ -t 1 ]; then
    printf '\033[32m'
    cat <<'ART'
         [32m@@@@@@@
       [32m@@[92m:::::::[32m@@
      [32m@@[92m:::::::::[32m@@
     [32m@@[92m:::::::::::[32m@@
     [32m@[92m:::::::::::::[32m@
    [32m@@[92m:::::::::::::[32m@@
   [32m@@[92m:::::::::::::::[32m@@
  [32m@@[92m:::::::::::::::::[32m@@
 [32m@[92m:::::::[33m#######[92m:::::::[32m@
[32m@@[92m:::::[33m###########[92m:::::[32m@@
[32m@@[92m:::::[33m###########[92m:::::[32m@@
[32m@@[92m:::::[33m###########[92m:::::[32m@@
 [32m@@[92m:::::[33m#########[92m:::::[32m@@
  [32m@@[92m::::::[33m####[92m:::::::[32m@@
    [32m@@@[92m:::::::::::[32m@@@
       [32m@@@@@@@@@@@
ART
    printf '\033[38;5;208m      GuakaPlayzOS\033[0m\n'
  fi
  ;;
esac
EOF
 
# ---- Minecraft launcher: OneLauncher (its downloads are named OneClient) ----
URL=$(curl -fsSL https://api.github.com/repos/Polyfrost/OneLauncher/releases/latest \
  | grep -o 'https://[^"]*x86_64\.rpm' | head -n 1) || URL=""
# Known good version, used when the newest release has no working rpm
PINNED=https://github.com/Polyfrost/OneLauncher/releases/download/oneclient-2.16.1/OneClient_2.16.1_linux_x86_64.rpm
# If both fail the build stops, so you keep the image that still has the launcher
{ [ -n "$URL" ] && dnf5 -y install "$URL"; } || dnf5 -y install "$PINNED"
 
# ---- Ianez, local AI assistant ----
cat > /usr/bin/ianez <<'IANEZ'
#!/usr/bin/env python3
"""Ianez: assistente locale di GuakaPlayzOS."""
import glob, json, os, re, shutil, subprocess, sys, tempfile, time, urllib.request
 
MODEL = os.environ.get("IANEZ_MODEL", "gemma3:4b")
API = "http://127.0.0.1:11434"
SYSTEM = ("Sei Ianez, l'assistente di gioco di GuakaPlayzOS. Rispondi sempre in italiano, "
          "in modo breve, chiaro e amichevole. Aiuti con i videogiochi. "
          "Se non sei sicuro di qualcosa, dillo.")
 
def steam_games():
    root = os.path.expanduser("~/.local/share/Steam")
    libs = {root}
    try:
        with open(f"{root}/steamapps/libraryfolders.vdf", errors="ignore") as f:
            libs.update(re.findall(r'"path"\s+"([^"]+)"', f.read()))
    except OSError:
        pass
    games = {}
    for lib in libs:
        for acf in glob.glob(f"{lib}/steamapps/appmanifest_*.acf"):
            text = open(acf, errors="ignore").read()
            i = re.search(r'"appid"\s+"(\d+)"', text)
            n = re.search(r'"name"\s+"([^"]+)"', text)
            if i and n and not re.match(r"(Proton|Steam)", n[1]):
                games[n[1]] = i[1]
    return games
 
def desktop_app(word):
    for d in (os.path.expanduser("~/.local/share/applications"), "/usr/share/applications",
              "/var/lib/flatpak/exports/share/applications"):
        for path in glob.glob(f"{d}/*.desktop"):
            if word in os.path.basename(path).lower():
                return path
    return None
 
def start(cmd):
    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                     start_new_session=True)
 
def clean(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())
 
def game_mode(on):
    base = ["kwriteconfig6", "--notify", "--file", "plasmanotifyrc", "--group", "DoNotDisturb", "--key", "Until"]
    try:
        subprocess.run(base + (["2099-01-01T00:00:00"] if on else ["--delete", ""]), check=True)
        subprocess.run(["powerprofilesctl", "set", "performance" if on else "balanced"], check=True)
        print("Modalit\u00e0 gioco attiva." if on else "Modalit\u00e0 normale.")
    except (OSError, subprocess.CalledProcessError):
        print("Non riesco a cambiare tutte le impostazioni.")
 
def start_server():
    script = os.path.expanduser("~/minecraft-server/start.sh")
    if not os.path.exists(script):
        print("Non trovo ~/minecraft-server/start.sh")
        return
    subprocess.Popen(["konsole" if shutil.which("konsole") else "ptyxis", "--workdir" if shutil.which("konsole") else "--working-directory",
                      os.path.dirname(script), "-e" if shutil.which("konsole") else "--", "bash", script], start_new_session=True)
    print("Avvio il server...")
 
def other_apps():
    out = subprocess.run(["systemctl", "--user", "list-units", "--type=scope,service", "--state=running",
                          "--plain", "--no-legend", "app-*"], capture_output=True, text=True).stdout
    return [line.split()[0] for line in out.splitlines() if line.strip()]
 
def set_weight(unit, weight):
    subprocess.run(["systemctl", "--user", "set-property", "--runtime", unit, f"CPUWeight={weight}"],
                   stderr=subprocess.DEVNULL)
 
def focus(on):
    """True se ha attivato la concentrazione e avviato il launcher."""
    mc = desktop_app("oneclient")
    if on and not mc:
        print("Non trovo il launcher di Minecraft.")
        return False
    for unit in other_apps():
        if "guaka-minecraft" not in unit:
            set_weight(unit, 10 if on else 100)
    game_mode(on)
    if on:
        start(["systemd-run", "--user", "--scope", "--collect", f"--unit=guaka-minecraft-{int(time.time())}",
               "-p", "CPUWeight=10000", "gio", "launch", mc])
        print("Super concentrazione attiva. Premi Gioca nel launcher.")
    else:
        print("Super concentrazione disattivata.")
    return on
 
def launch(name):
    """True se ha avviato qualcosa."""
    key = clean(name)
    if not key:
        return False
    for word, app in (("minecraft", "oneclient"), ("onelauncher", "oneclient"), ("heroic", "heroic"), ("discord", "discord"), ("browser", "guaka-browser")):
        if key == word:
            path = desktop_app(app)
            if not path:
                print(f"Non trovo {word}.")
                return False
            start(["gio", "launch", path])
            return True
    if key == "steam":
        start(["steam"])
        return True
    games = steam_games()
    matches = [n for n in games if clean(n) == key] or [n for n in games if key in clean(n)]
    if len(matches) == 1:
        print(f"Avvio {matches[0]}...")
        start(["steam", f"steam://rungameid/{games[matches[0]]}"])
        return True
    if matches:
        print("Quale? " + ", ".join(sorted(matches)))
    else:
        print("Gioco non trovato. Scrivi 'giochi' per la lista di Steam.")
    return False
 
def call(path, data=None, timeout=600):
    body = json.dumps(data).encode() if data else None
    return urllib.request.urlopen(urllib.request.Request(API + path, data=body), timeout=timeout)
 
def up():
    try:
        call("/api/version", timeout=2)
        return True
    except OSError:
        return False
 
def start_ai():
    exe = shutil.which("ollama") or "/home/linuxbrew/.linuxbrew/bin/ollama"
    if not os.path.exists(exe):
        print("Primo avvio: installo Ollama...")
        subprocess.run(["brew", "install", "ollama"], check=True)
        exe = shutil.which("ollama") or "/home/linuxbrew/.linuxbrew/bin/ollama"
    server = None
    if not up():
        server = subprocess.Popen([exe, "serve"], stdout=subprocess.DEVNULL,
                                  stderr=subprocess.DEVNULL, start_new_session=True)
        for _ in range(30):
            if up():
                break
            time.sleep(1)
    if not_downloaded():
        print("Scarico il modello (solo la prima volta)...")
        subprocess.run([exe, "pull", MODEL], check=True)
    return server
 
def not_downloaded():
    names = [m["name"] for m in json.load(call("/api/tags"))["models"]]
    return MODEL not in names
 
FACES = {"ciao": ("^", "^", "\\__/"), "penso": ("o", "O", " ~~ "), "gioco": (">", "<", "\\__/")}
 
def face(mood):
    left, right, mouth = FACES[mood]
    print("\033[92m" + "\n".join([
        "      .---.",
        "    /       \\",
        f"   |  {left}   {right}  |",
        f"   |  {mouth}   |",
        "    \\  (#)  /",
        "     '---'",
    ]) + "\033[0m")
 
WHISPER_MODEL = os.path.expanduser("~/.local/share/ianez/ggml-small.bin")
WHISPER_URL = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin"
 
def setup_voice():
    exe = shutil.which("whisper-cli") or "/home/linuxbrew/.linuxbrew/bin/whisper-cli"
    if not os.path.exists(exe):
        print("Primo avvio: installo il riconoscimento vocale...")
        subprocess.run(["brew", "install", "whisper-cpp"], check=True)
        exe = shutil.which("whisper-cli") or "/home/linuxbrew/.linuxbrew/bin/whisper-cli"
    if not os.path.exists(WHISPER_MODEL):
        print("Scarico il modello vocale (solo la prima volta)...")
        os.makedirs(os.path.dirname(WHISPER_MODEL), exist_ok=True)
        urllib.request.urlretrieve(WHISPER_URL, WHISPER_MODEL + ".part")
        os.replace(WHISPER_MODEL + ".part", WHISPER_MODEL)
    return exe
 
def listen(exe):
    with tempfile.TemporaryDirectory() as tmp:
        wav = f"{tmp}/voce.wav"
        print("\nTi ascolto...")
        subprocess.run(["timeout", "-s", "INT", "5", "pw-record", "--rate", "16000",
                        "--channels", "1", "--format", "s16", wav])
        out = subprocess.run([exe, "-m", WHISPER_MODEL, "-l", "it", "-nt", "-np", "-f", wav],
                             capture_output=True, text=True, check=True).stdout
    text = re.sub(r"\[.*?\]|\(.*?\)", "", out).strip(" \n.!?,")
    if text:
        print("Tu:", text)
    return text
 
def main():
    voice = "--voce" in sys.argv
    ear = setup_voice() if voice else None
    face("ciao")
    print("Ciao, sono Ianez! " + ("Di'" if voice else "Scrivi") + " 'avvia <gioco>', 'giochi', 'esci' o fammi una domanda.")
    server, ready = None, False
    history = [{"role": "system", "content": SYSTEM}]
    try:
        while True:
            q = listen(ear) if voice else input("\nTu: ").strip()
            low = q.lower()
            if not q:
                continue
            if low in ("esci", "exit"):
                break
            if low == "giochi":
                print("\n".join(sorted(steam_games())) or "Nessun gioco Steam trovato.")
                continue
            if re.fullmatch(r"((super|modalit\S*|avvia|attiva|stop|fine|disattiva|basta) )*concentrazione", low):
                if focus(not re.match(r"(stop|fine|disattiva|basta|esci)", low)):
                    face("gioco")
                    break
                continue
            if re.match(r"modalit\S* (gioco|normale)", low):
                game_mode(low.endswith("gioco"))
                continue
            if re.match(r"(avvia|apri|lancia) (il )?server", low):
                start_server()
                continue
            m = re.match(r"(avvia|apri|lancia)\s+(.+)", low)
            if m:
                if launch(m[2]):
                    face("gioco")
                    print("Buon divertimento! Mi chiudo per lasciarti la memoria.")
                    break
                continue
            face("penso")
            try:
                if not ready:
                    server = start_ai()
                    ready = True
                history.append({"role": "user", "content": q})
                reply = json.load(call("/api/chat", {"model": MODEL, "messages": history[:1] + history[1:][-12:],
                                                     "stream": False}))["message"]["content"]
                history.append({"role": "assistant", "content": reply})
                print("Ianez:", reply)
            except (OSError, subprocess.CalledProcessError) as e:
                print("Errore:", e)
    except (EOFError, KeyboardInterrupt):
        print()
    finally:
        if ready:
            try:
                call("/api/generate", {"model": MODEL, "keep_alive": 0}, timeout=10)
            except OSError:
                pass
        if server:
            server.terminate()
 
if __name__ == "__main__":
    main()
IANEZ
chmod +x /usr/bin/ianez
 
cat > /usr/share/applications/ianez.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Ianez
Comment=Assistente di gioco
Exec=/usr/bin/ianez-app
Icon=ianez
Terminal=false
StartupWMClass=Ianez
Categories=Game;
EOF
 
cat > /usr/share/icons/hicolor/scalable/apps/ianez.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="600 190 720 720">
<defs>    <radialGradient id="pit" cx="38%" cy="32%" r="75%">
      <stop offset="0" stop-color="#c98a4b"/><stop offset="1" stop-color="#5a2d0c"/>
    </radialGradient></defs>
  <path d="M960 210 C1055 210 1100 310 1125 400 C1150 490 1225 540 1225 665 C1225 810 1105 900 960 900 C815 900 695 810 695 665 C695 540 770 490 795 400 C820 310 865 210 960 210 Z" fill="#2f4a16"/>
  <path d="M960 245 C1035 245 1070 330 1092 410 C1117 500 1190 553 1190 665 C1190 787 1088 866 960 866 C832 866 730 787 730 665 C730 553 803 500 828 410 C850 330 885 245 960 245 Z" fill="#d9e87a"/>
  <circle cx="960" cy="675" r="125" fill="url(#pit)"/>
  <ellipse cx="920" cy="635" rx="32" ry="20" fill="#fff" opacity="0.3" transform="rotate(-35 920 635)"/>
<circle cx="915" cy="455" r="30" fill="#1f2d10"/><circle cx="1005" cy="455" r="30" fill="#1f2d10"/><circle cx="925" cy="445" r="10" fill="#fff"/><circle cx="1015" cy="445" r="10" fill="#fff"/><path d="M915 505 Q960 550 1005 505" fill="none" stroke="#1f2d10" stroke-width="14" stroke-linecap="round"/></svg>
 
EOF
 
 
# ---- Ianez says hello at login ----
cat > /usr/libexec/ianez-ciao <<'EOF'
#!/bin/bash
sleep 15
pw-play /usr/share/sounds/guakaplayz/stereo/desktop-login.wav &
notify-send -a Ianez -i ianez -t 10000 "Ciao! Sono Ianez" "Bentornato su GuakaPlayzOS. Cosa giochiamo oggi?"
EOF
chmod +x /usr/libexec/ianez-ciao
 
cat > /etc/xdg/autostart/ianez-ciao.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Saluto di Ianez
Exec=/usr/libexec/ianez-ciao
OnlyShowIn=KDE;
NoDisplay=true
EOF
 
# ---- Extras: sounds, orange mouse pointer, system widget, login screen ----
dnf5 -y install xcursorgen
 
C=/usr/share/icons/guakaplayz-cursor
mkdir -p "$C/cursors"
printf '[Icon Theme]\nName=GuakaPlayz\nInherits=breeze_cursors\n' > "$C/index.theme"
base64 -d > /tmp/pointer.png <<'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAABmJLR0QA/wD/AP+gvaeTAAACy0lE
QVRYhd2WXWiWZRjHf9c+ZCZzKlQQLlroiVJZJg5HFp0FUaksXPhRFFlQTEKwwzqrjpqjQpdYoxjq
CocfJMjAwK1aaEW1TtownVCL1rZivvq+z6+Dd6/v+lptzcfwD8/Bc/+v5/n/uO6bmwv+L1J3qx3q
9VcKYEBVk3Pq6isDkLuoSU6TJKtuVyNdgOEBffNeHf0+yXfDg+qCy5lb8qeVvk54fXnwXRfA/ejn
am16AADDZ6HlbvjwZYCF6HG1MT0AgCQLR5+Hd9dAZqQceFV9X61KB6Cg3g5ovi042wOwBu1Rb00P
AODn09CyGrp3QMRi9BP1ifQAALLn4VAj7N8I2bFZQIvaql6TDkBBn70Dry0PfvhaYCNwQl2UHgDA
4DfwxsrgizaAZegp9eH0AAAu/AJ7H4H2zZDLzAH2qjvVWekAFHSqFXbWBUP9Ak+Ob0lNegAA505C
87Lgq/cA7gQ/Ve9LDwAgMwJt9XB4KyS5+cBh9SW1dLLPyqYduHY31Nzz117uQlBSBrAduAlYP/MA
C27OP/AjMDJJ5a+T/eafASrmwbo9+Ra3by6udzcXOnAsIhqmgP47TX4G5tfAlhOw5CG4fRMsXFH0
ejvgpz7QerV65gGqa+Hpj+W6JQDdANQ9V/STHHQ1QUQp8OzMAixdB493ypxrAV4E7gK+5ZZ6mXdj
se7kHjg/LPqUOndmAFY1QsM+KKu4CGyIiBciIgfsIEqD2meKtZlR6NkVRFQCj04H4NLQqQ4AN4y/
DUI8EBEfTfAr0TNkRubySnWQGc0bVdWwrQ+itJ+IxeOw/6ED0AuxcmI4QESMErGLiqrgjseKxvAZ
+LIdImqAB6cS/keAD4ADwKqI6P+b+mYgS91WKRm/4Mpnw9Cl8mkfxn8ttU3VI9u0q0nHhgojvOpb
aQCscKKSZEhtUpde9vAJEG+bH9U3qbNTC74q9RsW13K+Bc0U0AAAAABJRU5ErkJggg==
EOF
echo "32 3 2 /tmp/pointer.png" | xcursorgen - "$C/cursors/default"
for n in left_ptr arrow; do ln -sf default "$C/cursors/$n"; done
 
# Original startup and notification sounds
S=/usr/share/sounds/guakaplayz
mkdir -p "$S/stereo"
printf '[Sound Theme]\nName=GuakaPlayz\nInherits=ocean\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n' > "$S/index.theme"
python3 - <<'EOF'
import math, struct, wave
def tone(path, notes, length):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(44100)
        for f in notes:
            n = int(44100 * length)
            w.writeframes(b"".join(struct.pack("<h", int(9000 * math.sin(2 * math.pi * f * i / 44100) * min(1, i / 400) * (1 - i / n))) for i in range(n)))
d = "/usr/share/sounds/guakaplayz/stereo/"
tone(d + "desktop-login.wav", [392, 523, 659, 784], 0.16)
for name in ("message-new-instant", "message", "dialog-information"):
    tone(d + name + ".wav", [659, 988], 0.09)
EOF
 
# CPU temperature and RAM widget
M=/usr/share/plasma/plasmoids/org.guakaplayz.system
mkdir -p "$M/contents/ui"
sed 's/org\.guakaplayz\.clock/org.guakaplayz.system/; s/GuakaPlayz Clock/GuakaPlayz System/' \
  /usr/share/plasma/plasmoids/org.guakaplayz.clock/metadata.json > "$M/metadata.json"
cat > "$M/contents/ui/main.qml" <<'EOF'
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors
 
PlasmoidItem {
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature" }
    Sensors.Sensor { id: ram; sensorId: "memory/physical/usedPercent" }
 
    fullRepresentation: Rectangle {
        Layout.minimumWidth: 220
        Layout.minimumHeight: 100
        radius: 24
        color: "#66201008"
        border.color: "#88ff7a00"
        border.width: 1
        Column {
            anchors.centerIn: parent
            spacing: 8
            Text { text: "CPU  " + temp.formattedValue; color: "white"; font.pixelSize: 24; font.bold: true }
            Text { text: "RAM  " + ram.formattedValue; color: "#ff7a00"; font.pixelSize: 24; font.bold: true }
        }
    }
}
EOF
 
# Login screen background (only if this system uses SDDM)
if [ -d /usr/share/sddm/themes/breeze ]; then
  printf '[General]\ntype=image\nbackground=/usr/share/wallpapers/guakaplayz-avocado.svg\n' > /usr/share/sddm/themes/breeze/theme.conf.user
fi
 
cat > /usr/libexec/guakaplayz-extra <<'EOF'
#!/bin/bash
done_file="$HOME/.config/guakaplayz-extra.done"
[ -e "$done_file" ] && exit 0
sleep 25
kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image file:///usr/share/wallpapers/guakaplayz-avocado.svg
kwriteconfig6 --notify --file kdeglobals --group Sounds --key Theme guakaplayz
plasma-apply-cursortheme guakaplayz-cursor
 
# Pin apps to the taskbar, skipping any that are not installed
# wait (up to 10 minutes) for the first-boot app downloads
for i in $(seq 120); do [ -e /var/lib/guakaplayz-apps.done ] && break; sleep 5; done
pins=""
for pattern in "steam.desktop" "*oneclient*.desktop" "*heroicgameslauncher*.desktop" "*discord*.desktop"; do
  f=$(find /usr/share/applications /var/lib/flatpak/exports/share/applications -iname "$pattern" 2>/dev/null | head -n 1)
  [ -n "$f" ] && pins="$pins${pins:+,}applications:$(basename "$f")"
done
script="
panels().forEach(function (p) { p.widgets('org.kde.plasma.icontasks').forEach(function (w) {
  w.currentConfigGroup = ['General']; w.writeConfig('launchers', '$pins'.split(',')); }); });
var d = desktops()[0];
if (d) d.addWidget('org.guakaplayz.system');
"
busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$script" && touch "$done_file"
EOF
chmod +x /usr/libexec/guakaplayz-extra
cat > /etc/xdg/autostart/guakaplayz-extra.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=GuakaPlayzOS extras
Exec=/usr/libexec/guakaplayz-extra
OnlyShowIn=KDE;
NoDisplay=true
EOF
 
# ---- Guaka Browser: Firefox with our own look, in a separate profile ----
rpm -q firefox || dnf5 -y install firefox || echo "WARNING: Firefox was not installed"
mkdir -p /usr/share/guakaplayz
cat > /usr/share/guakaplayz/start.html <<'EOF'
<!doctype html>
<meta charset="utf-8">
<title>Guaka Browser</title>
<style>
  body { margin:0; height:100vh; display:flex; flex-direction:column; align-items:center; justify-content:center;
         font-family:sans-serif; color:#fff; background:radial-gradient(circle,#ff9a2e,#c74e00 55%,#1c0b02); }
  .glass { background:rgba(32,16,8,.45); border:1px solid rgba(255,255,255,.2); border-radius:24px; }
  form { padding:14px; width:min(560px,85vw); }
  input { width:100%; box-sizing:border-box; border:0; outline:0; background:transparent; color:#fff; font-size:20px; }
  input::placeholder { color:#ffd9b3; }
  nav a { display:inline-block; margin:20px 8px; padding:12px 20px; color:#fff; text-decoration:none; }
</style>
<img src="file:///usr/share/icons/hicolor/scalable/apps/guakaplayz-logo.svg" width="160" alt="">
<h1>Guaka Browser</h1>
<form class="glass" action="https://duckduckgo.com/">
  <input name="q" placeholder="Cerca sul web..." autofocus>
</form>
<nav>
  <a class="glass" href="https://www.youtube.com/">YouTube</a>
  <a class="glass" href="https://www.twitch.tv/">Twitch</a>
  <a class="glass" href="https://store.steampowered.com/">Steam</a>
</nav>
EOF
 
cat > /usr/bin/guaka-browser <<'EOF'
#!/bin/bash
p="$HOME/.local/share/guaka-browser"
mkdir -p "$p/chrome"
cat > "$p/user.js" <<'JS'
user_pref("browser.startup.homepage", "file:///usr/share/guakaplayz/start.html");
user_pref("browser.startup.page", 1);
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("browser.shell.checkDefaultBrowser", false);
JS
cat > "$p/chrome/userChrome.css" <<'CSS'
#navigator-toolbox { background: #2a1206 !important; color: #fff !important; border-bottom: 2px solid #ff7a00 !important; }
.tab-background[selected] { background: #c74e00 !important; }
#urlbar-background { background: #3d1c0a !important; border-color: #ff7a00 !important; }
#urlbar-input { color: #fff !important; }
CSS
exec firefox --no-remote --profile "$p" --name GuakaBrowser "$@"
EOF
chmod +x /usr/bin/guaka-browser
 
cat > /usr/share/applications/guaka-browser.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Guaka Browser
Comment=Il browser di GuakaPlayzOS
Exec=/usr/bin/guaka-browser %u
Icon=guaka-browser
Terminal=false
StartupWMClass=GuakaBrowser
Categories=Network;WebBrowser;
EOF
 
# ---- Guaka Browser icon ----
cat > /usr/share/icons/hicolor/scalable/apps/guaka-browser.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128">
<circle cx="64" cy="64" r="60" fill="#ff7a00"/>
<g fill="none" stroke="#fff" stroke-width="7"><circle cx="64" cy="64" r="42"/><ellipse cx="64" cy="64" rx="19" ry="42"/><path d="M22 64H106"/></g>
</svg>
EOF
 
# ---- Ianez as an app with its own window ----
dnf5 -y install python3-tkinter
dnf5 -y install espeak-ng || echo "WARNING: espeak-ng was not installed"
cat > /usr/bin/ianez-app <<'IANEZAPP'
#!/usr/bin/env python3
"""Ianez come app: finestra con la faccia."""
import array, contextlib, difflib, glob, importlib.machinery, importlib.util, io, json, math, os, queue, re, signal, sys, tempfile, threading
import tkinter as tk
 
os.environ["PATH"] += os.pathsep + "/home/linuxbrew/.linuxbrew/bin"
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("ianez", os.environ.get("IANEZ_CORE", "/usr/bin/ianez"))
core = importlib.util.module_from_spec(importlib.util.spec_from_loader("ianez", loader))
loader.exec_module(core)
 
import shutil, subprocess, time, urllib.request
 
# ---- voce ----
VOICE_DIR = os.path.expanduser("~/.local/share/ianez/voce")
VOICE = f"{VOICE_DIR}/it_IT-riccardo-x_low.onnx"
VOICE_URL = "https://huggingface.co/rhasspy/piper-voices/resolve/main/it/it_IT/riccardo/x_low/it_IT-riccardo-x_low.onnx"
VOICE_PY = f"{VOICE_DIR}/venv/bin/python"
VOICE_OK = f"{VOICE_DIR}/pronta"
 
def prepare_voice():
    """Installa la voce naturale la prima volta; nel frattempo si usa espeak."""
    if os.path.exists(VOICE_OK):
        return
    try:
        os.makedirs(VOICE_DIR, exist_ok=True)
        if not shutil.which("uv"):
            subprocess.run(["brew", "install", "uv"], check=True, capture_output=True)
        subprocess.run(["uv", "venv", "--clear", "--python", "3.12", f"{VOICE_DIR}/venv"], check=True, capture_output=True)
        subprocess.run(["uv", "pip", "install", "--python", VOICE_PY, "piper-tts"], check=True, capture_output=True)
        for url, path in ((VOICE_URL, VOICE), (VOICE_URL + ".json", VOICE + ".json")):
            urllib.request.urlretrieve(url, path + ".part")
            os.replace(path + ".part", path)
        open(VOICE_OK, "w").close()
    except (OSError, subprocess.CalledProcessError) as e:
        print("Voce naturale non installata:", e)
 
def speak(text):
    text = " ".join(text.split())[:600]
    if not text:
        return
    wav = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), f"ianez-{os.getpid()}.wav")
    if os.path.exists(VOICE_OK):
        for module in ("piper", "piper_tts"):
            r = subprocess.run([VOICE_PY, "-m", module, "-m", VOICE, "-f", wav, "--", text], capture_output=True)
            if r.returncode == 0:
                subprocess.run(["pw-play", wav])
                os.remove(wav)
                return
    if shutil.which("espeak-ng"):
        subprocess.run(["espeak-ng", "-v", "it", text])
 
# ---- promemoria e comandi del PC ----
NUMBERS = {"un": 1, "uno": 1, "una": 1, "un'": 1, "due": 2, "tre": 3, "quattro": 4, "cinque": 5, "sei": 6,
           "sette": 7, "otto": 8, "nove": 9, "dieci": 10, "quindici": 15, "venti": 20, "venticinque": 25,
           "trenta": 30, "quaranta": 40, "quarantacinque": 45, "cinquanta": 50, "sessanta": 60}
 
def reminder(q):
    if not re.search(r"\b(ricordami|timer|svegliami|avvisami)\b", q):
        return None
    q = q.replace("mezz'ora", "30 minuti").replace("un'ora", "1 ora")
    m = re.search(r"(?:\b(?:tra|fra|di|da)\s+)?\b(\d+|" + "|".join(NUMBERS) + r")\s+(second[oi]|minut[oi]|or[ae])\b", q)
    if not m:
        return "Tra quanto? Per esempio: ricordami tra 20 minuti di bere."
    n = int(m[1]) if m[1].isdigit() else NUMBERS[m[1]]
    secs = n * {"s": 1, "m": 60, "o": 3600}[m[2][0]]
    rest = (q[:m.start()] + " " + q[m.end():])
    rest = re.sub(r"\b(ricordami|avvisami|svegliami|metti|imposta|un timer|timer)\b", " ", rest)
    what = re.sub(r"^(di|che|per)\s+", "", " ".join(rest.split())) or "tempo scaduto"
    r = subprocess.run(["systemd-run", "--user", "--collect", "--quiet", f"--on-active={secs}",
                        "/usr/bin/ianez-app", "--promemoria", what], capture_output=True)
    if r.returncode:
        return "Non sono riuscito a impostare il promemoria."
    unit = {"s": ("secondo", "secondi"), "m": ("minuto", "minuti"), "o": ("ora", "ore")}[m[2][0]]
    return f"Va bene. Tra {n} {unit[n != 1]}: {what}."
 
def temperature():
    for hw in glob.glob("/sys/class/hwmon/hwmon*"):
        try:
            if open(f"{hw}/name").read().strip() in ("coretemp", "k10temp"):
                return f"Il processore è a {int(open(f'{hw}/temp1_input').read()) // 1000} gradi."
        except OSError:
            pass
    return "Non riesco a leggere la temperatura."
 
def ram():
    info = dict(line.split(":", 1) for line in open("/proc/meminfo"))
    total, free = (int(info[k].split()[0]) / 1048576 for k in ("MemTotal", "MemAvailable"))
    return f"Stai usando {total - free:.1f} giga di RAM su {total:.1f}."
 
CLOSE = {"discord": ["flatpak", "kill", "com.discordapp.Discord"],
         "heroic": ["flatpak", "kill", "com.heroicgameslauncher.hgl"],
         "steam": ["steam", "-shutdown"],
         "minecraft": ["pkill", "-f", "net\\.minecraft"],
         "browser": ["flatpak", "kill", "org.mozilla.firefox"]}
 
def extra(q):
    """Risposta se q è un promemoria o un comando del PC, altrimenti None."""
    q = " ".join(re.sub(r"[.,!?]+", " ", q.lower()).split())
    answer = reminder(q)
    if answer:
        return answer
    sink = "@DEFAULT_AUDIO_SINK@"
    m = re.fullmatch(r"(alza|abbassa)( un po')?( il)? volume", q)
    if m:
        step = "10%+" if m[1] == "alza" else "10%-"
        subprocess.run(["wpctl", "set-volume", "-l", "1.0", sink, step])
        return "Volume alzato." if m[1] == "alza" else "Volume abbassato."
    m = re.fullmatch(r"(metti il )?volume (al )?(\d{1,3}) ?(%|per cento)?", q)
    if m:
        level = min(int(m[3]), 100)
        subprocess.run(["wpctl", "set-volume", sink, f"{level}%"])
        return f"Volume al {level} per cento."
    if re.fullmatch(r"(muto|silenzia( tutto)?|togli l'audio)", q):
        subprocess.run(["wpctl", "set-mute", sink, "1"])
        return "Audio disattivato."
    if re.fullmatch(r"(riattiva|rimetti)( l'audio)?|togli il muto", q):
        subprocess.run(["wpctl", "set-mute", sink, "0"])
        return "Audio riattivato."
    m = re.fullmatch(r"(chiudi|esci da) (il )?(discord|heroic|steam|minecraft|browser)", q)
    if m:
        ok = subprocess.run(CLOSE[m[3]], capture_output=True).returncode == 0
        return f"Ho chiuso {m[3]}." if ok else f"{m[3].capitalize()} non sembra aperto."
    if re.fullmatch(r"(che |quale )?temperatur[ae]( (ha|del|della) (il |la )?(pc|cpu|processore))?", q):
        return temperature()
    if re.fullmatch(r"(quanta )?(ram|memoria)( (sto|stai) usando| libera| usata)?", q):
        return ram()
    return None
 
if sys.argv[1:2] == ["--promemoria"]:
    what = " ".join(sys.argv[2:])
    subprocess.run(["notify-send", "-u", "critical", "-a", "Ianez", "-i", "ianez", "Promemoria di Ianez", what])
    speak("Promemoria: " + what)
    sys.exit()
 
# ---- ascolto ----
APPS = ["minecraft", "steam", "heroic", "discord", "browser"]
 
def rms(chunk):
    samples = array.array("h", chunk[:len(chunk) // 2 * 2])
    return math.sqrt(sum(x * x for x in samples) / len(samples)) if samples else 0
 
def record(wav):
    """Registra finché smetti di parlare (massimo 12 secondi)."""
    p = subprocess.Popen(["pw-record", "--rate", "16000", "--channels", "1", "--format", "s16", wav])
    start, pos, floor, heard, last = time.time(), 44, None, False, time.time()
    while p.poll() is None:
        time.sleep(0.2)
        now = time.time()
        try:
            with open(wav, "rb") as f:
                f.seek(pos)
                chunk = f.read()
        except OSError:
            chunk = b""
        if len(chunk) >= 2:
            pos += len(chunk) // 2 * 2
            level = rms(chunk)
            floor = level if floor is None else min(floor, level)
            if level > max(floor * 3, 400):
                heard, last = True, now
        if now - start > 12 or (heard and now - last > 1.5) or (not heard and now - start > 6):
            break
    if p.poll() is None:
        p.send_signal(signal.SIGINT)
    p.wait()
 
def listen(exe):
    hint = "Ianez, avvia, chiudi, ricordami tra 20 minuti, alza il volume, super concentrazione, "
    hint += ", ".join(APPS + sorted(core.steam_games())[:30]) + "."
    with tempfile.TemporaryDirectory() as tmp:
        wav = f"{tmp}/voce.wav"
        record(wav)
        out = subprocess.run([exe, "-m", core.WHISPER_MODEL, "-l", "it", "-nt", "-np", "--prompt", hint, "-f", wav],
                             capture_output=True, text=True, check=True).stdout
    return re.sub(r"\[.*?\]|\(.*?\)", "", out).strip(" \n.!?,")
 
def normalize(q):
    """Toglie le parole di cortesia e uniforma i verbi, per riconoscere i comandi."""
    t = " ".join(re.sub(r"[.,!?]+", " ", q.lower()).split())
    t = re.sub(r"\b(per favore|per piacere|grazie)\b", " ", t)
    t = " ".join(t.split())
    t = re.sub(r"^((ehi|hey|ciao|ok|allora|dai|ianez|yanez|janez)\b ?)+", "", t)
    t = re.sub(r"^(mi )?(puoi|potresti|riesci a|vorrei|voglio)\b ?", "", t)
    t = re.sub(r"^(aprimi|aprirmi|aprire|apre|apri|avviami|avviarmi|avviare|avvio|lanciami|lanciarmi|lanciare|fai partire|far partire|farmi partire|fammi partire|fammi giocare a|farmi giocare a|giocare a|giochiamo a|gioca a)\b", "avvia", t)
    t = re.sub(r"^(chiudimi|chiudermi|chiudere)\b", "chiudi", t)
    t = " ".join(t.split())
    # "accendi", anche se capito male ("appendi"), quando segue un gioco o un'app
    verb, _, rest = t.partition(" ")
    if rest and difflib.get_close_matches(verb, ["accendi", "avvia", "lancia"], n=1, cutoff=0.7):
        known = [core.clean(n) for n in APPS + list(core.steam_games())]
        if any(core.clean(resolve(rest)) in k for k in known):
            t = "avvia " + rest
    return t
 
def resolve(name):
    """Trova il gioco o l'app più simile a quello che hai detto."""
    name = re.sub(r"^(il gioco |il |lo |la |l')", "", name)
    names = {core.clean(n): n.lower() for n in APPS + list(core.steam_games())}
    key = core.clean(name)
    if any(key and key in k for k in names):
        return name
    close = difflib.get_close_matches(key, names, n=1, cutoff=0.6)
    return names[close[0]] if close else name
 
BG, DARK, ORANGE, INK = "#1c0b02", "#33180a", "#ff7a00", "#1f2d10"
root = tk.Tk(className="Ianez")
root.title("Ianez")
root.configure(bg=BG)
canvas = tk.Canvas(root, width=300, height=320, bg=BG, highlightthickness=0)
canvas.pack()
answer = tk.Label(root, text="Ciao, sono Ianez! Cosa giochiamo?", bg=BG, fg="white",
                  wraplength=360, font=("Sans", 12))
answer.pack(padx=16, pady=8, fill="x")
talk = tk.Button(root, text="Parla", bg=ORANGE, fg="white", activebackground="#c74e00",
                 activeforeground="white", relief="flat", font=("Sans", 14, "bold"))
talk.pack(padx=16, pady=4, fill="x")
entry = tk.Entry(root, bg=DARK, fg="white", insertbackground=ORANGE, font=("Sans", 12))
entry.pack(padx=16, pady=(4, 14), fill="x")
 
state = {"busy": False, "tick": 0, "talk": 0, "server": None, "ready": False, "speaking": None, "quit": False}
results = queue.Queue()
history = [{"role": "system", "content": core.SYSTEM}]
 
def draw():
    t = state["tick"]
    canvas.delete("all")
    body = [150,10, 200,28, 222,95, 270,165, 278,225, 248,295, 150,312, 52,295, 22,225, 30,165, 78,95, 100,28]
    canvas.create_polygon(body, smooth=True, fill="#d9e87a", outline="#2f4a16", width=12)
    for x in (122, 178):
        if t % 50 < 2:
            canvas.create_line(x - 13, 112, x + 13, 112, fill=INK, width=4)
        else:
            canvas.create_oval(x - 13, 99, x + 13, 125, fill=INK, outline="")
            canvas.create_oval(x - 1, 103, x + 8, 112, fill="white", outline="")
    if state["talk"] > 0:
        h = 6 + 16 * abs(math.sin(t))
        canvas.create_oval(132, 140, 168, 140 + h, fill=INK, outline="")
    else:
        canvas.create_line(128, 141, 138, 151, 150, 155, 162, 151, 172, 141, smooth=True, fill=INK, width=5)
    canvas.create_oval(105, 185, 195, 275, fill="#8a4a1c", outline="")
    canvas.create_oval(122, 200, 145, 215, fill="#c98a4b", outline="")
 
def handle(q):
    """Restituisce (risposta, chiudere)."""
    low = normalize(q)
    out = io.StringIO()
    done_extra = extra(low)
    if done_extra:
        return done_extra, False
    if low == "giochi":
        return "\n".join(sorted(core.steam_games())) or "Nessun gioco Steam trovato.", False
    if re.fullmatch(r"((super|modalit\S*|avvia|attiva|stop|fine|disattiva|basta) )*concentrazione", low):
        with contextlib.redirect_stdout(out):
            done = core.focus(not re.match(r"(stop|fine|disattiva|basta|esci)", low))
        return out.getvalue().strip(), done
    if re.match(r"modalit\S* (gioco|normale)", low):
        with contextlib.redirect_stdout(out):
            core.game_mode(low.endswith("gioco"))
        return out.getvalue().strip(), False
    if re.match(r"(avvia|apri|lancia) (il )?server", low):
        with contextlib.redirect_stdout(out):
            core.start_server()
        return out.getvalue().strip(), False
    m = re.match(r"(avvia|apri|lancia)\s+(.+)", low)
    if m:
        with contextlib.redirect_stdout(out):
            done = core.launch(resolve(m[2]))
        return out.getvalue().strip() or "Buon divertimento!", done
    if not state["ready"]:
        state["server"] = core.start_ai()
        state["ready"] = True
    history.append({"role": "user", "content": q})
    data = {"model": core.MODEL, "messages": history[:1] + history[1:][-12:], "stream": False}
    reply = json.load(core.call("/api/chat", data))["message"]["content"]
    history.append({"role": "assistant", "content": reply})
    return reply, False
 
def work(q):
    try:
        if q is None:
            with contextlib.redirect_stdout(io.StringIO()):
                q = listen(core.setup_voice())
            if not q:
                results.put(("Non ho sentito niente. Riprova.", False))
                return
        if q.lower() in ("esci", "exit"):
            results.put(("Ciao!", True))
            return
        results.put(handle(q))
    except Exception as e:
        results.put((f"Errore: {e}", False))
 
def run(q):
    if state["busy"]:
        return
    state["busy"] = True
    talk.config(state="disabled", text="Ti ascolto..." if q is None else "Un attimo...")
    answer.config(text="..." if q is None else "Sto pensando...")
    threading.Thread(target=work, args=(q,), daemon=True).start()
 
def send(_event):
    q = entry.get().strip()
    if q and not state["busy"]:
        entry.delete(0, "end")
        run(q)
 
def close():
    if state["ready"]:
        try:
            core.call("/api/generate", {"model": core.MODEL, "keep_alive": 0}, timeout=5)
        except OSError:
            pass
    if state["server"]:
        state["server"].terminate()
    root.destroy()
 
def animate():
    state["tick"] += 1
    state["talk"] = max(0, state["talk"] - 1)
    draw()
    if not results.empty():
        text, quit_after = results.get()
        answer.config(text=text[:700])
        talk.config(state="disabled", text="Sto parlando...")
        state["speaking"] = threading.Thread(target=speak, args=(text,), daemon=True)
        state["speaking"].start()
        state["quit"] = quit_after
    if state["speaking"]:
        if state["speaking"].is_alive():
            state["talk"] = 2
        else:
            state["speaking"], state["busy"] = None, False
            talk.config(state="normal", text="Parla")
            if state["quit"]:
                root.after(800, close)
                return
    root.after(90, animate)
 
talk.config(command=lambda: run(None))
entry.bind("<Return>", send)
root.protocol("WM_DELETE_WINDOW", close)
threading.Thread(target=prepare_voice, daemon=True).start()
animate()
root.mainloop()
IANEZAPP
chmod +x /usr/bin/ianez-app
 
