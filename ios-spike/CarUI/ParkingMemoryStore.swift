import Foundation
import SwiftUI
import UIKit

struct ParkingMemory: Codable, Equatable {
    var note: String = ""
    var photoFile: String? = nil
    var updatedAt: Date = Date()
}

@MainActor
final class ParkingMemoryStore: ObservableObject {
    static let shared = ParkingMemoryStore()

    @Published private(set) var entries: [String: ParkingMemory] = [:]

    private let fm = FileManager.default
    private let maxEntries = 20
    private let maxNoteLength = 80

    private var baseDir: URL? {
        fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    }

    private var storeURL: URL? {
        baseDir?.appendingPathComponent("R7ParkingMemory.json", isDirectory: false)
    }

    private var photosDir: URL? {
        baseDir?.appendingPathComponent("R7ParkingPhotos", isDirectory: true)
    }

    init() {
        ensurePhotosDir()
        load()
    }

    // MARK: - Public

    func memory(lat: Double, lng: Double) -> ParkingMemory? {
        entries[key(lat: lat, lng: lng)]
    }

    func setNote(_ note: String, lat: Double, lng: Double) {
        let k = key(lat: lat, lng: lng)
        var trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count > maxNoteLength {
            trimmed = String(trimmed.prefix(maxNoteLength))
        }
        var entry = entries[k] ?? ParkingMemory()
        entry.note = trimmed
        entry.updatedAt = Date()
        if entry.note.isEmpty && (entry.photoFile == nil || entry.photoFile?.isEmpty == true) {
            if let old = entries[k] {
                deletePhotoFile(named: old.photoFile)
            }
            entries.removeValue(forKey: k)
        } else {
            entries[k] = entry
        }
        pruneIfNeeded()
        save()
    }

    func savePhoto(data: Data, lat: Double, lng: Double) -> Bool {
        guard let image = UIImage(data: data) else { return false }
        guard let jpeg = compress(image: image, maxDimension: 1600, quality: 0.7) else { return false }
        ensurePhotosDir()
        guard let dir = photosDir else { return false }

        let fileName = UUID().uuidString + ".jpg"
        let fileURL = dir.appendingPathComponent(fileName, isDirectory: false)
        do {
            try jpeg.write(to: fileURL, options: .atomic)
            excludeFromBackup(url: fileURL)
        } catch {
            return false
        }

        let k = key(lat: lat, lng: lng)
        var entry = entries[k] ?? ParkingMemory()
        let oldFile = entry.photoFile
        entry.photoFile = fileName
        entry.updatedAt = Date()
        entries[k] = entry

        if let oldFile, oldFile != fileName {
            deletePhotoFile(named: oldFile)
        }

        pruneIfNeeded()
        save()
        return true
    }

    func removePhoto(lat: Double, lng: Double) {
        let k = key(lat: lat, lng: lng)
        guard var entry = entries[k] else { return }
        deletePhotoFile(named: entry.photoFile)
        entry.photoFile = nil
        entry.updatedAt = Date()
        if entry.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            entries.removeValue(forKey: k)
        } else {
            entries[k] = entry
        }
        save()
    }

    func photoImage(for memory: ParkingMemory) -> UIImage? {
        guard let url = photoURL(for: memory) else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func photoURL(for memory: ParkingMemory) -> URL? {
        guard let name = memory.photoFile, !name.isEmpty, let dir = photosDir else { return nil }
        return dir.appendingPathComponent(name, isDirectory: false)
    }

    // MARK: - Private

    private func key(lat: Double, lng: Double) -> String {
        String(format: "%.5f,%.5f", lat, lng)
    }

    private func ensurePhotosDir() {
        guard let dir = photosDir else { return }
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        excludeFromBackup(url: dir)
    }

    private func load() {
        guard let url = storeURL else {
            entries = [:]
            return
        }
        guard let data = try? Data(contentsOf: url) else {
            entries = [:]
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([String: ParkingMemory].self, from: data) {
            entries = decoded
        } else {
            // Fallback for default date encoding
            let fallback = JSONDecoder()
            if let decoded = try? fallback.decode([String: ParkingMemory].self, from: data) {
                entries = decoded
            } else {
                entries = [:]
            }
        }
    }

    private func save() {
        guard let url = storeURL else { return }
        ensureBaseDir()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(entries) else { return }
        do {
            try data.write(to: url, options: .atomic)
            excludeFromBackup(url: url)
        } catch {
            // silent
        }
    }

    private func ensureBaseDir() {
        guard let dir = baseDir else { return }
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        excludeFromBackup(url: dir)
    }

    private func pruneIfNeeded() {
        guard entries.count > maxEntries else { return }
        let sorted = entries.sorted { lhs, rhs in
            if lhs.value.updatedAt != rhs.value.updatedAt {
                return lhs.value.updatedAt > rhs.value.updatedAt
            }
            return lhs.key < rhs.key
        }
        let keep = Set(sorted.prefix(maxEntries).map { $0.key })
        let toRemove = entries.keys.filter { !keep.contains($0) }
        for k in toRemove {
            if let entry = entries[k] {
                deletePhotoFile(named: entry.photoFile)
            }
            entries.removeValue(forKey: k)
        }
    }

    private func deletePhotoFile(named name: String?) {
        guard let name, !name.isEmpty, let dir = photosDir else { return }
        let url = dir.appendingPathComponent(name, isDirectory: false)
        try? fm.removeItem(at: url)
    }

    private func excludeFromBackup(url: URL) {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var mutableURL = url
        try? mutableURL.setResourceValues(values)
    }

    private func compress(image: UIImage, maxDimension: CGFloat, quality: CGFloat) -> Data? {
        let scaled = resize(image: image, maxDimension: maxDimension)
        return scaled.jpegData(compressionQuality: quality)
    }

    private func resize(image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
