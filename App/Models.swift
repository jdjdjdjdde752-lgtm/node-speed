import Foundation
import Network

struct ExitInfo {
    var ip = "—", country = "—", city = "—", region = "—"
    var isp = "—", asn = "—", timezone = "—"
    var hosting = false, proxy = false, mobile = false
    var country2 = "—", city2 = "—", isp2 = "—"
    var company = "—", asnOrg = "—", asnType = "—", route = "—", rpki = "—"
    var isVPN = false, isTor = false, isProxy2 = false, isDatacenter = false, isAbuser = false
    var loaded = false
}

struct LatencyTarget: Identifiable {
    let id = UUID()
    let name: String
    let url: String
    var ms: Double? = nil
    var successRate: Double = 0
    var jitter: Double = 0
}

struct ScoreItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let points: Int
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

    init() { loadHistory() }

    var avgMs: Double {
        let v = targets.compactMap { $0.ms }
        return v.isEmpty ? 0 : v.reduce(0, +) / Double(v.count)
    }

    // MARK: 出口信息（双源交叉）
    func fetchExit() async {
        async let a = Self.getJSON("https://ip-api.com/json/?fields=status,country,regionName,city,timezone,isp,org,as,query,hosting,proxy,mobile")
        async let b = Self.getJSON("https://ipwho.is/")
        async let c = Self.getJSON("https://api.ipapi.is/")
        let (ja, jb, jc) = await (a, b, c)
        var e = ExitInfo()
        if let j = ja {
            e.ip = j["query"] as? String ?? "—"
            e.country = j["country"] as? String ?? "—"
            e.region = j["regionName"] as? String ?? "—"
            e.city = j["city"] as? String ?? "—"
            e.timezone = j["timezone"] as? String ?? "—"
            e.isp = j["isp"] as? String ?? "—"
            e.asn = j["as"] as? String ?? "—"
            e.hosting = j["hosting"] as? Bool ?? false
            e.proxy = j["proxy"] as? Bool ?? false
            e.mobile = j["mobile"] as? Bool ?? false
            e.loaded = true
        }
        if let j = jb {
            if e.ip == "—" { e.ip = j["ip"] as? String ?? "—"; e.loaded = true }
            e.country2 = j["country"] as? String ?? "—"
            e.city2 = j["city"] as? String ?? "—"
            if let conn = j["connection"] as? [String: Any] {
                e.isp2 = conn["isp"] as? String ?? "—"
            }
            if e.timezone == "—", let tz = j["timezone"] as? [String: Any] {
                e.timezone = tz["id"] as? String ?? "—"
            }
        }
        if let j = jc {
            e.isVPN = j["is_vpn"] as? Bool ?? false
            e.isTor = j["is_tor"] as? Bool ?? false
            e.isProxy2 = j["is_proxy"] as? Bool ?? false
            e.isDatacenter = j["is_datacenter"] as? Bool ?? false
            e.isAbuser = j["is_abuser"] as? Bool ?? false
            if let comp = j["company"] as? [String: Any] {
                e.company = comp["name"] as? String ?? "—"
            }
            if let asn = j["asn"] as? [String: Any] {
                e.asnOrg = asn["org"] as? String ?? "—"
                e.asnType = asn["type"] as? String ?? "—"
                e.route = asn["route"] as? String ?? "—"
                e.rpki = asn["rpki_status"] as? String ?? "—"
            }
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
            var samples: [Double] = []
            for _ in 0..<5 {
                if let ms = await Self.ping(targets[i].url) { samples.append(ms) }
                gaugeMs = samples.last ?? gaugeMs
            }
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
        webrtcChecked = false
        webrtcIP = await Self.stunIP()
        webrtcChecked = true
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
        statusText = "完成"
        testing = false
        let rec = HistoryRecord(date: Date(), ip: exit.ip,
                                location: "\(exit.country) \(exit.city)",
                                avgMs: avgMs, downloadMbps: downloadMbps,
                                score: score, grade: grade)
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
