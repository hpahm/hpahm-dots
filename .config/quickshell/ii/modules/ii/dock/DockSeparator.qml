import qs.modules.common
import qs.modules.common.functions as CF
import QtQuick
import QtQuick.Layouts

Rectangle {
    property string orientation: "horizontal" // "horizontal" or "vertical"

    Layout.topMargin: orientation === "horizontal" ? (Appearance.sizes.elevationMargin + dockRow.padding + Appearance.rounding.normal) : 0
    Layout.bottomMargin: orientation === "horizontal" ? (Appearance.sizes.hyprlandGapsOut + dockRow.padding + Appearance.rounding.normal) : 0
    Layout.leftMargin: orientation === "vertical" ? 8 : 0
    Layout.rightMargin: orientation === "vertical" ? 8 : 0
    Layout.fillHeight: orientation === "vertical"
    Layout.fillWidth: orientation === "horizontal"
    implicitWidth: orientation === "vertical" ? 1 : 0
    implicitHeight: orientation === "horizontal" ? 1 : 0
    color: Qt.rgba(1, 1, 1, 0.18)
    radius: Appearance.rounding.full
}