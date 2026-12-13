pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Networking
import QtQuick

// Gemeinsamer Zustand für Leiste und Sammelkachel.
Singleton {
    id: s

    // --- VOL
    readonly property PwNode senke: Pipewire.defaultAudioSink
    readonly property real lautstaerke: senke?.audio?.volume ?? 0
    readonly property bool stumm: senke?.audio?.muted ?? false
    readonly property var senken: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    PwObjectTracker { objects: [s.senke].concat(s.senken) }

    function setzeLautstaerke(v) { if (senke?.audio) senke.audio.volume = Math.max(0, Math.min(1.5, v)) }
    function umschaltenStumm() { if (senke?.audio) senke.audio.muted = !senke.audio.muted }
    function nimmSenke(n) { Pipewire.preferredDefaultAudioSink = n }
    function senkenName(n) { return n?.nickname || n?.description || n?.name || "?" }

    // --- BAT
    readonly property var akku: UPower.displayDevice
    readonly property int akkuProzent: Math.round((akku?.percentage ?? 0) * 100)
    readonly property bool laedt: akku?.state === UPowerDeviceState.Charging || akku?.state === UPowerDeviceState.FullyCharged
    readonly property bool hatAkku: akku?.isLaptopBattery ?? false
    // Ladegrenze (ThinkPad, udev-Regel 75–80 %): die Leiste zeigt die Ladung relativ zur Grenze,
    // bei erreichter Grenze also 100. Echter Wert steht in der BAT-Kachel.
    property int ladegrenze: 100
    readonly property int akkuLeiste: Math.min(100, Math.round(akkuProzent * 100 / Math.max(1, ladegrenze)))
    Process {
        id: grenzeLesen
        command: ["cat", "/sys/class/power_supply/BAT0/charge_control_end_threshold"]
        stdout: StdioCollector { onStreamFinished: { const g = parseInt(text); if (g > 0) s.ladegrenze = g } }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: grenzeLesen.running = true }

    function dauer(sek) {
        if (!sek || sek <= 0) return ""
        const h = Math.floor(sek / 3600), m = Math.floor((sek % 3600) / 60)
        return h + ":" + (m < 10 ? "0" : "") + m
    }

    // --- BT
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btAn: adapter?.enabled ?? false
    readonly property var btGeraete: adapter ? adapter.devices.values.filter(d => d.paired || d.connected) : []
    readonly property var btVerbunden: btGeraete.filter(d => d.connected)

    // --- NET
    readonly property var wlan: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var netze: wlan ? wlan.networks.values.slice().sort((a, b) => b.signalStrength - a.signalStrength) : []
    readonly property var netzAktiv: netze.find(n => n.connected) ?? null
    readonly property bool wlanAn: Networking.wifiEnabled

    // --- Helligkeit (brightnessctl, 0–100)
    property int helligkeit: -1
    Process {
        id: hellLesen
        command: ["sh", "-c", "echo $(( $(brightnessctl g) * 100 / $(brightnessctl m) ))"]
        stdout: StdioCollector { onStreamFinished: s.helligkeit = parseInt(text) }
    }
    function leseHelligkeit() { hellLesen.running = true }
    function setzeHelligkeit(p) {
        p = Math.max(1, Math.min(100, Math.round(p)))
        helligkeit = p
        Quickshell.execDetached(["brightnessctl", "-q", "s", p + "%"])
    }
    Component.onCompleted: leseHelligkeit()

    // --- Timer-Countdown (saos-timer-bar, jede Sekunde)
    property string timer: ""
    Process {
        id: timerLesen
        command: [Quickshell.env("HOME") + "/.local/bin/saos-timer-bar"]
        stdout: StdioCollector { onStreamFinished: s.timer = text.trim() }
    }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: timerLesen.running = true }

    function starte(befehl) { Quickshell.execDetached(befehl) }
    function kachel(name) { starte([Quickshell.env("HOME") + "/.local/bin/saos-tile", name]) }
}
