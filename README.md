# ShellCrash GUI for KoolCenter (Asuswrt-Merlin)

专为**华硕梅林 KoolCenter 改版固件**打造的原生 **ShellCrash (Clash / Mihomo Meta)** 图形管理插件。安装后直接集成在路由器后台「**软件中心 → 已安装**」列表中，全程图形化操作，无需频繁登录 SSH 命令行。

## 核心特性

- **原生软件中心集成**：独立图标与入口，完美融入华硕梅林原生 UI 风格，支持标准 KoolCenter 离线安装包一键上传安装与卸载。
- **智能 CPU 架构与浮点检测**：安装脚本自动识别路由器架构（`arm64` / `armv7` / `armv5`），针对老款无 VFP 硬件浮点 CPU（如 BCM4708/BCM4709 平台的 `RT-AC68U`、`RT-AC66U B1`、`RT-AC1750 B1`、`RT-AC1900P` 等）**自动匹配 `armv5` 软浮点 Mihomo 内核**，彻底避免 `Illegal instruction` 崩溃。
- **开箱即用的一整套 Web GUI**：
  - 实时状态看板（运行状态、PID、内核内存占用、TUN 内核支持状态、路由器物理内存与 Swap 状态自动轮询）。
  - **局域网设备精准分流**：一键扫描当前连接的局域网设备（显示设备名 / IP / MAC），可视化勾选配置 **白名单（仅选中设备走代理）** 或 **黑名单（选中设备不走代理/直连）**，轻松实现“指定电脑走代理、电视/手机直连”。
  - 一键 **启动 / 重启**、**停止服务**、**在线更新并校验 Clash YAML 订阅**。
  - **多语言 MetaCubeXD 面板自动直连**：支持 8 种界面语言切换（默认简体中文），自动注入当前路由器 Endpoint URL，打开面板免手动填写地址即可直接切换节点与测速。
  - 图形化切换 **Redir / Mix (TCP Redir + UDP TUN) / Tun (全协议 TUN) / Pure** 代理模式、**fake-ip / redir-host** DNS 模式、**仅代理常用端口**、**跳过国内 IP 分流**与**开机自启**。
  - 页面底部内置**实时运行日志终端**，排查状态一目了然。
- **闪存友好设计**：采用 `CrashCore.tar.gz` 压缩存储模式，启动时自动解压至内存运行，极大节省宝贵的 `/jffs` 空间并延长闪存寿命。

## 适用机型与环境

- 固件：华硕梅林 **KoolCenter 改版固件**（`arm386` / `hnd` / `axhnd` 均支持，需开启 `JFFS custom scripts and configs`）。
- 已实测机型：`RT-AC66U B1` / `RT-AC1750 B1` / `RT-AC68U`（KoolCenter Merlin `386.14_2`，BCM4708C0 + 256MB RAM + 1GB Swap）。
- **低内存机型强烈建议**：对于 256MB 内存机型，请务必配合 U 盘或移动硬盘开启 **512MB ~ 1GB 虚拟内存（Swap）** 以保证长期 7×24 小时稳定运行。

## 快速安装（离线包一键安装）

1. 前往本仓库 [**Releases 页面**](https://github.com/c30w/koolcenter-shellcrash-gui/releases) 下载最新的 `shellcrash_koolcenter_v*.tar.gz` 离线安装包。
2. 登录路由器后台 → 进入左侧 **软件中心** → 点击 **离线安装**。
3. 选择下载好的 `.tar.gz` 文件并点击 **上传并安装**（安装过程中会自动检测并拉取 ShellCrash 框架、匹配对应架构的 Mihomo 内核及 MetaCubeXD 面板，请保持路由器已连接外网）。
4. 安装完成后刷新软件中心页面，点击 **已安装** 列表中的 **`ShellCrash`** 图标即可进入图形界面。

## 使用方法

1. 打开 `ShellCrash` 管理页面，在 **Clash / Mihomo 订阅链接** 框中粘贴你的标准 Clash YAML 订阅链接。
2. 点击 **更新订阅**（或直接点击 **保存并启动/重启**），页面下方实时日志提示启动成功后即可接管局域网流量。
3. 点击 **打开 MetaCubeXD 节点面板**（默认 `http://<路由器IP>:9999/ui/`）即可图形化切换节点和测速。

## 本地打包构建

```bash
chmod +x build.sh
./build.sh
```

## 致谢与免责声明

- 核心代理调度框架基于开源项目 [juewuy/ShellCrash](https://github.com/juewuy/ShellCrash) 与 [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo)。
- 本项目仅提供路由器本地 Web 管理界面封装，不包含任何代理节点或订阅服务，请遵守当地法律法规合法使用。

## License

[MIT License](LICENSE)
