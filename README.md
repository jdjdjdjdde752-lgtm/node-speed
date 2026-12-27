# 节点测速

测当前节点出口、延迟、下载速度与 IP 纯净度，并做流媒体解锁、DNS/WebRTC 泄露、端口与黑名单等特殊检测。液态玻璃 UI，要求 iOS 26。

## 功能（v1.1.0）
- 当前出口详情：IPv4 / IPv6 出口、归属地、ASN 归属与类型、企业归属、运营商、时区、反向 DNS、网段/路由、RPKI 授权、网段名称与注册/更新日期、ipquery 风险分（ipify / ipwho.is / ipquery / ipapi.is / RIPEstat 多源交叉）
- 延迟测速：Google / YouTube / GitHub / Cloudflare / Apple 多目标，每目标 5 次采样可展开看最快/平均/最慢与逐次分布，DNS 解析耗时单列，ms + 抖动 + 成功率，大仪表盘
- 下载测速：Cloudflare 分段下载，实时 Mbps 曲线
- IP 纯净度（照 cleanip.io 板块）：总分/100 + 等级（珍藏/合格/一般/高危）、风险概览标记、评估与建议逐项加减分且每项可展开说明、技术指标
- 流媒体 / AI 解锁：Netflix、YouTube Premium、Disney+、ChatGPT、OpenAI API、Claude、TikTok 可达性与地区判断，以站点实际响应为据，拿不准标未知
- DNS 泄露检测：唯一子域名触发解析器记录 + Cloudflare trace 对照，拿不到结果标未知并给 dnsleaktest.com / ipleak.net 跳转
- WebRTC 泄露详细：Google / Cloudflare / Twilio 三个 STUN 服务器逐条映射地址与判定
- 端口 / 协议可用性：443 / 80 / 53(TCP) / 853(DoT) / 22 连通与耗时，UDP 出站（WireGuard 参考）提示
- 黑名单 / IP 历史多源：ipquery 风险分、ipapi.is 标记真查；AbuseIPDB / Scamalytics / IPQS / CleanIP / VirusTotal 跳转查询，不编造分数
- 一键全面体检：串联全部检测，生成可分享的报告卡图片与文本报告（复制/分享）
- IPQS 欺诈分需密钥，App 不编造分数（75+ 留意 / 85+ 高风险 / 90+ 滥用记录）
- 历史记录存档 + 延迟趋势图
- 背景跟随系统，设置可切浅色/深色；作者小杜

## 安装
Releases 下载 NodeSpeed.ipa，AltStore / SideStore / 爱思助手自签（免费 Apple ID 7 天续签）。
