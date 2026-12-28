# Android setup notes

The GitHub workflow runs `flutter create . --platforms=android` before building.
For local setup, run the same command once from this folder.

For Android biometric support, ensure `android/app/src/main/AndroidManifest.xml`
contains the USE_BIOMETRIC permission and the MainActivity uses Flutter's default
embedding. The local_auth package documentation may require the following:
`<uses-permission android:name="android.permission.USE_BIOMETRIC" />`
inside the manifest's manifest element.

The app currently relies on system share sheet. Selecting the SMS app sends text only;
selecting a messaging app uses the generated PNG artwork. The operating system's share
sheet decides which target apps are available.