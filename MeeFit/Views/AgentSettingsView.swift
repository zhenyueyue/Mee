import SwiftUI

/// 外部 Agent 接口配置、JSON 调试注入与苹果生态能力设置页（完全统一为 Mee 冰蓝大圆角卡片风格）
struct AgentSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    @State private var rawJSONInput: String = ""
    @State private var jsonResultMessage: String?

    var body: some View {
        ZStack {
            MeeTheme.skyBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // 清爽自定义顶栏
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Agent 与系统设置")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                        Text("配置外部 Agent 接口与苹果原生能力")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(MeeTheme.greetingBlue)
                    }

                    Spacer()

                    Button {
                        store.saveAgentConfig()
                        dismiss()
                    } label: {
                        Text("完成")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.brandBlue)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.white)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        agentEndpointCard
                        jsonInjectionCard
                        appleEcosystemCard
                        versionFooter
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
        }
    }

    // MARK: - 卡片 1：外部 Agent 接口配置
    private var agentEndpointCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            cardHeader(icon: "sparkles", title: "外部 Agent 同步接口")

            Toggle(isOn: $store.agentConfig.useMockMode) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("本地模拟周计划模式")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                    Text("关闭后将通过 HTTP 接口拉取外部 Agent 课表")
                        .font(.system(size: 12))
                        .foregroundStyle(MeeTheme.textSecondary)
                }
            }
            .tint(MeeTheme.brandBlue)
            .onChange(of: store.agentConfig.useMockMode) { _, _ in
                store.saveAgentConfig()
            }

            if !store.agentConfig.useMockMode {
                VStack(spacing: 10) {
                    TextField("Agent Base URL (如 https://api.xxx.com/v1)", text: $store.agentConfig.baseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(size: 14))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(MeeTheme.optionIdleBg)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    SecureField("Bearer API Key（可选）", text: $store.agentConfig.apiKey)
                        .font(.system(size: 14))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(MeeTheme.optionIdleBg)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

            Button {
                store.saveAgentConfig()
                Task { await store.syncFromExternalAgent() }
            } label: {
                HStack(spacing: 8) {
                    if store.isSyncingAgent {
                        ProgressView().tint(.white).scaleEffect(0.85)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 14, weight: .bold))
                    }
                    Text("立即拉取最新整周计划")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(MeeTheme.heroCardGradient)
                .clipShape(Capsule())
            }

            HStack(spacing: 6) {
                Circle()
                    .fill(MeeTheme.vitalityGreen)
                    .frame(width: 7, height: 7)
                Text(store.agentConfig.lastSyncNote)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(MeeTheme.textSecondary)
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
        )
        .shadow(color: MeeTheme.brandBlue.opacity(0.06), radius: 14, y: 6)
    }

    // MARK: - 卡片 2：JSON 联调注入
    private var jsonInjectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            cardHeader(icon: "curlybraces", title: "外部 Agent JSON 联调注入")

            TextEditor(text: $rawJSONInput)
                .font(.system(size: 12, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(10)
                .frame(minHeight: 96)
                .background(MeeTheme.optionIdleBg)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Button {
                if let err = store.applyRawAgentJSON(rawJSONInput) {
                    jsonResultMessage = err
                } else {
                    jsonResultMessage = "导入成功，已实时覆盖本周训练计划！"
                }
            } label: {
                Text("应用此 JSON 覆盖本周计划")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MeeTheme.brandBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(MeeTheme.softBlueFill)
                    .clipShape(Capsule())
            }

            if let msg = jsonResultMessage {
                Text(msg)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(msg.contains("失败") ? Color.red : MeeTheme.vitalityGreen)
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
        )
        .shadow(color: MeeTheme.brandBlue.opacity(0.06), radius: 14, y: 6)
    }

    // MARK: - 卡片 3：苹果生态原生能力
    private var appleEcosystemCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            cardHeader(icon: "apple.logo", title: "苹果生态原生能力")

            ecosystemRow(
                icon: "platter.filled.top.iphone",
                iconColor: MeeTheme.brandBlue,
                title: "灵动岛组间倒计时",
                subtitle: "休息态自动联动锁屏与灵动岛",
                badge: "已就绪",
                badgeColor: MeeTheme.vitalityGreen
            )

            Divider().overlay(MeeTheme.softBlueBorder.opacity(0.6))

            Button {
                Task {
                    let ok = await HealthKitManager.shared.requestAuthorization()
                    store.healthKitAuthorized = ok
                }
            } label: {
                ecosystemRow(
                    icon: "heart.fill",
                    iconColor: Color(hex: 0xFF4D6D),
                    title: "Apple 健康 (HealthKit)",
                    subtitle: "写入力量训练记录与读取恢复状态",
                    badge: store.healthKitAuthorized ? "已授权" : "点击授权",
                    badgeColor: store.healthKitAuthorized ? MeeTheme.vitalityGreen : MeeTheme.brandBlue
                )
            }
            .buttonStyle(.plain)

            Divider().overlay(MeeTheme.softBlueBorder.opacity(0.6))

            ecosystemRow(
                icon: "applewatch",
                iconColor: MeeTheme.textPrimary,
                title: "Apple Watch 联动",
                subtitle: "WatchConnectivity 通信骨架已预留",
                badge: WatchSyncManager.shared.connectionStatusText,
                badgeColor: MeeTheme.textSecondary
            )
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
        )
        .shadow(color: MeeTheme.brandBlue.opacity(0.06), radius: 14, y: 6)
    }

    private var versionFooter: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "2"
        return Text("MeeFit v\(version) (Build \(build))")
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(MeeTheme.textSecondary.opacity(0.75))
            .padding(.top, 4)
    }

    private func cardHeader(icon: String, title: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(MeeTheme.brandBlue)
                .frame(width: 28, height: 28)
                .background(MeeTheme.softBlueFill)
                .clipShape(Circle())
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(MeeTheme.textPrimary)
        }
    }

    private func ecosystemRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        badge: String,
        badgeColor: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 36, height: 36)
                .background(MeeTheme.optionIdleBg)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(MeeTheme.textPrimary)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(MeeTheme.textSecondary)
            }

            Spacer()

            Text(badge)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(badgeColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(badgeColor.opacity(0.12))
                .clipShape(Capsule())
        }
    }
}
