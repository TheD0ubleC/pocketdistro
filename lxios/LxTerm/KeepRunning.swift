import BackgroundTasks
import UIKit

/// iOS 26: a command still working when Pocket Distro leaves the screen (an install, a
/// download, a build, Claude Code at work) keeps running in the background as a continued
/// processing task, with its progress in the system's Live Activity, until it ends or the
/// person stops it there. Earlier iOS versions pause the app as before (Awake keeps the
/// screen on instead). Settings › Keep commands running in the background.
///
/// Only interpreter tabs: the accelerated engine runs in WebKit's own process, which iOS
/// suspends regardless. A program counts as working when it printed something in the last
/// seconds or is a known long task (apt, dnf, curl…), so an idle vim or a REPL waiting for
/// input does not start a task that never ends.
@MainActor
final class KeepRunning {
    static let shared = KeepRunning()
    static let prefix = "com.heyobi.lxterm.continue."        // (Info.plist: com.heyobi.lxterm.continue.*)
    private static let longTasks: Set<String> = [
        "apt", "apt-get", "aptitude", "dpkg", "dnf", "dnf-3", "dnf5", "yum", "microdnf", "rpm", "pacman", "zypper", "apk",
        "pip", "pip3", "npm", "npx", "pnpm", "yarn", "make", "cmake", "ninja", "cargo", "rustc", "go", "gcc", "g++", "cc1",
        "clang", "ld", "curl", "wget", "git", "tar", "unzip", "xz", "gzip", "zstd", "rsync", "scp", "dd"]

    private var task: AnyObject?                                  // the running BGContinuedProcessingTask
    private var timer: Timer?
    private var ids: [String] = []
    private var names = ""
    private var started = Date()
    private var ticks = 0
    private weak var store: Store?

    static var available: Bool { if #available(iOS 26.0, *) { return true } else { return false } }
    var enabled: Bool { UserDefaults.standard.object(forKey: "keepRunning") as? Bool ?? true }

    /// The tabs whose command is working now.
    private func working(_ s: Store) -> [Session] {
        s.sessions.filter { $0.runningProgram && ($0.secondsSinceOutput < 10 || KeepRunning.longTasks.contains($0.program)) }
    }

    /// The app is leaving the screen (scene active → inactive, still in the foreground, where
    /// a request may be submitted).
    func leaving(_ s: Store) {
        guard #available(iOS 26.0, *), enabled, task == nil else { return }
        let busy = working(s)
        guard !busy.isEmpty else { return }
        store = s
        ids = busy.map(\.id)
        names = busy.map(\.title).joined(separator: ", ")
        let id = KeepRunning.prefix + UUID().uuidString
        // One handler per identifier, registered right before the request: iOS blocks a single
        // handler for the wildcard (Apple's developer forums, 2025).
        let ok = BGTaskScheduler.shared.register(forTaskWithIdentifier: id, using: .main) { t in
            guard let t = t as? BGContinuedProcessingTask else { t.setTaskCompleted(success: false); return }
            MainActor.assumeIsolated { KeepRunning.shared.run(t) }
        }
        guard ok else { return }
        let req = BGContinuedProcessingTaskRequest(identifier: id, title: String(localized: "Running in Pocket Distro"), subtitle: names)
        req.strategy = .fail                                      // (now or not at all: it is about this moment)
        do { try BGTaskScheduler.shared.submit(req) } catch {}
    }

    /// Back on screen: the Live Activity is no longer needed.
    func back() { finish(success: true) }

    @available(iOS 26.0, *)
    private func run(_ t: BGContinuedProcessingTask) {
        if UIApplication.shared.applicationState == .active { t.setTaskCompleted(success: true); return }   // (already back)
        task = t
        started = Date()
        t.progress.totalUnitCount = 10_000
        t.progress.completedUnitCount = 0
        t.expirationHandler = { Task { @MainActor in KeepRunning.shared.finish(success: false) } }
        ticks = 0
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            MainActor.assumeIsolated { KeepRunning.shared.tick() }
        }
    }

    private func tick() {
        guard #available(iOS 26.0, *), let t = task as? BGContinuedProcessingTask else { return }
        let left = store?.sessions.filter { ids.contains($0.id) && $0.runningProgram } ?? []
        if left.isEmpty { finish(success: true); return }
        // How far a shell command is, nobody knows: the bar creeps on (a unit at least every
        // tick), because iOS ends first the tasks that show no progress.
        let p = t.progress
        if p.completedUnitCount >= p.totalUnitCount - 1 { p.totalUnitCount += 10_000 }
        p.completedUnitCount += max(1, (p.totalUnitCount - 1 - p.completedUnitCount) / 200)
        ticks += 1
        if ticks % 5 == 1 {
            let s = Int(Date().timeIntervalSince(started))
            t.updateTitle(String(localized: "Running in Pocket Distro"),
                          subtitle: left.map(\.title).joined(separator: ", ") + String(format: " · %d:%02d", s / 60, s % 60))
        }
    }

    private func finish(success: Bool) {
        timer?.invalidate()
        timer = nil
        if #available(iOS 26.0, *), let t = task as? BGContinuedProcessingTask {
            if success { t.progress.completedUnitCount = t.progress.totalUnitCount }
            t.setTaskCompleted(success: success)
        }
        task = nil
    }
}
