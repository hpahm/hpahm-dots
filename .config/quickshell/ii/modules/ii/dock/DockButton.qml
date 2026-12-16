import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: root
    Layout.fillHeight: true
    buttonRadius: Appearance.rounding.large
    rippleEnabled: false

    background: Rectangle {
        color: "transparent"
    }
}
