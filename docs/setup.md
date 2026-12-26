# 引擎与开发准备

**当前基线为 Godot 4.8 stable 标准版、带类型标注的 GDScript、Windows x86_64。** 原型使用 Compatibility 渲染器。策划解压试玩包后双击 `WanBingZhong.exe` 即可，[操作说明](../tools/PLAY.txt)随包提供。玩法与像素画面目标见[游戏策划案](GDD.md)。

## 为什么这样选

| 方案 | 对本项目的实际影响 |
| --- | --- |
| **Godot + GDScript** | 用同一个编辑器摆平台、调角色碰撞、看动画、设置按键并导出 Windows。场景和参数可保存为文本，方便我逐次检查改动。标准版解压即可用。 |
| Unity + C# | [Unity 的 2D 工具](https://docs.unity3d.com/6000.0/Documentation/Manual/Unity2D.html)也能完成目标。若后续依赖特定 Unity 插件或已有 Unity 团队，再评估切换。目前没有需要引入这套工作流的功能。 |
| Phaser + TypeScript | 能复用前端经验。[Phaser 主要面向浏览器](https://docs.phaser.io/phaser/getting-started/what-is-phaser)，做桌面应用还要配套封装。若首发目标改为网页，再考虑它。 |

选择依据是能多快做出可反复交付的 PC 试玩版。Godot 有[独立的 2D 渲染、物理、精灵动画、剪纸动画、灯光和粒子工具](https://docs.godotengine.org/zh-cn/stable/tutorials/2d/introduction_to_2d.html)。[GDScript 与引擎集成紧密](https://docs.godotengine.org/zh-cn/stable/getting_started/step_by_step/scripting_languages.html)，当前无需 C# 或 .NET SDK。[Compatibility](https://docs.godotengine.org/zh-cn/stable/tutorials/rendering/renderers.html) 足够先验证 2D 动作，特殊光效等有样片后再测。

## 本机情况

以下为移动试玩 0.1.0 的本机记录。路径以包含本项目 README 的 Git 仓库根目录为基准。

| 工具 | 准备情况 | 用途 |
| --- | --- | --- |
| Windows x64、Git、VS Code | 已检测到 | 直接沿用。VS Code 可用来阅读文档。 |
| Godot 标准版 | `4.8.stable.official.6b1d9928d` | 便携编辑器位于仓库同级的 `.tools/godot-4.8/`。未写入系统 PATH |
| Windows x86_64 导出模板 | 已校验官方 4.8 stable 包并安装 Windows x64 模板 | 已完成 Release 导出、解压和独立运行验证 |
| 可选开发工具 | Node.js 与 Godot MCP 0.1.1 | Codex 在外层工作区接入本地 MCP。游戏运行和构建不依赖它们 |
| 画面与文字 | 角色、地形与背景由项目代码绘制，文字使用系统字体 | 像素角色和分层远景为原型表现。目标机器需有简体中文字体。Godot 导入 `game/audio/` 中的 14 段 WAV 作为近战、射击、换弹与切换音效 |

## 从干净仓库启动

1. 从 [Godot 4.8 正式版归档](https://godotengine.org/download/archive/4.8-stable/) 选择 Windows x86_64 标准版。编辑器放在仓库外，沿用本机版本可跳过。
2. 在项目管理器中导入 [game/project.godot](../game/project.godot)。首次导入会生成本地缓存。按 F5 从 `res://main/main.tscn` 进入旧城石桥。
3. 需要导出时，在编辑器的“管理导出模板”中准备同版本标准版模板。已提供 [Windows Desktop 预设](../game/export_presets.cfg)，将游戏数据内嵌到可执行文件。

## 自动检查和 Windows 打包

在仓库根目录使用 PowerShell 7。脚本默认查找本机便携编辑器。其他安装路径可用 `-Godot 'D:\Godot\Godot_v4.8-stable_win64.exe'` 或环境变量 `GODOT_PATH` 指定。

```powershell
# 仅导入、运行测试、无窗口加载主场景
./tools/build_windows.ps1 -TestsOnly

# 通过上述检查后导出 Release，生成许可声明和试玩压缩包
./tools/build_windows.ps1

# 上一版还在试玩时，新版独立导出到 builds/windows-版本号/，避免覆盖运行中的程序
./tools/build_windows.ps1 -Versioned
```

[构建脚本](../tools/build_windows.ps1)在 `builds/` 下保留分阶段日志。现有 200 项自动检查，包含 40 项移动与空中攻击、21 项整房按键路线、28 项近战规则、12 项真实对决重开、40 项光剑姿势和反馈、59 项步枪与双武器检查。测试会模拟按键，从出生点实际跑到烽台，验证暂停、三次重开、镜头边界与结束后再开，并验证单段挥击去重、霸体、无敌、翻滚绕背接第三刀。还需在图形窗口查看中英文显示、落脚点和前视距离。手感判断见[试玩问题](production.md#试玩反馈)。

交付物为 `builds/windows/WanBingZhong.exe` 和 `builds/WanBingZhong-Win64.zip`。压缩包同时包含 `PLAY.txt` 及由同版本引擎生成的 `GODOT-NOTICES.txt`。交付前解压到另一目录，独立启动并检查日志。详见 [Windows 导出说明](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)。

## 版本与素材

- 版本号固定为四段式 2.0.0.x，小改动只递增末位，当前交付为 `v2.0.0.9`。

- 版本库保留文档、源素材、项目设置、脚本、场景、配置、Godot 生成的 `.uid` 和素材导入设置 `.import`。只提交已检查不含私密信息的导出预设。
- 已配置 [Godot 版本控制](https://docs.godotengine.org/zh-cn/stable/tutorials/best_practices/version_control_systems.html)所需的缓存忽略和文本换行规则。构建包与编辑器放在忽略目录内。出现大型源素材时再评估 Git LFS。
- 本次试玩使用提供的《暴击音效.mp4》开头的单响，存放在 `game/audio/hit_spin.wav`。公开发行前需核对音效授权。
- 引入第三方字体、图像或声音时记录来源、授权和署名。发布前按 [Godot 许可说明](https://godotengine.org/license/)核对引擎及第三方声明。
