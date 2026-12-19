// Enables a keyboard layout for the current user, same as adding it in
// System Settings > Keyboard > Input Sources. Takes effect immediately.
//
// Usage: swift enable-input-source.swift <layout path> <input source id> [--check]
//
// <layout path> is a .keylayout file or a keyboard layout .bundle.
//
// Prints "changed" or "unchanged" (with --check: what would happen without doing it).
import Carbon
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write("usage: \(args[0]) <layout path> <input source id> [--check]\n".data(using: .utf8)!)
    exit(2)
}
let layoutPath = args[1]
let sourceID = args[2]
let checkOnly = args.contains("--check")

func fail(_ message: String) -> Never {
    FileHandle.standardError.write("\(message)\n".data(using: .utf8)!)
    exit(1)
}

func findSource() -> TISInputSource? {
    let filter = [kTISPropertyInputSourceID as String: sourceID] as CFDictionary
    let sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
    return sources?.first
}

func isEnabled(_ source: TISInputSource) -> Bool {
    guard let value = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled) else { return false }
    return CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(value).takeUnretainedValue())
}

var source = findSource()

// A freshly copied layout may not be known to the system yet
if source == nil {
    if checkOnly {
        print("changed")
        exit(0)
    }
    let status = TISRegisterInputSource(URL(fileURLWithPath: layoutPath) as CFURL)
    guard status == noErr else { fail("Registering \(layoutPath) failed: OSStatus \(status)") }
    source = findSource()
}

guard let source else { fail("Input source \(sourceID) not found in \(layoutPath)") }

if isEnabled(source) {
    print("unchanged")
    exit(0)
}

if !checkOnly {
    let status = TISEnableInputSource(source)
    guard status == noErr else { fail("Enabling \(sourceID) failed: OSStatus \(status)") }
}
print("changed")
