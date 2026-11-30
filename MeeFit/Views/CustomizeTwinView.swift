import SwiftUI

/// AI Twin 形象定制页（1:1 复刻图 7：浅冰蓝上半区预览 + 深炭灰底部选项卡抽屉）
struct CustomizeTwinView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: MeeFitStore
    @State private var selectedTab: CustomizeTab = .skinTone
    @State private var hapticTrigger = 0

    enum CustomizeTab: String, CaseIterable {
        case skinTone = "肤色"
        case body = "体态"
        case hairstyle = "发型"
        case outfit = "穿搭"
    }

    var body: some View {
        VStack(spacing: 0) {
            // 上半区：浅冰蓝白背景 + 全身 AI Twin 实时预览
            ZStack {
                MeeTheme.skyBackground.ignoresSafeArea(edges: .top)

                VStack(spacing: 14) {
                    HStack {
                        Spacer()
                        Button {
                            store.saveAppearance()
                            dismiss()
                        } label: {
                            Text("完成")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(MeeTheme.brandBlue)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.white)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                    Text("挑选最像你的\nAI 健身分身")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(MeeTheme.textPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)

                    Spacer()

                    AITwinAvatarView(
                        appearance: store.appearance,
                        pose: .idle,
                        size: 225
                    )

                    Spacer()
                }
            }

            // 下半区：深炭灰定制抽屉（完全还原图 7）
            VStack(spacing: 0) {
                // 分段 Tab 栏
                HStack(spacing: 0) {
                    ForEach(CustomizeTab.allCases, id: \.self) { tab in
                        let isSelected = (selectedTab == tab)
                        Button {
                            hapticTrigger += 1
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = tab
                            }
                        } label: {
                            VStack(spacing: 12) {
                                Text(tab.rawValue)
                                    .font(.system(size: 15, weight: isSelected ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.55))
                                Rectangle()
                                    .fill(isSelected ? MeeTheme.brandBlue : Color.clear)
                                    .frame(height: 3)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 16)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .overlay(alignment: .bottom) {
                    Rectangle().fill(MeeTheme.drawerDivider).frame(height: 1)
                }

                // 选项区
                optionPickerContent
                    .padding(.vertical, 32)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 160)
            }
            .background(MeeTheme.drawerDark.ignoresSafeArea(edges: .bottom))
        }
        .sensoryFeedback(.selection, trigger: hapticTrigger)
    }

    @ViewBuilder
    private var optionPickerContent: some View {
        switch selectedTab {
        case .skinTone:
            HStack(spacing: 16) {
                ForEach(Array(TwinAppearance.skinTones.enumerated()), id: \.offset) { idx, color in
                    let selected = store.appearance.skinToneIndex == idx
                    Button {
                        hapticTrigger += 1
                        store.appearance.skinToneIndex = idx
                        store.saveAppearance()
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 52, height: 52)
                            .overlay(
                                Circle()
                                    .stroke(selected ? MeeTheme.brandBlue : Color.clear, lineWidth: 3.5)
                                    .padding(-3)
                            )
                    }
                }
            }
        case .body:
            HStack(spacing: 12) {
                ForEach(Array(TwinAppearance.bodyLabels.enumerated()), id: \.offset) { idx, label in
                    let selected = store.appearance.bodyTypeIndex == idx
                    Button {
                        hapticTrigger += 1
                        store.appearance.bodyTypeIndex = idx
                        store.saveAppearance()
                    } label: {
                        Text(label)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(selected ? MeeTheme.brandBlue : Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        case .hairstyle:
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(Array(TwinAppearance.hairLabels.enumerated()), id: \.offset) { idx, label in
                    let selected = store.appearance.hairstyleIndex == idx
                    Button {
                        hapticTrigger += 1
                        store.appearance.hairstyleIndex = idx
                        store.saveAppearance()
                    } label: {
                        Text(label)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(selected ? MeeTheme.brandBlue : Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        case .outfit:
            HStack(spacing: 18) {
                ForEach(Array(TwinAppearance.outfitColors.enumerated()), id: \.offset) { idx, color in
                    let selected = store.appearance.outfitColorIndex == idx
                    Button {
                        hapticTrigger += 1
                        store.appearance.outfitColorIndex = idx
                        store.saveAppearance()
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 52, height: 52)
                            .overlay(
                                Circle()
                                    .stroke(selected ? MeeTheme.brandBlue : Color.white.opacity(0.2), lineWidth: 3.5)
                                    .padding(-3)
                            )
                    }
                }
            }
        }
    }
}
