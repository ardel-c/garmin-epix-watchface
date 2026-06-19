import Toybox.WatchUi;
import Toybox.Complications;
import Toybox.Lang;

//! Delegate for handling watch face interactions.
//! Manages Complications press events for tap-to-launch functionality.
class PulseWatchFaceDelegate extends WatchUi.WatchFaceDelegate {

    //! Constructor
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    //! Called when a complication is tapped on the watch face.
    //! The system handles launching the associated app.
    //! @param complicationId The ID of the tapped complication
    function onPress(clickEvent as ClickEvent) as Lang.Boolean {
        return false; // Let the system handle complication taps
    }
}
