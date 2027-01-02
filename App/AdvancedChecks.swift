import Foundation
import Network
import Darwin

struct StreamResult: Identifiable {
    let id = UUID()
    var name: String
    var statusCode: String = "unknown"   // available / reachable / restricted / unreachable / unknown
    var region: String = "—"
    var evidenceKey: LKey? = nil
    var evidenceArgs: [String] = []
    var ms: Double? = nil
    var status: String {
        switch statusCode {
        case "available": return L10n.t(.statusAvailable)
        case "reachable": return L10n.t(.statusReachable)
        case "restricted": return L10n.t(.statusRestricted)
        case "unreachable": return L10n.t(.statusUnreachable)
        default: return L10n.t(.statusUnknown)
        }
    }
    var regionDisplay: String { region == "未知" ? L10n.t(.unknown) : region }
    var evidence: String {
        guard let k = evidenceKey else { return "" }
        let args = evidenceArgs.map { $0 == "未知" ? L10n.t(.unknown) : $0 }
        return String(format: L10n.t(k), arguments: args.map { $0 as CVarArg })
    }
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
    var mapped: String      // ip:port 或内部哨兵 "无响应"
    var verdictCode: Int    // 0 一致 1 不同 2 UDP 被拦
    var mappedDisplay: String { mapped == "无响应" ? L10n.t(.noResponse) : mapped }
    var verdict: String {
        switch verdictCode {
        case 0: return L10n.t(.verdictSame)
        case 1: return L10n.t(.verdictDiff)
        default: return L10n.t(.verdictBlocked)
        }
    }
}

struct PortResult: Identifiable {
    let id = UUID()
    var name: String
    var nameKey: LKey? = nil
    var target: String
    var open: Bool? = nil   // nil = 未知
    var ms: Double? = nil
    var noteKey: LKey? = nil
    var displayName: String { nameKey.map { L10n.t($0) } ?? name }
    var note: String { noteKey.map { L10n.t($0) } ?? "" }
}

