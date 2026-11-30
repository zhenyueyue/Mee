# 循环动作动画视频目录（.mp4）

将生成的 3 秒静音循环动作小视频（`.mp4`）直接放入本目录，App 会自动优先于 `.usdz` 与静态图进行 60fps 无缝循环播放（静音，不打断听歌），且自动边缘羽化融入冰蓝背景。

## 命名方式（放进来即自动生效，零代码修改）
直接与 `AgentPlanService.swift` 中的动作名一致即可，例如：
- `bench_press.mp4`（平板哑铃卧推）
- `incline_press.mp4`（上斜哑铃卧推）
- `shoulder_press.mp4`（坐姿哑铃推举）
- `bicep_curl.mp4`（站姿哑铃弯举）
- `lateral_raise.mp4`（哑铃侧平举）
- `goblet_squat.mp4`（哑铃高脚杯深蹲）
- `rdl.mp4`（哑铃罗马尼亚硬拉）
- `chest_supported_row.mp4`（俯卧上斜划船）
- `plank.mp4`（平板支撑）
- `twin_idle.mp4`（组间休息待机）

外部 Agent 也可以直接在下发的 JSON 里传 `"videoUrl": "https://.../xxx.mp4"` 动态加载远程视频，无需重新打包 App！

## 推荐图生视频提示词模板（即梦 / 可灵 / Veo）
> Soft 3D clay chibi fitness character smoothly performing [动作名称, e.g., dumbbell shoulder press] in a seamless loop, fixed three-quarter front camera, no camera movement, solid clean light ice-blue background (#F1F8FF), soft studio lighting, smooth motion.
