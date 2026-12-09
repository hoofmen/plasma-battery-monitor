// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

.pragma library

// At or below this percentage a device that isn't charging shows as low.
const lowThreshold = 10;

// UPower's device kinds (the "Type" property), by number.
const typeNames = {
    1: "LinePower",
    2: "Battery",
    3: "Ups",
    4: "Monitor",
    5: "Mouse",
    6: "Keyboard",
    8: "Phone",
    9: "MediaPlayer",
    10: "Tablet",
    12: "GamingInput",
    13: "Pen",
    14: "Touchpad",
    17: "Headset",
    18: "Speakers",
    19: "Headphone",
    28: "Bluetooth",
};

// UPower's charge states (the "State" property), by number.
const stateNames = {
    1: "Charging",
    2: "Discharging",
    3: "Empty",
    4: "FullyCharged",
    5: "NoCharge",
    6: "Discharging",
};

const icons = {
    Battery: "computer-laptop",
    Ups: "battery-ups",
    Monitor: "video-display",
    Mouse: "input-mouse",
    Keyboard: "input-keyboard",
    Phone: "smartphone",
    MediaPlayer: "multimedia-player",
    Tablet: "input-tablet",
    GamingInput: "input-gamepad",
    Pen: "input-tablet",
    Touchpad: "input-touchpad",
    Headset: "audio-headset",
    Speakers: "audio-speakers",
    Headphone: "audio-headphones",
    Bluetooth: "network-bluetooth",
};

function iconForType(type) {
    return icons[type] ?? "battery-full-symbolic";
}

// D-Bus text and numbers reach QML wrapped in objects (a wrapped empty text
// is still truthy); booleans arrive as plain booleans.
function text(value) {
    return value === undefined || value === null ? "" : String(value);
}

// Turns UPower devices, given as { path, props } with props holding the
// org.freedesktop.UPower.Device properties, into a sorted list: internal
// batteries first, then peripherals by name. Power adapters, empty battery
// bays and devices that haven't reported a percentage yet are left out.
function fromUPower(entries) {
    const devices = [];
    for (const entry of entries) {
        const p = entry.props;
        if (!p || p.Type === undefined || p.Percentage === undefined) {
            continue;
        }
        const type = typeNames[Number(p.Type)] ?? "Unknown";
        if (type === "LinePower" || p.IsPresent === false) {
            continue;
        }
        devices.push({
            name: text(p.Model) || text(p.Vendor) || entry.path.split("/").pop(),
            type: type,
            percent: Math.round(Number(p.Percentage)),
            state: stateNames[Number(p.State)] ?? "Unknown",
            internal: type === "Battery" && p.PowerSupply === true,
        });
    }
    devices.sort((a, b) => (b.internal - a.internal) || a.name.localeCompare(b.name));
    return devices;
}
