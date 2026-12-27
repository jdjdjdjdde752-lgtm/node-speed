import SwiftUI
import Charts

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
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    gaugeCard
                    exitCard
                    purityCard
                    latencyCard
                    downloadCard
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
                Text(store.testing ? "测速中…" : "开始测速").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .disabled(store.testing)
        }
    }

    var exitCard: some View {
        card {
            Text("当前出口").font(.headline)
            row("IP", store.exit.ip)
            row("归属地", "\(store.exit.country) \(store.exit.region) \(store.exit.city)")
            row("ASN 归属", store.exit.asn)
            row("企业归属", store.exit.company)
            row("运营商", store.exit.isp)
            row("时区", store.exit.timezone)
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
                    Text("\(Int(r.avgMs))ms \(String(format: "%.0f", r.downloadMbps))Mbps \(r.score)分\(r.grade)")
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
                        HStack { Text("版本"); Spacer(); Text("1.0.0").foregroundStyle(.secondary) }
                        Text("出口数据：ip-api.com / ipwho.is / ipapi.is 三源交叉；纯净度为 App 内透明算法，IPQS 等需密钥的分数不编造，跳转原站查询。")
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
