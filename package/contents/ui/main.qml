// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import "devices.js" as Devices

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    property var devices: []

    // Rows on the desktop; a panel is too short for rows, so it gets the
    // icon + percentage strip and opens the rows in a popup.
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation
    Plasmoid.status: devices.length > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    Plasmoid.icon: "battery-full-symbolic"
    toolTipMainText: Plasmoid.title
    toolTipSubText: devices.length > 0
        ? devices.map(d => i18nc("device name: percentage", "%1: %2%", d.name, d.percent)).join("\n") // qmllint disable unqualified
        : i18n("No devices with a battery") // qmllint disable unqualified

    // Plasma's battery backend (UPower underneath). Sources come and go as
    // devices connect, and values are pushed on change: no polling needed.
    P5Support.DataSource {
        id: pmSource
        engine: "powermanagement"
        connectedSources: sources
        onSourceAdded: source => connectSource(source)
        onSourceRemoved: source => {
            disconnectSource(source)
            // The removed source's last data can linger in the map.
            root.devices = Devices.fromData(pmSource.sources.filter(s => s !== source), pmSource.data)
        }
        // newData's own "data" argument holds one source only, so read the
        // whole map from the DataSource.
        onNewData: (sourceName, sourceData) => root.devices = Devices.fromData(pmSource.sources, pmSource.data)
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
        // Wide enough for the longest name, within reason.
        readonly property real fittedWidth: Math.max(Kirigami.Units.gridUnit * 8, Math.min(content.implicitWidth + Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 16))

        Layout.preferredWidth: fittedWidth
        Layout.preferredHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 2
        Layout.minimumWidth: fittedWidth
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
