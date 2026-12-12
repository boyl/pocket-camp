[![Downloads](https://img.shields.io/github/downloads/boyl/pocket-camp/total?label=Downloads&color=blue)](https://github.com/boyl/pocket-camp/releases) [![Stars](https://img.shields.io/github/stars/boyl/pocket-camp?label=Stars)](https://github.com/boyl/pocket-camp/stargazers) [![Latest Release](https://img.shields.io/github/v/release/boyl/pocket-camp?label=Release)](https://github.com/boyl/pocket-camp/releases/latest) [![License](https://img.shields.io/github/license/boyl/pocket-camp?label=License)](https://github.com/boyl/pocket-camp/blob/HEAD/LICENSE)

# Pocket Camp · 随身营地

**1.0.1 · Monster Hunter Rise / Sunbreak · Steam PC**

在任务地图按 **F10** 或短按 **L3** 打开原生帐篷，无需先回营地。进入「道具箱 → 猎人个人组合」即可切换武器和整套配装。也可以整理道具、用餐和管理随从，退出后留在原地。

**1.0.1 更新**　F10 打开后可以用鼠标选择和点击。修复了用手柄确认猎人个人组合时可能发生的闪退，以及鼠标点击「离开」后误触发攻击的问题。快速退出后可再次打开菜单。

[English](#english) · [Nexus Mods](https://www.nexusmods.com/monsterhunterrise/mods/4088) · [GitHub Releases](https://github.com/boyl/pocket-camp/releases/latest)

## 安装与升级

1. 退出游戏。在 Steam 库右键游戏，选择「管理 → 浏览本地文件」，找到 `MonsterHunterRise.exe`。
2. 需要 [REFramework](https://github.com/praydog/REFramework/releases)。已有可用版本可继续使用。首次安装请下载 **MHRISE.zip**，将其中的 `dinput8.dll` 放在游戏可执行文件旁。[官方脚本安装说明](https://cursey.github.io/reframework-book/#loading-a-script)
3. 解压 **Pocket-Camp-1.0.1.zip**，将其中的 `reframework` 文件夹合并到游戏根目录。从 1.0.0 或测试版升级时只需覆盖 `reframework/autorun/PocketCamp.lua`，没有设置需要迁移。
4. 启动游戏，进入任务后自动生效。包内的 README、CHANGELOG 和 SHA256SUMS 仅供阅读和校验。

```text
MonsterHunterRise/
├── MonsterHunterRise.exe          游戏原有文件 / Game
├── dinput8.dll                    REFramework
└── reframework/
    ├── autorun/PocketCamp.lua     本 Mod 唯一脚本 / Mod script
    └── data/PocketCamp/status.json  自动生成 / Generated on use
```

## 操作与限制

- 使用前关闭其他菜单和 REFramework 面板。**F10** 打开后可以移动鼠标、左键选择、右键逐层返回，也可以点「离开」。
- **L3** 是按下左摇杆并在 0.4 秒内松开。长按和 L3 + R3 不触发。请等角色恢复控制后再打开。使用相同按键的其他 Mod 或自定义键位可能冲突。
- 快捷键仅在任务中可用。手柄打开期间野外道具栏暂停刷新，退出后恢复。若无法确认道具栏保护已生效，L3 将暂时不可用。可在 REFramework 的 Pocket Camp 面板或上方状态文件查看原因。
- 关闭帐篷后再退出游戏或重载脚本。本机测试时从窗口直接关闭游戏偶有图形模块异常，建议先保存，再使用游戏内退出选项。
- 实测为 Steam PC 16.0.2.0、REFramework 构建 `654bac56`。本次复测了单人任务中交替使用手柄和键鼠换装。联机、战斗换装、用餐和随从管理沿用 1.0.0 的验证记录，未在本次更新中逐项复测。特殊任务、竞技场和其他框架构建可能有差异。

## 卸载

退出游戏后删除 `reframework/autorun/PocketCamp.lua`。可选删除 `reframework/data/PocketCamp/` 中的状态记录。保留共享框架和其他 Mod。游戏通过原生菜单保存的配装不受卸载影响。

## English

Press **F10** or tap **L3** during a quest to open the native tent menu at your current location. No prior tent visit is required. Use **Item Box → Hunter Loadout** to change weapons and full sets, or use the tent to manage items, eat and manage buddies.

**What's new in 1.0.1** — F10 now supports mouse selection and clicks. This update fixes a crash when confirming a Hunter Loadout with a controller and prevents a click on Leave from triggering an attack. You can reopen the tent after a quick exit.

### Install, update and remove

1. Exit the game. In Steam, right-click the game and choose **Manage → Browse local files**.
2. Install [REFramework](https://github.com/praydog/REFramework/releases) if needed. Download **MHRISE.zip** and place `dinput8.dll` beside `MonsterHunterRise.exe`. You can keep a working installation. [Script installation guide](https://cursey.github.io/reframework-book/#loading-a-script)
3. Extract **Pocket-Camp-1.0.1.zip** and merge its `reframework` folder into the game directory shown above. To update, replace only `reframework/autorun/PocketCamp.lua`. No settings need to be migrated. The script loads automatically on launch.
4. To uninstall, exit the game and delete `reframework/autorun/PocketCamp.lua`. You may also remove the generated `reframework/data/PocketCamp/` folder. Keep REFramework and other mods.

### Controls and compatibility

- Close other menus and the REFramework overlay first. Press **F10**, left-click to select and right-click to go back, or click **Leave**. On a controller, press and release the left stick **L3** in under 0.4 seconds. Holding L3 or pressing L3 + R3 will not trigger the shortcut. Avoid conflicting bindings.
- The field item bar pauses while the L3 tent is open. It resumes on exit. If the item bar hook is unavailable, L3 stays disabled. Check the Pocket Camp panel or `reframework/data/PocketCamp/status.json`. Wait for control to return before reopening.
- Close the tent before reloading scripts or quitting. A graphics runtime error occurred on the test PC when closing the game window directly. Save and quit through the in-game menu.
- Tested on Steam PC 16.0.2.0 with REFramework build `654bac56`. This update was tested with both input methods in a single-player quest. Multiplayer, mid-combat changes, meals and buddy management were tested on 1.0.0 only. Special quests, arenas and other framework builds may behave differently.

### CampShortcutProbe

早期研究版用户请先移走以下旧入口。If upgrading from the original prototype, remove these old entries before installing.

```text
reframework/autorun/CampShortcutProbe.lua
reframework/autorun/CampShortcutProbe/
lua/CampShortcutProbe/
```

## 开发与构建

源码使用 MIT License，详见 LICENSE。运行依赖仅为 REFramework；Python 仅用于开发。

- `release-src/`：正式版模块；`build_release.py` 生成独立脚本。
- `reframework/`：保留的研究基线，供历史回归断言使用，不进入安装包。
- `tests/`：Python + lupa（Lua 5.4）测试。安装开发依赖：`python -m pip install lupa==2.8`。
- 构建：`python build_release.py`；验证：`python tests/test_release.py`。
- 打包：`python package_release.py`，制品位于 `dist/`。
- [验证记录](docs/verification.md) 区分实机结果和离线模拟。
