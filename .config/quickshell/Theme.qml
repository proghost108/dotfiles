pragma Singleton

import QtQuick
import Quickshell

Singleton {
    // E-ink monochrome palette matched to wallpaper, Waybar, SwayNC & Fastfetch
    readonly property color inkBg:       "#0a0a0a"
    readonly property color inkSurface:  "#141414"
    readonly property color inkHover:    "#222220"
    readonly property color inkBorder:   "#363632"
    readonly property color inkDivider:  "#252522"
    readonly property color paperFg:     "#eaeae4"
    readonly property color paperMuted:  "#8a8a83"
    readonly property color paperDim:    "#565651"

    // Typography & sculpted pill geometry
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize:      12
    readonly property int barHeight:     34
    readonly property int pillRadius:    17
    readonly property int cardRadius:    8
    readonly property int marginTop:     8
    readonly property int marginSide:    10
    readonly property int gap:           8
}
