import Foundation
import Network

struct ExitInfo {
    var ip = "—", country = "—", city = "—", region = "—"
    var isp = "—", asn = "—", timezone = "—"
    var hosting = false, proxy = false, mobile = false
    var country2 = "—", city2 = "—", isp2 = "—"
    var company = "—", asnOrg = "—", asnType = "—", route = "—", rpki = "—"
    var isVPN = false, isTor = false, isProxy2 = false, isDatacenter = false, isAbuser = false
    var ipv6 = "—", reverseDNS = "—", regDate = "—", updatedDate = "—", netName = "—"
    var countryCode = "—", ipv6Country = "—", ipv6CountryCode = "—"
    var riskScore: Int? = nil
    var loaded = false
}

struct LatencyTarget: Identifiable {
    let id = UUID()
    let name: String
    let url: String
    var ms: Double? = nil
    var successRate: Double = 0
    var jitter: Double = 0
    var samples: [Double] = []
    var dnsMs: Double? = nil
}

struct ScoreItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let points: Int
    var explanation: String = ""
}

struct HistoryRecord: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var ip: String
    var location: String
    var avgMs: Double
    var downloadMbps: Double
    var score: Int
    var grade: String
    var disguiseScore: Int? = nil
}

@MainActor
final class SpeedStore: ObservableObject {
    @Published var exit = ExitInfo()
    @Published var targets: [LatencyTarget] = [
        .init(name: "Google", url: "https://www.google.com/generate_204"),
        .init(name: "YouTube", url: "https://www.youtube.com/generate_204"),
        .init(name: "GitHub", url: "https://github.com/favicon.ico"),
        .init(name: "Cloudflare", url: "https://cp.cloudflare.com/generate_204"),
        .init(name: "Apple", url: "https://www.apple.com/favicon.ico"),
    ]
    @Published var testing = false
    @Published var downloadMbps: Double = 0
    @Published var downloadCurve: [Double] = []
    @Published var gaugeMs: Double = 0
    @Published var webrtcIP: String? = nil
    @Published var webrtcChecked = false
    @Published var history: [HistoryRecord] = []
    @Published var statusText = "点开始测速"
    @Published var streaming: [StreamResult] = []
    @Published var dnsResolvers: [DNSResolver] = []
    @Published var dnsVerdict: String = ""
    @Published var webrtcCandidates: [WebRTCCandidate] = []
    @Published var ports: [PortResult] = []
    @Published var blacklist: [BlacklistSource] = []
    @Published var checklistAnswers: [String: Bool] = [:]

    init() {
        loadHistory()
        if let saved = UserDefaults.standard.dictionary(forKey: "isolationChecklist") as? [String: Bool] {
            checklistAnswers = saved
        }
    }

    var avgMs: Double {
        let v = targets.compactMap { $0.ms }
        return v.isEmpty ? 0 : v.reduce(0, +) / Double(v.count)
    }

