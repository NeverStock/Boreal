# Boreal 用户指南

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | <strong>简体中文</strong> | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## 开始监测

1. 从[最新版本页面](https://github.com/NeverStock/Boreal/releases/latest)下载 DMG 及其 SHA-256 文件。打开前请[验证磁盘映像](../SECURITY.md)。此实验性版本没有 Developer ID 签名，也未经 Apple 公证。请保持 Gatekeeper 开启。如果不信任来源、校验和不匹配，或 macOS 提示文件损坏或含有恶意软件，请停止安装。

   将 Boreal 2.30 的两个文件都存入“下载”文件夹。在“终端”中运行以下命令，确认结果为 `Boreal-2.30.dmg: OK`。

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. 在 macOS 13 或更高版本中，打开 DMG，连按两次 <strong>Boreal Installer</strong>。安装器默认使用 macOS 的语言。点按地球图标可切换语言。依次选择“<strong>监测</strong>”→“<strong>安装 Boreal</strong>”→“<strong>打开 Boreal</strong>”。Boreal 会安装到 `~/Applications`，无需管理员权限。macOS 继续管理散热。退出安装器并推出磁盘映像。

点按菜单栏图标。图表显示最近一分钟的 CPU 和 GPU 温度。在受支持的搭载 Apple 芯片的 Mac 上，“<strong>SoC 功耗</strong>”以瓦为单位估算芯片当前的功耗。此读数不包含 Mac 其他部件的功耗，也不能用来衡量电池耗电速度。

<strong>0 RPM</strong> 表示传感器检测到风扇已停转。横线表示读数不可用。在没有风扇的 Mac 上，此区域会隐藏。请参阅[传感器支持情况](../COMPATIBILITY.md#reading-the-display)。

## 自定义菜单栏

点按齿轮图标或按 <strong>⌘,</strong> 打开“<strong>设置</strong>”。在“<strong>语言</strong>”中选择“<strong>跟随系统</strong>”或指定语言。在“<strong>菜单栏</strong>”中选择显示方式。

- <strong>图标和读数</strong> — 显示图标和实时数据。若有芯片功耗读数，可单独隐藏。
- <strong>仅图标</strong> — 保留图标并隐藏数字。
- <strong>全部隐藏</strong> — 移除菜单栏项目。要再次查看窗口，请从“应用程序”文件夹重新打开 Boreal。

即使由 macOS 管理散热，图标也会跟随转速最快的风扇旋转。如果所有转速读数都为零或不可用，图标就会停止旋转。隐藏图标、显示器睡眠或开启“减弱动态效果”时，动画暂停。如果 Boreal 无法确认 macOS 已接管风扇，会优先显示警告。

关闭最后一个窗口会结束窗口进程，监测仍在继续。按 <strong>⌘Q</strong> 可退出 Boreal。

## Mac 是否正在降频？

点按图表下方的“<strong>降频</strong>”，查看 macOS 的热状态、CPU 速度和调度限制，以及 GPU 因发热而受到的限制。可用信息因机型而异。

| 状态 | 含义 |
| --- | --- |
| <strong>未检测到</strong> | 目前没有发现迹象。短暂减速或单个核心受限可能无法检出。 |
| <strong>正在采样…</strong> | Boreal 正在建立用于比较的性能基准。 |
| <strong>正在降频</strong> | macOS 报告热压力达到严重或危急程度，已影响性能。 |
| <strong>正在降频 (GPU)</strong> | GPU 温控器报告存在性能上限。 |
| <strong>性能下降</strong> | 在高负载下，同一个繁忙的核心簇多次以较低的性能档位运行。 |
| <strong>可能降频 (CPU)</strong> | 性能下降时系统热压力也在上升，或 CPU 温度较高时性能持续偏低。这是估算结果。 |
| <strong>已确认 CPU 受限</strong> | macOS 报告 CPU 速度或调度上限低于 100%。电源管理也可能导致这种情况。 |
| <strong>暂无数据</strong> | 无法获取读数。 |

在 `Mac17,9` 上，“<strong>CPU 负载检测</strong>”是实验性功能。有负载时约每 4 秒检查一次，温度较高时约每 2 秒检查一次，低负载时暂停。绿色表示未检测到异常，黄色表示性能下降，橙色表示可能降频，红色表示已确认 CPU 受限。摘要优先显示系统热压力和 GPU 限制。仅凭详情中的“<strong>CPU 限制信号</strong>”无法断定性能已下降。

在风扇控制配置已验证的 Mac 上，温度较低时图表可能约每 2 秒刷新一次，同时显示两次采样的结果。每轮采样都会执行控制和诊断。负载升高、出现警告或控制模式改变时，界面会立即刷新。仅安装监测功能时，刷新频率保持不变。

额外的 CPU 检查仅在窗口可见时运行。单凭温度升高不会触发降频提示。请参阅[信号来源和局限](../COMPATIBILITY.md#throttling-signals)。

## 实验性风扇控制

只有在原生 arm64 模式下运行、机型标识符为 `Mac17,9` 的 M5 Pro MacBook Pro 支持“<strong>监测与风扇控制</strong>”。该功能需要单独安装并获得管理员授权。请先阅读[设置与恢复指南](../CONTROL.md)。日常使用和提交兼容性报告时，请选择“<strong>监测</strong>”。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/zh-Hans-dark.png">
    <img src="../images/guides/zh-Hans-light.png" width="480" alt="使用模拟读数的风扇控制面板，阈值为 85 °C，启用提前启动，在 77 °C 时交还给 macOS">
  </picture>
</p>

打开“<strong>自动散热</strong>”，将“<strong>主要阈值</strong>”设为 75、80 或 85 °C。启用自动交还后，温度连续 10 秒不超过交还温度，Boreal 就会把控制权交还给 macOS。如果负载再次升高，检查最多会延长 3 秒。关闭自动交还后，降温本身不会触发交还。要手动交还，请关闭“<strong>自动散热</strong>”，并确认 macOS 已接管风扇。

“<strong>交还给 macOS</strong>”旁的开关可启用或停用自动交还。点按温度并输入整数。按 <strong>Return</strong> 或移开焦点即可保存，按 <strong>Esc</strong> 取消。输入无效时将恢复原值。主阈值为 85 °C 时，可在 55–84 °C 范围内以 1 °C 为单位调整。更改主阈值时，两者的温差保持不变。

[风扇曲线](../images/guides/zh-Hans-curve.png)以 CPU 和 GPU 两者中较高的温度为准。例如，主阈值为 85 °C、交还温度为 77 °C 时，如果芯片功耗连续 3 秒达到或超过 35 W，“<strong>提前启动</strong>”模式可在 78 °C 时开始散热。

曲线决定风扇如何响应温度变化。芯片出厂时的温度限制保持不变。实际峰值温度取决于负载和散热能力。可在[三分钟 M5 Pro 测试](benchmark.md)中对比温度、性能和转速。

## 检查更新

从 2.30 版开始，Boreal 运行时每天检查一次 GitHub 上的稳定版。要关闭自动检查，请在设置中关闭“<strong>每天检查更新</strong>”。要手动检查，请在设置中选择“<strong>检查更新…</strong>”，也可以右键点按菜单栏图标并选择同一命令。使用 2.29 或更早版本时，需要先[手动下载安装器](https://github.com/NeverStock/Boreal/releases/latest)一次。

1. 查看版本号、文件大小和更新说明。说明保留 GitHub 发布时的语言。选择“<strong>稍后</strong>”可推迟更新，选择“<strong>在 GitHub 上查看</strong>”可查看详情。
2. 选择“<strong>下载</strong>”。Boreal 会将 DMG 的大小和 SHA-256 与 GitHub 的版本元数据进行比对。匹配可以确认文件完整性，但无法验证发布者身份。请阅读[安全说明](../SECURITY.md#release-checks)。
3. 如果信任该版本，请点按“<strong>打开安装器</strong>”。Boreal 会再次验证映像，然后请求 macOS 打开安装器。请保持 Gatekeeper 开启。如有恶意软件或文件损坏警告，请停止操作。
4. 如果使用风扇控制，请先按[受保护安装的升级步骤](../CONTROL.md#set-up-from-the-disk-image)操作，确认 macOS 已接管风扇。按 <strong>⌘Q</strong> 退出 Boreal，再选择“<strong>更新 Boreal</strong>”。替换受保护的文件需要管理员授权。重新打开应用，退出安装器并推出映像。

## 更新、回退和移除

请保留一份可信的 DMG。以下步骤适用于安装在 `~/Applications` 的“<strong>监测</strong>”模式。对于受保护的安装，请参阅[系统恢复指南](../CONTROL.md)。

- 退出 Boreal，[验证新映像](../SECURITY.md)，打开 <strong>Boreal Installer</strong>，然后选择“<strong>更新 Boreal</strong>”。旧版本将保存到 `~/Applications/.Boreal.previous`。下次更新前请将这份备份移到其他位置。
- 退出 Boreal，在安装器中选择“<strong>操作</strong>”→“<strong>撤销更新</strong>”。当前版本将成为备份。
- 关闭“<strong>登录时打开</strong>”，退出 Boreal，然后选择“<strong>操作</strong>”→“<strong>移除 Boreal…</strong>”。偏好设置和备份会保留。

## 提交兼容性报告

选择 [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml)。我们尤其需要无风扇 Mac 和搭载 Intel 处理器的 Mac 的报告。请按照[报告指南](../COMPATIBILITY.md#share-a-result)填写，切勿提供序列号、用户名或其他个人信息。

[返回 Boreal 主页](../README.md) | [版本说明](../CHANGELOG.md) | [报告安全问题](../SECURITY.md#reporting)
