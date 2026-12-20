import Foundation
import Network

enum CellularAccess {
    static func usesCellular() async -> Bool {
        await withCheckedContinuation { continuation in
            let monitor = NWPathMonitor()
            let once = OnceFlag()
            monitor.pathUpdateHandler = { path in
                guard once.claim() else { return }
                monitor.cancel()
                let cellular = path.status == .satisfied && (path.usesInterfaceType(.cellular) || path.isExpensive)
                continuation.resume(returning: cellular)
            }
            monitor.start(queue: DispatchQueue(label: "gtl.cellular"))
        }
    }
}

private final class OnceFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if done { return false }
        done = true
        return true
    }
}

enum DownloadResponse {
    static func accept(statusCode: Int) -> Bool { (200...299).contains(statusCode) }

    static var failureMessage: String { L10n.text("The download failed.", "A letöltés nem sikerült.") }
}

@MainActor
enum DownloadEvents {
    static var completion: (() -> Void)?

    static func finish() {
        let handler = completion
        completion = nil
        handler?()
    }
}

@MainActor
final class MapDownloader: NSObject, URLSessionDownloadDelegate {
    var onProgress: ((String, Double) -> Void)?
    var onFinished: ((String, URL) -> Void)?
    var onFailed: ((String, String) -> Void)?
    private let budgets = DownloadBudgets()
    private var session: URLSession?

    override init() {
        super.init()
        let config = URLSessionConfiguration.background(withIdentifier: "com.lkovari.mobile.apps.gtl.maps")
        config.sessionSendsLaunchEvents = true
        config.waitsForConnectivity = true
        config.isDiscretionary = false
        config.allowsCellularAccess = true
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        self.session = session
        session.getAllTasks { _ in }
    }

    func start(_ url: URL, id: String, byteBudget: Int64) {
        guard let session else { return }
        budgets.set(id, budget: byteBudget)
        let task = session.downloadTask(with: url)
        task.taskDescription = id
        task.resume()
    }

    func cancel(_ id: String) {
        session?.getAllTasks { tasks in
            for task in tasks where task.taskDescription == id { task.cancel() }
        }
    }

    nonisolated static func freeSpace() -> Int64? {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
    }

    nonisolated func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        guard let id = downloadTask.taskDescription else { return }
        let cap = id == OsmCatalog.tuhuId ? DownloadBudget.maxTuhuDownloadBytes : DownloadBudget.maxOsmBytes
        let budget = budgets.budget(id) ?? cap
        let free = MapDownloader.freeSpace()
        if totalBytesWritten > cap {
            downloadTask.cancel()
            return
        }
        if totalBytesWritten > budget || (free.map { $0 < DownloadBudget.reserveBytes } ?? false) {
            budgets.markSpaceStop(id)
            downloadTask.cancel()
            return
        }
        let fraction = totalBytesExpectedToWrite > 0 ? Double(totalBytesWritten) / Double(totalBytesExpectedToWrite) : 0
        Task { @MainActor in self.onProgress?(id, fraction) }
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let id = downloadTask.taskDescription else { return }
        guard let http = downloadTask.response as? HTTPURLResponse, DownloadResponse.accept(statusCode: http.statusCode) else {
            let code = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? 0
            let message = code == 0
                ? DownloadFailure.downloadFailed.message
                : DownloadClassification.outcome(statusCode: code, contentLength: 1).failureMessage
            Task { @MainActor in self.onFailed?(id, message) }
            return
        }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("\(id)-\(UUID().uuidString)")
        do {
            if FileManager.default.fileExists(atPath: temp.path) {
                try FileManager.default.removeItem(at: temp)
            }
            try FileManager.default.moveItem(at: location, to: temp)
            Task { @MainActor in self.onFinished?(id, temp) }
        } catch {
            Task { @MainActor in self.onFailed?(id, DownloadFailure.downloadFailed.message) }
        }
    }

    nonisolated func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        Task { @MainActor in
            DownloadEvents.finish()
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let id = task.taskDescription else { return }
        if budgets.takeSpaceStop(id) {
            let message = DownloadFailure.notEnoughSpace.message
            Task { @MainActor in self.onFailed?(id, message) }
            return
        }
        guard let error else { return }
        if MapFileImport.pickerCancelled(error) { return }
        if error.localizedDescription.localizedCaseInsensitiveContains("cancel") { return }
        let message: String
        if let urlError = error as? URLError {
            message = DownloadClassification.outcome(errorCode: urlError.code.rawValue, certificate: .unknown).failureMessage
        } else {
            message = DownloadFailure.downloadFailed.message
        }
        Task { @MainActor in self.onFailed?(id, message) }
    }
}

private final class DownloadBudgets: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Int64] = [:]
    private var spaceStops: Set<String> = []

    func set(_ id: String, budget: Int64) {
        lock.lock()
        values[id] = budget
        spaceStops.remove(id)
        lock.unlock()
    }

    func budget(_ id: String) -> Int64? {
        lock.lock()
        defer { lock.unlock() }
        return values[id]
    }

    func markSpaceStop(_ id: String) {
        lock.lock()
        spaceStops.insert(id)
        lock.unlock()
    }

    func takeSpaceStop(_ id: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        let stopped = spaceStops.contains(id)
        spaceStops.remove(id)
        return stopped
    }
}