    // MARK: 出口信息（多源交叉：ipify / ipwho.is / ipquery / ipapi.is / RIPEstat）
    func fetchExit() async {
        var e = ExitInfo()
        // IPv4 / IPv6 出口
        if let j = await Self.getJSON("https://api.ipify.org?format=json") {
            e.ip = j["ip"] as? String ?? "—"
        }
        if let j = await Self.getJSON("https://api64.ipify.org?format=json"),
           let v6 = j["ip"] as? String, v6.contains(":") {
            e.ipv6 = v6
        } else {
            e.ipv6 = "无（纯 IPv4 出口）"
        }
        guard e.ip != "—" else { exit = e; return }
        e.loaded = true
        async let who = Self.getJSON("https://ipwho.is/\(e.ip)")
        async let query = Self.getJSON("https://api.ipquery.io/\(e.ip)")
        async let apiis = Self.getJSON("https://api.ipapi.is/?q=\(e.ip)")
        async let prefix = Self.getJSON("https://stat.ripe.net/data/prefix-overview/data.json?resource=\(e.ip)")
        async let whois = Self.getJSON("https://stat.ripe.net/data/whois/data.json?resource=\(e.ip)")
        let (jw, jq, ja, jp, jwhois) = await (who, query, apiis, prefix, whois)
        if let j = jw {
            e.country = j["country"] as? String ?? "—"
            e.countryCode = j["country_code"] as? String ?? "—"
            e.region = j["region"] as? String ?? "—"
            e.city = j["city"] as? String ?? "—"
            if let tz = j["timezone"] as? [String: Any] { e.timezone = tz["id"] as? String ?? "—" }
            if let conn = j["connection"] as? [String: Any] {
                e.isp = conn["isp"] as? String ?? "—"
                e.asnOrg = conn["org"] as? String ?? "—"
                e.asnType = conn["type"] as? String ?? "—"
                if let asnNum = (conn["asn"] as? NSNumber)?.intValue {
                    e.asn = "AS\(asnNum) \(e.asnOrg)"
                }
                if e.asnType.lowercased() == "hosting" { e.isDatacenter = true; e.hosting = true }
            }
            e.country2 = e.country; e.city2 = e.city; e.isp2 = e.isp
        }
        if let j = jq {
            if let loc = j["location"] as? [String: Any] {
                e.country2 = loc["country"] as? String ?? e.country2
                if e.countryCode == "—" { e.countryCode = loc["country_code"] as? String ?? "—" }
                e.city2 = loc["city"] as? String ?? e.city2
                if e.country == "—" { e.country = e.country2 }
                if e.city == "—" { e.city = e.city2 }
                if e.region == "—" { e.region = loc["state"] as? String ?? "—" }
                if e.timezone == "—" { e.timezone = loc["timezone"] as? String ?? "—" }
            }
            if let isp = j["isp"] as? [String: Any] {
                e.isp2 = isp["isp"] as? String ?? e.isp2
                if e.isp == "—" { e.isp = e.isp2 }
                if e.asn == "—" { e.asn = isp["asn"] as? String ?? "—" }
            }
            if let risk = j["risk"] as? [String: Any] {
                e.isVPN = risk["is_vpn"] as? Bool ?? false
                e.isTor = risk["is_tor"] as? Bool ?? false
                e.isProxy2 = risk["is_proxy"] as? Bool ?? false
                e.proxy = e.isProxy2
                if (risk["is_datacenter"] as? Bool) == true { e.isDatacenter = true; e.hosting = true }
                e.mobile = risk["is_mobile"] as? Bool ?? false
                e.riskScore = (risk["risk_score"] as? NSNumber)?.intValue
                if let rs = e.riskScore, rs >= 75 { e.isAbuser = true }
            }
        }
        if let j = ja {
            if let host = j["hostname"] as? String, !host.isEmpty { e.reverseDNS = host }
            if let comp = j["company"] as? String, !comp.hasPrefix("Company ") { e.company = comp }
            else if let comp = j["company"] as? [String: Any] { e.company = comp["name"] as? String ?? "—" }
            if e.company == "—" { e.company = e.asnOrg }
            if let asnStr = j["asn"] as? String, e.asn == "—" { e.asn = asnStr }
        }
        // RIPEstat 网段 + RPKI
        var asnNumForRPKI: String? = nil
        if let j = jp, let data = j["data"] as? [String: Any] {
            e.route = data["resource"] as? String ?? "—"
            if let asns = data["asns"] as? [[String: Any]], let first = asns.first {
                if let n = (first["asn"] as? NSNumber)?.intValue { asnNumForRPKI = "AS\(n)" }
                if e.asnOrg == "—" { e.asnOrg = first["holder"] as? String ?? "—" }
            }
            if let block = data["block"] as? [String: Any], e.netName == "—" {
                e.netName = block["desc"] as? String ?? "—"
            }
        }
        if let asnRes = asnNumForRPKI, e.route != "—",
           let j = await Self.getJSON("https://stat.ripe.net/data/rpki-validation/data.json?resource=\(asnRes)&prefix=\(e.route)"),
           let data = j["data"] as? [String: Any] {
            e.rpki = data["status"] as? String ?? "—"
        }
        // RIPEstat whois 注册日期
        if let j = jwhois, let data = j["data"] as? [String: Any],
           let records = data["records"] as? [[[String: Any]]] {
            for record in records {
                for field in record {
                    let key = (field["key"] as? String ?? "").lowercased()
                    let value = field["value"] as? String ?? ""
                    if value.isEmpty { continue }
                    if key == "regdate" || key == "created" { e.regDate = value }
                    if key == "updated" || key == "last-modified" { e.updatedDate = value }
                    if key == "netname" { e.netName = value }
                    if key == "organization" || key == "org-name" {
                        if e.company == "—" { e.company = value }
                    }
                }
            }
        }
        if e.ipv6.contains(":"),
           let j = await Self.getJSON("https://ipwho.is/\(e.ipv6)") {
            e.ipv6Country = j["country"] as? String ?? "—"
            e.ipv6CountryCode = j["country_code"] as? String ?? "—"
        }
        exit = e
    }

