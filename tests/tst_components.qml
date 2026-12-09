// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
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

    Component {
        id: twoRowsComponent
        ColumnLayout {
            width: 300
            DeviceBattery {
                name: "Keychron K2"
                percent: 100
            }
            DeviceBattery {
                name: "Logitech MX Master 3S"
                percent: 5
            }
        }
    }

    // fromUPower

    // One UPower device entry; props mirror org.freedesktop.UPower.Device.
    // UPower types: 2 battery, 5 mouse, 6 keyboard, 19 headphones, 1 power
    // adapter. States: 1 charging, 2 discharging, 4 fully charged.
    function upower(name, props) {
        return { path: "/org/freedesktop/UPower/devices/" + name, props: props };
    }

    function test_from_upower_without_devices_is_empty() {
        compare(Devices.fromUPower([]).length, 0);
    }

    function test_from_upower_maps_upower_fields() {
        const devices = Devices.fromUPower([
            upower("headphones_dev_40_B3", { Model: "AirPods Pro", Type: 19, Percentage: 96.4, State: 2, IsPresent: true, PowerSupply: false }),
        ]);
        compare(devices.length, 1);
        compare(devices[0].name, "AirPods Pro");
        compare(devices[0].type, "Headphone");
        compare(devices[0].percent, 96);
        compare(devices[0].state, "Discharging");
        compare(devices[0].internal, false);
    }

    function test_from_upower_sorts_internal_first_then_by_name() {
        const devices = Devices.fromUPower([
            upower("mouse", { Model: "MX Master 3S", Type: 5, Percentage: 70 }),
            upower("keyboard", { Model: "Keychron K2", Type: 6, Percentage: 100 }),
            upower("BAT0", { Model: "Internal", Type: 2, Percentage: 55, PowerSupply: true }),
        ]);
        compare(devices.map(d => d.name), ["Internal", "Keychron K2", "MX Master 3S"]);
        compare(devices[0].internal, true);
    }

    function test_from_upower_skips_power_adapter_and_empty_bay() {
        const devices = Devices.fromUPower([
            upower("line_power_AC", { Type: 1, Percentage: 0, PowerSupply: true }),
            upower("BAT1", { Model: "Second bay", Type: 2, Percentage: 0, IsPresent: false, PowerSupply: true }),
            upower("mouse", { Model: "Mouse", Type: 5, Percentage: 70 }),
        ]);
        compare(devices.map(d => d.name), ["Mouse"]);
    }

    function test_from_upower_skips_device_without_properties_yet() {
        const devices = Devices.fromUPower([
            upower("mouse", { Model: "Mouse", Type: 5, Percentage: 70 }),
            upower("loading", undefined),
            upower("partial", { Model: "No percentage yet", Type: 6 }),
        ]);
        compare(devices.map(d => d.name), ["Mouse"]);
    }

    function test_from_upower_keeps_zero_percent() {
        const devices = Devices.fromUPower([
            upower("mouse", { Model: "Empty", Type: 5, Percentage: 0 }),
        ]);
        compare(devices.length, 1);
        compare(devices[0].percent, 0);
    }

    // D-Bus hands text and numbers to QML wrapped in objects, and a wrapped
    // empty text is truthy; new String/new Number behave the same way.
    function test_from_upower_name_fallback_data() {
        return [
            { tag: "model", model: new String("AirPods Pro"), vendor: new String("Apple"), expected: "AirPods Pro" },
            { tag: "empty model", model: new String(""), vendor: new String("Logitech"), expected: "Logitech" },
            { tag: "empty model and vendor", model: new String(""), vendor: new String(""), expected: "headphones_dev_40_B3" },
            { tag: "missing", model: undefined, vendor: undefined, expected: "headphones_dev_40_B3" },
        ];
    }
    function test_from_upower_name_fallback(data) {
        const devices = Devices.fromUPower([
            upower("headphones_dev_40_B3", { Model: data.model, Vendor: data.vendor, Type: new Number(19), Percentage: new Number(50) }),
        ]);
        compare(devices[0].name, data.expected);
        compare(devices[0].type, "Headphone");
        compare(devices[0].percent, 50);
    }

    function test_from_upower_unknown_type_and_state() {
        const devices = Devices.fromUPower([
            upower("thing", { Model: "Thing", Type: 99, Percentage: 50, State: 0 }),
        ]);
        compare(devices[0].type, "Unknown");
        compare(devices[0].state, "Unknown");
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

    // A long name (the same mouse can be reported as "MX Master 3S" or
    // "Logitech MX Master 3S") must not push its percentage out of line.
    function test_percent_column_lines_up_across_rows() {
        const rows = createTemporaryObject(twoRowsComponent, this);
        waitForRendering(rows);
        const full = findChild(rows.children[0], "percentLabel");
        const low = findChild(rows.children[1], "percentLabel");
        verify(full.width > 0);
        compare(low.width, full.width);
        compare(low.mapToItem(rows, 0, 0).x, full.mapToItem(rows, 0, 0).x);
    }

    function test_percent_width_does_not_change_with_value() {
        const device = createTemporaryObject(deviceComponent, this, { showName: false, percent: 5 });
        const label = findChild(device, "percentLabel");
        const narrow = label.width;
        device.percent = 100;
        waitForRendering(device);
        compare(label.width, narrow);
    }
}
