# 双人无人机送餐：3D 飞行原型

独立于 MatchHub 的游戏仓库。当前选择 **Godot 4 标准版 + 街机式飞行 + 第三人称镜头 + 三渲二方向**。已使用官方 Godot 4.7.2 便携版完成工程导入、图形启动，以及场景内模拟键盘输入、碰撞扣血、送达判定和截图检查；尚未完整驾驶通关，也未验证重开。旧 C++ 骨架测试不代表 Godot 游戏验证。

## 打开游戏工程

1. 从 https://godotengine.org/download/windows/ 下载 Godot 4 标准版（不是 .NET 版；本原型使用 GDScript）。
2. 打开 Godot 项目管理器，导入 `godot/project.godot`。
3. 按 F6 运行当前场景，或 F5 运行项目。

若 Godot 已加入 PATH，可运行：

```bash
godot --path godot --editor
godot --headless --path godot --editor --quit
godot --path godot
```

## 当前生成的飞行原型

- 固定随机种子的高低错落长方体城市与路内障碍。
- 简易无人机、后上方平滑跟随摄像机；转向时无人机侧倾。
- W：前进；S：减速；A/D：转向；Space：上升；C 或 Ctrl：下降；Shift：加速；R：重开（重开键尚未通过专门测试）。
- 带任务 HUD：机体耐久条、路线进度、速度/航向、碰撞闪红提示，以及送达/坠毁结果。
- 送达平台带有明亮的立体环和升起的信标，便于从楼群间辨认。场景使用分段明暗卡通着色；外轮廓描边尚未实现。

- 玩家二护航：鸟类周期性瞄准并预警；预警期间按 K 格挡，最多储存 3 发反击弹药；按 L 消耗一发让鸟暂时失能。漏挡时无人机额外损失 15 点耐久。
- 当前是固定周期的游戏内攻击节奏，不接真实音乐分析；K/L 与玩家一的驾驶键暂共享键盘，尚未配置双手柄或网络输入。

## 保留的 C++ 骨架

仓库根目录的 CMake 与 `src/`、`include/`、`tests/` 是原有空规则骨架，目前不与 Godot 互通，无需先编译它才能打开 Godot。暂不引入 GDExtension，以免拖慢玩法验证。

```bash
cmake -S . -B build
cmake --build build -j2
ctest --test-dir build --output-on-failure
```

详细设计见 `docs/game-design.md`。尚无 GitHub 远端；本轮生成的 Godot 工程未提交或推送。
