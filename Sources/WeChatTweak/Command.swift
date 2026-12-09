//
//  Command.swift
//
//  Created by Sunny Young.
//

import Foundation

struct Command {
    enum Error: LocalizedError {
        case invalidBinaryPath(String)
        case executing(command: String, status: Int32)

        var errorDescription: String? {
            switch self {
            case let .invalidBinaryPath(path):
                return "Invalid bundle-relative binary path: \(path)"
            case let .executing(command, status):
                return "\(command) exited with status \(status)"
            }
        }
    }

    private static let mainExecutable = "Contents/MacOS/WeChat"

    static func version(app: URL) throws -> String? {
        let data = try Data(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        return (plist as? [String: Any])?["CFBundleVersion"] as? String
    }

    static func patch(app: URL, targets: [Config.Target]) throws -> [URL] {
        let bundle = app.resolvingSymlinksInPath().standardizedFileURL
        let targetsByFile = Dictionary(grouping: targets) { $0.file ?? mainExecutable }
        let binaries = try targetsByFile.keys.sorted().map { path in
            let binary = bundle.appendingPathComponent(path).resolvingSymlinksInPath().standardizedFileURL
            guard !path.hasPrefix("/"),
                  binary.pathComponents.starts(with: bundle.pathComponents),
                  binary.pathComponents.count > bundle.pathComponents.count else {
                throw Error.invalidBinaryPath(path)
            }
            guard FileManager.default.isWritableFile(atPath: binary.path) else {
                throw CocoaError(.fileWriteNoPermission, userInfo: [NSFilePathErrorKey: binary.path])
            }
            return (binary, targetsByFile[path, default: []].flatMap(\.entries))
        }
        for (binary, entries) in binaries {
            try Patcher.patch(binary: binary, entries: entries)
        }
        return binaries.map { $0.0 }
    }

    static func resign(app: URL, modifiedBinaries: [URL]) throws {
        let main = app.appendingPathComponent(mainExecutable).resolvingSymlinksInPath().standardizedFileURL
        let signing = ["--force", "--sign", "-"]
        let flags = signing + ["--preserve-metadata=entitlements"]
        let temporaryDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }
        let entitlements = temporaryDirectory.appendingPathComponent("entitlements.plist")
        let needsAppEntitlements = try prepareAppEntitlements(app: app, output: entitlements)

        try execute("/usr/bin/xattr", arguments: ["-cr", app.path])
        // Deep signing does not discover Mach-O files under Contents/Resources.
        for binary in modifiedBinaries where binary != main {
            try execute("/usr/bin/codesign", arguments: flags + [binary.path])
        }
        try execute("/usr/bin/codesign", arguments: flags + ["--deep", app.path])
        if needsAppEntitlements {
            // Apply the filtered entitlements only to the outer app.
            try execute("/usr/bin/codesign", arguments: signing + ["--entitlements", entitlements.path, app.path])
        }
    }

    private static func prepareAppEntitlements(app: URL, output: URL) throws -> Bool {
        try execute("/usr/bin/codesign", arguments: ["--display", "--entitlements", output.path, "--xml", app.path])
        guard FileManager.default.fileExists(atPath: output.path) else { return false }
        let data = try Data(contentsOf: output)
        guard !data.isEmpty else { return false }
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        guard var entitlements = plist as? [String: Any] else {
            throw CocoaError(.propertyListReadCorrupt)
        }

        // An ad-hoc signature cannot claim the App Store distribution identity.
        let applicationID = entitlements.removeValue(forKey: "com.apple.application-identifier")
        let teamID = entitlements.removeValue(forKey: "com.apple.developer.team-identifier")
        guard applicationID != nil || teamID != nil else { return false }

        let filtered = try PropertyListSerialization.data(fromPropertyList: entitlements, format: .xml, options: 0)
        try filtered.write(to: output)
        return true
    }

    private static func execute(_ command: String, arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: command)
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw Error.executing(command: command, status: process.terminationStatus)
        }
    }
}
