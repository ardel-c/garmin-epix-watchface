import Toybox.Application;
import Toybox.WatchUi;
import Toybox.Lang;

//! Main application class for the Pulse watch face.
//! Handles app lifecycle and settings changes.
class PulseWatchFaceApp extends Application.AppBase {

    //! Constructor
    function initialize() {
        AppBase.initialize();
    }

    //! Called when the app starts.
    //! @return The initial view and delegate
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new PulseWatchFaceView(), new PulseWatchFaceDelegate()];
    }

    //! Called when user changes settings in Garmin Connect / Express.
    //! Triggers a UI update to apply new accent color.
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
