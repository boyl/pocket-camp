[![Downloads](https://img.shields.io/github/downloads/boyl/pocket-camp/total?label=Downloads&color=blue)](https://github.com/boyl/pocket-camp/releases) [![Stars](https://img.shields.io/github/stars/boyl/pocket-camp?label=Stars)](https://github.com/boyl/pocket-camp/stargazers) [![Latest Release](https://img.shields.io/github/v/release/boyl/pocket-camp?label=Release)](https://github.com/boyl/pocket-camp/releases/latest) [![License](https://img.shields.io/github/license/boyl/pocket-camp?label=License)](https://github.com/boyl/pocket-camp/blob/HEAD/LICENSE)

# Pocket Camp · 随身营地

**1.1.0 · Monster Hunter Rise / Sunbreak · Steam PC**

在任务地图默认按 **F10** 或短按 **L3** 打开原生帐篷，无需先回营地。进入「道具箱 → 猎人个人组合」即可切换武器和整套配装。也可以整理道具、用餐和管理随从，退出后留在原地。

**1.1.0 双语版**　点击面板中的「简体中文」或「English」切换语言。键鼠与手柄可以分别改键、录制组合键、设置长按时间或单独停用。沿用 1.0.1 的键鼠和手柄开帐篷流程。

[English](#english) · [Nexus Mods](https://www.nexusmods.com/monsterhunterrise/mods/4088) · [GitHub Releases](https://github.com/boyl/pocket-camp/releases/latest)

## 安装与升级

1. 退出游戏。在 Steam 库右键游戏，选择「管理 → 浏览本地文件」，找到 `MonsterHunterRise.exe`。
2. 需要 [REFramework](https://github.com/praydog/REFramework/releases)。已有可用版本可继续使用。首次安装请下载 **MHRISE.zip**，将其中的 `dinput8.dll` 放在游戏可执行文件旁。[官方脚本安装说明](https://cursey.github.io/reframework-book/#loading-a-script)
3. 解压 **Pocket-Camp-1.1.0.zip**，将其中的 `reframework` 文件夹合并到游戏根目录。从旧版升级也要复制 `fonts` 目录。只有一个运行脚本，中文需要包内的专用字体。
4. 启动游戏，进入任务后自动生效。包内的 README、CHANGELOG 和 SHA256SUMS 仅供阅读和校验。

```text
MonsterHunterRise/
├── MonsterHunterRise.exe          游戏原有文件 / Game
├── dinput8.dll                    REFramework
└── reframework/
    ├── autorun/PocketCamp.lua     本 Mod 唯一脚本 / Mod script
    ├── fonts/
    │   ├── PocketCamp-SC.otf     中文字体子集 / Chinese font subset
    │   └── PocketCamp-OFL.txt    字体许可 / Font license
    └── data/PocketCamp/
        ├── hotkeys.json          修改后自动保存 / Settings
        └── status.json           运行状态 / Status
```

## 设置快捷键

1. 按 Insert 打开 REFramework，展开 **Script Generated UI → Pocket Camp**。首次默认使用英文，点击 **简体中文** 即可切换。若没有切换按钮，请检查包内字体是否已复制到 `reframework/fonts/`，然后重启游戏。
2. 在「键盘与鼠标」或「手柄」下点击「重新绑定」（Rebind）。先松开按键，再同时按住 1 至 4 个键，全部松开后保存。键鼠和手柄分开录制。按 Esc、点「取消」、收起面板或等待 10 秒可取消。
3. 在「触发」（Trigger）中选择 **Press**（按齐立即触发）、**Tap**（未到时限时松开任意一个键触发）或 **Hold**（持续按齐，达到时限自动触发）。「时长」（Duration）可设 0.1 至 3.0 秒，步长 0.1 秒。计时从最后一个键按下开始。每次只触发一次，全部松开才能再次使用。
4. 取消设备旁的勾选可单独停用。「恢复默认按键」（Restore defaults）保留语言选择，恢复 F10 按下、L3 在 0.4 秒内松开的默认操作。默认单独 L3 排除 L3 + R3。显示「已保存」（Saved）后关闭框架面板。
5. 保存失败可点「重新保存」（Retry save）。配置损坏时使用默认值并提示，原文件不会自动被覆盖。可修正文件后重载，或主动恢复默认值。

例如，想把手柄改成 LB + L3 长按 0.8 秒，点「手柄」下的「重新绑定」，按住 LB 再按下左摇杆，松开两个键，选择「长按触发」并把时长调成 0.8 秒。

## 操作与限制

- 支持常用键盘按键和鼠标左、右、中键。Esc、Insert、侧键和滚轮不参与录制。手柄只显示游戏可识别的按钮。Mod 不拦截原按键，尽量避开游戏菜单、确认、攻击及其他 Mod 已占用的组合。
- 先关闭其他菜单和框架面板，再使用快捷键。键鼠入口可用鼠标左键选择、右键逐层返回或点击「离开」。手柄入口沿用道具栏保护，退出后恢复。若保护未就绪，手柄入口暂不可用。等角色恢复控制后再打开。
- 重载脚本或退出游戏前先离开帐篷。测试机直接关窗时出现过图形运行库异常，建议保存后从游戏菜单退出。
- 在 Steam PC 16.0.2.0、REFramework 构建 `654bac56` 上实测了中英文切换、鼠标改键、禁用与重新启用、手柄 LB + L3 组合长按、猎人个人组合换装和右键退出。联机和特殊任务需要另外验证。

## 卸载

退出游戏后删除 `reframework/autorun/PocketCamp.lua` 及本包的 `PocketCamp-SC.otf` 和 `PocketCamp-OFL.txt`。可选删除 `reframework/data/PocketCamp/` 中的快捷键配置和状态记录。保留共享框架和其他 Mod。游戏通过原生菜单保存的配装不受卸载影响。

## English

By default, press **F10** or tap **L3** during a quest to open the native tent menu at your current location. No prior tent visit is required. Use **Item Box → Hunter Loadout** to change weapons and full sets, or use the tent to manage items, eat and manage buddies.

**Version 1.1.0** adds separate keyboard/mouse and controller bindings, chords and hold times. The defaults are unchanged.

### Install, update and remove

1. Exit the game. In Steam, right-click the game and choose **Manage → Browse local files**.
2. Install [REFramework](https://github.com/praydog/REFramework/releases) if needed. Download **MHRISE.zip** and place `dinput8.dll` beside `MonsterHunterRise.exe`. You can keep a working installation. [Script installation guide](https://cursey.github.io/reframework-book/#loading-a-script)
3. Extract **Pocket-Camp-1.1.0.zip** and merge its `reframework` folder into the game directory shown above. Include the fonts folder when updating. Existing bindings are kept. The script loads automatically on launch.
4. To uninstall, exit the game and delete `reframework/autorun/PocketCamp.lua`. Remove the two PocketCamp files from `reframework/fonts/`. You may also remove the generated `reframework/data/PocketCamp/` folder. Keep REFramework and other mods.

### Shortcuts

1. Open REFramework (Insert by default) and expand **Script Generated UI → Pocket Camp**. Click **简体中文** for Chinese or **English** to switch back. Your language choice is saved independently of the shortcut defaults.
2. Click **Rebind** under **Keyboard / Mouse** or **Controller**. Release all buttons first. Hold one to four keys together, then release them to save. Esc, Cancel, closing the panel or a 10-second timeout cancels recording.
3. Choose **Press** to trigger immediately, **Tap** to trigger when a key is released before the limit, or **Hold** to trigger when the timer expires. **Duration** ranges from 0.1 to 3.0 seconds in 0.1-second steps. Timing starts when the last key goes down. Release all keys to rearm.
4. Uncheck a device to disable its shortcut. **Restore defaults** restores F10 on press and L3 on release in under 0.4 seconds. The default L3 binding ignores L3 + R3. Wait for **Saved** and close the overlay.
5. Settings are stored in `reframework/data/PocketCamp/hotkeys.json`. Use **Retry save** if saving fails. Invalid settings fall back to defaults with a warning. Repair the file and reload, or choose Restore defaults to overwrite it.

### Controls and compatibility

- Common keyboard keys and left, right and middle mouse buttons are supported. Esc and Insert are reserved. Mouse wheel and side buttons are excluded. Controller buttons depend on the game. Avoid conflicting bindings. Pocket Camp does not suppress regular button actions.
- Close other menus first. Use the keyboard shortcut for mouse support. Left-click to select and right-click to go back, or click **Leave**. Controller shortcuts pause the field item bar until exit and stay unavailable if its protection is missing.
- Wait for control to return before reopening. Close the tent before reloading scripts. Closing the game window directly caused a graphics runtime error on the test PC. Save and quit through the in-game menu.
- Language switching, mouse bindings, disabling and re-enabling a shortcut, holding LB + L3 on a controller, Hunter Loadout changes and right-click exit were tested on Steam PC 16.0.2.0 with REFramework build `654bac56`. Multiplayer and special quests require separate testing.

### 字体许可 / Font license

Pocket Camp SC 是 Noto Sans SC Regular 的改名子集，按 SIL Open Font License 1.1 分发。Pocket Camp SC is a renamed subset of Noto Sans SC Regular, distributed under the SIL Open Font License 1.1. See `reframework/fonts/PocketCamp-OFL.txt`.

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
