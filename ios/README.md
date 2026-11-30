# deadset for iPhone

The app bundles the workout tracker for offline use. Selecting 60s, 90s or 120s starts an ActivityKit rest timer on the Lock Screen and in the Dynamic Island on supported iPhones. Each new selection replaces the previous countdown. Tapping the activity opens Train.

## Run on your iPhone

1. Download or clone the whole repository from this branch on a Mac with a version of Xcode that supports your iPhone’s iOS version. For iOS 27, use Xcode 27 or later. Keep the root `index.html` next to the `ios` directory.
2. Open `ios/Deadset.xcodeproj`. Select the blue **Deadset** project. Under **Signing & Capabilities**, enable automatic signing and select your team for both **Deadset** and **DeadsetRest**. If Xcode reports a bundle identifier conflict, choose a unique app identifier and give the extension the same identifier with `.rest` appended.
3. Connect an iPhone running iOS 17 or later. Choose it as the run destination for **Deadset**, enable Developer Mode if prompted, and press **Run**.
4. Open **Train**, tap **90s**, allow Live Activities if prompted, and lock the phone. Wake the Lock Screen to see the remaining time. Tap the countdown to return to Train. Try another duration, and finish the workout to dismiss the activity.

The Lock Screen countdown uses the timer’s end time, including while the app is suspended. At expiry a completed card can remain until the app runs again or you dismiss it. If Live Activities are disabled, the workout screen still counts down.

## Move your training history

The website and iPhone app each have their own storage. Open **Progress → Backup & restore → Export backup** in the web app and save the JSON file. Then open **Progress → Import backup** in the iPhone app and choose that file. Import replaces the destination’s tracker data, so export a copy first if both already contain workouts.
