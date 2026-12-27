# Polacode for Winc

A declarative plugin for [Winc](https://github.com/DEEIX-AI/Winc) that renders code into beautiful PNG screenshots, right inside the editor: the selection wins over the whole file, the preview opens as an image tab, and every setting lives in the in-editor screenshot panel. Rendering is done by the local [silicon](https://github.com/Aloxaf/silicon) binary - the plugin never downloads or installs anything by itself.

![Polacode 截图面板](docs/images/panel.png)

简体中文说明见下方[简体中文](#简体中文)章节。

## Install

Use a Winc build that supports the [v1 plugin layout](https://github.com/DEEIX-AI/winc-registry/blob/main/docs/plugins/README.md).

1. In Winc, open **Settings > Plugins > Add plugin > Install from git repository**, add `https://github.com/printfCYQ/winc-polacode.git`, and the plugin found inside is installed automatically.
2. Alternatively pick **Load development plugin** and select the `plugins/printfcyq-polacode/` folder.
3. Enable the installed plugin and approve the programs it asks to start (`sh` / `powershell`, and `silicon`; `brew` on macOS for the built-in installer command).

Installing from this repository's Git URL follows its default branch, so the plugin always matches the latest commit here.

## Plugins

| Plugin   | Id                    | Location                        | What it adds                                                                                                      |
| -------- | --------------------- | ------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Polacode | `printfcyq.polacode`  | `plugins/printfcyq-polacode/`   | Screenshot preview (selection if any, else the whole file) as an image tab, PNG export, and an in-editor panel dialog with padding, background color, image ratio, theme and window-control settings |

Commands are also registered in the command palette and the file / tab / editor / project context menus, and can be bound to shortcuts in Settings > Shortcuts.

## Repository layout

```text
winc-polacode/
├── plugins/
│   └── printfcyq-polacode/
│       ├── plugin.json
│       ├── README.md
│       ├── README.zh-CN.md
│       ├── LICENSE
│       ├── CHANGELOG.md
│       ├── scripts/
│       │   ├── shot.sh
│       │   └── shot.ps1
│       ├── locales/
│       └── icons/
├── scripts/
│   └── validate.py
├── tests/
│   └── test_validate.py
└── .github/workflows/validate.yml
```

Each plugin lives in `plugins/<directory>/` with its own manifest, README, license and version, following the official [winc-plugins](https://github.com/DEEIX-AI/winc-plugins) convention.

Run `python3 scripts/validate.py` to check the plugins. The check focuses on required files, manifest structure and referenced files. It does not establish that a plugin is safe or its license is valid.

Run `winc plugin check .` from the repository root to check the plugins with Winc's runtime validation, or `winc plugin check plugins/printfcyq-polacode` to check one plugin. To create a ZIP for a single plugin, use `winc plugin pack plugins/printfcyq-polacode`.

Run `python3 -m unittest discover -s tests -v` to run the validator tests.

## License

[MIT](LICENSE)

## 简体中文

用于 [Winc](https://github.com/DEEIX-AI/Winc) 编辑器的声明式插件,把代码渲染成漂亮的 PNG 截图:**选中了代码就截选区,没有选中就截整个文件**,预览在编辑器中以图片标签页打开,全部设置集中在编辑器内的截图面板对话框。渲染由本机已安装的 [silicon](https://github.com/Aloxaf/silicon) 完成,插件自身不会下载或安装任何东西。

### 安装

使用支持 [v1 插件清单](https://github.com/DEEIX-AI/winc-registry/blob/main/docs/plugins/README.zh-CN.md) 的 Winc 构建。

1. 在 Winc 中打开 **设置 → 插件 → 添加插件 → 从 git 仓库安装**,添加 `https://github.com/printfCYQ/winc-polacode.git`,自动安装清单目录内找到的插件。
2. 也可以选择 **加载开发插件** 并选中 `plugins/printfcyq-polacode/` 目录。
3. 启用插件,并批准它要启动的程序(`sh` / `powershell`,以及 `silicon`;macOS 上还有内置安装命令使用的 `brew`)。

从 Git 地址安装会跟随本仓库的默认分支,插件始终与这里的最新提交一致。

### 插件

| 插件     | Id                    | 位置 | 描述 |
| -------- | --------------------- | ---- | ---- |
| Polacode | `printfcyq.polacode`  | `plugins/printfcyq-polacode/` | 截图预览(选中代码优先,未选则整个文件,以图片标签页打开)、PNG 导出,以及编辑器内的截图面板对话框(padding、背景色、图片比例、主题、窗口控件) |

命令同时注册在命令面板与文件/标签页/编辑器/项目右键菜单中,可在「设置 → 快捷键」里绑定快捷键。

### 仓库结构

```text
winc-polacode/
├── plugins/
│   └── printfcyq-polacode/
│       ├── plugin.json
│       ├── README.md
│       ├── README.zh-CN.md
│       ├── LICENSE
│       ├── CHANGELOG.md
│       ├── scripts/
│       ├── locales/
│       └── icons/
├── scripts/
│   └── validate.py
├── tests/
└── .github/workflows/
```

每个插件位于 `plugins/<目录>/`,拥有自己的清单、README、许可证和版本,遵循官方 [winc-plugins](https://github.com/DEEIX-AI/winc-plugins) 的约定。

运行 `python3 scripts/validate.py` 校验插件,检查聚焦于必需文件、清单结构和被引用的文件;它不保证插件安全或许可证有效。

在仓库根目录运行 `winc plugin check .` 可用 Winc 的运行时校验检查全部插件,`winc plugin check plugins/printfcyq-polacode` 检查单个插件;`winc plugin pack plugins/printfcyq-polacode` 可为单个插件创建 ZIP。

运行 `python3 -m unittest discover -s tests -v` 执行校验器测试。

### 许可证

[MIT](LICENSE)
