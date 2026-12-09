// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.dbus as DBus
import org.kde.kirigami as Kirigami
import "devices.js" as Devices

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    property var devices: []
    // UPower object paths of every device it knows, one watcher each.
    property var devicePaths: []

    // Rows on the desktop; a panel is too short for rows, so it gets the
    // icon + percentage strip and opens the rows in a popup.
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation
    Plasmoid.status: devices.length > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    Plasmoid.icon: "battery-full-symbolic"
    toolTipMainText: Plasmoid.title
    toolTipSubText: devices.length > 0
        ? devices.map(d => i18nc("device name: percentage", "%1: %2%", d.name, d.percent)).join("\n") // qmllint disable unqualified
        : i18n("No devices with a battery") // qmllint disable unqualified

    // Battery data comes straight from UPower over D-Bus: the device list
    // once at start, then devices added and removed, and each device's
    // properties as they change. No polling.
    readonly property string upowerService: "org.freedesktop.UPower"
    readonly property string upowerPath: "/org/freedesktop/UPower"

    function pathOf(value) {
        return String(value.value ?? value)
    }

    function enumerateDevices() {
        const reply = DBus.SystemBus.asyncCall({
            service: upowerService,
            path: upowerPath,
            iface: "org.freedesktop.UPower",
            member: "EnumerateDevices",
            arguments: [],
            signature: "",
        })
        reply.finished.connect(() => {
            if (!reply.isError) {
                root.devicePaths = reply.value.map(root.pathOf)
            }
        })
    }

    function rebuild() {
        const entries = []
        for (let i = 0; i < watchers.count; i++) {
            const watcher = watchers.objectAt(i) as DBus.Properties
            if (watcher) {
                entries.push({ path: watcher.path, props: watcher.properties })
            }
        }
        devices = Devices.fromUPower(entries)
    }

    Component.onCompleted: enumerateDevices()

    DBus.DBusServiceWatcher {
        busType: DBus.BusType.System
        watchedService: root.upowerService
        // UPower restarted: start over with its new device list.
        onRegisteredChanged: registered ? root.enumerateDevices() : root.devicePaths = []
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.System
        service: root.upowerService
        path: root.upowerPath
        iface: "org.freedesktop.UPower"

        function dbusDeviceAdded(value) {
            const path = root.pathOf(value)
            if (!root.devicePaths.includes(path)) {
                root.devicePaths = root.devicePaths.concat([path])
            }
        }
        function dbusDeviceRemoved(value) {
            const path = root.pathOf(value)
            root.devicePaths = root.devicePaths.filter(p => p !== path)
        }
    }

    Instantiator {
        id: watchers
        model: root.devicePaths
        delegate: DBus.Properties {
            required property string modelData
            busType: DBus.BusType.System
            service: root.upowerService
            path: modelData
            iface: "org.freedesktop.UPower.Device"
            onRefreshed: Qt.callLater(root.rebuild)
            onPropertiesChanged: Qt.callLater(root.rebuild)
        }
        onObjectAdded: Qt.callLater(root.rebuild)
        onObjectRemoved: Qt.callLater(root.rebuild)
    }

    compactRepresentation: MouseArea {
        property bool wasExpanded

        Layout.minimumWidth: root.vertical ? -1 : strip.implicitWidth
        Layout.minimumHeight: root.vertical ? strip.implicitHeight : -1
        Layout.preferredWidth: strip.implicitWidth
        Layout.preferredHeight: strip.implicitHeight

        acceptedButtons: Qt.LeftButton
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        GridLayout {
            id: strip
            anchors.centerIn: parent
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rows: root.vertical ? -1 : 1
            columns: root.vertical ? 1 : -1
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.smallSpacing

            Repeater {
                model: root.devices
                delegate: DeviceBattery {
                    required property var modelData
                    showName: false
                    type: modelData.type
                    percent: modelData.percent
                    chargeState: modelData.state
                }
            }

            Kirigami.Icon {
                visible: root.devices.length === 0
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                source: "battery-missing-symbolic"
                opacity: 0.6
            }
        }
    }

    fullRepresentation: Item {
        // Same width settings as the GPU Monitor widget, so the two line up
        // on the desktop. Names that do not fit are cut off with "…".
        Layout.preferredWidth: Kirigami.Units.gridUnit * 12
        Layout.preferredHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 2
        Layout.minimumWidth: Kirigami.Units.gridUnit * 10
        Layout.minimumHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: root.devices
                delegate: DeviceBattery {
                    required property var modelData
                    name: modelData.name
                    type: modelData.type
                    percent: modelData.percent
                    chargeState: modelData.state
                }
            }

            PlasmaComponents.Label {
                visible: root.devices.length === 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                opacity: 0.6
                text: i18n("No devices with a battery") // qmllint disable unqualified
            }
        }
    }
}