struct BlacklistSource: Identifiable {
    let id = UUID()
    var nameKey: LKey
    var resultKey: LKey
    var resultArgs: [String] = []
    var url: String
    var name: String { L10n.t(nameKey) }
    var result: String {
        let args = resultArgs.map { a -> String in
            if a.hasPrefix("key:"), let k = LKey(rawValue: String(a.dropFirst(4))) { return L10n.t(k) }
            return a
        }
        return String(format: L10n.t(resultKey), arguments: args.map { $0 as CVarArg })
    }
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
                r.statusCode = "restricted"; r.evidenceKey = .evHTTPUnavailable; r.evidenceArgs = ["\(f.status)"]
            } else if f.status == 200 {
                r.statusCode = "reachable"
                r.region = Self.regexFirst(#"netflix\.com/([a-z]{2})[-/]"#, f.finalURL) ?? "未知"
                r.evidenceKey = .evNetflixOK; r.evidenceArgs = [String(f.finalURL.prefix(60))]
            } else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "Netflix", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        // YouTube Premium
        if let f = await Self.fetchPage("https://www.youtube.com/premium") {
            var r = StreamResult(name: "YouTube Premium", ms: f.ms)
            r.region = Self.regexFirst(#""gl"\s*:\s*"([A-Z]{2})""#, f.body)?.uppercased() ?? "未知"
            if f.body.contains("premium is not available") || f.body.contains("not available in your country") {
                r.statusCode = "restricted"; r.evidenceKey = .evPremiumUnavailable
            } else if f.status == 200 {
                r.statusCode = "available"; r.evidenceKey = .evPremiumOK; r.evidenceArgs = [r.region]
            } else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "YouTube Premium", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        // Disney+
        if let f = await Self.fetchPage("https://www.disneyplus.com/") {
            var r = StreamResult(name: "Disney+", ms: f.ms)
            r.region = Self.regexFirst(#"disneyplus\.com/([a-z]{2}-[a-z]{2})"#, f.finalURL) ?? "未知"
            if f.body.contains("not available in your region") || f.body.contains("unavailable in your") {
                r.statusCode = "restricted"; r.evidenceKey = .evDisneyRestricted
            } else if f.status == 200 {
                r.statusCode = "reachable"; r.evidenceKey = .evDisneyOK; r.evidenceArgs = [r.region]
            } else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "Disney+", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        // ChatGPT
        if let f = await Self.fetchPage("https://chatgpt.com/") {
            var r = StreamResult(name: "ChatGPT", ms: f.ms)
            if f.body.contains("unsupported_country") || f.body.contains("not available in your country") || f.body.contains("unavailable in your region") {
                r.statusCode = "restricted"; r.evidenceKey = .evRegionUnsupported
            } else if f.status == 200 {
                r.statusCode = "reachable"; r.evidenceKey = .evNoRegionBlock
            } else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "ChatGPT", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        // OpenAI API（401 = 可达需Key，403含unsupported = 地区受限）
        if let f = await Self.fetchPage("https://api.openai.com/v1/models") {
            var r = StreamResult(name: "OpenAI API", ms: f.ms)
            if f.status == 401 { r.statusCode = "available"; r.evidenceKey = .evOpenAI401 }
            else if f.body.contains("unsupported") || f.status == 403 { r.statusCode = "restricted"; r.evidenceKey = .evOpenAIRestricted; r.evidenceArgs = ["\(f.status)"] }
            else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "OpenAI API", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        // Claude
        if let f = await Self.fetchPage("https://claude.ai/") {
            var r = StreamResult(name: "Claude", ms: f.ms)
            if f.body.contains("not available") || f.body.contains("unsupported") || f.finalURL.contains("unavailable") {
                r.statusCode = "restricted"; r.evidenceKey = .evClaudeRestricted
            } else if f.status == 200 {
                r.statusCode = "reachable"; r.evidenceKey = .evNoRegionBlock
            } else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "Claude", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        // TikTok
        if let f = await Self.fetchPage("https://www.tiktok.com/") {
            var r = StreamResult(name: "TikTok", ms: f.ms)
            r.region = Self.regexFirst(#""region"\s*:\s*"([A-Z]{2})""#, f.body)?.uppercased() ?? "未知"
            if f.status == 200 { r.statusCode = "reachable"; r.evidenceKey = .evTikTokOK; r.evidenceArgs = [r.region] }
            else if f.status == 403 { r.statusCode = "restricted"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["403"] }
            else { r.statusCode = "unknown"; r.evidenceKey = .evHTTPOnly; r.evidenceArgs = ["\(f.status)"] }
            results.append(r)
        } else { results.append(StreamResult(name: "TikTok", statusCode: "unreachable", evidenceKey: .evTimeout)) }

        streaming = results
    }

    // MARK: 2. DNS 泄露检测（bash.ws 触发 + Cloudflare trace 对照，拿不到标未知）
    var dnsVerdict: String {
        let trace = dnsTraceIP.isEmpty ? "" : L10n.tf(.dnsTrace, dnsTraceIP, dnsTraceLoc)
        switch dnsVerdictKind {
        case 1: return L10n.t(.dnsChecking)
        case 2: return L10n.tf(.dnsUnknownVerdict, trace)
        case 3:
            let countries = Set(dnsResolvers.map { $0.country }).sorted()
                .joined(separator: L10n.t(.listSeparator))
            return L10n.tf(.dnsFoundVerdict, dnsResolvers.count, countries, trace, exit.country)
        default: return ""
        }
    }
    func checkDNSLeak() async {
        dnsResolvers = []
        dnsVerdictKind = 1
        dnsTraceIP = ""; dnsTraceLoc = ""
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
        if let f = await Self.fetchPage("https://1.1.1.1/cdn-cgi/trace") {
            dnsTraceLoc = Self.regexFirst(#"loc=([A-Z]{2})"#, f.body) ?? "?"
            dnsTraceIP = Self.regexFirst(#"ip=([0-9a-fA-F.:]+)"#, f.body) ?? "?"
        }
        dnsResolvers = found
        dnsVerdictKind = found.isEmpty ? 2 : 3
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
            if let m = mapped {
                let ipOnly = m.split(separator: ":").first.map(String.init) ?? m
                cands.append(WebRTCCandidate(server: "\(name) \(host):\(port)", mapped: m,
                                             verdictCode: ipOnly == exit.ip ? 0 : 1))
            } else {
                cands.append(WebRTCCandidate(server: "\(name) \(host):\(port)", mapped: "无响应", verdictCode: 2))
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
        let tcpTargets: [(String, String, UInt16, LKey)] = [
            ("HTTPS 443", "www.google.com", 443, .noteHTTPS),
            ("HTTP 80", "example.com", 80, .noteHTTP),
            ("DNS over TCP 53", "one.one.one.one", 53, .noteDNS53),
            ("DNS over TLS 853", "dns.google", 853, .noteDoT),
            ("SSH 22", "github.com", 22, .noteSSH),
        ]
        var results: [PortResult] = []
        for (name, host, port, noteKey) in tcpTargets {
            let (open, ms) = await Self.tcpConnect(host: host, port: port)
            results.append(PortResult(name: name, target: "\(host):\(port)", open: open, ms: ms, noteKey: noteKey))
        }
        // UDP / WireGuard 提示：以 STUN UDP 是否有响应为据，不编造 WG 握手结果
        let udpOK = webrtcCandidates.contains { $0.mapped != "无响应" }
        results.append(PortResult(
            name: "UDP",
            nameKey: .udpName,
            target: "STUN 3478/19302",
            open: webrtcChecked ? udpOK : nil,
            ms: nil,
            noteKey: udpOK ? .udpNoteOK : .udpNoteBlocked))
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
                nameKey: .blIpqueryName,
                resultKey: .blIpqueryResult,
                resultArgs: [score < 0 ? "key:unknown" : "\(score)",
                             flags.isEmpty ? "key:blNone" : flags.joined(separator: "/")],
                url: "https://ipquery.io/"))
        } else {
            sources.append(BlacklistSource(nameKey: .blIpqueryName, resultKey: .blQueryFailed, url: "https://ipquery.io/"))
        }
        // ipapi.is 滥用标记（已在出口信息里）
        sources.append(BlacklistSource(
            nameKey: .blIpapiName,
            resultKey: .blIpapiResult,
            resultArgs: [exit.isAbuser ? "key:marked" : "key:blNone",
                         exit.isVPN ? "key:yes" : "key:no",
                         exit.isTor ? "key:yes" : "key:no",
                         exit.isDatacenter ? "key:yes" : "key:no"],
            url: "https://ipapi.is/"))
        // 需网页/密钥的源：跳转查询，不编造
        let ip = exit.ip
        sources.append(BlacklistSource(nameKey: .blAbuseName, resultKey: .blAbuseResult, url: "https://www.abuseipdb.com/check/\(ip)"))
        sources.append(BlacklistSource(nameKey: .blScamalyticsName, resultKey: .blJumpQuery, url: "https://scamalytics.com/ip/\(ip)"))
        sources.append(BlacklistSource(nameKey: .blIPQSName, resultKey: .blIPQSResult, url: "https://www.ipqualityscore.com/free-ip-lookup-proxy-vpn-test/lookup/\(ip)"))
        sources.append(BlacklistSource(nameKey: .blCleanIPName, resultKey: .blJumpCompare, url: "https://cleanip.io/"))
        sources.append(BlacklistSource(nameKey: .blVTName, resultKey: .blJumpQuery, url: "https://www.virustotal.com/gui/ip-address/\(ip)"))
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
        lines.append(L10n.tf(.rtTitle, Date().formatted(date: .abbreviated, time: .shortened)))
        lines.append(L10n.tf(.rtExit, exit.ip, ipv6Display))
        lines.append(L10n.tf(.rtLocation, exit.country, exit.region, exit.city, exit.timezone))
        lines.append(L10n.tf(.rtISP, exit.isp, exit.asn, exit.asnType))
        lines.append(L10n.tf(.rtCompany, exit.company, exit.route, exit.rpki))
        lines.append(L10n.tf(.rtReverse, exit.reverseDNS, exit.regDate))
        lines.append(L10n.tf(.rtPurity, score, grade))
        for item in scoreItems {
            lines.append("  \(item.title)：\(item.points > 0 ? "+" : "")\(item.points)（\(item.detail)）")
        }
        lines.append(L10n.tf(.rtAvg, Int(avgMs), downloadMbps))
        for t in targets {
            if let ms = t.ms {
                lines.append(L10n.tf(.rtTarget, t.name, Int(ms), Int(t.samples.min() ?? ms),
                                     Int(t.samples.max() ?? ms),
                                     t.dnsMs.map { "\(Int($0)) ms" } ?? L10n.t(.unknown),
                                     Int(t.successRate * 100)))
            } else {
                lines.append(L10n.tf(.rtTargetTimeout, t.name))
            }
        }
        if !streaming.isEmpty {
            lines.append(L10n.t(.rtStreaming))
            for st in streaming {
                lines.append(L10n.tf(.rtStreamItem, st.name, st.status, st.regionDisplay, st.evidence))
            }
        }
        if !dnsVerdict.isEmpty { lines.append(L10n.tf(.rtDNS, dnsVerdict)) }
        if !webrtcCandidates.isEmpty {
            lines.append(L10n.t(.rtWebrtc))
            for c in webrtcCandidates {
                lines.append("  \(c.server) → \(c.mappedDisplay)（\(c.verdict)）")
            }
        }
        if !ports.isEmpty {
            lines.append(L10n.t(.rtPorts))
            for p in ports {
                let st = p.open == nil ? L10n.t(.unknown) : (p.open! ? L10n.t(.portOpen) : L10n.t(.portClosed))
                lines.append("  \(p.displayName) \(p.target)：\(st)\(p.ms.map { " \(Int($0)) ms" } ?? "")")
            }
        }
        if !blacklist.isEmpty {
            lines.append(L10n.t(.rtBlacklist))
            for b in blacklist { lines.append("  \(b.name)：\(b.result)") }
        }
        if !disguiseItems.isEmpty {
            lines.append(L10n.tf(.rtDisguise, disguiseScore, disguiseGrade))
            lines.append(L10n.tf(.rtSysEnv, systemTimeZoneID, systemRegionCode,
                                 systemLanguageCode, screenText, deviceText))
            for item in disguiseItems {
                lines.append("  \(item.title)：\(item.points > 0 ? "+" : "")\(item.points)（\(item.detail)）")
                if item.points < 0 { lines.append(L10n.tf(.rtFix, item.advice)) }
            }
        }
        lines.append(L10n.tf(.rtIsolation, checklistAnsweredCount, isolationChecklist.count,
                             checklistRiskLevel, checklistRiskIndex))
        lines.append(L10n.t(.rtIsolationNote))
        for item in isolationChecklist {
            if let ans = checklistAnswers[item.id] {
                let risky = ans == item.riskyAnswer
                lines.append("  \(item.title) \(ans ? L10n.t(.yes) : L10n.t(.no))\(risky ? L10n.tf(.rtChecklistRisk, item.weight) : "")")
                if risky { lines.append("    " + L10n.tf(.advicePrefix, item.advice)) }
            } else {
                lines.append("  \(item.title) \(L10n.t(.rtUnanswered))")
            }
        }
        lines.append(L10n.t(.rtFooter))
        return lines.joined(separator: "\n")

    }
}
