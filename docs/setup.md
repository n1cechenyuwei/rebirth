# 引擎与开发准备

**推荐基线为 Godot 4.8 stable 标准版、带类型标注的 GDScript、Windows x86_64。** 原型计划用 Compatibility 渲染器。策划可以直接玩后续导出的 Windows 版本，无须学习编程或在编辑器里搭关卡。玩法与像素画面目标见[游戏策划案](GDD.md)。

## 为什么这样选

| 方案 | 对本项目的实际影响 |
| --- | --- |
| **Godot + GDScript** | 用同一个编辑器摆平台、调角色碰撞、看动画、设置按键并导出 Windows。场景和参数可保存为文本，方便我逐次检查改动。标准版解压即可用。 |
| Unity + C# | [Unity 的 2D 工具](https://docs.unity3d.com/6000.0/Documentation/Manual/Unity2D.html)也能完成目标。若后续依赖特定 Unity 插件或已有 Unity 团队，再评估切换。目前没有需要引入这套工作流的功能。 |
| Phaser + TypeScript | 能复用前端经验。[Phaser 主要面向浏览器](https://docs.phaser.io/phaser/getting-started/what-is-phaser)，做桌面应用还要配套封装。若首发目标改为网页，再考虑它。 |

选择依据是能多快做出可反复交付的 PC 试玩版。Godot 有[独立的 2D 渲染、物理、精灵动画、剪纸动画、灯光和粒子工具](https://docs.godotengine.org/zh-cn/stable/tutorials/2d/introduction_to_2d.html)。[GDScript 与引擎集成紧密](https://docs.godotengine.org/zh-cn/stable/getting_started/step_by_step/scripting_languages.html)，当前无需 C# 或 .NET SDK。[Compatibility](https://docs.godotengine.org/zh-cn/stable/tutorials/rendering/renderers.html) 足够先验证 2D 动作，特殊光效等有样片后再测。

## 本机情况

以下为立项时开发机的检查记录。后续所有项目文件以包含本项目 README 的 Git 仓库根目录为基准。

| 工具 | 准备情况 | 用途 |
| --- | --- | --- |
| Windows x64、Git、VS Code | 已检测到 | 直接沿用。VS Code 可用来阅读文档。 |
| Godot 标准版 | 命令行、已安装应用和常用目录里未找到 | 开工时由开发侧准备。便携版也可能已放在其他位置。 |
| Windows x86_64 导出模板 | 尚未验证 | 在首次打包前准备与编辑器版本一致的标准版模板。 |
| 绘图、音频工具 | 待原型需要时准备 | 已选精细像素风。像素画可选 Aseprite，第一轮移动测试用简单形状即可。 |

## 开工时由开发侧执行

1. 从 [Godot 4.8 正式版归档](https://godotengine.org/download/archive/4.8-stable/) 选择 Windows x86_64 标准版，解压到仓库外或本地 `.tools/`。记录实际版本号，整个原型期固定版本。
2. 在仓库的 `game/` 下创建项目，选择 Compatibility。沿用外层 Git 仓库，关闭创建新版本库的选项。用 F5 验证主场景、输入和窗口能正常工作。
3. 通过编辑器的“管理导出模板”准备同版本的 Windows x86_64 模板，添加 Windows Desktop 导出预设。模板在[导出项目](https://docs.godotengine.org/zh-cn/stable/tutorials/export/exporting_projects.html)时才需要。
4. 导出到 `builds/windows/`，把可执行文件和所有配套文件一起压缩。解压至另一目录，关掉编辑器后独立启动，检查中文、按键、重开和退出。交付时附版本号、操作说明和本轮试玩重点。参见 [Windows 导出说明](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)。

**完成标志**是策划拿到解压后的文件夹，双击游戏就能玩。当前仓库处于规划阶段，以上步骤尚未执行。

## 版本与素材

- 版本库保留文档、源素材、项目设置、脚本、场景、配置、Godot 生成的 `.uid` 和素材导入设置 `.import`。只提交已检查不含私密信息的导出预设。
- 已配置 [Godot 版本控制](https://docs.godotengine.org/zh-cn/stable/tutorials/best_practices/version_control_systems.html)所需的缓存忽略和文本换行规则。构建包与编辑器放在忽略目录内。出现大型源素材时再评估 Git LFS。
- 引入第三方字体、图像或声音时记录来源、授权和署名。发布前按 [Godot 许可说明](https://godotengine.org/license/)核对引擎及第三方声明。
