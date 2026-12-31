import Foundation
import Darwin

func fail(_ text: String) -> Never {
    FileHandle.standardError.write(Data((text+"\n").utf8))
    exit(1)
}

let usage = """
Usage: screenshot-clipboard (--once | --watch) [--dry-run] [--folder PATH] [--prefix TEXT]
--once copies the newest matching PNG, including an existing screenshot.
--watch handles newly added or changed files until you press Control-C.
--dry-run checks the image without touching the clipboard.
Defaults: macOS screenshot location or Desktop, prefix Screenshot.
"""
var args = CommandLine.arguments.dropFirst()
var mode = "", prefix = "Screenshot", folderPath: String?
var dryRun = false
while let argument = args.popFirst() {
    switch argument {
    case "--once","--watch":
        guard mode.isEmpty else { fail(usage) }
        mode = argument
    case "--dry-run": dryRun = true
    case "--folder","--prefix":
        guard let value = args.popFirst(), !value.isEmpty, !value.hasPrefix("--") else { fail(usage) }
        if argument == "--folder" { folderPath = value } else { prefix = value }
    case "-h","--help": print(usage); exit(0)
    default: fail(usage)
    }
}
guard !mode.isEmpty else { fail(usage) }
let path = folderPath ?? UserDefaults(suiteName:"com.apple.screencapture")?.string(forKey:"location") ?? "~/Desktop"
let folder = Folder(url:URL(fileURLWithPath:(path as NSString).expandingTildeInPath, isDirectory:true), prefix:prefix)
let initial: [Candidate]
do { initial = try folder.scan() } catch { fail("Can't read that folder. Check its location and permissions.") }
if mode == "--once" {
    guard let file = newest(initial) else { fail("No matching PNG. Check --folder and --prefix.") }
    do { try deliver(file, dryRun:dryRun) } catch { fail("Could not process the latest PNG. Check the file and try again.") }
    exit(0)
}
let descriptor = open(folder.url.path, O_EVTONLY)
guard descriptor >= 0 else { fail("Couldn't open the folder for monitoring.") }
let stream = DispatchSource.makeFileSystemObjectSource(fileDescriptor:descriptor,
    eventMask:[.write,.delete,.rename,.revoke,.extend,.attrib],queue:.main)
var changes = Changes(initial)
var pending: DispatchWorkItem?
var retries = 0
func update() {
    do {
        let entries = try folder.scan()
        var check = changes
        if let file = check.changed(entries) { try deliver(file,dryRun:dryRun) }
        changes = check
        retries = 0
    } catch {
        if retries < 6 {
            retries += 1
            schedule()
        } else {
            if let entries = try? folder.scan() { changes = Changes(entries) }
            retries = 0
            FileHandle.standardError.write(Data("Skipped a file. Verify the PNG and folder permissions.\n".utf8))
        }
    }
}
func schedule() {
    pending?.cancel()
    let item = DispatchWorkItem { update() }
    pending = item
    DispatchQueue.main.asyncAfter(deadline:.now()+0.25,execute:item)
}
stream.setEventHandler {
    if !stream.data.intersection([.delete,.rename,.revoke]).isEmpty { fail("Folder moved or removed. Restart with the new location.") }
    schedule()
}
stream.setCancelHandler { close(descriptor) }
stream.resume()
schedule()
print(dryRun ? "Watching in dry-run mode. Control-C to stop." : "Watching for new screenshots. Control-C to stop.")
RunLoop.main.run()
