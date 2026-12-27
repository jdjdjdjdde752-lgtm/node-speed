# 节点测速

测当前节点出口、延迟、下载速度与 IP 纯净度，并做流媒体解锁、DNS/WebRTC 泄露、端口与黑名单等特殊检测。液态玻璃 UI，要求 iOS 26。

## 功能（v1.2.0 新增）
- 伪装度评分 0–100（伪装强/良好/一般/暴露明显）：出口 IP 国家 vs 系统时区、系统地区/语言 vs IP 国家、WebRTC 泄露、DNS 泄露、IPv6 泄露（v4/v6 出口国家不一致）、代理/VPN/Tor 标记、机房 IP，逐项加减分明细 + 修复建议；字体/屏幕指纹只提示不评分（App 测不到浏览器 Canvas/WebGL 指纹）
- Chrome Profile 历史封号残留与账号隔离体检：10 项清单自检（多账号共用 Profile、Cookie/缓存清理、同 IP 登过被封账号、指纹共用、公共节点登主力号、扩展暴露、时区语言不一致、共用邮箱/手机号/支付、封号后同设备同网络立刻注册、导入旧 Profile 同步），勾选后给风险等级 + 风险指数 + 逐项隔离建议（每号独立 Profile / 独立 IP / 清残留步骤）；App 无法直接读取 Chrome 数据、读不到封号记录，这是自检清单 + 环境实测结合
- 伪装度与隔离体检并入一键全面体检、文本报告与报告图，历史记录带伪装度分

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
