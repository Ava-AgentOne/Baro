// Baro's release helper (Phase 5): the release key, its signatures, and latest.json.
// From the Baro folder: swift Scripts/release-tool.swift <command>. release.sh uses it.
//
//   create-key       make the release key and keep it in this Mac's Keychain (an item called
//                    "Baro release key"); prints its public half, which goes into
//                    Resources/Info.plist as BaroUpdatePublicKey. Refuses if one exists.
//   public-key       print the public half of the key in the Keychain
//   backup-key       put the key on the clipboard, to paste into a password manager
//   restore-key      store a key from the clipboard in this Mac's Keychain (a new Mac)
//   feed --version V --zip Z --url U --notes N --minimum-macos M --out O
//                    sign the zip, check the signature against the app's public key, and
//                    write latest.json (notes: a file whose "- " lines are what's new)
//
// The private key is never printed and never written to a file: it stays in the Keychain, and
// is on the clipboard only during backup-key and restore-key. Tests use `--key-file <path>`
// with a throwaway key instead of the Keychain.

import AppKit
import CryptoKit
import Foundation
import Security

let service = "Baro release key"
let account = "release"

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("release-tool: \(message)\n".utf8))
    exit(1)
}

var arguments = Array(CommandLine.arguments.dropFirst())
let command = arguments.isEmpty ? "" : arguments.removeFirst()

func option(_ name: String) -> String? {
    guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
    return arguments[index + 1]
}

func required(_ name: String) -> String {
    guard let value = option(name) else { fail("\(command) needs \(name)") }
    return value
}

// MARK: The key

func keychainKey() -> Curve25519.Signing.PrivateKey? {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
        kSecAttrAccount as String: account,
        kSecReturnData as String: true,
        kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var result: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &result)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let data = result as? Data else { fail("the Keychain said \(status)") }
    return privateKey(fromBase64: String(decoding: data, as: UTF8.self))
}

func storeInKeychain(_ key: Curve25519.Signing.PrivateKey) {
    let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
        kSecAttrAccount as String: account,
        kSecAttrLabel as String: service,
        kSecAttrComment as String: "Signs Baro's updates (Scripts/release-tool.swift). Keep a copy in a password manager.",
        kSecValueData as String: Data(key.rawRepresentation.base64EncodedString().utf8),
    ]
    let status = SecItemAdd(item as CFDictionary, nil)
    guard status == errSecSuccess else { fail("the Keychain didn't take the key (\(status))") }
}

func privateKey(fromBase64 text: String) -> Curve25519.Signing.PrivateKey {
    guard let data = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)),
          let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: data) else {
        fail("that isn't a Baro release key")
    }
    return key
}

/// The key to sign with: the Keychain's, or a test key file.
func signingKey() -> Curve25519.Signing.PrivateKey {
    if let path = option("--key-file") {
        guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { fail("can't read \(path)") }
        return privateKey(fromBase64: text)
    }
    guard let key = keychainKey() else {
        fail("there is no release key in this Mac's Keychain (create-key, or restore-key on a new Mac)")
    }
    return key
}

/// The public key Baro carries (Resources/Info.plist), or the one given with --public-key.
func appPublicKey() -> String? {
    if let given = option("--public-key") { return given }
    let info = NSDictionary(contentsOfFile: "Resources/Info.plist")
    return info?["BaroUpdatePublicKey"] as? String
}

func publicText(_ key: Curve25519.Signing.PrivateKey) -> String {
    key.publicKey.rawRepresentation.base64EncodedString()
}

// MARK: Commands

switch command {
case "create-key":
    let key = Curve25519.Signing.PrivateKey()
    if let path = option("--key-file") {
        guard !FileManager.default.fileExists(atPath: path) else { fail("\(path) exists already") }
        FileManager.default.createFile(atPath: path, contents: Data(key.rawRepresentation.base64EncodedString().utf8),
                                       attributes: [.posixPermissions: 0o600])
    } else {
        if keychainKey() != nil { fail("this Mac's Keychain has a release key already; nothing changed") }
        storeInKeychain(key)
    }
    print(publicText(key))

case "public-key":
    print(publicText(signingKey()))

case "backup-key":
    let key = signingKey()
    let board = NSPasteboard.general
    board.clearContents()
    board.setString(key.rawRepresentation.base64EncodedString(), forType: .string)
    // Asks clipboard managers not to keep a copy.
    board.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
    print("The release key is on the clipboard. Paste it into your password manager now, then copy something else.")

case "restore-key":
    guard let text = NSPasteboard.general.string(forType: .string) else { fail("the clipboard holds no text") }
    let key = privateKey(fromBase64: text)
    if keychainKey() != nil { fail("this Mac's Keychain has a release key already; nothing changed") }
    if let expected = appPublicKey(), expected != publicText(key) {
        fail("that key doesn't match the public key in Resources/Info.plist; nothing changed")
    }
    storeInKeychain(key)
    NSPasteboard.general.clearContents()
    print("Stored the release key in this Mac's Keychain (and cleared the clipboard).")

case "feed":
    let version = required("--version")
    let zipPath = required("--zip")
    let url = required("--url")
    let minimum = required("--minimum-macos")
    let out = required("--out")
    guard let zip = FileManager.default.contents(atPath: zipPath) else { fail("can't read \(zipPath)") }
    guard let notesText = try? String(contentsOfFile: required("--notes"), encoding: .utf8) else { fail("can't read the notes") }
    let notes = notesText.split(separator: "\n").filter { $0.hasPrefix("- ") }.map { String($0.dropFirst(2)) }
    guard !notes.isEmpty else { fail("the notes have no \"- \" lines") }

    let key = signingKey()
    guard let expected = appPublicKey() else { fail("Resources/Info.plist has no BaroUpdatePublicKey") }
    guard publicText(key) == expected else {
        fail("the signing key doesn't match the app's BaroUpdatePublicKey: Baro would refuse this update")
    }
    let signature = try key.signature(for: zip)
    guard key.publicKey.isValidSignature(signature, for: zip) else { fail("the new signature doesn't check out") }

    let digest = SHA256.hash(data: zip).map { String(format: "%02x", $0) }.joined()
    let date = ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: [.withFullDate])
    let feed: [String: Any] = [
        "version": version,
        "date": date,
        "minimumSystemVersion": minimum,
        "notes": notes,
        "mac": [
            "url": url,
            "sha256": digest,
            "size": zip.count,
            "signature": signature.base64EncodedString(),
        ] as [String: Any],
    ]
    let json = try JSONSerialization.data(withJSONObject: feed, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    guard FileManager.default.createFile(atPath: out, contents: json + Data("\n".utf8)) else { fail("can't write \(out)") }
    print("Wrote \(out): Baro \(version), \(zip.count) bytes, SHA-256 \(digest.prefix(12))…, signed")

default:
    fail("commands: create-key, public-key, backup-key, restore-key, feed (see the top of this file)")
}
