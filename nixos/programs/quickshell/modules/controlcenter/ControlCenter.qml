import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services as Services

OverlayPanel {
    id: root

    name: "controlCenter"
    shown: Services.Panels.controlCenter
    onDismissed: {
        Services.Panels.close("controlCenter");
        expandedSection = "";
    }

    placement: "topRight"
    panelWidth: 400
    // As tall as its contents, up to what fits below the bar.
    panelHeight: Math.min((screen?.height ?? 720) - Theme.barInsetTop - gap * 2, content.implicitHeight + Theme.spacing.large * 2)

    // "" | "wifi" | "bluetooth" | "airplay"
    property string expandedSection: ""

    function toggleSection(name: string): void {
        root.expandedSection = root.expandedSection === name ? "" : name;
        if (name === "wifi" && root.expandedSection === "wifi")
            Services.Net.rescan();
    }

    // Covers collapsing, switching sections and dismissing the panel, which
    // all go through expandedSection.
    onExpandedSectionChanged: {
        Services.Bt.setDiscovery(expandedSection === "bluetooth");
        Services.AirPlay.setBrowsing(expandedSection === "airplay");
    }

    // The keyboard is only taken while there is something to type.
    readonly property bool credentialPrompt: expandedSection === "airplay" && Services.AirPlay.pending !== null
    grabKeyboard: credentialPrompt

    Connections {
        target: Services.AirPlay

        function onCredentialRequested(): void {
            root.expandedSection = "airplay";
            Services.Panels.open("controlCenter");
        }
    }

    // The unit can be started or stopped outside the shell, so its state is
    // re-read whenever the panel opens.
    onShownChanged: if (shown)
        Services.NightLight.refresh()

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.spacing.large
        spacing: Theme.spacing.normal

        // ── Header: battery status and session actions ──
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.normal

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    text: Services.Time.time
                    font.pointSize: Theme.font.title
                    font.weight: Font.Bold
                }

                StyledText {
                    text: Services.Battery.available ? `${Services.Battery.icon}  ${Services.Battery.percent}%${Services.Battery.timeRemaining > 0 ? " · " + Services.Time.relative(Services.Battery.timeRemaining) : ""}` : Services.Time.dateLong
                    font.pointSize: Theme.font.tiny
                    color: Theme.palette.muted
                }
            }

            // Night light: lit in the accent while hyprsunset is running.
            IconButton {
                visible: Services.NightLight.available
                icon: Services.NightLight.active ? "󰖔" : "󰖙"
                iconColor: Services.NightLight.active ? Theme.palette.accentAlt : Theme.palette.subtext
                onClicked: Services.NightLight.toggle()
            }

            IconButton {
                icon: "󰌾"
                iconColor: Theme.palette.subtext
                onClicked: {
                    root.close();
                    Services.Launch.app(["hyprlock"]);
                }
            }

            IconButton {
                icon: "󰤄"
                iconColor: Theme.palette.subtext
                onClicked: {
                    root.close();
                    Quickshell.execDetached(["systemctl", "suspend"]);
                }
            }

            IconButton {
                icon: "󰐥"
                iconColor: Theme.palette.error
                onClicked: {
                    root.close();
                    Quickshell.execDetached(["systemctl", "poweroff"]);
                }
            }
        }

        // ── Quick toggles ──
        QuickToggle {
            icon: Services.Net.icon
            label: "Wi-Fi"
            sublabel: Services.Net.label
            active: Services.Net.wifiEnabled
            expandable: !!Services.Net.wifi
            expanded: root.expandedSection === "wifi"
            onToggled: Services.Net.toggleWifi()
            onExpandRequested: root.toggleSection("wifi")
        }

        DeviceList {
            expanded: root.expandedSection === "wifi"
            model: Services.Net.visibleNetworks

            rowDelegate: StyledRect {
                id: wifiRow

                required property var modelData

                width: ListView.view.width
                height: 40
                radius: Theme.radius.small
                color: wifiState.containsMouse ? Theme.palette.hover : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.normal
                    anchors.rightMargin: Theme.spacing.normal
                    spacing: Theme.spacing.normal

                    Icon {
                        text: wifiRow.modelData.connected ? "󰸋" : "󰤨"
                        sizeMultiplier: 0.85
                        color: wifiRow.modelData.connected ? Theme.palette.accent : Theme.palette.subtext
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: wifiRow.modelData.name
                        font.pointSize: Theme.font.small
                        color: wifiRow.modelData.connected ? Theme.palette.text : Theme.palette.subtext
                    }

                    StyledText {
                        text: `${wifiRow.modelData.signalStrength ?? 0}%`
                        font.pointSize: Theme.font.tiny
                        color: Theme.palette.muted
                    }
                }

                StateLayer {
                    id: wifiState
                    radius: Theme.radius.small
                    hoverColor: "transparent"
                    pressColor: "transparent"
                    onClicked: {
                        const network = wifiRow.modelData;
                        if (network.connected)
                            network.disconnect();
                        else if (network.known)
                            network.connect();
                        else
                            // Unknown networks need a passphrase; hand off to
                            // the NM editor rather than reimplementing the
                            // secret-agent dialogs here.
                            Services.Launch.app([Config.behaviour.networkEditor]);
                    }
                }
            }
        }

        QuickToggle {
            icon: Services.Bt.icon
            label: "Bluetooth"
            sublabel: Services.Bt.label
            active: Services.Bt.enabled
            visible: Services.Bt.available
            expandable: Services.Bt.enabled
            expanded: root.expandedSection === "bluetooth"
            onToggled: Services.Bt.toggle()
            onExpandRequested: root.toggleSection("bluetooth")
        }

        DeviceList {
            expanded: root.expandedSection === "bluetooth"
            model: Services.Bt.sorted

            rowDelegate: StyledRect {
                id: btRow

                required property var modelData

                width: ListView.view.width
                height: 40
                radius: Theme.radius.small
                color: btState.containsMouse ? Theme.palette.hover : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.normal
                    anchors.rightMargin: Theme.spacing.normal
                    spacing: Theme.spacing.normal

                    Icon {
                        text: Services.Bt.iconFor(btRow.modelData)
                        sizeMultiplier: 0.85
                        color: btRow.modelData.connected ? Theme.palette.accent : Theme.palette.subtext
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: btRow.modelData.name || btRow.modelData.address
                        font.pointSize: Theme.font.small
                        color: btRow.modelData.connected ? Theme.palette.text : Theme.palette.subtext
                    }

                    StyledText {
                        visible: btRow.modelData.batteryAvailable
                        text: `${Math.round((btRow.modelData.battery ?? 0) * 100)}%`
                        font.pointSize: Theme.font.tiny
                        color: Theme.palette.muted
                    }
                }

                StateLayer {
                    id: btState
                    radius: Theme.radius.small
                    hoverColor: "transparent"
                    pressColor: "transparent"
                    onClicked: {
                        const device = btRow.modelData;
                        device.connected = !device.connected;
                    }
                }
            }
        }

        // ── Screen mirroring ──
        QuickToggle {
            icon: Services.AirPlay.icon
            label: "Screen mirroring"
            sublabel: Services.AirPlay.label
            active: Services.AirPlay.streaming
            expandable: true
            expanded: root.expandedSection === "airplay"
            // There is no receiver to switch on by default, so off opens the list.
            onToggled: {
                if (Services.AirPlay.busy)
                    Services.AirPlay.disconnectAll();
                else
                    root.toggleSection("airplay");
            }
            onExpandRequested: root.toggleSection("airplay")
        }

        // The PIN shown on the receiver, or its configured password.
        StyledRect {
            Layout.fillWidth: true
            visible: root.credentialPrompt
            implicitHeight: 40
            radius: Theme.radius.small
            color: Theme.palette.surface

            TextField {
                id: credentialInput

                readonly property bool password: Services.AirPlay.pending?.credential === "password"

                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.normal
                anchors.rightMargin: Theme.spacing.normal
                background: null
                placeholderText: `${password ? "Password for" : "PIN shown on"} ${Services.AirPlay.pending?.name ?? ""}`
                placeholderTextColor: Theme.palette.muted
                echoMode: password ? TextInput.Password : TextInput.Normal
                color: Theme.palette.text
                font.family: Theme.font.family
                font.weight: Theme.font.weight
                font.pointSize: Theme.font.small
                selectionColor: Theme.palette.accent
                selectedTextColor: Theme.palette.onAccent

                onVisibleChanged: {
                    clear();
                    if (visible)
                        forceActiveFocus();
                }

                Keys.onEscapePressed: root.close()
                onAccepted: {
                    if (text === "")
                        return;
                    Services.AirPlay.submitCredential(text);
                    // Out of the way of the screen picker that comes next.
                    root.close();
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.expandedSection === "airplay" && Services.AirPlay.error !== ""
            text: Services.AirPlay.error
            wrapMode: Text.Wrap
            maximumLineCount: 4
            font.pointSize: Theme.font.tiny
            color: Theme.palette.error
        }

        DeviceList {
            expanded: root.expandedSection === "airplay"
            model: Services.AirPlay.receivers

            rowDelegate: StyledRect {
                id: airplayRow

                required property var modelData
                readonly property var stream: modelData.stream
                readonly property bool streaming: stream?.state === "streaming"

                width: ListView.view.width
                height: 40
                radius: Theme.radius.small
                color: airplayState.containsMouse ? Theme.palette.hover : "transparent"

                // Below the row's contents, so the mute button gets its clicks.
                StateLayer {
                    id: airplayState
                    radius: Theme.radius.small
                    hoverColor: "transparent"
                    pressColor: "transparent"
                    onClicked: {
                        if (airplayRow.stream) {
                            Services.AirPlay.disconnect(airplayRow.modelData.ip);
                            return;
                        }
                        Services.AirPlay.connect(airplayRow.modelData.ip);
                        // The portal asks which screen to share in a normal
                        // window, which this overlay would cover.
                        root.close();
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.normal
                    anchors.rightMargin: Theme.spacing.normal
                    spacing: Theme.spacing.normal

                    Icon {
                        text: airplayRow.modelData.audioOnly ? "󰓃" : "󰔂"
                        sizeMultiplier: 0.85
                        color: airplayRow.streaming ? Theme.palette.accent : Theme.palette.subtext
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: airplayRow.modelData.name
                        font.pointSize: Theme.font.small
                        color: airplayRow.streaming ? Theme.palette.text : Theme.palette.subtext
                    }

                    StyledText {
                        visible: text !== ""
                        text: airplayRow.streaming ? "" : airplayRow.stream ? "Connecting…" : airplayRow.modelData.model
                        font.pointSize: Theme.font.tiny
                        color: Theme.palette.muted
                    }

                    IconButton {
                        visible: airplayRow.streaming && airplayRow.stream.hasAudio
                        icon: airplayRow.stream?.muted ? "󰝟" : "󰕾"
                        iconSize: 0.8
                        iconColor: Theme.palette.subtext
                        onClicked: Services.AirPlay.setMuted(airplayRow.modelData.ip, !airplayRow.stream.muted)
                    }
                }
            }
        }

        QuickToggle {
            icon: Services.Notifs.doNotDisturb ? "󰂛" : "󰂚"
            label: "Do not disturb"
            sublabel: Services.Notifs.doNotDisturb ? "Popups suppressed" : `${Services.Notifs.count} in centre`
            active: Services.Notifs.doNotDisturb
            onToggled: Services.Notifs.toggleDnd()
        }

        // ── Sliders ──
        SliderRow {
            icon: Services.Audio.icon
            value: Services.Audio.volume
            dimmed: Services.Audio.muted
            onMoved: value => Services.Audio.setVolume(value)
            onIconClicked: Services.Audio.toggleMute()
        }

        SliderRow {
            icon: Services.Audio.micMuted ? "󰍭" : "󰍬"
            value: Services.Audio.micVolume
            dimmed: Services.Audio.micMuted
            visible: !!Services.Audio.source
            onMoved: value => {
                if (Services.Audio.source?.audio)
                    Services.Audio.source.audio.volume = value;
            }
            onIconClicked: Services.Audio.toggleMicMute()
        }

        SliderRow {
            icon: Services.Brightness.icon
            value: Services.Brightness.value
            visible: Services.Brightness.available
            onMoved: value => Services.Brightness.setValue(value)
        }

        // ── Night light ──
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.tiny
            visible: Services.NightLight.available
            spacing: Theme.spacing.small

            Repeater {
                model: Services.NightLight.levels

                delegate: StyledRect {
                    id: nightButton

                    required property var modelData
                    readonly property bool selected: Services.NightLight.current === modelData.name

                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.radius.small
                    color: selected ? Theme.palette.accent : Theme.palette.surface

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Theme.spacing.small

                        Icon {
                            text: nightButton.modelData.icon
                            sizeMultiplier: 0.8
                            color: nightButton.selected ? Theme.palette.onAccent : Theme.palette.subtext
                        }

                        StyledText {
                            text: nightButton.modelData.label
                            font.pointSize: Theme.font.tiny
                            color: nightButton.selected ? Theme.palette.onAccent : Theme.palette.subtext
                        }
                    }

                    StateLayer {
                        radius: Theme.radius.small
                        onClicked: Services.NightLight.apply(nightButton.modelData.name)
                    }
                }
            }
        }

        MediaCard {}

        // ── Power profile ──
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.tiny
            visible: Services.Battery.hasProfiles
            spacing: Theme.spacing.small

            Repeater {
                model: [
                    { label: "Saver", icon: "󰌪", value: PowerProfile.PowerSaver },
                    { label: "Balanced", icon: "󰾅", value: PowerProfile.Balanced },
                    { label: "Performance", icon: "󰓅", value: PowerProfile.Performance }
                ]

                delegate: StyledRect {
                    id: profileButton

                    required property var modelData
                    readonly property bool selected: Services.Battery.profile === modelData.value

                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.radius.small
                    color: selected ? Theme.palette.accent : Theme.palette.surface

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Theme.spacing.small

                        Icon {
                            text: profileButton.modelData.icon
                            sizeMultiplier: 0.8
                            color: profileButton.selected ? Theme.palette.onAccent : Theme.palette.subtext
                        }

                        StyledText {
                            text: profileButton.modelData.label
                            font.pointSize: Theme.font.tiny
                            color: profileButton.selected ? Theme.palette.onAccent : Theme.palette.subtext
                        }
                    }

                    StateLayer {
                        radius: Theme.radius.small
                        onClicked: Services.Battery.setProfile(profileButton.modelData.value)
                    }
                }
            }
        }

        // ── Display profile ──
        // Only the kanshi profiles that fit the connected monitors, and only
        // once there is a choice to make.
        RowLayout {
            Layout.fillWidth: true
            visible: Services.Displays.available.length > 1
            spacing: Theme.spacing.small

            Repeater {
                model: Services.Displays.available

                delegate: StyledRect {
                    id: displayButton

                    required property var modelData
                    readonly property bool selected: Services.Displays.current === modelData.name

                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.radius.small
                    color: selected ? Theme.palette.accent : Theme.palette.surface

                    RowLayout {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, displayButton.width - Theme.spacing.normal * 2)
                        spacing: Theme.spacing.small

                        Icon {
                            text: "󰍹"
                            sizeMultiplier: 0.8
                            color: displayButton.selected ? Theme.palette.onAccent : Theme.palette.subtext
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: displayButton.modelData.name
                            elide: Text.ElideRight
                            font.pointSize: Theme.font.tiny
                            color: displayButton.selected ? Theme.palette.onAccent : Theme.palette.subtext
                        }
                    }

                    StateLayer {
                        radius: Theme.radius.small
                        onClicked: Services.Displays.apply(displayButton.modelData.name)
                    }
                }
            }
        }

        // ── Charge limit ──
        StyledRect {
            id: chargeLimitButton

            readonly property bool active: Services.Battery.chargeLimit

            Layout.fillWidth: true
            visible: Services.Battery.chargeLimitSupported
            implicitHeight: 34
            radius: Theme.radius.small
            color: active ? Theme.palette.accent : Theme.palette.surface

            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.small

                Icon {
                    text: "󰂏"
                    sizeMultiplier: 0.8
                    color: chargeLimitButton.active ? Theme.palette.onAccent : Theme.palette.subtext
                }

                StyledText {
                    text: chargeLimitButton.active ? "Charge limit on" : "Charge limit off"
                    font.pointSize: Theme.font.tiny
                    color: chargeLimitButton.active ? Theme.palette.onAccent : Theme.palette.subtext
                }
            }

            StateLayer {
                radius: Theme.radius.small
                onClicked: Services.Battery.setChargeLimit(!chargeLimitButton.active)
            }
        }
    }
}
