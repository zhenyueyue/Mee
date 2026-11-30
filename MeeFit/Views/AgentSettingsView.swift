import SwiftUI

/// 外部 Agent 接口配置、JSON 调试注入与苹果生态能力（HealthKit / 灵动岛 / Watch）设置页
struct AgentSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    @State private var rawJSONInput: String = ""
    @State private var jsonResultMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("外部 Agent 接口配置") {
                    Toggle("使用本地模拟 Agent 引擎", isOn: $store.agentConfig.useMockMode)
                        .onChange(of: store.agentConfig.useMockMode) { _, _ in
                            store.saveAgentConfig()
                        }

                    if !store.agentConfig.useMockMode {
                        TextField("Agent Base URL", text: $store.agentConfig.baseURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SecureField("Bearer API Key（可选）", text: $store.agentConfig.apiKey)
                    }

                    Button {
                        store.saveAgentConfig()
                        Task { await store.syncFromExternalAgent() }
                    } label: {
                        HStack {
                            Text("立即拉取最新健身计划")
                            Spacer()
                            if store.isSyncingAgent {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                        }
                    }

                    Text("状态：\(store.agentConfig.lastSyncNote)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("直接注入 Agent JSON（联调测试）") {
                    TextEditor(text: $rawJSONInput)
                        .font(.system(.caption, design: .monospaced))
                        .frame(minHeight: 110)

                    Button("应用此 JSON 覆盖当前计划") {
                        if let err = store.applyRawAgentJSON(rawJSONInput) {
                            jsonResultMessage = err
                        } else {
                            jsonResultMessage = "导入成功，已实时更新首页与训练课表！"
                        }
                    }

                    if let msg = jsonResultMessage {
                        Text(msg)
                            .font(.footnote)
                            .foregroundStyle(msg.contains("失败") ? .red : .green)
                    }
                }

                Section("苹果生态原生能力") {
                    HStack {
                        Label("灵动岛组间倒计时", systemImage: "platter.filled.top.iphone")
                        Spacer()
                        Text("已就绪 (ActivityKit)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            let ok = await HealthKitManager.shared.requestAuthorization()
                            store.healthKitAuthorized = ok
                        }
                    } label: {
                        HStack {
                            Label("Apple 健康 (HealthKit)", systemImage: "heart.fill")
                            Spacer()
                            Text(store.healthKitAuthorized ? "已授权" : "点击授权")
                                .font(.footnote)
                                .foregroundStyle(store.healthKitAuthorized ? .green : MeeTheme.brandBlue)
                        }
                    }

                    HStack {
                        Label("Apple Watch 联动", systemImage: "applewatch")
                        Spacer()
                        Text(WatchSyncManager.shared.connectionStatusText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Agent 与系统设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        store.saveAgentConfig()
                        dismiss()
                    }
                }
            }
        }
    }
}
