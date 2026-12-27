import Foundation
import Network
import Darwin

struct StreamResult: Identifiable {
    let id = UUID()
    var name: String
    var status: String = "未检测"   // 可用 / 可达 / 受限 / 不可达 / 未知
    var region: String = "—"
    var evidence: String = ""
    var ms: Double? = nil
}

struct DNSResolver: Identifiable {
    let id = UUID()
    var ip: String
    var country: String
    var isp: String
}

struct WebRTCCandidate: Identifiable {
    let id = UUID()
    var server: String
    var mapped: String      // ip:port 或 无响应
    var verdict: String
}

struct PortResult: Identifiable {
    let id = UUID()
    var name: String
    var target: String
    var open: Bool? = nil   // nil = 未知
    var ms: Double? = nil
    var note: String = ""
}

struct BlacklistSource: Identifiable {
    let id = UUID()
    var name: String
    var result: String
    var url: String
}

extension SpeedStore {

    // MARK: 通用抓取（状态码 + 最终URL + 正文片段）
    struct PageFetch { var status: Int; var finalURL: String; var body: String; var ms: Double }
    static func fetchPage(_ url: String, timeout: Double = 9) async -> PageFetch? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        req.timeoutInterval = timeout
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        req.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        let start = Date()
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let http = resp as? HTTPURLResponse
            let body = String(decoding: data.prefix(300_000), as: UTF8.self).lowercased()
            return PageFetch(status: http?.statusCode ?? 0,
                             finalURL: resp.url?.absoluteString ?? url,
                             body: body,
                             ms: Date().timeIntervalSince(start) * 1000)
        } catch { return nil }
    }

    static func regexFirst(_ pattern: String, _ text: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let ns = text as NSString
        guard let m = re.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              m.numberOfRanges > 1 else { return nil }
        return ns.substring(with: m.range(at: 1))
    }

    // MARK: 1. 流媒体 / AI 解锁检测
    func checkStreaming() async {
        var results: [StreamResult] = []

        // Netflix
        if let f = await Self.fetchPage("https://www.netflix.com/title/80018499") {
            var r = StreamResult(name: "Netflix", ms: f.ms)
            if f.body.contains("not available") || f.body.contains("unavailable") || f.status == 403 {
                r.status = "受限"; r.evidence = "HTTP \(f.status)，页面含不可用提示"
            } else if f.status == 200 {
                r.status = "可达"
                r.region = Self.regexFirst(#"netflix\.com/([a-z]{2})[-/]"#, f.finalURL) ?? "未知"
                r.evidence = "HTTP 200，最终地址 \(f.finalURL.prefix(60))；能否播放片库需登录确认"
            } else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "Netflix", status: "不可达", evidence: "请求超时/失败")) }

        // YouTube Premium
        if let f = await Self.fetchPage("https://www.youtube.com/premium") {
            var r = StreamResult(name: "YouTube Premium", ms: f.ms)
            r.region = Self.regexFirst(#""gl"\s*:\s*"([A-Z]{2})""#, f.body)?.uppercased() ?? "未知"
            if f.body.contains("premium is not available") || f.body.contains("not available in your country") {
                r.status = "受限"; r.evidence = "页面提示该地区不支持 Premium"
            } else if f.status == 200 {
                r.status = "可用"; r.evidence = "HTTP 200，页面地区 GL=\(r.region)"
            } else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "YouTube Premium", status: "不可达", evidence: "请求超时/失败")) }

        // Disney+
        if let f = await Self.fetchPage("https://www.disneyplus.com/") {
            var r = StreamResult(name: "Disney+", ms: f.ms)
            r.region = Self.regexFirst(#"disneyplus\.com/([a-z]{2}-[a-z]{2})"#, f.finalURL) ?? "未知"
            if f.body.contains("not available in your region") || f.body.contains("unavailable in your") {
                r.status = "受限"; r.evidence = "页面提示地区不可用"
            } else if f.status == 200 {
                r.status = "可达"; r.evidence = "HTTP 200，跳转地区 \(r.region)；播放需登录确认"
            } else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "Disney+", status: "不可达", evidence: "请求超时/失败")) }

        // ChatGPT
        if let f = await Self.fetchPage("https://chatgpt.com/") {
            var r = StreamResult(name: "ChatGPT", ms: f.ms)
            if f.body.contains("unsupported_country") || f.body.contains("not available in your country") || f.body.contains("unavailable in your region") {
                r.status = "受限"; r.evidence = "页面含地区不支持提示"
            } else if f.status == 200 {
                r.status = "可达"; r.evidence = "HTTP 200，未见地区拦截提示"
            } else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "ChatGPT", status: "不可达", evidence: "请求超时/失败")) }

        // OpenAI API（401 = 可达需Key，403含unsupported = 地区受限）
        if let f = await Self.fetchPage("https://api.openai.com/v1/models") {
            var r = StreamResult(name: "OpenAI API", ms: f.ms)
            if f.status == 401 { r.status = "可用"; r.evidence = "HTTP 401（需 API Key，说明地区放行）" }
            else if f.body.contains("unsupported") || f.status == 403 { r.status = "受限"; r.evidence = "HTTP \(f.status)，疑似地区拦截" }
            else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "OpenAI API", status: "不可达", evidence: "请求超时/失败")) }

        // Claude
        if let f = await Self.fetchPage("https://claude.ai/") {
            var r = StreamResult(name: "Claude", ms: f.ms)
            if f.body.contains("not available") || f.body.contains("unsupported") || f.finalURL.contains("unavailable") {
                r.status = "受限"; r.evidence = "页面/跳转含不可用提示"
            } else if f.status == 200 {
                r.status = "可达"; r.evidence = "HTTP 200，未见地区拦截提示"
            } else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "Claude", status: "不可达", evidence: "请求超时/失败")) }

        // TikTok
        if let f = await Self.fetchPage("https://www.tiktok.com/") {
            var r = StreamResult(name: "TikTok", ms: f.ms)
            r.region = Self.regexFirst(#""region"\s*:\s*"([A-Z]{2})""#, f.body)?.uppercased() ?? "未知"
            if f.status == 200 { r.status = "可达"; r.evidence = "HTTP 200，页面地区 \(r.region)" }
            else if f.status == 403 { r.status = "受限"; r.evidence = "HTTP 403" }
            else { r.status = "未知"; r.evidence = "HTTP \(f.status)" }
            results.append(r)
        } else { results.append(StreamResult(name: "TikTok", status: "不可达", evidence: "请求超时/失败")) }

        streaming = results
    }

    // MARK: 2. DNS 泄露检测（bash.ws 触发 + Cloudflare trace 对照，拿不到标未知）
    func checkDNSLeak() async {
        dnsResolvers = []
        dnsVerdict = "检测中…"
        let testID = String(Int.random(in: 1_000_000...9_999_999))
        // 触发唯一子域名解析，让 bash.ws 记录实际递归解析器
        for i in 1...8 {
            _ = await Self.fetchPage("https://\(i).\(testID).bash.ws/", timeout: 3)
        }
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        var found: [DNSResolver] = []
        if let f = await Self.fetchPage("https://bash.ws/dnsleak/test/\(testID)") {
            if let data = f.body.data(using: .utf8),
               let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
                for e in arr where (e["type"] as? String) == "dns" {
                    found.append(DNSResolver(ip: e["ip"] as? String ?? "—",
                                             country: e["country_name"] as? String ?? "—",
                                             isp: e["isp"] as? String ?? "—"))
                }
            }
        }
        // Cloudflare trace 对照出口
        var traceNote = ""
        if let f = await Self.fetchPage("https://1.1.1.1/cdn-cgi/trace") {
            let loc = Self.regexFirst(#"loc=([A-Z]{2})"#, f.body) ?? "?"
            let ip = Self.regexFirst(#"ip=([0-9a-fA-F.:]+)"#, f.body) ?? "?"
            traceNote = "Cloudflare trace 出口 \(ip)（\(loc)）"
        }
        dnsResolvers = found
        if found.isEmpty {
            dnsVerdict = "未知：bash.ws 未返回解析器列表（可能被代理 DNS 拦截或服务无响应）。\(traceNote)。建议点下方跳转 dnsleaktest.com 手动确认：解析器国家/运营商应与出口一致，若出现本地运营商即泄露。"
        } else {
            let countries = Set(found.map { $0.country })
            dnsVerdict = "共 \(found.count) 个解析器，国家：\(countries.joined(separator: "、"))。\(traceNote)。与出口归属地（\(exit.country)）不一致时可能 DNS 泄露或用了远程 DNS。"
        }
    }

    // MARK: 3. WebRTC 详细（多 STUN 服务器逐条）
    func checkWebRTCDetailed() async {
        webrtcChecked = false
        let servers: [(String, String, UInt16)] = [
            ("Google STUN", "stun.l.google.com", 19302),
            ("Cloudflare STUN", "stun.cloudflare.com", 3478),
            ("Twilio STUN", "global.stun.twilio.com", 3478),
        ]
        var cands: [WebRTCCandidate] = []
        for (name, host, port) in servers {
            let mapped = await Self.stunMapped(host: host, port: port)
            let verdict: String
            if let m = mapped {
                let ipOnly = m.split(separator: ":").first.map(String.init) ?? m
                verdict = (ipOnly == exit.ip) ? "与出口一致，无泄露" : "与出口不同，可能泄露真实 IP"
                cands.append(WebRTCCandidate(server: "\(name) \(host):\(port)", mapped: m, verdict: verdict))
            } else {
                cands.append(WebRTCCandidate(server: "\(name) \(host):\(port)", mapped: "无响应", verdict: "UDP 被拦，防漏生效"))
            }
        }
        webrtcCandidates = cands
        webrtcIP = cands.first(where: { $0.mapped != "无响应" })?.mapped.split(separator: ":").first.map(String.init)
        webrtcChecked = true
    }

    static func stunMapped(host: String, port: UInt16) async -> String? {
        await withCheckedContinuation { cont in
            let conn = NWConnection(host: NWEndpoint.Host(host),
                                    port: NWEndpoint.Port(rawValue: port)!,
                                    using: .udp)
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
                            finish(parseStunMapped(data))
                        }
                    })
                } else if case .failed = state { finish(nil) }
            }
            conn.start(queue: .global())
            DispatchQueue.global().asyncAfter(deadline: .now() + 5) { finish(nil) }
        }
    }

    static func parseStunMapped(_ data: Data) -> String? {
        let bytes = [UInt8](data)
        var i = 20
        while i + 4 <= bytes.count {
            let type = Int(bytes[i]) << 8 | Int(bytes[i + 1])
            let len = Int(bytes[i + 2]) << 8 | Int(bytes[i + 3])
            let v = i + 4
            if v + len > bytes.count { break }
            if (type == 0x0020 || type == 0x0001), len >= 8, bytes[v + 1] == 0x01 {
                var port = Int(bytes[v + 2]) << 8 | Int(bytes[v + 3])
                var ip = [UInt8](bytes[(v + 4)..<(v + 8)])
                if type == 0x0020 {
                    port ^= 0x2112
                    let cookie: [UInt8] = [0x21, 0x12, 0xA4, 0x42]
                    for k in 0..<4 { ip[k] ^= cookie[k] }
                }
                return ip.map(String.init).joined(separator: ".") + ":\(port)"
            }
            i = v + ((len + 3) / 4) * 4
        }
        return nil
    }

    // MARK: 4. 端口 / 协议可用性
    func checkPorts() async {
        let tcpTargets: [(String, String, UInt16, String)] = [
            ("HTTPS 443", "www.google.com", 443, "网页/大多数代理入口"),
            ("HTTP 80", "example.com", 80, "明文网页"),
            ("DNS over TCP 53", "one.one.one.one", 53, "传统 DNS（TCP）"),
            ("DNS over TLS 853", "dns.google", 853, "DoT 加密 DNS"),
            ("SSH 22", "github.com", 22, "Git SSH / 远程登录"),
        ]
        var results: [PortResult] = []
        for (name, host, port, note) in tcpTargets {
            let (open, ms) = await Self.tcpConnect(host: host, port: port)
            results.append(PortResult(name: name, target: "\(host):\(port)", open: open, ms: ms, note: note))
        }
        // UDP / WireGuard 提示：以 STUN UDP 是否有响应为据，不编造 WG 握手结果
        let udpOK = webrtcCandidates.contains { $0.mapped != "无响应" }
        results.append(PortResult(
            name: "UDP 出站（WireGuard 参考）",
            target: "STUN 3478/19302",
            open: webrtcChecked ? udpOK : nil,
            ms: nil,
            note: udpOK ? "UDP 可出站，WireGuard（常用 51820/UDP）大概率可连，具体看服务端端口"
                        : "UDP 无响应，WireGuard 直连可能被拦，建议走 TCP/443 入口"))
        ports = results
    }

    static func tcpConnect(host: String, port: UInt16) async -> (Bool, Double?) {
        await withCheckedContinuation { cont in
            let conn = NWConnection(host: NWEndpoint.Host(host),
                                    port: NWEndpoint.Port(rawValue: port)!,
                                    using: .tcp)
            var done = false
            let start = Date()
            func finish(_ v: (Bool, Double?)) {
                if !done { done = true; conn.cancel(); cont.resume(returning: v) }
            }
            conn.stateUpdateHandler = { state in
                switch state {
                case .ready: finish((true, Date().timeIntervalSince(start) * 1000))
                case .failed, .cancelled: finish((false, nil))
                default: break
                }
            }
            conn.start(queue: .global())
            DispatchQueue.global().asyncAfter(deadline: .now() + 6) { finish((false, nil)) }
        }
    }

    // MARK: 5. 黑名单 / IP 历史多源
    func checkBlacklist() async {
        var sources: [BlacklistSource] = []
        // ipquery 风险（免费源，真查）
        if exit.ip != "—", let j = await Self.getJSON("https://api.ipquery.io/\(exit.ip)"),
           let risk = j["risk"] as? [String: Any] {
            let score = (risk["risk_score"] as? NSNumber)?.intValue ?? -1
            let flags = ["is_vpn", "is_tor", "is_proxy", "is_datacenter", "is_mobile"]
                .filter { (risk[$0] as? Bool) == true }
                .map { $0.replacingOccurrences(of: "is_", with: "") }
            sources.append(BlacklistSource(
                name: "ipquery.io 风险",
                result: "risk_score \(score < 0 ? "未知" : "\(score)")，标记：\(flags.isEmpty ? "无" : flags.joined(separator: "/"))",
                url: "https://ipquery.io/"))
        } else {
            sources.append(BlacklistSource(name: "ipquery.io 风险", result: "查询失败，未知", url: "https://ipquery.io/"))
        }
        // ipapi.is 滥用标记（已在出口信息里）
        sources.append(BlacklistSource(
            name: "ipapi.is 滥用/VPN/Tor",
            result: "滥用 \(exit.isAbuser ? "有标记" : "无") · VPN \(exit.isVPN ? "是" : "否") · Tor \(exit.isTor ? "是" : "否") · 机房 \(exit.isDatacenter ? "是" : "否")",
            url: "https://ipapi.is/"))
        // 需网页/密钥的源：跳转查询，不编造
        let ip = exit.ip
        sources.append(BlacklistSource(name: "AbuseIPDB 举报记录", result: "跳转查询（需网页确认）", url: "https://www.abuseipdb.com/check/\(ip)"))
        sources.append(BlacklistSource(name: "Scamalytics 欺诈分", result: "跳转查询", url: "https://scamalytics.com/ip/\(ip)"))
        sources.append(BlacklistSource(name: "IPQS 欺诈分", result: "跳转查询（75+留意/85+高风险/90+滥用）", url: "https://www.ipqualityscore.com/free-ip-lookup-proxy-vpn-test/lookup/\(ip)"))
        sources.append(BlacklistSource(name: "CleanIP 纯净度", result: "跳转对照", url: "https://cleanip.io/"))
        sources.append(BlacklistSource(name: "VirusTotal IP 信誉", result: "跳转查询", url: "https://www.virustotal.com/gui/ip-address/\(ip)"))
        blacklist = sources
    }

    // MARK: DNS 解析耗时（getaddrinfo 实测）
    static func dnsResolveMs(host: String) async -> Double? {
        await withCheckedContinuation { cont in
            DispatchQueue.global().async {
                var hints = addrinfo()
                hints.ai_family = AF_UNSPEC
                hints.ai_socktype = SOCK_STREAM
                var res: UnsafeMutablePointer<addrinfo>? = nil
                let start = Date()
                let rc = getaddrinfo(host, "443", &hints, &res)
                let ms = Date().timeIntervalSince(start) * 1000
                if let res { freeaddrinfo(res) }
                cont.resume(returning: rc == 0 ? ms : nil)
            }
        }
    }

    // MARK: 6. 全面体检报告文本
    var reportText: String {
        var lines: [String] = []
        lines.append("【节点全面体检报告】\(Date().formatted(date: .abbreviated, time: .shortened))")
        lines.append("出口 IP：\(exit.ip)  IPv6：\(exit.ipv6)")
        lines.append("归属地：\(exit.country) \(exit.region) \(exit.city) · 时区 \(exit.timezone)")
        lines.append("运营商：\(exit.isp) · ASN：\(exit.asn)（\(exit.asnType)）")
        lines.append("企业归属：\(exit.company) · 网段：\(exit.route) · RPKI：\(exit.rpki)")
        lines.append("反向 DNS：\(exit.reverseDNS) · 网段注册：\(exit.regDate)")
        lines.append("纯净度：\(score)/100（\(grade)）")
        for item in scoreItems {
            lines.append("  \(item.title)：\(item.points > 0 ? "+" : "")\(item.points)（\(item.detail)）")
        }
        lines.append("平均延迟：\(Int(avgMs)) ms · 下载：\(String(format: "%.1f", downloadMbps)) Mbps")
        for t in targets {
            if let ms = t.ms {
                lines.append("  \(t.name)：\(Int(ms)) ms（最快 \(Int(t.samples.min() ?? ms)) / 最慢 \(Int(t.samples.max() ?? ms))，DNS \(t.dnsMs.map { "\(Int($0)) ms" } ?? "未知")，成功 \(Int(t.successRate * 100))%）")
            } else {
                lines.append("  \(t.name)：超时")
            }
        }
        if !streaming.isEmpty {
            lines.append("流媒体/AI 解锁：")
            for s in streaming { lines.append("  \(s.name)：\(s.status)（地区 \(s.region)，\(s.evidence)）") }
        }
        if !dnsVerdict.isEmpty { lines.append("DNS 泄露：\(dnsVerdict)") }
        if !webrtcCandidates.isEmpty {
            lines.append("WebRTC 候选：")
            for c in webrtcCandidates { lines.append("  \(c.server) → \(c.mapped)（\(c.verdict)）") }
        }
        if !ports.isEmpty {
            lines.append("端口可用性：")
            for p in ports {
                let st = p.open == nil ? "未知" : (p.open! ? "通" : "不通")
                lines.append("  \(p.name) \(p.target)：\(st)\(p.ms.map { " \(Int($0)) ms" } ?? "")")
            }
        }
        if !blacklist.isEmpty {
            lines.append("黑名单多源：")
            for b in blacklist { lines.append("  \(b.name)：\(b.result)") }
        }
        if !disguiseItems.isEmpty {
            lines.append("伪装度：\(disguiseScore)/100（\(disguiseGrade)）")
            lines.append("  系统环境：时区 \(systemTimeZoneID) · 地区 \(systemRegionCode) · 语言 \(systemLanguageCode) · 屏幕 \(screenText) · \(deviceText)")
            for item in disguiseItems {
                lines.append("  \(item.title)：\(item.points > 0 ? "+" : "")\(item.points)（\(item.detail)）")
                if item.points < 0 { lines.append("    修复：\(item.advice)") }
            }
        }
        lines.append("账号隔离体检（自检清单，已答 \(checklistAnsweredCount)/\(isolationChecklist.count)）：\(checklistRiskLevel)，风险指数 \(checklistRiskIndex)")
        lines.append("  说明：App 无法直接读取 Chrome Profile 数据，以下为自检勾选结果，不代表读到了封号记录。")
        for item in isolationChecklist {
            if let ans = checklistAnswers[item.id] {
                let risky = ans == item.riskyAnswer
                lines.append("  \(item.title) \(ans ? "是" : "否")\(risky ? "（风险 +\(item.weight)）" : "")")
                if risky { lines.append("    建议：\(item.advice)") }
            } else {
                lines.append("  \(item.title) 未答")
            }
        }
        lines.append("—— 节点测速 v1.2.0 · 作者小杜")
        return lines.joined(separator: "\n")
    }
}
