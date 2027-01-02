import Foundation
import UIKit

// MARK: 伪装度评分项
struct DisguiseItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let points: Int
    let advice: String
}

// MARK: Chrome Profile 账号隔离自检清单项
struct ChecklistItem: Identifiable {
    let id: String
    let title: String
    let why: String
    let riskyAnswer: Bool   // 回答为此值即记风险分
    let weight: Int
    let advice: String
}

var isolationChecklist: [ChecklistItem] {
    [
        .init(id: "shared_profile", title: L10n.t(.cl1Title), why: L10n.t(.cl1Why),
              riskyAnswer: true, weight: 15, advice: L10n.t(.cl1Advice)),
        .init(id: "cleared_cookies", title: L10n.t(.cl2Title), why: L10n.t(.cl2Why),
              riskyAnswer: false, weight: 10, advice: L10n.t(.cl2Advice)),
        .init(id: "banned_same_ip", title: L10n.t(.cl3Title), why: L10n.t(.cl3Why),
              riskyAnswer: true, weight: 20, advice: L10n.t(.cl3Advice)),
        .init(id: "shared_fingerprint", title: L10n.t(.cl4Title), why: L10n.t(.cl4Why),
              riskyAnswer: true, weight: 15, advice: L10n.t(.cl4Advice)),
        .init(id: "public_node_main", title: L10n.t(.cl5Title), why: L10n.t(.cl5Why),
              riskyAnswer: true, weight: 15, advice: L10n.t(.cl5Advice)),
        .init(id: "extensions_expose", title: L10n.t(.cl6Title), why: L10n.t(.cl6Why),
              riskyAnswer: true, weight: 8, advice: L10n.t(.cl6Advice)),
        .init(id: "tz_lang_mismatch", title: L10n.t(.cl7Title), why: L10n.t(.cl7Why),
              riskyAnswer: true, weight: 12, advice: L10n.t(.cl7Advice)),
        .init(id: "shared_recovery", title: L10n.t(.cl8Title), why: L10n.t(.cl8Why),
              riskyAnswer: true, weight: 15, advice: L10n.t(.cl8Advice)),
        .init(id: "immediate_reregister", title: L10n.t(.cl9Title), why: L10n.t(.cl9Why),
              riskyAnswer: true, weight: 20, advice: L10n.t(.cl9Advice)),
        .init(id: "imported_old_profile", title: L10n.t(.cl10Title), why: L10n.t(.cl10Why),
              riskyAnswer: true, weight: 10, advice: L10n.t(.cl10Advice)),
    ]
}

extension SpeedStore {

    // MARK: 系统环境（本机实测）
    var systemTimeZoneID: String { TimeZone.current.identifier }
    var systemRegionCode: String { Locale.current.region?.identifier ?? "—" }
    var systemLanguageCode: String { Locale.current.language.languageCode?.identifier ?? "—" }
    var systemLanguagesText: String { Locale.preferredLanguages.prefix(3).joined(separator: "、") }
    var screenText: String {
        let s = UIScreen.main
        return "\(Int(s.bounds.width))×\(Int(s.bounds.height)) pt @\(Int(s.scale))x"
    }
    var deviceText: String { "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)" }
    var fontFamilyCount: Int { UIFont.familyNames.count }

    // MARK: 伪装度检测（补齐 WebRTC / DNS / IPv6 归属后评分）
    func checkDisguise() async {
        if !exit.loaded { await fetchExit() }
        if !webrtcChecked { await checkWebRTC() }
        if dnsVerdict.isEmpty { await checkDNSLeak() }
        if exit.ipv6.contains(":"), exit.ipv6CountryCode == "—",
           let j = await Self.getJSON("https://ipwho.is/\(exit.ipv6)") {
            exit.ipv6Country = j["country"] as? String ?? "—"
            exit.ipv6CountryCode = j["country_code"] as? String ?? "—"
        }
    }

    static let countryLanguages: [String: [String]] = [
        "US": ["en"], "GB": ["en"], "CA": ["en", "fr"], "AU": ["en"], "NZ": ["en"],
        "TW": ["zh"], "HK": ["zh", "en"], "CN": ["zh"], "SG": ["en", "zh"],
        "JP": ["ja"], "KR": ["ko"], "DE": ["de"], "FR": ["fr"], "ES": ["es"],
        "IT": ["it"], "NL": ["nl"], "RU": ["ru"], "BR": ["pt"], "IN": ["en", "hi"],
        "TH": ["th"], "VN": ["vi"], "PH": ["en"], "MY": ["en", "ms"], "ID": ["id", "en"],
    ]

