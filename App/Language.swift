import SwiftUI

// MARK: 语言选择（默认跟随系统，软件内可切换，即时生效）
enum AppLanguage: String, CaseIterable {
    case zhHans = "zh-Hans"
    case en = "en"
    case zhHant = "zh-Hant"
    case ja = "ja"

    var nativeName: String {
        switch self {
        case .zhHans: return "简体中文"
        case .en: return "English"
        case .zhHant: return "繁體中文"
        case .ja: return "日本語"
        }
    }
}

final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()

    // "system" / "zh-Hans" / "en" / "zh-Hant" / "ja"，默认跟随系统
    @AppStorage("languageMode") var languageMode: String = "system"
    @Published private(set) var revision = 0

    var effective: AppLanguage {
        if languageMode == "system" { return Self.systemLanguage }
        return AppLanguage(rawValue: languageMode) ?? .en
    }

    static var systemLanguage: AppLanguage {
        for id in Locale.preferredLanguages {
            let l = id.lowercased()
            if l.hasPrefix("zh") {
                if l.contains("hant") || l.contains("-tw") || l.contains("-hk") || l.contains("-mo") {
                    return .zhHant
                }
                return .zhHans
            }
            if l.hasPrefix("ja") { return .ja }
            if l.hasPrefix("en") { return .en }
        }
        return .en
    }

    func setMode(_ mode: String) {
        guard mode != languageMode else { return }
        languageMode = mode
        revision += 1
        objectWillChange.send()
    }
}

// MARK: 本地化键
enum LKey: String {
    case home, settings, appTitle, appearance, theme, followSystem, light, dark
    case language, followSystemWith, dataSection, historyRecords, recordsCount
    case clearHistory, clearHistoryConfirm, clear, author, about, version, aboutText
    case tutorial, tutorialSubtitle
    case skip, next, startUsing
    case ob1Title, ob1Text, ob2Title, ob2Text, ob3Title, ob3Text, ob4Title, ob4Text
    case tapToStart, avgLatencyDownload, runningCheck, runFullCheck
    case checkingExit, testingLatency, testingDownload, checkingWebRTC
    case checkingStreaming, checkingDNS, checkingPorts, checkingBlacklist
    case evaluatingDisguise, checkComplete
    case currentExit, ipv4Exit, ipv6Exit, location, asnOwner, asnType, company
    case isp, timezone, reverseDNS, route, rpki, netName, netRegDate, netUpdatedDate
    case riskScoreRow, dualSource, noIPv6
    case ipPurity, gradeTreasure, gradeQualified, gradeAverage, gradeHighRisk
    case ipOverview, flagResidential, flagProxy, flagDatacenter, flagAbuse
    case assessment, ipqsTitle, ipqsText, ipqsQuery, technical, asnOrg
    case webrtcExit, noResponseUDP, notChecked
    case baseScore, baseDetail, ipType, ipTypeHosting, ipTypeMobile, ipTypeResidential
    case proxyFlag, proxyBad, proxyGood, asnReputation, asnHome, asnDC, asnNormal
    case geoConsistency, geoSame, geoDiff, vpnFlag, vpnDetail, torFlag, torDetail
    case abuseRecord, abuseDetail, datacenterFlag, datacenterDetail
    case webrtcLeak, webrtcSame, webrtcDiff, webrtcNoResp
    case expBase, expIPType, expProxy, expASN, expGeo, expVPN, expTor, expAbuse
    case expDatacenter, expWebRTC
    case latencyTest, noSamples, samplesSummary, dnsTime, unknownNotTested
    case jitterSuccess, timeout, downloadTest, downloadCurveHint, timeLabel, latencyLabel
    case streamingTitle, retest, streamingHint, regionEvidence
    case statusAvailable, statusReachable, statusRestricted, statusUnreachable
    case statusUnknown, unknown
    case evHTTPUnavailable, evNetflixOK, evHTTPOnly, evPremiumUnavailable, evPremiumOK
    case evDisneyRestricted, evDisneyOK, evRegionUnsupported, evNoRegionBlock
    case evOpenAI401, evOpenAIRestricted, evClaudeRestricted, evTikTokOK, evTimeout
    case dnsTitle, dnsHint, dnsChecking, dnsUnknownVerdict, dnsFoundVerdict, dnsTrace
    case listSeparator
    case webrtcTitle, webrtcHint, noResponse, verdictSame, verdictDiff, verdictBlocked
    case portsTitle, portsHint, portOpen, portClosed
    case noteHTTPS, noteHTTP, noteDNS53, noteDoT, noteSSH, udpName, udpNoteOK, udpNoteBlocked
    case blacklistTitle, blacklistHint, query, blIpqueryName, blIpqueryResult, blNone
    case blQueryFailed, blIpapiName, blIpapiResult, yes, no, marked
    case blAbuseName, blAbuseResult, blScamalyticsName, blJumpQuery
    case blIPQSName, blIPQSResult, blCleanIPName, blJumpCompare, blVTName
    case disguise, disguiseStrong, disguiseGood, disguiseExposed, systemEnv
    case systemTimezone, systemRegionLang, screenSystem, exitCountry, exitCountryValue
    case disguiseHint
    case dBaseAdvice, tzConsistency, tzSame, tzSameAdvice, tzOffsetSame, tzOffsetAdvice
    case tzDiff, tzDiffAdvice, tzUnknown, tzUnknownAdvice
    case sysRegion, regionSame, keepAdvice, regionDiff, regionDiffAdvice
    case regionUnknown, regionUnknownAdvice
    case sysLanguage, langMatch, langMismatch, langMismatchAdvice, langUnknown, langUnknownAdvice
    case dWebrtcDiff, dWebrtcDiffAdvice, dWebrtcBlocked, dWebrtcSame, dWebrtcKeepAdvice
    case notCheckedUnscored, retestAdvice
    case dnsLeakTitle, dnsUnscoredUnknown, dnsManualAdvice, dnsSame, dnsKeepAdvice
    case dnsDiff, dnsDiffAdvice
    case ipv6LeakTitle, ipv6None, ipv6NoneAdvice, ipv6Same, ipv6Diff, ipv6DiffAdvice
    case ipv6Unknown, ipv6UnknownAdvice
    case proxyVpnFlag, torAdvice, proxyMarked, proxyMarkedAdvice, notProxyMarked, notProxyAdvice
    case ipTypeHostingShort, hostingAdvice, mobileAdvice, residentialShort, residentialAdvice
    case fingerprintTitle, fingerprintDetail, fingerprintAdvice
    case isolationTitle, isolationIntro, answeredRisk, resetChecklist, riskPlus
    case advicePrefix, isolationGuideTitle, guide1, guide2, guide3, guide4
    case notEvaluated, riskHigh, riskMedium, riskLow, estimatedFormat
    case cl1Title, cl1Why, cl1Advice, cl2Title, cl2Why, cl2Advice
    case cl3Title, cl3Why, cl3Advice, cl4Title, cl4Why, cl4Advice
    case cl5Title, cl5Why, cl5Advice, cl6Title, cl6Why, cl6Advice
    case cl7Title, cl7Why, cl7Advice, cl8Title, cl8Why, cl8Advice
    case cl9Title, cl9Why, cl9Advice, cl10Title, cl10Why, cl10Advice
    case reportCard, reportHint, copyReport, copied, makeReportImage
    case shareReportImage, shareTextReport, reportTitle, reportExit, reportIPv6
    case reportLocation, reportISP, reportDisguise, reportASN, reportUnlock, reportFooter
    case rtTitle, rtExit, rtLocation, rtISP, rtCompany, rtReverse, rtPurity, rtAvg
    case rtTarget, rtTargetTimeout, rtStreaming, rtStreamItem, rtDNS, rtWebrtc
    case rtPorts, rtBlacklist, rtDisguise, rtSysEnv, rtFix, rtIsolation
    case rtIsolationNote, rtChecklistRisk, rtUnanswered, rtFooter
    case historyTitle, noRecords, historySummary, historyDisguisePart
}

struct Tr {
    let zhHans: String
    let en: String
    let zhHant: String
    let ja: String
    init(_ zhHans: String, _ en: String, _ zhHant: String, _ ja: String) {
        self.zhHans = zhHans; self.en = en; self.zhHant = zhHant; self.ja = ja
    }
    func text(_ lang: AppLanguage) -> String {
        switch lang {
        case .zhHans: return zhHans
        case .en: return en
        case .zhHant: return zhHant
        case .ja: return ja
        }
    }
}

enum L10n {
    static func t(_ key: LKey) -> String {
        guard let tr = table[key] else { return key.rawValue }
        return tr.text(LanguageManager.shared.effective)
    }
    static func tf(_ key: LKey, _ args: CVarArg...) -> String {
        String(format: t(key), arguments: args)
    }
}

