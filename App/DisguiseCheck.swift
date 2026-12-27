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

let isolationChecklist: [ChecklistItem] = [
    .init(id: "shared_profile",
          title: "多个账号共用同一个 Chrome Profile？",
          why: "同一 Profile 里的 Cookie、本地存储、登录状态互通，平台很容易把几个账号关联成同一人。",
          riskyAnswer: true, weight: 15,
          advice: "每个账号一个独立 Profile（Chrome 头像菜单 → 添加），不要在同一 Profile 里来回切换登录不同账号。"),
    .init(id: "cleared_cookies",
          title: "换账号 / 新 Profile 前，清过 Cookie、缓存和站点数据？",
          why: "旧 Cookie、LocalStorage、Service Worker 会残留旧账号标识，新账号一登录就可能被关联。",
          riskyAnswer: false, weight: 10,
          advice: "清残留：设置 → 隐私和安全 → 清除浏览数据，勾 Cookie、缓存、站点数据；或直接用全新 Profile，不导入旧数据。"),
    .init(id: "banned_same_ip",
          title: "同一个出口 IP 登录过已被封 / 受限的账号？",
          why: "出口 IP 是最强的关联信号之一，被封账号用过的 IP 再登新账号，风控会重点盯。",
          riskyAnswer: true, weight: 20,
          advice: "主力账号固定用干净的独立出口（如珍藏级家宽），不要和被封/受限账号共用同一 IP；换 IP 后先在本 App 查纯净度与伪装度。"),
    .init(id: "shared_fingerprint",
          title: "多个账号共用同一套指纹环境（同一浏览器 / 设备，未隔离）？",
          why: "Canvas、WebGL、字体、屏幕、时区语言组成的浏览器指纹相同，换 IP 也可能被认出是同一台机器。",
          riskyAnswer: true, weight: 15,
          advice: "至少做到 Profile 隔离 + 时区语言与 IP 一致；要求高的账号用独立设备或独立浏览器环境，不要只换 IP。"),
    .init(id: "public_node_main",
          title: "用公共 / 共享节点登录过主力账号？",
          why: "公共节点 IP 被大量陌生人共用，可能早已进黑名单或登过被封账号，主力号容易被连带风控。",
          riskyAnswer: true, weight: 15,
          advice: "主力账号只走自己的干净出口；公共节点只用于日常浏览，别登重要账号。"),
    .init(id: "extensions_expose",
          title: "装了可能暴露真实 IP / 地区 / 语言的扩展，或扩展很多？",
          why: "部分扩展会发自己的网络请求、改语言或暴露时区，扩展组合本身也是指纹的一部分。",
          riskyAnswer: true, weight: 8,
          advice: "隔离 Profile 里只留必需扩展，关掉会改语言/时区或自带代理的扩展；每个 Profile 的扩展组合尽量简单一致。"),
    .init(id: "tz_lang_mismatch",
          title: "浏览器时区 / 语言与出口 IP 国家不一致？",
          why: "IP 在美国、时区在台北、语言中文，是典型的代理特征，风控一眼能看出伪装不完整。",
          riskyAnswer: true, weight: 12,
          advice: "把系统/浏览器时区、语言、地区改成与出口 IP 国家一致；改完用本 App 伪装度复测。"),
    .init(id: "shared_recovery",
          title: "多个账号共用同一邮箱、手机号或支付方式？",
          why: "找回邮箱、手机号、支付卡相同，是平台关联账号的硬证据，比 IP 还难解释。",
          riskyAnswer: true, weight: 15,
          advice: "每个重要账号独立邮箱与手机号，支付方式不混用；不要用被封账号的找回方式注册新账号。"),
    .init(id: "immediate_reregister",
          title: "账号被封 / 受限后，立刻在同一设备同一网络注册或登录新账号？",
          why: "封号后短时间内同设备同 IP 出现新账号，是风控重点拦截的模式。",
          riskyAnswer: true, weight: 20,
          advice: "先走官方申诉；确需新账号也要换干净环境并遵守平台规则，不要用新账号绕过封禁处罚。"),
    .init(id: "imported_old_profile",
          title: "新 Profile 导入 / 同步过旧 Profile 的书签、密码、扩展或登录状态？",
          why: "同步会把旧账号的 Cookie、扩展和标识带进新环境，隔离等于白做。",
          riskyAnswer: true, weight: 10,
          advice: "新 Profile 不要登录旧 Google 账号同步；需要的书签手动导出导入，别整包迁移。"),
]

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
        items.append(.init(title: "基础分", detail: "所有出口起点", points: 20,
                           advice: "之后按时区、语言、泄露、标记逐项加减，封顶 100、下限 0。"))

        // 时区一致性：系统时区 vs 出口 IP 时区
        if exit.timezone != "—", let exitTZ = TimeZone(identifier: exit.timezone) {
            if systemTimeZoneID == exit.timezone {
                items.append(.init(title: "时区一致性",
                                   detail: "系统时区 \(systemTimeZoneID) 与出口时区一致",
                                   points: 15,
                                   advice: "保持即可，换节点国家时记得同步改时区。"))
            } else if TimeZone.current.secondsFromGMT() == exitTZ.secondsFromGMT() {
                items.append(.init(title: "时区一致性",
                                   detail: "系统 \(systemTimeZoneID) 与出口 \(exit.timezone) 偏移相同但时区名不同",
                                   points: 5,
                                   advice: "偏移对了但时区名对不上，浏览器读到的是时区名，建议改成与出口城市一致的时区。"))
            } else {
                items.append(.init(title: "时区一致性",
                                   detail: "系统时区 \(systemTimeZoneID) 与出口时区 \(exit.timezone) 不一致",
                                   points: -15,
                                   advice: "把系统时区改成出口 IP 所在城市的时区（设置 → 通用 → 日期与时间），这是最容易露馅的一项。"))
            }
        } else {
            items.append(.init(title: "时区一致性", detail: "出口时区未知，未评分", points: 0,
                               advice: "先跑一键全面体检拿到出口时区再判断。"))
        }

        // 系统地区 vs IP 国家
        if exit.countryCode != "—" {
            if systemRegionCode.uppercased() == exit.countryCode.uppercased() {
                items.append(.init(title: "系统地区",
                                   detail: "系统地区 \(systemRegionCode) 与出口国家 \(exit.country)（\(exit.countryCode)）一致",
                                   points: 10, advice: "保持即可。"))
            } else {
                items.append(.init(title: "系统地区",
                                   detail: "系统地区 \(systemRegionCode) 与出口国家 \(exit.country)（\(exit.countryCode)）不一致",
                                   points: -10,
                                   advice: "把系统地区改成出口国家（设置 → 通用 → 语言与地区），或换与系统地区一致的节点。"))
            }
        } else {
            items.append(.init(title: "系统地区", detail: "出口国家代码未知，未评分", points: 0,
                               advice: "先跑一键全面体检拿到出口国家再判断。"))
        }

        // 系统语言 vs IP 国家常用语言
        if exit.countryCode != "—", let langs = Self.countryLanguages[exit.countryCode.uppercased()] {
            if langs.contains(systemLanguageCode.lowercased()) {
                items.append(.init(title: "系统语言",
                                   detail: "系统语言 \(systemLanguageCode) 与出口国家常用语言匹配",
                                   points: 5, advice: "保持即可。"))
            } else {
                items.append(.init(title: "系统语言",
                                   detail: "系统语言 \(systemLanguageCode)，出口 \(exit.country) 常用 \(langs.joined(separator: "/"))",
                                   points: -5,
                                   advice: "浏览器语言列表会暴露真实语言环境；重要账号建议把浏览器语言改成出口国家语言。"))
            }
        } else {
            items.append(.init(title: "系统语言",
                               detail: "出口国家常用语言未知，未评分（系统语言 \(systemLanguageCode)）",
                               points: 0, advice: "冷门国家不强行判断，手动确认语言是否合理。"))
        }

        // WebRTC 泄露
        if webrtcChecked {
            if let w = webrtcIP, w != exit.ip {
                items.append(.init(title: "WebRTC 泄露",
                                   detail: "STUN 出口 \(w) 与当前出口 \(exit.ip) 不同",
                                   points: -25,
                                   advice: "开客户端 WebRTC 防漏（REJECT STUN/TURN 端口）或浏览器关 WebRTC，复测到无响应或与出口一致为止。"))
            } else {
                items.append(.init(title: "WebRTC 泄露",
                                   detail: webrtcIP == nil ? "STUN 无响应，UDP 被拦，防漏生效" : "STUN 出口与当前出口一致",
                                   points: 15, advice: "保持防漏设置，换客户端后复测。"))
            }
        } else {
            items.append(.init(title: "WebRTC 泄露", detail: "未检测，未评分", points: 0,
                               advice: "点重测或一键全面体检。"))
        }

        // DNS 泄露
        if dnsResolvers.isEmpty {
            items.append(.init(title: "DNS 泄露",
                               detail: dnsVerdict.isEmpty ? "未检测，未评分" : "解析器列表未拿到，未知，未评分",
                               points: 0,
                               advice: "点 DNS 卡片跳转 dnsleaktest.com 手动确认：解析器国家/运营商应与出口一致。"))
        } else {
            let countries = Set(dnsResolvers.map { $0.country })
            if countries.count == 1, countries.first?.lowercased() == exit.country.lowercased() {
                items.append(.init(title: "DNS 泄露",
                                   detail: "解析器国家与出口一致（\(exit.country)）",
                                   points: 10, advice: "保持远程 DNS 设置。"))
            } else {
                items.append(.init(title: "DNS 泄露",
                                   detail: "解析器国家 \(countries.joined(separator: "、"))，出口 \(exit.country)",
                                   points: -15,
                                   advice: "若出现本地运营商解析器即泄露：客户端开远程 DNS / fake-ip，浏览器开安全 DNS 后复测。用公共远程 DNS 时国家不同不一定是泄露，看运营商是不是本地的。"))
            }
        }

        // IPv6 泄露（v4/v6 出口国家不一致）
        if !exit.ipv6.contains(":") {
            items.append(.init(title: "IPv6 泄露",
                               detail: "无 IPv6 出口，少一个泄露面",
                               points: 5, advice: "纯 IPv4 出口反而省心；若客户端开 IPv6 记得复测。"))
        } else if exit.ipv6CountryCode != "—", exit.countryCode != "—" {
            if exit.ipv6CountryCode.uppercased() == exit.countryCode.uppercased() {
                items.append(.init(title: "IPv6 泄露",
                                   detail: "IPv6 出口 \(exit.ipv6) 与 IPv4 同在 \(exit.country)",
                                   points: 10, advice: "v4/v6 一致，保持即可。"))
            } else {
                items.append(.init(title: "IPv6 泄露",
                                   detail: "IPv6 出口在 \(exit.ipv6Country)，IPv4 出口在 \(exit.country)，不一致",
                                   points: -20,
                                   advice: "v6 绕过代理是常见泄露：客户端关 IPv6 或让 v6 也走同一出口，复测到同国家为止。"))
            }
        } else {
            items.append(.init(title: "IPv6 泄露",
                               detail: "有 IPv6 出口 \(exit.ipv6)，归属未知，未评分",
                               points: 0, advice: "点重测补查 IPv6 归属。"))
        }

        // 代理 / VPN / Tor 标记
        if exit.isTor {
            items.append(.init(title: "代理/VPN 标记", detail: "Tor 出口节点", points: -25,
                               advice: "Tor 出口绝大多数平台直接拒绝，不要登账号。"))
        } else if exit.proxy || exit.isProxy2 || exit.isVPN {
            items.append(.init(title: "代理/VPN 标记",
                               detail: "已被标记为代理/VPN 出口",
                               points: -15,
                               advice: "换未被标记的住宅出口；已被公开数据库收录的 IP 伪装再好也会被识别。"))
        } else {
            items.append(.init(title: "代理/VPN 标记", detail: "未被标记为代理/VPN", points: 10,
                               advice: "保持低调，别用这个出口刷量。"))
        }

        // 机房 / 住宅
        if exit.hosting || exit.isDatacenter {
            items.append(.init(title: "IP 类型", detail: "机房/托管 IP，一眼是服务器", points: -20,
                               advice: "账号用途换住宅/家宽出口，机房 IP 只适合日常浏览。"))
        } else if exit.mobile {
            items.append(.init(title: "IP 类型", detail: "移动网络 IP", points: 3,
                               advice: "移动 IP 伪装度不错，注意流量与稳定性。"))
        } else {
            items.append(.init(title: "IP 类型", detail: "住宅/宽带 IP", points: 5,
                               advice: "最接近真实用户，保持即可。"))
        }

        // 字体 / 屏幕指纹提示（不评分）
        items.append(.init(title: "字体/屏幕指纹",
                           detail: "屏幕 \(screenText) · \(deviceText) · 本机字体家族 \(fontFamilyCount) 个 · 语言列表 \(systemLanguagesText)",
                           points: 0,
                           advice: "App 测不到浏览器 Canvas/WebGL 指纹，此项只提示不评分：指纹由屏幕、字体、语言、时区共同组成，换 IP 不换指纹仍可能被关联，隔离靠独立 Profile/设备。"))
        return items
    }

    var disguiseScore: Int {
        max(0, min(100, disguiseItems.reduce(0) { $0 + $1.points }))
    }
    var disguiseGrade: String {
        switch disguiseScore {
        case 85...100: return "伪装强"
        case 70..<85: return "良好"
        case 50..<70: return "一般"
        default: return "暴露明显"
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
        if checklistAnsweredCount == 0 { return "未评估" }
        let base: String
        switch checklistRiskIndex {
        case 50...100: base = "高风险"
        case 25..<50: base = "中风险"
        case 1..<25: base = "低风险"
        default: base = "低风险"
        }
        return checklistAnsweredCount < isolationChecklist.count ? "\(base)（预估）" : base
    }
}
