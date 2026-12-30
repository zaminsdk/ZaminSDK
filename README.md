# ZaminSDK · apple

[Install 1.4.0](https://docs.zamin.app/get-started?package=apple)

## Storage · 1.4.0

https://docs.zamin.app/storage

Use the app authentication token. Files are private by default. Data is base64, offsets are bytes. Send up to 524288 bytes per part. Use if_match to replace an existing file.

uploadFile, downloadFile, listFiles, fileInfo, createFolder, moveFile, deleteFile, updateFileMetadata, shareFile, revokeFileLink, startUpload, uploadPart, uploadStatus, finishUpload, cancelUpload

## Realtime Database
Watch a page of rows, then pass its resume string as cursor to wait for changes. See https://docs.zamin.app/database#realtime
