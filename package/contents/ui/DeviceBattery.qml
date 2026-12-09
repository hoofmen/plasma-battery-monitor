// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "devices.js" as Devices

// One device: icon, optional name, percentage. Low and charging levels
// color both the icon and the percentage.
RowLayout {
    id: device

    property string name
    property bool showName: true
    property string type
    property int percent
    property string chargeState

    readonly property bool charging: chargeState === "Charging"
    readonly property bool low: !charging && percent <= Devices.lowThreshold

    Layout.fillWidth: showName
    spacing: Kirigami.Units.smallSpacing

    Kirigami.Icon {
        objectName: "icon"
        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
        source: Devices.iconForType(device.type)
        color: percentLabel.color
        isMask: true
    }

    PlasmaComponents.Label {
        objectName: "nameLabel"
        visible: device.showName
        Layout.fillWidth: true
        text: device.name
        elide: Text.ElideRight
    }

    PlasmaComponents.Label {
        id: percentLabel
        objectName: "percentLabel"
        // Same width for every value, so the column lines up across rows
        // and nothing shifts when a name or a percentage changes.
        Layout.minimumWidth: Math.ceil(widest.advanceWidth)
        Layout.preferredWidth: Layout.minimumWidth
        Layout.leftMargin: device.showName ? Kirigami.Units.largeSpacing : 0
        // Rows line numbers up on the right; in the panel strip a number stays
        // next to its own icon.
        horizontalAlignment: device.showName ? Text.AlignRight : Text.AlignLeft
        text: device.percent + "%"
        color: device.low ? Kirigami.Theme.negativeTextColor
             : device.charging ? Kirigami.Theme.positiveTextColor
             : Kirigami.Theme.textColor
    }

    TextMetrics {
        id: widest
        font: percentLabel.font
        text: "100%"
    }
}