    // MARK: 伪装度评分（满分构成：基础20+时区15+地区10+语言5+WebRTC15+DNS10+IPv6 10+无代理标记10+住宅5）
    var disguiseItems: [DisguiseItem] {
        guard exit.loaded else { return [] }
        var items: [DisguiseItem] = []
        items.append(.init(title: L10n.t(.baseScore), detail: L10n.t(.baseDetail), points: 20,
                           advice: L10n.t(.dBaseAdvice)))

        // 时区一致性：系统时区 vs 出口 IP 时区
        if exit.timezone != "—", let exitTZ = TimeZone(identifier: exit.timezone) {
            if systemTimeZoneID == exit.timezone {
                items.append(.init(title: L10n.t(.tzConsistency),
                                   detail: L10n.tf(.tzSame, systemTimeZoneID),
                                   points: 15,
                                   advice: L10n.t(.tzSameAdvice)))
            } else if TimeZone.current.secondsFromGMT() == exitTZ.secondsFromGMT() {
                items.append(.init(title: L10n.t(.tzConsistency),
                                   detail: L10n.tf(.tzOffsetSame, systemTimeZoneID, exit.timezone),
                                   points: 5,
                                   advice: L10n.t(.tzOffsetAdvice)))
            } else {
                items.append(.init(title: L10n.t(.tzConsistency),
                                   detail: L10n.tf(.tzDiff, systemTimeZoneID, exit.timezone),
                                   points: -15,
                                   advice: L10n.t(.tzDiffAdvice)))
            }
        } else {
            items.append(.init(title: L10n.t(.tzConsistency), detail: L10n.t(.tzUnknown), points: 0,
                               advice: L10n.t(.tzUnknownAdvice)))
        }

        // 系统地区 vs IP 国家
        if exit.countryCode != "—" {
            if systemRegionCode.uppercased() == exit.countryCode.uppercased() {
                items.append(.init(title: L10n.t(.sysRegion),
                                   detail: L10n.tf(.regionSame, systemRegionCode, exit.country, exit.countryCode),
                                   points: 10, advice: L10n.t(.keepAdvice)))
            } else {
                items.append(.init(title: L10n.t(.sysRegion),
                                   detail: L10n.tf(.regionDiff, systemRegionCode, exit.country, exit.countryCode),
                                   points: -10,
                                   advice: L10n.t(.regionDiffAdvice)))
            }
        } else {
            items.append(.init(title: L10n.t(.sysRegion), detail: L10n.t(.regionUnknown), points: 0,
                               advice: L10n.t(.regionUnknownAdvice)))
        }

        // 系统语言 vs IP 国家常用语言
        if exit.countryCode != "—", let langs = Self.countryLanguages[exit.countryCode.uppercased()] {
            if langs.contains(systemLanguageCode.lowercased()) {
                items.append(.init(title: L10n.t(.sysLanguage),
                                   detail: L10n.tf(.langMatch, systemLanguageCode),
                                   points: 5, advice: L10n.t(.keepAdvice)))
            } else {
                items.append(.init(title: L10n.t(.sysLanguage),
                                   detail: L10n.tf(.langMismatch, systemLanguageCode, exit.country, langs.joined(separator: "/")),
                                   points: -5,
                                   advice: L10n.t(.langMismatchAdvice)))
            }
        } else {
            items.append(.init(title: L10n.t(.sysLanguage),
                               detail: L10n.tf(.langUnknown, systemLanguageCode),
                               points: 0, advice: L10n.t(.langUnknownAdvice)))
        }

        // WebRTC 泄露
        if webrtcChecked {
            if let w = webrtcIP, w != exit.ip {
                items.append(.init(title: L10n.t(.webrtcLeak),
                                   detail: L10n.tf(.dWebrtcDiff, w, exit.ip),
                                   points: -25,
                                   advice: L10n.t(.dWebrtcDiffAdvice)))
            } else {
                items.append(.init(title: L10n.t(.webrtcLeak),
                                   detail: webrtcIP == nil ? L10n.t(.dWebrtcBlocked) : L10n.t(.dWebrtcSame),
                                   points: 15, advice: L10n.t(.dWebrtcKeepAdvice)))
            }
        } else {
            items.append(.init(title: L10n.t(.webrtcLeak), detail: L10n.t(.notCheckedUnscored), points: 0,
                               advice: L10n.t(.retestAdvice)))
        }

        // DNS 泄露
        if dnsResolvers.isEmpty {
            items.append(.init(title: L10n.t(.dnsLeakTitle),
                               detail: dnsVerdict.isEmpty ? L10n.t(.notCheckedUnscored) : L10n.t(.dnsUnscoredUnknown),
                               points: 0,
                               advice: L10n.t(.dnsManualAdvice)))
        } else {
            let countries = Set(dnsResolvers.map { $0.country })
            if countries.count == 1, countries.first?.lowercased() == exit.country.lowercased() {
                items.append(.init(title: L10n.t(.dnsLeakTitle),
                                   detail: L10n.tf(.dnsSame, exit.country),
                                   points: 10, advice: L10n.t(.dnsKeepAdvice)))
            } else {
                items.append(.init(title: L10n.t(.dnsLeakTitle),
                                   detail: L10n.tf(.dnsDiff, countries.sorted().joined(separator: L10n.t(.listSeparator)), exit.country),
                                   points: -15,
                                   advice: L10n.t(.dnsDiffAdvice)))
            }
        }

        // IPv6 泄露（v4/v6 出口国家不一致）
        if !exit.ipv6.contains(":") {
            items.append(.init(title: L10n.t(.ipv6LeakTitle),
                               detail: L10n.t(.ipv6None),
                               points: 5, advice: L10n.t(.ipv6NoneAdvice)))
        } else if exit.ipv6CountryCode != "—", exit.countryCode != "—" {
            if exit.ipv6CountryCode.uppercased() == exit.countryCode.uppercased() {
                items.append(.init(title: L10n.t(.ipv6LeakTitle),
                                   detail: L10n.tf(.ipv6Same, exit.ipv6, exit.country),
                                   points: 10, advice: L10n.t(.keepAdvice)))
            } else {
                items.append(.init(title: L10n.t(.ipv6LeakTitle),
                                   detail: L10n.tf(.ipv6Diff, exit.ipv6Country, exit.country),
                                   points: -20,
                                   advice: L10n.t(.ipv6DiffAdvice)))
            }
        } else {
            items.append(.init(title: L10n.t(.ipv6LeakTitle),
                               detail: L10n.tf(.ipv6Unknown, exit.ipv6),
                               points: 0, advice: L10n.t(.ipv6UnknownAdvice)))
        }

        // 代理 / VPN / Tor 标记
        if exit.isTor {
            items.append(.init(title: L10n.t(.proxyVpnFlag), detail: L10n.t(.torDetail), points: -25,
                               advice: L10n.t(.torAdvice)))
        } else if exit.proxy || exit.isProxy2 || exit.isVPN {
            items.append(.init(title: L10n.t(.proxyVpnFlag),
                               detail: L10n.t(.proxyMarked),
                               points: -15,
                               advice: L10n.t(.proxyMarkedAdvice)))
        } else {
            items.append(.init(title: L10n.t(.proxyVpnFlag), detail: L10n.t(.notProxyMarked), points: 10,
                               advice: L10n.t(.notProxyAdvice)))
        }

        // 机房 / 住宅
        if exit.hosting || exit.isDatacenter {
            items.append(.init(title: L10n.t(.ipType), detail: L10n.t(.ipTypeHostingShort), points: -20,
                               advice: L10n.t(.hostingAdvice)))
        } else if exit.mobile {
            items.append(.init(title: L10n.t(.ipType), detail: L10n.t(.ipTypeMobile), points: 3,
                               advice: L10n.t(.mobileAdvice)))
        } else {
            items.append(.init(title: L10n.t(.ipType), detail: L10n.t(.residentialShort), points: 5,
                               advice: L10n.t(.residentialAdvice)))
        }

        // 字体 / 屏幕指纹提示（不评分）
        items.append(.init(title: L10n.t(.fingerprintTitle),
                           detail: L10n.tf(.fingerprintDetail, screenText, deviceText, fontFamilyCount, systemLanguagesText),
                           points: 0,
                           advice: L10n.t(.fingerprintAdvice)))
        return items
    }

