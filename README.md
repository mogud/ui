# Luma · Lin Direct UI

一个用 [Lin 0.22.0-rc.2](https://github.com/linlang-dev/lin/releases/tag/0.22.0-rc.2) 编写的 Windows x64 动效编辑器示例。主界面只有一个顶层窗口。Lin 负责布局、输入、动画时钟和绘制，通过 `core.ffi` 调用 Direct2D、DirectWrite 和 WIC。四个场景、图标和控件全部由代码绘制。

![Luma 的极光丝带预览、播放控制、场景预设和参数面板](docs/preview.png)

## 运行

[下载 Windows x64 便携包](https://github.com/mogud/ui/releases/latest/download/ui-windows-x64.zip)。解压后双击 `ui.exe` 即可。

在 Windows 10 / 11 x64 上安装 [just](https://github.com/casey/just)，然后在项目根目录运行以下命令。

```powershell
just setup
just demo
```

`just setup` 下载官方 Windows x64 工具链，校验 SHA-256 后安装到项目的 `.lin/sdk/0.22.0-rc.2/`。已有 Lin 0.22.0-rc.2 的环境可以跳过这一步。构建时优先使用本地工具链，其次查找 PATH 中的 `lin`。

`just demo` 会循环演示四个场景、滑杆、参数面板和明暗主题。每轮 18 秒，点击或按 Esc 即可接管。用 `just run` 可直接进入交互模式。构建产物是 `.lin/bin/ui.exe`，运行时使用 Windows 自带的图形库。

| 操作 | 快捷键 |
| --- | --- |
| 播放或暂停、回到起点 | 空格、Home |
| 切换预设、随机调整参数 | 1 至 4、R |
| 切换主题、辅助网格、循环 | D、G、L |
| 进入或退出专注模式 | F、Esc |
| 撤销、重做场景参数 | Ctrl+Z、Ctrl+Y |
| 打开帮助、修改标题、显示性能面板 | F1、F2、F3 |
| 移动焦点、调整选中的滑杆 | Tab / Shift+Tab、方向键 |
| 导出当前帧 | Ctrl+E |

交互状态保存在内存中。导出时只绘制场景，支持 1280×720、1920×1080 和 3840×2160 三种 PNG 尺寸。F3 显示实际重绘频率和最近的绘制耗时。

## 源码导览

[入口](src/main.lin) 解析启动参数并管理图形设备的生命周期。模块之间使用 `internal` 共享接口，模块私有的实现和测试放在同一目录。

| 模块 | 职责 | 建议从这里读起 |
| --- | --- | --- |
| [model](src/model) | 场景参数、配色、逻辑坐标 | [场景和动画相位](src/model/scene.lin) |
| [editor](src/editor) | 编辑状态、命中测试、键盘输入、撤销和播放 | [会话](src/editor/state.lin) · [操作分发](src/editor/actions.lin) |
| [graphics](src/graphics) | Direct2D 画布和路径、DirectWrite 字体、WIC 编码 | [设备](src/graphics/device.lin) · [画布](src/graphics/canvas.lin) |
| [scenes](src/scenes) | 预览、缩略图和导出共用的四个场景 | [绘制入口](src/scenes/paint.lin) · [极光丝带](src/scenes/silk.lin) |
| [view](src/view) | 主题、控件、面板、弹层和位图缓存 | [整帧绘制](src/view/render.lin) · [通用控件](src/view/controls.lin) |
| [windows](src/windows) | Win32 窗口、输入适配、重绘调度和系统保存对话框 | [消息分发](src/windows/messages.lin) · [绘制调度](src/windows/paint.lin) |

以振幅滑杆为例，[布局](src/editor/layout.lin) 定义轨道位置，[指针处理](src/editor/pointer.lin) 找到命中的控件，[滑杆逻辑](src/editor/sliders.lin) 把位置转换成参数。[参数面板](src/view/inspector.lin) 和场景在下一帧读取同一份状态。编辑器逻辑只依赖 `model` 和 Lin 标准库，可以单独测试。

## 开发与验证

```powershell
just check
just test src/editor -v --no-cache
just verify
just package
```

`just verify` 依次执行严格检查、各模块测试、原生构建和隐藏窗口绘制。最后一项为每个场景绘制 12 帧。`just package` 验证通过后生成 `.lin/ui-windows-x64.zip`。用 `just fmt` 格式化全部 Lin 源码，用 `just preview` 更新上方的界面预览图。

```powershell
just build
./.lin/bin/ui.exe --snapshot .lin/motion.png motion
```

省略最后一个参数可生成默认界面。其余可选状态为 `menu`、`help` 和 `export`。