    static func getJSON(_ url: String) async -> [String: Any]? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        req.timeoutInterval = 10
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return obj
    }

    // MARK: 延迟
    func testLatency() async {
        for i in targets.indices {
            if let host = URL(string: targets[i].url)?.host {
                targets[i].dnsMs = await Self.dnsResolveMs(host: host)
            }
            var samples: [Double] = []
            for _ in 0..<5 {
                if let ms = await Self.ping(targets[i].url) { samples.append(ms) }
                gaugeMs = samples.last ?? gaugeMs
            }
            targets[i].samples = samples
            if samples.isEmpty {
                targets[i].ms = nil; targets[i].successRate = 0; targets[i].jitter = 0
            } else {
                let sorted = samples.sorted()
                targets[i].ms = sorted[sorted.count / 2]
                targets[i].successRate = Double(samples.count) / 5.0
                let mean = samples.reduce(0, +) / Double(samples.count)
                targets[i].jitter = samples.map { abs($0 - mean) }.reduce(0, +) / Double(samples.count)
            }
        }
        gaugeMs = avgMs
    }

    static func ping(_ url: String) async -> Double? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        req.timeoutInterval = 6
        let start = Date()
        do {
            _ = try await URLSession.shared.data(for: req)
            return Date().timeIntervalSince(start) * 1000
        } catch { return nil }
    }

    // MARK: 下载测速（Cloudflare 分段）
    func testDownload() async {
        downloadCurve = []
        downloadMbps = 0
        let totalBytes = 25_000_000
        guard let u = URL(string: "https://speed.cloudflare.com/__down?bytes=\(totalBytes)") else { return }
        var req = URLRequest(url: u)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        req.timeoutInterval = 30
        let start = Date()
        var received = 0
        var lastMark = Date()
        var lastBytes = 0
        do {
            let (bytes, _) = try await URLSession.shared.bytes(for: req)
            for try await _ in bytes {
                received += 1
                let now = Date()
                if now.timeIntervalSince(lastMark) >= 0.25 {
                    let mbps = Double(received - lastBytes) * 8 / now.timeIntervalSince(lastMark) / 1_000_000
                    downloadCurve.append(mbps)
                    downloadMbps = mbps
                    lastMark = now; lastBytes = received
                }
                if now.timeIntervalSince(start) > 12 { break }
            }
        } catch { }
        let elapsed = Date().timeIntervalSince(start)
        if elapsed > 0, received > 0 {
            downloadMbps = Double(received) * 8 / elapsed / 1_000_000
        }
    }

    // MARK: WebRTC/STUN 出口检测
    func checkWebRTC() async {
        await checkWebRTCDetailed()
    }

    static func stunIP() async -> String? {
        await withCheckedContinuation { cont in
            let host = NWEndpoint.Host("stun.l.google.com")
            let port = NWEndpoint.Port(rawValue: 19302)!
            let conn = NWConnection(host: host, port: port, using: .udp)
            var done = false
            func finish(_ v: String?) {
                if !done { done = true; conn.cancel(); cont.resume(returning: v) }
            }
            conn.stateUpdateHandler = { state in
                if case .ready = state {
                    var req = Data([0x00, 0x01, 0x00, 0x00, 0x21, 0x12, 0xA4, 0x42])
                    req.append(Data((0..<12).map { _ in UInt8.random(in: 0...255) }))
                    conn.send(content: req, completion: .contentProcessed { _ in
                        conn.receiveMessage { data, _, _, _ in
                            guard let data, data.count > 20 else { finish(nil); return }
                            finish(parseStun(data))
                        }
                    })
                } else if case .failed = state { finish(nil) }
            }
            conn.start(queue: .global())
            DispatchQueue.global().asyncAfter(deadline: .now() + 5) { finish(nil) }
        }
    }

    static func parseStun(_ data: Data) -> String? {
        let bytes = [UInt8](data)
        var i = 20
        while i + 4 <= bytes.count {
            let type = Int(bytes[i]) << 8 | Int(bytes[i + 1])
            let len = Int(bytes[i + 2]) << 8 | Int(bytes[i + 3])
            let v = i + 4
            if v + len > bytes.count { break }
            if (type == 0x0020 || type == 0x0001), len >= 8, bytes[v + 1] == 0x01 {
                var ip = [UInt8](bytes[(v + 4)..<(v + 8)])
                if type == 0x0020 {
                    let cookie: [UInt8] = [0x21, 0x12, 0xA4, 0x42]
                    for k in 0..<4 { ip[k] ^= cookie[k] }
                }
                return ip.map(String.init).joined(separator: ".")
            }
            i = v + ((len + 3) / 4) * 4
        }
        return nil
    }

    // MARK: 纯净度评分（透明明细）
    var scoreItems: [ScoreItem] {
        guard exit.loaded else { return [] }
        var items: [ScoreItem] = []
        var base = 60
        items.append(.init(title: "基础分", detail: "所有出口起点", points: base))
        // IP 类型
        if exit.hosting {
            items.append(.init(title: "IP 类型", detail: "机房/托管 IP（hosting=true）", points: -30)); base -= 30
        } else if exit.mobile {
            items.append(.init(title: "IP 类型", detail: "移动网络 IP", points: 10)); base += 10
        } else {
            items.append(.init(title: "IP 类型", detail: "住宅/宽带 IP（非机房）", points: 25)); base += 25
        }
        // 代理标记
        if exit.proxy {
            items.append(.init(title: "代理标记", detail: "已知代理/VPN 出口（proxy=true）", points: -25)); base -= 25
        } else {
            items.append(.init(title: "代理标记", detail: "未被标记为代理", points: 10)); base += 10
        }
        // ASN 信誉
        let ispLow = (exit.isp + " " + exit.asn).lowercased()
        let homeISPs = ["comcast", "cox", "at&t", "centurylink", "charter", "spectrum", "verizon", "chunghwa", "hinet", "kt ", "sk broadband", "lg u+", "ntt", "softbank", "kddi", "china telecom", "china unicom", "china mobile", "hkt", "singtel", "starhub"]
        let dcASNs = ["amazon", "google", "microsoft", "cloudflare", "digitalocean", "linode", "vultr", "ovh", "hetzner", "oracle", "alibaba", "tencent", "sakura", "contabo", "m247", "datacamp"]
        if homeISPs.contains(where: { ispLow.contains($0) }) {
            items.append(.init(title: "ASN 信誉", detail: "知名家宽运营商 \(exit.isp)", points: 10)); base += 10
        } else if dcASNs.contains(where: { ispLow.contains($0) }) {
            items.append(.init(title: "ASN 信誉", detail: "机房/云厂商 ASN \(exit.isp)", points: -15)); base -= 15
        } else {
            items.append(.init(title: "ASN 信誉", detail: "普通运营商 \(exit.isp)", points: 0))
        }
        // 地理一致性
        if exit.country2 != "—" {
            if exit.country == exit.country2 {
                items.append(.init(title: "地理一致性", detail: "双源国家一致（\(exit.country)）", points: 5)); base += 5
            } else {
                items.append(.init(title: "地理一致性", detail: "双源国家不一致：\(exit.country) vs \(exit.country2)", points: -10)); base -= 10
            }
        }
        if exit.isVPN { items.append(.init(title: "VPN 标记", detail: "ipapi.is 标记为 VPN 出口", points: -20)); base -= 20 }
        if exit.isTor { items.append(.init(title: "Tor 标记", detail: "Tor 出口节点", points: -30)); base -= 30 }
        if exit.isAbuser { items.append(.init(title: "滥用记录", detail: "ipapi.is 标记近期滥用", points: -20)); base -= 20 }
        if exit.isDatacenter && !exit.hosting { items.append(.init(title: "机房标记", detail: "ipapi.is 标记数据中心", points: -15)); base -= 15 }
        // WebRTC
        if webrtcChecked {
            if let w = webrtcIP {
                if w == exit.ip {
                    items.append(.init(title: "WebRTC 泄露", detail: "STUN 出口与当前 IP 一致，无泄露", points: 5)); base += 5
                } else {
                    items.append(.init(title: "WebRTC 泄露", detail: "STUN 出口 \(w) 与当前 IP 不同，可能泄露真实 IP", points: -20)); base -= 20
                }
            } else {
                items.append(.init(title: "WebRTC 泄露", detail: "STUN 无响应（UDP 被拦，防漏生效）", points: 5)); base += 5
            }
        }
        _ = base
        let explanations: [String: String] = [
            "基础分": "所有出口的起点分，之后按住宅/机房、代理标记、ASN 信誉等逐项加减，封顶 100、下限 0。等级：珍藏≥90、合格≥75、一般≥55、高危<55。",
            "IP 类型": "住宅/宽带 IP 最接近真实用户，风控最宽松；机房 IP 一眼被识别为服务器，注册、登录、流媒体都容易被拦。移动 IP 居中。",
            "代理标记": "被公开代理/VPN 数据库收录的出口，平台可直接识别并限流或封号；未标记说明还没进公开名单。",
            "ASN 信誉": "知名家宽运营商（Comcast、Cox、中华电信、KT 等）的网段信誉最好；云厂商/机房 ASN（Amazon、Google、Hetzner 等）默认按服务器对待。",
            "地理一致性": "两个独立数据库对国家判断一致，说明定位稳定；不一致常见于新网段、 anycast 或数据库过期，风控会多看一眼。",
            "VPN 标记": "被标记为 VPN 出口的 IP，流媒体和 AI 服务常按地区政策拦截。",
            "Tor 标记": "Tor 出口节点滥用记录多，绝大多数平台直接拒绝。",
            "滥用记录": "近期有垃圾邮件、扫描、撞库等滥用举报，登录主力账号风险高。",
            "机房标记": "数据中心网段，即使没被标 hosting，也按服务器 IP 对待。",
            "WebRTC 泄露": "浏览器/客户端 WebRTC 的 STUN 请求可能绕过代理暴露真实 IP；STUN 出口与当前出口一致或 UDP 被拦，才算防漏生效。",
        ]
        for idx in items.indices {
            items[idx].explanation = explanations[items[idx].title] ?? ""
        }
        return items
    }

    var score: Int {
        max(0, min(100, scoreItems.reduce(0) { $0 + $1.points }))
    }
    var grade: String {
        switch score {
        case 90...100: return "珍藏"
        case 75..<90: return "合格"
        case 55..<75: return "一般"
        default: return "高危"
        }
    }

    // MARK: 全流程
    func runAll() async {
        guard !testing else { return }
        testing = true
        statusText = "查出口…"
        await fetchExit()
        statusText = "测延迟…"
        await testLatency()
        statusText = "测下载…"
        await testDownload()
        statusText = "查 WebRTC 泄露…"
        await checkWebRTC()
        statusText = "查流媒体解锁…"
        await checkStreaming()
        statusText = "查 DNS 泄露…"
        await checkDNSLeak()
        statusText = "查端口可用性…"
        await checkPorts()
        statusText = "查黑名单多源…"
        await checkBlacklist()
        statusText = "评估伪装度…"
        await checkDisguise()
        statusText = "全面体检完成"
        testing = false
        let rec = HistoryRecord(date: Date(), ip: exit.ip,
                                location: "\(exit.country) \(exit.city)",
                                avgMs: avgMs, downloadMbps: downloadMbps,
                                score: score, grade: grade, disguiseScore: disguiseScore)
        history.insert(rec, at: 0)
        if history.count > 100 { history = Array(history.prefix(100)) }
        saveHistory()
    }

    func loadHistory() {
        if let data = UserDefaults.standard.data(forKey: "history"),
           let recs = try? JSONDecoder().decode([HistoryRecord].self, from: data) {
            history = recs
        }
    }
    func saveHistory() {
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: "history")
        }
    }
    func clearHistory() { history = []; saveHistory() }
}
