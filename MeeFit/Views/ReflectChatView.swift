import SwiftUI

/// 对话复盘与动态改计划页（1:1 复刻图 6：左侧常驻 AI Twin + 右侧天蓝/纯白对话气泡 + 底部输入框）
struct ReflectChatView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    @State private var inputText: String = ""

    private let quickPrompts = [
        "今天左肩有点紧",
        "只有 30 分钟时间",
        "今天想改练腿"
    ]

    var body: some View {
        ZStack {
            MeeTheme.skyBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶栏
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("与 Mee 聊聊状态")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(MeeTheme.textPrimary)
                        Text(store.agentConfig.useMockMode ? "本地模拟外部 Agent 联动中" : "已连接外部 Agent API")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(MeeTheme.greetingBlue)
                    }
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(MeeTheme.textPrimary)
                            .frame(width: 34, height: 34)
                            .background(Color.white)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                // 核心分栏构图（还原图 6：左侧常驻 AI Twin + 右侧气泡流）
                ZStack(alignment: .bottomLeading) {
                    ScrollViewReader { proxy in
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 12) {
                                dateDivider("今天")

                                ForEach(store.messages) { msg in
                                    messageRow(msg)
                                        .id(msg.id)
                                }

                                if store.isSyncingAgent {
                                    HStack {
                                        Spacer().frame(width: 112)
                                        HStack(spacing: 8) {
                                            ProgressView().scaleEffect(0.8)
                                            Text("外部 Agent 正在调整课表...")
                                                .font(.system(size: 13))
                                                .foregroundStyle(MeeTheme.textSecondary)
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                        Spacer()
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 8)
                            .padding(.bottom, 24)
                        }
                        .onChange(of: store.messages.count) { _, _ in
                            if let lastId = store.messages.last?.id {
                                withAnimation {
                                    proxy.scrollTo(lastId, anchor: .bottom)
                                }
                            }
                        }
                    }

                    // 左侧常驻 AI Twin 陪伴形象（对应图 6 左下角）
                    AITwinAvatarView(
                        appearance: store.appearance,
                        pose: .chatting,
                        size: 126
                    )
                    .offset(x: -4, y: -6)
                    .allowsHitTesting(false)
                }

                // 快捷体感反馈胶囊（一键测试外部 Agent 改写计划）
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickPrompts, id: \.self) { prompt in
                            Button {
                                send(prompt)
                            } label: {
                                Text(prompt)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(MeeTheme.brandBlue)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.white)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(MeeTheme.softBlueBorder, lineWidth: 1))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }

                // 底部白色圆角输入框（对应图 6 Talk to Mee...）
                HStack(spacing: 10) {
                    TextField("和 Mee 说说今天的身体状态...", text: $inputText)
                        .font(.system(size: 15))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(MeeTheme.softBlueBorder, lineWidth: 1)
                        )
                        .onSubmit {
                            send(inputText)
                        }

                    Button {
                        send(inputText)
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(inputText.trimmingCharacters(in: .whitespaces).isEmpty ? MeeTheme.softBlueBorder : MeeTheme.brandBlue)
                            .clipShape(Circle())
                    }
                    .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty || store.isSyncingAgent)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
    }

    private func dateDivider(_ title: String) -> some View {
        HStack(spacing: 10) {
            Rectangle().fill(MeeTheme.softBlueBorder).frame(height: 1)
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(MeeTheme.greetingBlue)
            Rectangle().fill(MeeTheme.softBlueBorder).frame(height: 1)
        }
        .padding(.leading, 110)
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func messageRow(_ msg: ChatMessage) -> some View {
        HStack {
            if msg.isFromUser {
                Spacer(minLength: 90)
                Text(msg.text)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 11)
                    .background(MeeTheme.heroCardGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                // 左侧留出 AI Twin 视觉空间
                Spacer().frame(width: 108)
                VStack(alignment: .leading, spacing: 6) {
                    if let badge = msg.planChangeBadge {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 11))
                            Text(badge)
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundStyle(MeeTheme.vitalityGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(MeeTheme.vitalityGreenSoft)
                        .clipShape(Capsule())
                    }

                    Text(msg.text)
                        .font(.system(size: 15))
                        .foregroundStyle(MeeTheme.textPrimary)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: MeeTheme.brandBlue.opacity(0.06), radius: 8, y: 3)
                }
                Spacer(minLength: 10)
            }
        }
    }

    private func send(_ raw: String) {
        let content = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }
        inputText = ""
        Task {
            await store.sendChatMessage(content)
        }
    }
}
