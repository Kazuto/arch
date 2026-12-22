// A hyprlock label: white, with its shadow. hyprlock blurs the glyphs with 2 passes of size 3
// and boosts the alpha by 1.2, which measures the same as a Gaussian with a deviation of 6.3px
// and no boost. DropShadow's deviation is (radius + 1) / 3.33.
// Full hinting rounds the advances to whole pixels, like Pango does for hyprlock.

import QtQuick
import Qt5Compat.GraphicalEffects

Text {
    color: "white"
    renderType: Text.NativeRendering
    font.hintingPreference: Font.PreferFullHinting

    layer.enabled: true
    layer.effect: DropShadow {
        radius: 20
        samples: 41
        color: "black"
    }
}
