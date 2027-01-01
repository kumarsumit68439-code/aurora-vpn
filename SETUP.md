# Setup

Run `flutter create --org com.example --project-name auroravpn .` in a new folder, copy these files over it
(keep `name: aurora_vpn` from this pubspec), then `flutter pub get`. App ID: `com.example.auroravpn`.

## Android (minSdk 21 or higher)
AndroidManifest.xml:

    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <uses-permission android:name="android.permission.QUERY_ALL_PACKAGES"/>
    <application android:usesCleartextTraffic="true" ...>

`BIND_VPN_SERVICE` is a permission on the VPN service, not a uses-permission. The plugins declare their
services; check the merged manifest. Google Play restricts QUERY_ALL_PACKAGES.

android/app/build.gradle(.kts), inside android {}:

    packaging { jniLibs { useLegacyPackaging = true } }

MainActivity.kt (add imports android.content.Intent and id.laskarmedia.openvpn_flutter.OpenVPNFlutterPlugin):

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        OpenVPNFlutterPlugin.connectWhileGranted(requestCode == 24 && resultCode == RESULT_OK)
        super.onActivityResult(requestCode, resultCode, data)
    }

## iOS and macOS
Needs a paid Apple developer account and a real device.
NetworkExtension is an ENTITLEMENT (not an Info.plist key). Add to app and extension targets:

    <key>com.apple.developer.networking.networkextension</key>
    <array><string>packet-tunnel-provider</string></array>
    <key>com.apple.security.application-groups</key>
    <array><string>group.com.example.auroravpn</string></array>

macOS also needs com.apple.security.app-sandbox, network.client and files.user-selected.read-only.

Info.plist, for the HTTP APIs:

    <key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><true/></dict>

REQUIRED: create Packet Tunnel extension targets in Xcode (`VPNExtension` for OpenVPN on iOS,
`WGExtension` for WireGuard) using the Swift code and dependencies in each plugin's README.
They are not included here, and tunnels will not start without them.

## Windows
In windows/runner/runner.exe.manifest request administrator rights:

    <trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges>
      <requestedExecutionLevel level="requireAdministrator" uiAccess="false"/>
    </requestedPrivileges></security></trustInfo>
