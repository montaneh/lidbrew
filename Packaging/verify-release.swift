import CryptoKit
import Foundation

// Offline checks for this project's single-item feed from the pinned Sparkle
// release. Fail closed if its signed trailer format changes. No Keychain access.
func fail(_ reason: String) -> Never {
    FileHandle.standardError.write(Data(("Release verification failed: " + reason + "\n").utf8))
    exit(1)
}
func verify() throws {
    guard CommandLine.arguments.count == 2 else { fail("expected release directory") }
    let dir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    guard let app = Bundle(path: "build/LidBrew.app"), let info = app.infoDictionary,
          let version = info["CFBundleShortVersionString"] as? String,
          let build = info["CFBundleVersion"] as? String,
          let key = info["SUPublicEDKey"] as? String, let bytes = Data(base64Encoded: key),
          info["SURequireSignedFeed"] as? Bool == true,
          info["SUVerifyUpdateBeforeExtraction"] as? Bool == true else { fail("app signing configuration") }
    let publicKey = try Curve25519.Signing.PublicKey(rawRepresentation: bytes)
    let feed = try Data(contentsOf: dir.appendingPathComponent("appcast.xml"))
    guard let marker = feed.range(of: Data("<!-- sparkle-signatures:\n".utf8), options:.backwards),
          let trailer = String(data:feed[marker.lowerBound...], encoding:.utf8),
          let match = trailer.wholeMatch(of: #/<!-- sparkle-signatures:\nedSignature: ([A-Za-z0-9+/=]+)\nlength: ([0-9]+)\n-->\n?/#),
          Int(match.2) == marker.lowerBound,
          let signature = Data(base64Encoded:String(match.1)),
          publicKey.isValidSignature(signature, for:feed.prefix(marker.lowerBound)) else { fail("feed signature") }
    let document = try XMLDocument(data:feed, options:[.nodeLoadExternalEntitiesNever])
    func value(_ path:String) throws -> String {
        let nodes = try document.nodes(forXPath:"/rss/channel/" + path)
        guard nodes.count == 1, let text = nodes[0].stringValue else { fail(path) }
        return text
    }
    let name = "LidBrew-\(version)-universal.dmg"
    let url = "https://montaneh.github.io/lidbrew-site/" + name
    guard try value("sparkle:bundleIdentifier") == app.bundleIdentifier,
          try value("item/sparkle:version") == build,
          try value("item/sparkle:shortVersionString") == version,
          try value("item/enclosure/@url") == url else { fail("release identity") }
    let dmg = try Data(contentsOf:dir.appendingPathComponent(name), options:.mappedIfSafe)
    guard try value("item/enclosure/@length") == String(dmg.count),
          let sig = try Data(base64Encoded:value("item/enclosure/@sparkle:edSignature")),
          publicKey.isValidSignature(sig, for:dmg) else { fail("installer signature") }
    print("Verified signed feed and \(name) (build \(build)) using the app public key.")
}
do { try verify() } catch { fail(error.localizedDescription) }
