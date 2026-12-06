//
//  DYEmaDownloadBridge.h
//  将「无水印保存」接到 DYYY 的下载内核（DYYYManager），实现长按作品→保存。
//
#import <Foundation/Foundation.h>

/// 保存当前正在播放的作品（视频走 DYYY 内核，图集/其他回退到 DAI 媒体保存）
FOUNDATION_EXPORT void DYEmaDownloadCurrentVideo(void);
