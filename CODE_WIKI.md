# Python MC Pro Launcher - Code Wiki

## 目录

1. [项目概述](#项目概述)
2. [项目架构](#项目架构)
3. [技术栈与依赖](#技术栈与依赖)
4. [核心模块详解](#核心模块详解)
   - [全局常量模块](#全局常量模块)
   - [ConfigManager 配置管理器](#configmanager-配置管理器)
   - [LogWindow 日志窗口](#logwindow-日志窗口)
   - [VersionInstallWindow 版本安装窗口](#versioninstallwindow-版本安装窗口)
   - [ModMarketWindow Mod市场窗口](#modmarketwindow-mod市场窗口)
   - [App 主应用类](#app-主应用类)
5. [数据流与交互关系](#数据流与交互关系)
6. [关键函数索引](#关键函数索引)
7. [配置文件结构](#配置文件结构)
8. [项目运行方式](#项目运行方式)
9. [扩展开发指南](#扩展开发指南)

---

## 项目概述

**Python MC Pro Launcher** 是一个使用 Python 和 CustomTkinter 构建的现代化 Minecraft: Java 版启动器。项目采用单文件架构（`start_launcher.py`），代码量约 760 行，实现了完整的启动器功能。

### 核心功能

| 功能模块 | 描述 |
|---------|------|
| 版本管理 | 安装、扫描、切换 Minecraft 版本 |
| Mod加载器 | 支持 Forge 和 Fabric 自动安装 |
| Mod市场 | 集成 Modrinth API 搜索下载 Mod |
| 账户系统 | 多账户管理，支持离线模式 |
| 环境配置 | Java 路径、内存分配、JVM 参数自定义 |
| 日志监控 | 实时显示游戏运行日志 |

---

## 项目架构

### 架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                        App (主应用类)                            │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                    UI 层 (CustomTkinter)                 │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐   │   │
│  │  │ 侧边栏   │ │ 版本选择 │ │ 安装器   │ │ 状态栏   │   │   │
│  │  │ 账户管理 │ │ 设置面板 │ │ 文件操作 │ │ 启动按钮 │   │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘   │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│  ┌───────────────────────────▼─────────────────────────────┐   │
│  │                    业务逻辑层                            │   │
│  │  ┌──────────────┐ ┌──────────────┐ ┌──────────────┐    │   │
│  │  │ 版本安装     │ │ Mod加载器    │ │ 游戏启动     │    │   │
│  │  │ 线程管理     │ │ Mod下载      │ │ 日志处理     │    │   │
│  │  └──────────────┘ └──────────────┘ └──────────────┘    │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│  ┌───────────────────────────▼─────────────────────────────┐   │
│  │                    数据/服务层                           │   │
│  │  ┌──────────────┐ ┌──────────────┐ ┌──────────────┐    │   │
│  │  │ ConfigManager│ │ minecraft_   │ │ Modrinth API │    │   │
│  │  │ (配置管理)   │ │ launcher_lib │ │ (网络请求)   │    │   │
│  │  └──────────────┘ └──────────────┘ └──────────────┘    │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### 文件结构

```
python_mc_launcher/
├── start_launcher.py      # 主程序入口 (单文件架构)
├── data.zip               # 打包的程序文件
├── 安装程序.bat           # Windows 安装脚本
├── README.md              # 项目说明文档
├── LICENSE                # 开源许可证
└── image.png              # 启动器截图
```

---

## 技术栈与依赖

### 核心依赖

| 库名 | 版本要求 | 用途 |
|-----|---------|------|
| `customtkinter` | - | 现代化 GUI 框架 |
| `minecraft-launcher-lib` | - | Minecraft 核心交互库 |
| `requests` | - | HTTP 网络请求 |
| `psutil` | - | 系统信息获取 (内存检测) |
| `packaging` | - | 版本号解析比较 |

### Python 标准库

| 模块 | 用途 |
|-----|------|
| `tkinter` | 基础 UI 组件 (Listbox, messagebox) |
| `threading` | 多线程任务管理 |
| `subprocess` | 游戏进程启动与管理 |
| `json` | 配置文件读写 |
| `os` / `pathlib` | 文件系统操作 |
| `uuid` | 账户 UUID 生成 |
| `xml.etree.ElementTree` | Forge 版本 XML 解析 |
| `re` | 正则表达式 (版本号提取) |

---

## 核心模块详解

### 全局常量模块

**位置**: 文件顶部 (第 17-21 行)

```python
APP_NAME = "Python MC Pro Launcher v8 (Ecosystem)"
MINECRAFT_DIR = Path.home() / ".python_mc_pro_launcher"
CONFIG_FILE = MINECRAFT_DIR / "config.json"
MODRINTH_API_URL = "https://api.modrinth.com/v2/"
```

| 常量 | 值 | 说明 |
|-----|-----|------|
| `APP_NAME` | 启动器名称 | 显示在窗口标题和 UI 中 |
| `MINECRAFT_DIR` | `~/.python_mc_pro_launcher` | 游戏数据存储目录 |
| `CONFIG_FILE` | `config.json` | 配置文件完整路径 |
| `MODRINTH_API_URL` | Modrinth API 地址 | Mod 搜索下载服务 |

---

### ConfigManager 配置管理器

**位置**: 第 24-70 行

**职责**: 管理启动器配置的持久化存储，包括账户信息、Java 设置、内存配置等。

#### 类结构

```
ConfigManager
├── 属性
│   ├── file_path: Path          # 配置文件路径
│   ├── config: dict             # 当前配置字典
│   └── default_config: dict     # 默认配置模板
├── 方法
│   ├── __init__(file_path)      # 初始化并加载配置
│   ├── get_default_memory()     # 计算默认内存分配
│   ├── load()                   # 从文件加载配置
│   ├── save()                   # 保存配置到文件
│   ├── get(key, default)        # 获取配置项
│   └── set(key, value)          # 设置配置项
```

#### 关键方法说明

| 方法 | 参数 | 返回值 | 说明 |
|-----|------|-------|------|
| `get_default_memory()` | 无 | `int` | 根据系统内存计算默认分配值 (系统内存的 1/4，范围 2048-8192 MB) |
| `load()` | 无 | `dict` | 加载配置，自动补全缺失项 |
| `save()` | 无 | `None` | 将当前配置写入 JSON 文件 |

#### 默认配置结构

```json
{
    "accounts": [{"username": "Player", "uuid": "<generated-uuid>"}],
    "selected_account_uuid": null,
    "java_path": "",
    "memory_mb": 4096,
    "jvm_args": ""
}
```

---

### LogWindow 日志窗口

**位置**: 第 72-91 行

**职责**: 提供独立窗口实时显示游戏运行日志，方便调试和问题排查。

#### 类结构

```
LogWindow (继承 CTkToplevel)
├── 属性
│   └── log_textbox: CTkTextbox  # 只读文本框
├── 方法
│   ├── __init__(master)         # 初始化窗口
│   ├── add_log_message(message) # 线程安全添加日志
│   ├── _insert_message(message) # 实际插入操作
│   └── clear_logs()             # 清空日志
```

#### 线程安全设计

`add_log_message()` 使用 `self.after(0, ...)` 确保在主线程更新 UI，避免多线程冲突。

---

### VersionInstallWindow 版本安装窗口

**位置**: 第 93-140 行

**职责**: 提供版本选择界面，支持安装 Minecraft 正式版和快照版。

#### 类结构

```
VersionInstallWindow (继承 CTkToplevel)
├── 属性
│   ├── release_versions: list   # 正式版列表
│   ├── snapshot_versions: list  # 快照版列表
│   ├── tab_view: CTkTabview     # 标签页容器
│   └── install_callback: func   # 安装回调函数
├── 方法
│   ├── __init__(master, callback)
│   ├── load_versions()          # 异步获取版本列表
│   ├── populate_lists()         # 填充版本列表
│   └── on_install()             # 处理安装请求
```

#### 工作流程

```
用户打开窗口
    │
    ▼
load_versions() [后台线程]
    │
    ├── 调用 minecraft_launcher_lib.utils.get_version_list()
    │
    ▼
populate_lists() [主线程]
    │
    ├── 分类填充正式版/快照版列表
    │
    ▼
用户选择版本 → 点击安装
    │
    ▼
on_install() → 调用回调函数 → 关闭窗口
```

---

### ModMarketWindow Mod市场窗口

**位置**: 第 142-240 行

**职责**: 集成 Modrinth API，提供 Mod 搜索和下载功能。

#### 类结构

```
ModMarketWindow (继承 CTkToplevel)
├── 属性
│   ├── mc_version: str          # 当前 Minecraft 版本
│   ├── mods_dir: Path           # Mod 存储目录
│   ├── master_app: App          # 主窗口引用
│   ├── search_entry: CTkEntry   # 搜索输入框
│   └── results_frame: CTkScrollableFrame
├── 方法
│   ├── __init__(master, mc_version, mods_dir)
│   ├── search_mods()            # 触发搜索
│   ├── _search_thread(query)    # 搜索线程
│   ├── display_results(results) # 显示搜索结果
│   ├── download_mod(mod_data, button)
│   └── _download_thread(mod_data, button) # 下载线程
```

#### Modrinth API 调用

| 操作 | API 端点 | 参数 |
|-----|---------|------|
| 搜索 Mod | `GET /search` | `query`, `facets` |
| 获取版本 | `GET /project/{id}/version` | `game_versions`, `loaders` |

#### 下载流程

```
search_mods()
    │
    ▼
_search_thread() → Modrinth API 搜索
    │
    ▼
display_results() → 显示结果卡片
    │
    ▼
用户点击下载 → download_mod()
    │
    ▼
_download_thread()
    ├── 获取兼容版本文件
    ├── 流式下载文件
    └── 保存到 mods 目录
```

---

### App 主应用类

**位置**: 第 242-753 行

**职责**: 应用程序主入口，整合所有功能模块，管理 UI 和业务逻辑。

#### 类结构概览

```
App (继承 CTk)
├── 属性
│   ├── config_manager: ConfigManager
│   ├── install_window: VersionInstallWindow
│   ├── log_window: LogWindow
│   ├── mod_market_window: ModMarketWindow
│   └── is_task_running: bool
│
├── UI 创建方法
│   ├── create_ui()              # 创建主界面
│   ├── create_account_tab()     # 账户管理标签页
│   └── create_settings_tab()    # 设置标签页
│
├── 生命周期方法
│   ├── initialize()             # 初始化加载
│   └── on_closing()             # 关闭处理
│
├── 状态管理方法
│   ├── update_status(text)      # 更新状态文本
│   ├── update_progress(progress)# 更新进度条
│   └── set_task_running(bool)   # 设置任务状态
│
├── 版本管理方法
│   ├── refresh_version_list()   # 刷新版本列表
│   ├── install_version()        # 安装版本
│   └── install_mod_loader()     # 安装 Mod 加载器
│
├── 游戏启动方法
│   ├── start_launch_process()   # 启动流程入口
│   └── _launch_thread()         # 启动线程
│
├── 账户管理方法
│   ├── add_account()            # 添加账户
│   ├── remove_account()         # 删除账户
│   ├── switch_account()         # 切换账户
│   └── update_account_list()    # 更新账户列表
│
└── 设置管理方法
    ├── load_settings()          # 加载设置
    ├── save_settings()          # 保存设置
    └── select_java_path()       # 选择 Java 路径
```

#### UI 布局结构

```
┌────────────────────────────────────────────────────────────┐
│  App Window (950x650)                                      │
│  ┌──────────────┬───────────────────────────────────────┐  │
│  │   Sidebar    │            Main Frame                 │  │
│  │   (300px)    │                                        │  │
│  │  ┌────────┐  │  ┌──────────────────────────────────┐ │  │
│  │  │ 标题   │  │  │ Version Frame (版本选择)         │ │  │
│  │  └────────┘  │  └──────────────────────────────────┘ │  │
│  │  ┌────────┐  │  ┌──────────────────────────────────┐ │  │
│  │  │账户菜单│  │  │ Installer Frame (安装按钮)       │ │  │
│  │  └────────┘  │  └──────────────────────────────────┘ │  │
│  │  ┌────────┐  │  ┌──────────────────────────────────┐ │  │
│  │  │ Tabview│  │  │ Folder Frame (目录按钮)          │ │  │
│  │  │账户管理│  │  └──────────────────────────────────┘ │  │
│  │  │  设置  │  │  ┌──────────────────────────────────┐ │  │
│  │  └────────┘  │  │ Status Label (状态)              │ │  │
│  │              │  └──────────────────────────────────┘ │  │
│  │              │  ┌──────────────────────────────────┐ │  │
│  │              │  │ Progress Bar (进度)              │ │  │
│  │              │  └──────────────────────────────────┘ │  │
│  │              │  ┌──────────────────────────────────┐ │  │
│  │              │  │ Launch Button (启动游戏)         │ │  │
│  │              │  └──────────────────────────────────┘ │  │
│  └──────────────┴───────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────┘
```

#### 核心方法详解

##### `run_task_in_thread(task_func, task_name, *args)`

**职责**: 统一的后台任务执行入口，处理任务状态管理。

```python
def run_task_in_thread(self, task_func, task_name, *args):
    is_core_task = task_name != "下载Mod"
    if self.is_task_running and is_core_task:
        messagebox.showwarning("提示", "已有另一个核心任务正在运行，请稍后再试。")
        return
    
    if is_core_task:
        self.set_task_running(True, task_name)
    
    thread = threading.Thread(target=self._task_wrapper, args=(...), daemon=True)
    thread.start()
```

**设计要点**:
- 区分核心任务和辅助任务 (Mod 下载)
- 核心任务互斥，防止并发冲突
- 使用守护线程，程序退出时自动结束

##### `_install_loader_thread(loader_type, mc_version)`

**职责**: 安装 Forge/Fabric Mod 加载器，包含复杂的版本适配逻辑。

**Forge 安装策略**:

```
检测 MC 版本
    │
    ├── >= 1.20.2 → 使用 NeoForged Maven API
    │                  https://maven.neoforged.net/...
    │
    └── < 1.20.2  → 使用传统 Forge API
                      https://files.minecraftforge.net/...
    │
    ▼
解析版本列表 → 选择最新稳定版
    │
    ▼
调用 minecraft_launcher_lib.forge.install_forge_version()
```

##### `_launch_thread()`

**职责**: 构建启动参数并启动游戏进程。

```python
options = {
    "username": account["username"],
    "uuid": account["uuid"],
    "token": "0",  # 离线模式
    "jvmArguments": [f"-Xmx{config['memory_mb']}M"] + jvm_args,
    "gameDirectory": str(game_directory),
}

command = minecraft_launcher_lib.command.get_minecraft_command(
    version_id, str(MINECRAFT_DIR), options
)

process = subprocess.Popen(command, stdout=subprocess.PIPE, ...)
```

---

## 数据流与交互关系

### 启动流程

```
程序启动
    │
    ▼
App.__init__()
    ├── 创建 ConfigManager
    ├── 构建 UI
    └── 注册 after(100, initialize)
    │
    ▼
initialize()
    ├── load_settings()      # 加载用户设置
    ├── update_account_list() # 刷新账户列表
    └── refresh_version_list() # 扫描已安装版本
    │
    ▼
主循环等待用户操作
```

### 版本安装流程

```
用户点击"安装新版本"
    │
    ▼
open_install_window()
    │
    ▼
VersionInstallWindow 弹出
    │
    ├── load_versions() [后台线程] 获取版本列表
    │
    ▼
用户选择版本 → on_install()
    │
    ▼
install_version(version_id)
    │
    ▼
_install_version_thread() [后台线程]
    ├── 调用 minecraft_launcher_lib.install.install_minecraft_version()
    ├── 回调更新进度和状态
    └── 刷新版本列表
```

### 游戏启动流程

```
用户点击"启动游戏"
    │
    ▼
start_launch_process()
    │
    ▼
_launch_thread() [后台线程]
    │
    ├── 验证账户
    ├── 构建启动选项
    │   ├── username, uuid, token
    │   ├── JVM 参数 (-Xmx, 自定义参数)
    │   └── 游戏目录
    │
    ├── 获取启动命令
    │
    ├── 启动子进程
    │
    ├── 显示日志窗口
    │
    └── 启动日志读取线程
        │
        ▼
    _log_reader_thread()
        ├── 循环读取 stdout
        ├── 发送到 LogWindow
        └── 进程结束时更新状态
```

---

## 关键函数索引

### 按功能分类

#### 配置管理

| 函数 | 位置 | 说明 |
|-----|------|------|
| `ConfigManager.__init__` | L25-35 | 初始化配置管理器 |
| `ConfigManager.load` | L44-58 | 加载配置文件 |
| `ConfigManager.save` | L60-63 | 保存配置文件 |

#### 版本管理

| 函数 | 位置 | 说明 |
|-----|------|------|
| `refresh_version_list` | L450-470 | 刷新已安装版本列表 |
| `install_version` | L441-448 | 安装指定版本 |
| `install_mod_loader` | L520-610 | 安装 Forge/Fabric |

#### 游戏启动

| 函数 | 位置 | 说明 |
|-----|------|------|
| `start_launch_process` | L472-473 | 启动入口 |
| `_launch_thread` | L475-502 | 启动线程实现 |
| `_log_reader_thread` | L510-518 | 日志读取线程 |

#### 账户管理

| 函数 | 位置 | 说明 |
|-----|------|------|
| `add_account` | L709-723 | 添加新账户 |
| `remove_account` | L725-746 | 删除账户 |
| `switch_account` | L700-707 | 切换当前账户 |
| `get_current_account` | L669-672 | 获取当前选中账户 |

#### UI 更新

| 函数 | 位置 | 说明 |
|-----|------|------|
| `update_status` | L350-351 | 更新状态文本 |
| `update_progress` | L353-354 | 更新进度条 |
| `set_task_running` | L364-374 | 设置任务运行状态 |

---

## 配置文件结构

### config.json

**位置**: `~/.python_mc_pro_launcher/config.json`

```json
{
    "accounts": [
        {
            "username": "Player1",
            "uuid": "550e8400-e29b-41d4-a716-446655440000"
        },
        {
            "username": "Player2",
            "uuid": "6ba7b810-9dad-11d1-80b4-00c04fd430c8"
        }
    ],
    "selected_account_uuid": "550e8400-e29b-41d4-a716-446655440000",
    "java_path": "C:\\Program Files\\Java\\jdk-17\\bin\\java.exe",
    "memory_mb": 4096,
    "jvm_args": "-XX:+UseG1GC -XX:+ParallelRefProcEnabled"
}
```

### 字段说明

| 字段 | 类型 | 说明 |
|-----|------|------|
| `accounts` | `Array` | 账户列表 |
| `accounts[].username` | `string` | 玩家显示名称 |
| `accounts[].uuid` | `string` | 唯一标识符 (自动生成) |
| `selected_account_uuid` | `string` | 当前选中账户的 UUID |
| `java_path` | `string` | Java 可执行文件路径 (空则自动检测) |
| `memory_mb` | `int` | 最大内存分配 (MB) |
| `jvm_args` | `string` | 额外 JVM 参数 |

---

## 项目运行方式

### 开发环境运行

```bash
# 1. 安装依赖
pip install customtkinter minecraft-launcher-lib requests psutil packaging

# 2. 运行程序
python start_launcher.py
```

### 打包发布

项目使用 PyInstaller 打包为 Windows 可执行文件：

```bash
pyinstaller --onefile --windowed --name "Python MC Pro Launcher" start_launcher.py
```

### Windows 安装程序

`安装程序.bat` 脚本负责：
1. 检查 Python 环境
2. 安装必要依赖
3. 解压程序文件
4. 创建桌面快捷方式

---

## 扩展开发指南

### 添加新的 Mod 加载器支持

在 `install_mod_loader()` 方法中添加新的分支：

```python
def install_mod_loader(self, loader_type):
    # ... 现有代码 ...
    
    elif loader_type == "neoforge":
        # NeoForge 安装逻辑
        pass
    elif loader_type == "quilt":
        # Quilt 安装逻辑
        pass
```

### 添加新的设置项

1. 在 `ConfigManager.default_config` 中添加默认值
2. 在 `create_settings_tab()` 中添加 UI 控件
3. 在 `load_settings()` 和 `save_settings()` 中处理读写

### 添加新的窗口

参考现有窗口类的设计模式：

```python
class NewFeatureWindow(customtkinter.CTkToplevel):
    def __init__(self, master, *args):
        super().__init__(master)
        self.title("新功能窗口")
        self.transient(master)
        self.grab_set()
        # ... 构建 UI ...
```

### 线程安全注意事项

- 所有 UI 更新必须通过 `self.after(0, callback)` 在主线程执行
- 长时间运行的任务应放在后台线程
- 使用 `is_task_running` 标志防止任务冲突

---

## 附录

### 目录结构详解

```
~/.python_mc_pro_launcher/
├── config.json              # 启动器配置
├── versions/                # 游戏版本目录
│   ├── 1.20.4/             # 原版版本
│   │   ├── 1.20.4.jar
│   │   ├── 1.20.4.json
│   │   └── mods/           # 该版本的 Mod 目录
│   ├── fabric-loader-0.15.7-1.20.4/  # Fabric 版本
│   └── 1.20.4-47.2.0/      # Forge 版本
├── libraries/               # 共享库文件
├── assets/                  # 游戏资源
└── launcher_profiles.json   # 启动器配置 (由库生成)
```

### API 参考

- [minecraft-launcher-lib 文档](https://github.com/Minecraft-Technik-Wiki/minecraft-launcher-lib)
- [CustomTkinter 文档](https://github.com/TomSchimansky/CustomTkinter)
- [Modrinth API 文档](https://docs.modrinth.com/api/)

---

*文档版本: 1.0*
*最后更新: 2024*
*适用于: Python MC Pro Launcher v8 (Ecosystem)*
