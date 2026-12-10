# 双人小游戏（开发骨架）

这是一个**独立于 MatchHub** 的 C++17 双人小游戏仓库。目前只建立构建、程序入口和测试骨架，尚未选定或实现游戏玩法。

## 环境

- CMake 3.16 或更新版本
- 支持 C++17 的编译器
- Git

## 构建和测试

在仓库根目录执行：

```bash
cmake -S . -B build
cmake --build build -j2
ctest --test-dir build --output-on-failure
```

启动骨架程序：

```bash
./build/two_player_game
```

## 目录约定

- `include/game/`：游戏规则的公开接口
- `src/game.cpp`：与 UI/网络解耦的游戏状态和规则
- `src/main.cpp`：暂用命令行演示入口；玩法确定后再选 UI 或网络形式
- `tests/`：规则单元测试
- `docs/game-design.md`：玩法确定后记录规则、回合和胜负条件

## 当前决策

在玩法确定前，不引入图形引擎、网络库、MatchHub 代码或账号/存储系统，避免过早绑定技术方案。后续可以先写纯 C++ 双人规则，再决定是否接入大厅房间。
