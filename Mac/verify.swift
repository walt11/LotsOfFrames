// Verify distribution assets with the public key shipped in the app.
// Usage: swift Mac/verify.swift Info.plist appcast.xml archive.zip
import CryptoKit
import Foundation

enum Invalid: Error { case configuration, feed, archive }
let paths = CommandLine.arguments.dropFirst().map { URL(fileURLWithPath: $0) }
guard paths.count == 3, let info = NSDictionary(contentsOf: paths[0]),
      let base64 = info["SUPublicEDKey"] as? String,
      let bytes = Data(base64Encoded: base64) else { throw Invalid.configuration }
let key = try Curve25519.Signing.PublicKey(rawRepresentation: bytes)
let data = try Data(contentsOf: paths[1])
let trailer = Data("<!-- sparkle-signatures:".utf8)
guard let marker = data.range(of: trailer, options: .backwards) else { throw Invalid.feed }
let lines = String(decoding: data[marker.upperBound...], as: UTF8.self).split(separator: "\n")
let payload = data.prefix(marker.lowerBound)
guard let signature = lines.first(where: { $0.hasPrefix("edSignature: ") }),
      let decoded = Data(base64Encoded: String(signature.dropFirst("edSignature: ".count))),
      key.isValidSignature(decoded, for: payload) else { throw Invalid.feed }
let xml = try XMLDocument(data: payload)
let namespace = "http://www.andymatuschak.org/xml-namespaces/sparkle"
let channel = xml.rootElement()?.elements(forName: "channel").first
let item = channel?.elements(forName: "item").first
let entry = item?.elements(forName: "enclosure").first
guard channel?.elements(forLocalName: "bundleIdentifier", uri: namespace).first?.stringValue == info["CFBundleIdentifier"] as? String,
      item?.elements(forLocalName: "version", uri: namespace).first?.stringValue == info["CFBundleVersion"] as? String,
      let value = entry?.attribute(forLocalName: "edSignature", uri: namespace)?.stringValue,
      let archiveSignature = Data(base64Encoded: value) else { throw Invalid.feed }
let archive = try Data(contentsOf: paths[2], options: .mappedIfSafe)
guard entry?.attribute(forName: "length")?.stringValue == String(archive.count),
      key.isValidSignature(archiveSignature, for: archive) else { throw Invalid.archive }
print("Verified signed feed and ZIP with the app’s public update key.")
