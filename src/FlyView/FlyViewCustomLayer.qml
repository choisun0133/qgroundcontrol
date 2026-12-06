import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import QtLocation
import QtPositioning
import QtQuick.Window
import QtQml.Models

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView
import QGroundControl.FlightMap

// To implement a custom overlay copy this code to your own control in your custom code source. Then override the
// FlyViewCustomLayer.qml resource with your own qml. See the custom example and documentation for details.
Item {
    id: _root

    property var parentToolInsets               // These insets tell you what screen real estate is available for positioning the controls in your overlay
    property var totalToolInsets:   _toolInsets // These are the insets for your custom overlay additions
    property var mapControl

    readonly property real _panelMargin: ScreenTools.defaultFontPixelWidth
    // Laptop-size windows: start the big side windows collapsed so they do not cover the instruments
    readonly property bool _smallWindow: width < ScreenTools.defaultFontPixelHeight * 75 || height < ScreenTools.defaultFontPixelHeight * 40

    // AeroResearch floating windows (movable / collapsible, positions saved)
    AeroMessageWindow {
        id:         aeroMessageWindow
        defaultX:   _root.width - panelWidth - _root._panelMargin
        defaultY:   _root._panelMargin
        defaultCollapsed: _root._smallWindow
    }

    // Vibration / EKF window, opened from the toolbar "진동 · EKF" chip; starts under the message window
    AeroHealthPanel {
        defaultX:   _root.width - panelWidth - _root._panelMargin
        defaultY:   aeroMessageWindow.y + aeroMessageWindow.height + _root._panelMargin
    }

    // Proximity (근접 센서) window, toggled from the quick tools (Ctrl+F); starts at the left middle
    AeroProximityPanel {
        defaultX:   _root._panelMargin
        defaultY:   (_root.height - height) / 2
    }

    // Bottom centre, between the video window and the instrument panel (as in the design)
    AeroCameraPanel {
        defaultX:   (_root.width - panelWidth) / 2
        defaultY:   _root.height - height - _root._panelMargin
        // Starts as a small pill; most flights here have no camera / gimbal to drive
        defaultCollapsed: true
    }

    // Shown in the bottom-left corner until a video stream is available
    AeroVideoPanel {
        defaultX:   ScreenTools.defaultFontPixelWidth * 10     // clear of the left tool strip
        defaultY:   _root.height - height - _root._panelMargin
    }

    // GPT window (Ctrl+F → AI 비서); starts at the left, under the tool strip
    AeroAIPanel {
        defaultX:   ScreenTools.defaultFontPixelWidth * 10
        defaultY:   _root._panelMargin
    }

    // Keyboard flight control (mode 2) with on-screen key display; started from the top pill or Ctrl+F
    AeroKeyboardControl { }

    // Payload buttons (hook + winch or gripper), switched on from Ctrl+F; starts next to the tool strip
    AeroPayloadBar {
        defaultX:   ScreenTools.defaultFontPixelWidth * 10
        defaultY:   _root.height * 0.42
    }

    // since this file is a placeholder for the custom layer in a standard build, we will just pass through the parent insets
    QGCToolInsets {
        id:                     _toolInsets
        leftEdgeTopInset:       parentToolInsets.leftEdgeTopInset
        leftEdgeCenterInset:    parentToolInsets.leftEdgeCenterInset
        leftEdgeBottomInset:    parentToolInsets.leftEdgeBottomInset
        rightEdgeTopInset:      parentToolInsets.rightEdgeTopInset
        rightEdgeCenterInset:   parentToolInsets.rightEdgeCenterInset
        rightEdgeBottomInset:   parentToolInsets.rightEdgeBottomInset
        topEdgeLeftInset:       parentToolInsets.topEdgeLeftInset
        topEdgeCenterInset:     parentToolInsets.topEdgeCenterInset
        topEdgeRightInset:      parentToolInsets.topEdgeRightInset
        bottomEdgeLeftInset:    parentToolInsets.bottomEdgeLeftInset
        bottomEdgeCenterInset:  parentToolInsets.bottomEdgeCenterInset
        bottomEdgeRightInset:   parentToolInsets.bottomEdgeRightInset
    }
}