extension L10n {
    static let table: [LKey: Tr] = [
        .home: Tr("主页", "Home", "主頁", "ホーム"),
        .settings: Tr("设置", "Settings", "設定", "設定"),
        .appTitle: Tr("节点测速", "Node Speed", "節點測速", "ノード速度"),
        .appearance: Tr("外观", "Appearance", "外觀", "外観"),
        .theme: Tr("主题", "Theme", "主題", "テーマ"),
        .followSystem: Tr("跟随系统", "System", "跟隨系統", "システム"),
        .light: Tr("浅色", "Light", "淺色", "ライト"),
        .dark: Tr("深色", "Dark", "深色", "ダーク"),
        .language: Tr("语言", "Language", "語言", "言語"),
        .followSystemWith: Tr("跟随系统（%@）", "System (%@)", "跟隨系統（%@）", "システム（%@）"),
        .dataSection: Tr("数据", "Data", "數據", "データ"),
        .historyRecords: Tr("历史记录", "History", "歷史記錄", "履歴"),
        .recordsCount: Tr("%d 条", "%d records", "%d 條", "%d 件"),
        .clearHistory: Tr("清空历史记录", "Clear History", "清空歷史記錄", "履歴を削除"),
        .clearHistoryConfirm: Tr("清空全部历史记录？", "Clear all history?", "清空全部歷史記錄？", "履歴をすべて削除しますか？"),
        .clear: Tr("清空", "Clear", "清空", "削除"),
        .author: Tr("作者", "Author", "作者", "作者"),
        .about: Tr("关于", "About", "關於", "概要"),
        .version: Tr("版本", "Version", "版本", "バージョン"),
        .aboutText: Tr("出口数据：ipify / ipwho.is / ipquery / ipapi.is / RIPEstat 多源交叉；纯净度为 App 内透明算法，IPQS 等需密钥的分数不编造，跳转原站查询。流媒体解锁以站点实际响应为准，拿不准标未知。伪装度为系统环境与出口实测的透明评分；账号隔离体检是自检清单，App 无法读取 Chrome 数据或封号记录。",
                       "Exit data is cross-checked from ipify / ipwho.is / ipquery / ipapi.is / RIPEstat. Purity uses a transparent in-app algorithm; scores that need an API key (e.g. IPQS) are never fabricated — tap through to the source. Streaming results follow each site's actual response; uncertain cases are marked unknown. Disguise score is a transparent rating of your system environment vs. the exit. Account isolation is a self-check list; the app cannot read Chrome data or ban records.",
                       "出口數據：ipify / ipwho.is / ipquery / ipapi.is / RIPEstat 多源交叉；純淨度為 App 內透明算法，IPQS 等需金鑰的分數不編造，跳轉原站查詢。串流解鎖以站點實際回應為準，拿不準標未知。偽裝度為系統環境與出口實測的透明評分；帳號隔離體檢是自檢清單，App 無法讀取 Chrome 數據或封號記錄。",
                       "出口データは ipify / ipwho.is / ipquery / ipapi.is / RIPEstat の複数ソースで照合します。純度はアプリ内の透明なアルゴリズムで算出し、IPQS などキーが必要なスコアは捏造せず元サイトへ誘導します。配信サービスの判定は各サイトの実際の応答に基づき、不明な場合は不明と表示します。偽装度はシステム環境と出口の実測による透明な評価です。アカウント分離は自己チェックリストで、Chrome のデータや凍結記録は読み取れません。"),
        .tutorial: Tr("使用教程", "Tutorial", "使用教學", "使い方"),
        .tutorialSubtitle: Tr("重新查看首次使用引导", "Replay the first-run guide", "重新查看首次使用引導", "初回ガイドをもう一度見る"),
        .skip: Tr("跳过", "Skip", "略過", "スキップ"),
        .next: Tr("下一步", "Next", "下一步", "次へ"),
        .startUsing: Tr("开始使用", "Get Started", "開始使用", "はじめる"),
        .ob1Title: Tr("欢迎使用节点测速", "Welcome to Node Speed", "歡迎使用節點測速", "ノード速度へようこそ"),
        .ob1Text: Tr("一眼看清当前节点的延迟、出口与纯净度，节点好不好不用猜。",
                     "See your node's latency, exit IP and purity at a glance — no more guessing.",
                     "一眼看清目前節點的延遲、出口與純淨度，節點好不好不用猜。",
                     "ノードの遅延・出口IP・純度をひと目で確認。勘に頼る必要はありません。"),
        .ob2Title: Tr("测延迟与下载", "Latency & Download", "測延遲與下載", "遅延とダウンロード測定"),
        .ob2Text: Tr("Google、YouTube、GitHub 等五个目标逐个采样，看平均延迟、抖动和下载曲线。",
                     "Five targets (Google, YouTube, GitHub…) are sampled one by one for average latency, jitter and a download curve.",
                     "Google、YouTube、GitHub 等五個目標逐個採樣，看平均延遲、抖動和下載曲線。",
                     "Google、YouTube、GitHub など5つの対象を順に測定し、平均遅延・ジッター・ダウンロード曲線を表示します。"),
        .ob3Title: Tr("纯净度评分", "Purity Score", "純淨度評分", "純度スコア"),
        .ob3Text: Tr("住宅还是机房、代理/VPN/Tor 标记、ASN 信誉逐项加减分，珍藏还是高危一目了然。",
                     "Residential vs. datacenter, proxy/VPN/Tor flags and ASN reputation are scored item by item — treasure or high-risk, clear at a glance.",
                     "住宅還是機房、代理/VPN/Tor 標記、ASN 信譽逐項加減分，珍藏還是高危一目了然。",
                     "住宅かデータセンターか、プロキシ/VPN/Tor フラグ、ASN の評判を項目ごとに採点。優良か高リスクか一目瞭然です。"),
        .ob4Title: Tr("全面体检与伪装度", "Full Check & Disguise", "全面體檢與偽裝度", "総合チェックと偽装度"),
        .ob4Text: Tr("一键查流媒体解锁、DNS/WebRTC 泄露与黑名单，再看时区、语言和出口是否对得上。",
                     "One tap checks streaming unlocks, DNS/WebRTC leaks and blacklists, then verifies timezone and language match your exit.",
                     "一鍵查串流解鎖、DNS/WebRTC 洩漏與黑名單，再看時區、語言和出口是否對得上。",
                     "ワンタップで配信サービスの可否、DNS/WebRTC 漏れ、ブラックリストを確認し、タイムゾーンと言語が出口と一致するかも判定します。"),
        .tapToStart: Tr("点开始测速", "Tap to start", "點開始測速", "タップして開始"),
        .avgLatencyDownload: Tr("平均延迟 · 下载 %.1f Mbps", "Avg latency · Download %.1f Mbps", "平均延遲 · 下載 %.1f Mbps", "平均遅延 · ダウンロード %.1f Mbps"),
        .runningCheck: Tr("全面体检中…", "Checking…", "全面體檢中…", "チェック中…"),
        .runFullCheck: Tr("一键全面体检", "Full Check", "一鍵全面體檢", "総合チェック"),
        .checkingExit: Tr("查出口…", "Checking exit…", "查出口…", "出口を確認中…"),
        .testingLatency: Tr("测延迟…", "Testing latency…", "測延遲…", "遅延を測定中…"),
        .testingDownload: Tr("测下载…", "Testing download…", "測下載…", "ダウンロードを測定中…"),
        .checkingWebRTC: Tr("查 WebRTC 泄露…", "Checking WebRTC leaks…", "查 WebRTC 洩漏…", "WebRTC 漏れを確認中…"),
        .checkingStreaming: Tr("查流媒体解锁…", "Checking streaming unlocks…", "查串流解鎖…", "配信サービスを確認中…"),
        .checkingDNS: Tr("查 DNS 泄露…", "Checking DNS leaks…", "查 DNS 洩漏…", "DNS 漏れを確認中…"),
        .checkingPorts: Tr("查端口可用性…", "Checking ports…", "查連接埠可用性…", "ポートを確認中…"),
        .checkingBlacklist: Tr("查黑名单多源…", "Checking blacklists…", "查黑名單多源…", "ブラックリストを確認中…"),
        .evaluatingDisguise: Tr("评估伪装度…", "Scoring disguise…", "評估偽裝度…", "偽装度を評価中…"),
        .checkComplete: Tr("全面体检完成", "Full check complete", "全面體檢完成", "総合チェック完了"),
        .currentExit: Tr("当前出口", "Current Exit", "目前出口", "現在の出口"),
        .ipv4Exit: Tr("IPv4 出口", "IPv4 Exit", "IPv4 出口", "IPv4 出口"),
        .ipv6Exit: Tr("IPv6 出口", "IPv6 Exit", "IPv6 出口", "IPv6 出口"),
        .location: Tr("归属地", "Location", "歸屬地", "所在地"),
        .asnOwner: Tr("ASN 归属", "ASN Owner", "ASN 歸屬", "ASN 所有者"),
        .asnType: Tr("ASN 类型", "ASN Type", "ASN 類型", "ASN 種別"),
        .company: Tr("企业归属", "Company", "企業歸屬", "企業"),
        .isp: Tr("运营商", "ISP", "電信業者", "ISP"),
        .timezone: Tr("时区", "Timezone", "時區", "タイムゾーン"),
        .reverseDNS: Tr("反向 DNS", "Reverse DNS", "反向 DNS", "逆引きDNS"),
        .route: Tr("网段 / 路由", "Prefix / Route", "網段 / 路由", "プレフィックス / 経路"),
        .rpki: Tr("RPKI 授权", "RPKI", "RPKI 授權", "RPKI"),
        .netName: Tr("网段名称", "Net Name", "網段名稱", "ネット名"),
        .netRegDate: Tr("网段注册日期", "Registered", "網段註冊日期", "登録日"),
        .netUpdatedDate: Tr("网段更新日期", "Last Updated", "網段更新日期", "更新日"),
        .riskScoreRow: Tr("%d（越低越干净）", "%d (lower is cleaner)", "%d（越低越乾淨）", "%d（低いほどクリーン）"),
        .dualSource: Tr("双源对照", "Second Source", "雙源對照", "第2ソース"),
        .noIPv6: Tr("无（纯 IPv4 出口）", "None (IPv4 only)", "無（純 IPv4 出口）", "なし（IPv4のみ）"),
        .ipPurity: Tr("IP 纯净度", "IP Purity", "IP 純淨度", "IP 純度"),
        .gradeTreasure: Tr("珍藏", "Treasure", "珍藏", "優良"),
        .gradeQualified: Tr("合格", "Good", "合格", "合格"),
        .gradeAverage: Tr("一般", "Fair", "一般", "普通"),
        .gradeHighRisk: Tr("高危", "High Risk", "高危", "高リスク"),
        .ipOverview: Tr("IP 信息与风险概览", "IP Info & Risk Overview", "IP 資訊與風險概覽", "IP情報とリスク概要"),
        .flagResidential: Tr("住宅", "Residential", "住宅", "住宅"),
        .flagProxy: Tr("代理", "Proxy", "代理", "プロキシ"),
        .flagDatacenter: Tr("机房", "Datacenter", "機房", "データセンター"),
        .flagAbuse: Tr("滥用", "Abuse", "濫用", "悪用"),
        .assessment: Tr("评估与建议", "Assessment & Advice", "評估與建議", "評価とアドバイス"),
        .ipqsTitle: Tr("IPQS 欺诈分说明", "About the IPQS Fraud Score", "IPQS 詐欺分說明", "IPQS 詐欺スコアについて"),
        .ipqsText: Tr("IPQualityScore 欺诈分 0–100，越高风险越大：75+ 值得留意，85+ 高风险，90+ 通常已有明确滥用记录；同时标记代理/VPN/Tor 与机器人、滥用行为。本项需 IPQS 密钥，未在 App 内编造分数，点下方跳转查询当前 IP。",
                       "The IPQualityScore fraud score runs 0–100; higher means riskier: 75+ worth noting, 85+ high risk, 90+ usually clear abuse history. It also flags proxy/VPN/Tor, bots and abuse. This needs an IPQS key, so no score is fabricated in-app — tap below to look up the current IP.",
                       "IPQualityScore 詐欺分 0–100，越高風險越大：75+ 值得留意，85+ 高風險，90+ 通常已有明確濫用記錄；同時標記代理/VPN/Tor 與機器人、濫用行為。本項需 IPQS 金鑰，未在 App 內編造分數，點下方跳轉查詢目前 IP。",
                       "IPQualityScore の詐欺スコアは0〜100で、高いほどリスク大：75+ 要注意、85+ 高リスク、90+ は明確な悪用履歴があることが多いです。プロキシ/VPN/Tor やボット、悪用も判定します。IPQS キーが必要なためアプリ内でスコアは捏造せず、下から現在のIPを検索できます。"),
        .ipqsQuery: Tr("IPQS 查询", "IPQS Lookup", "IPQS 查詢", "IPQS 検索"),
        .technical: Tr("技术指标", "Technical Details", "技術指標", "技術指標"),
        .asnOrg: Tr("ASN 组织", "ASN Org", "ASN 組織", "ASN 組織"),
        .webrtcExit: Tr("WebRTC 出口", "WebRTC Exit", "WebRTC 出口", "WebRTC 出口"),
        .noResponseUDP: Tr("无响应（UDP 被拦）", "No response (UDP blocked)", "無回應（UDP 被擋）", "応答なし（UDPブロック）"),
        .notChecked: Tr("未检测", "Not checked", "未檢測", "未チェック"),
        .baseScore: Tr("基础分", "Base Score", "基礎分", "基礎点"),
        .baseDetail: Tr("所有出口起点", "Starting point for every exit", "所有出口起點", "すべての出口の出発点"),
        .ipType: Tr("IP 类型", "IP Type", "IP 類型", "IP種別"),
        .ipTypeHosting: Tr("机房/托管 IP（hosting=true）", "Datacenter/hosting IP (hosting=true)", "機房/託管 IP（hosting=true）", "データセンター/ホスティングIP（hosting=true）"),
        .ipTypeMobile: Tr("移动网络 IP", "Mobile network IP", "行動網路 IP", "モバイル回線IP"),
        .ipTypeResidential: Tr("住宅/宽带 IP（非机房）", "Residential/broadband IP (not datacenter)", "住宅/寬頻 IP（非機房）", "住宅/ブロードバンドIP（非データセンター）"),
        .proxyFlag: Tr("代理标记", "Proxy Flag", "代理標記", "プロキシ判定"),
        .proxyBad: Tr("已知代理/VPN 出口（proxy=true）", "Known proxy/VPN exit (proxy=true)", "已知代理/VPN 出口（proxy=true）", "既知のプロキシ/VPN出口（proxy=true）"),
        .proxyGood: Tr("未被标记为代理", "Not flagged as proxy", "未被標記為代理", "プロキシと判定されていません"),
        .asnReputation: Tr("ASN 信誉", "ASN Reputation", "ASN 信譽", "ASN評判"),
        .asnHome: Tr("知名家宽运营商 %@", "Well-known residential ISP %@", "知名家用寬頻業者 %@", "大手住宅ISP %@"),
        .asnDC: Tr("机房/云厂商 ASN %@", "Datacenter/cloud ASN %@", "機房/雲端廠商 ASN %@", "データセンター/クラウドASN %@"),
        .asnNormal: Tr("普通运营商 %@", "Ordinary ISP %@", "普通電信業者 %@", "一般的なISP %@"),
        .geoConsistency: Tr("地理一致性", "Geo Consistency", "地理一致性", "地理的一致性"),
        .geoSame: Tr("双源国家一致（%@）", "Both sources agree on country (%@)", "雙源國家一致（%@）", "2ソースの国が一致（%@）"),
        .geoDiff: Tr("双源国家不一致：%@ vs %@", "Sources disagree on country: %@ vs %@", "雙源國家不一致：%@ vs %@", "2ソースの国が不一致：%@ vs %@"),
        .vpnFlag: Tr("VPN 标记", "VPN Flag", "VPN 標記", "VPN判定"),
        .vpnDetail: Tr("ipapi.is 标记为 VPN 出口", "Flagged as VPN exit by ipapi.is", "ipapi.is 標記為 VPN 出口", "ipapi.is がVPN出口と判定"),
        .torFlag: Tr("Tor 标记", "Tor Flag", "Tor 標記", "Tor判定"),
        .torDetail: Tr("Tor 出口节点", "Tor exit node", "Tor 出口節點", "Tor出口ノード"),
        .abuseRecord: Tr("滥用记录", "Abuse Record", "濫用記錄", "悪用履歴"),
        .abuseDetail: Tr("ipapi.is 标记近期滥用", "Recent abuse flagged by ipapi.is", "ipapi.is 標記近期濫用", "ipapi.is が最近の悪用を判定"),
        .datacenterFlag: Tr("机房标记", "Datacenter Flag", "機房標記", "データセンター判定"),
        .datacenterDetail: Tr("ipapi.is 标记数据中心", "Flagged as datacenter by ipapi.is", "ipapi.is 標記資料中心", "ipapi.is がデータセンターと判定"),
        .webrtcLeak: Tr("WebRTC 泄露", "WebRTC Leak", "WebRTC 洩漏", "WebRTC漏れ"),
        .webrtcSame: Tr("STUN 出口与当前 IP 一致，无泄露", "STUN exit matches current IP, no leak", "STUN 出口與目前 IP 一致，無洩漏", "STUN出口が現在のIPと一致、漏れなし"),
        .webrtcDiff: Tr("STUN 出口 %@ 与当前 IP 不同，可能泄露真实 IP", "STUN exit %@ differs from current IP; real IP may leak", "STUN 出口 %@ 與目前 IP 不同，可能洩漏真實 IP", "STUN出口 %@ が現在のIPと異なり、実IPが漏れる可能性"),
        .webrtcNoResp: Tr("STUN 无响应（UDP 被拦，防漏生效）", "STUN no response (UDP blocked, leak protection works)", "STUN 無回應（UDP 被擋，防漏生效）", "STUN応答なし（UDPブロック、漏れ防止有効）"),
        .expBase: Tr("所有出口的起点分，之后按住宅/机房、代理标记、ASN 信誉等逐项加减，封顶 100、下限 0。等级：珍藏≥90、合格≥75、一般≥55、高危<55。",
                      "Starting score for every exit; residential/datacenter, proxy flags, ASN reputation etc. then add or subtract, capped at 100, floored at 0. Grades: Treasure ≥90, Good ≥75, Fair ≥55, High Risk <55.",
                      "所有出口的起點分，之後按住宅/機房、代理標記、ASN 信譽等逐項加減，封頂 100、下限 0。等級：珍藏≥90、合格≥75、一般≥55、高危<55。",
                      "すべての出口の開始点。以降、住宅/データセンター、プロキシ判定、ASN評判などで加減し、上限100・下限0。等級：優良≥90、合格≥75、普通≥55、高リスク<55。"),
        .expIPType: Tr("住宅/宽带 IP 最接近真实用户，风控最宽松；机房 IP 一眼被识别为服务器，注册、登录、流媒体都容易被拦。移动 IP 居中。",
                        "Residential/broadband IPs look most like real users and get the loosest risk checks; datacenter IPs read as servers and are easily blocked for sign-ups, logins and streaming. Mobile IPs sit in between.",
                        "住宅/寬頻 IP 最接近真實使用者，風控最寬鬆；機房 IP 一眼被識別為伺服器，註冊、登入、串流都容易被擋。行動 IP 居中。",
                        "住宅/ブロードバンドIPは実ユーザーに最も近く審査も緩やか。データセンターIPはサーバーと即判定され、登録・ログイン・配信で弾かれやすいです。モバイルIPは中間です。"),
        .expProxy: Tr("被公开代理/VPN 数据库收录的出口，平台可直接识别并限流或封号；未标记说明还没进公开名单。",
                       "Exits listed in public proxy/VPN databases can be identified and throttled or banned outright; unflagged means not on public lists yet.",
                       "被公開代理/VPN 資料庫收錄的出口，平台可直接識別並限流或封號；未標記說明還沒進公開名單。",
                       "公開プロキシ/VPNデータベースに載った出口は即座に識別され、制限や凍結の対象になります。未判定なら公開リストにはまだ載っていません。"),
        .expASN: Tr("知名家宽运营商（Comcast、Cox、中华电信、KT 等）的网段信誉最好；云厂商/机房 ASN（Amazon、Google、Hetzner 等）默认按服务器对待。",
                     "Ranges from well-known residential ISPs (Comcast, Cox, Chunghwa, KT…) carry the best reputation; cloud/datacenter ASNs (Amazon, Google, Hetzner…) are treated as servers by default.",
                     "知名家用寬頻業者（Comcast、Cox、中華電信、KT 等）的網段信譽最好；雲端廠商/機房 ASN（Amazon、Google、Hetzner 等）預設按伺服器對待。",
                     "大手住宅ISP（Comcast、Cox、中華電信、KTなど）のレンジは評判が最良。クラウド/データセンターASN（Amazon、Google、Hetznerなど）は既定でサーバー扱いです。"),
        .expGeo: Tr("两个独立数据库对国家判断一致，说明定位稳定；不一致常见于新网段、 anycast 或数据库过期，风控会多看一眼。",
                     "Two independent databases agreeing on country means stable geolocation; disagreement often means a new range, anycast, or stale data — risk systems take a second look.",
                     "兩個獨立資料庫對國家判斷一致，說明定位穩定；不一致常見於新網段、anycast 或資料庫過期，風控會多看一眼。",
                     "独立した2つのデータベースの国判定が一致すれば位置情報は安定。不一致は新規レンジ、anycast、古いデータが原因のことが多く、審査で注視されます。"),
        .expVPN: Tr("被标记为 VPN 出口的 IP，流媒体和 AI 服务常按地区政策拦截。",
                     "IPs flagged as VPN exits are often blocked by streaming and AI services under regional policies.",
                     "被標記為 VPN 出口的 IP，串流和 AI 服務常按地區政策攔截。",
                     "VPN出口と判定されたIPは、配信やAIサービスに地域ポリシーで弾かれることが多いです。"),
        .expTor: Tr("Tor 出口节点滥用记录多，绝大多数平台直接拒绝。",
                     "Tor exit nodes carry heavy abuse history; most platforms reject them outright.",
                     "Tor 出口節點濫用記錄多，絕大多數平台直接拒絕。",
                     "Tor出口ノードは悪用履歴が多く、ほとんどのプラットフォームが即拒否します。"),
        .expAbuse: Tr("近期有垃圾邮件、扫描、撞库等滥用举报，登录主力账号风险高。",
                       "Recent abuse reports (spam, scanning, credential stuffing) — risky for main accounts.",
                       "近期有垃圾郵件、掃描、撞庫等濫用舉報，登入主力帳號風險高。",
                       "最近スパム・スキャン・リスト攻撃などの悪用報告があり、メインアカウントには高リスクです。"),
        .expDatacenter: Tr("数据中心网段，即使没被标 hosting，也按服务器 IP 对待。",
                            "Datacenter range; even without a hosting flag it is treated as a server IP.",
                            "資料中心網段，即使沒被標 hosting，也按伺服器 IP 對待。",
                            "データセンターのレンジで、hosting判定がなくてもサーバーIPとして扱われます。"),
        .expWebRTC: Tr("浏览器/客户端 WebRTC 的 STUN 请求可能绕过代理暴露真实 IP；STUN 出口与当前出口一致或 UDP 被拦，才算防漏生效。",
                        "WebRTC STUN requests from browsers/clients can bypass the proxy and expose your real IP; protection counts only when the STUN exit matches or UDP is blocked.",
                        "瀏覽器/客戶端 WebRTC 的 STUN 請求可能繞過代理暴露真實 IP；STUN 出口與目前出口一致或 UDP 被擋，才算防漏生效。",
                        "ブラウザ/クライアントのWebRTC STUNリクエストはプロキシを迂回して実IPを晒すことがあります。STUN出口が一致するかUDPがブロックされて初めて防止有効です。"),
        .latencyTest: Tr("延迟测速", "Latency", "延遲測速", "遅延測定"),
        .noSamples: Tr("暂无采样", "No samples yet", "暫無採樣", "サンプルなし"),
        .samplesSummary: Tr("采样 %d 次：最快 %d ms · 平均 %d ms · 最慢 %d ms",
                             "%d samples: fastest %d ms · avg %d ms · slowest %d ms",
                             "採樣 %d 次：最快 %d ms · 平均 %d ms · 最慢 %d ms",
                             "%d回測定：最速 %d ms · 平均 %d ms · 最遅 %d ms"),
        .dnsTime: Tr("DNS 解析耗时：%@", "DNS resolution: %@", "DNS 解析耗時：%@", "DNS解決時間：%@"),
        .unknownNotTested: Tr("未知（未测/失败）", "Unknown (not tested/failed)", "未知（未測/失敗）", "不明（未測定/失敗）"),
        .jitterSuccess: Tr("抖动 %d ms · 成功 %d%%", "Jitter %d ms · Success %d%%", "抖動 %d ms · 成功 %d%%", "ジッター %d ms · 成功 %d%%"),
        .timeout: Tr("超时", "Timeout", "逾時", "タイムアウト"),
        .downloadTest: Tr("下载测速", "Download", "下載測速", "ダウンロード測定"),
        .downloadCurveHint: Tr("开始测速后显示实时曲线", "Run a test to see the live curve", "開始測速後顯示即時曲線", "測定後にリアルタイム曲線を表示"),
        .timeLabel: Tr("时间", "Time", "時間", "時間"),
        .latencyLabel: Tr("延迟", "Latency", "延遲", "遅延"),
        .streamingTitle: Tr("流媒体 / AI 解锁", "Streaming / AI Unlock", "串流 / AI 解鎖", "配信 / AI 可否"),
        .retest: Tr("重测", "Retest", "重測", "再測定"),
        .streamingHint: Tr("一键全面体检后显示 Netflix / YouTube Premium / Disney+ / ChatGPT / OpenAI / Claude / TikTok 可达性与地区判断",
                            "Run a full check to see reachability and region for Netflix / YouTube Premium / Disney+ / ChatGPT / OpenAI / Claude / TikTok",
                            "一鍵全面體檢後顯示 Netflix / YouTube Premium / Disney+ / ChatGPT / OpenAI / Claude / TikTok 可達性與地區判斷",
                            "総合チェック後に Netflix / YouTube Premium / Disney+ / ChatGPT / OpenAI / Claude / TikTok の到達性と地域判定を表示"),
        .regionEvidence: Tr("地区：%@ · %@", "Region: %@ · %@", "地區：%@ · %@", "地域：%@ · %@"),
        .statusAvailable: Tr("可用", "Available", "可用", "利用可能"),
        .statusReachable: Tr("可达", "Reachable", "可達", "到達可能"),
        .statusRestricted: Tr("受限", "Restricted", "受限", "制限あり"),
        .statusUnreachable: Tr("不可达", "Unreachable", "不可達", "到達不可"),
        .statusUnknown: Tr("未知", "Unknown", "未知", "不明"),
        .unknown: Tr("未知", "Unknown", "未知", "不明"),
        .evHTTPUnavailable: Tr("HTTP %d，页面含不可用提示", "HTTP %d, page shows unavailable notice", "HTTP %d，頁面含不可用提示", "HTTP %d、ページに利用不可の表示"),
        .evNetflixOK: Tr("HTTP 200，最终地址 %@；能否播放片库需登录确认",
                          "HTTP 200, final URL %@; playback needs sign-in to confirm",
                          "HTTP 200，最終地址 %@；能否播放片庫需登入確認",
                          "HTTP 200、最終URL %@；再生可否はログイン確認が必要"),
        .evHTTPOnly: Tr("HTTP %d", "HTTP %d", "HTTP %d", "HTTP %d"),
        .evPremiumUnavailable: Tr("页面提示该地区不支持 Premium", "Page says Premium is not supported in this region", "頁面提示該地區不支援 Premium", "この地域ではPremium非対応と表示"),
        .evPremiumOK: Tr("HTTP 200，页面地区 GL=%@", "HTTP 200, page region GL=%@", "HTTP 200，頁面地區 GL=%@", "HTTP 200、ページ地域 GL=%@"),
        .evDisneyRestricted: Tr("页面提示地区不可用", "Page says unavailable in this region", "頁面提示地區不可用", "この地域では利用不可と表示"),
        .evDisneyOK: Tr("HTTP 200，跳转地区 %@；播放需登录确认",
                         "HTTP 200, redirected region %@; playback needs sign-in to confirm",
                         "HTTP 200，跳轉地區 %@；播放需登入確認",
                         "HTTP 200、リダイレクト地域 %@；再生はログイン確認が必要"),
        .evRegionUnsupported: Tr("页面含地区不支持提示", "Page shows region-not-supported notice", "頁面含地區不支援提示", "地域非対応の表示あり"),
        .evNoRegionBlock: Tr("HTTP 200，未见地区拦截提示", "HTTP 200, no region block seen", "HTTP 200，未見地區攔截提示", "HTTP 200、地域ブロックの表示なし"),
        .evOpenAI401: Tr("HTTP 401（需 API Key，说明地区放行）", "HTTP 401 (API key required; region allowed)", "HTTP 401（需 API Key，說明地區放行）", "HTTP 401（APIキー必須、地域は許可）"),
        .evOpenAIRestricted: Tr("HTTP %d，疑似地区拦截", "HTTP %d, likely region block", "HTTP %d，疑似地區攔截", "HTTP %d、地域ブロックの疑い"),
        .evClaudeRestricted: Tr("页面/跳转含不可用提示", "Page/redirect shows unavailable notice", "頁面/跳轉含不可用提示", "ページ/リダイレクトに利用不可の表示"),
        .evTikTokOK: Tr("HTTP 200，页面地区 %@", "HTTP 200, page region %@", "HTTP 200，頁面地區 %@", "HTTP 200、ページ地域 %@"),
        .evTimeout: Tr("请求超时/失败", "Request timed out/failed", "請求逾時/失敗", "リクエストがタイムアウト/失敗"),
        .dnsTitle: Tr("DNS 泄露检测", "DNS Leak Test", "DNS 洩漏檢測", "DNS漏れテスト"),
        .dnsHint: Tr("全面体检时触发唯一子域名解析，对比实际递归解析器与出口归属",
                      "A full check triggers unique subdomain lookups and compares the actual resolvers with your exit",
                      "全面體檢時觸發唯一子網域解析，對比實際遞迴解析器與出口歸屬",
                      "総合チェックで一意のサブドメインを解決し、実際のリゾルバと出口を比較"),
        .dnsChecking: Tr("检测中…", "Checking…", "檢測中…", "チェック中…"),
        .dnsUnknownVerdict: Tr("未知：bash.ws 未返回解析器列表（可能被代理 DNS 拦截或服务无响应）。%@。建议点下方跳转 dnsleaktest.com 手动确认：解析器国家/运营商应与出口一致，若出现本地运营商即泄露。",
                                "Unknown: bash.ws returned no resolver list (proxy DNS may have intercepted it, or the service did not respond). %@. Tap below to verify on dnsleaktest.com: resolver country/ISP should match your exit; a local ISP means a leak.",
                                "未知：bash.ws 未回傳解析器清單（可能被代理 DNS 攔截或服務無回應）。%@。建議點下方跳轉 dnsleaktest.com 手動確認：解析器國家/電信業者應與出口一致，若出現本地電信業者即洩漏。",
                                "不明：bash.ws がリゾルバ一覧を返しませんでした（プロキシDNSに遮断されたか、サービス無応答）。%@。下から dnsleaktest.com で手動確認を推奨：リゾルバの国/ISPが出口と一致すべきで、地元ISPが出れば漏れです。"),
        .dnsFoundVerdict: Tr("共 %d 个解析器，国家：%@。%@。与出口归属地（%@）不一致时可能 DNS 泄露或用了远程 DNS。",
                              "%d resolvers, countries: %@. %@. If they differ from the exit location (%@), it may be a DNS leak or remote DNS.",
                              "共 %d 個解析器，國家：%@。%@。與出口歸屬地（%@）不一致時可能 DNS 洩漏或用了遠端 DNS。",
                              "リゾルバ %d 件、国：%@。%@。出口所在地（%@）と異なる場合、DNS漏れかリモートDNSの可能性があります。"),
        .dnsTrace: Tr("Cloudflare trace 出口 %@（%@）", "Cloudflare trace exit %@ (%@)", "Cloudflare trace 出口 %@（%@）", "Cloudflare trace 出口 %@（%@）"),
        .listSeparator: Tr("、", ", ", "、", "、"),
        .webrtcTitle: Tr("WebRTC 泄露详细", "WebRTC Leak Details", "WebRTC 洩漏詳細", "WebRTC漏れ詳細"),
        .webrtcHint: Tr("全面体检时向 3 个 STUN 服务器逐条查询映射地址",
                         "A full check queries 3 STUN servers for mapped addresses one by one",
                         "全面體檢時向 3 個 STUN 伺服器逐條查詢映射地址",
                         "総合チェックで3つのSTUNサーバーにマッピングアドレスを順に問い合わせ"),
        .noResponse: Tr("无响应", "No response", "無回應", "応答なし"),
        .verdictSame: Tr("与出口一致，无泄露", "Matches exit, no leak", "與出口一致，無洩漏", "出口と一致、漏れなし"),
        .verdictDiff: Tr("与出口不同，可能泄露真实 IP", "Differs from exit; real IP may leak", "與出口不同，可能洩漏真實 IP", "出口と異なり、実IPが漏れる可能性"),
        .verdictBlocked: Tr("UDP 被拦，防漏生效", "UDP blocked, leak protection works", "UDP 被擋，防漏生效", "UDPブロック、漏れ防止有効"),
        .portsTitle: Tr("端口 / 协议可用性", "Ports / Protocols", "連接埠 / 協定可用性", "ポート / プロトコル"),
        .portsHint: Tr("全面体检时检测 443/80/53/853/22 TCP 连通与 UDP 出站",
                        "A full check tests TCP 443/80/53/853/22 and outbound UDP",
                        "全面體檢時檢測 443/80/53/853/22 TCP 連通與 UDP 出站",
                        "総合チェックで TCP 443/80/53/853/22 と UDP 送信をテスト"),
        .portOpen: Tr("通", "Open", "通", "開"),
        .portClosed: Tr("不通", "Blocked", "不通", "閉"),
        .noteHTTPS: Tr("网页/大多数代理入口", "Web / most proxy entries", "網頁/大多數代理入口", "Web / ほとんどのプロキシ入口"),
        .noteHTTP: Tr("明文网页", "Plain HTTP web", "明文網頁", "平文HTTP"),
        .noteDNS53: Tr("传统 DNS（TCP）", "Classic DNS (TCP)", "傳統 DNS（TCP）", "従来型DNS（TCP）"),
        .noteDoT: Tr("DoT 加密 DNS", "DoT encrypted DNS", "DoT 加密 DNS", "DoT暗号化DNS"),
        .noteSSH: Tr("Git SSH / 远程登录", "Git SSH / remote login", "Git SSH / 遠端登入", "Git SSH / リモートログイン"),
        .udpName: Tr("UDP 出站（WireGuard 参考）", "Outbound UDP (WireGuard reference)", "UDP 出站（WireGuard 參考）", "UDP送信（WireGuard参考）"),
        .udpNoteOK: Tr("UDP 可出站，WireGuard（常用 51820/UDP）大概率可连，具体看服务端端口",
                        "UDP works outbound; WireGuard (often 51820/UDP) will likely connect, depending on the server port",
                        "UDP 可出站，WireGuard（常用 51820/UDP）大機率可連，具體看伺服器連接埠",
                        "UDP送信可能。WireGuard（通常51820/UDP）はサーバーポート次第で接続できる可能性が高いです"),
        .udpNoteBlocked: Tr("UDP 无响应，WireGuard 直连可能被拦，建议走 TCP/443 入口",
                             "No UDP response; direct WireGuard may be blocked — use a TCP/443 entry",
                             "UDP 無回應，WireGuard 直連可能被擋，建議走 TCP/443 入口",
                             "UDP応答なし。WireGuard直接接続はブロックされる可能性があり、TCP/443入口を推奨"),
        .blacklistTitle: Tr("黑名单 / IP 历史多源", "Blacklists / IP History", "黑名單 / IP 歷史多源", "ブラックリスト / IP履歴"),
        .blacklistHint: Tr("全面体检时查询 ipquery 风险分等免费源，其余跳转原站",
                            "A full check queries free sources like ipquery risk; the rest link out to the source",
                            "全面體檢時查詢 ipquery 風險分等免費源，其餘跳轉原站",
                            "総合チェックで ipquery リスクなど無料ソースを照会し、他は元サイトへリンク"),
        .query: Tr("查询", "Look up", "查詢", "検索"),
        .blIpqueryName: Tr("ipquery.io 风险", "ipquery.io Risk", "ipquery.io 風險", "ipquery.io リスク"),
        .blIpqueryResult: Tr("risk_score %@，标记：%@", "risk_score %@, flags: %@", "risk_score %@，標記：%@", "risk_score %@、フラグ：%@"),
        .blNone: Tr("无", "none", "無", "なし"),
        .blQueryFailed: Tr("查询失败，未知", "Lookup failed, unknown", "查詢失敗，未知", "検索失敗、不明"),
        .blIpapiName: Tr("ipapi.is 滥用/VPN/Tor", "ipapi.is Abuse/VPN/Tor", "ipapi.is 濫用/VPN/Tor", "ipapi.is 悪用/VPN/Tor"),
        .blIpapiResult: Tr("滥用 %@ · VPN %@ · Tor %@ · 机房 %@", "Abuse %@ · VPN %@ · Tor %@ · Datacenter %@", "濫用 %@ · VPN %@ · Tor %@ · 機房 %@", "悪用 %@ · VPN %@ · Tor %@ · データセンター %@"),
        .yes: Tr("是", "Yes", "是", "はい"),
        .no: Tr("否", "No", "否", "いいえ"),
        .marked: Tr("有标记", "flagged", "有標記", "判定あり"),
        .blAbuseName: Tr("AbuseIPDB 举报记录", "AbuseIPDB Reports", "AbuseIPDB 舉報記錄", "AbuseIPDB 報告履歴"),
        .blAbuseResult: Tr("跳转查询（需网页确认）", "Look up on site (web check needed)", "跳轉查詢（需網頁確認）", "サイトで検索（Web確認が必要）"),
        .blScamalyticsName: Tr("Scamalytics 欺诈分", "Scamalytics Fraud Score", "Scamalytics 詐欺分", "Scamalytics 詐欺スコア"),
        .blJumpQuery: Tr("跳转查询", "Look up on site", "跳轉查詢", "サイトで検索"),
        .blIPQSName: Tr("IPQS 欺诈分", "IPQS Fraud Score", "IPQS 詐欺分", "IPQS 詐欺スコア"),
        .blIPQSResult: Tr("跳转查询（75+留意/85+高风险/90+滥用）", "Look up on site (75+ note / 85+ high risk / 90+ abuse)", "跳轉查詢（75+留意/85+高風險/90+濫用）", "サイトで検索（75+注意/85+高リスク/90+悪用）"),
        .blCleanIPName: Tr("CleanIP 纯净度", "CleanIP Purity", "CleanIP 純淨度", "CleanIP 純度"),
        .blJumpCompare: Tr("跳转对照", "Compare on site", "跳轉對照", "サイトで比較"),
        .blVTName: Tr("VirusTotal IP 信誉", "VirusTotal IP Reputation", "VirusTotal IP 信譽", "VirusTotal IP評判"),
        .disguise: Tr("伪装度", "Disguise", "偽裝度", "偽装度"),
        .disguiseStrong: Tr("伪装强", "Strong", "偽裝強", "強い"),
        .disguiseGood: Tr("良好", "Good", "良好", "良好"),
        .disguiseExposed: Tr("暴露明显", "Exposed", "暴露明顯", "露出が目立つ"),
        .systemEnv: Tr("系统环境（本机实测）", "System Environment (measured)", "系統環境（本機實測）", "システム環境（実測）"),
        .systemTimezone: Tr("系统时区", "System Timezone", "系統時區", "システムのタイムゾーン"),
        .systemRegionLang: Tr("系统地区 / 语言", "System Region / Language", "系統地區 / 語言", "システム地域 / 言語"),
        .screenSystem: Tr("屏幕 / 系统", "Screen / OS", "螢幕 / 系統", "画面 / OS"),
        .exitCountry: Tr("出口国家", "Exit Country", "出口國家", "出口国"),
        .exitCountryValue: Tr("%@（%@）· 时区 %@", "%@ (%@) · TZ %@", "%@（%@）· 時區 %@", "%@（%@）· TZ %@"),
        .disguiseHint: Tr("一键全面体检或点重测后评分：时区、地区、语言、WebRTC/DNS/IPv6 泄露、代理标记、机房 IP 逐项加减分",
                           "Run a full check or tap Retest to score timezone, region, language, WebRTC/DNS/IPv6 leaks, proxy flags and datacenter IP item by item",
                           "一鍵全面體檢或點重測後評分：時區、地區、語言、WebRTC/DNS/IPv6 洩漏、代理標記、機房 IP 逐項加減分",
                           "総合チェックまたは再測定で、タイムゾーン・地域・言語・WebRTC/DNS/IPv6漏れ・プロキシ判定・データセンターIPを項目ごとに採点"),
        .dBaseAdvice: Tr("之后按时区、语言、泄露、标记逐项加减，封顶 100、下限 0。",
                          "Timezone, language, leaks and flags then add or subtract, capped at 100, floored at 0.",
                          "之後按時區、語言、洩漏、標記逐項加減，封頂 100、下限 0。",
                          "以降、タイムゾーン・言語・漏れ・判定で加減し、上限100・下限0。"),
        .tzConsistency: Tr("时区一致性", "Timezone Match", "時區一致性", "タイムゾーン一致"),
        .tzSame: Tr("系统时区 %@ 与出口时区一致", "System timezone %@ matches the exit", "系統時區 %@ 與出口時區一致", "システムのタイムゾーン %@ が出口と一致"),
        .tzSameAdvice: Tr("保持即可，换节点国家时记得同步改时区。", "Keep it; remember to change timezone when switching node countries.", "保持即可，換節點國家時記得同步改時區。", "このままでOK。ノードの国を変えたらタイムゾーンも合わせてください。"),
        .tzOffsetSame: Tr("系统 %@ 与出口 %@ 偏移相同但时区名不同", "System %@ and exit %@ share the offset but not the timezone name", "系統 %@ 與出口 %@ 偏移相同但時區名不同", "システム %@ と出口 %@ はオフセット同じでもタイムゾーン名が異なります"),
        .tzOffsetAdvice: Tr("偏移对了但时区名对不上，浏览器读到的是时区名，建议改成与出口城市一致的时区。",
                             "Offset matches but the name does not; browsers read the name, so set it to the exit city's timezone.",
                             "偏移對了但時區名對不上，瀏覽器讀到的是時區名，建議改成與出口城市一致的時區。",
                             "オフセットは合っても名前が不一致。ブラウザは名前を読むため、出口都市のタイムゾーンに設定してください。"),
        .tzDiff: Tr("系统时区 %@ 与出口时区 %@ 不一致", "System timezone %@ does not match exit timezone %@", "系統時區 %@ 與出口時區 %@ 不一致", "システムのタイムゾーン %@ が出口 %@ と不一致"),
        .tzDiffAdvice: Tr("把系统时区改成出口 IP 所在城市的时区（设置 → 通用 → 日期与时间），这是最容易露馅的一项。",
                           "Set the system timezone to the exit IP's city (Settings → General → Date & Time); this is the easiest tell.",
                           "把系統時區改成出口 IP 所在城市的時區（設定 → 一般 → 日期與時間），這是最容易露餡的一項。",
                           "システムのタイムゾーンを出口IPの都市に合わせてください（設定→一般→日付と時刻）。最もバレやすい項目です。"),
        .tzUnknown: Tr("出口时区未知，未评分", "Exit timezone unknown, not scored", "出口時區未知，未評分", "出口のタイムゾーン不明、未採点"),
        .tzUnknownAdvice: Tr("先跑一键全面体检拿到出口时区再判断。", "Run a full check first to get the exit timezone.", "先跑一鍵全面體檢拿到出口時區再判斷。", "まず総合チェックで出口のタイムゾーンを取得してください。"),
        .sysRegion: Tr("系统地区", "System Region", "系統地區", "システム地域"),
        .regionSame: Tr("系统地区 %@ 与出口国家 %@（%@）一致", "System region %@ matches exit country %@ (%@)", "系統地區 %@ 與出口國家 %@（%@）一致", "システム地域 %@ が出口国 %@（%@）と一致"),
        .keepAdvice: Tr("保持即可。", "Keep it as is.", "保持即可。", "このままでOKです。"),
        .regionDiff: Tr("系统地区 %@ 与出口国家 %@（%@）不一致", "System region %@ does not match exit country %@ (%@)", "系統地區 %@ 與出口國家 %@（%@）不一致", "システム地域 %@ が出口国 %@（%@）と不一致"),
        .regionDiffAdvice: Tr("把系统地区改成出口国家（设置 → 通用 → 语言与地区），或换与系统地区一致的节点。",
                               "Set the system region to the exit country (Settings → General → Language & Region), or pick a node matching your region.",
                               "把系統地區改成出口國家（設定 → 一般 → 語言與地區），或換與系統地區一致的節點。",
                               "システム地域を出口国に合わせる（設定→一般→言語と地域）か、地域に合うノードを選んでください。"),
        .regionUnknown: Tr("出口国家代码未知，未评分", "Exit country code unknown, not scored", "出口國家代碼未知，未評分", "出口国コード不明、未採点"),
        .regionUnknownAdvice: Tr("先跑一键全面体检拿到出口国家再判断。", "Run a full check first to get the exit country.", "先跑一鍵全面體檢拿到出口國家再判斷。", "まず総合チェックで出口国を取得してください。"),
        .sysLanguage: Tr("系统语言", "System Language", "系統語言", "システム言語"),
        .langMatch: Tr("系统语言 %@ 与出口国家常用语言匹配", "System language %@ matches the exit country's common language", "系統語言 %@ 與出口國家常用語言匹配", "システム言語 %@ が出口国の主要言語と一致"),
        .langMismatch: Tr("系统语言 %@，出口 %@ 常用 %@", "System language %@; %@ commonly uses %@", "系統語言 %@，出口 %@ 常用 %@", "システム言語 %@、%@ の主要言語は %@"),
        .langMismatchAdvice: Tr("浏览器语言列表会暴露真实语言环境；重要账号建议把浏览器语言改成出口国家语言。",
                                 "Your browser language list reveals your real language environment; for important accounts, set it to the exit country's language.",
                                 "瀏覽器語言清單會暴露真實語言環境；重要帳號建議把瀏覽器語言改成出口國家語言。",
                                 "ブラウザの言語リストが実際の言語環境を晒します。重要なアカウントでは出口国の言語に設定してください。"),
        .langUnknown: Tr("出口国家常用语言未知，未评分（系统语言 %@）", "Exit country's common language unknown, not scored (system language %@)", "出口國家常用語言未知，未評分（系統語言 %@）", "出口国の主要言語不明、未採点（システム言語 %@）"),
        .langUnknownAdvice: Tr("冷门国家不强行判断，手动确认语言是否合理。", "No forced judgment for uncommon countries; check manually whether the language makes sense.", "冷門國家不強行判斷，手動確認語言是否合理。", "マイナーな国は無理に判定しません。言語が妥当か手動で確認してください。"),
        .dWebrtcDiff: Tr("STUN 出口 %@ 与当前出口 %@ 不同", "STUN exit %@ differs from current exit %@", "STUN 出口 %@ 與目前出口 %@ 不同", "STUN出口 %@ が現在の出口 %@ と異なります"),
        .dWebrtcDiffAdvice: Tr("开客户端 WebRTC 防漏（REJECT STUN/TURN 端口）或浏览器关 WebRTC，复测到无响应或与出口一致为止。",
                                "Enable WebRTC leak protection in your client (REJECT STUN/TURN ports) or disable WebRTC in the browser; retest until no response or matching exit.",
                                "開客戶端 WebRTC 防漏（REJECT STUN/TURN 連接埠）或瀏覽器關 WebRTC，複測到無回應或與出口一致為止。",
                                "クライアントでWebRTC漏れ防止（STUN/TURNポートをREJECT）を有効化するか、ブラウザでWebRTCを無効化し、応答なし/一致になるまで再測定してください。"),
        .dWebrtcBlocked: Tr("STUN 无响应，UDP 被拦，防漏生效", "STUN no response, UDP blocked, protection works", "STUN 無回應，UDP 被擋，防漏生效", "STUN応答なし、UDPブロック、防止有効"),
        .dWebrtcSame: Tr("STUN 出口与当前出口一致", "STUN exit matches current exit", "STUN 出口與目前出口一致", "STUN出口が現在の出口と一致"),
        .dWebrtcKeepAdvice: Tr("保持防漏设置，换客户端后复测。", "Keep leak protection on; retest after switching clients.", "保持防漏設定，換客戶端後複測。", "漏れ防止を維持し、クライアント変更後に再測定してください。"),
        .notCheckedUnscored: Tr("未检测，未评分", "Not checked, not scored", "未檢測，未評分", "未チェック、未採点"),
        .retestAdvice: Tr("点重测或一键全面体检。", "Tap Retest or run a full check.", "點重測或一鍵全面體檢。", "再測定するか総合チェックを実行してください。"),
        .dnsLeakTitle: Tr("DNS 泄露", "DNS Leak", "DNS 洩漏", "DNS漏れ"),
        .dnsUnscoredUnknown: Tr("解析器列表未拿到，未知，未评分", "Resolver list unavailable, unknown, not scored", "解析器清單未拿到，未知，未評分", "リゾルバ一覧取得できず、不明、未採点"),
        .dnsManualAdvice: Tr("点 DNS 卡片跳转 dnsleaktest.com 手动确认：解析器国家/运营商应与出口一致。",
                              "Use the DNS card link to verify on dnsleaktest.com: resolver country/ISP should match the exit.",
                              "點 DNS 卡片跳轉 dnsleaktest.com 手動確認：解析器國家/電信業者應與出口一致。",
                              "DNSカードのリンクから dnsleaktest.com で確認：リゾルバの国/ISPが出口と一致すべきです。"),
        .dnsSame: Tr("解析器国家与出口一致（%@）", "Resolver country matches exit (%@)", "解析器國家與出口一致（%@）", "リゾルバの国が出口と一致（%@）"),
        .dnsKeepAdvice: Tr("保持远程 DNS 设置。", "Keep remote DNS settings.", "保持遠端 DNS 設定。", "リモートDNS設定を維持してください。"),
        .dnsDiff: Tr("解析器国家 %@，出口 %@", "Resolver countries %@, exit %@", "解析器國家 %@，出口 %@", "リゾルバの国 %@、出口 %@"),
        .dnsDiffAdvice: Tr("若出现本地运营商解析器即泄露：客户端开远程 DNS / fake-ip，浏览器开安全 DNS 后复测。用公共远程 DNS 时国家不同不一定是泄露，看运营商是不是本地的。",
                            "A local-ISP resolver means a leak: enable remote DNS / fake-ip in the client and secure DNS in the browser, then retest. With public remote DNS, a different country is not necessarily a leak — check whether the ISP is local.",
                            "若出現本地電信業者解析器即洩漏：客戶端開遠端 DNS / fake-ip，瀏覽器開安全 DNS 後複測。用公共遠端 DNS 時國家不同不一定是洩漏，看電信業者是不是本地的。",
                            "地元ISPのリゾルバが出れば漏れです。クライアントでリモートDNS/fake-ip、ブラウザでセキュアDNSを有効化して再測定。公開リモートDNSでは国が違っても漏れとは限らず、ISPが地元かどうかで判断してください。"),
        .ipv6LeakTitle: Tr("IPv6 泄露", "IPv6 Leak", "IPv6 洩漏", "IPv6漏れ"),
        .ipv6None: Tr("无 IPv6 出口，少一个泄露面", "No IPv6 exit, one less leak surface", "無 IPv6 出口，少一個洩漏面", "IPv6出口なし、漏れ面が1つ少ない"),
        .ipv6NoneAdvice: Tr("纯 IPv4 出口反而省心；若客户端开 IPv6 记得复测。", "IPv4-only is simpler; if you enable IPv6 in the client, retest.", "純 IPv4 出口反而省心；若客戶端開 IPv6 記得複測。", "IPv4のみの方が安心。クライアントでIPv6を有効化したら再測定を。"),
        .ipv6Same: Tr("IPv6 出口 %@ 与 IPv4 同在 %@", "IPv6 exit %@ is in the same country as IPv4 (%@)", "IPv6 出口 %@ 與 IPv4 同在 %@", "IPv6出口 %@ はIPv4と同じ国（%@）"),
        .ipv6Diff: Tr("IPv6 出口在 %@，IPv4 出口在 %@，不一致", "IPv6 exit in %@, IPv4 exit in %@ — mismatch", "IPv6 出口在 %@，IPv4 出口在 %@，不一致", "IPv6出口は %@、IPv4出口は %@ で不一致"),
        .ipv6DiffAdvice: Tr("v6 绕过代理是常见泄露：客户端关 IPv6 或让 v6 也走同一出口，复测到同国家为止。",
                             "IPv6 bypassing the proxy is a common leak: disable IPv6 in the client or route v6 through the same exit; retest until countries match.",
                             "v6 繞過代理是常見洩漏：客戶端關 IPv6 或讓 v6 也走同一出口，複測到同國家為止。",
                             "IPv6がプロキシを迂回するのはよくある漏れ。クライアントでIPv6を切るか同じ出口を通し、国が一致するまで再測定を。"),
        .ipv6Unknown: Tr("有 IPv6 出口 %@，归属未知，未评分", "IPv6 exit %@ present, location unknown, not scored", "有 IPv6 出口 %@，歸屬未知，未評分", "IPv6出口 %@ あり、所在地不明、未採点"),
        .ipv6UnknownAdvice: Tr("点重测补查 IPv6 归属。", "Tap Retest to look up the IPv6 location.", "點重測補查 IPv6 歸屬。", "再測定してIPv6の所在地を確認してください。"),
        .proxyVpnFlag: Tr("代理/VPN 标记", "Proxy/VPN Flag", "代理/VPN 標記", "プロキシ/VPN判定"),
        .torAdvice: Tr("Tor 出口绝大多数平台直接拒绝，不要登账号。", "Most platforms reject Tor exits outright; do not sign in to accounts.", "Tor 出口絕大多數平台直接拒絕，不要登帳號。", "Tor出口はほとんどのプラットフォームが即拒否します。アカウントにログインしないでください。"),
        .proxyMarked: Tr("已被标记为代理/VPN 出口", "Flagged as proxy/VPN exit", "已被標記為代理/VPN 出口", "プロキシ/VPN出口と判定済み"),
        .proxyMarkedAdvice: Tr("换未被标记的住宅出口；已被公开数据库收录的 IP 伪装再好也会被识别。",
                                "Switch to an unflagged residential exit; IPs in public databases are recognized no matter how good the disguise.",
                                "換未被標記的住宅出口；已被公開資料庫收錄的 IP 偽裝再好也會被識別。",
                                "未判定の住宅出口に替えてください。公開データベースに載ったIPは偽装が良くても識別されます。"),
        .notProxyMarked: Tr("未被标记为代理/VPN", "Not flagged as proxy/VPN", "未被標記為代理/VPN", "プロキシ/VPNと判定されていません"),
        .notProxyAdvice: Tr("保持低调，别用这个出口刷量。", "Keep a low profile; do not abuse this exit.", "保持低調，別用這個出口刷量。", "目立たないようにし、この出口を乱用しないでください。"),
        .ipTypeHostingShort: Tr("机房/托管 IP，一眼是服务器", "Datacenter/hosting IP, obviously a server", "機房/託管 IP，一眼是伺服器", "データセンター/ホスティングIP、一目でサーバー"),
        .hostingAdvice: Tr("账号用途换住宅/家宽出口，机房 IP 只适合日常浏览。", "For accounts, switch to a residential exit; datacenter IPs suit casual browsing only.", "帳號用途換住宅/家用寬頻出口，機房 IP 只適合日常瀏覽。", "アカウント用途には住宅出口へ。データセンターIPは日常閲覧向けです。"),
        .mobileAdvice: Tr("移动 IP 伪装度不错，注意流量与稳定性。", "Mobile IPs disguise well; mind data usage and stability.", "行動 IP 偽裝度不錯，注意流量與穩定性。", "モバイルIPの偽装度は良好。通信量と安定性に注意。"),
        .residentialShort: Tr("住宅/宽带 IP", "Residential/broadband IP", "住宅/寬頻 IP", "住宅/ブロードバンドIP"),
        .residentialAdvice: Tr("最接近真实用户，保持即可。", "Closest to a real user; keep it.", "最接近真實使用者，保持即可。", "実ユーザーに最も近いです。このままでOK。"),
        .fingerprintTitle: Tr("字体/屏幕指纹", "Font/Screen Fingerprint", "字體/螢幕指紋", "フォント/画面フィンガープリント"),
        .fingerprintDetail: Tr("屏幕 %@ · %@ · 本机字体家族 %d 个 · 语言列表 %@",
                                "Screen %@ · %@ · %d local font families · Languages %@",
                                "螢幕 %@ · %@ · 本機字體家族 %d 個 · 語言清單 %@",
                                "画面 %@ · %@ · ローカルフォント %d 種 · 言語リスト %@"),
        .fingerprintAdvice: Tr("App 测不到浏览器 Canvas/WebGL 指纹，此项只提示不评分：指纹由屏幕、字体、语言、时区共同组成，换 IP 不换指纹仍可能被关联，隔离靠独立 Profile/设备。",
                                "The app cannot measure browser Canvas/WebGL fingerprints; this item is informational only. Fingerprints combine screen, fonts, language and timezone — changing IP alone may still link you; isolation needs separate profiles/devices.",
                                "App 測不到瀏覽器 Canvas/WebGL 指紋，此項只提示不評分：指紋由螢幕、字體、語言、時區共同組成，換 IP 不換指紋仍可能被關聯，隔離靠獨立 Profile/裝置。",
                                "アプリではブラウザのCanvas/WebGLフィンガープリントは測れません。本項目は参考のみ。指紋は画面・フォント・言語・タイムゾーンの組み合わせで、IPだけ変えても関連付けされる可能性があり、分離には別プロファイル/端末が必要です。"),
        .isolationTitle: Tr("账号隔离体检", "Account Isolation Check", "帳號隔離體檢", "アカウント分離チェック"),
        .isolationIntro: Tr("Chrome Profile 历史封号残留与账号隔离自检。说明：App 无法直接读取 Chrome 数据、也读不到封号记录，这是自检清单勾选 + 上方环境实测结合评估，勾得越实事求是越准。",
                             "Self-check for Chrome profile ban residue and account isolation. Note: the app cannot read Chrome data or ban records; this combines your checklist answers with the environment measurements above — the more honest, the more accurate.",
                             "Chrome Profile 歷史封號殘留與帳號隔離自檢。說明：App 無法直接讀取 Chrome 數據、也讀不到封號記錄，這是自檢清單勾選 + 上方環境實測結合評估，勾得越實事求是越準。",
                             "Chromeプロファイルの凍結残留とアカウント分離の自己チェック。注：アプリはChromeデータや凍結記録を読めません。チェックリスト回答と上記の環境実測を組み合わせた評価で、正直に答えるほど正確です。"),
        .answeredRisk: Tr("已答 %d/%d · 风险指数 %d", "Answered %d/%d · Risk index %d", "已答 %d/%d · 風險指數 %d", "回答 %d/%d · リスク指数 %d"),
        .resetChecklist: Tr("重置清单", "Reset List", "重置清單", "リストをリセット"),
        .riskPlus: Tr("风险 +%d", "Risk +%d", "風險 +%d", "リスク +%d"),
        .advicePrefix: Tr("建议：%@", "Advice: %@", "建議：%@", "アドバイス：%@"),
        .isolationGuideTitle: Tr("隔离建议（独立 Profile / 独立 IP / 清残留）",
                                  "Isolation Guide (separate profile / IP / cleanup)",
                                  "隔離建議（獨立 Profile / 獨立 IP / 清殘留）",
                                  "分離ガイド（別プロファイル / 別IP / 残留削除）"),
        .guide1: Tr("每号独立 Profile：Chrome 右上角头像 → 添加 → 每个账号一个 Profile，桌面快捷方式分开；不要在同一 Profile 里切换登录多个账号。",
                     "One profile per account: Chrome avatar menu → Add → a profile for each account, with separate shortcuts; never switch between accounts inside one profile.",
                     "每號獨立 Profile：Chrome 右上角頭像 → 新增 → 每個帳號一個 Profile，桌面捷徑分開；不要在同一 Profile 裡切換登入多個帳號。",
                     "アカウントごとに別プロファイル：Chromeのアバター→追加→各アカウント用プロファイルを作成し、ショートカットも分ける。同一プロファイル内でアカウントを切り替えない。"),
        .guide2: Tr("独立 IP：主力账号固定一条干净出口（先查纯净度+伪装度），小号、被封号用过的 IP 不再登主力号；时区、语言、地区与 IP 国家一致。",
                     "Separate IP: pin your main account to one clean exit (check purity + disguise first); never sign the main account in from IPs used by alts or banned accounts; keep timezone, language and region matching the IP country.",
                     "獨立 IP：主力帳號固定一條乾淨出口（先查純淨度+偽裝度），小號、被封號用過的 IP 不再登主力號；時區、語言、地區與 IP 國家一致。",
                     "別IP：メインアカウントはクリーンな出口1つに固定（まず純度+偽装度を確認）。サブや凍結アカウントで使ったIPではメインにログインしない。タイムゾーン・言語・地域をIPの国に合わせる。"),
        .guide3: Tr("清残留步骤：新 Profile 不登录旧 Google 账号同步；设置 → 隐私和安全 → 清除浏览数据（Cookie、缓存、站点数据）；隔离 Profile 只留必需扩展；开 WebRTC 防漏与远程 DNS 后用本 App 复测。",
                     "Cleanup: do not sign the old Google account into the new profile for sync; Settings → Privacy and security → Clear browsing data (cookies, cache, site data); keep only essential extensions; enable WebRTC protection and remote DNS, then retest with this app.",
                     "清殘留步驟：新 Profile 不登入舊 Google 帳號同步；設定 → 隱私權和安全性 → 清除瀏覽資料（Cookie、快取、網站資料）；隔離 Profile 只留必需擴充功能；開 WebRTC 防漏與遠端 DNS 後用本 App 複測。",
                     "残留削除：新プロファイルに旧Googleアカウントで同期ログインしない。設定→プライバシーとセキュリティ→閲覧履歴データを削除（Cookie、キャッシュ、サイトデータ）。必須の拡張機能のみ残し、WebRTC防止とリモートDNSを有効化して本アプリで再測定。"),
        .guide4: Tr("合规提醒：账号被封先走官方申诉；隔离是防关联、防误伤的卫生习惯，不要用新账号绕过平台封禁处罚。",
                     "Compliance: appeal bans through official channels first; isolation is hygiene against linkage and false positives — do not use new accounts to evade platform bans.",
                     "合規提醒：帳號被封先走官方申訴；隔離是防關聯、防誤傷的衛生習慣，不要用新帳號繞過平台封禁處罰。",
                     "コンプライアンス：凍結はまず公式の異議申し立てを。分離は関連付けと誤判定を防ぐ衛生習慣であり、新アカウントでプラットフォームの凍結処分を回避しないでください。"),
        .notEvaluated: Tr("未评估", "Not evaluated", "未評估", "未評価"),
        .riskHigh: Tr("高风险", "High risk", "高風險", "高リスク"),
        .riskMedium: Tr("中风险", "Medium risk", "中風險", "中リスク"),
        .riskLow: Tr("低风险", "Low risk", "低風險", "低リスク"),
        .estimatedFormat: Tr("%@（预估）", "%@ (estimated)", "%@（預估）", "%@（推定）"),
        .cl1Title: Tr("多个账号共用同一个 Chrome Profile？", "Do multiple accounts share one Chrome profile?", "多個帳號共用同一個 Chrome Profile？", "複数アカウントで同じChromeプロファイルを共有していますか？"),
        .cl1Why: Tr("同一 Profile 里的 Cookie、本地存储、登录状态互通，平台很容易把几个账号关联成同一人。",
                     "Cookies, local storage and sign-in state are shared inside one profile, so platforms easily link the accounts to one person.",
                     "同一 Profile 裡的 Cookie、本地儲存、登入狀態互通，平台很容易把幾個帳號關聯成同一人。",
                     "同一プロファイル内ではCookie・ローカルストレージ・ログイン状態が共有され、プラットフォームがアカウントを同一人物に関連付けやすくなります。"),
        .cl1Advice: Tr("每个账号一个独立 Profile（Chrome 头像菜单 → 添加），不要在同一 Profile 里来回切换登录不同账号。",
                        "One profile per account (Chrome avatar menu → Add); do not switch between accounts inside one profile.",
                        "每個帳號一個獨立 Profile（Chrome 頭像選單 → 新增），不要在同一 Profile 裡來回切換登入不同帳號。",
                        "アカウントごとに別プロファイル（Chromeアバターメニュー→追加）。同一プロファイル内でアカウントを切り替えないでください。"),
        .cl2Title: Tr("换账号 / 新 Profile 前，清过 Cookie、缓存和站点数据？", "Did you clear cookies, cache and site data before switching accounts / profiles?", "換帳號 / 新 Profile 前，清過 Cookie、快取和網站資料？", "アカウント/プロファイル切替前にCookie・キャッシュ・サイトデータを削除しましたか？"),
        .cl2Why: Tr("旧 Cookie、LocalStorage、Service Worker 会残留旧账号标识，新账号一登录就可能被关联。",
                     "Old cookies, LocalStorage and Service Workers retain old account identifiers; a new account can be linked at first sign-in.",
                     "舊 Cookie、LocalStorage、Service Worker 會殘留舊帳號標識，新帳號一登入就可能被關聯。",
                     "旧Cookie、LocalStorage、Service Workerに旧アカウントの識別子が残り、新アカウントの初回ログインで関連付けされる可能性があります。"),
        .cl2Advice: Tr("清残留：设置 → 隐私和安全 → 清除浏览数据，勾 Cookie、缓存、站点数据；或直接用全新 Profile，不导入旧数据。",
                        "Clean up: Settings → Privacy and security → Clear browsing data, tick cookies, cache and site data; or use a brand-new profile without importing old data.",
                        "清殘留：設定 → 隱私權和安全性 → 清除瀏覽資料，勾 Cookie、快取、網站資料；或直接用全新 Profile，不匯入舊資料。",
                        "残留削除：設定→プライバシーとセキュリティ→閲覧履歴データを削除でCookie・キャッシュ・サイトデータにチェック。または旧データをインポートしない新規プロファイルを使用。"),
        .cl3Title: Tr("同一个出口 IP 登录过已被封 / 受限的账号？", "Has this exit IP signed in to a banned/restricted account?", "同一個出口 IP 登入過已被封 / 受限的帳號？", "この出口IPで凍結/制限アカウントにログインしたことがありますか？"),
        .cl3Why: Tr("出口 IP 是最强的关联信号之一，被封账号用过的 IP 再登新账号，风控会重点盯。",
                     "Exit IP is one of the strongest linkage signals; a new account on a banned account's IP gets extra scrutiny.",
                     "出口 IP 是最強的關聯訊號之一，被封帳號用過的 IP 再登新帳號，風控會重點盯。",
                     "出口IPは最も強い関連付けシグナルの1つ。凍結アカウントで使ったIPの新アカウントは重点監視されます。"),
        .cl3Advice: Tr("主力账号固定用干净的独立出口（如珍藏级家宽），不要和被封/受限账号共用同一 IP；换 IP 后先在本 App 查纯净度与伪装度。",
                        "Pin main accounts to a clean, separate exit (e.g. treasure-grade residential); never share an IP with banned/restricted accounts; check purity and disguise here after switching IPs.",
                        "主力帳號固定用乾淨的獨立出口（如珍藏級家用寬頻），不要和被封/受限帳號共用同一 IP；換 IP 後先在本 App 查純淨度與偽裝度。",
                        "メインアカウントはクリーンな別出口（優良級住宅など）に固定し、凍結/制限アカウントとIPを共有しない。IP変更後は本アプリで純度と偽装度を確認。"),
        .cl4Title: Tr("多个账号共用同一套指纹环境（同一浏览器 / 设备，未隔离）？", "Do multiple accounts share one fingerprint environment (same browser/device, no isolation)?", "多個帳號共用同一套指紋環境（同一瀏覽器 / 裝置，未隔離）？", "複数アカウントで同じ指紋環境（同一ブラウザ/端末、分離なし）を共有していますか？"),
        .cl4Why: Tr("Canvas、WebGL、字体、屏幕、时区语言组成的浏览器指纹相同，换 IP 也可能被认出是同一台机器。",
                     "Identical browser fingerprints (Canvas, WebGL, fonts, screen, timezone, language) can identify the same machine even after an IP change.",
                     "Canvas、WebGL、字體、螢幕、時區語言組成的瀏覽器指紋相同，換 IP 也可能被認出是同一台機器。",
                     "Canvas、WebGL、フォント、画面、タイムゾーン、言語からなるブラウザ指紋が同じだと、IPを変えても同一端末と特定される可能性があります。"),
        .cl4Advice: Tr("至少做到 Profile 隔离 + 时区语言与 IP 一致；要求高的账号用独立设备或独立浏览器环境，不要只换 IP。",
                        "At minimum: profile isolation plus timezone/language matching the IP; high-value accounts need separate devices or browser environments — IP changes alone are not enough.",
                        "至少做到 Profile 隔離 + 時區語言與 IP 一致；要求高的帳號用獨立裝置或獨立瀏覽器環境，不要只換 IP。",
                        "最低限プロファイル分離＋タイムゾーン/言語をIPに一致。重要なアカウントは別端末/別ブラウザ環境を使い、IP変更だけに頼らないでください。"),
        .cl5Title: Tr("用公共 / 共享节点登录过主力账号？", "Have you signed a main account in through a public/shared node?", "用公共 / 共享節點登入過主力帳號？", "公共/共有ノードでメインアカウントにログインしたことがありますか？"),
        .cl5Why: Tr("公共节点 IP 被大量陌生人共用，可能早已进黑名单或登过被封账号，主力号容易被连带风控。",
                     "Public node IPs are shared by many strangers and may already be blacklisted or tied to banned accounts, putting main accounts at risk.",
                     "公共節點 IP 被大量陌生人共用，可能早已進黑名單或登過被封帳號，主力號容易被連帶風控。",
                     "公共ノードIPは多くの他人と共有され、既にブラックリスト入りや凍結アカウントと紐付いている可能性があり、メインアカウントが巻き込まれます。"),
        .cl5Advice: Tr("主力账号只走自己的干净出口；公共节点只用于日常浏览，别登重要账号。",
                        "Main accounts only on your own clean exit; public nodes are for casual browsing, never important accounts.",
                        "主力帳號只走自己的乾淨出口；公共節點只用於日常瀏覽，別登重要帳號。",
                        "メインアカウントは自分のクリーンな出口のみ。公共ノードは日常閲覧専用で、重要アカウントには使わないでください。"),
        .cl6Title: Tr("装了可能暴露真实 IP / 地区 / 语言的扩展，或扩展很多？", "Do you have extensions that may expose real IP/region/language, or many extensions?", "裝了可能暴露真實 IP / 地區 / 語言的擴充功能，或擴充功能很多？", "実IP/地域/言語を晒す可能性のある拡張機能、または多数の拡張機能を入れていますか？"),
        .cl6Why: Tr("部分扩展会发自己的网络请求、改语言或暴露时区，扩展组合本身也是指纹的一部分。",
                     "Some extensions make their own requests, change language or expose timezone; the extension set itself is part of your fingerprint.",
                     "部分擴充功能會發自己的網路請求、改語言或暴露時區，擴充功能組合本身也是指紋的一部分。",
                     "一部の拡張機能は独自のリクエストを送ったり言語を変更したりタイムゾーンを晒します。拡張機能の組み合わせ自体も指紋の一部です。"),
        .cl6Advice: Tr("隔离 Profile 里只留必需扩展，关掉会改语言/时区或自带代理的扩展；每个 Profile 的扩展组合尽量简单一致。",
                        "Keep only essential extensions in isolated profiles; disable ones that change language/timezone or bundle proxies; keep each profile's set simple and consistent.",
                        "隔離 Profile 裡只留必需擴充功能，關掉會改語言/時區或自帶代理的擴充功能；每個 Profile 的擴充功能組合盡量簡單一致。",
                        "分離プロファイルには必須の拡張機能のみ残し、言語/タイムゾーンを変更するものやプロキシ内蔵のものは無効化。各プロファイルの構成はシンプルに統一を。"),
        .cl7Title: Tr("浏览器时区 / 语言与出口 IP 国家不一致？", "Do browser timezone/language mismatch the exit IP country?", "瀏覽器時區 / 語言與出口 IP 國家不一致？", "ブラウザのタイムゾーン/言語が出口IPの国と不一致ですか？"),
        .cl7Why: Tr("IP 在美国、时区在台北、语言中文，是典型的代理特征，风控一眼能看出伪装不完整。",
                     "IP in the US, timezone in Taipei, language Chinese — a classic proxy tell that risk systems spot instantly.",
                     "IP 在美國、時區在台北、語言中文，是典型的代理特徵，風控一眼能看出偽裝不完整。",
                     "IPは米国、タイムゾーンは台北、言語は中国語——典型的なプロキシの痕跡で、審査に即座に見抜かれます。"),
        .cl7Advice: Tr("把系统/浏览器时区、语言、地区改成与出口 IP 国家一致；改完用本 App 伪装度复测。",
                        "Set system/browser timezone, language and region to match the exit country; retest disguise here afterwards.",
                        "把系統/瀏覽器時區、語言、地區改成與出口 IP 國家一致；改完用本 App 偽裝度複測。",
                        "システム/ブラウザのタイムゾーン・言語・地域を出口国に合わせ、変更後に本アプリで偽装度を再測定してください。"),
        .cl8Title: Tr("多个账号共用同一邮箱、手机号或支付方式？", "Do multiple accounts share an email, phone number or payment method?", "多個帳號共用同一信箱、手機號或支付方式？", "複数アカウントで同じメール・電話番号・支払い方法を共有していますか？"),
        .cl8Why: Tr("找回邮箱、手机号、支付卡相同，是平台关联账号的硬证据，比 IP 还难解释。",
                     "Shared recovery email, phone or payment card is hard evidence linking accounts — harder to explain than IP.",
                     "找回信箱、手機號、支付卡相同，是平台關聯帳號的硬證據，比 IP 還難解釋。",
                     "復旧用メール・電話番号・支払いカードの共有はアカウント関連付けの決定的証拠で、IPより説明が困難です。"),
        .cl8Advice: Tr("每个重要账号独立邮箱与手机号，支付方式不混用；不要用被封账号的找回方式注册新账号。",
                        "Separate email and phone for each important account; do not mix payment methods; never register a new account with a banned account's recovery details.",
                        "每個重要帳號獨立信箱與手機號，支付方式不混用；不要用被封帳號的找回方式註冊新帳號。",
                        "重要なアカウントごとにメールと電話番号を分け、支払い方法を混用しない。凍結アカウントの復旧情報で新アカウントを登録しないでください。"),
        .cl9Title: Tr("账号被封 / 受限后，立刻在同一设备同一网络注册或登录新账号？", "After a ban/restriction, did you immediately register or sign in to a new account on the same device/network?", "帳號被封 / 受限後，立刻在同一裝置同一網路註冊或登入新帳號？", "凍結/制限直後に、同じ端末・同じネットワークで新アカウントを登録/ログインしましたか？"),
        .cl9Why: Tr("封号后短时间内同设备同 IP 出现新账号，是风控重点拦截的模式。",
                     "A new account appearing on the same device and IP shortly after a ban is a pattern risk systems specifically block.",
                     "封號後短時間內同裝置同 IP 出現新帳號，是風控重點攔截的模式。",
                     "凍結直後に同じ端末・同じIPで新アカウントが現れるのは、審査が重点的にブロックするパターンです。"),
        .cl9Advice: Tr("先走官方申诉；确需新账号也要换干净环境并遵守平台规则，不要用新账号绕过封禁处罚。",
                        "Appeal through official channels first; if a new account is truly needed, use a clean environment and follow platform rules — do not evade ban penalties.",
                        "先走官方申訴；確需新帳號也要換乾淨環境並遵守平台規則，不要用新帳號繞過封禁處罰。",
                        "まず公式の異議申し立てを。新アカウントが本当に必要な場合もクリーンな環境でプラットフォームのルールを守り、凍結処分の回避に使わないでください。"),
        .cl10Title: Tr("新 Profile 导入 / 同步过旧 Profile 的书签、密码、扩展或登录状态？", "Did the new profile import/sync bookmarks, passwords, extensions or sign-in state from the old profile?", "新 Profile 匯入 / 同步過舊 Profile 的書籤、密碼、擴充功能或登入狀態？", "新プロファイルに旧プロファイルのブックマーク・パスワード・拡張機能・ログイン状態をインポート/同期しましたか？"),
        .cl10Why: Tr("同步会把旧账号的 Cookie、扩展和标识带进新环境，隔离等于白做。",
                      "Sync carries old cookies, extensions and identifiers into the new environment, undoing the isolation.",
                      "同步會把舊帳號的 Cookie、擴充功能和標識帶進新環境，隔離等於白做。",
                      "同期は旧アカウントのCookie・拡張機能・識別子を新環境に持ち込み、分離を無効にします。"),
        .cl10Advice: Tr("新 Profile 不要登录旧 Google 账号同步；需要的书签手动导出导入，别整包迁移。",
                         "Do not sign the old Google account into the new profile; export/import needed bookmarks manually instead of migrating everything.",
                         "新 Profile 不要登入舊 Google 帳號同步；需要的書籤手動匯出匯入，別整包遷移。",
                         "新プロファイルに旧Googleアカウントで同期ログインしない。必要なブックマークは手動でエクスポート/インポートし、一括移行しないでください。"),
        .reportCard: Tr("全面体检报告", "Full Check Report", "全面體檢報告", "総合チェックレポート"),
        .reportHint: Tr("生成可分享的报告卡图片，或复制文本报告", "Generate a shareable report image, or copy the text report", "生成可分享的報告卡圖片，或複製文字報告", "共有用レポート画像を生成、またはテキストレポートをコピー"),
        .copyReport: Tr("复制文本报告", "Copy Text Report", "複製文字報告", "テキストレポートをコピー"),
        .copied: Tr("已复制", "Copied", "已複製", "コピー済み"),
        .makeReportImage: Tr("生成报告图", "Create Report Image", "生成報告圖", "レポート画像を作成"),
        .shareReportImage: Tr("分享报告图", "Share Report Image", "分享報告圖", "レポート画像を共有"),
        .shareTextReport: Tr("分享文本报告", "Share Text Report", "分享文字報告", "テキストレポートを共有"),
        .reportTitle: Tr("节点全面体检报告", "Node Full Check Report", "節點全面體檢報告", "ノード総合チェックレポート"),
        .reportExit: Tr("出口：%@", "Exit: %@", "出口：%@", "出口：%@"),
        .reportIPv6: Tr("IPv6：%@", "IPv6: %@", "IPv6：%@", "IPv6：%@"),
        .reportLocation: Tr("归属地：%@", "Location: %@", "歸屬地：%@", "所在地：%@"),
        .reportISP: Tr("运营商：%@", "ISP: %@", "電信業者：%@", "ISP：%@"),
        .reportDisguise: Tr("伪装度：%d/100（%@）· 账号隔离：%@", "Disguise: %d/100 (%@) · Isolation: %@", "偽裝度：%d/100（%@）· 帳號隔離：%@", "偽装度：%d/100（%@）· アカウント分離：%@"),
        .reportASN: Tr("ASN：%@", "ASN: %@", "ASN：%@", "ASN：%@"),
        .reportUnlock: Tr("解锁：", "Unlocks: ", "解鎖：", "可否："),
        .reportFooter: Tr("节点测速 v1.2.1 · 作者小杜", "Node Speed v1.2.1 · by 小杜", "節點測速 v1.2.1 · 作者小杜", "ノード速度 v1.2.1 · 作者 小杜"),
        .rtTitle: Tr("【节点全面体检报告】%@", "[Node Full Check Report] %@", "【節點全面體檢報告】%@", "【ノード総合チェックレポート】%@"),
        .rtExit: Tr("出口 IP：%@  IPv6：%@", "Exit IP: %@  IPv6: %@", "出口 IP：%@  IPv6：%@", "出口IP：%@  IPv6：%@"),
        .rtLocation: Tr("归属地：%@ %@ %@ · 时区 %@", "Location: %@ %@ %@ · TZ %@", "歸屬地：%@ %@ %@ · 時區 %@", "所在地：%@ %@ %@ · TZ %@"),
        .rtISP: Tr("运营商：%@ · ASN：%@（%@）", "ISP: %@ · ASN: %@ (%@)", "電信業者：%@ · ASN：%@（%@）", "ISP：%@ · ASN：%@（%@）"),
        .rtCompany: Tr("企业归属：%@ · 网段：%@ · RPKI：%@", "Company: %@ · Prefix: %@ · RPKI: %@", "企業歸屬：%@ · 網段：%@ · RPKI：%@", "企業：%@ · プレフィックス：%@ · RPKI：%@"),
        .rtReverse: Tr("反向 DNS：%@ · 网段注册：%@", "Reverse DNS: %@ · Registered: %@", "反向 DNS：%@ · 網段註冊：%@", "逆引きDNS：%@ · 登録：%@"),
        .rtPurity: Tr("纯净度：%d/100（%@）", "Purity: %d/100 (%@)", "純淨度：%d/100（%@）", "純度：%d/100（%@）"),
        .rtAvg: Tr("平均延迟：%d ms · 下载：%.1f Mbps", "Avg latency: %d ms · Download: %.1f Mbps", "平均延遲：%d ms · 下載：%.1f Mbps", "平均遅延：%d ms · ダウンロード：%.1f Mbps"),
        .rtTarget: Tr("  %@：%d ms（最快 %d / 最慢 %d，DNS %@，成功 %d%%）",
                       "  %@: %d ms (fastest %d / slowest %d, DNS %@, success %d%%)",
                       "  %@：%d ms（最快 %d / 最慢 %d，DNS %@，成功 %d%%）",
                       "  %@：%d ms（最速 %d / 最遅 %d、DNS %@、成功 %d%%）"),
        .rtTargetTimeout: Tr("  %@：超时", "  %@: timeout", "  %@：逾時", "  %@：タイムアウト"),
        .rtStreaming: Tr("流媒体/AI 解锁：", "Streaming/AI unlocks:", "串流/AI 解鎖：", "配信/AI可否："),
        .rtStreamItem: Tr("  %@：%@（地区 %@，%@）", "  %@: %@ (region %@, %@)", "  %@：%@（地區 %@，%@）", "  %@：%@（地域 %@、%@）"),
        .rtDNS: Tr("DNS 泄露：%@", "DNS leak: %@", "DNS 洩漏：%@", "DNS漏れ：%@"),
        .rtWebrtc: Tr("WebRTC 候选：", "WebRTC candidates:", "WebRTC 候選：", "WebRTC候補："),
        .rtPorts: Tr("端口可用性：", "Port availability:", "連接埠可用性：", "ポート可用性："),
        .rtBlacklist: Tr("黑名单多源：", "Blacklist sources:", "黑名單多源：", "ブラックリスト各ソース："),
        .rtDisguise: Tr("伪装度：%d/100（%@）", "Disguise: %d/100 (%@)", "偽裝度：%d/100（%@）", "偽装度：%d/100（%@）"),
        .rtSysEnv: Tr("  系统环境：时区 %@ · 地区 %@ · 语言 %@ · 屏幕 %@ · %@",
                       "  System: TZ %@ · Region %@ · Language %@ · Screen %@ · %@",
                       "  系統環境：時區 %@ · 地區 %@ · 語言 %@ · 螢幕 %@ · %@",
                       "  システム：TZ %@ · 地域 %@ · 言語 %@ · 画面 %@ · %@"),
        .rtFix: Tr("    修复：%@", "    Fix: %@", "    修復：%@", "    修正：%@"),
        .rtIsolation: Tr("账号隔离体检（自检清单，已答 %d/%d）：%@，风险指数 %d",
                          "Account isolation (self-check, answered %d/%d): %@, risk index %d",
                          "帳號隔離體檢（自檢清單，已答 %d/%d）：%@，風險指數 %d",
                          "アカウント分離（自己チェック、回答 %d/%d）：%@、リスク指数 %d"),
        .rtIsolationNote: Tr("  说明：App 无法直接读取 Chrome Profile 数据，以下为自检勾选结果，不代表读到了封号记录。",
                              "  Note: the app cannot read Chrome profile data; below are self-check answers, not ban records.",
                              "  說明：App 無法直接讀取 Chrome Profile 數據，以下為自檢勾選結果，不代表讀到了封號記錄。",
                              "  注：アプリはChromeプロファイルデータを読めません。以下は自己チェックの回答であり、凍結記録ではありません。"),
        .rtChecklistRisk: Tr("（风险 +%d）", " (risk +%d)", "（風險 +%d）", "（リスク +%d）"),
        .rtUnanswered: Tr("未答", "unanswered", "未答", "未回答"),
        .rtFooter: Tr("—— 节点测速 v1.2.1 · 作者小杜", "— Node Speed v1.2.1 · by 小杜", "—— 節點測速 v1.2.1 · 作者小杜", "—— ノード速度 v1.2.1 · 作者 小杜"),
        .historyTitle: Tr("历史记录", "History", "歷史記錄", "履歴"),
        .noRecords: Tr("暂无记录", "No records yet", "暫無記錄", "記録なし"),
        .historySummary: Tr("%dms %.0fMbps 纯净%d分", "%dms %.0fMbps purity %d", "%dms %.0fMbps 純淨%d分", "%dms %.0fMbps 純度%d"),
        .historyDisguisePart: Tr(" 伪装%d分", " disguise %d", " 偽裝%d分", " 偽装%d"),
    ]
}

