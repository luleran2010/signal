<div align="center">

[English](README.md) · **简体中文**

<img src="docs/images/banner.zh-CN.png" alt="信号：黄昏时分，拾荒者站在废墟间的路上，远处是一座中继塔" width="100%">

### 战争终结了世界。灰烬之外，有个微弱的信号在呼唤。

一款末日废土题材的像素风动作平台游戏，讲述一个拾荒者、一座围墙里的城，和最后一座仍然矗立的中继塔。

![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478cbf?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/代码-GDScript-355570)
![许可证：MIT 与 CC BY 4.0](https://img.shields.io/badge/许可证-MIT%20%2B%20CC%20BY%204.0-5b7a3a)
![版本 0.1.1](https://img.shields.io/badge/版本-0.1.1-e8b96e)
![语言](https://img.shields.io/badge/语言-English%20%7C%20简体中文-8a4b3a)

### [⬇ 下载 Windows 版](https://github.com/luleran2010/signal/releases/latest)

[故事](#故事) · [特色](#特色) · [路线](#北上之路) · [操作](#操作) · [下载](#下载与游玩) · [开发](#开发) · [许可证](#许可证)

<img src="docs/images/gameplay.gif" alt="与手持喷火器的窑帮队长战斗" width="80%">

</div>

## 故事

**避风港**靠着一道围墙撑了下来，而你就是那个走出墙外的人。

外面有成窝的灰鼠，有冲锋前会发光的猎犬，还有**窑帮**的掠夺者。他们来自敌对的城市，也在废墟里搜刮你需要的那些技术。但你带回家的文件里，还提到了别的东西：一条向北延伸的旧军用中继塔线路，和一个在杂音里反复出现的名字。

**北光城。**

只要还有一座塔立着，也许就有人能听见你。赶在窑帮之前到那里。

## 特色

- **近战远攻，随你应对。** 打出三段近战连击，翻滚穿过攻击，除了手枪，还能找到霰弹枪和步枪。所有枪共用同一份紧缺的弹药。
- **留意盖革计数器。** 发光的污泥、反应堆积水和无人机光束都会让辐射上升。药剂有限；趁辐射不到一半时早点用，还能回血。
- **每次回家都变得更强。** 在避风港的诊所用食物换治疗，在工坊用搜来的器件升级近战武器、生命上限、防辐射衣和枪械瞄具，或者制作弹药。
- **拼出当年的真相。** 收集信件、日志、命令和地图残片，带回档案室慢慢读。
- **击败四个首领。** 每个都有专属配乐。
- **死了也不丢东西。** 你会带着伤在避风港醒来，捡到的东西一件不少。

<table>
  <tr>
    <td width="50%"><img src="docs/images/haven.zh-CN.png" alt="围墙里的避风港"><br><sub><b>避风港。</b>诊所、工坊、档案室、无线电室，还有留意着你走了多远的居民。</sub></td>
    <td width="50%"><img src="docs/images/suburbs.png" alt="灰烬郊区里发光的猎犬"><br><sub><b>灰烬郊区。</b>猎犬一发光，就要冲锋了。</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/plant.png" alt="旧发电厂的传送带和冲压机"><br><sub><b>旧发电厂。</b>传送带、砸下的冲压机，还有窑帮掠夺者。</sub></td>
    <td><img src="docs/images/outpost.png" alt="窑帮前哨的交火"><br><sub><b>窑帮前哨。</b>前面是盾牌，后面是步枪。</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/deadzone.png" alt="在死区躲避辐射风暴"><br><sub><b>死区。</b>顶着风暴，从一处掩体跑向下一处。</sub></td>
    <td><img src="docs/images/tower.png" alt="攀登中继塔"><br><sub><b>中继塔。</b>最后一段攀登。</sub></td>
  </tr>
</table>

## 北上之路

三幕，十个关卡。通过一关就会解锁下一关，也可以随时回去找漏掉的情报和物资。

| 幕 | 关卡 |
| :-- | :-- |
| **第一幕** | 外墙 → 灰烬郊区 → 坍塌高速 → 地铁隧道 |
| **第二幕** | 旧发电厂 → 水淹码头 → 军事档案馆 → 窑帮前哨 |
| **第三幕** | 死区 → 中继塔 |

<table>
  <tr>
    <td width="50%"><img src="docs/images/routes.zh-CN.png" alt="避风港的路线图"></td>
    <td width="50%"><img src="docs/images/workshop.zh-CN.png" alt="工坊升级界面"></td>
  </tr>
</table>

### 挡在路上的家伙

<table>
  <tr align="center" valign="bottom">
    <td width="25%"><img src="docs/images/boss_brood_mother.png" alt="巢母"><br><b>巢母</b><br><sub>地铁隧道</sub></td>
    <td width="25%"><img src="docs/images/boss_leviathan.png" alt="利维坦起重机"><br><b>利维坦起重机</b><br><sub>水淹码头</sub></td>
    <td width="25%"><img src="docs/images/boss_kiln_captain.png" alt="窑帮队长"><br><b>窑帮队长</b><br><sub>窑帮前哨</sub></td>
    <td width="25%"><img src="docs/images/boss_kiln_warlord.png" alt="窑帮军阀"><br><b>窑帮军阀</b><br><sub>中继塔</sub></td>
  </tr>
</table>

## 操作

| 动作 | 键盘 | 手柄（Xbox 布局） |
| :-- | :-- | :-- |
| 移动 | <kbd>A</kbd> <kbd>D</kbd> | 左摇杆或方向键 |
| 向上 / 向下瞄准 | 按住 <kbd>W</kbd> / <kbd>S</kbd> | 左摇杆或方向键 |
| 跳跃 | <kbd>空格</kbd> | A |
| 从平台落下 | <kbd>S</kbd> + <kbd>空格</kbd> | 下 + A |
| 翻滚 | <kbd>Shift</kbd> | B |
| 近战（连按可连击） | <kbd>J</kbd> | X |
| 射击 | <kbd>K</kbd> | RT |
| 切换枪械 | <kbd>L</kbd> 或 <kbd>Tab</kbd> | RB |
| 使用药剂 | <kbd>Q</kbd> | Y |
| 互动 | <kbd>E</kbd> | 方向键上 |
| 暂停 | <kbd>Esc</kbd> | 菜单键 |

音量、全屏和语言都在**设置**里，标题画面和暂停菜单中均可打开。

## 下载与游玩

**Windows（64 位）**

1. 在[最新发布页](https://github.com/luleran2010/signal/releases/latest)下载 Windows 版 `.zip` 文件。
2. 解压整个文件夹。`Signal.exe` 和 `Signal.pck` 要放在一起，游戏两者都需要。
3. 运行 `Signal.exe`。

游戏没有代码签名，首次运行时 Windows 可能会弹出 SmartScreen 警告。如果出现，请点击**更多信息**，再点击**仍要运行**。

> [!NOTE]
> 0.1.1 版打包时还没有加入音乐。想听到配乐，目前请从源码运行。

### 从源码运行

这种方式也适用于 Linux，而且总能玩到最新版本：

1. 安装 [Godot 4.7](https://godotengine.org/download)（标准版）。
2. 克隆仓库：
   ```sh
   git clone https://github.com/luleran2010/signal.git
   ```
3. 在 Godot 的项目管理器中选择**导入**，然后选中 `project.godot`。
4. 等资源导入完成，按 <kbd>F5</kbd> 运行。

项目已包含 Windows 和 Linux 的导出预设。

## 开发

游戏已经可以从第一道大门一路玩到结局。当前发布版本为 0.1.1，正在打磨中。

| 文件夹 | 内容 |
| :-- | :-- |
| `player/`、`enemies/`、`levels/`、`ui/` | 游戏场景及其脚本 |
| `components/`、`autoload/` | 通用组件（生命、判定框、辐射）和全局系统（存档、音频、设置） |
| `data/` | 以 Godot 资源形式保存的武器、升级、关卡和文件 |
| `localization/` | 全部游戏文本，英文和简体中文 |
| `art/`、`audio/` | 成品美术、音乐和音效 |
| `tools/` | 美术、音乐、音效和关卡的生成工具，以及自动化测试 |

游戏以 320 × 180 的分辨率渲染，美术使用自定义的 32 色调色板。修改之前，请先阅读 [GUIDELINES.md](GUIDELINES.md)（英文）。

### 美术和音频是怎么做的

- **背景、图块、建筑和道具**由 AI 在 ComfyUI 中生成，再转换到游戏的调色板。
- **角色和特效**用代码逐像素绘制，以 AI 概念图作为设计参考。
- **音乐**由 Stable Audio 3 Medium 生成，再经过剪辑和循环处理。
- **音效**为合成音效，大部分使用 Bfxr2 的音效库。

脚本、提示词和随机种子都在 [`tools/`](tools) 里。

## 许可证

《信号》是开源项目：

- **代码**（脚本、着色器、工具和项目配置）：[MIT](LICENSE)。
- **全部创作内容**（美术、音乐、音效、关卡、剧情和游戏文本，以及 `docs/` 中的图片）：[CC BY 4.0](LICENSE-ASSETS)。使用时请署名“Signal by Leran Lu”，并附上本仓库的链接。
- **第三方内容**沿用各自的许可证：`ui/fonts/` 中的字体（SIL Open Font License 1.1）和 `tools/sfx/bfxrlib.min.js`（MIT 等）。详见 [CREDITS.md](CREDITS.md)。

如上所述，部分美术和全部音乐由 AI 生成。本许可证涵盖作者对这些内容所拥有的权利；AI 生成作品的版权认定因国家和地区而异。此外，Stability AI 的条款不允许用其模型的输出（在本项目中即音乐）来创建新的基础模型。

## 制作

由 **Leran Lu**（[@luleran2010](https://github.com/luleran2010)）制作。字体、音频和工具的致谢见 [CREDITS.md](CREDITS.md)。

<div align="center">
<br>
<i>7 号中继塔还立着</i>
</div>
