import SwiftUI
import Charts
import UIKit

struct ContentView: View {
    @EnvironmentObject var lang: LanguageManager
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @State private var showOnboarding = false
    var body: some View {
        TabView {
            Tab(L10n.t(.home), systemImage: "house.fill") { HomeView() }
            Tab(L10n.t(.settings), systemImage: "gearshape.fill") { SettingsView() }
        }
        .tint(.primary)
        .onAppear { if !hasSeenOnboarding { showOnboarding = true } }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView {
                hasSeenOnboarding = true
                showOnboarding = false
            }
            .environmentObject(lang)
        }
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
    @EnvironmentObject var lang: LanguageManager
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
            .navigationTitle(L10n.t(.appTitle))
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
                    Text(L10n.tf(.avgLatencyDownload, store.downloadMbps))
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
                Text(store.testing ? L10n.t(.runningCheck) : L10n.t(.runFullCheck)).frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .disabled(store.testing)
        }
    }

    var exitCard: some View {
        card {
            Text(L10n.t(.currentExit)).font(.headline)
            row(L10n.t(.ipv4Exit), store.exit.ip)
            row(L10n.t(.ipv6Exit), store.ipv6Display)
            row(L10n.t(.location), "\(store.exit.country) \(store.exit.region) \(store.exit.city)")
            row(L10n.t(.asnOwner), store.exit.asn)
            row(L10n.t(.asnType), store.exit.asnType)
            row(L10n.t(.company), store.exit.company)
            row(L10n.t(.isp), store.exit.isp)
            row(L10n.t(.timezone), store.exit.timezone)
            row(L10n.t(.reverseDNS), store.exit.reverseDNS)
            row(L10n.t(.route), store.exit.route)
            row(L10n.t(.rpki), store.exit.rpki)
            row(L10n.t(.netName), store.exit.netName)
            row(L10n.t(.netRegDate), store.exit.regDate)
            row(L10n.t(.netUpdatedDate), store.exit.updatedDate)
            if let rs = store.exit.riskScore { row("ipquery", L10n.tf(.riskScoreRow, rs)) }
            row(L10n.t(.dualSource), "\(store.exit.country2) \(store.exit.city2) · \(store.exit.isp2)")
        }
    }

    func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(.secondary); Spacer(); Text(v).multilineTextAlignment(.trailing) }
            .font(.subheadline)
    }

    var purityCard: some View {
        card {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t(.ipPurity)).font(.headline)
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
            Text(L10n.t(.ipOverview)).font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                flag(L10n.t(.flagResidential), !store.exit.hosting && !store.exit.isDatacenter)
                flag(L10n.t(.flagProxy), store.exit.proxy || store.exit.isProxy2, bad: true)
                flag("VPN", store.exit.isVPN, bad: true)
                flag("Tor", store.exit.isTor, bad: true)
                flag(L10n.t(.flagDatacenter), store.exit.hosting || store.exit.isDatacenter, bad: true)
                flag(L10n.t(.flagAbuse), store.exit.isAbuser, bad: true)
            }
            Text(L10n.t(.assessment)).font(.subheadline.weight(.semibold))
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
            Text(L10n.t(.ipqsTitle)).font(.subheadline.weight(.semibold))
            Text(L10n.t(.ipqsText))
                .font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                linkBtn(L10n.t(.ipqsQuery), "https://www.ipqualityscore.com/free-ip-lookup-proxy-vpn-test/lookup/\(store.exit.ip)")
                linkBtn("Scamalytics", "https://scamalytics.com/ip/\(store.exit.ip)")
                linkBtn("IPPure", "https://ippure.com/")
            }
            Divider()
            Text(L10n.t(.technical)).font(.subheadline.weight(.semibold))
            row(L10n.t(.route), store.exit.route)
            row(L10n.t(.rpki), store.exit.rpki)
            row(L10n.t(.asnType), store.exit.asnType)
            row(L10n.t(.asnOrg), store.exit.asnOrg)
            row(L10n.t(.webrtcExit), store.webrtcChecked ? (store.webrtcIP ?? L10n.t(.noResponseUDP)) : L10n.t(.notChecked))
        }
    }

    var gradeColor: Color {
        switch store.gradeIndex {
        case 0: return .green
        case 1: return .teal
        case 2: return .orange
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
            Text(L10n.t(.latencyTest)).font(.headline)
            ForEach(store.targets) { t in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        if t.samples.isEmpty {
                            Text(L10n.t(.noSamples)).font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text(L10n.tf(.samplesSummary, t.samples.count, Int(t.samples.min() ?? 0), Int(t.samples.reduce(0, +) / Double(t.samples.count)), Int(t.samples.max() ?? 0)))
                                .font(.caption).foregroundStyle(.secondary)
                            Text(t.samples.map { "\(Int($0))" }.joined(separator: " / ") + " ms")
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                        Text(L10n.tf(.dnsTime, t.dnsMs.map { "\(Int($0)) ms" } ?? L10n.t(.unknownNotTested)))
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
                            Text(L10n.tf(.jitterSuccess, Int(t.jitter), Int(t.successRate * 100)))
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text(L10n.t(.timeout)).foregroundStyle(.red); Spacer()
                        }
                    }.font(.subheadline)
                }
            }
        }
    }

    var downloadCard: some View {
        card {
            Text(L10n.t(.downloadTest)).font(.headline)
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
                Text(L10n.t(.downloadCurveHint)).font(.caption).foregroundStyle(.secondary)
            }
        }
    }


    func statusColor(_ code: String) -> Color {
        switch code {
        case "available", "reachable": return .green
        case "restricted", "unreachable": return .red
        default: return .orange
        }
    }

    var streamingCard: some View {
        card {
            HStack {
                Text(L10n.t(.streamingTitle)).font(.headline)
                Spacer()
                Button(L10n.t(.retest)) { Task { await store.checkStreaming() } }.font(.caption)
            }
            if store.streaming.isEmpty {
                Text(L10n.t(.streamingHint))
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
                            .background(statusColor(r.statusCode).opacity(0.15), in: .capsule)
                            .foregroundStyle(statusColor(r.statusCode))
                    }
                    Text(L10n.tf(.regionEvidence, r.regionDisplay, r.evidence)).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    var dnsCard: some View {
        card {
            HStack {
                Text(L10n.t(.dnsTitle)).font(.headline)
                Spacer()
                Button(L10n.t(.retest)) { Task { await store.checkDNSLeak() } }.font(.caption)
            }
            if store.dnsVerdict.isEmpty {
                Text(L10n.t(.dnsHint)).font(.caption).foregroundStyle(.secondary)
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
                Text(L10n.t(.webrtcTitle)).font(.headline)
                Spacer()
                Button(L10n.t(.retest)) { Task { await store.checkWebRTC() } }.font(.caption)
            }
            if store.webrtcCandidates.isEmpty {
                Text(L10n.t(.webrtcHint)).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.webrtcCandidates) { c in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(c.server).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text(c.mappedDisplay).font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(c.verdictCode == 1 ? .red : .green)
                    }
                    Text(c.verdict).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    var portsCard: some View {
        card {
            HStack {
                Text(L10n.t(.portsTitle)).font(.headline)
                Spacer()
                Button(L10n.t(.retest)) { Task { await store.checkPorts() } }.font(.caption)
            }
            if store.ports.isEmpty {
                Text(L10n.t(.portsHint)).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.ports) { p in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(p.displayName).font(.subheadline.weight(.medium))
                        Spacer()
                        Text(p.open == nil ? L10n.t(.unknown) : (p.open! ? L10n.t(.portOpen) : L10n.t(.portClosed)))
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
                Text(L10n.t(.blacklistTitle)).font(.headline)
                Spacer()
                Button(L10n.t(.retest)) { Task { await store.checkBlacklist() } }.font(.caption)
            }
            if store.blacklist.isEmpty {
                Text(L10n.t(.blacklistHint)).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.blacklist) { b in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.name).font(.subheadline.weight(.medium))
                        Text(b.result).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    linkBtn(L10n.t(.query), b.url)
                }
            }
        }
    }


    var disguiseColor: Color {
        switch store.disguiseGradeIndex {
        case 0: return .green
        case 1: return .teal
        case 2: return .orange
        default: return .red
        }
    }

    var disguiseCard: some View {
        card {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t(.disguise)).font(.headline)
                Spacer()
                Button(L10n.t(.retest)) { Task { await store.checkDisguise() } }.font(.caption)
                Text("\(store.disguiseScore)").font(.system(size: 40, weight: .bold, design: .rounded))
                Text("/ 100").foregroundStyle(.secondary)
                Text(store.disguiseGrade)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(disguiseColor.opacity(0.2), in: .capsule)
                    .foregroundStyle(disguiseColor)
            }
            ProgressView(value: Double(store.disguiseScore), total: 100).tint(disguiseColor)
            Text(L10n.t(.systemEnv)).font(.subheadline.weight(.semibold))
            row(L10n.t(.systemTimezone), store.systemTimeZoneID)
            row(L10n.t(.systemRegionLang), "\(store.systemRegionCode) / \(store.systemLanguageCode)（\(store.systemLanguagesText)）")
            row(L10n.t(.screenSystem), "\(store.screenText) · \(store.deviceText)")
            row(L10n.t(.exitCountry), L10n.tf(.exitCountryValue, store.exit.country, store.exit.countryCode, store.exit.timezone))
            if store.disguiseItems.isEmpty {
                Text(L10n.t(.disguiseHint))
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
        if store.checklistAnsweredCount > 0 && store.checklistRiskIndex >= 50 { return .red }
        if store.checklistAnsweredCount > 0 && store.checklistRiskIndex >= 25 { return .orange }
        return .green
    }

    var isolationCard: some View {
        card {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t(.isolationTitle)).font(.headline)
                Spacer()
                Text(store.checklistRiskLevel)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(isolationColor.opacity(0.2), in: .capsule)
                    .foregroundStyle(isolationColor)
            }
            Text(L10n.t(.isolationIntro))
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Text(L10n.tf(.answeredRisk, store.checklistAnsweredCount, isolationChecklist.count, store.checklistRiskIndex))
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(L10n.t(.resetChecklist)) { store.resetChecklist() }.font(.caption)
            }
            ProgressView(value: Double(store.checklistRiskIndex), total: 100).tint(isolationColor)
            ForEach(isolationChecklist) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title).font(.subheadline.weight(.medium))
                    Text(item.why).font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        answerButton(item, true, L10n.t(.yes))
                        answerButton(item, false, L10n.t(.no))
                        if store.checklistAnswers[item.id] == item.riskyAnswer {
                            Text(L10n.tf(.riskPlus, item.weight)).font(.caption.weight(.bold)).foregroundStyle(.red)
                        }
                    }
                    if store.checklistAnswers[item.id] == item.riskyAnswer {
                        Text(L10n.tf(.advicePrefix, item.advice)).font(.caption).foregroundStyle(.orange)
                    }
                }
                .padding(.vertical, 4)
            }
            Divider()
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.t(.guide1))
                    Text(L10n.t(.guide2))
                    Text(L10n.t(.guide3))
                    Text(L10n.t(.guide4))
                }
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Text(L10n.t(.isolationGuideTitle)).font(.subheadline.weight(.semibold))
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
            Text(L10n.t(.reportCard)).font(.headline)
            Text(L10n.t(.reportHint)).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button(copied ? L10n.t(.copied) : L10n.t(.copyReport)) {
                    UIPasteboard.general.string = store.reportText
                    copied = true
                }
                .buttonStyle(.glass)
                Button(L10n.t(.makeReportImage)) { makeReportImage() }
                    .buttonStyle(.glassProminent)
            }
            if let url = reportImageURL {
                ShareLink(item: url) {
                    Label(L10n.t(.shareReportImage), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.glass)
            }
            ShareLink(item: store.reportText) {
                Label(L10n.t(.shareTextReport), systemImage: "text.bubble")
            }
            .buttonStyle(.glass)
        }
    }

    @MainActor func makeReportImage() {
        let view = ReportCardView(
            ip: store.exit.ip, ipv6: store.ipv6Display,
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
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("node-report.png")
            try? data.write(to: url)
            reportImageURL = url
        }
    }

    var historyCard: some View {
        card {
            Text(L10n.t(.historyTitle)).font(.headline)
            if store.history.count > 1 {
                Chart(store.history.reversed()) { r in
                    LineMark(x: .value(L10n.t(.timeLabel), r.date), y: .value(L10n.t(.latencyLabel), r.avgMs))
                        .foregroundStyle(.orange)
                }
                .frame(height: 90).chartXAxis(.hidden)
            }
            if store.history.isEmpty {
                Text(L10n.t(.noRecords)).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.history.prefix(10)) { r in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(r.ip) · \(r.location)").font(.subheadline)
                        Text(r.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(L10n.tf(.historySummary, Int(r.avgMs), r.downloadMbps, r.score) + (r.disguiseScore.map { L10n.tf(.historyDisguisePart, $0) } ?? ""))
                        .font(.caption.monospacedDigit())
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: SpeedStore
    @EnvironmentObject var lang: LanguageManager
    @AppStorage("themeMode") private var themeMode: ThemeMode = .system
    @State private var confirmClear = false
    @State private var showTutorial = false

    var languageOptions: [(mode: String, label: String)] {
        [
            ("system", L10n.tf(.followSystemWith, LanguageManager.systemLanguage.nativeName)),
            ("zh-Hans", AppLanguage.zhHans.nativeName),
            ("en", AppLanguage.en.nativeName),
            ("zh-Hant", AppLanguage.zhHant.nativeName),
            ("ja", AppLanguage.ja.nativeName),
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    card {
                        Text(L10n.t(.appearance)).font(.headline)
                        Picker(L10n.t(.theme), selection: $themeMode) {
                            ForEach(ThemeMode.allCases, id: \.self) { m in
                                Label(m.label, systemImage: m.icon).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    card {
                        Text(L10n.t(.language)).font(.headline)
                        ForEach(languageOptions.indices, id: \.self) { idx in
                            let opt = languageOptions[idx]
                            Button {
                                lang.setMode(opt.mode)
                            } label: {
                                HStack {
                                    Text(opt.label).foregroundStyle(.primary)
                                    Spacer()
                                    if lang.languageMode == opt.mode {
                                        Image(systemName: "checkmark")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .padding(.vertical, 2)
                        }
                    }
                    card {
                        Text(L10n.t(.tutorial)).font(.headline)
                        Button {
                            showTutorial = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(.cyan)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.t(.tutorial)).foregroundStyle(.primary)
                                    Text(L10n.t(.tutorialSubtitle))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    card {
                        Text(L10n.t(.dataSection)).font(.headline)
                        HStack { Text(L10n.t(.historyRecords)); Spacer(); Text(L10n.tf(.recordsCount, store.history.count)).foregroundStyle(.secondary) }
                        Button(L10n.t(.clearHistory), role: .destructive) { confirmClear = true }
                    }
                    card {
                        Text(L10n.t(.author)).font(.headline)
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
                        Text(L10n.t(.about)).font(.headline)
                        HStack { Text(L10n.t(.version)); Spacer(); Text("1.2.1").foregroundStyle(.secondary) }
                        Text(L10n.t(.aboutText))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .navigationTitle(L10n.t(.settings))
            .confirmationDialog(L10n.t(.clearHistoryConfirm), isPresented: $confirmClear) {
                Button(L10n.t(.clear), role: .destructive) { store.clearHistory() }
            }
            .fullScreenCover(isPresented: $showTutorial) {
                OnboardingView { showTutorial = false }
                    .environmentObject(lang)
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
            Text(L10n.t(.reportTitle)).font(.title2.weight(.bold))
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
            Text(L10n.tf(.reportExit, ip)).font(.subheadline)
            Text(L10n.tf(.reportIPv6, ipv6)).font(.subheadline)
            Text(L10n.tf(.reportLocation, location)).font(.subheadline)
            Text(L10n.tf(.reportISP, isp)).font(.subheadline)
            Text(L10n.tf(.reportDisguise, disguiseScore, disguiseGrade, isolationLevel)).font(.subheadline)
            Text(L10n.tf(.reportASN, asn)).font(.subheadline)
            if !streaming.isEmpty {
                Divider()
                Text(L10n.t(.reportUnlock) + streaming.joined(separator: " · ")).font(.caption)
            }
            Divider()
            Text(L10n.t(.reportFooter)).font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 420)
        .background(Color(.systemBackground))
    }
}
