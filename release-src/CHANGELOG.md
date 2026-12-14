# 更新记录 / Changelog

## 1.1.0 · 2026-12-14

- 在 REFramework 的 Pocket Camp 面板中分别设置键鼠和手柄快捷键。支持单键、最多四键组合和单独停用。默认仍为 F10 和短按 L3。
- 可选择按下、短按或长按触发。短按和长按时限为 0.1 至 3.0 秒，步长 0.1 秒。
- 新增简体中文和英文切换。恢复默认按键时保留语言。升级时合并整个 reframework 文件夹，包含中文字体和许可。

- Set separate keyboard/mouse and controller shortcuts in the Pocket Camp panel. Bind up to four keys together or disable either shortcut. F10 and a quick tap of L3 remain the defaults.
- Choose Press, Tap or Hold. Adjust the Tap or Hold threshold from 0.1 to 3.0 seconds in 0.1-second steps.
- Switch between English and Simplified Chinese. Resetting bindings keeps your language. Merge the entire reframework folder when updating, including the font and license.

## 1.0.1 · 2026-12-12

- F10 打开帐篷后可显示光标，用鼠标点击并右键返回。
- 修复短按 L3 打开后，在「道具箱 → 猎人个人组合」确认换装时可能发生的闪退。
- 修复点击「离开」后误触发攻击，以及快速退出后无法再次打开菜单的问题。
- 升级时退出游戏，覆盖 `reframework/autorun/PocketCamp.lua`。快捷键不变。

- F10 now shows the cursor and supports mouse clicks and right-click navigation.
- Fixed a crash when confirming a Hunter Loadout after opening the tent with L3.
- Fixed an unintended attack after clicking Leave and a lockout after quickly closing the tent.
- Exit the game and replace `reframework/autorun/PocketCamp.lua` to update. Shortcuts are unchanged.

## 1.0.0 · 2026-11-15

- 首个独立安装包：`reframework/autorun/PocketCamp.lua`。
- 在任务地图通过短按 L3 或 F10 打开原生帐篷菜单。
- 可切换实际武器与整套配装，并使用原生道具、用餐和随从菜单。
- 每次打开绑定当前任务，不再要求先进入帐篷初始化。
- 原生菜单关闭后，按需完成当前玩家的帐篷动作收尾，解决换武器后坐姿残留。
- 移除研究版外部模块、原生观察钩子和周期性日志导出；只保留简短状态记录。

升级前研究版用户请先按 README 移走 CampShortcutProbe 旧入口。
