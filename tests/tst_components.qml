// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import "../package/contents/ui"
import "../package/contents/ui/devices.js" as Devices

TestCase {
    name: "Components"
    width: 200
    height: 100
    visible: true
    when: windowShown

    Component {
        id: deviceComponent
        DeviceBattery {
            width: 200
        }
    }

    // fromData

    function test_from_data_without_summary_is_empty() {
        compare(Devices.fromData({}).length, 0);
    }

    function test_from_data_sorts_internal_first_then_by_name() {
        const devices = Devices.fromData({
            Battery: { Sources: ["Battery0", "Battery1", "Battery2"] },
            Battery0: { "Pretty Name": "MX Master 3S", Type: "Mouse", Percent: 70 },
            Battery1: { "Pretty Name": "Keychron K2", Type: "Keyboard", Percent: 100 },
            Battery2: { "Pretty Name": "Internal", Type: "Battery", Percent: 55, "Is Power Supply": true },
        });
        compare(devices.map(d => d.name), ["Internal", "Keychron K2", "MX Master 3S"]);
    }

    function test_from_data_skips_sources_without_percent() {
        const devices = Devices.fromData({
            Battery: { Sources: ["Battery0", "Battery1", "Battery2"] },
            Battery0: { "Pretty Name": "Mouse", Percent: 70 },
            Battery1: { "Pretty Name": "Not reported yet" },
            // Battery2 is listed in the summary but missing from the data.
        });
        compare(devices.map(d => d.name), ["Mouse"]);
    }

    function test_from_data_keeps_zero_percent() {
        const devices = Devices.fromData({
            Battery: { Sources: ["Battery0"] },
            Battery0: { "Pretty Name": "Empty", Percent: 0 },
        });
        compare(devices.length, 1);
        compare(devices[0].percent, 0);
    }

    function test_from_data_name_fallback_data() {
        return [
            { tag: "pretty name", device: { "Pretty Name": "Bose", Product: "QC35" }, expected: "Bose" },
            { tag: "product", device: { Product: "QC35" }, expected: "QC35" },
            { tag: "source", device: {}, expected: "Battery0" },
        ];
    }
    function test_from_data_name_fallback(data) {
        const device = Object.assign({ Percent: 50 }, data.device);
        const devices = Devices.fromData({ Battery: { Sources: ["Battery0"] }, Battery0: device });
        compare(devices[0].name, data.expected);
    }

    function test_from_data_defaults_missing_type_and_state() {
        const devices = Devices.fromData({
            Battery: { Sources: ["Battery0"] },
            Battery0: { Percent: 50 },
        });
        compare(devices[0].type, "Unknown");
        compare(devices[0].state, "Unknown");
        compare(devices[0].internal, false);
    }

    function test_unknown_type_falls_back_to_battery_icon() {
        compare(Devices.iconForType("Unknown"), "battery-full-symbolic");
    }

    // DeviceBattery

    function test_device_shows_icon_name_and_percent() {
        const device = createTemporaryObject(deviceComponent, this, {
            name: "Bose QC 35-2",
            type: "Headphone",
            percent: 80
        });
        compare(findChild(device, "icon").source, "audio-headphones");
        compare(findChild(device, "nameLabel").text, "Bose QC 35-2");
        compare(findChild(device, "percentLabel").text, "80%");
    }

    function test_device_can_hide_name() {
        const device = createTemporaryObject(deviceComponent, this, {
            name: "Bose QC 35-2",
            showName: false
        });
        verify(!findChild(device, "nameLabel").visible);
    }

    function test_device_color_data() {
        return [
            { tag: "below 10%", percent: 5, chargeState: "Discharging", color: "negative" },
            { tag: "at 10%", percent: 10, chargeState: "Discharging", color: "negative" },
            { tag: "above 10%", percent: 11, chargeState: "Discharging", color: "normal" },
            { tag: "full", percent: 100, chargeState: "FullyCharged", color: "normal" },
            { tag: "charging while low", percent: 5, chargeState: "Charging", color: "positive" },
        ];
    }
    function test_device_color(data) {
        const device = createTemporaryObject(deviceComponent, this, {
            percent: data.percent,
            chargeState: data.chargeState
        });
        const theme = device.Kirigami.Theme;
        // The three colors must differ, or this test could not tell them apart.
        verify(!Qt.colorEqual(theme.negativeTextColor, theme.textColor));
        verify(!Qt.colorEqual(theme.positiveTextColor, theme.textColor));
        const expected = { negative: theme.negativeTextColor, positive: theme.positiveTextColor, normal: theme.textColor }[data.color];
        verify(Qt.colorEqual(findChild(device, "percentLabel").color, expected));
        verify(Qt.colorEqual(findChild(device, "icon").color, expected));
    }
}
