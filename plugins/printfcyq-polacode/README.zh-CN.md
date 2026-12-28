# Polacode for Winc(代码截图插件)

在 [Winc](https://winc.si) 编辑器窗口内把代码渲染成 PNG 截图,体验对标 VS Code 的 Polacode:渲染由本机的 [silicon](https://github.com/Aloxaf/silicon) 完成,预览以**图片标签页**打开(可缩放、可分屏对照),并提供**截图面板**对话框集中调整设置。**一切都在编辑器窗口内完成,不依赖任何外部窗口或浏览器。**

![Polacode 截图面板](../../docs/images/panel.png)

## 工作流(都在编辑器内)

| 命令 / 按钮 | 说明 |
| --- | --- |
| Polacode:截图预览(📷 工具栏) | **选中了代码就截选区,没有选中就截整个文件**;结果覆盖到插件数据目录下的 `.polacode-preview.png` 并在编辑器中以图片标签页打开 |
| Polacode:保存截图 PNG(💾 工具栏) | 同样的选区逻辑,按时间戳命名保存到下载文件夹(或「保存文件夹」设置),并用系统看图程序打开 |
| Polacode 截图(📷 工具栏唯一按钮) | 点开即截图面板:顶部「渲染预览」「保存 PNG」两个按钮,下方主题、padding、padding 颜色、透明背景、图片比例、窗口控件全部设置 —— 三个功能收进一个按钮,不占工具栏空间 |

改设置 → 点「渲染预览」→ 图片标签页刷新,再点一次即可用新设置重新渲染。📷 也可以直接点,效果相同。打开优先走 `winc` 命令行,未安装时回退系统看图器并提示;**预览仅限本地项目**(远程 / WSL 暂不支持),「保存 PNG」不受影响。截图/保存命令仍注册在命令面板(`⇧⌘A`)与右键菜单(文件/标签页/编辑器/项目),可在「设置 → 快捷键」里自行绑定快捷键。脚本消息跟随系统语言自动切换中英文。

## 选区判断

没有选中代码时,Winc 的选区起止行列都等于光标位置;插件据此自动判断:

- **未选中** → 渲染整个文件(语言由 silicon 按扩展名识别)
- **选中** → 只渲染选中的代码(语言按当前文件扩展名推断,无扩展名退回纯文本)

不需要任何选择弹窗。

## 设置

| 设置项 | 默认值 | 说明 |
| --- | --- | --- |
| 保存文件夹 | 空(下载文件夹) | 「保存截图 PNG」的默认位置 |
| 配色主题 | `OneHalfDark` | silicon 的 `--theme` 参数;下拉枚举本机全部主题(`silicon --list-themes`),未安装时显示常用主题 |
| 图片外边距(padding) | `50` | 四周留白像素数(`--pad-horiz` / `--pad-vert`),0–1000 |
| 背景色 | 深空 `#1e1e2e` | 留白与背景颜色的八色预设下拉 + 自定义十六进制(`--background`),支持 `#RGB(A)` / `#RRGGBB(AA)` |
| 透明背景 | 关 | 背景完全透明(`--background '#fff0'`),优先于 padding 颜色 |
| 图片比例 | `auto` | 自动 / 1:1 / 4:3 / 3:4 / 16:9 / 9:16 / 2.35:1(两次渲染放大边距适配,不裁剪) |
| 隐藏窗口控件 | 显示 | 默认渲染 macOS 红黄绿窗口按钮,可切换隐藏(`--no-window-controls`) |

设置集中在「设置 → 插件 → Polacode 代码截图」,截图面板对话框里也可以直接改。

## 预览文件说明

预览固定写入**插件自己的数据目录**下的 `.polacode-preview.png`(每次覆盖,不产生垃圾文件,项目目录零污染;开发加载时位于插件源目录内,已加入 .gitignore)。打开由脚本调用 `winc` 命令行完成,未安装 `winc` 命令时回退系统看图器并提示安装方法;真正要保存时用 💾 按钮或保存命令。

## 环境要求

| 系统 | 安装 silicon |
| --- | --- |
| macOS | `brew install silicon`(缺 silicon 时插件页有「安装」按钮) |
| Arch Linux | `sudo pacman -S silicon` |
| Debian/Ubuntu(源码安装) | 先装依赖(见下),再 `cargo install silicon` |
| Fedora(源码安装) | 同上 |
| Windows | `cargo install silicon --no-default-features`(需要 Rust/MSVC 工具链) |

Ubuntu 依赖:`sudo apt install expat libxml2-dev pkg-config libasound2-dev libssl-dev cmake libfreetype6-dev libexpat1-dev libxcb-composite0-dev libharfbuzz-dev libfontconfig1-dev g++`

「保存 PNG」在远程 / WSL 项目同样可用(命令在项目所在主机上执行);预览依赖插件数据目录,仅限本地项目。

## 安装(开发加载)

1. Winc →「设置 → 插件 → 添加插件 → 加载开发插件」,选择插件目录(`plugins/cyq-polacode/`)。
2. 启用插件,并批准声明的程序(macOS/Linux 为 `sh`,Windows 为 `powershell`,以及 `silicon`;macOS 上还有 `brew`)。
3. 之后修改清单或脚本会实时重新加载。

## 已知限制

- Winc 的声明式插件没有 UI 运行时(`type: "code"` 可执行插件官方尚未开放),美化面板无法嵌入编辑器窗口;预览是"点按钮渲染一次",图片标签页 + 面板对话框是当前机制下的最优解。若上游未来开放可执行插件,美化面板可基于 CPUI 直接移植(0.7.0 已验证可行性)。
- 图片标签页依赖 Winc 的外部修改自动刷新;若个别版本未自动刷新,关闭该标签页重新点一次 📷 即可。
- 比例适配是"放大边距"近似(±1–2 像素)。
- Windows 脚本(`shot.ps1`)按 PowerShell 5.1 编写,尚未在真实 Windows 环境实测。

## 目录结构

```
winc-plugin/                 # 工作区根目录
└── plugins/
    └── cyq-polacode/        # 插件工程(官方约定:一个目录放一个插件,目录名用 id 的短横线形式)
        ├── plugin.json      # v1 清单(manifestVersion 1, type declarative)
        ├── scripts/
        │   ├── shot.sh      # macOS/Linux 脚本(POSIX sh)
        │   └── shot.ps1     # Windows 脚本(PowerShell 5.1+)
        ├── README.md        # 英文说明
        ├── README.zh-CN.md  # 中文说明
        ├── LICENSE          # MIT
        ├── CHANGELOG.md
        ├── locales/         # en-US.json / zh-CN.json 界面文案(%key% 引用)
        └── icons/           # 工具栏按钮图标
```

清单结构见官方 schema:https://winc.si/schema/plugin.schema.json

## 发布到 Winc Registry

1. 把整个仓库(保持 `plugins/cyq-polacode/` 布局)推送到自己的 GitHub 仓库。
2. 在 [DEEIX-AI/winc-registry](https://github.com/DEEIX-AI/winc-registry) 提交拉取请求,添加 `plugins/<id>.toml`,固定目录、版本和完整提交 SHA。
3. CI 会校验清单结构、必需文件、翻译和文件摘要;维护者审查命令与权限后合并。

## 许可证

MIT
