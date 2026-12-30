# ZaminSDK

Client SDKs for Zamin Authentication, Database, Zamin ID and the in-app notification inbox.

[O‘zbekcha](https://docs.zamin.app/sdk?lang=uz) · [English](https://docs.zamin.app/sdk?lang=en) · [Русский](https://docs.zamin.app/sdk?lang=ru)

## Apple

Add this repository in Xcode under File → Add Package Dependencies. Select ZaminSDK. Requires iOS 15 or macOS 12 and Swift 5.9 or later.

```swift
import ZaminSDK
let app = Zamin(appId: "YOUR_PUBLIC_APP_ID")
let session = try await app.signIn(email: email, password: password)
```

## Other platforms

Download the source archives from the release or select a platform in the [installation guide](https://docs.zamin.app/sdk). For Flutter use `flutter pub add zaminsdk` and import `package:zaminsdk/zaminsdk.dart`.

Create an app in [Zamin Console](https://console.zamin.app). Use the public App ID. Never put a secret key in your application. Enable email sign-in and grant access only to the necessary table fields. Zamin ID and email sessions are independent. Background notifications require separate platform integration.

Licensed under Apache-2.0.

## Native APNs on iOS

Add ZaminService-Info.plist from the Push integration to the app target. Enable Push Notifications in Signing & Capabilities. Use @UIApplicationDelegateAdaptor(ZaminPushDelegate.self) in SwiftUI or forward APNs callbacks to ZaminPush from the existing delegate. Call ZaminPush.enable { device, error in } on user action and try await ZaminPush.disable() before logout. Remove any standalone ZaminPush.swift first.

https://docs.zamin.app/push?lang=en&track=mobile&code=swift

## Storage · 1.3.0

https://docs.zamin.app/storage

Use the app authentication token. Files are private by default. Data is base64, offsets are bytes. Send up to 524288 bytes per part. Use if_match to replace an existing file.

uploadFile, downloadFile, listFiles, fileInfo, createFolder, moveFile, deleteFile, updateFileMetadata, shareFile, revokeFileLink, startUpload, uploadPart, uploadStatus, finishUpload, cancelUpload
