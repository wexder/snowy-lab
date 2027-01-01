import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services as Services

// YubiKey one-time codes: the OATH accounts on the key, searchable, and Enter
// copies a fresh code. Laid out like the clipboard picker.
OverlayPanel {
    id: root

    name: "otp"
    shown: Services.Panels.otp
    onDismissed: Services.Panels.close("otp")

    placement: "top"
    panelWidth: 560
    panelHeight: 460
    grabKeyboard: true

    property string query: ""
    property int selectedIndex: 0

    readonly property var results: Services.Otp.search(query)

    onShownChanged: {
        if (shown) {
            query = "";
            input.text = "";
            selectedIndex = 0;
            // The key may have changed, or moved between USB and NFC.
            Services.Otp.refresh();
            input.forceActiveFocus();
        }
    }

    // A new search starts at the top; a re-read of the same accounts (the
    // rollover refresh below) keeps the selection where it was.
    property string selectedId: ""
    onSelectedIndexChanged: selectedId = results[selectedIndex]?.id ?? ""
    onQueryChanged: selectedIndex = 0
    onResultsChanged: {
        const index = results.findIndex(account => account.id === selectedId);
        selectedIndex = Math.max(0, index);
        selectedId = results[selectedIndex]?.id ?? "";
    }

    // With no key found, keep looking while the panel is open, so the key can
    // be plugged in or laid on the reader after opening it.
    Timer {
        interval: 1500
        repeat: true
        running: root.shown && Services.Otp.error === "nokey"
        onTriggered: Services.Otp.refresh()
    }

    // Over USB, re-read just after each 30 s rollover so the codes kept for
    // instant copying stay current. Not over NFC: the key is usually lifted
    // off the reader by then, and the failed read would empty the list.
    Timer {
        repeat: true
        running: root.shown && Services.Otp.accounts.length > 0 && !Services.Otp.overNfc
        interval: 1000
        onRunningChanged: if (running) restartAligned()
        onTriggered: {
            Services.Otp.refresh();
            restartAligned();
        }

        function restartAligned(): void {
            const period = Services.Otp.period * 1000;
            interval = period - Date.now() % period + 500;
            restart();
        }
    }

    function activate(): void {
        const entry = root.results[root.selectedIndex];
        if (!entry)
            return;
        Services.Otp.copy(entry);
        root.close();
    }

    function move(delta: int): void {
        const count = root.results.length;
        if (count === 0)
            return;
        root.selectedIndex = (root.selectedIndex + delta + count) % count;
        list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacing.large
        spacing: Theme.spacing.normal

        // ── Search field ──
        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 46
            radius: Theme.radius.normal
            color: Theme.palette.surface

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.large
                anchors.rightMargin: Theme.spacing.large
                spacing: Theme.spacing.normal

                Icon {
                    text: "󰌆"
                    color: Theme.palette.accent
                }

                TextField {
                    id: input

                    Layout.fillWidth: true
                    focus: true
                    background: null
                    placeholderText: "Search YubiKey accounts…"
                    placeholderTextColor: Theme.palette.muted
                    color: Theme.palette.text
                    font.family: Theme.font.family
                    font.weight: Theme.font.weight
                    font.pointSize: Theme.font.normal
                    selectByMouse: true
                    selectionColor: Theme.palette.accent
                    selectedTextColor: Theme.palette.onAccent

                    onTextChanged: root.query = text

                    Keys.onDownPressed: root.move(1)
                    Keys.onUpPressed: root.move(-1)
                    Keys.onEscapePressed: root.close()
                    Keys.onReturnPressed: root.activate()
                    Keys.onEnterPressed: root.activate()
                    Keys.onPressed: event => {
                        if (event.modifiers & Qt.ControlModifier) {
                            if (event.key === Qt.Key_N) {
                                root.move(1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_P) {
                                root.move(-1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_R) {
                                Services.Otp.refresh();
                                event.accepted = true;
                            }
                        }
                    }
                }

                // Where the key was found: USB or the NFC reader.
                Icon {
                    visible: Services.Otp.accounts.length > 0
                    text: Services.Otp.overNfc ? "󰎖" : "󰕓"
                    sizeMultiplier: 0.8
                    color: Theme.palette.muted
                }

                StyledText {
                    visible: root.results.length > 0
                    text: root.results.length
                    font.pointSize: Theme.font.tiny
                    color: Theme.palette.muted
                }
            }
        }

        // ── Accounts ──
        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true
            spacing: Theme.spacing.tiny
            model: root.results
            currentIndex: root.selectedIndex

            ScrollBar.vertical: ScrollBar {
                policy: list.contentHeight > list.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }

            delegate: StyledRect {
                id: entryRow

                required property int index
                required property var modelData
                readonly property bool selected: index === root.selectedIndex

                width: list.width
                implicitHeight: 48
                radius: Theme.radius.small
                color: selected ? Theme.palette.surfaceAlt : entryState.containsMouse ? Theme.palette.hover : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.large
                    anchors.rightMargin: Theme.spacing.large
                    spacing: Theme.spacing.large

                    Icon {
                        Layout.preferredWidth: 24
                        text: "󰌆"
                        sizeMultiplier: 0.9
                        color: entryRow.selected ? Theme.palette.accent : Theme.palette.subtext
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: entryRow.modelData.issuer
                            font.pointSize: Theme.font.small
                            font.weight: entryRow.selected ? Font.Bold : Theme.font.weight
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: entryRow.modelData.account
                            font.pointSize: Theme.font.tiny
                            color: Theme.palette.muted
                            elide: Text.ElideRight
                        }
                    }

                    // Accounts that wait for a touch before giving a code.
                    // Over NFC the tap already counts, so it isn't flagged.
                    Icon {
                        visible: entryRow.modelData.touch && !Services.Otp.overNfc
                        text: "󰈷"
                        sizeMultiplier: 0.8
                        color: Theme.palette.warning
                    }

                    Icon {
                        visible: entryRow.selected
                        text: "󰌑"
                        sizeMultiplier: 0.8
                        color: Theme.palette.muted
                    }
                }

                StateLayer {
                    id: entryState
                    radius: Theme.radius.small
                    hoverColor: "transparent"
                    pressColor: "transparent"
                    onEntered: root.selectedIndex = entryRow.index
                    onClicked: {
                        root.selectedIndex = entryRow.index;
                        root.activate();
                    }
                }
            }
        }

        // ── Empty state ──
        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.results.length === 0
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            text: {
                // The no-key hint wins over "Reading…" so the background
                // retries don't make it flicker.
                if (Services.Otp.errorText)
                    return Services.Otp.errorText;
                if (Services.Otp.loading)
                    return "Reading YubiKey…";
                return root.query ? `No accounts match “${root.query}”` : "No accounts on this YubiKey";
            }
            color: Theme.palette.muted
        }
    }
}
