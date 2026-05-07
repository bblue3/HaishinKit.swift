import Foundation
import libdatachannel
import os.log

/// Bridges libdatachannel's stderr-bound logs into Apple unified logging.
/// Without this, libdatachannel logs are invisible when the host app is
/// launched via `open` (e.g. our run-studio.sh script). Set as the second
/// argument to `rtcInitLogger`.
private let osLogBridge: rtcLogCallbackFunc = { level, message in
    guard let message else { return }
    let str = String(cString: message)
    let log = OSLog(subsystem: "com.bbcdev.streamsuite.studio", category: "libdatachannel")
    let type: OSLogType
    switch level {
    case RTC_LOG_FATAL, RTC_LOG_ERROR: type = .error
    case RTC_LOG_WARNING:               type = .default
    case RTC_LOG_INFO, RTC_LOG_DEBUG:   type = .info
    default:                            type = .debug
    }
    os_log("%{public}s", log: log, type: type, str)
}

/// An actor for writing interpolated string messages to `libdatachannel` logging system.
public actor RTCLogger {
    /// Defines the logging severity levels supported by `libdatachannel`.
    public enum Level {
        /// No logs will be emitted.
        case none
        /// Fatal errors.
        case fatal
        /// Recoverable errors.
        case error
        /// Potential issues that should be noted.
        case warning
        /// General informational messages.
        case info
        /// Debug messages for development and troubleshooting.
        case debug
        /// Verbose messages for detailed tracing.
        case verbose

        var cValue: rtcLogLevel {
            switch self {
            case .none:
                return RTC_LOG_NONE
            case .fatal:
                return RTC_LOG_FATAL
            case .error:
                return RTC_LOG_ERROR
            case .warning:
                return RTC_LOG_WARNING
            case .info:
                return RTC_LOG_INFO
            case .debug:
                return RTC_LOG_DEBUG
            case .verbose:
                return RTC_LOG_VERBOSE
            }
        }
    }

    /// The singleton logger instance.
    public static let shared = RTCLogger()

    /// The current logging level.
    public private(set) var level: Level = .none

    /// Sets the current logging level.
    public func setLevel(_ level: Level) {
        rtcInitLogger(level.cValue, osLogBridge)
    }
}
