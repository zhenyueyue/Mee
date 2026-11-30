# MeeFit — 原生 iOS AI 分身专业健身 App

复刻 **Mee: Move with Your AI Twin** 的清爽界面与场景氛围交互，内核面向**专业力量健身**与**外部 Agent 动态定制计划**，采用纯原生 **SwiftUI (iOS 17+)** 构建，原生集成 **灵动岛（ActivityKit）**、**Apple Health（HealthKit）** 与 **Apple Watch（WatchConnectivity）** 架构。

## 核心界面与场景

1. **首页时间线与模式气泡** (`MeeFit/Views/HomeView.swift`)：冰蓝主视觉、连胜徽章、亮蓝渐变主训练卡片（带黄色高亮进度环）、带尖角白色气泡选择器、次级训练卡片。
2. **训练执行页 & 完成庆祝页** (`MeeFit/Views/WorkoutSessionView.swift`)：AI Twin 动作演示、负重微调、大圆环组间休息倒计时（实时联动灵动岛）、单动作完成后彩纸粒子 + 实心亮蓝庆祝卡片。
3. **身体进展趋势页** (`MeeFit/Views/BodyProgressView.swift`)：专属嫩绿场景氛围、微倾双贝塞尔对比曲线（Agent 定制 vs 常规训练）。
4. **连续打卡页** (`MeeFit/Views/StreakSheetView.swift`)：专属深棕暗黑火焰沉浸氛围、周历胶囊（区分训练达标与 Agent 主动恢复保护日）。
5. **AI 对话复盘页** (`MeeFit/Views/ReflectChatView.swift`)：左侧常驻 AI Twin、右侧对话流，可直接输入体感（如「今天左肩有点紧」「只有 30 分钟」「改练腿」）触发外部 Agent 实时改写首页计划。
6. **AI 分身形象定制页** (`MeeFit/Views/CustomizeTwinView.swift`)：上半区浅冰蓝实时预览 + 下半区深炭灰选项卡抽屉（肤色 / 体态 / 发型 / 穿搭）。
7. **外部 Agent 接口与系统设置** (`MeeFit/Views/AgentSettingsView.swift`)：支持模拟引擎与真实 API 切换、直接粘贴 JSON 热注入测试、Apple Health 授权。

---

## 无 Mac / 无数据线免费测试与打包（GitHub Actions）

1. 将本项目推送到你的 GitHub 仓库（`main` 或 `master` 分支）。
2. 打开仓库的 **Actions** 页面，运行或等待 `Build iOS IPA (MeeFit)` 工作流完成。
3. 工作流会同时产出两个包：
   - **免数据线网页秒测（推荐）**：下载 **`MeeFit-Simulator-Appetize`**（内含 `MeeFit-Simulator.zip`），打开 [Appetize.io](https://appetize.io) 上传该 `.zip`，几秒钟即可在 Windows 浏览器里直接交互体验全部界面。
   - **真机安装（后续有数据线时）**：下载 **`MeeFit-iOS-IPA`**（内含 `MeeFit-unsigned.ipa`），在 Windows 上使用 **Sideloadly** 或 **AltStore / SideStore** 用普通 Apple ID 免费自签装入 iPhone，测试灵动岛与 Apple Health。

> 说明：使用免费 Apple ID 自签时，请确保在 Sideloadly/AltStore 中正常重签主 App 与内嵌的 `MeeFitWidgets` 扩展，或按需开启灵动岛与 HealthKit 权限。

---

## 外部 Agent 接口契约

在 App 右上角齿轮 → **外部 Agent 接口配置** 中关闭「本地模拟 Agent 引擎」并填写 `Base URL` 与可选 `Bearer API Key` 后，App 会调用以下接口：

- `GET {baseURL}/plan`：返回 `AgentFitnessPlanPayload` JSON，实时刷新首页训练课表与进展曲线。
- `POST {baseURL}/agent/chat`：提交 `{"message": "...", "currentPlanVersion": "..."}`，返回：
  ```json
  {
    "replyText": "已为你将过头推举替换为低肩压动作。",
    "planChangeBadge": "外部 Agent 已更新今日计划",
    "updatedPlan": { "...AgentFitnessPlanPayload..." }
  }
  ```

你也可以直接在设置页的「直接注入 Agent JSON」文本框中粘贴 `AgentFitnessPlanPayload` 格式的 JSON 立即本地预览效果。
