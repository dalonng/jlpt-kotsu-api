import Foundation

/// AudioSegment 表示相对于本卷 sources.audio 开头的音频区间。
/// 起止值须为有限数，满足 0 <= StartSeconds < EndSeconds；当前不检查媒体总时长。
struct AudioSegment: Codable, Sendable {
  /// startSeconds 区间开始秒数，必须为非负数。
  var startSeconds: Double

  /// endSeconds 区间结束秒数，必须大于 StartSeconds。
  var endSeconds: Double

  private enum CodingKeys: String, CodingKey {
    case startSeconds = "start_seconds"
    case endSeconds = "end_seconds"
  }
}
