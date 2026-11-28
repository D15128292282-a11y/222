import Foundation
import Photos
import MediaPlayer

/// 照片 / 视频 / 歌曲数量统计（对应原包 Info.plist 里那两条权限文案）。
/// 二进制里 `MediaCounts` 是 struct，字段为 `songs` / `videos` / `photos`，唯一方法是静态 `load() async`。
struct MediaCounts {
    var songs = 0
    var videos = 0
    var photos = 0

    static func load() async -> MediaCounts {
        var counts = MediaCounts()

        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        if status == .authorized || status == .limited {
            counts.photos = PHAsset.fetchAssets(with: .image, options: nil).count
            counts.videos = PHAsset.fetchAssets(with: .video, options: nil).count
        }

        if MPMediaLibrary.authorizationStatus() == .notDetermined {
            _ = await MPMediaLibrary.requestAuthorization()
        }
        if MPMediaLibrary.authorizationStatus() == .authorized {
            counts.songs = MPMediaQuery.songs().items?.count ?? 0
        }

        return counts
    }
}