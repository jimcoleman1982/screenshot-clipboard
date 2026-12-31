import Foundation
import AppKit
import ImageIO
import UniformTypeIdentifiers
import Darwin

struct Candidate: Equatable {
    let url: URL
    let modified: Date
    let bytes: Int
    let inode: UInt64
}

struct Folder {
    let url: URL
    let prefix: String

    func scan() throws -> [Candidate] {
        let manager = FileManager.default
        let files = try manager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil,
                                                     options: [.skipsHiddenFiles])
        return files.compactMap { file in
            guard file.lastPathComponent.hasPrefix(prefix),
                  file.pathExtension.lowercased() == "png",
                  let meta = try? manager.attributesOfItem(atPath: file.path),
                  meta[.type] as? FileAttributeType == .typeRegular,
                  let modified = meta[.modificationDate] as? Date,
                  let size = meta[.size] as? Int,
                  let inode = meta[.systemFileNumber] as? UInt64 else { return nil }
            return Candidate(url: file, modified: modified, bytes: size, inode: inode)
        }
    }
}

func newest(_ entries: [Candidate]) -> Candidate? {
    entries.max { lhs, rhs in
        if lhs.modified == rhs.modified { return lhs.url.lastPathComponent < rhs.url.lastPathComponent }
        return lhs.modified < rhs.modified
    }
}

// A change to an unrelated file must never put an old image back on the clipboard.
struct Changes {
    private var previous: [URL:Candidate]
    init(_ baseline: [Candidate]) {
        previous = Dictionary(uniqueKeysWithValues: baseline.map { ($0.url,$0) })
    }
    mutating func changed(_ entries: [Candidate]) -> Candidate? {
        let added = entries.filter { previous[$0.url] != $0 }
        previous = Dictionary(uniqueKeysWithValues: entries.map { ($0.url,$0) })
        return newest(added)
    }
}

enum ClipFailure: Error { case unreadable, invalidPNG, clipboard }
func readPNG(_ candidate: Candidate) throws -> Data {
    guard candidate.bytes > 0 && candidate.bytes <= 128 * 1024 * 1024 else { throw ClipFailure.unreadable }
    let fd = open(candidate.url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
    guard fd >= 0 else { throw ClipFailure.unreadable }
    let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? handle.close() }
    var info = stat()
    guard fstat(fd, &info) == 0, info.st_ino == candidate.inode,
          info.st_size == candidate.bytes, (info.st_mode & S_IFMT) == S_IFREG,
          let data = try handle.read(upToCount: candidate.bytes), data.count == candidate.bytes,
          data.suffix(12).elementsEqual([0,0,0,0,73,69,78,68,174,66,96,130]),
          let source = CGImageSourceCreateWithData(data as CFData,nil),
          CGImageSourceGetType(source) as String? == UTType.png.identifier,
          CGImageSourceGetStatus(source) == .statusComplete,
          let properties = CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any],
          let w = properties[kCGImagePropertyPixelWidth] as? Int,
          let h = properties[kCGImagePropertyPixelHeight] as? Int,
          w > 0, h > 0, w <= 80_000_000 / h,
          CGImageSourceCreateImageAtIndex(source,0,nil) != nil else { throw ClipFailure.invalidPNG }
    return data
}

func deliver(_ candidate: Candidate, dryRun: Bool) throws {
    let data = try readPNG(candidate)
    if dryRun {
        print("A matching PNG passed validation. Clipboard unchanged.")
        return
    }
    let item = NSPasteboardItem()
    guard item.setData(data, forType:.png) else { throw ClipFailure.clipboard }
    if let tiff = NSImage(data:data)?.tiffRepresentation { item.setData(tiff, forType:.tiff) }
    let board = NSPasteboard.general
    board.clearContents()
    guard board.writeObjects([item]) else { throw ClipFailure.clipboard }
    print("Copied one screenshot.")
}
