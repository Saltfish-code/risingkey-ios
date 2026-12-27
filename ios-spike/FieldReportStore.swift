import Foundation

/// 报告存储抽象：App 用磁盘原子写入，离线测试用内存文件系统模拟磁盘满和损坏。
protocol FieldFileSystem: AnyObject {
    func createDirectory(_ path: String)
    func listFiles(_ directory: String) -> [String]
    func read(_ path: String) -> Data?
    func write(_ path: String, data: Data) -> Error?
    func remove(_ path: String)
}

final class DiskFieldFileSystem: FieldFileSystem {
    private let manager = FileManager.default

    func createDirectory(_ path: String) {
        try? manager.createDirectory(atPath: path, withIntermediateDirectories: true)
    }

    func listFiles(_ directory: String) -> [String] {
        (try? manager.contentsOfDirectory(atPath: directory)) ?? []
    }

    func read(_ path: String) -> Data? {
        manager.contents(atPath: path)
    }

    func write(_ path: String, data: Data) -> Error? {
        do {
            try data.write(to: URL(fileURLWithPath: path), options: [.atomic])
            return nil
        } catch {
            return error
        }
    }

    func remove(_ path: String) {
        try? manager.removeItem(atPath: path)
    }
}

final class MemoryFieldFileSystem: FieldFileSystem {
    var files: [String: Data] = [:]
    var directories: Set<String> = []
    var failWrites = false

    func createDirectory(_ path: String) {
        directories.insert(path)
    }

    func listFiles(_ directory: String) -> [String] {
        let prefix = directory.hasSuffix("/") ? directory : directory + "/"
        return files.keys.filter { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) }
    }

    func read(_ path: String) -> Data? {
        files[path]
    }

    func write(_ path: String, data: Data) -> Error? {
        if failWrites {
            return NSError(domain: "RKStore", code: 28, userInfo: nil)
        }
        files[path] = data
        return nil
    }

    func remove(_ path: String) {
        files.removeValue(forKey: path)
    }
}

enum FieldSaveOutcome: Equatable {
    case saved(seq: Int)
    case staleRejected
    case failed(code: Int, domain: String)
}

enum FieldLoadResult: Equatable {
    case empty
    case loaded(FieldRoundReport)
    case restricted(previous: FieldRoundReport?)
}

/// 每轮一个 JSON 文件，串行原子写入；同一轮旧快照（序号更小）不能覆盖新终态。
final class FieldReportStore {
    let directory: String
    let fs: FieldFileSystem
    private(set) var staleWritesRejected = 0
    private var maxSeqByRound: [String: Int] = [:]

    init(directory: String, fs: FieldFileSystem = DiskFieldFileSystem()) {
        self.directory = directory.hasSuffix("/") ? String(directory.dropLast()) : directory
        self.fs = fs
        fs.createDirectory(self.directory)
    }

    static let filePrefix = "round-"

    func fileName(roundIndex: Int, roundId: String) -> String {
        let safe = String(roundId.filter { $0.isLetter || $0.isNumber }.prefix(12))
        return Self.filePrefix + String(format: "%04d", roundIndex) + "-" + safe + ".json"
    }

    func pathFor(_ name: String) -> String {
        directory + "/" + name
    }

    func listReportFiles() -> [(name: String, roundIndex: Int)] {
        let names = fs.listFiles(directory).filter { $0.hasPrefix(Self.filePrefix) && $0.hasSuffix(".json") }
        return names.map { name -> (name: String, roundIndex: Int) in
            let rest = name.dropFirst(Self.filePrefix.count)
            return (name, Int(rest.prefix(4)) ?? 0)
        }.sorted { lhs, rhs in
            if lhs.roundIndex != rhs.roundIndex { return lhs.roundIndex > rhs.roundIndex }
            return lhs.name > rhs.name
        }
    }

    func maxRoundIndex() -> Int {
        listReportFiles().map { $0.roundIndex }.max() ?? 0
    }

    @discardableResult
    func save(_ report: FieldRoundReport) -> FieldSaveOutcome {
        let floor = maxSeqByRound[report.roundId] ?? 0
        if report.saveSeq < floor {
            staleWritesRejected += 1
            return .staleRejected
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(report) else {
            return .failed(code: 1, domain: "STORE")
        }
        let name = fileName(roundIndex: report.roundIndex, roundId: report.roundId)
        if let error = fs.write(pathFor(name), data: data) {
            let ns = error as NSError
            return .failed(code: ns.code, domain: FieldPrivacy.domain(ns.domain))
        }
        maxSeqByRound[report.roundId] = report.saveSeq
        return .saved(seq: report.saveSeq)
    }

    /// 最新文件损坏时继续尝试更早的一份，并明确返回“恢复受限”，不静默丢全部。
    func loadLatest() -> FieldLoadResult {
        let files = listReportFiles()
        guard !files.isEmpty else { return .empty }
        let decoder = JSONDecoder()
        var skipped = 0
        for (index, entry) in files.enumerated() {
            guard let data = fs.read(pathFor(entry.name)),
                  let report = try? decoder.decode(FieldRoundReport.self, from: data),
                  report.roundIndex > 0, !report.roundId.isEmpty, report.saveSeq > 0 else {
                skipped += 1
                continue
            }
            maxSeqByRound[report.roundId] = max(maxSeqByRound[report.roundId] ?? 0, report.saveSeq)
            if index == 0 {
                return .loaded(report)
            }
            return .restricted(previous: report)
        }
        if skipped > 0 {
            return .restricted(previous: nil)
        }
        return .empty
    }

    func clearAll() {
        let names = fs.listFiles(directory).filter { $0.hasPrefix(Self.filePrefix) && $0.hasSuffix(".json") }
        for name in names {
            fs.remove(pathFor(name))
        }
        maxSeqByRound.removeAll()
    }
}
