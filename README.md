# Clockwork Post: Music Box Seasons · 《发条邮差：四季八音盒》

[![Stars](https://img.shields.io/github/stars/yuanquanlink/clockwork-post?style=flat-square&color=f59e0b)](https://github.com/yuanquanlink/clockwork-post/stargazers) [![License: MIT](https://img.shields.io/badge/License-MIT-22c55e?style=flat-square)](LICENSE) [![Issues](https://img.shields.io/github/issues/yuanquanlink/clockwork-post?style=flat-square&color=3b82f6)](https://github.com/yuanquanlink/clockwork-post/issues) [![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?style=flat-square&logo=godotengine&logoColor=white)](https://godotengine.org/)

> A 100% original, cozy arcade-racing indie game built from scratch in **Godot 4.8** — featuring procedural music-box audio, 3-tier drifting, and HD postcard exports.

![Clockwork Post Postcard](exports/postcard-2026-12-22T09-11-43.png)

---

# 《发条邮差：四季八音盒》
**Clockwork Post: Music Box Seasons**

一款 **100% 原创、面向 Steam** 的温馨治愈向街机竞速独立游戏。基于 **Godot 4（MIT 协议）** 从零构建，**零复制**任何第三方未授权游戏源码或角色资产。

## 核心特色：三位一体

- **世界观骨架 — 四季寄信人**：你是一名在四季木偶小镇间传递旋律与礼物的发条小邮差。
- **美术视觉语言 — 极简积木玩具城**：圆润倒角积木、暖光微缩比例、柔和景深与雪花氛围。
- **灵魂材质 — 发条木制八音盒**：整座小镇就是一只巨大的胡桃木 + 黄铜机械八音盒，发条钥匙会随节奏转动，终点把礼物亲手装上底座，生成一张可保存的高清纪念明信片。

## 当前可玩版本：v2.0.0（冬章 · 雪夜八音盒；由 M1 垂直切片演进而来）

- **三种游玩模式**：
  - **正式赛场（3 圈仪式 · 6 位发条邮差）**：`1 圈唤乐`（吃 6 枚音符唤醒八音盒）→ `2 圈冰门`（穿 3 道脉动蓝门）→ `3 圈送礼`（车尾金丝带串礼物回家，撞墙会掉可接回）。
  - **自由兜风（1 圈看雪）**：自动加油、无对手，慢悠悠逛完旋转八音盒小镇。
  - **追星体验（1 圈轻松换道）**：自动过弯，只需按 `← / →` 接住金星点亮圣诞树。
- **核心爽点**：顺滑街机三档漂移（冰青 → 琥珀 → 绯红，钟声 + 释放和弦 + 变宽尾迹 + 镜头推拉）、`F` / `Shift` **雪橇狂欢**（×2 得分 + 磁吸音符 + 护盾防掉礼）。
- **赛后闭环**：6 位原创发条邮差环树巡游 → **亲手装点八音盒树** → **导出 `1560×845` 高清纪念明信片 PNG**。
- **纯程序合成八音盒音频**：实时 GDScript 合成温暖钟琴、三档漂移提示音、释放和弦、冰晶门泛音、礼盒弹音与随音符渐次展开的 C 大调圣诞旋律；SFX 与 BGM 独立音量控制。

## 操作键位

| 按键 | 功能 |
| --- | --- |
| `W / ↑` | 加速 |
| `S / ↓` | 刹车 / 倒车 |
| `A / D` 或 `← / →` | 转向（追星模式换道） |
| `Space` | 转弯时按住漂移，蓄力升档后松开冲刺 |
| `F` / `Shift` | 狂欢蓄满时开启护盾冲刺；平时鸣响黄铜铃 |
| `Esc` / `P` | 暂停与音量/画质设置 |

## 运行方式

直接双击根目录下的 **`启动游戏.cmd`**，或在 Godot 4 编辑器中打开 `project.godot` 按 `F5`。
明信片导出目录：`exports/`（或在游戏内点击「打开保存目录」）。

## 文档

- 立项与设计书：[docs/GAME_DESIGN.md](docs/GAME_DESIGN.md)
- 自动化验证与晨间交付报告：[docs/MORNING_REPORT.md](docs/MORNING_REPORT.md)

## 开发历程

- [完整开发历程（M1 → v2.0.0）](docs/development-history.md)
- [游戏设计文档](docs/design/game-design.md)
- [M1 晨间交付与自动化验证（摘要）](docs/verification/m1-morning-report.md)
- 特色模块：[发条邮差群像](docs/parts/clockwork-couriers.md) · [三档漂移与雪橇狂欢](docs/parts/drift-and-sleigh-rush.md) · [三圈仪式](docs/parts/three-lap-ritual.md) · [程序合成八音盒音频](docs/parts/procedural-audio-engine.md) · [明信片导出（1560×845）](docs/parts/postcard-export.md)
- 历史截图：[`docs/history-assets/`](docs/history-assets/)（注：9 张游戏画面截图对应 v2.0 实机，M1 凌晨画面未单独保留）

## 版本与说明

- 当前 Release：[`v2.0.0`](https://github.com/yuanquanlink/clockwork-post/releases/tag/v2.0.0)，变更记录见 [CHANGELOG.md](CHANGELOG.md)。
- 纪念明信片实际导出尺寸为 **`1560×845`**（早期设计书注释曾写 1560×900，以实际导出为准）。
