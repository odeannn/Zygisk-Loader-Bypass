import Foundation
import CryptoKit
import Combine

@MainActor
final class PatchEngine: ObservableObject {
    // MARK: - Feature Toggles (Synced to com.garena.game.kgvn.plist keys)
    @Published var cameraEnabled: Bool = true
    @Published var cameraZoom: Double = 1.8
    @Published var enemyESP: Bool = true
    @Published var minimapMonsters: Bool = true
    @Published var aimEnabled: Bool = false
    @Published var aimDrawMode: Int = 0
    @Published var autoSmite: Bool = false
    @Published var smiteTargetMode: Int = 0
    @Published var autoBP: Bool = false
    @Published var quickEquipBuy: Bool = false
    @Published var fullSkin: Bool = false
    @Published var dualProfile: Bool = true
    @Published var enemyRank: Bool = true
    @Published var reportTracker: Bool = true
    @Published var useMeoLuaPkg: Bool = false
    @Published var accountWorldUID: String = ""

    // MARK: - Status
    @Published var statusMessage: String = "Sẵn sàng Inject"
    @Published var isReady: Bool = true
    @Published var lastExportURL: URL?

    private let targetBundleID = "com.garena.game.kgvn"
    private let gameVersion = "1.64.1"

    func buildPlistOverrides() -> [String: Any] {
        var dict: [String: Any] = [
            "__ifxEnemyEspEnabledV1": enemyESP,
            "vitvang.MinimapQuai.R45M2.Wanted.": minimapMonsters,
            "iFix.AIM.Enabled.v1": aimEnabled,
            "iFix.AIM.DrawMode.v1": aimDrawMode,
            "iFix.AutoSmite.Enabled.v1": autoSmite,
            "iFix.AutoSmite.TargetMode.v1": smiteTargetMode,
            "iFix.AutoBP.Enabled.v1": autoBP,
            "vitduck.QuickEquip.Enabled.R33": quickEquipBuy,
            "vitduck.FullSkin.Enabled.R28": fullSkin,
            "vitduck.Profile.Enabled.R24": dualProfile,
            "vitduck.Rank.R19.": enemyRank,
            "vitduck.CheckTo.R15.": reportTracker
        ]
        if cameraEnabled {
            dict["__ifxChatCameraV1"] = cameraZoom
        } else {
            dict["__ifxChatCameraV1"] = 1.0
        }
        if !accountWorldUID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            dict["vitvang.Account.World"] = accountWorldUID.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return dict
    }

    // MARK: - Direct Container Injection (TrollStore / Jailbreak / Unsandboxed)
    func findGameContainerURL() -> URL? {
        let fm = FileManager.default
        let appDataRoot = URL(fileURLWithPath: "/var/mobile/Containers/Data/Application", isDirectory: true)
        guard let folders = try? fm.contentsOfDirectory(at: appDataRoot, includingPropertiesForKeys: nil) else {
            return nil
        }
        for folder in folders {
            let meta = folder.appendingPathComponent(".com.apple.mobile_container_manager.metadata.plist")
            if let data = try? Data(contentsOf: meta),
               let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
               let identifier = plist["MCMMetadataIdentifier"] as? String,
               identifier == targetBundleID {
                return folder
            }
        }
        return nil
    }

    func injectDirect() {
        guard let container = findGameContainerURL() else {
            statusMessage = "Không truy cập trực tiếp được container (cần TrollStore/JB hoặc dùng Xuất gói .3105)."
            isReady = false
            return
        }

        let fm = FileManager.default
        let verDir = container.appendingPathComponent("Documents/Resources/\(gameVersion)", isDirectory: true)
        let thanosDir = verDir.appendingPathComponent("Thanos", isDirectory: true)
        let backupDir = container.appendingPathComponent("Documents/ODEAN_Backup", isDirectory: true)

        do {
            try fm.createDirectory(at: thanosDir, withIntermediateDirectories: true)
            try fm.createDirectory(at: backupDir, withIntermediateDirectories: true)

            let thanosFiles = ["HeroSkin_1.bytes", "HeroSkin_2.bytes", "HeroSkin_3.bytes", "HeroSkin_4.bytes"]
            for fname in thanosFiles {
                guard let src = Bundle.main.url(forResource: fname, withExtension: nil) else { continue }
                let dst = thanosDir.appendingPathComponent(fname)
                let bak = backupDir.appendingPathComponent(fname)
                if fm.fileExists(atPath: dst.path) && !fm.fileExists(atPath: bak.path) {
                    try? fm.copyItem(at: dst, to: bak)
                }
                if fm.fileExists(atPath: dst.path) {
                    try fm.removeItem(at: dst)
                }
                try fm.copyItem(at: src, to: dst)
            }

            if useMeoLuaPkg {
                for fname in ["MetalGear.pkg.bytes", "StableSystems_3.pkg.bytes"] {
                    guard let src = Bundle.main.url(forResource: fname, withExtension: nil) else { continue }
                    let dst = verDir.appendingPathComponent(fname)
                    let bak = backupDir.appendingPathComponent(fname)
                    if fm.fileExists(atPath: dst.path) && !fm.fileExists(atPath: bak.path) {
                        try? fm.copyItem(at: dst, to: bak)
                    }
                    if fm.fileExists(atPath: dst.path) {
                        try fm.removeItem(at: dst)
                    }
                    try fm.copyItem(at: src, to: dst)
                }
            }

            let plistURL = container.appendingPathComponent("Library/Preferences/\(targetBundleID).plist")
            var plistDict: [String: Any] = [:]
            if let existingData = try? Data(contentsOf: plistURL),
               let parsed = try? PropertyListSerialization.propertyList(from: existingData, format: nil) as? [String: Any] {
                plistDict = parsed
            }
            for (k, v) in buildPlistOverrides() {
                plistDict[k] = v
            }
            let outData = try PropertyListSerialization.data(fromPropertyList: plistDict, format: .binary, options: 0)
            try outData.write(to: plistURL, options: .atomic)

            isReady = true
            statusMessage = "Inject thành công! Mở lại Liên Quân để sử dụng."
        } catch {
            isReady = false
            statusMessage = "Lỗi Inject: \(error.localizedDescription)"
        }
    }

