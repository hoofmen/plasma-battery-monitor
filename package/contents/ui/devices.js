// SPDX-FileCopyrightText: 2026 Osman H. Romero
// SPDX-License-Identifier: GPL-2.0-or-later

.pragma library

// At or below this percentage a device that isn't charging shows as low.
const lowThreshold = 10;

// Device types reported by Plasma's "powermanagement" data engine.
const icons = {
    Battery: "computer-laptop",
    Ups: "battery-ups",
    Monitor: "video-display",
    Mouse: "input-mouse",
    Keyboard: "input-keyboard",
    Touchpad: "input-touchpad",
    Tablet: "input-tablet",
    Phone: "smartphone",
    GamingInput: "input-gamepad",
    Headset: "audio-headset",
    Headphone: "audio-headphones",
    Bluetooth: "network-bluetooth",
};

function iconForType(type) {
    return icons[type] ?? "battery-full-symbolic";
}

// Turns the engine's sources into a sorted list of devices: internal
// batteries first, then peripherals by name. A source is a device when it
// has both a type and a percentage; that leaves out the "Battery" summary,
// whose own list of devices can miss ones that reconnected after the
// engine started.
function fromData(sources, data) {
    const devices = [];
    for (const source of sources) {
        const d = data[source];
        if (!d || d["Type"] === undefined || d["Percent"] === undefined) {
            continue;
        }
        devices.push({
            name: d["Pretty Name"] || d["Product"] || source,
            type: d["Type"],
            percent: d["Percent"],
            state: d["State"] || "Unknown",
            internal: d["Is Power Supply"] === true,
        });
    }
    devices.sort((a, b) => (b.internal - a.internal) || a.name.localeCompare(b.name));
    return devices;
}
