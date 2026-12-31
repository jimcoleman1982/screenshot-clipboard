import Foundation

let files = FileManager.default
let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try files.createDirectory(at:root,withIntermediateDirectories:true)
defer { try? files.removeItem(at:root) }
let folder = Folder(url:root,prefix:"Screenshot")
let old = root.appendingPathComponent("Screenshot 01.png")
let current = root.appendingPathComponent("Screenshot 02.png")
let bad = root.appendingPathComponent("Screenshot 03.png")
let payload = Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")!
try payload.write(to:old)
try payload.write(to:root.appendingPathComponent("Other.png"))
try payload.write(to:root.appendingPathComponent("Screenshot 02.jpg"))
try files.createSymbolicLink(at:root.appendingPathComponent("Screenshot link.png"),withDestinationURL:old)
let baseline = try folder.scan()
precondition(baseline.count == 1)
var tracker = Changes(baseline)
precondition(tracker.changed(baseline) == nil)
try payload.write(to:current)
let next = try folder.scan()
let selected = tracker.changed(next)!
precondition(selected.url.lastPathComponent == current.lastPathComponent)
try deliver(selected,dryRun:true)
precondition(tracker.changed(next) == nil)
try files.removeItem(at:current)
let after = try folder.scan()
precondition(tracker.changed(after) == nil)
try Data("invalid PNG".utf8).write(to:bad)
let invalid = try folder.scan().first { $0.url.lastPathComponent == bad.lastPathComponent }!
do { _ = try readPNG(invalid); fatalError("Invalid image accepted") } catch {}
precondition(files.fileExists(atPath:old.path))
print("Tests passed with a disposable folder. No clipboard access.")
