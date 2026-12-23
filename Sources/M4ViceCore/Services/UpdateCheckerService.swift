import Foundation

public struct SemanticVersion: Comparable, Sendable, Equatable {
    public let major: Int
    public let minor: Int
    public let patch: Int

    public init?(_ raw: String) {
        let trimmed = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .drop(while: { $0 == "v" || $0 == "V" })
        // Strip optional pre-release or build metadata (e.g., "1.2.3-beta.1")
        let core = trimmed.split(whereSeparator: { $0 == "-" || $0 == "+" }).first ?? Substring(trimmed)
        let parts = core.split(separator: ".")
        guard !parts.isEmpty, let maj = Int(parts[0]) else { return nil }
        let min = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
        let pat = parts.count > 2 ? (Int(parts[2]) ?? 0) : 0
        self.major = maj
        self.minor = min
        self.patch = pat
    }

    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        return lhs.patch < rhs.patch
    }
}

public enum UpdateStatus: Sendable, Equatable {
    case idle
    case checking
    case upToDate
    case updateAvailable(version: String, url: URL)
    case unavailable(reason: String)

    public var summaryText: String {
        switch self {
        case .idle: "Not checked yet"
        case .checking: "Checking…"
        case .upToDate: "Up to date"
        case .updateAvailable(let version, _): "Update available (\(version))"
        case .unavailable(let reason): "Unavailable (\(reason))"
        }
    }
}

public struct UpdateCheckResult: Sendable, Equatable {
    public let status: UpdateStatus
    public let lastChecked: Date?
    public let usedCachedResult: Bool

    public init(status: UpdateStatus, lastChecked: Date?, usedCachedResult: Bool = false) {
        self.status = status
        self.lastChecked = lastChecked
        self.usedCachedResult = usedCachedResult
    }
}

public enum UpdateCheckerService {
    /// Single easy-to-edit constant for the GitHub Releases API endpoint.
    public static let latestReleaseAPIURL = URL(string: "https://api.github.com/repos/SoloSillicon/M4Vice/releases/latest")!
    public static let userAgent = "M4Vice-macOS"
    public static let acceptHeader = "application/vnd.github+json"
    public static let throttleInterval: TimeInterval = 24 * 60 * 60

    public static let eTagDefaultsKey = "M4Vice.UpdateChecker.ETag.v1"
    public static let lastCheckedDefaultsKey = "M4Vice.UpdateChecker.LastChecked.v1"
    public static let cachedVersionDefaultsKey = "M4Vice.UpdateChecker.CachedVersion.v1"
    public static let cachedURLDefaultsKey = "M4Vice.UpdateChecker.CachedURL.v1"

    public static func lastCheckedDate(defaults: UserDefaults = .standard) -> Date? {
        defaults.object(forKey: lastCheckedDefaultsKey) as? Date
    }

    public static func shouldPerformAutomaticCheck(defaults: UserDefaults = .standard, now: Date = Date()) -> Bool {
        guard let last = lastCheckedDate(defaults: defaults) else { return true }
        return now.timeIntervalSince(last) >= throttleInterval
    }

    private static func cachedStatus(currentVersion: String, defaults: UserDefaults) -> UpdateStatus {
        guard let tag = defaults.string(forKey: cachedVersionDefaultsKey),
              let urlString = defaults.string(forKey: cachedURLDefaultsKey),
              let url = URL(string: urlString),
              isNewer(remoteTag: tag, thanCurrent: currentVersion) else {
            return .upToDate
        }
        return .updateAvailable(version: tag, url: url)
    }

    public static func isNewer(remoteTag: String, thanCurrent currentVersion: String) -> Bool {
        guard let remote = SemanticVersion(remoteTag),
              let current = SemanticVersion(currentVersion) else {
            return false
        }
        return remote > current
    }

    /// Queries GitHub Releases API safely with `ETag`/`If-None-Match` and 24-hour automatic throttling.
    /// Never throws or triggers modal alerts on offline, timeout, 404, or rate-limit responses.
    public static func checkForUpdates(
        currentVersion: String,
        force: Bool = false,
        defaults: UserDefaults = .standard,
        session: URLSession = .shared,
        now: Date = Date(),
        apiURL: URL = latestReleaseAPIURL
    ) async -> UpdateCheckResult {
        if !force && !shouldPerformAutomaticCheck(defaults: defaults, now: now) {
            let status = cachedStatus(currentVersion: currentVersion, defaults: defaults)
            return UpdateCheckResult(status: status, lastChecked: lastCheckedDate(defaults: defaults), usedCachedResult: true)
        }

        var request = URLRequest(url: apiURL, timeoutInterval: 10)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(acceptHeader, forHTTPHeaderField: "Accept")
        if let eTag = defaults.string(forKey: eTagDefaultsKey), !eTag.isEmpty {
            request.setValue(eTag, forHTTPHeaderField: "If-None-Match")
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return UpdateCheckResult(
                    status: .unavailable(reason: "invalid response"),
                    lastChecked: lastCheckedDate(defaults: defaults)
                )
            }

            if http.statusCode == 304 {
                defaults.set(now, forKey: lastCheckedDefaultsKey)
                let status = cachedStatus(currentVersion: currentVersion, defaults: defaults)
                return UpdateCheckResult(status: status, lastChecked: now)
            }

            if http.statusCode == 403 || http.statusCode == 429 {
                return UpdateCheckResult(
                    status: .unavailable(reason: "rate limited"),
                    lastChecked: lastCheckedDate(defaults: defaults)
                )
            }

            if http.statusCode == 404 {
                defaults.set(now, forKey: lastCheckedDefaultsKey)
                return UpdateCheckResult(
                    status: .unavailable(reason: "no published releases"),
                    lastChecked: now
                )
            }

            guard http.statusCode == 200 else {
                return UpdateCheckResult(
                    status: .unavailable(reason: "HTTP \(http.statusCode)"),
                    lastChecked: lastCheckedDate(defaults: defaults)
                )
            }

            if let newETag = http.value(forHTTPHeaderField: "ETag"), !newETag.isEmpty {
                defaults.set(newETag, forKey: eTagDefaultsKey)
            }
            defaults.set(now, forKey: lastCheckedDefaultsKey)

            guard let release = try? JSONDecoder().decode(GitHubReleasePayload.self, from: data),
                  let releaseURL = URL(string: release.htmlURL) else {
                return UpdateCheckResult(status: .unavailable(reason: "unexpected payload"), lastChecked: now)
            }

            defaults.set(release.tagName, forKey: cachedVersionDefaultsKey)
            defaults.set(release.htmlURL, forKey: cachedURLDefaultsKey)

            if isNewer(remoteTag: release.tagName, thanCurrent: currentVersion) {
                return UpdateCheckResult(
                    status: .updateAvailable(version: release.tagName, url: releaseURL),
                    lastChecked: now
                )
            }
            return UpdateCheckResult(status: .upToDate, lastChecked: now)
        } catch {
            return UpdateCheckResult(
                status: .unavailable(reason: "offline or timed out"),
                lastChecked: lastCheckedDate(defaults: defaults)
            )
        }
    }

    private struct GitHubReleasePayload: Decodable {
        let tagName: String
        let htmlURL: String

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case htmlURL = "html_url"
        }
    }
}