// MARK: 首次使用教程（液态玻璃分页，可跳过，设置里可重看）
struct OnboardingView: View {
    @EnvironmentObject var lang: LanguageManager
    var onFinish: () -> Void
    @State private var page = 0

    private var pages: [(icon: String, title: LKey, text: LKey, color: Color)] {
        [
            ("gauge.with.dots.needle.67percent", .ob1Title, .ob1Text, .cyan),
            ("timer", .ob2Title, .ob2Text, .green),
            ("checkmark.shield.fill", .ob3Title, .ob3Text, .teal),
            ("eye.slash.fill", .ob4Title, .ob4Text, .orange),
        ]
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.cyan.opacity(0.18), Color(.systemBackground), Color.teal.opacity(0.14)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(spacing: 8) {
                HStack {
                    Spacer()
                    if page < pages.count - 1 {
                        Button(L10n.t(.skip)) { onFinish() }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 14).padding(.vertical, 7)
                            .glassEffect(.regular.interactive(), in: .capsule)
                    }
                }
                .frame(height: 36)
                .padding(.horizontal)

                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { i in
                        VStack(spacing: 22) {
                            Image(systemName: pages[i].icon)
                                .font(.system(size: 64, weight: .medium))
                                .foregroundStyle(pages[i].color)
                                .frame(width: 132, height: 132)
                                .glassEffect(.regular, in: Circle())
                            Text(L10n.t(pages[i].title))
                                .font(.title.weight(.bold))
                                .multilineTextAlignment(.center)
                            Text(L10n.t(pages[i].text))
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 8)
                        }
                        .padding(28)
                        .frame(maxWidth: .infinity)
                        .glassEffect(.regular, in: .rect(cornerRadius: 32))
                        .padding(.horizontal, 20)
                        .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .animation(.easeInOut, value: page)

                Button {
                    if page < pages.count - 1 {
                        withAnimation(.easeInOut) { page += 1 }
                    } else {
                        onFinish()
                    }
                } label: {
                    Text(page < pages.count - 1 ? L10n.t(.next) : L10n.t(.startUsing))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }
}
