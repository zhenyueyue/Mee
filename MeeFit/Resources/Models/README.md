# 3D 骨骼动作模型目录（.usdz）

将你导出的带骨骼动画的 `.usdz` 文件直接放入本目录，例如：
- `push_press.usdz`（哑铃推举 / 卧推）
- `pull_row.usdz`（划船 / 高位下拉）
- `squat.usdz`（深蹲）
- `core_crunch.usdz`（仰卧卷腹）

然后在训练计划数据（或外部 Agent 返回的 JSON）中，为对应动作填写 `"usdzModelName": "squat"`，App 即可自动使用原生 `SceneKit` 60fps 循环播放该真 3D 动作，并支持手指拖动 360° 查看细节。
