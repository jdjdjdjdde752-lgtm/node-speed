import SwiftUI
import Charts
import UIKit

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("主页", systemImage: "house.fill") { HomeView() }
            Tab("设置", systemImage: "gearshape.fill") { SettingsView() }
        }
        .tint(.primary)
    }
}

func card<V: View>(@ViewBuilder _ content: () -> V) -> some View {
    VStack(alignment: .leading, spacing: 10) { content() }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
}

struct HomeView: View {
    @EnvironmentObject var store: SpeedStore
    @State private var reportImageURL: URL? = nil
    @State private var copied = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    gaugeCard
                    exitCard
                    purityCard
                    latencyCard
                    downloadCard
                    streamingCard
                    dnsCard
                    webrtcCard
                    portsCard
                    blacklistCard
                    disguiseCard
                    isolationCard
                    reportCard
                    historyCard
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .navigationTitle("节点测速")
            .task { if !store.exit.loaded { await store.fetchExit() } }
        }
    }

    var gaugeCard: some View {
        card {
            HStack {
                VStack(alignment: .leading) {
                    Text(store.statusText).font(.subheadline).foregroundStyle(.secondary)
                    Text(store.avgMs > 0 ? "\(Int(store.avgMs)) ms" : "— ms")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text("平均延迟 · 下载 \(String(format: "%.1f", store.downloadMbps)) Mbps")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                ZStack {
                    Circle().stroke(.secondary.opacity(0.2), lineWidth: 12)
                    Circle().trim(from: 0, to: min(1, store.gaugeMs / 500))
                        .stroke(store.gaugeMs < 100 ? .green : store.gaugeMs < 250 ? .orange : .red,
                                style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring, value: store.gaugeMs)
                    Image(systemName: "gauge.with.dots.needle.67percent").font(.title2)
                }
                .frame(width: 96, height: 96)
            }
            Button {
                Task { await store.runAll() }
            } label: {
                Text(store.testing ? "全面体检中…" : "一键全面体检").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .disabled(store.testing)
        }
    }

    var exitCard: some View {
        card {
            Text("当前出口").font(.headline)
            row("IPv4 出口", store.exit.ip)
            row("IPv6 出口", store.exit.ipv6)
            row("归属地", "\(store.exit.country) \(store.exit.region) \(store.exit.city)")
            row("ASN 归属", store.exit.asn)
            row("ASN 类型", store.exit.asnType)
            row("企业归属", store.exit.company)
            row("运营商", store.exit.isp)
            row("时区", store.exit.timezone)
            row("反向 DNS", store.exit.reverseDNS)
            row("网段 / 路由", store.exit.route)
            row("RPKI 授权", store.exit.rpki)
            row("网段名称", store.exit.netName)
            row("网段注册日期", store.exit.regDate)
            row("网段更新日期", store.exit.updatedDate)
            if let rs = store.exit.riskScore { row("ipquery 风险分", "\(rs)（越低越干净）") }
            row("双源对照", "\(store.exit.country2) \(store.exit.city2) · \(store.exit.isp2)")
        }
    }

    func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(.secondary); Spacer(); Text(v).multilineTextAlignment(.trailing) }
            .font(.subheadline)
    }

    var purityCard: some View {
        card {
            HStack(alignment: .firstTextBaseline) {
                Text("IP 纯净度").font(.headline)
                Spacer()
                Text("\(store.score)").font(.system(size: 40, weight: .bold, design: .rounded))
                Text("/ 100").foregroundStyle(.secondary)
                Text(store.grade)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(gradeColor.opacity(0.2), in: .capsule)
                    .foregroundStyle(gradeColor)
            }
            ProgressView(value: Double(store.score), total: 100).tint(gradeColor)
            Text("IP 信息与风险概览").font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                flag("住宅", !store.exit.hosting && !store.exit.isDatacenter)
                flag("代理", store.exit.proxy || store.exit.isProxy2, bad: true)
                flag("VPN", store.exit.isVPN, bad: true)
                flag("Tor", store.exit.isTor, bad: true)
                flag("机房", store.exit.hosting || store.exit.isDatacenter, bad: true)
                flag("滥用", store.exit.isAbuser, bad: true)
            }
            Text("评估与建议").font(.subheadline.weight(.semibold))
            ForEach(store.scoreItems) { item in
                DisclosureGroup {
                    Text(item.explanation.isEmpty ? item.detail : item.explanation)
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.subheadline.weight(.medium))
                            Text(item.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(item.points > 0 ? "+\(item.points)" : "\(item.points)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(item.points > 0 ? .green : item.points < 0 ? .red : .secondary)
                    }
                }
            }
            Divider()
            Text("IPQS 欺诈分说明").font(.subheadline.weight(.semibold))
            Text("IPQualityScore 欺诈分 0–100，越高风险越大：75+ 值得留意，85+ 高风险，90+ 通常已有明确滥用记录；同时标记代理/VPN/Tor 与机器人、滥用行为。本项需 IPQS 密钥，未在 App 内编造分数，点下方跳转查询当前 IP。")
                .font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                linkBtn("IPQS 查询", "https://www.ipqualityscore.com/free-ip-lookup-proxy-vpn-test/lookup/\(store.exit.ip)")
                linkBtn("Scamalytics", "https://scamalytics.com/ip/\(store.exit.ip)")
                linkBtn("IPPure", "https://ippure.com/")
            }
            Divider()
            Text("技术指标").font(.subheadline.weight(.semibold))
            row("网段 / 路由", store.exit.route)
            row("RPKI 授权", store.exit.rpki)
            row("ASN 类型", store.exit.asnType)
            row("ASN 组织", store.exit.asnOrg)
            row("WebRTC 出口", store.webrtcChecked ? (store.webrtcIP ?? "无响应（UDP 被拦）") : "未检测")
        }
    }

    var gradeColor: Color {
        switch store.grade {
        case "珍藏": return .green
        case "合格": return .teal
        case "一般": return .orange
        default: return .red
        }
    }

    func flag(_ name: String, _ on: Bool, bad: Bool = false) -> some View {
        Text(name)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background((on ? (bad ? Color.red : Color.green) : Color.secondary).opacity(0.15), in: .capsule)
            .foregroundStyle(on ? (bad ? .red : .green) : .secondary)
    }

    func linkBtn(_ title: String, _ url: String) -> some View {
        Link(title, destination: URL(string: url) ?? URL(string: "https://example.com")!)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .glassEffect(.regular.interactive(), in: .capsule)
    }

    var latencyCard: some View {
        card {
            Text("延迟测速").font(.headline)
            ForEach(store.targets) { t in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        if t.samples.isEmpty {
                            Text("暂无采样").font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("采样 \(t.samples.count) 次：最快 \(Int(t.samples.min() ?? 0)) ms · 平均 \(Int(t.samples.reduce(0, +) / Double(t.samples.count))) ms · 最慢 \(Int(t.samples.max() ?? 0)) ms")
                                .font(.caption).foregroundStyle(.secondary)
                            Text(t.samples.map { "\(Int($0))" }.joined(separator: " / ") + " ms")
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                        Text("DNS 解析耗时：\(t.dnsMs.map { "\(Int($0)) ms" } ?? "未知（未测/失败）")")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    HStack {
                        Text(t.name).frame(width: 90, alignment: .leading)
                        if let ms = t.ms {
                            Text("\(Int(ms)) ms").monospacedDigit()
                                .foregroundStyle(ms < 100 ? .green : ms < 250 ? .orange : .red)
                            Spacer()
                            Text("抖动 \(Int(t.jitter)) ms · 成功 \(Int(t.successRate * 100))%")
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("超时").foregroundStyle(.red); Spacer()
                        }
                    }.font(.subheadline)
                }
            }
        }
    }

    var downloadCard: some View {
        card {
            Text("下载测速").font(.headline)
            Text("\(String(format: "%.1f", store.downloadMbps)) Mbps")
                .font(.title2.weight(.bold).monospacedDigit())
            if store.downloadCurve.count > 1 {
                Chart(Array(store.downloadCurve.enumerated()), id: \.offset) { i, v in
                    LineMark(x: .value("t", i), y: .value("Mbps", v))
                        .foregroundStyle(.cyan)
                    AreaMark(x: .value("t", i), y: .value("Mbps", v))
                        .foregroundStyle(.cyan.opacity(0.15))
                }
                .frame(height: 110)
                .chartXAxis(.hidden)
            } else {
                Text("开始测速后显示实时曲线").font(.caption).foregroundStyle(.secondary)
            }
        }
    }


    func statusColor(_ status: String) -> Color {
        switch status {
        case "可用", "可达": return .green
        case "受限", "不可达": return .red
        default: return .orange
        }
    }

    var streamingCard: some View {
        card {
            HStack {
                Text("流媒体 / AI 解锁").font(.headline)
                Spacer()
                Button("重测") { Task { await store.checkStreaming() } }.font(.caption)
            }
            if store.streaming.isEmpty {
                Text("一键全面体检后显示 Netflix / YouTube Premium / Disney+ / ChatGPT / OpenAI / Claude / TikTok 可达性与地区判断")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.streaming) { r in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(r.name).font(.subheadline.weight(.medium))
                        Spacer()
                        if let ms = r.ms { Text("\(Int(ms)) ms").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                        Text(r.status)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(statusColor(r.status).opacity(0.15), in: .capsule)
                            .foregroundStyle(statusColor(r.status))
                    }
                    Text("地区：\(r.region) · \(r.evidence)").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    var dnsCard: some View {
        card {
            HStack {
                Text("DNS 泄露检测").font(.headline)
                Spacer()
                Button("重测") { Task { await store.checkDNSLeak() } }.font(.caption)
            }
            if store.dnsVerdict.isEmpty {
                Text("全面体检时触发唯一子域名解析，对比实际递归解析器与出口归属").font(.caption).foregroundStyle(.secondary)
            } else {
                Text(store.dnsVerdict).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.dnsResolvers) { r in
                row(r.ip, "\(r.country) · \(r.isp)")
            }
            HStack(spacing: 12) {
                linkBtn("dnsleaktest.com", "https://dnsleaktest.com/")
                linkBtn("ipleak.net", "https://ipleak.net/")
            }
        }
    }

    var webrtcCard: some View {
        card {
            HStack {
                Text("WebRTC 泄露详细").font(.headline)
                Spacer()
                Button("重测") { Task { await store.checkWebRTC() } }.font(.caption)
            }
            if store.webrtcCandidates.isEmpty {
                Text("全面体检时向 3 个 STUN 服务器逐条查询映射地址").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.webrtcCandidates) { c in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(c.server).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text(c.mapped).font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(c.mapped == "无响应" ? .green : (c.verdict.contains("无泄露") ? .green : .red))
                    }
                    Text(c.verdict).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    var portsCard: some View {
        card {
            HStack {
                Text("端口 / 协议可用性").font(.headline)
                Spacer()
                Button("重测") { Task { await store.checkPorts() } }.font(.caption)
            }
            if store.ports.isEmpty {
                Text("全面体检时检测 443/80/53/853/22 TCP 连通与 UDP 出站").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.ports) { p in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(p.name).font(.subheadline.weight(.medium))
                        Spacer()
                        Text(p.open == nil ? "未知" : (p.open! ? "通" : "不通"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(p.open == nil ? .orange : (p.open! ? .green : .red))
                        if let ms = p.ms { Text("\(Int(ms)) ms").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                    }
                    Text("\(p.target) · \(p.note)").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    var blacklistCard: some View {
        card {
            HStack {
                Text("黑名单 / IP 历史多源").font(.headline)
                Spacer()
                Button("重测") { Task { await store.checkBlacklist() } }.font(.caption)
            }
            if store.blacklist.isEmpty {
                Text("全面体检时查询 ipquery 风险分等免费源，其余跳转原站").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.blacklist) { b in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.name).font(.subheadline.weight(.medium))
                        Text(b.result).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    linkBtn("查询", b.url)
                }
            }
        }
    }


    var disguiseColor: Color {
        switch store.disguiseGrade {
        case "伪装强": return .green
        case "良好": return .teal
        case "一般": return .orange
        default: return .red
        }
    }

    var disguiseCard: some View {
        card {
            HStack(alignment: .firstTextBaseline) {
                Text("伪装度").font(.headline)
                Spacer()
                Button("重测") { Task { await store.checkDisguise() } }.font(.caption)
                Text("\(store.disguiseScore)").font(.system(size: 40, weight: .bold, design: .rounded))
                Text("/ 100").foregroundStyle(.secondary)
                Text(store.disguiseGrade)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(disguiseColor.opacity(0.2), in: .capsule)
                    .foregroundStyle(disguiseColor)
            }
            ProgressView(value: Double(store.disguiseScore), total: 100).tint(disguiseColor)
            Text("系统环境（本机实测）").font(.subheadline.weight(.semibold))
            row("系统时区", store.systemTimeZoneID)
            row("系统地区 / 语言", "\(store.systemRegionCode) / \(store.systemLanguageCode)（\(store.systemLanguagesText)）")
            row("屏幕 / 系统", "\(store.screenText) · \(store.deviceText)")
            row("出口国家", "\(store.exit.country)（\(store.exit.countryCode)）· 时区 \(store.exit.timezone)")
            if store.disguiseItems.isEmpty {
                Text("一键全面体检或点重测后评分：时区、地区、语言、WebRTC/DNS/IPv6 泄露、代理标记、机房 IP 逐项加减分")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.disguiseItems) { item in
                DisclosureGroup {
                    Text(item.advice)
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.subheadline.weight(.medium))
                            Text(item.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(item.points > 0 ? "+\(item.points)" : "\(item.points)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(item.points > 0 ? .green : item.points < 0 ? .red : .secondary)
                    }
                }
            }
        }
    }

    var isolationColor: Color {
        if store.checklistRiskLevel.contains("高") { return .red }
        if store.checklistRiskLevel.contains("中") { return .orange }
        return .green
    }

    var isolationCard: some View {
        card {
            HStack(alignment: .firstTextBaseline) {
                Text("账号隔离体检").font(.headline)
                Spacer()
                Text(store.checklistRiskLevel)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(isolationColor.opacity(0.2), in: .capsule)
                    .foregroundStyle(isolationColor)
            }
            Text("Chrome Profile 历史封号残留与账号隔离自检。说明：App 无法直接读取 Chrome 数据、也读不到封号记录，这是自检清单勾选 + 上方环境实测结合评估，勾得越实事求是越准。")
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Text("已答 \(store.checklistAnsweredCount)/\(isolationChecklist.count) · 风险指数 \(store.checklistRiskIndex)")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("重置清单") { store.resetChecklist() }.font(.caption)
            }
            ProgressView(value: Double(store.checklistRiskIndex), total: 100).tint(isolationColor)
            ForEach(isolationChecklist) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title).font(.subheadline.weight(.medium))
                    Text(item.why).font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        answerButton(item, true, "是")
                        answerButton(item, false, "否")
                        if store.checklistAnswers[item.id] == item.riskyAnswer {
                            Text("风险 +\(item.weight)").font(.caption.weight(.bold)).foregroundStyle(.red)
                        }
                    }
                    if store.checklistAnswers[item.id] == item.riskyAnswer {
                        Text("建议：\(item.advice)").font(.caption).foregroundStyle(.orange)
                    }
                }
                .padding(.vertical, 4)
            }
            Divider()
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 8) {
                    Text("每号独立 Profile：Chrome 右上角头像 → 添加 → 每个账号一个 Profile，桌面快捷方式分开；不要在同一 Profile 里切换登录多个账号。")
                    Text("独立 IP：主力账号固定一条干净出口（先查纯净度+伪装度），小号、被封号用过的 IP 不再登主力号；时区、语言、地区与 IP 国家一致。")
                    Text("清残留步骤：新 Profile 不登录旧 Google 账号同步；设置 → 隐私和安全 → 清除浏览数据（Cookie、缓存、站点数据）；隔离 Profile 只留必需扩展；开 WebRTC 防漏与远程 DNS 后用本 App 复测。")
                    Text("合规提醒：账号被封先走官方申诉；隔离是防关联、防误伤的卫生习惯，不要用新账号绕过平台封禁处罚。")
                }
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Text("隔离建议（独立 Profile / 独立 IP / 清残留）").font(.subheadline.weight(.semibold))
            }
        }
    }

    func answerButton(_ item: ChecklistItem, _ value: Bool, _ label: String) -> some View {
        let selected = store.checklistAnswers[item.id] == value
        return Button(label) { store.setChecklistAnswer(item.id, value) }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 18).padding(.vertical, 6)
            .background(selected ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12), in: .capsule)
            .foregroundStyle(selected ? Color.accentColor : Color.secondary)
            .buttonStyle(.plain)
    }

    var reportCard: some View {
        card {
            Text("全面体检报告").font(.headline)
            Text("生成可分享的报告卡图片，或复制文本报告").font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button(copied ? "已复制" : "复制文本报告") {
                    UIPasteboard.general.string = store.reportText
                    copied = true
                }
                .buttonStyle(.glass)
                Button("生成报告图") { makeReportImage() }
                    .buttonStyle(.glassProminent)
            }
            if let url = reportImageURL {
                ShareLink(item: url) {
                    Label("分享报告图", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.glass)
            }
            ShareLink(item: store.reportText) {
                Label("分享文本报告", systemImage: "text.bubble")
            }
            .buttonStyle(.glass)
        }
    }

    @MainActor func makeReportImage() {
        let view = ReportCardView(
            ip: store.exit.ip, ipv6: store.exit.ipv6,
            location: "\(store.exit.country) \(store.exit.city)",
            isp: store.exit.isp, asn: store.exit.asn,
            score: store.score, grade: store.grade,
            disguiseScore: store.disguiseScore, disguiseGrade: store.disguiseGrade,
            isolationLevel: store.checklistRiskLevel,
            avgMs: store.avgMs, downloadMbps: store.downloadMbps,
            streaming: store.streaming.map { "\($0.name) \($0.status)" },
            dateText: Date().formatted(date: .abbreviated, time: .shortened))
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        if let image = renderer.uiImage, let data = image.pngData() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("节点体检报告.png")
            try? data.write(to: url)
            reportImageURL = url
        }
    }

    var historyCard: some View {
        card {
            Text("历史记录").font(.headline)
            if store.history.count > 1 {
                Chart(store.history.reversed()) { r in
                    LineMark(x: .value("时间", r.date), y: .value("延迟", r.avgMs))
                        .foregroundStyle(.orange)
                }
                .frame(height: 90).chartXAxis(.hidden)
            }
            if store.history.isEmpty {
                Text("暂无记录").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.history.prefix(10)) { r in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(r.ip) · \(r.location)").font(.subheadline)
                        Text(r.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(Int(r.avgMs))ms \(String(format: "%.0f", r.downloadMbps))Mbps 纯净\(r.score)分\(r.disguiseScore.map { " 伪装\($0)分" } ?? "")")
                        .font(.caption.monospacedDigit())
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: SpeedStore
    @AppStorage("themeMode") private var themeMode: ThemeMode = .system
    @State private var confirmClear = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    card {
                        Text("外观").font(.headline)
                        Picker("主题", selection: $themeMode) {
                            ForEach(ThemeMode.allCases, id: \.self) { m in
                                Label(m.label, systemImage: m.icon).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    card {
                        Text("数据").font(.headline)
                        HStack { Text("历史记录"); Spacer(); Text("\(store.history.count) 条").foregroundStyle(.secondary) }
                        Button("清空历史记录", role: .destructive) { confirmClear = true }
                    }
                    card {
                        Text("作者").font(.headline)
                        Link(destination: URL(string: "https://github.com/jdjdjdjdde752-lgtm")!) {
                            HStack(spacing: 14) {
                                Image("AuthorAvatar").resizable().scaledToFill()
                                    .frame(width: 56, height: 56).clipShape(Circle())
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("小杜").font(.title3.weight(.semibold)).foregroundStyle(.blue)
                                    Text("github.com/jdjdjdjdde752-lgtm").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                        }
                    }
                    card {
                        Text("关于").font(.headline)
                        HStack { Text("版本"); Spacer(); Text("1.2.0").foregroundStyle(.secondary) }
                        Text("出口数据：ipify / ipwho.is / ipquery / ipapi.is / RIPEstat 多源交叉；纯净度为 App 内透明算法，IPQS 等需密钥的分数不编造，跳转原站查询。流媒体解锁以站点实际响应为准，拿不准标未知。伪装度为系统环境与出口实测的透明评分；账号隔离体检是自检清单，App 无法读取 Chrome 数据或封号记录。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .navigationTitle("设置")
            .confirmationDialog("清空全部历史记录？", isPresented: $confirmClear) {
                Button("清空", role: .destructive) { store.clearHistory() }
            }
        }
    }
}


struct ReportCardView: View {
    var ip: String
    var ipv6: String
    var location: String
    var isp: String
    var asn: String
    var score: Int
    var grade: String
    var disguiseScore: Int
    var disguiseGrade: String
    var isolationLevel: String
    var avgMs: Double
    var downloadMbps: Double
    var streaming: [String]
    var dateText: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("节点全面体检报告").font(.title2.weight(.bold))
            Text(dateText).font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline) {
                Text("\(score)").font(.system(size: 56, weight: .bold, design: .rounded))
                Text("/ 100 · \(grade)").font(.headline)
                Spacer()
                VStack(alignment: .trailing) {
                    Text("\(Int(avgMs)) ms").font(.title3.weight(.bold).monospacedDigit())
                    Text("\(String(format: "%.1f", downloadMbps)) Mbps").font(.subheadline.monospacedDigit())
                }
            }
            Divider()
            Text("出口：\(ip)").font(.subheadline)
            Text("IPv6：\(ipv6)").font(.subheadline)
            Text("归属地：\(location)").font(.subheadline)
            Text("运营商：\(isp)").font(.subheadline)
            Text("伪装度：\(disguiseScore)/100（\(disguiseGrade)）· 账号隔离：\(isolationLevel)").font(.subheadline)
            Text("ASN：\(asn)").font(.subheadline)
            if !streaming.isEmpty {
                Divider()
                Text("解锁：" + streaming.joined(separator: " · ")).font(.caption)
            }
            Divider()
            Text("节点测速 v1.2.0 · 作者小杜").font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 420)
        .background(Color(.systemBackground))
    }
}