    func restoreDirect() {
        guard let container = findGameContainerURL() else {
            statusMessage = "Không tìm thấy container game để khôi phục."
            return
        }
        let fm = FileManager.default
        let verDir = container.appendingPathComponent("Documents/Resources/\(gameVersion)", isDirectory: true)
        let thanosDir = verDir.appendingPathComponent("Thanos", isDirectory: true)
        let backupDir = container.appendingPathComponent("Documents/ODEAN_Backup", isDirectory: true)

        for fname in ["HeroSkin_1.bytes", "HeroSkin_2.bytes", "HeroSkin_3.bytes", "HeroSkin_4.bytes"] {
            let dst = thanosDir.appendingPathComponent(fname)
            let bak = backupDir.appendingPathComponent(fname)
            try? fm.removeItem(at: dst)
            if fm.fileExists(atPath: bak.path) {
                try? fm.copyItem(at: bak, to: dst)
            }
        }
        for fname in ["MetalGear.pkg.bytes", "StableSystems_3.pkg.bytes"] {
            let dst = verDir.appendingPathComponent(fname)
            let bak = backupDir.appendingPathComponent(fname)
            try? fm.removeItem(at: dst)
            if fm.fileExists(atPath: bak.path) {
                try? fm.copyItem(at: bak, to: dst)
            }
        }
        statusMessage = "Đã khôi phục file gốc."
    }

    // MARK: - 3105PATCH\0 v9 Export (AES-256-GCM)
    func export3105Package() {
        do {
            let pkgID = UUID().uuidString.uppercased()
            var rules: [[String: Any]] = []

            for fname in ["HeroSkin_1.bytes", "HeroSkin_2.bytes", "HeroSkin_3.bytes", "HeroSkin_4.bytes"] {
                if let url = Bundle.main.url(forResource: fname, withExtension: nil),
                   let data = try? Data(contentsOf: url) {
                    rules.append([
                        "id": UUID().uuidString.uppercased(),
                        "bundleID": targetBundleID,
                        "containerKind": "application",
                        "operation": "replace",
                        "relativePath": "Documents/Resources/\(gameVersion)/Thanos/\(fname)",
                        "replacementFilename": fname,
                        "replacementData": data
                    ])
                }
            }

            if useMeoLuaPkg {
                for fname in ["MetalGear.pkg.bytes", "StableSystems_3.pkg.bytes"] {
                    if let url = Bundle.main.url(forResource: fname, withExtension: nil),
                       let data = try? Data(contentsOf: url) {
                        rules.append([
                            "id": UUID().uuidString.uppercased(),
                            "bundleID": targetBundleID,
                            "containerKind": "application",
                            "operation": "replace",
                            "relativePath": "Documents/Resources/\(gameVersion)/\(fname)",
                            "replacementFilename": fname,
                            "replacementData": data
                        ])
                    }
                }
            }

            let plistPayload = try PropertyListSerialization.data(fromPropertyList: buildPlistOverrides(), format: .binary, options: 0)
            rules.append([
                "id": UUID().uuidString.uppercased(),
                "bundleID": targetBundleID,
                "containerKind": "application",
                "operation": "mergePlist",
                "relativePath": "Library/Preferences/\(targetBundleID).plist",
                "replacementFilename": "\(targetBundleID).plist",
                "replacementData": plistPayload
            ])

            let project: [String: Any] = [
                "id": pkgID,
                "name": "ODEAN AOV",
                "author": "ODEAN",
                "bundleIdentifiers": [targetBundleID],
                "appGroupIdentifiers": [] as [String],
                "systemAppGroupIdentifiers": [] as [String],
                "settings": [] as [[String: Any]],
                "directories": [] as [[String: Any]],
                "rules": rules
            ]

            let innerPlist = try PropertyListSerialization.data(
                fromPropertyList: ["project": project],
                format: .binary,
                options: 0
            )

            let key = SymmetricKey(size: .bits256)
            let keyData = key.withUnsafeBytes { Data($0) }
            let fingerprint = Data(SHA256.hash(data: keyData))
            let aad = Data("3105PATCH/v9/payload/\(pkgID)".utf8)
            let sealed = try AES.GCM.seal(innerPlist, using: key, authenticating: aad)
            guard let combined = sealed.combined else { return }

            let outer: [String: Any] = [
                "schemaVersion": 9,
                "packageID": pkgID,
                "isPasswordProtected": false,
                "publicContentKey": keyData,
                "keyFingerprint": fingerprint,
                "encryptedPayload": combined
            ]
            let outerData = try PropertyListSerialization.data(fromPropertyList: outer, format: .binary, options: 0)
            var finalData = Data("3105PATCH\0".utf8)
            finalData.append(outerData)

            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let outURL = docs.appendingPathComponent("ODEAN_AOV.Migul Pro")
            try finalData.write(to: outURL, options: .atomic)
            lastExportURL = outURL
            statusMessage = "Đã xuất gói: ODEAN_AOV.Migul Pro (\(finalData.count) bytes)"
        } catch {
            statusMessage = "Lỗi xuất gói: \(error.localizedDescription)"
        }
    }
}
