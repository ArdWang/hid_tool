# 更新日志

本项目的所有重要更改都将记录在此文件中。

## 致谢

本项目是 [hid4flutter](https://github.com/vinsfortunato/hid4flutter) 的分支/修改版本，原作者为 vinsfortunato。

---

## [0.1.9] - 2026-12-24

### 修复

- **pub.dev 的 Web / WASM 兼容性提示**：`lib/src/hid_device_events.dart` 之前直接 `import 'dart:io'` 做 `Platform.*` 判断，pub.dev 静态分析因此报告 `Package not compatible with platform Web` 与 `not compatible with runtime wasm`。现在改用 `package:flutter/foundation.dart` 的 `kIsWeb` / `defaultTargetPlatform` 做平台判断，公开库在 Web 上不再触达 `dart:io`。

### 更改

- 使用 `dart format` 重新格式化库与测试源码，消除 pub.dev 静态分析报告的格式问题。
- 包版本升级到 `0.1.9`；同步更新 `README.md` 与 `README_cn.md` 的版本引用。

---

## [0.1.8] - 2026-12-24

### 新增

- **恢复 Web 平台支持（WebHID）**：0.1.3 中移除的 Web 平台回来了，基于内嵌的 [flutter_webhid](https://github.com/ph-design/flutter_webhid) 0.3.0 绑定重写。感谢 [ph-design](https://github.com/ph-design) 提供的优秀 WebHID API 绑定。
  - `Hid.requestDevice()` 与 `Hid.isWebHIDSupported`（仅 Web）恢复可用，同时恢复 `HidWeb` 平台实现与 `DeviceFilter` 过滤器。
  - Web 设备支持枚举（`Hid.getDevices()`，支持 `vendorId`/`productId`/`usagePage`/`usage` 过滤）、打开/关闭、输入/输出/功能报告（`sendReport`、`sendOutputReport`、`sendFeatureReport`、`receiveFeatureReport`、`receiveReport`、`inputStream`）以及 `getReportDescriptor()`；`usagePage`/`usage` 取自设备的 HID collection。
  - `Hid.startListening()` 会把 WebHID 的连接/断开事件转发到 `HidDeviceEvents.onConnected` / `onDisconnected`（与桌面端相同的 300ms 防抖）。
  - WebHID 错误映射为 `HidException`（权限、设备未找到、不支持、状态无效、网络、安全、中止）。
  - `flutter_webhid` 0.3.0 源码内嵌于 `lib/src/web/flutter_webhid/`（含 MIT 许可证），由 `lib/src/web/hid_web.dart` 适配；同时支持 JavaScript 与 Wasm 构建。
- `pubspec.yaml` 重新声明 `web` 平台（并加入 `flutter_web_plugins` 依赖），示例应用也加入 Web 支持（`example/web/`，Web 上显示「Request Device Access」按钮）。
- `README.md` / `README_cn.md` 补充 Web 文档，并在致谢中加入 [ph-design/flutter_webhid](https://github.com/ph-design/flutter_webhid)。

### 更改

- 重新加入平台桩文件（`hid_web_stub.dart`、`hid_desktop_stub.dart`、`hid_android_stub.dart`）；`lib/src/platform_imports.dart` 的平台导出改用 `dart.library.io` 条件，使 JS 与 Wasm web 构建选择桩实现而不是桌面端的 `dart:ffi` 代码。
- 包版本升级到 `0.1.8`；同步更新 `README.md` / `README_cn.md` 的版本引用。

### 说明

- `environment.sdk` 仍保持 `>=3.2.0`，但 Web 实现使用了 `extension type` / `dart:js_interop`，编译 Web 端实际需要 Dart 3.3+（内嵌的 interop 文件通过 `// @dart=3.3` 声明）。

---

## [0.1.7] - 2026-11-19

### 修复

- **示例应用在 Dart 3.12 上依赖解析失败**：PR #12 带入的 `material_ui ^1.11.1` 要求 Dart SDK `^3.13.0`，在 Dart 3.12 上 `flutter pub get` 直接失败。已将 `example/lib/main.dart` 的 import 迁移为 `package:material_ui/material_ui.dart`，并把 `material_ui` 固定为兼容 Dart 3.12 的最高版本 `^1.2.0`，重新生成了 `example/pubspec.lock`。
- **macOS Swift Package Manager 在声明的部署目标上编译失败**：`Hid4flutterPlugin.swift` 使用了 `kIOMainPortDefault`，该 API 从 macOS 12.0 起才可用，而插件声明的部署目标是 macOS 10.13，导致 SPM 路径编译失败。现在通过 `#available(macOS 12.0, *)` 做版本判断，旧系统回退到 `kIOMasterPortDefault`。感谢 [@appdev-thermoworks](https://github.com/appdev-thermoworks) 提供的修复。

### 更改

- 更新 `macos/hid_tool.podspec`，hidapi pod 依赖从 `0.15.0` 改为 `0.16.0`，使 CocoaPods 与 Swift Package Manager 两种集成方式的 hidapi 版本一致。
- 将 `README.md` 与 `README_cn.md` 中的 hidapi 版本说明统一为 `0.16.0`。
- **macOS 示例应用改回使用 CocoaPods**：重新引入 `example/macos/Podfile`、`Podfile.lock`、`Pods/Target Support Files` 的 xcconfig include，以及 Xcode 工程/workspace 中的对应条目（这些在 0.1.6 切换到 SPM 时被移除）。`example/pubspec.lock` 现在记录 hid_tool `0.1.7`。插件本身仍同时支持 CocoaPods 与 Swift Package Manager。
- 包版本升级到 `0.1.7`。

---

## [0.1.6] - 2026-11-19

### 更改

- **内置 hidapi 从 `0.15.0` 升级到 `0.16.0`**，覆盖所有平台。Windows 与 Linux 继续使用更新后的 `third_party/hidapi` 源码；macOS 改为使用插件内的独立副本 `macos/hid_tool/hidapi`，`Hid4flutterPlugin.swift` 也同步适配了新 API。
- **移除了 0.1.5 引入的 `macos/hid_tool/third_party/hidapi` 符号链接**。hidapi 源码现在直接内置在插件目录中，并由 `macos/hid_tool/Package.swift` 作为本地 Swift 包 target 构建（产物 `hidapi` 为动态库，链接 IOKit 与 CoreFoundation）。这样发布的包自包含，避免了在 Windows 上打包时符号链接退化的问题。
- **macOS 示例应用改用 Swift Package Manager**：删除了 `example/macos/Podfile` 与 `Podfile.lock`，并同步更新了 Xcode 工程与 scheme。仍在使用 CocoaPods 的应用可以通过 `macos/hid_tool.podspec` 继续集成插件。
- 包版本升级到 `0.1.6`；更新了 `README.md` 与 `README_cn.md` 的版本引用及 hidapi 版本说明。

---

## [0.1.5] - 2026-11-16

### 修复

- **macOS Swift Package Manager：hidapi 无法解析**：`macos/hid_tool/Package.swift` 通过 `../../third_party/hidapi` 指向仓库内置的 hidapi，该路径落在插件自身目录之外。现在插件目录内也建立了指向 `../../../third_party/hidapi` 的符号链接 `macos/hid_tool/third_party/hidapi`，`Package.swift` 改用 `third_party/hidapi` 引用，依赖不再越出插件目录。同一次改动中 `Package.swift` 也做了格式化（2 空格缩进、补尾逗号）。感谢 [@jonafeucht](https://github.com/jonafeucht) 提供的修复。

### 更改

- 提升依赖下限：
  - `ffi`：`^2.1.0` → `^2.2.0`
  - `plugin_platform_interface`：`^2.0.2` → `^2.1.8`
  - `flutter_lints`（开发依赖）：`^2.0.0` → `^6.0.0`
- 在 `analysis_options.yaml` 与 `example/analysis_options.yaml` 中新增 `analyzer.exclude`，使 `flutter analyze` 不再扫描构建产物与各原生平台目录（`build/`、`android/`、`windows/`、`macos/`、`linux/`，示例中另含 `ios/`）。
- 更新了 `README.md` 和 `README_cn.md`：版本引用更新为 `0.1.5`。

---

## [0.1.4] - 2026-10-06

### 新增

- **macOS 支持 Swift Package Manager**：macOS 插件现在既可用于仍在使用 CocoaPods 的应用，也可用于已迁移到 Swift Package Manager 的应用。此前只提供 podspec，因此关闭 CocoaPods 的应用会报错 `The following plugins do not support Swift Package Manager for macos: - hid_tool`。
  - 新增 `macos/hid_tool/Package.swift`，并将 Swift 插件类移动到 `macos/hid_tool/Sources/hid_tool/`（Swift Package Manager 要求的目录结构）。`macos/hid_tool.podspec` 已指向新路径，CocoaPods 集成方式保持不变、仍可正常工作。
  - 新增 `third_party/hidapi/Package.swift`，把仓库内置的 hidapi 源码构建为本地 Swift 包，因为 Swift Package Manager 无法消费 CocoaPods 依赖。该产物刻意声明为动态库：Dart 侧通过 `DynamicLibrary.executable()` 从当前进程解析 hidapi 符号，因此即使没有原生代码直接引用这些符号，它们也必须存在于已加载的镜像中。
  - Swift Package Manager 路径要求 Flutter `3.41` 或更高版本，因为它依赖 Flutter 生成的 `FlutterFramework` 包。CocoaPods（在 Flutter `3.44` 之前仍是默认方式）不受影响。
  - 感谢 [@appdev-thermoworks](https://github.com/appdev-thermoworks) 的贡献。

### 修复

- **使用 `usagePage` / `usage` 过滤时 `Hid.getDevices()` 死循环**：`lib/src/desktop/hid_desktop.dart` 中的枚举循环只在「未被过滤」的分支上推进了链表游标。当设备不匹配 `usagePage` 或 `usage` 时，`continue` 会直接跳回循环条件而不移动到下一项，导致同一个设备被反复判断、调用永不返回。现在在跳过之前先推进游标（`current = info.next`）。感谢 [@sufu777](https://github.com/sufu777) 提供的修复。

### 更改

- 更新了 `README.md` 和 `README_cn.md`：版本引用更新为 `0.1.4`，macOS 安装说明中同时记录了 CocoaPods 与 Swift Package Manager 两种集成方式。

---

## [0.1.3] - 2026-08-19

### 更改

- **最低 Dart SDK 版本从 `3.5.0` 降至 `3.2.0`**：插件现在支持 Flutter `3.16.0` 及更高版本。
- 更新了 `README.md` 和 `README_cn.md`：版本引用更新为 `0.1.3`，并在安装部分添加了最低 SDK 版本要求。

### 移除

- **Web 平台支持**：移除了实验性的 WebHID 实现（`lib/src/web/`）。插件不再在 `pubspec.yaml` 中声明 `web` 平台，并移除了 `web` 和 `flutter_web_plugins` 依赖。
  - **破坏性变更**：移除了 `Hid.requestDevice()` 和 `Hid.isWebHIDSupported`（Web 专用 API）。Web 支持可能会在未来的版本中重新添加（参见后续计划）。
- 移除了不再使用的平台 stub 文件（`hid_web_stub.dart`、`hid_desktop_stub.dart`、`hid_android_stub.dart`），它们仅用于 Web 条件编译。

---

## [0.1.2] - 2026-08-06

### 修复

- **Fedora 44 / Flutter 3.41.9 上的 Linux 编译错误**：修复了 `linux/hid_tool_plugin.cc` 中的编译错误 `use of undeclared identifier 'fl_method_channel_get_name'`。`send_device_event` 函数原先不必要地使用 `fl_method_channel_get_name()` 和 `fl_method_channel_get_codec()` 构建 `FlMethodCall` 对象，这些 API 在较新版本的 Flutter Linux 嵌入层中已不可用。现已简化为直接调用 `fl_method_channel_invoke_method()`。感谢 [@ctrlVnt](https://github.com/ctrlVnt) 提供的修复。

---

## [0.1.1] - 2026-06-16

### 修复

- **设备事件监听 UI 卡顿**：修复了 USB 线缆松动时，大量设备连接/断开事件导致应用严重卡顿的问题。添加了三层防抖机制（原生 C++ 层、Dart 插件层、示例应用层），使用 300ms 窗口抑制重复事件，防止平台线程被淹没。
  - Windows 原生层：设备通知现在仅在 `startListening()` 调用后才注册，`IsHidDevice()` 收紧为仅匹配规范的 `HID#`/`HID\` 路径，`ShouldForwardEvent()` 在 300ms 内抑制重复事件。
  - Dart 插件层：在 `HidDeviceEvents` MethodCallHandler 中添加防御性防抖，捕获原生层漏掉的重复事件。
  - 示例应用：用防抖版本的 `_scheduleDeviceRefresh()` 替代每次事件都调用的 `_loadConnectedDevices()`（重量级 `hid_enumerate` FFI 调用）。
- **macOS/Linux 上的 wchar_t 编码问题**：修复了非 Windows 平台上设备名称（制造商、产品名称、序列号）只显示首字符的问题。根本原因是 macOS/Linux/Android 上 `wchar_t` 是 4 字节（UTF-32），但代码按 UTF-16 读取，导致第一个空字节（0x0000）被当作字符串终止符。现在在非 Windows 平台上正确按 UTF-32LE 读取 `wchar_t*`。
- **HidException toString()**：为 `HidException` 添加了 `toString()` 重写，使错误信息能正确显示，而不是只显示 `Instance of 'HidException'`。
- **示例应用 - initState 原生调用**：修复了示例应用中的 `setState() or markNeedsBuild() called during build` 断言错误。在 `initState()` 中调用 `Hid.getDevices()` 会触发原生 FFI 调用，在构建阶段分发平台消息。`DeviceListScreenState` 和 `_DeviceDetailDialogState` 现在使用 `WidgetsBinding.instance.addPostFrameCallback` 将原生调用推迟到首帧之后。
- **macOS 沙盒权限**：在示例应用的 `DebugProfile.entitlements` 和 `Release.entitlements` 中添加了 `com.apple.security.device.usb` 权限。否则 macOS App Sandbox 会阻止 HID 设备访问，导致 `hid_get_report_descriptor` 和其他操作失败。

### 更改

- 更新了 `README.md` 和 `README_cn.md`，添加了 macOS App Sandbox USB 权限的文档说明。
- 更新了两个 README 中的已知问题部分，反映当前状态。

---

## [0.1.0] - 2026-06-11

### 新增

- 添加 Android HID 支持（基于 MethodChannel 和 Android USB HID API）

### 更改

- 更新版本号到 `0.1.0`
- 增强 `Hid` 类的平台注册逻辑
- 更新 `README.md` 与 `README_cn.md` 中的平台说明和 `0.1.0` 版本示例

### 修复

- 移除 `com/github/vinsfortunato/hid_tool` 下遗留的 Android 旧包目录

---

## [0.0.8] - 2026-04-03

### 更改

- 将文档分离为英文（README.md, CHANGELOG.md）和中文（README_cn.md, CHANGELOG_cn.md）文件
- 在 README.md 中添加贡献指南
- 更新文档中的版本号为 0.0.8

### 优化

- **extensions.dart**: 使用 `ffi` 包内置的 `Utf8` 和 `Utf16` 方法替换自定义指针转字符串转换，提高效率
- **hid_report_descriptor_parser.dart**: 移除了 size type 处理的重复代码（从 8 行简化为 1 行）
- **hid_device_desktop.dart**: 
  - 将 TODO 注释更改为描述性说明，解释部分写入的预期行为
  - 将输入流轮询间隔从 100 微秒增加到 1 毫秒，提高电源效率
  - 移除了 `inputStream()` 方法中不必要的变量初始化

---

## [0.0.7] - 2026-03-30

### 修复

- 通过手动定义常量修复了 macOS 构建错误 "cannot find 'kIOHIDDevicePathKey' in scope'"
- 在 Swift 文件中添加了 `kIOHIDDevicePathKey` 常量声明，因为无法直接导入 IOKit 子模块

---

## [0.0.6] - 2026-03-30

### 修复

- 修复 macOS 构建错误 "no such module 'IOKit.hid.IOHIDLib'"，移除了无效的导入语句
- 在 macOS podspec 中添加了 `IOKit` 框架以正确链接
- 更新 macOS 最低部署目标到 10.13（Xcode 兼容版本）
- 修复了 Windows 编译错误：
  - `GUID_DEVINTERFACE_HID` 重定义错误
  - MethodChannel `InvokeMethod` 类型不匹配
- 添加 `.claude/` 到 `.gitignore` 防止 Claude Code 设置被提交

### 更改

- 更新了所有平台实现以确保一致的构建体验

---

## [0.0.5] - 2026-03-30

### 新增

- 添加了 `.claude/` 目录的 `.gitignore` 条目

### 更改

- 改进了 macOS 设备事件监听实现
- 更新设备事件监听仅在显式调用时启动

---

## [0.0.4] - 2026-03-30

### 新增

- 添加了 `getReportDescriptor()` 方法以从设备获取并解析 HID 报告描述符（需要 hidapi 0.14.0+）
- 添加了 `HidReportDescriptor` 类以表示解析后的报告描述符，包含集合和报告项
- 添加了 `HidCollection` 类以表示 HID 集合，支持嵌套结构
- 添加了 `HidReportItem` 类以表示输入/输出/功能报告项，包含完整的描述符信息
- 添加了 `HidReportType` 枚举用于报告类型识别
- 添加了 `HidReportDescriptorParser` 类以将原始描述符字节解析为结构化对象
- 添加了 `HidDeviceEvents` 类用于在 Windows、macOS 和 Linux 上监听设备连接/断开事件
- 添加了 `HidDeviceEvent` 类以表示设备连接/断开事件，包含路径、供应商 ID 和产品 ID
- 添加了 `Hid.startListening()` 和 `Hid.stopListening()` 方法用于管理设备事件监听器
- 使用 `RegisterDeviceNotification` API 实现了 Windows 平台设备通知
- 使用 IOKit 框架实现了 macOS 平台设备通知
- 使用 udev/netlink 实现了 Linux 平台设备通知

### 更改

- 更新了 README.md，添加了新报告描述符 API 的文档和示例
- 更新了 README.md，添加了设备事件监听 API 的文档和示例

---

## [0.0.3] - 2026-03-27

- 修复 CMake 配置以正确连接 MacOS 上的 hidapi

## [0.0.2] - 2026-03-27

- 修复 CMake 配置以正确连接 Windows 上的 hidapi

## [0.0.1] - 2026-03-26

### 新增

- 添加了 `sendOutputReport` 方法，使用 hidapi 0.15.0 的新 `hid_send_output_report()` 函数
- 添加了 `hid_read_error()` 函数绑定以提供更好的错误处理
- `hid_tool` 首次发布（从 `hid4flutter` 重命名）

### 更改

- 升级 hidapi 到版本 0.15.0
- 将包名从 `hid4flutter` 重命名为 `hid_tool`
- 更新了所有平台实现以使用新的命名约定
- 更新 CMake 配置以使用现代版本语法

---

## [0.1.3] - 2026-03-26 (未发布)

### 新增

- 添加了 `sendOutputReport` 方法，使用 hidapi 0.15.0 的新 `hid_send_output_report()` 函数
- 添加了 `hid_read_error()` 函数绑定以提供更好的错误处理

### 更改

- 升级 hidapi 到版本 0.15.0
- 将包名从 `hid4flutter` 重命名为 `hid_tool`

---

## [0.1.2] - 2026-03-26

### 修复

- 修复在 Windows 上构建时的 CMake 警告

### 更改

- 在 Windows 上使用 git 子模块下载 hidapi 源代码
- 改进代码质量

---

## [0.1.1]

### 修复

- 修复 macOS podspec 的摘要和描述
- 修复测试以清除 pub 发布警告

---

## [0.1.0]

### 新增

- 支持 macOS 平台
- 支持 Linux 平台
- 为 `Hid.getDevices(...)` 方法添加过滤器
- 在 /example/ 中添加可用的 Flutter 示例应用程序
- 为 `HidDevice` 添加 `inputStream()` 方法以获取作为输入报告一部分从设备接收的字节流

### 更改

- 升级使用的 hidapi 版本到 `0.14.0`
- 移除 `Hid.init()` 和 `Hid.exit()` 方法。资源现在会在所有设备关闭时自动释放
- 将 `HidDevice` 类中的 `product` 属性更改为 `productName`
- 改进 API 命名和用法
- 改进文档
- 从 pubspec 中移除 Android（因为尚未支持）

### 修复

- 在 Windows 上编译 hidapi 而不是捆绑预编译的 dylibs
- 移除未使用/不必要的原生代码
- 修复 Char/WChar 指针到 String 的转换
- 修复桌面平台上的输入报告接收实现

---

## [0.0.1]

### 新增

- 首次发布

**注意：** 截至目前，`hid4flutter` 仅支持 Windows。其他平台的支持将在未来的版本中添加。