    var disguiseScore: Int {
        max(0, min(100, disguiseItems.reduce(0) { $0 + $1.points }))
    }
    var disguiseGradeIndex: Int {
        switch disguiseScore {
        case 85...100: return 0
        case 70..<85: return 1
        case 50..<70: return 2
        default: return 3
        }
    }
    var disguiseGrade: String {
        switch disguiseGradeIndex {
        case 0: return L10n.t(.disguiseStrong)
        case 1: return L10n.t(.disguiseGood)
        case 2: return L10n.t(.gradeAverage)
        default: return L10n.t(.disguiseExposed)
        }
    }

    // MARK: 账号隔离自检清单
    func setChecklistAnswer(_ id: String, _ value: Bool) {
        checklistAnswers[id] = value
        UserDefaults.standard.set(checklistAnswers, forKey: "isolationChecklist")
    }
    func resetChecklist() {
        checklistAnswers = [:]
        UserDefaults.standard.removeObject(forKey: "isolationChecklist")
    }
    var checklistAnsweredCount: Int {
        isolationChecklist.filter { checklistAnswers[$0.id] != nil }.count
    }
    var checklistRiskyItems: [ChecklistItem] {
        isolationChecklist.filter { checklistAnswers[$0.id] == $0.riskyAnswer }
    }
    var checklistRiskIndex: Int {
        let answered = isolationChecklist.filter { checklistAnswers[$0.id] != nil }
        let maxPoints = answered.reduce(0) { $0 + $1.weight }
        guard maxPoints > 0 else { return 0 }
        let riskPoints = checklistRiskyItems.reduce(0) { $0 + $1.weight }
        return Int((Double(riskPoints) / Double(maxPoints) * 100).rounded())
    }
    var checklistRiskLevel: String {
        if checklistAnsweredCount == 0 { return L10n.t(.notEvaluated) }
        let base: String
        switch checklistRiskIndex {
        case 50...100: base = L10n.t(.riskHigh)
        case 25..<50: base = L10n.t(.riskMedium)
        default: base = L10n.t(.riskLow)
        }
        return checklistAnsweredCount < isolationChecklist.count ? L10n.tf(.estimatedFormat, base) : base
    }
}
