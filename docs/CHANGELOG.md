# 开发记录（CHANGELOG）

按日期倒序记录对玩法 / 表现有影响的改动，重点是**为什么这么改**、**改动落在哪些文件**，以及
**踩过的坑**。调表现或接着扩功能时先看这里，比翻 commit 快。

---

## 2026-12-26（二十四）删除开发者模式（编辑器与导出包一致），重新导出正式版

**反馈**：「先删除开发者模式然后导出文件」。

**背景**：（十九）把「跳波测试 / 地图切换 F1 / 上帝模式 F2（含补选遗物链路）」找回并用 `GameUI.dev_enabled()` 门控，只在编辑器运行时启用。本次把这套开发者模式整块删除（连同 `dev_enabled()` 门控本身），编辑器运行版本与导出包行为完全一致。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameUI.gd` | 删除 `static var _dev_cache` 与 `static func dev_enabled()`；删除变量 `btn_debug / debug_root / debug_spin`、`btn_god / god_root / god_kinds / god_idx / god_count / god_hp / god_type_list / god_type_btns / god_count_btns / god_hp_btns / god_crystal_btn / _god_count_idx / _god_hp_idx`、`btn_map / map_root / map_list / _was_paused_before_map` 与常量 `GOD_COLUMNS / GOD_COUNTS / GOD_HPS / GOD_PICK_COLOR / GOD_IDLE_COLOR`；`_build()` 去掉两处 `if dev_enabled(): ...`（不再构建跳波测试 / 上帝模式 / 地图切换按钮与面板）；整段删除 `_build_debug()`、`_build_god()`、`_fit_god_panel()`、`_god_is_boss()`、`_god_option_row()`、`_on_god_*`、`toggle_god()`、`god_visible()`、`god_kind()`、`_refresh_god_ui()`、`_god_select()`、`_build_map_switch()`、`_refresh_map_list()`、`toggle_map_switch()`、`_close_map_switch()`、`map_switch_visible()`、`_on_map_pressed()`、`_on_map_pick()`、`_on_debug_*`；`refresh()` 生命行恢复为 `"生命  %d"`；`_update_boss_bar()` 恢复 `if boss == null:`；`_popup_blocked()` 去掉 `map_root`；`_on_restart() / _on_restart_map()` 去掉 `GameState.pending_relic_picks = 0` | 右上角按钮列只保留全屏 / 暂停 / 倍速 / 图鉴（槽位 0~3）；保留（十八）的 `first_map_id()` / 结算重开回第一关 / 暂停重开当前图 |
| `scripts/Main.gd` | 删除 `_backfill_picks_left / _backfill_total` 与 `_ready()` 补选入口、`choose_card()` 补选递减段、`_offer_backfill_card()`、`_expected_relics_before()`、`_owned_relic_count()`、`go_to_map()` 的 `pending_relic_picks` 计算；`_unhandled_input` 删除 ESC 关闭地图切换 / 上帝面板分支与 `KEY_F1` / `KEY_F2`；`_on_left_press()` 删除上帝模式左键刷怪分支；整段删除 `debug_jump_wave / debug_set_wave / _debug_prepare / debug_clear_enemies / _debug_clear_units / debug_spawn_at` | 补选遗物只服务于地图切换器，随切换器一起清理；`--soak` 压测保持原样（`GameState.soak_invincible` + `set_wave(19)` + `start_wave(true)`） |
| `scripts/GameState.gd` | 删除 `crystal_invincible` 与 `pending_relic_picks`；`reset()` 只清 `soak_invincible`；`lose_life()` 只判断 `if soak_invincible: return` | 去掉上帝模式依赖，压测不扣血能力保留；存档逻辑（`save_path / _resolve_save_path / _write_cfg`，编辑器工程根目录 / 导出包 exe 同目录）不变 |
| `README.md` | 操作表删除「开发者工具（仅编辑器运行版本）」一行；多地图小节开发说明改为「游戏内不提供地图切换 / 跳波 / 上帝模式等开发者工具（编辑器运行版本与导出包一致）」 | 文档与当前行为一致 |

**验证**

- `smoke_test.tscn` → `SMOKE RESULT = PASS`；`GameUI.gd / Main.gd / GameState.gd` Lint 无诊断；全仓 grep `dev_enabled / _dev_cache / crystal_invincible / pending_relic_picks / debug_jump_wave / debug_spawn_at / toggle_god / toggle_map_switch / --no-dev` 无残留引用。
- 已重新导出 `build/LastCrystal.exe` 并覆盖 `F:/Last Crystal/LastCrystal.exe`；导出版 `--headless --quit` 自检通过，自检产生的 `perf.log` 已清理。本次导出包含：熔心之主眩晕 7 秒（（二十三））、火翼蝠魔 hp 70 / speed 1.55（（二十））、存档写在 exe 同目录（（二十二））。

---

## 2026-12-26（二十三）编辑器版本：熔心之主眩晕时间改回 7 秒；存档改到工程根目录 `save.cfg`

**反馈**：「把编辑器里的第三张boss的眩晕时间改回来吧，然后编辑器版本的存档也改成放在同一目录下」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `data/EnemyData.gd` `LAVA_BOSS_STUN_TIME` | 5.0 → **7.0**（恢复（二十一）之前的值） | 编辑器运行版本熔心之主的水晶能量爆发眩晕窗口回到 7 秒；`BossSkillDemo.gd` 示意图与 `GameUI` 首领介绍页都读常量，自动显示 7 秒 |
| `scripts/GameState.gd` `_resolve_save_path()` | 编辑器运行版本不再写 `user://save.cfg`，改为工程根目录 `ProjectSettings.globalize_path("res://")/save.cfg`（即 `f:/godot111/merge_maze_td/save.cfg`，与 `project.godot` 同级）；导出包不变（exe 同目录）；首次在新位置启动时把旧 `user://save.cfg` 按字节整份复制过去；目录不可写仍由 `_write_cfg()` 回退 `user://save.cfg` | 编辑器运行 / 导出包都把存档放在「游戏同目录」；旧存档自动迁移，进度不丢 |
| `.gitignore` | 新增忽略 `save.cfg` | 编辑器版本存档现在位于工程根目录，个人进度不入库 |
| `README.md` | 存档行与排行榜条目改为：导出包 exe 同目录、编辑器运行工程根目录、不可写回退 `user://`、旧存档自动迁移 | 文档同步 |

**说明**：本次**没有重新导出**（用户只要求改编辑器版本）。`build/LastCrystal.exe` 仍是 17:32 导出的那一份（眩晕 5 秒）；`F:/Last Crystal/` 目录当前为空。之后要把导出版同步成 7 秒或重新分发时再重导即可。

**验证**

- 临时无头探针（已删除）：`editor=true`、`GameState.save_path=F:/godot111/merge_maze_td/save.cfg`、`project_save_exists=true size=651`、`has_saved_run=true`、`EnemyData.LAVA_BOSS_STUN_TIME=7.0`。
- 迁移校验：工程根目录 `save.cfg` 与迁移前 `user://save.cfg` 逐字节一致（`cmp` 通过，内容为最高 10 波 + 炎龙洞穴第 0 波）；`git status` 不再列出 `save.cfg`（已忽略）。
- `smoke_test.tscn` → `SMOKE RESULT = PASS`；`EnemyData.gd / GameState.gd / BossSkillDemo.gd` Lint 无诊断；编辑器二进制窗口模式可正常启动到标题页（8 秒后由测试超时关闭）。

---

## 2026-12-26（二十二）存档改到 exe 同目录（绿色便携），旧 `user://` 存档自动迁移

**反馈**：「存档的位置改成跟exe同一个目录下」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameState.gd` | 新增 `const SAVE_FILE := "save.cfg"` 与 `var save_path`；`_init()` 调 `_resolve_save_path()`：编辑器运行（`OS.has_feature("editor")`）→ `user://save.cfg`（见（二十三）已改为工程根目录 `save.cfg`），导出包 → `OS.get_executable_path().get_base_dir().path_join("save.cfg")`；新位置还没有存档而旧位置 `user://save.cfg` 有时，把旧文件按字节整份复制过去；`load_save()` / `read_run_save()` 改读 `save_path`；`_patch_save()` / `clear_run_save()` 改走新 `_write_cfg(cf)`，保存失败且当前不是回退路径时把 `save_path` 切回 `user://save.cfg` 再写一次 | 导出包的金币 / 最高波次 / 局内进度 / 放弃存档都写 exe 旁边的 `save.cfg`，整个文件夹拷到别的电脑或移动硬盘也能接着玩；旧版本存档自动搬过来，老进度不丢 |
| `README.md` | 操作表的存档行与「后续可做」的排行榜条目改为说明 exe 同目录 `save.cfg`（含编辑器运行 / 回退 / 迁移规则） | 文档同步 |

**踩坑 / 设计**

- 编辑器运行时不能用 `OS.get_executable_path()` 定目录（那是 Godot 编辑器自己的目录），所以按 `OS.has_feature("editor")` 分流：编辑器版本继续写 `user://save.cfg`，不往工程目录里丢一个 `save.cfg`；只有导出包才写到 exe 旁。
- 旧存档迁移只在新位置还没有 `save.cfg` 时做一次，复制而不是移动（旧文件留在原处当备份）；复制失败（目录不可写）时照旧用 `user://save.cfg`。
- 目录不可写（例如装进 `Program Files`）没有单独探测文件，而是等 `ConfigFile.save()` 返回非 `OK` 时整体退回 `user://save.cfg`，这次运行后续读写统一走回退路径。
- 导出包 `--headless --quit` 自检会在 exe 旁真的生成 `save.cfg` 与 `perf.log`：`perf.log` 已删；留在 `F:/Last Crystal/save.cfg` 的是从旧 `user://save.cfg` 迁移来的内容（`best_wave=10`、裂谷第 0 波）。

**验证**

- 编辑器运行（临时无头探针，已删除）：`editor=true path=user://save.cfg has_run=true`，编辑器版本位置不变。
- 导出包迁移测试：把 `user://save.cfg` 的 `best_wave` 临时改成 7 → 删掉 `F:/Last Crystal/save.cfg` → 运行 `F:/Last Crystal/LastCrystal.exe --headless --quit` → `F:/Last Crystal/save.cfg` 出现，`best_wave=7` 且 `[run]` 快照是启动时新写入的 `rift` 第 0 波（迁移 + 新位置写入都生效）；恢复原 `user://save.cfg` 后再删新存档重跑，`F:/Last Crystal/save.cfg` 内容为原存档（`best_wave=10`）。
- `smoke_test.tscn` → `SMOKE RESULT = PASS`；`GameState.gd` Lint 无诊断。
- **导出版本**：已重新导出 `build/LastCrystal.exe` 并覆盖 `F:/Last Crystal/LastCrystal.exe`（123,923,528 字节，17:29:49 / 17:29:50），导出版 `--headless --quit` 自检正常进入 `rift`。

---

## 2026-12-26（二十一）熔心之主眩晕时间缩短（7 秒 → 5 秒），首领机制示意图文案改为读取常量

**反馈**：「第三张 boss 的眩晕时间过长」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `data/EnemyData.gd` `LAVA_BOSS_STUN_TIME` | 7.0 → **5.0**（−29%） | 熔心之主水晶能量爆发后的眩晕显形窗口（可被所有塔无视射程攻击的时段）不再拖沓；眩晕期间小怪同晕、倒计时见首领顶部读数与战斗提示，能量仍为击杀 65 只充满 |
| `scripts/BossSkillDemo.gd` `_draw_lava_stun()` | 两处写死的「眩晕 8 秒 / 眩晕 8s」（旧数值遗留、与 7 秒已不符）改为 `"…%.0f 秒…" % float(EnemyData.LAVA_BOSS_STUN_TIME)` / `"眩晕 %.0fs"` | 介绍页动态示意图文案跟随常量，不再出现与实战不一致的秒数；`GameUI._boss_intro_data()` 的能量爆发说明本来就读常量，自动变成 5 秒 |

**影响面**：`_volcano_stun_timer` 只在 `Enemy._enter_lava_stun()` 取值（`EnemyData.LAVA_BOSS_STUN_TIME`），其余眩晕相关逻辑（小怪同晕、眩晕结束清异常并恢复无敌、`LAVA_BOSS_RESUME_DELAY` 缓冲）不变。`EnemyData.DATA[VOLCANO_BOSS].desc`、`MapDefs` 炎龙洞穴提示均未写死秒数，无需改动。

**验证**：`smoke_test.tscn` → `SMOKE RESULT = PASS`；`EnemyData.gd` / `BossSkillDemo.gd` Lint 无诊断；已重新导出 `build/LastCrystal.exe` 并覆盖 `F:/Last Crystal/LastCrystal.exe`（123,922,824 字节，导出版 `--headless --quit` 自检进入 `rift`、贴图加载正常，`perf.log` 已清理）。

---

## 2026-12-26（二十）火翼蝠魔再降血量与移速（hp 90 → 70，speed 1.75 → 1.55）

**反馈**：「这个血量还是有点高，速度还是得再降低一点点」（附敌人图鉴里的火翼蝠魔条目：`生命 90 · 速度 1.75 · 奖励 28`）。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `data/EnemyData.gd` `Kind.FIREBAT` | `hp` 90 → **70**（−22%）、`speed` 1.75 → **1.55**（−11%）；`reward` 28 与 `desc`「移动偏慢、血薄」不变 | 上一次（十二）已从 110 / 2.05 降到 90 / 1.75，用户试玩后仍觉得偏肉、偏快；火翼蝠魔从熔岩湖直线飞向基地、无视地形且第 4 波起就出现，再降一档后更好点掉。图鉴 / 情报文字直接读 `Enemy.DATA`，自动同步为 `生命 70 · 速度 1.55` |
| `scripts/Main.gd` 第 4 波破浆提示 | 「它飞得快、血薄」→「它移动偏慢、血薄」 | 与 `desc` 及当前速度口径一致 |

**验证**：`smoke_test.tscn` → `SMOKE RESULT = PASS`；`EnemyData.gd` / `Main.gd` Lint 无诊断；已重新导出 `build/LastCrystal.exe` 并覆盖 `F:/Last Crystal/LastCrystal.exe`（123,922,744 字节，导出版 `--headless --quit` 自检进入 `rift`、贴图加载正常，`perf.log` 已清理）。

---

## 2026-12-26（十九）把开发者模式加回来 —— 仅编辑器运行版本启用，导出包保持干净

**反馈**：「把编辑器版本的开发者模式加回来」。

**背景**：（十三）为去掉右上角开发者按钮把「跳波测试 / 地图切换 F1 / 上帝模式 F2（含补选遗物链路）」整块删除后，测试首领、做海报、压测都只能另写临时探针。本次从 `HEAD`（`9e60ba5`）把三块功能原样找回，但用 `GameUI.dev_enabled()` 统一门控：只有从编辑器运行（`OS.has_feature("editor")`）才构建按钮、响应快捷键与调用调试接口，导出的正式包仍保持（十三）的干净界面。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameUI.gd` | 新增 `static func dev_enabled()`（缓存到 `static var _dev_cache`）：`OS.has_feature("editor") and not OS.get_cmdline_user_args().has("--no-dev")`；`_build()` 在 `dev_enabled()` 时依次调 `_build_debug()` / `_build_god()`（codex 前）与最后的 `_build_map_switch()` | feature tag 启动后不变，缓存避免每次点击 / 按键都解析命令行；导出包里三个按钮与三个面板根本不创建；`-- --no-dev` 可在编辑器二进制里强制关闭，用来模拟导出包验证正式包路径 |
| `scripts/GameUI.gd` | 原样恢复三块开发者 UI 的全部变量 / 常量 / 函数：`btn_debug / debug_root / debug_spin`、`_build_debug()`；`btn_god / god_root / god_kinds / god_idx / god_count / god_hp / god_type_list / god_*_btns / god_crystal_btn / GOD_COLUMNS / GOD_COUNTS / GOD_HPS / GOD_PICK_COLOR / GOD_IDLE_COLOR`、`_build_god()`、`_fit_god_panel()`、`_god_is_boss()`、`_god_option_row()`、`toggle_god()`、`god_visible()`、`god_kind()`、`_on_god_*`、`_refresh_god_ui()`、`_god_select()`；`btn_map / map_root / map_list / _was_paused_before_map`、`_build_map_switch()`、`_refresh_map_list()`、`toggle_map_switch()`、`_close_map_switch()`、`map_switch_visible()`、`_on_map_pressed()`、`_on_map_pick()`；`_on_debug_pressed / _on_debug_jump / _on_debug_set_wave / _on_debug_gold / _on_debug_clear` | 槽位沿用旧值：全屏 0 / 暂停 1 / 速度 2 / 图鉴 3 / 跳波测试 4 / 地图切换 5 / 上帝模式 6 |
| `scripts/GameUI.gd` | `refresh()` 生命行恢复 `"生命  %d%s"`（`crystal_invincible` 时追加 `  ∞ 无敌`）；`_update_boss_bar()` 恢复 `or (god_root != null and god_root.visible)`；`_popup_blocked()` 恢复 `map_root`；`toggle_god / toggle_map_switch / _on_debug_*` 开头加 `dev_enabled()` 防御；`_on_restart() / _on_restart_map()` 加 `GameState.pending_relic_picks = 0` | 上帝面板开着时顶部 boss 血条让位；地图切换面板算模态（滚轮不缩放地图）；保留（十八）结算重开固定回第一关与暂停面板重开当前图的逻辑 |
| `scripts/GameState.gd` | 恢复 `crystal_invincible`（上帝模式水晶无敌）与 `pending_relic_picks`（不随 `reset()` 清空）；保留 `soak_invincible`，`lose_life()` 改为 `if soak_invincible or crystal_invincible: return`，`reset()` 两者都清零 | `--soak` 压测要在导出包跑，不能和上帝模式的开关合并；两个无敌语义相同、互不干扰 |
| `scripts/Main.gd` | 恢复 `_ready()` 补选入口（`_backfill_picks_left / _backfill_total` 取 `GameState.pending_relic_picks` 后清零并 `call_deferred("_offer_backfill_card")`）、`choose_card()` 补选递减段、`_offer_backfill_card()`、`_expected_relics_before()`、`_owned_relic_count()`、`go_to_map()` 的 `pending_relic_picks` 计算；`_unhandled_input` 恢复 ESC 先关地图切换 / 上帝面板与 `KEY_F1` / `KEY_F2`；`_on_left_press()` 恢复上帝模式左键刷怪分支（先于建造 / 选中，不进平移）；恢复 `debug_jump_wave / debug_set_wave / _debug_prepare / debug_clear_enemies / _debug_clear_units / debug_spawn_at` | `_ready()` 补选入口与 `go_to_map()` 的补选计算用 `GameUI.dev_enabled()` 门控；F1 / F2、刷怪分支与 `debug_*` 开头同样门控，导出包不响应；`_start_soak()` 保持现状（`soak_invincible` + `set_wave(19)` + `start_wave(true)`）不动 |
| `README.md` | 操作表新增「开发者工具（仅编辑器运行版本）」一行；「多地图」小节的开发说明改为介绍三件套与 `dev_enabled()` 门控 / `-- --no-dev` | 文档与当前行为一致 |

**踩坑**

- **压测与上帝模式的无敌必须分开**：`--soak` 是给导出版本用的，如果上帝模式直接复用 / 改名回 `crystal_invincible`，导出包的压测就不成立了；所以两个字段并存，`lose_life()` 取或。
- **`dev_enabled()` 不写死成常量**：`OS.has_feature("editor")` 只能在运行时判断；缓存到 `static var` 后每条输入路径只是一次整数比较。
- **导出包验证方式**：正式包无法注入探针场景，因此加一个只影响编辑器用户的 `-- --no-dev` 参数强制关闭开发者模式，让同一份探针脚本能分别跑「编辑器」与「模拟导出包」两条路径。
- **跳波测试面板位置**：旧版 `debug_root` 顶边与槽位 6「上帝模式 F2」按钮同高（面板标题左对齐不冲突，按钮压在面板右上角），这是 `HEAD` 原有布局，未改动。

**验证**

- 临时无头探针（已删除）两条路径全部 PASS：
  - 编辑器（`--headless --scene res://_tmp_dev_probe.tscn`）：`has_feature("editor")=true`、`dev_enabled()=true`；三块 UI 构建且按钮文案为「跳波测试 / 上帝模式 F2 / 地图切换 F1」；`debug_set_wave(5)` → `wave=4` 未开战；`debug_jump_wave(5)` → `wave=5` 开战且队列 41 只；`debug_jump_wave(10)` 不弹首领介绍页；`debug_clear_enemies()` 清空场上敌人与本波队列；F2 打开上帝面板（默认小兵 ×1 / ×1），切「×3」「IDX 1」生效；水晶无敌后 `lose_life(3)` 生命 20 → 20、HUD 显示「生命  20  ∞ 无敌」、关掉后恢复；`debug_spawn_at` 生成 3 只；ESC 关上帝面板且不触发暂停；F1 打开地图切换并暂停、列表 3 项、ESC 关闭并恢复；`go_to_map("frost")` 后 `pending_relic_picks=2`，新场景补选面板依次显示「补选遗物（还差 2 张）→ 还差 1 张 → 关闭」，共拿到 2 张遗物。
  - 模拟导出包（追加 `-- --no-dev`）：`dev_enabled()=false`；`btn_debug / debug_root / debug_spin / btn_god / god_root / god_crystal_btn / btn_map / map_root / map_list` 全为 `null`；F1 / F2 被忽略；`debug_jump_wave / debug_set_wave / debug_spawn_at / debug_clear_enemies / toggle_god / toggle_map_switch` 全部 no-op；暂停面板正常；`go_to_map("frost")` 不写 `pending_relic_picks`（保持 0）、新场景不弹补选卡、无开发者控件。
- 真实渲染截图（1600×900，已删除）：右上角 7 键（全屏 / 暂停 / 速度 / 图鉴 / 跳波测试 / 地图切换 / 上帝模式）完整不重叠；上帝模式面板 19 种怪 + 数量 / 血量档位 + 水晶无敌 + 关闭完整显示；地图切换面板 3 张地图（裂谷 / 霜渊 / 炎龙洞穴）+ 关闭按钮完整；跳波测试面板完整显示。
- `smoke_test.tscn` → `SMOKE RESULT = PASS`；`GameUI.gd / Main.gd / GameState.gd` Lint 无诊断；探针产生的 `perf.log` 已删除。探针运行写入过本机 `user://save.cfg`（关卡内快照），现保留为 `最高 10 波` + `裂谷 第 0 波` 的初始状态。
- **导出版本**：已用本条目代码重新导出 `build/LastCrystal.exe` 并覆盖 `F:/Last Crystal/LastCrystal.exe`（内嵌 PCK 单文件，123,922,728 字节）；导出版 `--headless --quit` 自检通过（进入 `rift` 地图、贴图列表正常加载），自检产生的 `perf.log` 已清理。导出包内 `OS.has_feature("editor")` 为 false，不显示任何开发者按钮，F1 / F2 不响应。

---

## 2026-12-26（十八）游戏内失败后「重新开始」回到第一关

**背景**：在第二 / 三章（霜渊 / 炎龙洞穴）失败后点结算面板的「重新开始」，原来会原地重开当前章节；但 `GameState.reset()` 已清空跨关遗物，等于空手面对 1.40 / 1.76 倍血量的章节，与「从裂谷一路打到熔心」的推进设计相悖。用户要求失败后重新开始回到第一关。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameUI.gd` | 新增 `first_map_id()`（取 `MapDefs.ids()[0]`，即按 `order` 排的第一关「裂谷」，列表为空回退 `MapDefs.DEFAULT_ID`）；`_on_restart()` 改为把 `MapDefs.pending_id` 设为第一关、清空 `carried_buffs / carried_cards` 后 `reload_current_scene()` | 结算面板（失败 / 通关）的「重新开始」统一从第一关重打整轮；通关后重开同样回到第一关 |
| `scripts/GameUI.gd` | 暂停面板的「重新开始」改接新处理 `_on_restart_map()`（原逻辑：把当前 `map_id` 写回 `pending_id` 后重载场景） | 保留「暂停中途重开当前地图」的旧行为，只改结算后的重开 |
| `scripts/GameUI.gd` `show_end(false)` | 失败副标题在非第一关时改为「…永夜吞没了霜渊。\n重新开始将回到第一关「裂谷」，再战一次吧。」；在第一关仍是「再试一次吧。」 | 避免玩家点「重新开始」后被送回第一关却毫无预期 |
| `README.md` | 操作 / 流程表新增「结算面板重新开始」一行 | 文档同步 |

**验证**：临时探针（headless，`--scene res://_tmp_restart_probe.tscn`，分 4 个阶段借 `reload_current_scene` 跨场景重载）全部 PASS：A) 霜渊失败 → 结算弹「水晶熄灭」且文案含第一关提示 → `_on_restart()` 后 `pending_id=rift`、`wave=0 / lives=20 / gold=400`，重载 Main 后 `map_id=rift`；B) 炎龙通关 `show_end(true)` 后 `_on_restart()` 同样回到 `rift`；C) 霜渊暂停面板 `_on_restart_map()` 后仍在 `frost`。`smoke_test.tscn` → `SMOKE RESULT = PASS`；`GameUI.gd` Lint 无诊断；探针前后按字节备份还原了 `user://save.cfg`。

**导出版本**：已用本条目代码重新导出 `build/LastCrystal.exe` 与 `F:/Last Crystal/LastCrystal.exe`（内嵌 PCK 单文件，123,910,168 字节），导出包 `--headless --quit` 自检通过（进入 `rift` 地图、贴图加载正常），自检产生的 `perf.log` 已清理。

---

## 2026-12-26（十七）制作单张 16:9 整合版游戏宣传海报（实机画面 + 排版，输出到 `docs/poster/poster_1920x1080.png`）

**背景**：用户需要 16:9 宽高比的宣传海报，要求「不能全是 AI 生成，要包含游戏特色」。竖版 `poster.png` 是 AI 像素海报，不适合直接裁成 16:9；改为用**真实游戏渲染画面**做底图，再用 Pillow 做海报化排版。先拆成「主视觉 / 三张战场 / 玩法特色」三张，用户要求合并成一张，最终交付**单张整合版**（旧三张已删除）；最后按「宣传用」定位再排一版：主视觉隐去游戏内辅助 UI，补上卖点数字胶囊、画面标注与行动号召按钮。

**产出**：`docs/poster/poster_1920x1080.png`（1920×1080，严格 16:9，RGB）

| 区域 | 内容 | 画面来源（均为真实游戏画面 / 实机界面） |
| --- | --- | --- |
| 上半主视觉（y 0~720） | 标题 Logo + 左侧六条卖点（七系防御塔 / 满级三选一变异 / 元素联动 / 三张战场·十波蚀潮 / 遗物三选一跨关保留 / 敌人图鉴 19 种）+ 右上角金色描边胶囊「实机画面 · 炎龙洞穴 · 第 10 波『熔心之主』」 | 炎龙洞穴第 10 波熔心之主首领战实机帧（**无战吼横幅、无辅助 UI**：只保留顶部首领血条与首领头顶能量读数；左右两路闪电光束 + 成群小怪；裁去底部商店条） |
| 下半信息带（y 720~1080） | 四张 16:9 实机嵌图（368×207）+ 单行图注；底行五个卖点数字胶囊（3 张战场 / 10 波蚀潮 / 5 大首领 / 7 系防御塔 / 19 种敌人）+「像素风 2.5D 固定路线塔防 · PC」+ 金色行动号召按钮「立即开局 · 从裂谷打起」（文案与 `poster.png` 一致） | ① 裂谷 · 守誓台（第 9 波战斗，无辅助 UI）② 霜渊 · 永冻湖（第 9 波战斗，无辅助 UI）③ 满级三选一变异（闪电塔 Lv.3 面板）④ 熔心之主 · 战前须知（首领机制介绍页） |

**做法与踩坑**

- **截图必须非 headless**：`--path . --scene res://_tmp_promo_shot.tscn` 窗口模式运行，探针里 `get_window().size = Vector2i(1920, 1080)`，`await RenderingServer.frame_post_draw` 后 `get_viewport().get_texture().get_image().save_png(...)`；无头模式拿不到真实渲染帧。
- **摆拍战斗**：探针手动 `MapDefs.pending_id = id` 后实例化 `Main.tscn`（不通过 `go_to_map`，避免切场景把探针自己释放掉），`GameState.set_wave(8)` / `set_wave(9)` 让七系塔全部解锁并进入第 9 / 第 10 波，`main._place_tower(kind, slot)` 布塔，`t.level_up()` / `t.apply_mutation(id)` 直接满级变异，`main.start_wave(true)` 跳过首领介绍页直接开波；`GameState.soak_invincible = true` 保证摆拍期间水晶不会被打爆。
- **踩坑 1（敌人全死在出生点）**：第一版把 10+ 座 Lv.2/Lv.3 变异塔均匀铺满全图，结果入口侧一座炮塔 / 毒瓶塔就把整波怪秒在出怪口，路线上反而空了。第二版改为**右半区（靠近入口）只放冰塔 / 箭塔 Lv.1~2 做迟滞**，Lv.3 变异主力放在中后段，怪才会成串走在路上；此外「入口区」要按屏幕 x 坐标严格划分（不能只取最右 4 个塔位，否则 x≈1350~1500 的塔位仍会落入核心区）。
- **踩坑 2（HUD 挡画面 / 宣传用要隐去辅助 UI）**：左上操作提示面板默认展开，会盖住半张图，摆拍前调 `ui._toggle_hint()` 收起。用户指出「海报是用于宣传用的」后，进一步只在截图实例上隐藏右上「情报」面板（`ui.info_panel` / `ui.info_show_btn`）与右侧工具按钮（`btn_fullscreen / btn_pause / btn_speed / btn_codex`），并把 `info_panel` 与右列按钮一并隐藏、只留顶部首领血条；不动任何游戏代码。
- **踩坑 3（面板会暂停）**：`ui.show_boss_intro(...)` / `ui.show_mutations(...)` 都会 `get_tree().paused = true`；探针节点要设 `PROCESS_MODE_ALWAYS`，截图后调 `hide_boss_intro()` / `close_mutation_panel()` 恢复；`show_mutations` 前需先 `main._clear_selection(); main.selected = t; t.set_selected(true)`。
- **踩坑 4（主视觉帧别带战吼横幅）**：第一版主视觉挑了火山喷发穹顶帧（自动打分选出的 `volcano_b_15`），但喷发穹顶伴随「熔火战吼 x9」横幅文字盖在首领头顶，用户要求换成没战吼的时刻。改为第 10 波开波后每 1.4s 连抓 17 帧（`volcano_b_0..16`），用「顶部 y 50~150 橙黄占比」排除穹顶/横幅帧（占比 0.28~0.30 的 b_9 / b_16），再人工比对选出 `volcano_b_13`：无横幅、首领完整，左右两路都有闪电光束与小怪血条。
- **宣传版式要点**：除了「实机画面」可信度，还补了宣传海报常见的三件套 —— 右上角画面标注胶囊、底行五个卖点数字胶囊、金色 CTA 按钮「立即开局 · 从裂谷打起」；CTA 文案与竖版 `poster.png` 保持一致。
- **标题 Logo 复用**：从 `poster.png` 顶部按亮度阈值抠出透明底 Logo（`终焉水晶 / LAST CRYSTAL / 十波围城 · 守住最后一枚水晶`，含顶部「像素风 2.5D 固定路线塔防」小字）；海报文字用系统字体 `msyhbd.ttc` / `msyh.ttc`，配色统一为深海军蓝底 + 金色 `#F3CB6A` + 米白。
- **存档安全**：探针会触发 `Main._ready()` 的 `_save_run()` 写 `user://save.cfg`，所以开跑前把原存档按字节备份、结束后原样写回（原本不存在则删除）。

**验证**：成品 `docs/poster/poster_1920x1080.png` 为 1920×1080 RGB（`width*9 == height*16`，严格 16:9），人工检查排版：主视觉无战吼横幅、无「情报」面板与右侧按钮，左侧卖点与 Logo 清晰；四张嵌图（368×207，均为 16:9）与图注、底行数字胶囊、平台说明、金色 CTA 按钮对齐，无裁切、无溢出、无重叠；临时截图探针、中间素材与 `perf.log` 全部删除，`docs/poster/` 下只保留这一张。

---

## 2026-12-26（十六）Windows 导出发行版配置与导出包贴图丢失修复

**背景**：用户导出 exe 时出现「扩展名无效或文件名为空」，原因是导出路径为空；同时首次导出后自检发现打包版 `TextureLib` 扫不到贴图。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `export_presets.cfg` | `export_path="build/LastCrystal.exe"`、`binary_format/embed_pck=true` | 导出路径必须带 `.exe` 文件名（不能只填目录）；内嵌 PCK 后只产出一个 exe，方便拷贝分发 |
| `scripts/TextureLib.gd` `_scan()` | 目录扫描兼容 `*.png.remap` / `*.png.import`（导出包里原图不在，只剩 remap）；再加一层兜底：按 `SLOTS` 逐个 `ResourceLoader.exists()` 探测 | 此前导出包内 `DirAccess` 列出的不是原始图片扩展名，导致 `textures/` 被判定为空，子弹与特效贴图全部回退成程序化外观 |

**验证**：`godot --headless --path . --export-release "Windows Desktop" "build/LastCrystal.exe"` 导出成功，`build/LastCrystal.exe` 单文件约 117 MB；运行 `./build/LastCrystal.exe --headless --quit` 输出「已加载贴图: bullet_arrow, bullet_stone, fx_explosion, … , score_gold」，地图正常进入。`smoke_test.tscn` → PASS；`TextureLib.gd` Lint 无诊断。

---

## 2026-12-26（十五）敌人图鉴模型修正：隐身怪「幕行者」改用专属 3D 造型，预览顺序与场上一致

**反馈**：「敌人图鉴把模型再次更新一下」。

**原因**：上一轮给隐身怪做了 `CloakModel` 3D 造型，但图鉴的 `_codex_preview()` 仍按「先找 GLB、找不到再程序化」的顺序取模型，且 `_codex_suffix(CLOAK)` 落到默认分支 `"grunt"` —— 于是隐身怪在图鉴里显示的是通用小兵的 `enemy_grunt.glb`，而不是场上的兜帽斗篷造型。另外若以后给炎龙系敌人补 GLB，图鉴会优先显示 GLB 而场上仍显示程序化造型，两边会再次不一致。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameUI.gd` `_codex_preview()` | 改为先取程序化 3D 造型、再找 `res://models/enemies/enemy_<后缀>.glb`、最后回退原画 / 色块，顺序与 `Enemy._build()` 一致 | 图鉴与场上使用同一份模型来源，不会再出现「图鉴是旧模型 / 别的模型」 |
| `scripts/GameUI.gd` 新增 `_codex_procedural_model()` | 集中列出霜崽 / 雪人王 / 霜松 / 熔心之主 / 熔岩恶魔 / 火苗小鬼 / 炎岩巨魔 / 火翼蝠魔 / 隐身怪的程序化模型构建 | 新增程序化敌人造型时只改这一处 |
| `scripts/GameUI.gd` `_codex_suffix()` | 补 `Enemy.Kind.CLOAK → "cloak"` | 与 `Enemy.slot_suffix` 语义对齐，避免误落到 `grunt` |

**验证**：无头探针（已删除）逐一检查图鉴 19 个条目：19 个全部拿到正确模型（隐身怪为 `CloakBody`、霜崽 `FrostlingBody`、霜松 `PineBossBody`、熔心之主 `LavaBossBody`、炎龙系各 `*Body`，其余均为对应 `enemy_<后缀>.glb`）；隐身怪 `_codex_preview()` 生成的 SubViewport 内模型根节点为 `CloakBody`，图鉴可正常打开。`smoke_test.tscn` → PASS；改动文件 Lint 无诊断。

---

## 2026-12-26（十四）删除画质设置：固定「中」档画质、帧率上限默认 144

**反馈**：「画质设置删除 游戏默认144帧率 中画质的画质」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameUI.gd` | 暂停面板移除「画质：高 / 中 / 低」按钮（`btn_quality`、`_on_quality_pressed()`、`update_quality_text()`）；暂停面板高度由 470 收窄到 340 适配 3 个按钮 | 不再向玩家暴露画质档位选择 |
| `scripts/Main.gd` | 删除 `set_quality_preset()` / `cycle_quality_preset()` / `_guess_quality_base()` 与 F3 切换；`FPS_CAP_HIGH/MID/LOW` 合并为 `FPS_CAP := 144`，前台固定 144 帧、失焦仍压到 15 帧；新增 `QUALITY_BASE := 1`，`_init_quality()` 固定应用「中」档（关太阳阴影，泛光 / 分辨率 1.0 / 特效 1.0）；`_set_quality()` 不再按玩家基准档夹取，自动掉帧仍可在「中 → 再低一档」间浮动并升回；`_emergency_quality()` 只临时降到最低档、不再写存档；`_perf_snapshot()` / perf 日志头去掉基准档字段 | 画面默认就是原「中」档效果，帧率上限默认 144；掉帧兜底保留但不暴露设置 |
| `scripts/GameState.gd` | 删除 `quality_preset`、`save_quality()`，`load_save()` 只读 `best_wave` | 画质不再落盘；旧存档里残留的 `[graphics]` 段读不到也无影响 |
| `scripts/TitleUI.gd`、`README.md` | 文案去掉「保留画质设置」的说法，README 补充当前画面 / 帧率规则 | 文档与实际一致 |

**验证**：`smoke_test.tscn` → PASS；无头运行 `--soak=10` 正常从第 20 波起连续开波并结束；改动文件 Lint 无诊断。

---

## 2026-12-26（十三）标题页「放弃存档」/ 删除跳波测试、地图切换、上帝模式三个开发者功能

**反馈**：「开始界面加一个在继续游戏下面加一个放弃选项。可以放弃保存的存档，然后把（右上角的）这些开发者功能删除」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/TitleUI.gd` | 有局内进度存档时在「继续游戏」下面新增「放弃存档」；新增 `_rebuild_menu_items()` / `_populate_menu()` / `_abandon_save()`；点击后 `GameState.clear_run_save()`（只删 `run` 段，保留最高波次与画质设置），按新列表重建菜单按钮并把选中项归位到「开始游戏」 | 玩家可以主动放弃续玩；因为菜单按钮 `pressed` 绑定了创建时的下标，删项后必须重建按钮而不是只改文本 |
| `scripts/GameUI.gd` | 删除「跳波测试」按钮及面板（`btn_debug / debug_root / debug_spin`、`_build_debug()`、`_on_debug_*`）、「上帝模式 F2」及面板（`btn_god / god_root / god_*`、`_build_god()`、`_on_god_*`、`GOD_*` 常量）、「地图切换 F1」及面板（`btn_map / map_root / map_list`、`_build_map_switch()`、`toggle_map_switch()` 等）；`refresh()` 生命行去掉 `∞ 无敌` 后缀；`_update_boss_bar()` 不再判断上帝面板；`_popup_blocked()` 去掉 `map_root`；`_on_restart()` 去掉 `pending_relic_picks` | 右上角只保留全屏 / 暂停 / 倍速 / 图鉴四个正式按钮，不再向玩家暴露开发工具 |
| `scripts/Main.gd` | 删除 `_unhandled_input` 的 `KEY_F1` / `KEY_F2` 与 ESC 关闭地图切换 / 上帝面板分支；删除 `_on_left_press()` 的上帝模式刷怪分支；删除 `debug_jump_wave / debug_set_wave / _debug_prepare / debug_clear_enemies / _debug_clear_units / debug_spawn_at`；删除跳章补选遗物整条链路（`_backfill_picks_left / _backfill_total`、`_offer_backfill_card()`、`_expected_relics_before()`、`_owned_relic_count()`、`choose_card()` 补选段、`go_to_map()` 里的 `pending_relic_picks` 计算、`_ready()` 补选入口）；`_start_soak()` 改为直接 `GameState.set_wave(19)` + `start_wave(true)`，无敌改用 `GameState.soak_invincible` | 补选遗物只服务于地图切换器，随切换器一起清理；`--soak` 压测保留原行为（从第 20 波起连续开波且水晶不扣血） |
| `scripts/GameState.gd` | `crystal_invincible` 更名为 `soak_invincible`（仅 `--soak` 压测设置）；删除 `pending_relic_picks` | 去掉上帝模式依赖，同时保留压测不触发 game_over 的能力 |
| `scripts/MapDefs.gd`、`README.md` | 清理「地图切换器 / 补选遗物 / 跳波测试 / 上帝模式」相关说明；保留命令行 `--map=<id>` 直进某图 | 文档与当前功能一致 |

**踩坑 / 验证**

- 首次用脚本按行号批量删除 `GameUI.gd` 时区间没有按行号从大到小排序，前面的删除导致后续行号错位、误删了无关代码；已 `git checkout -- scripts/GameUI.gd` 还原后按**降序区间**重新删除，并用 `git diff` 核对删除位置正确。
- 无头探针（已删除）验证：写入一条局内存档后进入标题页，`menu_items` = `["继续游戏", "放弃存档", "开始游戏", "操作说明", "退出游戏"]`；调用 `_abandon_save()` 后 `has_saved_run()` 变 false、`menu_items` 回到四项、`menu_btns` 同步为 4 个按钮、`best_wave` 与 `quality_preset` 保留；无存档时 `menu_items` 不含「放弃存档」。
- `smoke_test.tscn` → PASS；改动文件 Lint 无诊断。

---

## 2026-12-26（十二）火翼蝠魔减速减血 / 岩石封锁判定范围修正为真正生效

**反馈**：「火翼蝠魔的移动速度降低，血量再减少一点，岩石封锁这个技能好像不会生效了」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `data/EnemyData.gd` `Kind.FIREBAT` | `speed` 2.05 → **1.75**（−15%）、`hp` 110 → **90**（−18%）；`desc`「飞得快」改「移动偏慢」 | 火翼蝠魔直线飞向基地、无视地形，原速度偏快且稍肉，漏怪压力大；降速减血后更好点掉 |
| `data/EnemyData.gd` `ROCK_SEAL_TOWER_RANGE` / 新增 `ROCK_SEAL_RETRY` | 封锁判定范围 5.0 → **9.0** 世界单位（2.5 格 → 4.5 格）；重试间隔抽成常量 `ROCK_SEAL_RETRY := 0.3` | 塔位离路中心固定 4.0（2 格），原 5.0 只比塔位远 1 单位 —— 巨魔几乎要贴着塔才触发，实际还没走到就被远程塔打死 / 已走过可触发路段，表现为「技能不生效」。放大到 9.0 后巨魔在进入箭塔射程前后就会封塔 |
| `scripts/Enemy.gd` `_tick_rock_seal()` | 找不到目标时 `_rock_seal_timer = 0.8` → `float(EnemyData.ROCK_SEAL_RETRY)`（0.3 秒） | 更快在进入射程的瞬间触发，避免被战吼 / 精英「迅捷」加速时跳过可触发路段 |

**踩坑 / 验证**

- 无头探针（已删除）实测原 5.0 范围下火山图两条路线分别要走到第 8 / 5 格才首次出现可封目标，且满塔阵容下巨魔常常到不了该位置；改为 9.0 后提前到第 4 / 3 格，20 座箭塔满场时巨魔在第 6 波（血量 2759.7）于 t≈9.3 秒稳定封住最近塔，`_rock_seal_used = true`、塔 `is_rock_sealed()` 为 true。
- 封塔停火验证：未被封时小兵持续掉血，`apply_rock_seal()` 后除已飞出的在途子弹外不再掉血，岩块到点自动消失恢复开火。
- `smoke_test.tscn` → PASS；改动文件 Lint 无诊断。

---

## 2026-12-26（十一）第三关终波改为无限出怪

**反馈**：「最后一波应该是无限的怪」。口径确认：仅第三关（炎龙洞穴）熔心之主终波；大首领被击败 / 终章过场开始后停止补怪。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/Waves.gd` `is_endless_wave()` / `spawn_interval()` | 抽出 `is_endless_wave(wave, opts)`（`is_big_boss_wave` 且压轴为熔心之主），`spawn_interval()` 改用它；终波间隔仍为首批 104 只 ÷ `LAVA_WAVE_SPREAD`(85 秒) ≈ 0.817 秒 | 覆盖（十）里「整波 85 秒出完」的有限队列：无限补充的每一批沿用同一间隔，压力全程平均、不会中途断档 |
| `scripts/Waves.gd` `endless_batch(wave, opts)` | 复用 `plan(wave, opts)` 的当波构成生成下一批，剔除大 / 小首领、入口驻守型与熔心之主（保证不会重复刷首领），极端空批兜底为同波次规模小兵 | 主队列出完由 Main 直接换上这一批继续出怪，构成与第 10 波一致 |
| `scripts/Main.gd` `spawn_infinite` / `_lava_boss_alive()` / `_process()` | 开波时按 `Waves.is_endless_wave()` 记录；`_process()` 中若 `spawn_infinite`、非终章过场、`spawn_queue` 已空且 `lava_boss` 组里仍有存活首领，就补一批 `endless_batch()`；出怪分支增加 `not _finale_active` 守卫 | 熔心之主倒下后 `_die()` 立刻移出 `lava_boss` 组并进入终章过场，之后不再补怪、不再出怪 |
| `scripts/Main.gd` `play_lava_boss_heart_finale()` / `_end_wave()` / 调试清场复位 | 终章过场开始时 `spawn_infinite = false` 并清空 `spawn_queue` / `spawn_timer`；收波、跳波测试与 `debug_clear_enemies()` 也清零 `spawn_infinite` | 防止过场期间继续刷怪，避免无限队列导致波次永远结束不了 |
| `scripts/GameUI.gd` 熔心之主首领介绍页、`scripts/Main.gd` 登场提示、`scripts/MapDefs.gd` `volcano.hint`、`README.md` | 文案统一为「第 10 波小怪无限补充、固定节奏均匀出直到熔心之主被击败」 | 情报 / 介绍页 / 文档与实际行为一致 |

**验证**：无头探针（已删除）实测 `is_endless_wave` 对炎龙第 10 波为 true，裂谷 / 霜渊第 10 波与炎龙第 1~9 波均为 false；`spawn_interval(10, 104, volcano)` ≈ 0.817 秒；`endless_batch(10, volcano)` 返回 103 只且不含 `VOLCANO_BOSS` / 其他首领，多次调用构成与 `plan(10)` 剔除首领后一致。`smoke_test.tscn` → PASS。

---

## 2026-12-26（十）熔心之主终波均匀出怪 / 一阶段熔火战吼 / 血量与能量再上调

**反馈**：「第三张图最后一波出怪应该平均，不能一上来就那么多，过了一会儿就没什么怪了，应该平均一下，然后boss一阶段应该有战吼强化场上所有怪物，boss血量和能量还是低了」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/Waves.gd` `LAVA_WAVE_SPREAD` / `spawn_interval()` | 新增终波均摊窗口 85 秒：`big_boss_kind(opts) == VOLCANO_BOSS` 时出怪间隔 = `max(interval(wave), 85 / 整波队列长度)`，其余地图 / 波次仍用 `interval(wave)` | 原第 10 波约 104 只按 0.395 秒间隔 40 秒就倒完（开场怪海 + Boss 召唤，随后只剩零散召唤物）；均摊后约 0.82 秒一只、约 85 秒出完，压力更平均 |
| `scripts/Main.gd` `spawn_interval` 成员 | 开波时 `Waves.spawn_interval(wave, spawn_queue.size(), _wave_opts())` 算一次并缓存，`_process()` 用它重置 `spawn_timer`；清场 / 跳波复位时清零 | 间隔按整波总数一次算定，不随剩余队列变化（否则会前慢后快）；不影响雪人王「入口驻守」仍在用的 `Waves.interval()` |
| `data/EnemyData.gd` `LAVA_BOSS_WARCRY_*` / `LAVA_BOSS_P2_WARCRY_COEF` | 新增战吼常量：首次 4.0 秒、一阶段每 10.0 秒、全图 +30% 移速持续 4.0 秒、二阶段间隔 ×0.75（7.5 秒） | 一阶段原本只会召唤、没有任何强化手段；战吼「全图不限距离」符合「强化场上所有怪物」，加速取最强不叠乘 |
| `scripts/Enemy.gd` `_volcano_warcry_timer` / `_lava_boss_warcry()` / `_tick_lava_boss()` | 新增计时器（`spawn` 时按 `LAVA_BOSS_WARCRY_FIRST` 初始化），在充能阶段到点触发 `_lava_boss_warcry()`：遍历 `enemies` 组对所有存活友军 `apply_haste()` + `pulse_warcry()`，配熔火色冲击环 / 闪光 / 飘字「熔火战吼 xN」与音效；眩晕期间暂停计时 | 一阶段起就有战吼，二阶段更密；眩晕窗口内不吼，给玩家喘息 |
| `data/EnemyData.gd` `Kind.VOLCANO_BOSS` | `hp` 3600 → **5400**（+50%，第 10 波实际 26,865 → **40,297**，护甲仍 12%）；`LAVA_BOSS_KILLS_REQUIRED` 45 → **65**（+44%）；`desc` 补战吼、65 只与二阶段战吼间隔 | 反馈血量与能量门槛仍偏低；配合均匀出怪，65 杀需要更长时间充能 |
| `scripts/GameUI.gd` 熔心之主首领介绍页、`scripts/Main.gd` 登场提示、`scripts/MapDefs.gd` `volcano.hint`、`README.md` | 同步战吼机制、65 只、基础血量 5400 / 第 10 波约 40297、终波均匀出怪说明；情报与介绍页数值均读 `EnemyData` 常量 | 玩家在开战前与情报面板都能看到新机制与新门槛 |

**验证**：无头探针（已删除）实测 `Waves.spawn_interval(10, 104, volcano_opts)` ≈ 0.817 秒、裂谷 / 霜渊与普通波次仍为原 `interval()`；`Waves.plan(10, volcano_opts)` 总数 104；熔心之主登场后 4 秒触发首次战吼、一阶段间隔 10 秒、半血后间隔 7.5 秒，场上小怪 `_haste_timer > 0` 且 `_haste = 0.30`；`VOLCANO_BOSS` 第 10 波实际血量 40296.96、`LAVA_BOSS_KILLS_REQUIRED = 65`。`smoke_test.tscn` → PASS。

---

## 2026-12-26（九）地图切换工具跳章时自动三选一补选缺失遗物

**反馈**：「利用地图切换工具切换地图应该将前面所缺的遗物用选择补上」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameState.gd` | 新增 `pending_relic_picks: int`（不随 `reset()` 清空），用于跨场景传递「还差几张遗物要补选」 | `change_scene_to_file` 传不了参数，沿 `carried_buffs` 同款暂存区思路 |
| `scripts/Main.gd` `go_to_map()` / `_expected_relics_before()` / `_owned_relic_count()` | 切图前按 `MapDefs.ids()` 顺序统计目标章节之前每张图应有的遗物数（每图 `RELIC_WAVES.size()` = 2 次），减去 `taken_cards` 已拿总数得到缺口写入 `GameState.pending_relic_picks`；正常从第 10 波打完切下一章时缺口正好为 0，行为不变 | 用切换器从裂谷直接跳霜渊 → 补 2 次；跳炎龙 → 补 4 次；只拿过 1 次再跳则补差额 |
| `scripts/Main.gd` `_ready()` / `_offer_backfill_card()` / `choose_card()` | 新场景读完快照/继承遗物后取走 `pending_relic_picks`，开局 `call_deferred("_offer_backfill_card")` 弹出三选一；每选一张 `_backfill_picks_left` 减 1 并继续弹下一张，全部补完 `_flash_info("已补齐前面章节缺失的遗物（共补选 N 张）")` | 补选走正式卡牌面板，可正常选到不同的强化、`Cards.apply` 与 `taken_cards` 计数、`_save_run()` 同步落盘；`unique` 卡已拿不会重复出现 |
| `scripts/GameUI.gd` `show_cards(cards, title_override := "")`、地图切换面板副标题 | 卡牌面板支持自定义标题，补选时显示「补选遗物（还差 N 张）—— 选择一张强化卡」；切换器说明补上「跳到后面章节会自动补选前面章节缺的遗物」 | 让玩家清楚这不是波次结算而是跳章补遗物；面板本身全屏 `MOUSE_FILTER_STOP`，补选期间不会误操作战场 |
| `scripts/TitleUI.gd` `_start_game()`、`scripts/GameUI.gd` `_on_restart()` | 清零 `GameState.pending_relic_picks` | 避免新开一局 / 重开误继承上一次切图留下的补选次数 |

**验证**：无头探针（已删除）实测 `_expected_relics_before` = 裂谷 0 / 霜渊 2 / 炎龙 4；预设 `pending_relic_picks = 3` 进入炎龙后开局自动弹出卡牌面板，标题「补选遗物（还差 3 张）」、连选 3 张后缺口归零、面板关闭、`damage/rate/range` 分别 +0.12/+0.13/+0.15 且 `taken_cards` 计数正确、`pending_relic_picks` 已清空。`smoke_test.tscn` → PASS。

---

## 2026-12-26（八）第三图巨型怪延后到第 6 波 / 熔心喷发全图共烧 4 座

**反馈**：「在第三张图巨型怪应该在第六波后出现，熔岩喷发摧毁的布防台再加一个」。
确认口径：巨型怪 = 熔岩恶魔 + 炎岩巨魔都算；出现波次 = 第 6 波起；喷发 +1 = 保持 3 / 6 / 9 三次，其中第 6 波左右各烧 1 座（全图共 4 座）。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/Waves.gd` `plan()` | 熔岩恶魔（`hellfire`）`n >= 2` → **`n >= 6`**，数量 `clampi(n - 5, 1, 2)`（第 6 波 1 只、第 7 波起 2 只）；炎岩巨魔（`magmagolem`）`n >= 3` → **`n >= 6`**，数量 `clampi(n - 5, 1, 3)`（第 6 波 1 只、第 7 波 2 只、第 8 波起 3 只） | 原来第 2 / 3 波就出高护甲大块头，前期压力过大；现在第 1~5 波只有火苗小鬼与通用小怪（+第 4 波火翼蝠魔），第 6 波起两只巨型怪各先来 1 只 |
| `scripts/Main.gd` `_erupt_cover()` / `_erupt_slot_pair()` / `_erupt_lava_if_due()` | 抽出 `_erupt_cover()` 复用覆盖表；新增 `_erupt_slot_pair()`：左右两侧各挑 1 座、按「两只都空台 > 一空一有塔 > 都有塔」优先，并用 `_keeps_cover(cover, li, ri)` 校验两座同时封死仍全线覆盖；`_erupt_lava_if_due()` 读取地图 `erupt_pair_waves`，命中则烧一对并由提示语播报「左右各烧掉一座」，否则仍走单座 `_erupt_slot_one()` | 全图被永久封死的布防台由 3 座回到 4 座；第 6 波那次一次烧左右各 1 座（仍优先空台、仍保覆盖） |
| `scripts/MapDefs.gd` `volcano` | 新增 `"erupt_pair_waves": [6]`；`erupt_waves` 保持 `[3, 6, 9]`；注释与 `hint` 同步「第 6 波起出熔岩恶魔 / 炎岩巨魔」「第 3、9 波各 1 座、第 6 波左右各 1 座，全图共 4 座」 | 数据驱动，后续想换「哪一次烧 2 座」只改这个数组 |
| `scripts/Main.gd` 顶部注释 / `_wave_opts()` 注释 / `_start_wave()` 注释、`README.md` | 同步波次与喷发文案 | 保持文档与行为一致 |

**验证**：无头探针（已删除）实测 `Waves.plan` 第 1~5 波熔岩恶魔 / 炎岩巨魔均为 0、第 6 波各 1、第 7 波各 2、第 8~10 波 2+3；三次喷发分别烧 1 / 2 / 1 座共 4 座，第 6 波配对确为一左一右且均为空台；全台有塔时仍能选出左右各一。`smoke_test.tscn` → PASS。

---

## 2026-12-26（七）岩石封锁改为每只一次 / 熔心喷发优先烧空台

**反馈**：「岩石封锁这个技能只能使用一次，岩浆喷发时毁掉的布防塔优先为没有布置塔的位置」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/Enemy.gd` `_rock_seal_used` / `_tick_rock_seal()` | 加一次性标记（`spawn` 时置 false），放出一次封锁后立即置 true 并在后续帧直接返回；找不到目标仍每 0.8 秒重试直到放出唯一一次；移除冷却与半血加速逻辑 | 原来一只炎岩巨魔每 11 秒（半血 7.7 秒）可反复封塔，多只同屏时输出被轮番哑火；现在每只整场最多封 1 座 4.5 秒 |
| `data/EnemyData.gd` | 删掉不再使用的 `ROCK_SEAL_INTERVAL`、`ROCK_SEAL_ENRAGE_COEF`；`MAGMAGOLEM.desc` 补「每只只用一次」 | 清掉死常量，图鉴与实际行为一致 |
| `scripts/Main.gd` `_erupt_slot_one()` | 候选分 4 档按序取：优先侧空台 → 另一侧空台 → 优先侧有塔台 → 另一侧有塔台，均需通过 `_keeps_cover()` 全线覆盖校验 | 优先吞掉没建塔的空台，尽量不让玩家白损炮塔；只有确实没有合规空台时才烧有塔的台 |
| `scripts/MapDefs.gd` 注释 / `hint`、`data/EnemyData.gd`、`README.md` | 同步「每只一次」「优先空台」文案 | 情报与说明一致 |

**验证**：无头探针（已删除）实测炎岩巨魔首次 `apply_rock_seal` 1 次、清掉封锁后再跑 20 秒不再触发且 `_rock_seal_used = true`；喷发在全空台 / 全有塔 / 仅 1 个空台三种情况下分别按优先级命中目标；`smoke_test.tscn` → PASS。

---

## 2026-12-26（六）熔心之主能量门槛与血量再上调

**反馈**：「打boss所需的能量数还是太少，并且boss血量也太低」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `data/EnemyData.gd` `LAVA_BOSS_KILLS_REQUIRED` | 28 → **45**（+61%） | 上一轮 12→28 后仍会被召唤物 + 第 10 波怪海很快充满、眩晕窗口过密；45 杀配合 `LAVA_BOSS_SUMMON_LIVE_CAP = 12` 与 3.5 秒召唤间隔，让「清怪充能 → 7 秒眩晕集火 → 恢复无敌」的循环更有份量 |
| `data/EnemyData.gd` `Kind.VOLCANO_BOSS.hp` | 2400 → **3600**（+50%，护甲仍 12%） | 第 10 波按 `Waves.hp_scale(10, volcano)` = 4.24 × 1.76 = 7.4624 结算，实际血量由 17,910 → **26,865**（雪人王第 10 波约 10,091，终章 Boss 约为其 2.66 倍），需要跨多个眩晕窗口才打得穿 |
| `scripts/MapDefs.gd` `volcano.hint`、`README.md` | 文案同步「45 只」与「基础血量 3600 / 第 10 波约 26865」 | 情报、首领介绍页与图鉴等处读 `LAVA_BOSS_KILLS_REQUIRED` 常量自动跟随，只改硬编码的静态文案 |

**验证**：`smoke_test.tscn` → PASS。

---

## 2026-12-26（五）熔心喷发由「每次左右各 1 座」减为「每次 1 座、全图共 3 座」

**反馈**：「第三张地图的熔岩喷发摧毁的布防位置有点多了改成3个吧」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/Main.gd` `_erupt_slot_one()`（原 `_erupt_slot_pair()`）、`_keeps_cover()`（原 `_pair_keeps_cover()`）、`_erupt_lava_if_due()` | 每次喷发只挑 **1 座**未封布防台，按 `erupt_waves` 中的波次序号左右交替（第 3 波左、第 6 波右、第 9 波左）；优先一侧找不到不破坏覆盖的位置时回退另一侧；提示语按实际被烧的左右侧播报 | 原来第 3 / 6 / 9 波各烧左右 2 座 = 全图永久封死 6 个布防台，玩家后期可建位被削太狠；改为 3 波 × 1 座 = **合计 3 个**，仍保留「剩余布防台覆盖整条路线」校验 |
| `scripts/Main.gd` 顶部注释 / `_start_wave()` 注释、`scripts/MapDefs.gd` `volcano` 注释与 `hint` | 同步「每次 1 座、全图共 3 座」文案 | 情报与开始 UI 说明和实际行为一致 |

**说明 / 验证**：Boss 二阶段「岩浆团砸塔」（`LAVA_BOSS_ERUPT_MIN/MAX = 1~2`）是另一套机制，塔位不永久封死，未改动。无头探针（已删除）实测 `[3, 6, 9]` 三次分别选中 `(5,9)` 左 / `(22,5)` 右 / `(8,13)` 左，共 3 座、余 17 座且覆盖校验通过；`smoke_test.tscn` → PASS。

---

## 2026-12-26（四）塔攻击音换成真实纯发射 OGG（无人声）

**反馈**：「这里的声音哪些只是单纯的塔的攻击音效」→「不要有人的声音就行」→「你帮我把塔的攻击音效改一下」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `assets/audio/towers/`（新增 24 个 `.ogg`） | 从 `F:/godot111/extracted/audio/_assets/kr6-desktop/sounds/files` 只拷入 `kr6_sfx_towers_*_basicAttack_*` 的 `cast` / `rapidFire` / `var` 发射音 | King's Rush 的命名把人声独立在 `kr_voice_*` / `kr_<unit>_*`（taunt / skill / levelup / death）里，`kr6_sfx_towers_*` 全是纯音效；只取实际用到的 24 个，避免塞无用文件 |
| `scripts/Sound.gd` | 新增 `TOWER_DIR`、`TOWER_TRIM_DB := -6.0`、`TOWER_ATTACK_COOLDOWN := 0.045`、`_tower_attacks` / `_tower_last_ms`、`_load_tower_attacks()`、`play_tower_attack(kind, volume_db)`；`MAX_PLAYERS` 12→20；`_streams["shoot"]` 兼容指向箭塔发射音；`play()` 重置 `pitch_scale = 1.0` | 7 种塔各有专属发射音与 3~5 个随机变体，随机 ±4% 变调避免连发机械重复；真实录音比程序化合成更响，额外压 6dB 且同类 45ms 内只响一次，密集开火不炸耳也不抢占光播放器池 |
| `scripts/Tower.gd` | 5 处 `Sound.play("shoot", …)`（喷火起手、雷暴、过载、常规 `_shoot`、冰塔射线首帧）改为 `Sound.play_tower_attack(kind, …)` | 按 `TowerData.Kind` 分派：`ARROW→archerGarrison`、`CANNON→dwarvenCulverin`、`FROST→arcaneForger`、`TESLA→sunrayMaster(rapidFire)`、`FLAME→sentryWatchtower`、`POISON→alchemistShack`、`MINER→royalCatapult`；原有各调用点 dB 相对关系保留 |
| `README.md` | 特性表、目录树、「音效与特效」、踩坑条目 21 同步 | 「零外部音频」改为「真实塔攻击音 + 合成提示音」 |

**踩坑 / 验证**

- Godot 4.7 对 `.ogg` 需要先 `--headless --import` 生成 `.import` 才能 `load()`；24 个资源导入无报错。
- `_get_player()` 在达到上限时会抢占在播播放器，因此 `play()` 与 `play_tower_attack()` 都必须显式重设 `stream` / `volume_db` / `pitch_scale`，否则被抢占的播放器会残留上一次的变调。
- 无头探针（已删除）：7 组共 24 个 `AudioStreamOggVorbis` 全部加载成功，文件名均含 `basicAttack` 且不含 `voice` / `taunt`，7 种塔的 `play_tower_attack()` 与兼容入口 `play("shoot")` 均正常；`smoke_test.tscn` → PASS。

**后续微调（同日）**：「炮塔的攻击音效太大了，还有雷电塔和毒药塔都挺大的」。用 ffmpeg `volumedetect` 实测 7 组 OGG：箭塔均值 -22.2 / 峰值 -7.0 dB、炮塔 -17.4 / -1.6 dB（最响）、冰塔 -24.1 / -3.7 dB、雷电塔 -27.2 / -8.3 dB、喷火塔 -19.7 / -2.4 dB、毒瓶塔 -25.9 / -9.2 dB、矿工塔 -21.5 / -2.8 dB。`Sound.gd` 新增 `TOWER_KIND_TRIM_DB`：炮塔 -7.0dB、雷电塔 -4.0dB、毒瓶塔 -4.0dB，其余塔 0 不动；炮塔从总体 -8dB 压到 -15dB，雷电 / 毒瓶压到 -12dB。雷电与毒瓶均值并不高但高频尖，衰减 4dB 刚好削掉刺耳感而不闷。探针与 `smoke_test.tscn` → PASS。

---

## 2026-12-26（三）第一关大首领白雾半径小幅回调：6.6 → 6.0

**反馈**：「第一关boss放的雾气再缩小一点点」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `data/EnemyData.gd` `FOG_RADIUS` | 6.6 → **6.0**（约 3.3 → 3.0 格，覆盖面积 −17%）；注释与 `README.md` 同步 | 雾里的敌人不可锁定 / 免伤，略缩一圈后减轻第一关第 10 波的无敌路段长度；团数仍 3、铺设区间仍 30%~72% |

**说明**：`FogBank.radius`、`FogBank.contains()`（判定）、`Main._spawn_fog()` 的雾团最小间距（`FOG_RADIUS × 1.7`）都读同一个常量，表现与判定自动同步，无需改脚本。`smoke_test.tscn` → PASS。

---

## 2026-12-26（二）情报面板改为可上下滚动

**反馈**：「情报做个可以上下拉的，有时候字太多看不全」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/GameUI.gd` `_build_info()` | 在「情报」标题行与「升级 / 出售」按钮之间插入 `info_scroll: ScrollContainer`（竖向自动、横向禁用）包裹 `lbl_info`；滚动条按面板深蓝配色定制槽与滑块 | 标题与操作按钮保持固定，只有正文滚动；长情报（地图说明 / 塔属性 / 波次提示）不再被 250 高面板裁掉看不全 |
| `scripts/GameUI.gd` `set_info()` | 文本变化时把 `info_scroll.scroll_vertical` 归零 | 悬停到别的塔或 `_flash_info` 弹出新提示时自动回到顶部，避免新内容藏在下方；文本不变时不动滚动位置，方便慢慢读 |

**踩坑 / 验证**

- `lbl_info` 的 `size_flags_vertical` 从 `SIZE_EXPAND_FILL` 改成默认 `SIZE_FILL`、并加 `size_flags_horizontal = SIZE_EXPAND_FILL`：这样 Label 按正文自然高度撑开 ScrollContainer 的内容区（滚轮才有滚动范围），横向则跟着面板宽度自动换行；原来的 `EXPAND_FILL` 会让它只占视口高度、长文直接被裁。
- `ScrollContainer` 自己会吞掉可滚动时的滚轮事件，所以鼠标停在情报面板上滚动不会顺带缩放镜头（不需要额外改 `Main._unhandled_input`）。
- 无头探针（已删除）：40 行长情报实测 81 行 / 2103 像素内容在 179 像素视口内可滚、`scroll_vertical` 可设、换新情报后自动回顶；`smoke_test.tscn` → PASS。

---

## 2026-12-26（一）火墙下线 / 岩石封锁 / 终章节奏与破冰修复

**反馈**：「火翼蝠魔的点火墙删除，炎岩巨魔加一个技能可以用岩石封锁住一个塔，打第三关boss的时候所需要的能量太少，而怪物又很多导致boss一下就晕眩了，第三张地图没有小boss,下面的开始ui不用写第五波是boss波，第二张地图打最后一波的时候，会出现（红圈）异常破冰，然后把隐形怪根据游戏其它模型做一个3d模型，最后第三张图的boss的心脏模型再偏红一点，要符合火山的环境，并且在大boss战的时候，一旦大boss进入水晶直接清空水晶血量，小boss扣五点，当最后成功打败第三张boss时，游戏倍速应该强制转换回一倍速度，它的心脏将会慢慢与水晶融合，然后把所有怪物全部清除」。

**改动**

| 文件 | 改动 | 作用 / 理由 |
| --- | --- | --- |
| `scripts/FireWall.gd`（删除）、`scripts/Enemy.gd`、`scripts/Tower.gd`、`scripts/Main.gd`、`data/EnemyData.gd`、`scripts/MapDefs.gd`、`scripts/Waves.gd` | 移除火翼蝠魔点火墙全部链路：`_fw_timer` / `_tick_fire_wall` / `_fire_wall_spot` / `_fire_wall_host` / `FIREWALL_*` / `_clear_fire_walls()` / `Tower._blocked_by_fire_wall()`，并改掉提示与图鉴文案 | 旧技能一封就是一整侧 3 个塔位，玩法过于霸道；注意喷火塔变异「火墙」（`flame_wall`）是另一套东西，保留未动 |
| `scripts/Tower.gd` | 新增 `_rock_seal_timer` / `_rock_seal_root` / `apply_rock_seal()` / `is_rock_sealed()` / `clear_rock_seal()` / `_build_rock_seal()` / `_stop_attacks_for_seal()` | 炎岩巨魔只封**单座**塔 4.5 秒：岩块从地下顶出裹住塔身并带熔岩裂缝，期间射线 / 火柱 / 电场全断，到点自动碎裂恢复；收波时 `Main._clear_rock_seals()` 统一清 |
| `scripts/Enemy.gd` `MAGMAGOLEM` | 新增 `_rock_seal_timer` 与 `_tick_rock_seal()`：优先封最近一座未封的塔（5.0 世界单位内），冷却 11 秒、半血 ×0.7 | 给炎岩巨魔一个与主题一致的主动压制技能，同时不造成「整侧哑火」的绝望感；重复封塔有去重，另加首现提示 |
| `data/EnemyData.gd` | `LAVA_BOSS_KILLS_REQUIRED` 12→28、`LAVA_BOSS_STUN_TIME` 8→7、`LAVA_BOSS_SUMMON_INTERVAL` 2.6→3.5、新增 `LAVA_BOSS_SUMMON_LIVE_CAP := 12`；`Enemy._lava_boss_summon()` + `Main.spawn_lava_minion()` 给召唤物打 `lava_summon` meta | 原来怪海一冲上来几秒就把 12 点能量打满、boss 刚出场就被无限眩晕；提高门槛 + 放慢召唤 + 限制同时存活召唤物，让战斗有「先清怪充能、再抓眩晕窗口集火」的节奏 |
| `scripts/MapDefs.gd` `volcano`、`scripts/Main.gd` `_wave_opts()`、`scripts/Waves.gd` | 地图新增 `"no_mini_boss": true`，`_wave_opts()` 透传 `opts["no_mini_boss"]`；`is_mini_boss_wave(wave, opts)`、`boss_name()`、`plan()` 都尊重该开关 | 第三关第 5 波不再显示「⚠ 首领波」（下方开始 UI 同步恢复成普通波次），第 10 波也不再额外塞小首领护卫；前两关第 5 波行为不变 |
| `scripts/Enemy.gd` `_start_swim()`、`scripts/Main.gd` `register_ice_hole()` | 冰洞中心由「岸格与冰格中点」改为**第一格水面向湖内再推 0.45**（半径 ≈1.29 的冰洞与白冰碴环完整落在冰面内），同一入口以世界坐标键去重，只破一次冰 | 原中点正好压在岸线上，白冰碴环画到雪地上；第 10 波最多 4 只碎冰者从西侧同一破冰口入水会叠出夸张的异常破洞（红圈处）。实测西侧路线 `shore=(5,10) → water=(6,10) → hole=(-14.55, 0.8, 0.0)`，落在 `cell=(6,10)` 且距岸心 2.45 > 1.0+1.29 |
| `scripts/CloakModel.gd`（新增）、`scripts/Enemy.gd`、`data/EnemyData.gd` | 程序化 3D 兜帽斗篷刺客：深紫灰斗篷 + 无脸面罩 + 青蓝发光眼缝 + 银边披肩 + 弯匕首 + 尖摆；`_cloak_mats` 让辅助材质随 `_apply_cloak_visual()` 一起淡出 | 原先隐身怪只是一个半透明球，和其它程序化 3D 怪（火苗小鬼 / 炎岩巨魔等）风格脱节；`_update_tint()` 改为包一层、最后补回隐身透明度，避免状态染色把 alpha 冲成 1.0 |
| `scripts/LavaBossHeart.gd` | 晶心配色整体由紫转赤红（`HEART` 0.48/0.24/0.66 → 0.80/0.14/0.18，高光 / 深红 / 发光 / 点光源同步偏红），注释同步 | 贴火山熔岩环境；仍保留黑曜石、铜金弯角与熔岩裂纹，延续和 `LavaBossModel` 同一套造型语言 |
| `scripts/Enemy.gd` `_leak()` | 大首领（`BOSS` / `SNOWKING` / `VOLCANO_BOSS`）漏进水晶直接 `lose_life(GameState.lives)` 清空焰心；小首领（`MINI_BOSS` / `PINELORD`）扣 5 点并弹「水晶 -N!」 | 首领漏怪与杂兵拉开惩罚量级，避免首领冲进水晶只掉 1 点 |
| `scripts/Main.gd` `_force_speed_one()`、`play_lava_boss_heart_finale()`、`toggle_speed()`、`_start_heart_fusion()` | 熔心之主死亡瞬间强制 `game_speed = 1.0` + `Engine.time_scale = 1.0` 且过场中禁止切 2x；心脏抬升 / 弧线 / 俯冲放慢，抵达水晶后额外 1.45 秒慢慢融入晶核，**融合完成**才爆发净化光波并 `_purge_all_enemies()` 清全图 | 玩家常以 2x 打终章，心脏融合一闪而过；慢镜头 + 融合阶段让「心脏拯救世界」看得清，清怪时机也从抵达瞬间推迟到融合之后 |

**踩坑 / 验证**

- `Tower._process()` 在 `GameState.running == false`（休整 / 暂停）时直接 return，所以岩石封锁计时只在战斗中走；另加 `Main._clear_rock_seals()` 在收波与调试清场时清掉残留岩块，避免封塔带进下一波。
- `Enemy._update_tint()` 会整份覆盖 `albedo_color` / `emission`，隐身怪的 alpha 必须在其后补写，否则状态染色或减速会让它突然显形。
- 无头 `--import` 无解析错误；`smoke_test.tscn` → PASS；一次性 33 项断言探针（已删除）全 PASS：第三关第 5/10 波无小首领、火墙脚本不存在、能量 28 与召唤上限、心脏偏红、CloakModel 高度与透明度、大/小首领漏怪扣血、岩石封锁与收波清理、霜渊破洞坐标完全落在 `(6,10)` 冰面内、终章 2x→1x 与过场锁定倍速。
- `README.md` 同步结局 / 终章机制 / 脚本树与隐身怪图鉴说明。

---

## 2026-12-25（十七）毒瓶塔 DPS 下调 10%

**反馈**：「毒塔削10%的dps」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `data/TowerData.gd` `Kind.POISON` | `dmg` 9.0 → 8.1、`dot` 11.0 → 9.9 | 直伤与毒池同乘 0.9：Lv.1 直伤 6.3→5.67 DPS、毒池 11→9.9 DPS，总 DPS 精确 −10%；各等级 / 变异按乘算同步 −10%，造价 95 不变 |
| `README.md` | 基线数值同步为「毒瓶塔 8.1（+毒池 9.9/s）」 | 文档与实际一致 |

---

## 2026-12-25（十六）闪电塔 / 毒瓶塔解锁波次后移

**反馈**：「将闪电塔的解锁放在第7波，毒塔解锁放在第8波」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `data/TowerData.gd` `UNLOCK` | `Kind.TESLA` 5→7、`Kind.POISON` 6→8 | 闪电塔第 7 波起可建、毒瓶塔第 8 波起可建；其余塔（箭塔 / 炮塔 1、矿工 2、冰 3、喷火 4）不变 |
| `README.md` | 解锁节奏说明同步为「闪电塔第 7 波、毒瓶塔第 8 波」 | 文档与实际一致 |

**说明**：商店按钮的「未解锁 / 第 N 波 / tooltip」、建造拦截提示与波次结束的「新解锁」提示都实时读 `Tower.unlock_wave()` / `Tower.unlocked_at()`，没有写死波次，无需改 UI 或 Main。

---

## 2026-12-25（十五）首领介绍页每条技能下方加动态示意图

**反馈**：「页面每个技能下面可以加个动态画面进行说明」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/BossSkillDemo.gd`（新增） | `Control` + `_process()` 累计 `_t` 并每帧 `queue_redraw()`；`_draw()` 按 `demo_id` 分派 14 套纯 2D 循环动画 + 通用兜底 | 不依赖场景 / 贴图 / 资源；UI 继承 `CanvasLayer` 的 `PROCESS_MODE_ALWAYS`，介绍页暂停时动画照常播放 |
| `scripts/GameUI.gd` `_build_boss_intro()` | 卡片容器由 `VBoxContainer` 改为 `GridContainer(columns=2)`；面板高度 860→920（上下 ±460）；`_boss_intro_section()` 增参 `demo_id`，在说明文字下方挂 `BossSkillDemo` | 双列卡片适配 1600×900；每张卡片「编号 + 标题 + 说明 + 动态示意」 |
| `scripts/GameUI.gd` `_boss_intro_data()` | 每条机制加 `"demo"` 键：裂谷 `fog/ambush/aura/enrage`，霜渊 `entrance/snowball/blizzard/roll`，炎龙 `lava_immune/lava_summon/lava_stun/lava_p2/lava_erupt/lava_finale`，兜底 `generic` | 文案与动画一一对应 |
| `README.md` | 介绍页段补「每条技能下方有循环 2D 动态示意」及脚本树 | 文档同步 |

**各动态示意内容**

- 烬冠祭司：`fog` 三团白雾中怪只剩问号、出雾显形；`ambush` 进度条过半首领才从入口现身；`aura` 紫环脉冲、3 只小怪逐层变大变紫；`enrage` 血条跌半 → 红化 + 速度线 + 冒 3 只小兵。
- 雪人王：`entrance` 前半段蹲守、过半才动身；`snowball` 抛物线雪球命中 → 塔冰蓝 + 攻速条变慢；`blizzard` 半血冰环 + 5 只霜崽弹出 + 雪球 CD 环变快；`roll` 先卷身边 3 只 → 沿路滚到 1/2 标记、沿途再吞 3 只 → 炸开全放出。
- 熔心之主：`lava_immune` 两塔射击被护盾弹开；`lava_summon` 两条入口刷怪、击杀「+1」点亮 12 格能量；`lava_stun` 眩晕倒计时环 + 小怪冻结（暂停条）+ 左右塔跨屏集火；`lava_p2` 血条跌半 → 恢复无敌护盾 + 召唤物变大变橙 + 重甲出现；`lava_erupt` 红圈 1.5 秒倒计时 → 石臂抓岩浆团抛物线砸落 → 塔位清空可重建；`lava_finale` 沉入岩浆 → 心脏飞入水晶 → 净化光波清怪 → 恭喜通关。

**验证**（临时探针加载真实 `Main.tscn`；临时截图探针窗口模式 1600×900 实拍后均已删除）

- 三图第 10 波介绍页：4 / 4 / 6 张卡片各挂到对应 `demo_id`；暂停状态下等待 3 帧，所有示意图 `_t` 均递增（动画在暂停时照常推进）。
- 布局实测：卡片 558×218~293，示意图 482×92；双列内容高 421（裂谷）/ 496（霜渊）完全在滚动区 651 内，炎龙 724 仅需轻微滚动。
- 窗口实拍检查三图：标题 / 文案 / 示意图无重叠裁切；修正了「狂暴」顶栏文案与血条重叠、赐福光环越界、滚雪球 1/2 标签压怪点、半血二阶段触发过慢等问题。
- `smoke_test.tscn` → PASS。

---

## 2026-12-25（十四）第 10 波开战前弹出「首领机制介绍页」

**反馈**：「在每个第 10 波开始前需要弹出一个页面，用来介绍该图 boss 的技能机制」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/GameUI.gd` | 新增 `_build_boss_intro()` / `show_boss_intro()` / `hide_boss_intro()` / `boss_intro_visible()` + `_boss_intro_data()` / `_boss_intro_section()` | 全屏模态介绍页：首领名字 + 地图 / 波次 + 当前波实际属性行（生命 / 护甲 / 减速上限 / 击杀奖励）+ 逐条机制卡片（可滚动）；数值实时读 `EnemyData` 常量，三张图首领各有专属文案（烬冠祭司 / 雪人王 / 熔心之主），未知首领回退 `desc` |
| `scripts/GameUI.gd` `show_boss_intro()` | 打开时暂停游戏并记住打开前暂停状态；`_close_boss_intro()` 还原 | 阅读期间战场冻结；与变异三选一同一套暂停还原模式 |
| `scripts/GameUI.gd` `_popup_blocked()` | 把 `boss_intro_root.visible` 算作模态 | 打开时 `is_modal_open()` 为真，滚轮 / 点击不会漏到地图 |
| `scripts/Main.gd` `start_wave(skip_boss_intro := false)` | 真正开波前判断 `Waves.is_big_boss_wave(GameState.wave + 1)`：是则调用 `ui.show_boss_intro(big_boss_kind(_wave_opts()), next_wave, _wave_opts())` 并直接 return | 每 10 波（第 10 波 / 无尽每 10 波）点开始只弹介绍页：不暂停解除、不置 `wave_active`、不改波次；确认按钮回调 `start_wave(true)` 才开波 |
| `scripts/Main.gd` | `_unhandled_input`：ESC 先关介绍页（`ui.hide_boss_intro()`）；P 键与 `toggle_pause()` 在介绍页打开时忽略；`_tick_soak()` / `debug_jump_wave()` 调 `start_wave(true)` 跳过介绍页 | 防止 ESC / P 在弹窗背后解除暂停；性能压测与跳波测试不被拦截 |
| `scripts/GameUI.gd` 介绍页底部 | 「返回整备 (ESC)」只关闭不开波；「开始战斗」关闭后 `main.call("start_wave", true)` | 玩家可先回去补塔 / 调整阵型，确认后才开战 |
| `README.md` | 操作表「开始第 N 波」行 + 首领机制段补充介绍页说明 | 文档与实际流程一致 |

- 非首领波（含第 5 波小首领）与测试直跳不弹介绍页；第 10 波常规出怪队列、迷雾、喷发波等逻辑不变。
- 介绍页文案中的血量按 `EnemyData.hp × Waves.hp_scale(wave, opts)` 计算当前波实际值，奖励按 `Waves.reward_scale(wave)` 取整，与真正生成敌人一致。

**验证**（临时探针 `tools/_tmp_boss_intro.*` 加载真实 `Main.tscn`，分别切 rift / frost / volcano，已删除）

- 第 5 波（小首领）直开：不弹介绍页、不暂停、`wave_active=true`。
- 第 10 波：点开始 → 介绍页显示并暂停、`GameState.wave` 仍为 9、`wave_active=false`、`is_modal_open()=true`；
  标题 / 条目数正确：裂谷「烬冠祭司」4 条、霜渊「雪人王」4 条、炎龙「熔心之主」6 条；属性行无未格式化占位符。
- 返回整备（ESC 同路径）：关闭页面、恢复不暂停、不开波。
- 再次开始 → 确认「开始战斗」：页面关闭、恢复不暂停、`GameState.wave=10`、`wave_active=true`、队列含对应首领；
  裂谷白雾 3 团；介绍页打开时调用 `toggle_pause()` 被拦截（仍保持暂停）。
- `debug_jump_wave(10)` 直跳：跳过介绍页直接开战。
- `smoke_test.tscn` → PASS。

---

## 2026-12-25（十三）所有首领召唤的怪击杀不掉金币

**反馈**：「所有 boss 召唤的怪死亡不会有金币掉落」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/Enemy.gd` `_summon_guards()` | `_init_enemy(...)` 的 `reward_override` 由 `-1` 改为 **`0`** | 裂角斧手 / 烬冠祭司 / 霜松 / 雪人王半血召唤的援军 `reward = 0`，死亡只计击杀数、不加金币 |
| `scripts/Enemy.gd` `spawn()` | 末尾增加可选参数 `reward_override: int = -1` 并转交 `_init_enemy()` | 允许调用方指定奖励，默认行为不变（普通波次怪、精英 `giant ×1.5` 仍按原奖励结算） |
| `scripts/Main.gd` `spawn_lava_minion()` | `e.spawn(..., speed_mul, 0)` | 熔心之主（含二阶段）的召唤物同样 `reward = 0` |
| `README.md` 援军来源 | 注明所有首领召唤物 `reward = 0`、不给击杀金币 | — |

- 分裂怪死亡分裂出的小兵本来就传 `reward_override = 0`，不受影响；精英词条 `giant` 的 ×1.5 乘在 0 上仍为 0。
- 击杀数 `total_kills` 与熔心之主的水晶能量累积（`notify_minion_killed`）逻辑保持不变，只是不再掉金币。

**验证**（临时探针加载真实 `Main.tscn`、frost 第 10 波；已删除）

- 雪人王半血：实际新增 5 只霜崽，`reward = [0, 0, 0, 0, 0]`；其中一只被击杀后 **金币增量 = 0**。
- 霜松半血：实际新增 7 只霜崽，`reward` 全为 0。
- 熔心之主 `spawn_lava_minion(GRUNT)`：生成 1 只，`reward = 0`。
- 普通波次怪（`debug_spawn_at(GRUNT)`）`reward = 7`（第 10 波正常奖励），未受影响。
- `smoke_test.tscn` → PASS。

---

## 2026-12-25（十二）雪人王滚雪球：距离改为全路线 1/2，滚动途中沿途卷入路径上所有怪物

**反馈**：「变更：雪人王 · 滚雪球距离全地图的 2 分之一路点，雪球路径上的所有怪物都可以被卷入雪球中」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `data/EnemyData.gd` | `ROLL_PATH_RATIO` 1/3 → **0.5** | 向前滚的路点数 ≈ 整条路线路点数的 1/2；终点仍卡在 `size - 2`（不会滚到基地前最后一格） |
| `data/EnemyData.gd` | 新增 `ROLL_PICKUP_RADIUS := 2.6` | 滚动途中沿途吸附半径（路径中心线附近约 1.3 格内的所有怪物都卷入） |
| `scripts/Enemy.gd` | 新增 `_pickup_on_path()`，在 `_roll_move()` 每帧移动后调用 | 滚动途中把路径上碰到的**所有怪物**一并卷入：不限种类（首领 / 飞行 / 碎冰者 / 隐身 / 水面下的都收）、不限数量；只排除自己、已死亡、已被卷和 hp≤0 的 |
| `data/EnemyData.gd` 描述 / `scripts/MapDefs.gd` hint / `README.md` | 同步「滚约 1/2 路线、沿途卷入路径上所有怪物」与新增常量 | 图鉴、关卡提示与文档一致 |

- 聚球阶段（雪人王身边最多 3 只普通小怪、1.2 秒）规则保持不变；沿途吸附是滚动阶段新增的第二段规则。
- 沿途吸附不再受 `ROLL_MAX_GUESTS` 限制，球体体积随卷入数量继续变大。

**验证**（临时探针加载真实 `Main.tscn`、frost 第 10 波；探针已删除）

- 常量：`ROLL_PATH_RATIO=0.5 / ROLL_PICKUP_RADIUS=2.6 / ROLL_MAX_GUESTS=3`。
- 滚雪球：主路线 `path_world.size()=35`，实算 18 步（`round(17.5)`）→ `_roll_wp` 19 个路点，进入滚动。
- 沿途吸附：在路径上放置 4 只不同类型怪（小兵 / 霜松（首领）/ 霜崽 / 护盾怪）并冻结移动，
  雪球滚过时 **4/4 全部被卷入**（同一帧/多帧累计客数达到 4 > 聚球上限 3），滚完正常释放、
  `_roll_state` 回到 0。首领与霜崽都被收进，验证了「所有怪物、不限数量」。
- `smoke_test.tscn` → PASS。

---

## 2026-12-25（十一）霜渊首领加强：雪球减速 −60%、雪人王召唤 5 霜崽、滚雪球滚 1/3 路线、霜松召唤 7 霜崽

**反馈**：「雪人王：雪球命中后塔攻速 −60%，召唤 5 只霜崽，滚雪球向前滚大约整张地图的三分之一路点
（不会滚到终点前最后一格）。霜松：召唤 7 只霜崽」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `data/EnemyData.gd` | `SNOWBALL_SLOW` 0.35 → **0.60** | 雪球命中后塔攻速 ×0.40（−60%），仍持续 5 秒、不叠乘（取最强并刷新时间） |
| `data/EnemyData.gd` | `SNOWBALL_SUMMON` 2 → **5** | 雪人王半血「暴雪」召唤 5 只霜崽（仍走剩余路径，血量按当前波成长 ×0.6） |
| `data/EnemyData.gd` | `ROLL_POINTS := 5` → **`ROLL_PATH_RATIO := 1.0 / 3.0`** | 滚雪球距离改为按整条路线路点数取约 1/3，不再写死 5 个路点 |
| `data/EnemyData.gd` | `PINE_SUMMON` 2 → **7** | 霜松半血「扎根」召唤 7 只霜崽 |
| `scripts/Enemy.gd` `_begin_roll()` | `steps = max(round(path_world.size() × ROLL_PATH_RATIO), 1)`，落点仍 `mini(from + steps, size - 2)` | 雪人王剩余路点向前滚约 1/3；终点仍卡在倒数第二个路点，不会把怪送到基地门口 |
| `data/EnemyData.gd` / `scripts/MapDefs.gd` hint / `README.md` | 描述同步新数值与滚动比例 | 图鉴与关卡提示一致 |

**验证**（临时探针加载真实 `Main.tscn`、地图 frost、第 10 波；探针已删除）

- 常量：`SNOWBALL_SLOW=0.60 / SNOWBALL_SUMMON=5 / PINE_SUMMON=7 / ROLL_PATH_RATIO=0.3333`；
  雪人王半血实际新增 **5** 只霜崽，霜松半血实际新增 **7** 只霜崽。
- 滚雪球：霜渊主路线 `lanes[0]` 34 格、`path_world.size()=35`，`round(35/3)=12` 步 →
  `_roll_wp` 13 个路点（含起点），`_roll_state=2` 进入滚动；落点仍被 `size - 2` 夹住，不会滚到路线终点（基地）。
- `smoke_test.tscn` → `PASS`。

---

## 2026-12-25（十）白雾团数 4 → 3

**反馈**：「白雾改成 3 个」。

- `data/EnemyData.gd`：`FOG_BANK_COUNT` 4 → **3**；半径仍 6.6（约 3.3 格）、铺设区间仍 30%~72%；
  每路线仍采 4 个候选点，按路线平摊上限（两条路线 2+1，不会全挤在一侧）。
- `README.md` 与 `scripts/Main.gd` 注释同步为 3 团 / 两路 2+1。
- 验证：临时探针 40 次布局全部稳定铺出 3 团，分布为两路 1+2（22 次）/ 2+1（18 次），
  覆盖路线格 22~26 / 66（4 团、半径 6.6 时为 30~33）；`smoke_test.tscn` → PASS。探针已删除。

---

## 2026-12-25（九）白雾范围再放大三分之一：半径 5.0 → 6.6

**反馈**：「再次变大 3 分之 1」。

- `data/EnemyData.gd`：`FOG_RADIUS` 5.0 → **6.6**（约 2.5 → 3.3 格，5.0 × 4/3 ≈ 6.67，取 6.6；
  团数仍 4、铺设比例仍 30%~72%）。`FogBank.gd` 直接读该常量，表现与判定一起变。
- `README.md` 白雾描述同步为每团约 3.3 格。
- 验证：临时探针 40 次布局全部稳定铺出 4 团（`radius=6.6`），覆盖路线格 30~33 / 66
  （上一版 20~22）；`smoke_test.tscn` → PASS。探针已删除。

---

## 2026-12-25（八）白雾范围再放大：半径 4.2 → 5.0

**反馈**：「白雾范围再变大一点」。

- `data/EnemyData.gd`：`FOG_RADIUS` 4.2 → **5.0**（约 2.1 → 2.5 格，覆盖面再 +42%）；团数仍 4、
  铺设比例仍 30%~72%。`FogBank.gd` 直接读该常量，表现与判定一起变。
- `README.md` 白雾描述同步为每团约 2.5 格。
- 验证：临时探针 40 次布局全部稳定铺出 4 团（`radius=5.0`），覆盖路线格 20~22 / 66（上一版 18~20）；
  `smoke_test.tscn` → PASS。探针已删除。

---

## 2026-12-25（七）裂谷大首领白雾加强：2 → 4 团、每团半径 3.4 → 4.2

**反馈**：「加强一下白雾被动，存在四团白雾，同时白雾范围扩大一点」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `data/EnemyData.gd` | `FOG_BANK_COUNT` 2 → **4**；`FOG_RADIUS` 3.4 → **4.2**（约 1.7 → 2.1 格） | 白雾从两团变四团，每团覆盖面更大 |
| `data/EnemyData.gd` | `FOG_RATIO_MIN` 0.38 → **0.30**（`MAX` 仍 0.72）；新增 `FOG_SAMPLES_PER_ROUTE := 4` | 中段区间拉宽才放得下四团，仍不贴入口也不贴家；每条路线在区间内等分取 4 个候选点 |
| `scripts/Main.gd` `_spawn_fog()` | 候选点按路线等分采样后随机打乱，贪心挑出 4 个间距 ≥ `FOG_RADIUS × 1.7` 的点；按路线平摊上限（两路图 = 每路 2 团） | 保证 4 团不会全挤在同一侧或叠成一团 |
| `scripts/FogBank.gd` | 半径改为直接读 `EnemyData.FOG_RADIUS`（原来自带一份 `const RADIUS := 3.4`） | 修掉「判定半径改了、画面还是旧值」的隐患，半径只留一个来源 |
| `README.md` | 白雾描述同步为 4 团 / 每团约 2.1 格（两路各 2 团） | — |

**验证**（临时探针加载 `Main.tscn`、裂谷第 10 波连续生成 20 次雾布局后已删除）

- 20/20 次都铺出 4 团；每团 `radius=4.2` 且在 `fog` 组内，实际覆盖路线格 18~20 / 66（两路合计）。
- 临时探针里还发现拉取远端新提交后本地 `.godot/global_script_class_cache.cfg` 没收录
  `LavaBossHeart`，`Main.gd` 会报未声明；用 `--headless --editor --quit` 刷新类缓存后恢复正常
  （`.godot` 不入库，编辑器打开项目会自动重建）。
- `smoke_test.tscn` → PASS；`--headless --quit` 启动无报错。

---

## 2026-12-25（六）熔心之主「先手抓岸 → 再出身体」两段登场，终章击杀后直出恭喜通关

**反馈**：「boss出场是先手先出来抓住陆地，然后出来，并且打完boss不应该有遗物选择，而是直接恭喜通关」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/LavaBossModel.gd` | 新增 `set_hands_only(root, hands_only)` 与 `_set_meshes_visible_except()` | 登场第一段只显示两只石拳的 28 个网格，躯干 / 头骨 / 手臂其余段全部隐藏；第二段恢复全身 |
| `scripts/Enemy.gd` | `_animate_lava_boss_emerge()` 拆成两段（0~48% 双拳，48%~100% 躯干）；新增 `_place_lava_boss_hands()` | 登场前把双拳预置到**湖心岩浆里**（局部 x=±1.45·s，而非岸地休息位 ±3.235·s）；第一段 0~42% 在湖心垂直抬出岩浆面（峰值全局 y≈2.30，高于熔岩面 0.87），42~74% 悬在上方横移到两岸正上方，74~100% 加速下砸扣住岸地；随后躯干升起，`hand.position.y = -_body.position.y` 把手掌钉在岸地不动 |
| `scripts/Enemy.gd` | `_init_enemy()` 增加 `_hands_grabbed` / `_body_breakout` 状态并初始化只显双拳 | 配合两段演出，完成前一直不可锁定 |
| `scripts/Main.gd` | 熔心之主 `emerge` 1.9 → **2.2**；`_play_boss_eruption()` 加第 4 柱（约 1.05s 湖心二次喷发），侧柱对齐双拳破浆的湖面坐标 | 前 3 柱顶出双拳抓岸，第 4 柱正好配合躯干破浆 |
| `scripts/Main.gd` | `_end_wave()` 第十波遗物分支加 `MapDefs.next_id(map_id) != ""` | 前两章第十波仍选完遗物自动切章；终章打完熔心之主不再弹三选一，心脏融合 + 光波清场后直接弹「恭喜通关 · 黎明降临」 |

**踩坑**

- `_set_meshes_visible_except()` 第一版按「从网格沿父链回溯、到 `node` 为止」判断是否在手部子树内，递归到 `hand` 节点本身时循环在 `cur == node` 就退出，永远检查不到 `keep.has(hand)`，结果连两只石拳也一起被隐藏了。改成向下递归时传 `in_keep` 标志（`in_keep or keep.has(node)`），在遍历 `hand` 的子网格时直接继承 `true`。
- 手掌钉岸要补偿的是 `_body.position.y`（相对 boss 的位移），不是 `global_position.y`：boss 格的世界 y 本身约 0.8（岸地高度），所以第二段手掌 global y 应稳定在 `boss.global_position.y` 而不是 0。

**验证**（Godot 4.7.2）

- 无头两段登场探针：`T_HANDS torso_visible=0 hand_meshes_visible=56`（两只手共 56 个网格全显、躯干 0）→ `T_BODY torso_visible=56 hand_meshes_visible=56 hand_y=0.8`（与 boss 岸地 y 一致，躯干上升时手掌不动）；双拳从湖心局部 x=4.93 的岩浆里破浆（不在岸地），抬升至全局 y≈2.30（高于熔岩面 0.87），再横移到岸上休息位 x≈11.0 并拍下至 y=0.80；`LAVA_HANDS RESULT: PASS`。
- `T_WIN cards_visible=false end_visible=true title=恭喜通关 · 黎明降临 enemies=0 empowered=true`；`E RESULT: PASS [truetruetruetruetrue]`。
- 非无头预览确认第一阶段画面只有两只石拳从岩浆中伸出，无多余身体部件；`smoke_test.tscn` → PASS。

---

## 2026-12-25（五）熔心之主登场 / 二阶段 / 死亡收手 / 心脏光波清场的四项修正

**反馈**：「第三关 boss 应该随着巨大的火山喷发从岩浆里出来，死亡时手也得动，不然穿模了，进入第二阶段时，应该直接结束可被攻击状态，心脏融合进入水晶时，爆发一道光波直接清楚地图上所有怪，然后提醒恭喜通关」。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/Main.gd` | `_spawn_next()` 给熔心之主传 `emerge=1.9`；新增 `_play_boss_eruption()` | 登场时三柱错峰 `LavaEruption.setup_wave`（主柱 1.35 倍）+ 大冲击环 / 爆闪 / 飘字 / 镜头震动，首领随火柱破浆升起 |
| `scripts/Enemy.gd` | `_animate_lava_boss_emerge()`、`_init_enemy()` / `_tick_lava_boss()` 配合 | 破浆期间身体沉在湖面下并隐藏，1.9 秒内 ease-out 顶出，期间不可锁定、不召唤；完成后才显示血条与标记 |
| `scripts/LavaBossModel.gd` | 抽出 `_drive_arm()`；新增 `pose_arm_retract()` / `retract_arms()` | 复用两骨 IK，把撑在两岸石台上的石拳收回到湖面上方并曲臂 |
| `scripts/Enemy.gd` | `_sink_into_lava()` 先 `tween_method(_retract_arms_on_sink, 0→1)` 再延迟 0.70s 下沉 | 拳头离开岸地后身体才下沉，避免石拳穿透岩石地形 |
| `scripts/Enemy.gd` | `_on_half_hp()` 熔心之主分支补 `_volcano_stunned=false` / `_volcano_stun_timer=0` / `_volcano_kills=0` | 半血进入二阶段立即结束眩晕可攻击窗口、恢复无敌，并同步标记与飘字「二阶段 · 恢复无敌!」 |
| `scripts/Main.gd` | `_absorb_boss_heart()` 调 `_play_victory_light_wave()` + `_purge_all_enemies()` | 心脏融合时白金光环铺满全图，直接结算所有残存敌人（不吃无敌/护盾/隐身），弹出「恭喜通关!」飘字与提示 |
| `scripts/GameUI.gd` | `show_end(true)` 标题 | 改为「恭喜通关 · 黎明降临」 |

**踩坑**

- 死亡收手不能只靠整体下沉：石拳静止时压在湖南侧岸地（y=0、x≈±3.235*s），直接把 boss 往下移会让拳头从岸地岩石里穿过去；必须先按 IK 收臂再开始下沉。
- `_die()` 已调用 `_cancel_lava_throws()` → `clear_throws()` 把双臂复位到静止姿势，所以收臂补间从该姿势起算正好衔接；`_dying` 期间 `_animate_lava_boss()` 不再运行，不会覆盖收臂姿态。
- 光波清场用 `e.call("_die")` 而不是 `take_damage(1e9)`：后者会吃 `is_lava_boss_immune()` / 护盾 / 隐身判定，直接 `_die()` 才能保证无条件净化；循环前先查 `_dying`，防止「连锁爆破」把同一只怪结算两次。

**验证**（Godot 4.7.2 无头综合探针 + 回归）

- `T_EMERGE erupt_nodes=1 body_visible=false emerge_left=2.0 immune=true` → `T_EMERGED body_visible=true`。
- `T_PHASE2 stunned=false immune=true enraged=true status=二阶段 · 能量 0/12`。
- `T_SINK` 石拳 x 从 11.02 收到 6.48，boss y 0.80 → −0.04（持续下沉中）。
- `T_FINALE enemies_left=0 empowered=true info_hold=4.0 cards_visible=true`；`V RESULT: PASS [truetruetruetruetrue]`。
- `smoke_test.tscn` → PASS；临时探针已清理。

---

## 2026-12-25（四）终章 boss 死亡演出：缓慢沉入岩浆 → 3D 心脏升起 → 融合强化水晶

**反馈**：「第三关 boss 死亡后应该慢慢的沉入岩浆，然后 boss 的心脏从底下出来最终强化水晶，并且拯救世界；心脏如图所示，改成 3d 模型，不能与图完全一样，结合第三关 boss 的模型做」。

**设计**：心脏不照搬像素图，而是用 `LavaBossModel` 的造型语言重新组合 —— 紫晶双瓣与淡紫高光、黑曜石背甲与棱刺、铜金弯角和爪箍、Y 形熔岩裂缝与炽热核心、两侧小晶刺与尖底晶柱；既保留参考图的「双角紫心 + 红核 + 侧刺 + 底尖」，又和第三关骷髅熔心之主是一套东西。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/LavaBossHeart.gd`（新增） | `build(s)` / `animate(root, t)` | 程序化 3D 心脏：低面数紫晶心体、黑曜石暗边、铜角金箍、熔岩裂纹 + 核心紫红光、点光源脉动 |
| `scripts/Enemy.gd` | `_die()` 分派到 `_sink_into_lava()` | 熔心之主不再 0.18s 缩没：2.55s 缓缓下沉并微倾，沿途翻岩浆泡，结束后才 `queue_free`；开场通知 Main 启动心脏过场 |
| `scripts/Main.gd` | 新增 `play_lava_boss_heart_finale()` / `_spawn_boss_heart()` / `_absorb_boss_heart()`；`_finale_active` | 2.05s 后心脏破浆升起 → 划弧飞向基地水晶 → 融合：多层紫金光环 + 水晶强化 + 回补最多 5 点焰心；过场期间暂停波次结算，结束后才走第 10 波遗物 / 通关流程 |
| `scripts/GameGrid.gd` | 新增 `_home_light`、`crystal_world_position()`、`empower_crystal()` | 水晶簇放大 1.28/1.38/1.28、光环与点光源转紫金并提亮，给「强化水晶」明确的视觉落地 |
| `scripts/GameUI.gd` | `show_end(true)` 文案 | 通关结算点明熔心之主心脏与水晶融合、世界得救 |
| `README.md` | 结局、切图说明与文件树 | 同步终章演出与新增脚本 |

**踩坑**

- Godot 4.7 的 `Tween` 没有 `tween_callable()`，要用 `tween_callback(Callable)`。
- 补间链里不能先 `tween_callback(_spawn_boss_heart)` 再 `tween_property(_heart_node, ...)`：链条构造时 `_heart_node` 还是 `null`（回调要到运行时才执行），属性会被整个跳过。改成先建好心脏、藏在湖面下（`visible = false`），再构造绑定该节点的补间链，2.05s 时显示并播放破浆特效。
- boss 一死就从 `"enemies"` 组移除，`Main._process` 会立刻判定波次结束、弹出遗物并可能切章；用 `_finale_active` 挡住 `_end_wave()`，过场末尾再放行，避免演出和结算抢拍。
- `Fx.bolt_burst()` 的第 4/5 个参数是 `size` / `duration`，不是 `count` / `radius`；按 4.0 / 0.55 调到与水晶尺寸相称。

**验证**（Godot 4.7.2）

- `--headless --import`：全局类 `LavaBossHeart` 注册成功，无脚本解析报错。
- 临时无头过场场景（火山图第 10 波 spawn 熔心之主后 `_die()`）：`T0 final_active=false` → 下沉位移 −4.0 → 心脏可见 → `crystal_empowered=true` → `_finale_active=false` 且第 10 波遗物面板弹出；`FINALE RESULT: PASS`。
- 非无头对照预览：心脏与骷髅熔心之主并排渲染，确认紫晶双瓣、双角、熔火核心、黑曜石背甲与侧刺清晰可读；`smoke_test.tscn` → PASS。临时探针文件已清理。

---

## 2026-12-24（五）难度回补：波次斜率 0.35 → 0.36、霜渊 / 炎龙 `hp_mul` 1.15/1.30 → 1.40/1.76

**反馈**：「有点太简单了，而且强化卡是可以在后续地图生效的，后续地图的怪应得到一定的加强」。

**定位**：上一版（四）把 `HP_SCALE_STEP` 从 0.75 压到 0.35 后，全箭塔基准脚本在三张图分别剩
6 / 13 / 17 命（多种子裂谷 4~12 命）—— 裂谷（17 塔位）已经贴着终波上限，但霜渊（26 塔位 +
2 张跨关遗物）和炎龙（20 塔位 + 4 张跨关遗物）明显偏松。`hp_mul` 本来就是给跨关遗物补的难度，
这次按「带进来的遗物张数」往上抬，同时把全局斜率小幅回调，让三张图压力回到同一量级。

**改动**

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/Waves.gd` | `HP_SCALE_STEP` 0.35 → **0.36** | 第 1/3/5/10 波系数 ×1.0 / ×1.72 / ×2.44 / ×4.24（比上一版每波硬约 2%）；裂谷终波有效血 4.55 万 → **约 4.64 万** |
| `scripts/MapDefs.gd` | 霜渊 `hp_mul` 1.15 → **1.40** | 终波最终系数 ×4.7725 → **×5.936**（+24%），补偿 2 张跨关遗物 + 比裂谷多 9 个塔位 |
| `scripts/MapDefs.gd` | 炎龙 `hp_mul` 1.30 → **1.76** | 终波最终系数 ×5.395 → **×7.4624**（+38%），补偿 4 张跨关遗物，仍受熔岩喷发拆台制约 |
| `README.md` / 头注释 | 同步斜率、三图最终系数、`hp_mul` 说明与基准结果 | — |

跨关遗物本身仍照常生效（`GameState.carry_relics` 不改）—— 后续地图只通过 `hp_mul` 加强怪物。
裂谷单波有效血量估算（不含精英词条）：496 / 843 / 2,478 / 4,189 / 10,658 / 11,427 / 15,719 /
20,656 / 26,234 / **46,441**。

**验证**（无头 Godot 4.7.2，真实 `Main.tscn`，全箭塔自动对局脚本，4 个随机种子 1~4；
霜渊预置 2 张跨关遗物（箭术精通 + 锐化弹头），炎龙预置 4 张（箭术精通 ×2 + 锐化弹头 ×2））

| 地图 | 剩余生命（种子 1 / 2 / 3 / 4） | 结果 |
| --- | --- | --- |
| 裂谷 | 3 / 6 / 10 / 4 | 4/4 过关 |
| 霜渊（`hp_mul` 1.40） | 11 / 9 / 15 / 19 | 4/4 过关 |
| 炎龙（`hp_mul` 1.76） | 11 / 13 / 4 / 4 | 4/4 过关 |

- 临界值记录（防止再往上调时误判）：霜渊 `hp_mul` 1.42 → 3/4 过（种子 3 终波被清空）、
  1.45 → 种子 3 第 5 波就崩；炎龙 1.85（0.40 斜率）直接失败；裂谷斜率 0.38 起 3 个种子里 2 个
  终波被清空。也就是说三张图的终局都还贴着「塔位打满的输出上限」，这是刻意留的最后一档难度；
  如果仍嫌简单，优先再调大霜渊 / 炎龙 `hp_mul` 或 `HP_SCALE_STEP`，塔数值不用动。
- 说明：终波结果对随机种子较敏感（同一配置不同种子可能是剩 3 命或满血），判断松紧要看多种子，
  不要凭单次对局下结论。
- `smoke_test.tscn` → PASS；`--headless --quit` 启动无报错；临时探针脚本与场景已删除。

---

## 2026-12-24（四）塔怪强度复核：波次血量斜率 0.75 → 0.35、开局金币 300 → 400、终波首领减负

**反馈**：「再比较一下塔的强度与怪的强度，我发现我打不过」。

**对比（改前：`HP_SCALE_STEP=0.75`、`START_GOLD=300`、终波 7 只额外重甲 + 1900 血首领 + 虚空赐福每层 +25% 血）**

| 波次 | 裂谷总有效血量（含护甲） | 每波击杀奖励 | 开波前累计金币 | 说明 |
| --- | --- | --- | --- | --- |
| 1 | 496 | 56 | 300 | 热身 |
| 2 | 1,085 | 73 | 356 | — |
| 3 | 3,602 | 197 | 429 | 7 座 Lv.1 箭塔（纸面 132 DPS）已开始漏怪 |
| 4 | 6,546 | 284 | 626 | 11 座 Lv.1 箭塔仍被 28 只怪压穿 |
| 5 | 17,471（第 4 波 ×2.67） | 562 | 910 | 小首领 + 4 重甲 + 隐身怪；1 只 Lv.1 塔只有 18.85 DPS |
| 6 | 19,385 | 543 | 1,472 | — |
| 7 | 27,360 | 646 | 2,015 | — |
| 8 | 36,675 | 743 | 2,661 | — |
| 9 | 47,330 | 835 | 3,404 | 裂谷 17 塔位此时才刚好全满级强化 |
| 10 | **96,644**（第 9 波 ×2.04） | 1,366 | 4,239 | 收入只涨 24%，血量翻倍 |

- **塔的纸面上限**：裂谷 17 个塔位，最理想的单体塔（箭塔 Lv.3 + 裂空箭 +35%）也只有
  81.96 DPS/座，17 座合计 **约 1,393 DPS**（满配 3,332 金，第 9 波才买齐）；之后收入再多
  也没有塔位可花。实际输出还要打折：塔的射程能覆盖的路段有限（第 1~2 波只有 5~7 座塔）、
  所有塔默认集火最靠前目标导致飞行中的箭大量打空、精英词条（第 10 波 37.5% 概率、最多 2 条）
  和首领强化还会把有效血量继续抬高。
- **怪的曲线上限**：每只怪血量 ×(1+0.75·(w-1))，数量本身也随波次增加，所以单波总血量是
  近似平方增长；第 10 波再加 1 只大首领 + 1 只小首领 + 7 只额外重甲，直接翻倍。
- **结论**：旧数值是按「纸面 DPS」配的，没算射程覆盖率与集火损耗；终波 9.66 万血对
  1,393 的塔位上限（实际有效输出约六成），即使全程不失误也打不过。用小怪/塔位/难度实机
  自动对局（见下）复现：旧配置下全箭塔脚本在第 4~5 波就把 20 条命耗光。

**改动**（不动本轮已调好的塔价 / 塔伤害 / 矿工收益）

| 文件 | 改动 | 作用 |
| --- | --- | --- |
| `scripts/Waves.gd` | `HP_SCALE_STEP` 0.75 → **0.35** | 第 1/3/5/10 波血量系数变为 ×1.0 / ×1.7 / ×2.4 / ×4.15；终波血量 9.66 万 → **约 4.55 万**（-53%），中前期也同步松一档 |
| `scripts/Waves.gd` | 大首领波额外重甲 `clampi(n-3, 2, 8)` → **`clampi(n/3, 2, 4)`** | 第 10 波重甲 14 → 10 只（额外 7 → 3 只），第 5 波小首领波仍 2 只；无尽每 10 波最多 4 只 |
| `scripts/GameState.gd` | `START_GOLD` 300 → **400** | 只补前 2 波铺塔；中后期塔位封顶后不再改变收支上限 |
| `data/EnemyData.gd` | 大首领「烬冠祭司」`hp` 1900 → **1600**；`EMPOWER_HP` 0.25 → **0.15** | 终波双首领更可集火；虚空赐福每层生命上限 +25% → +15%（3 层从 +75% 降到 +45%），同步改描述文案 |
| `README.md` / `data/EnemyData.gd` 注释 | 同步新系数、终波血量、首领血、开局金币与虚空赐福文案 | — |

改后裂谷单波有效血量估算（不含精英词条）：496 / 837 / 2,449 / 4,129 / 10,483 /
11,223 / 15,421 / 20,245 / 25,693 / **45,455**；开局累计金币 400 起。

**验证**（Godot 4.7.2 无头、真实 `Main.tscn` 自动对局 + `smoke_test`）

- 临时自动对局脚本：读实际金币收入，按「先铺满塔位→升级→选裂空箭→贪心选卡」全箭塔，
  覆盖评分选塔位（优先补没塔覆盖的路径格），固定随机种子，`Engine.time_scale=10` 跑到胜负。
- 改前同款脚本：裂谷第 4~5 波 20 命耗尽；只改 `HP_SCALE_STEP=0.4` + 开局 400 时，
  第 10 波带 12 命进场仍被终波打光（证明终波需要单独减负）。
- 最终配置结果（均为 `WIN`）：
  - 裂谷（无遗物、从零开局）：剩 **6 命**，漏 14（前 9 波共漏 4、终波漏 10），击杀 487，
    终局 17 座 Lv.3 + 裂空箭（第 5 波后 1 张卡）。
  - 霜渊（模拟跨关带 2 张：箭术精通 + 锐化弹头）：剩 **13 命**，漏 7，击杀 577，26 座满级满变异。
  - 炎龙洞穴（模拟跨关带 4 张：箭术精通 ×2 + 锐化弹头 ×2）：剩 **17 命**，漏 3，击杀 619，
    20 座满级满变异（喷发拆掉的塔由脚本自动补回）。
- 验证用的临时脚本 / 场景已删除；`smoke_test.tscn` → `PASS`、`--headless --quit` 启动无报错。
- 说明：脚本只验证「全箭塔这个基准打法能通关」，不替代手感；如果实机仍嫌难，优先再调
  `HP_SCALE_STEP`（改小）或 `START_GOLD`（改大），塔数值不用跟着动。

---

## 2026-12-24（四）塔的售价与数值复核：箭塔基准、闪电/喷火/矿工调价、灼烧随等级成长

**反馈**：「塔的强度和售价不符」——逐塔核算裸塔 DPS/金后发现五处明显偏离设计。

**核算（改前，裸塔、无卡牌、0 暴击、0 护甲，DPS = `dmg × rate`）**

| 塔 | 改前造价 | L1 DPS | L1 DPS/金 | 问题 |
| --- | --- | --- | --- | --- |
| 箭塔 | 50 | 18.85 | 0.377 | 全游性价比锚点，其余塔都显得贵 |
| 炮塔 | 85 | 17.98 | 0.212 | 贵 70%、单目标还比箭塔低 5%，只换来 1.6 半径 55% 溅射 |
| 冰塔 | 70 | 9.45 | 0.135 | 单目标恰好是箭塔的一半，价格却贵 40% |
| 闪电塔 | 100 | 16.15 | 0.161 | 最贵，单目标比箭塔低 14%；4 目标链式才 0.646 |
| 喷火塔 | 90 | 9.0 直伤 / 22.0 含灼烧 | 0.100 / 0.244 | L1 含灼烧压过箭塔，但灼烧固定 13 不随等级长，L3 总 DPS 只有箭塔的 69% |
| 毒瓶塔 | 95 | 6.3 直伤 / 17.3 含毒池 | 0.066 / 0.182 | 毒池不吃攻速成长，L3 每金反而比 L1 低 8% |
| 矿工塔 | 85 | 6.0 | 0.071 | L1 回本 142s（≈2.4 分钟开波时间）尚可，但富矿脉变异后回本反超 |

另外升级公式 `造价 × 0.85 × 当前等级` 下满级共花 3.55× 造价换 3.22× DPS，**满级每金 DPS 反而比 Lv.1 低 9%**，和文件头写的「满级只比 Lv.1 高 10~20%」相反。

**改动**（`data/TowerData.gd`、`scripts/Tower.gd`）

| 塔 | 造价 | 单发伤害 | 其他 | 改后 L1 DPS/金 |
| --- | --- | --- | --- | --- |
| 箭塔 | 50 → **55** | 13（不变） | — | 0.343（新基准） |
| 炮塔 | 85 → **75** | 29 → **31** | 溅射 1.6 / 55% 不变 | 0.256（2 目标 0.397） |
| 冰塔 | 70 → **65** | 9 → **12** | 减速 22%、溅射 1.9 / 55% 不变 | 0.194（3 目标约 0.407） |
| 闪电塔 | 100 → **95** | 19 → **20** | 链式 4 目标满额不变 | 0.179（4 目标 0.716） |
| 喷火塔 | 90 → **85** | 5（不变） | 灼烧 13 → **12**/s，**改为随等级成长 ×2.44** | 0.106 直伤 / 0.247 含灼烧 |
| 毒瓶塔 | 95（不变） | 9（不变） | 毒池 11/s（本就随等级成长） | 0.066 / 0.182 |
| 矿工塔 | 85（不变） | 6（不变） | 采矿 3 → **4 金/5s**、富矿脉 +70% → **+35%**、赏金猎手 ×3 → **×2.5** | 收入线见下 |

- `UPGRADE_COST_COEF` 0.85 → **0.65**：L1→L2 花 0.65C、L2→L3 花 1.30C，满级共 2.95C；
  满级每金 DPS 由 **−9%** 变为 **Lv.2 +21% / Lv.3 +9%**，回到文件头「+10~20%」的目标附近。
- 灼烧成长（`Tower._recalc`）：`dot` 原先只对毒瓶塔乘等级成长，喷火塔固定在 Lv1 的 13；
  现在 `elif kind == Kind.FLAME: dot *= 1 + 0.72 × lv`（只吃伤害成长、不吃攻速成长，与毒池同口径），
  L3 灼烧 29.28/s，含灼烧总 DPS 42 → **58.27**，和箭塔 L3（60.71）回到同一量级。
  （`淬毒工坊` 的 `tower_dmg` 专属倍率仍只作用于毒瓶塔的毒伤。）
- 矿工塔（满级总投入 251、变异 51）：开波每 5 秒采矿 —— L1 4 / L2 7 / L3 10 金（0.8 / 1.4 / 2.0 金/s）；
  回本 —— L1 85 金 **106s**；L2 累计 140 金 **100s**；L3 累计 251 金 **126s**（约 1.8 / 1.7 / 2.1 分钟，
  升级不再全面比 L1 划算，但 L1→L2 略好）。
  富矿脉 L3 采矿 10 → **14 金/5s**（2.8 金/s）：累计 302 金回本 **108s**，追加 51 金多赚 0.8 金/s、约 64s 收回
  （改前 1.7 倍时 L3 采矿 14 金、追加 51 金 42.5s 就挖回来，比不进化回本还快，所以倍率先压到 1.35）。
- 前期补强（玩家反馈「挖矿塔获取金币效率太低」）：`mine` 3 → **4 金/5s**。L1 单塔回本由 142s 缩到 106s；
  Lv.2 / Lv.3 按原成长率同步 5 / 8 → **7 / 10 金**，升级曲线不变。

**为什么这么调**：箭塔保持「单体性价比最高」但把基准从 0.377 压到 0.343（+5 金），
其余塔按「场景收益」拿合理溢价而不是被箭塔全面压价 —— 炮塔/冰塔/闪电塔降价或加数值后，
各自在自己的场景（扎堆溅射 / 减速 + 融化 / 2 个以上目标链式）回到近似甚至高于箭塔的每金收益；
喷火塔用灼烧成长补上后期，同时把 L1 灼烧 13 → 12 避免低等级总 DPS 过高。

**验证**（真实 `Tower._recalc()` 探针 + `smoke_test` + 无头启动）

- 探针：L1 单发 DPS —— 箭 18.85 / 炮 19.22 / 冰 12.6 / 闪电 17.0 / 喷火平均 9.0 + 灼烧 12 / 毒 6.3 + 毒池 11 / 矿工 6.0；
  L3 —— 箭 60.71 / 炮 61.90 / 冰 40.58 / 闪电 54.75（4 目标 219.0）/ 喷火 28.99 + 灼烧 29.28 / 毒 20.29 + 26.84。
- 升级费用探针：箭 36 / 72、炮 49 / 98、冰 42 / 85、电 62 / 124、火 55 / 111、毒 62 / 124、矿 55 / 111；
  变异费用 33 / 45 / 39 / 57 / 51 / 57 / 51。
- 矿工：L1/L2/L3 采矿 4 / 7 / 10 金（0.8 / 1.4 / 2.0 金/s）；富矿脉 L3 14 金、赏金猎手 L3 赏金 10 金/杀、爆破采矿 L3 7 金。
- `smoke_test` → `PASS`（`mutation_kinds = 7`、`mutation_ok = true`）；`--headless --quit` 启动无脚本错误。
- 临时探针用完已删；本次未在实机跑完整 10 波，数值口径以探针 + 伤害公式为准。

---

## 2026-12-25（五）删除无尽模式、第十波选完遗物自动切章、退出保存与继续游戏

**需求**：「无尽模式删除，然后打完第十波，选完遗物自动前往下一章地图，加一个游戏退出可以保存的功能」。

**做法**

- **删除无尽模式**：
  - `scripts/Main.gd`：删掉 `endless` 变量与 `continue_endless()`；`_on_wave_cleared()` 第 10 波不再判断
    `not endless`；`_debug_prepare()` 不再设置 `endless`（`--soak` 压测仍可从第 20 波连续开波，仅测试用）。
  - `scripts/GameUI.gd`：删掉「继续无尽模式」按钮 `end_btn2`、`_on_endless()`、`_on_end_next()` 与
    `end_btn_next`（第十波不再手动点「前往」）；HUD 去掉「无尽 波次 N」分支；结算面板只剩「重新开始」；
    顶部/底部操作表和世界观里的「余潮 / 无尽」同步更新到 `README.md`。
- **第十波自动切章**：
  - `Main._finish_chapter()`：`MapDefs.next_id(map_id)` 非空就直接 `go_to_next_map()`（遗物仍由
    `GameState.carry_relics()` 带走）；最后一章（炎龙）才 `GameState.clear_run_save()` 并弹通关结算。
  - `Main.choose_card()` 在 `_pending_end_after_cards` 为真时调用 `_finish_chapter()`，即**先弹完遗物三选一、
    选完那一张再自动切图**，不会吞掉第 10 波最后一次遗物。
- **退出保存 / 断点续玩**：
  - `scripts/GameState.gd`：新增 `write_run_save()` / `read_run_save()` / `has_saved_run()` /
    `clear_run_save()` 与 `pending_run_restore`，在 `user://save.cfg` 里新增 `[run]` 段（沿用
    `_patch_save()` 的「先读再改再写」，不冲掉 `best_wave` 与画质）；局内进度不进 `reset()`。
  - `scripts/Main.gd`：`_save_run()` 把地图 / 波次 / 金币 / 生命 / buffs / taken_cards / 塔列表
    （kind、cell、level、value、priority、mutation）/ ice_opened 写成快照；战斗中退出时保存波次回退 1，
    避免跳过正在打的那一波。开局、每波结束、选完遗物、切到下一章后都会写快照。
    `_notification()` 在 `NOTIFICATION_WM_CLOSE_REQUEST` 时存盘；暂停面板「保存并返回主界面」调
    `save_and_return_title()`（存完回标题页，不关游戏；关窗才存盘并退出到桌面）。
    `_apply_run_restore()` 从快照还原（buff 合并到默认值之上，兼容旧存档；塔按布防台逐座重建并升级 / 变异）。
    战败与全通清空存档。
  - `scripts/GameUI.gd`：暂停面板新增「保存并返回主界面」按钮（面板加高到 ±235）；`_on_restart()` 清存档。
  - `scripts/TitleUI.gd`：菜单改为动态生成，有存档时第一项多出「继续游戏」；「开始游戏」清存档并固定
    从裂谷开局；「继续游戏」把快照交给 `Main._ready()` 还原。

**验证**（Godot 4.7.2 无头）

- 端到端临时脚本（用完即删）：无存档时标题菜单 3 项；开局立即写入快照；跳到第 10 波清场后正常弹
  3 张遗物卡，`choose_card()` 后自动进入霜渊、遗物生效、存档地图同步为 `frost`；
  带塔快照在标题页显示 4 项菜单，「继续游戏」准确还原地图 / 波次 / 金币 / 生命 / buff / 塔与冰面状态。
- 默认启动、`--map=frost`、`--map=volcano`、`--soak=10` 均无报错；`smoke_test.tscn` →
  `SMOKE RESULT = PASS`；`read_lints` 0 诊断。

**踩的坑**

- `Main.gd` 原本已有 `_notification()`（失焦降帧率），新加关窗存档不能另写一个同名函数，必须合并进
  同一个 `match what`；否则整个脚本 `Parse Error: Function "_notification" has the same name as a previously declared function`。
- `ConfigFile.erase_section()` 在存档还没有 `[run]` 段时会报 `Cannot erase nonexistent section "run"`，
  先 `has_section()` 再删。
- 还原 buff 时不要用存档字典整体替换默认 `GameState.buffs`，旧存档 / 缺字段会让 UI 读
  `buffs["rate"]` 报错；改成逐键合并到默认字典上。
- 测试脚本在 `SceneTree.root` 仍设置子节点时直接 `add_child()` 会失败，需 `add_child.call_deferred()`；
  无头长跑脚本要加 `--quit-after` 兜底退出，否则断言失败时进程会一直挂着。

---

## 2026-12-25（五）制作竖版游戏宣传海报 `poster.png`

**需求**：「做一份宣传我们游戏的海报」。

**做法**

- ImageGen 生成无文字主视觉（2:3 竖版，2K → 1664×2496）：中央是和游戏内同款的发光水晶圣所，
  周围布置六棱防御塔与来袭怪群，背景融合裂谷暮色 / 霜渊冰窟 / 炎龙熔岩三种战场氛围，
  上下预留暗区；中间文件 `_tmp_poster/poster_art.png` 用完即删。
- Pillow + 微软雅黑合成文字（不让图像模型生成中文，避免字形错乱）：顶部「像素风 2.5D 固定路线塔防」、
  主标题「终焉水晶 / LAST CRYSTAL」、口号「十波围城 · 守住最后一枚水晶」；底部两行卖点
  「七系防御塔 · 满级三选一变异 · 元素联动」「裂谷 / 霜渊 / 炎龙 三张战场 · 十波蚀潮 · 遗物跨关保留」
  与「立即开局 · 从裂谷打起」按钮。顶部/底部各加一层纵向暗色渐变保证可读性（底部起始 alpha 120 → 242，
  避免压不住明亮的石基座）；标题文字带暗色描边。
- 成品 `poster.png`：1664×2496（2:3），约 3.4 MB；逐张目检无文字溢出 / 重叠 / 水印。

---

## 2026-12-24（四）基地水晶改成封面图同款「水晶圣所」，配色随地图切换

**需求**：「水晶也改成封面图里这样，随着地图改变而变颜色」。

**做法**

- `scripts/MapDefs.gd`：每张地图新增 `crystal` 配色字段 `{main, light, deep, accent, glow}`
  （文件头地图字段文档同步）：
  - `rift` 青绿主晶 + 浅青泛光（`main 0.30,0.95,0.82` / `glow 0.35,0.95,0.88`）；
  - `frost` 冰蓝主晶 + 金色高光（`main 0.40,0.82,1.0` / `accent 1.0,0.80,0.30`）；
  - `volcano` 琥珀主晶 + 紫晶点缀（`main 1.0,0.62,0.18` / `accent 0.68,0.38,1.0`）。
- `scripts/GameGrid.gd`：
  - `_build_home()` 不再用单根 `detail-crystal-large`，改成程序化「水晶圣所」：
    `_build_crystal_pedestal()` 两级八角石台（取地图 `palette.rock` 压暗 / 提亮）+ 点缀色金边束带 +
    顶面发光法阵圆盘；`_add_crystal_spire()` 用六棱柱身 + 六棱锥尖拼水晶柱，中央 1 根最高
    （`CRYSTAL_TOP_LOCAL = 1.95`），第二圈 4 根中柱、第三圈 5 根矮晶按角度向外倾斜，
    亮晶 / 暗晶 / 主晶 / 点缀色混搭；整个水晶簇挂在 `_crystal` 下缓慢旋转（0.45 rad/s）+ 轻微浮动
    （原点 `CRYSTAL_BASE_Y = 0.62`，振幅 0.05），基座不转；
  - `_crystal_palette()` 读 `map_def.crystal`（缺省回退青蓝）；`_crystal_mat()` 自带发光 + 边缘光；
  - 底座光环、OmniLight 颜色改为 `_crystal_glow`；`crystal_energy_pulse / crystal_burst_fx`
    原本写死的蓝色特效改用 `_crystal_glow / _crystal_accent`，随地图变色；
  - 血条高度改为常量 `CRYSTAL_BASE_Y + CRYSTAL_TOP_LOCAL + 0.50 = 3.07`（不再乘旧模型高度）；
  - 霜渊的装饰性冰晶群 `_build_crystal()` 也改用地图 `crystal` 配色（原来写死冰蓝）。

**验证**（Godot 4.7.2）

- 无头逐图构建 `GameGrid`：三张图 `_crystal != null`、`_crystal_glow / _crystal_accent` 分别为
  青绿 / 冰蓝+金 / 琥珀+紫，`Home` 子节点数 9、`bar_y = 3.07` 一致。
- 非无头实机渲染 1280×720 截图逐张目检（临时 `_tmp_shot.*` / `_tmp_crystal_*.png` 已删）：
  三张图水晶簇 + 石基座 + 金边 + 法阵清晰，配色符合封面，无穿模 / 浮空错位。
- 默认启动、`--map=frost`、`--map=volcano`、`--soak=10` 均无报错；`smoke_test.tscn` →
  `SMOKE RESULT = PASS`；`read_lints` 0 诊断。

---

## 2026-12-24（四）新增独立开始页面 `scenes/Title.tscn`（Dead Cells 式排版）

**需求**：「另加一个页面用来开始游戏」→ 补充「UI 排版类似 Dead Cells，背景用三个关卡的风格，
可以自由选择切换，但**无法选择关卡，只能从第一关打起**」。

**做法**

- 新建三张关卡氛围背景（ImageGen，`textures/title/title_rift.png` / `title_frost.png` /
  `title_volcano.png`，各含 `.import`），对应裂谷暮色峡谷、霜渊冰湖洞窟、炎龙熔岩湖；
  构图都把左侧留暗给菜单，无文字 / logo。
- 背景改成**像素风**，并按反馈多次迭代（去糊 + 城堡换水晶 + 满幅铺屏）：
  - 第一版 400×225 像素格 + 48 色抖动量化的图在 1080p 下放大后显得糊；
  - 随后用 ImageGen 编辑把三张图里的城堡换成**巨大的发光水晶圣所**，但 800×450→1600×900
    的图在 1920×1080 画布上被 `cover` 再放大 1.2×，且方形编辑图裁 16:9 后构图偏紧；
  - 最终版用 ImageGen **直接按 16:9 重新生成高清像素画**（`aspect_ratio=16:9`、2K → 2688×1536，
    临时文件 `_tmp_title_gen/*_hd.png` 用完即删）：三张都是水晶圣所 + 石基座、无城堡，
    左侧保留暗区给菜单；
  - 不再把图压成 960×540 像素格再 2× 放大（像素块太大、观感像被放大），也不裁切、不缩放、
    不量化：按反馈「别裁剪，直接放入」，直接把生成原图的完整副本（2000×1143，RGBA 但
    alpha 全 255，取自会话 blob 缓存 `e9/74/f1`）原样复制为 `textures/title/title_*.png`；
  - `TitleUI.gd` 的 `bg` 最终改为 `stretch_mode = STRETCH_KEEP_ASPECT_CENTERED`：整张图等比
    完整显示，永不裁切（原图 1.75 比例放进 16:9 画布，左右各留约 15px 深色底
    `ColorRect(0.01, 0.015, 0.03)`）。此前试过 `KEEP_CENTERED`、`COVERED` 铺满（会裁边），均按反馈撤换；
    并去掉 `texture_filter = NEAREST` 覆盖（窗口小于贴图时用线性过滤避免锯齿）；
  - `--import` 重新导入三张覆盖后的 PNG。
- `scripts/TitleUI.gd` 按参考图重排：
  - 左上大标题「终焉水晶」+ 金色描边副标题飘带；
  - 左侧竖排菜单「开始游戏 / 操作说明 / 退出游戏」（原「背景风格」项已按反馈删除，菜单只剩 3 项），
    选中项蓝色横条高亮，↑↓ 或 W/S 切换、Enter 确认；操作说明是独立弹层，ESC / Enter 返回；
  - 最底部居中一行 `◀ 背景名 ▶` 左右箭头切换三张背景（无缩略图、无说明文字），
    ←/→ 或 A/D 键同效；
  - 左侧叠一层横向黑色渐变，保证亮背景（裂谷黄昏）下菜单依然可读。
  - 按反馈删掉了右侧背景风格卡片（含缩略图与说明）、左下角版本说明文字、右下角播放按钮。
  - 按截图反馈把首页 UI 整体放大一档：标题 76→96px、副标题飘带 15→21px、菜单按钮
    286×44→420×64（字号 20→34）、底部切换箭头 44×40→62×60 / 背景名 17→27px、
    操作说明弹层 600×420→760×580（正文 15→22px、返回按钮字号 26）。
- **关卡不可选**：`bg_idx` 只决定背景贴图，`_start_game()` 固定写
  `MapDefs.pending_id = MapDefs.DEFAULT_ID`，完全不读 `bg_idx`；同时清空
  `GameState.carried_buffs / carried_cards`（从标题页开局是新的一局）。
  战斗中通关后「前往下一张地图」仍由 `Main.go_to_next_map()` 直连主场景，保住遗物跨关累积。
- `project.godot`：`run/main_scene = "res://scenes/Title.tscn"`；
  `README.md` 操作表与文件结构树同步；`GameUI.gd` / `Main.gd` 保持原样。
- 按反馈「一整张图片都放入，不要调整」曾把 `window_width_override / window_height_override`
  临时改为 1920×1080 并同步 `Main._toggle_fullscreen()`；随后用户要求「进去不要全屏」，
  已**改回 1600×900 窗口模式**（默认 `window/size/mode` 即窗口，不设全屏）。窗口 1600×900 与画布
  1920×1080 同为 16:9，配合 `bg = STRETCH_KEEP_ASPECT_CENTERED` 整张图等比完整显示、无裁切无黑边。
- 测试兼容：无头模式 / `--soak` / `--skip-title` 在 `_ready()` 延迟直达主场景，
  `--show-title` 强制停留标题页；`--map=<id>` 仍只由 `Main` 解析供开发调试，UI 不暴露选关。

**验证**（Godot 4.7.2 无头）

- `--show-title`：菜单 3 项「▸ 开始游戏 / 操作说明 / 退出游戏」、默认 `title_rift.png` /
  标签「裂谷 · 暮色」、贴图 2000×1143、`bg.stretch_mode = 5 (KEEP_ASPECT_CENTERED)`、
  `bg.texture_filter = 0`（默认线性）；`_shift_bg` 依次切到
  `title_frost.png` /「霜渊 · 冰窟」→ `title_volcano.png` /「炎龙 · 熔心」→ 循环回 `title_rift.png`；
  操作说明面板正常开关。
- 背景停在「炎龙 · 熔心」时点「开始游戏」，主场景日志为
  `[Main] 地图 rift（裂谷 · 守誓台）：2 条路线 / 17 个布防台` —— 确认背景切换不影响开局关卡。
- `--import` 退出 0（重新导入三张新背景）；默认无头启动、`--map=frost`、`--map=volcano`、
  `--soak=20`、`--show-title --quit-after 30` 均无报错退出 0；`smoke_test.tscn` →
  `SMOKE RESULT = PASS`；`--editor --quit` 扫描无报错；`read_lints` 0 诊断。
- 高清像素画终图（1920×1080）三张逐张 1:1 目检：细节锐利、无糊无噪点、整幅完整、水晶圣所无城堡残留、
  无文字 / 水印，左侧够暗可放菜单；临时生成目录 `_tmp_title_gen/` 已删除。
- 背景显示复验：`bg.stretch_mode = 5 (KEEP_ASPECT_CENTERED)`，贴图 2000×1143、
  `bg.texture_filter = 0`（默认）、菜单仍 3 项；无头启动与 `--show-title` 均无报错。
- 背景原始大小显示复验：`bg.stretch_mode = 3 (KEEP_CENTERED)`，贴图 1600×900、菜单仍 3 项；
  无头启动与 `--show-title` 均无报错。

**踩的坑**

- 第一版做成了 `GameUI` 里的全屏遮罩，用户要的是「另加一个页面」，已整体回退
  （`GameUI.gd` / `Main.gd` 恢复原状）再改成独立场景。
- 标题页在 `_ready()` 里直接调 `change_scene_to_file()` 会报
  `Parent node is busy adding/removing children, remove_child() can't be called at this time`，
  必须 `call_deferred("_start_game")` 延后到当前帧子节点添加结束。
- 菜单按钮与底部箭头按钮都设 `focus_mode = FOCUS_NONE`，避免按钮抢走 Enter 导致
  `_unhandled_input` 的菜单确认逻辑被吞或重复触发；菜单选中态由 `menu_idx` 自己管。
- 第二版按反馈删掉右侧背景卡片 / 左下说明 / 右下播放按钮，改成最底部纯文字 `◀ 名称 ▶` 箭头切换：
  第一版把「背景风格」做成了带缩略图和两行说明的卡片，用户实际想要的是不占视觉重心的极简切换；
  并且切换放到全屏最底部，才不会和左侧菜单抢注意力。
- 无头环境 `get_viewport().get_texture()` 为 null，截不了图；改用节点状态 + 按钮信号验证流程。
- 背景“更像素、符合游戏风格”的做法：先用像素画提示词让 ImageGen 直接出高清像素画（2K 16:9），
  再整张等比缩到画布尺寸 1920×1080 + 256 色不抖动量化即可，清晰且无黑边、无裁切。
  中间文件（`_px` / `_crystal` / `_169` / `_hd`）用完即删，否则留在 `textures/title/` 会被工程一并导入。
- 图像编辑（带参考图）返回的是 2048×2048 方形图，文生图才能要到 16:9；但文生图 2K 档实际是
  2688×1536（7:4，比 16:9 略窄 1.5%），硬裁掉上下 24px 或压成低分辨率像素格再放大都不划算，
  直接非均匀缩到 1920×1080 即可（1.5% 形变肉眼不可见，且保住整张图）。
- 用户说「放太大、按原有大小」本意是背景像素被拉糊了，不是要居中留黑边；改成 `KEEP_CENTERED`
  后被明确否定「不是我要的，要全充满」；压成 960×540 像素格再 2× 最近邻放大也被嫌像「放大了」。
  最终做法：**保持 `COVERED` 满屏 + 高清原图整张缩到 1920×1080**，不二次像素放大、不裁切、不留边。

---

## 2026-12-24（四）第二 / 三关加难度：地图级血量倍率补偿跨关遗物

**需求**：「遗物变成跨大关卡保留，所有第二关或者第三关的关卡应该稍微难一点」。

**为什么**

- 遗物在第 5 / 10 波结束三选一、且随 `GameState.carry_relics()` 带到下一张大关卡；
  进霜渊时玩家已带 2 张永久增益，进炎龙洞穴时已带 4 张，而三张图原本共用同一套波次血量曲线，
  后两关反而越打越轻松。
- 只补**血量**，不动出怪间隔 / 波次构成：炎龙洞穴已经有熔岩喷发永久封塔位和熔心之主拆塔，
  再叠出怪节奏容易从「稍微难一点」变成劝退；血量系数直接对冲遗物的伤害 / 攻速增益，
  而且以后想调难度只改一个数字。

**改动**

- `scripts/MapDefs.gd`：新增 `hp_mul` 字段说明，霜渊 `"hp_mul": 1.15`、炎龙洞穴 `"hp_mul": 1.30`，
  裂谷不配（缺省 `1.0`，第一关保持原难度）。
- `scripts/Waves.gd`：`hp_scale(wave, opts = {})` 在原有线性成长上乘 `opts.get("hp_mul", 1.0)`。
- `scripts/Main.gd`：`_wave_opts()` 从 `grid.map_def` 读出 `hp_mul` 塞进 opts；
  四处生成入口（普通出怪 / 熔心之主 / 熔心之主召唤小怪 / `debug_spawn_at`）统一改为
  `Waves.hp_scale(GameState.wave, _wave_opts())`，避免召唤物和首领漏乘系数。
- `smoke_test.gd`：新增三张图的 `hp_mul` 与第 10 波 `hp_scale` 断言（1.0 < 1.15 < 1.30）；
  顺手把「现役的 6 种塔」写死注释改成通用表述（当前工程是 7 种塔，含矿工塔）。

**验证**（Godot 4.7.2 无头）

- `smoke_test.tscn` → `SMOKE RESULT = PASS`；第 10 波血量系数：裂谷 7.75 / 霜渊 8.9125 / 炎龙 10.075。
- 三张图各实例化主场景 120 帧退出 0，无 `SCRIPT ERROR / Parse Error`。
- 实际生成 1 只第 5 波小兵核对 `max_hp`：裂谷 248.0、霜渊 285.2、炎龙 322.4
  （基础 62 × 波次 ×4.0 × 地图倍率），与计算值逐项一致。

**踩的坑**

- `Waves.hp_scale()` 在 `Main.gd` 有四个调用点，漏掉任何一个都会让首领或召唤物还是旧血量 ——
  改完要全文搜一遍 `Waves.hp_scale`，别只改 `_spawn_next()`。
- `MapDefs.hp_mul` 走 `Main._wave_opts()` 传进 `Waves`，所以 `GameUI` 的波次预告、`Waves.preview()`
  和出怪代码天然共用同一份 opts，不必在 UI 里另算一套。

---

## 2026-12-24（四）补删残余未引用文件

**背景**：12-16 已做过一轮「清理未被引用的文件」，本轮按代码字面引用 + 动态路径展开重新扫了一遍，
找出四类漏网的死文件，共 16 个（每个 `.glb` / `.png` 连带 `.import` 成对删除）。

**删除**

- `textures/ui/play.png(.import)`：12-16「开始键重做」删了图标引用、改成程序化徽章，图片本体没跟着删。
- `scenes/_ModelPreview.tscn`、`scenes/_TowerPreview.tscn`：12-16 已记过删除，之后被编辑器重新保存回磁盘；
  主场景 `scenes/Main.tscn` 保留。
- 部件堆叠回退里**永远到不了**的 Kenney 塔部件：`tower-round-bottom-c`、`tower-round-middle-c`、
  `tower-round-top-c`、`tower-round-roof-a/b/c`（各含 `.glb` 与 `.import`）。
  原因：`Tower.MAX_LEVEL = 3`，`Tower._build_stacked_body()` 只会取 `LVL_PARTS[0..2]`，
  这三档只用 a/b 变体且屋顶位为空串；`roof-a/b/c` 是旧「Lv4+」设计的残留。
  `tower-round-crystals` 在 Lv.3 的 `if level >= MAX_LEVEL` 分支里会加载，保留。

**保留依据**

- 模型：`models/towers/` 25 个 GLB 全部命中 `Tower._custom_model_path()` 的 7 种塔 × Lv.1~3 + 4 个变异后缀；
  `models/enemies/` 10 个全部命中 `Enemy.slot_suffix()`；`models/kenney/` 剩下的 tile / detail / base / a,b 部件 /
  武器 / `Textures/colormap.png` 全部可达。
- 贴图：除 `play.png` 外所有 PNG 都被 `TextureLib` 的现役槽位或 `GameUI` 的 UI 路径实际读取。
- 所有 `scripts/*.gd`、`tools/*.py`（生成器链互相导入）、`addons/`（启用的插件及其更新回滚备份）、
  `smoke_test.gd/.tscn`、`docs/*`、`README.md` 均保留；`perf.log` 是 `Main.gd` 每次启动覆写的运行日志，不算死文件。

**同步文档**：`textures/README.md` 模型槽位表删去 c 变体与屋顶行，等级说明改为 Lv.1~3 用 a/b + 满级水晶。

**验证**：`--headless --import` 退出 0 无报错；`res://smoke_test.tscn` → `SMOKE RESULT = PASS`；
`res://scenes/Main.tscn --quit-after 120` 无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- 按「文件名主干在代码里出现过」判断会误判：`play.png` 的主干 `play` 命中了 `Sound.play()` 与注释，
  必须核对**完整路径**且**剥掉 GDScript 注释**才能发现它其实没被加载。
- 反过来，`tower_miner_l1..3.glb` 在 11-27 那版是死文件，但当前工程已合入矿工塔（7 种塔），
  动态路径 `tower_%s_l%d` 会拼出它们；删之前必须按**当前磁盘状态**展开动态路径，不能照旧清单删。
- `.glb` 与 `.glb.import` 成对删，避免 Godot 启动时刷导入失败。

---

## 2026-12-16（三）移除四张遗物：战争税 / 加固城墙 / 贪婪契约 / 军械升级

**需求**：「战争税、加固城墙、贪婪契约、军械升级先删了」。

**做法**：

- `data/CardData.gd` 从 `POOL` 删掉 `gold` / `life` / `greed` / `lvl` 四条，遗物池 29 → 25 张。
- `scripts/Cards.gd` 删除对应的 `apply()` 分支；卡池注释同步为「第 5 / 10 波三选一」。
- 顺手清掉随之失效的代码：`GameState.buffs` 与 `reset()` 里的 `gold_wave`（已无卡能授予），
  `Main._end_wave()` 的收入只剩利息、`GameUI` 状态栏去掉「波次金币」显示，
  `Main.upgrade_random_tower()`（只被「军械升级」调用）一并删除。`life_regen`（守夜人）仍保留。

**验证**：`--headless --import` 无报错；`smoke_test.tscn` → `SMOKE RESULT = PASS`；
临时场景确认 `Cards.POOL.size() = 25` 且四个 id 全部不在池中；火山图无头运行 300 帧无脚本错误。

---

## 2026-12-16（三）遗物只在第 5 / 10 波发放，并跨地图保留

**需求**：「遗物改成第五波和第十波获得，并为跨地图保留」。

**做法**（`scripts/Main.gd`、`scripts/GameState.gd`）：

- 新增 `RELIC_WAVES := [5, 10]`，`_end_wave()` 只在第 5 / 10 波结束时 `Cards.offer(3, taken_cards)`；
  其余波次不再弹三选一，但仍照常结算金币 / 守夜人回血 / 新解锁提示，并始终 `set_wave_busy(false)`。
- 第 10 波是非无尽模式的通关波：先弹卡牌面板选完遗物，再弹通关面板。
  新增 `_pending_end_after_cards`，在 `choose_card()` 里选完后触发 `ui.show_end()`，
  避免最后一次三选一被通关界面吞掉。
- 跨地图继承遗物：`GameState` 新增 `carry_relics()` / `take_carried_relics()`。
  `Main.go_to_map()`（结算「前往下一张地图」和调试地图切换都走它）切场景前深拷贝 `buffs` 和
  `taken_cards`；新场景 `_ready()` 里 `reset()` 之后取回并清空暂存区。
  金币 / 生命 / 波次 / 塔照旧从零开始；「重新开始」不经过 `go_to_map()`，仍会彻底清空遗物。

**验证**（Godot 4.7.2 无头）：`--headless --import` 无报错；`smoke_test.tscn` → `SMOKE RESULT = PASS`；
临时场景逐项确认：第 4 波无卡牌面板、第 5 / 10 波有，第 10 波选完卡牌后通关面板出现，
`carry → reset → take` 后 `damage=1.75` 与已拿卡牌计数 2 均保留、二次取回为空。
临时测试场景 / 脚本已删除。

---

## 2026-12-16（三）火山图按标注精简布防台：4→3、2→1

**需求**：截图红圈标注——左侧湖岸竖列 4 个布防台改成 3 个，底部水晶两侧各 2 个并排台各改成 1 个。

**做法**（`scripts/MapDefs.gd`，只改火山图的 `slot_ban`）：

- 左侧竖列是 `(5,7)/(5,9)/(5,11)/(5,13)`，其中 `(5,9)/(5,11)` 是 `slot_add` 点名补的两格；
  保留它们，把最下的一格 `(5,13)` 加进 `slot_ban`，竖列变成 3 格。
- 底部两对是左 `(10,15)/(11,15)`、右 `(15,15)/(16,15)`。覆盖模拟显示**保留外侧**的
  `(10,15)/(16,15)`、ban 掉内侧 `(11,15)/(15,15)` 时路线格覆盖损失为 0；反过来保留内侧会丢 1 格覆盖。
  所以按覆盖更优的方案 ban 内侧两格。
- 火山图布防台总数 23 → 20，注释里的「34 → 23」同步改成「34 → 20」。

**验证**：Godot 无头导出坐标确认左侧竖列只剩 `(5,7)/(5,9)/(5,11)`，底部只剩 `(10,15)/(16,15)`；
覆盖模拟 `lost_cover=0`、喷发合法候选对 42 组（原 70 组，仍足够第 3 / 6 / 9 波各烧一对）。

---

## 2026-12-16（三）熔心喷发改为左右各烧一座布防台，并校验全线覆盖

**需求**：「『熔心喷发』波次应该烧的是布防台，左右各烧一个，烧完之后必须保证没有打不到的地方」。

**做法**（`scripts/Main.gd`，提示文案在 `scripts/MapDefs.gd`）：

- 不再按「当前炮塔数量的 1/4」随机吞塔（`ERUPT_DIVISOR` 常量已删），改为只从**未封死的布防台**里，
  以 `GameGrid.COLS/2` 为界，左半场和右半场各挑一座烧掉：台上有塔就走原来的 `_swallow_tower()` 连塔带台吞没，
  空台则直接 `seal_slot()` + 轻喷发 + 常驻岩浆口。三次喷发（第 3 / 6 / 9 波）累计烧 6 个台。
- **覆盖校验**：`_erupt_slot_pair()` 先算每个路线格能被哪些未封布防台打到（标准取箭塔基础射程 7.0，
  即常规塔里最长的射程），再穷举左 × 右候选对，只接受「烧完之后原本打得到的格子仍至少有一座台能打到」的组合，
  随机从中选一对。若找不到任何合格组合，则**不封台**，只放湖面喷发特效并提示玩家，绝不牺牲全线覆盖。
- 踩过的坑：火山图有 9 个路线格本来就从任何布防台都够不到（入口 / 水晶边缘），
  一开始做「所有路线格都必须被覆盖」的绝对校验，结果 110 个熔岩格 / 23 个布防台下 `valid_pairs=0`，
  永远找不到合法组合。改成**相对覆盖**：只比较喷发前已经能打到的格子，才得到 70 组合法对，三次喷发都能通过。

**验证**（Godot 4.7.2 无头）：`--headless --import` 无报错；`smoke_test.tscn` → `SMOKE RESULT = PASS`；
临时场景在第 3 / 6 / 9 波各触发一次：每次恰好烧 2 座台、左右各一（`sides_ok=true`），
且 `coverage_kept=true`（原本打得到的路线格喷发后仍打得到）；临时测试文件已删除。

---

## 2026-12-16（三）「熔心喷发」波次补上具体喷发特效

**需求**：「『熔心喷发』波次的岩浆喷发要有具体的喷发特效」。原来只在湖面随机放三次普通重喷发，
和普通破浆喷发看起来没区别，塔又瞬间消失，玩家不容易看出是整湖暴动。

**做法**（`scripts/LavaEruption.gd`、`scripts/Main.gd`）：

- `LavaEruption` 新增 `setup_wave(pos, s)` 波次专用模式：存活延长到 3.2 秒，
  主火柱 5.2 高、围绕 6 根错峰副喷口、1.05 秒后一次二次爆发、9 条贴地发光裂缝、
  30 颗抛得更高的熔岩球（落回湖面留下扩散溅痕）、8 团黑烟与更亮的闪光 / 火星。
  普通破浆 / 塔位轻喷发保持原样，只是共用同一个脚本。
- `Main._erupt_lava_if_due()` 改为把熔岩格洗牌后取 3 个**不重复**喷口（原来 `randi()` 可能重复叠柱），
  交给新协程 `_play_lava_wave_fx()` 每 0.22 秒错峰爆开；只在第一柱标一次「熔心喷发!」
  （三个喷口挨得近，逐个标字会叠成糊字），并触发 `_shake_camera()` 镜头震动。
  震动只动 `Camera3D.h_offset/v_offset`，不碰 `cam_target`，不会抢走玩家平移 / 缩放的视角。
- 吞塔 / 封塔位的玩法时序不变：仍然是开波瞬间先吞 1/4 炮塔，再放怪。

**踩坑**：Godot 给重复命名的节点会自动改名（`LavaWaveEruption2/3`），临时测试里按名字精确匹配会少算喷口；
应直接按脚本类型 `is LavaEruption` 统计。

**验证**（Godot 4.7.2 无头 + 窗口渲染）：`--headless --import` 无报错；`smoke_test.tscn` → `SMOKE RESULT = PASS`；
临时测试场景确认火山图 110 个熔岩格中取 3 个喷口，`ERUPT_TEST wave_fx = 3`；
`--write-movie` 逐帧目视确认火柱 / 光环 / 裂缝 / 熔岩弹 / 火星清晰可见，场景无脚本错误。
临时测试场景与预览帧已删除。

---

## 2026-12-16（三）熔心之主二阶段解控即出手 + 眩晕波及小怪

**需求**：「第三章图的 boss 进入二阶段立即解除所有异常状态，放出技能；当 boss 眩晕时，小怪也被眩晕」。

**做法**（`scripts/Enemy.gd`，数值在 `data/EnemyData.gd`）：

- **二阶段解控 + 立即出手**：`_on_half_hp()` 的 `VOLCANO_BOSS` 分支先 `_clear_lava_status()`，
  清掉减速 / 灼烧 / 感电 / 中毒 / 流血 / 破甲 / 易伤 / 冰甲（顺手清 `_ice_shield_timer`、`_shield_fx_cd`），
  再 `_lava_boss_eruption()` 当场抓岩浆砸塔，冷却从 `LAVA_BOSS_ERUPT_INTERVAL` 起算。
  原先的 `LAVA_BOSS_ERUPT_FIRST=2.5` 首次延迟常量已删（不再使用），提示文案同步改为「挣脱了所有异常状态并立刻掷出岩浆」。
- **小怪连锁眩晕**：新增 `_lava_boss_stun_active()` —— 每帧直接查 `lava_boss` 组的 `is_lava_boss_stunned()`，
  不逐只下发定时器；眩晕窗口里新刷出来的怪也会自动吃到，boss 醒来立刻恢复。
  小怪在 `_process()` 里检测状态翻转：上冰蓝常亮 + 一圈冷光，眩晕期间直接 `return`（停移动 / 停技能 / 停状态结算），
  `_lava_shocked` 在 `spawn()` 时重置。水晶爆发提示也改成「熔心之主和场上小怪一起被眩晕并显形」。

**验证**（Godot 4.7.2 无头）：`--headless --import` 无报错；`res://smoke_test.tscn` → `SMOKE RESULT = PASS`；
临时专项场景逐项确认：二阶段置 `enraged`、7 类异常状态计时全部归零、`_lava_throws` 当场生成、
能量满后 boss 眩晕、小怪看到眩晕并进入 `_lava_shocked`、boss 醒后小怪恢复 —— `BOSS_TEST RESULT = PASS`。
临时测试场景 / 脚本已删除。

---

## 2026-12-16（三）商店卡片换成真实塔模型 + 开始键重做

**需求**：截图里的商店卡片还是卡通插画，和场上低模塔对不上；「开始第 1 波」按钮也太素。

**做法**（全部在 `scripts/GameUI.gd`）：

- **卡片立绘 → 实时 3D 预览**：`_shop_art()` 按塔类型加载 `models/towers/tower_<suffix>_l2.glb`，
  用独立 `SubViewport`（`own_world_3d = true`、`UPDATE_ONCE`、128px 超采样）渲染；模型走
  `ModelLib.aabb_of()` 归一化到 2.0 世界高、居中贴地、转 28° 三分之四视角，配暖冷双灯。
  原先的 `SHOP_ART` 插画保留为 GLB 缺失时的回退，卡牌底纹上压一层暗底让亮面不糊。
  `_shop_suffix()` 与 `Tower.kind_suffix()` 一一对应（箭 / 炮 / 矿 / 霜 / 雷 / 火 / 毒）。
- **开始键**：删掉灰色 `play.png` 图标，改 `_build_wave_badge()` 程序化徽章——呼吸金色光晕
  （Tween 循环）、深蓝圆盘 + 金边 + 内圈阴影、金色 `▶`、两颗 `✦/✧` 星点；按钮内加上下高光 /
  暗边和一条循环流光。悬停 / 按下不再共用同一张底图，`_tinted_style()` 预生成着色贴图副本并缓存，
  因为 `StyleBoxTexture` **没有 `modulate` 属性**（直接赋值会报运行时错误并中断样式覆盖）。
- `wave_icon` 类型由 `TextureRect` 放宽为 `Control`，禁用态整体变暗的逻辑照旧。

**验证**：`--headless --import` 无报错；`res://smoke_test.tscn` → `SMOKE RESULT = PASS`；
`--write-movie` 窗口模式渲染 8 帧目视确认——7 张卡片均显示对应 3D 塔（含未解锁的灰化态），
开始键徽章 / 流光 / 文字无错位或遮挡；渲染验证用临时 PNG 与裁剪脚本已删除。

---

## 2026-12-16（三）清理未被引用的文件

**需求**：「把游戏里没用到的文件都删一下」。只删确认运行时 / 工具链都不再引用的文件，现役脚本、
贴图槽位、模型与文档一律保留。

**删除**：

- 根目录临时物：`.tmp_slice_fog.py`、`_gen_docx_temp.ps1`、`tower_cannon_l_32.tscn`、`tower_cannon_l_33.tscn`。
- 开发预览场景：`scenes/_ModelPreview.tscn`、`scenes/_TowerPreview.tscn`（主场景 `scenes/Main.tscn` 保留）。
- 历史临时测试：`tests/test_tmp_turret.gd(.uid)`，空目录 `tests/` 一并移除。
- 失效工具：`tools/extract_flame_field.py`、`tools/extract_flame_jet.py`（硬编码旧机 `C:\Users\ants\...` 路径）、
  `tools/gen_frostling_sprite.py`、`tools/gen_snowking_sprite.py`、`tools/gen_preview_scene.py`、
  `tools/art/`（`frostling_src.png`、`snowking_src.png` 及 `.import`）、`tools/__pycache__/`。
- 停用原画：`textures/enemy_frostling.png(.import)`、`textures/enemy_snowking.png(.import)`（只作设计参考，不是贴图槽位）。
- 未被引用的模型：`models/towers/dragon.glb(.import)`（`gen_tower_models.py` 调 `gen_dragon_model.build()`
  在内存里取几何，不读该文件，运行时也没有路径拼到它）；`models/kenney/tile-crystal.glb`、
  `detail-crystal.glb`、`detail-rocks.glb`（及 `.import`）。

**保留依据**：

- `tools/gen_dragon_model.py`、`gen_enemy_models.py`、`gen_tower_models.py`、`lowpoly_kit.py` 仍被生成器链引用
  （`gen_dragon_model.py` 头部注释已改为「由 gen_tower_models 以模块方式导入」）。
- 模型只保留 `Tower._custom_model_path()` / `Enemy._build_custom_body()` / `ModelLib.instance` 真正会加载的：
  `tower_<kind>_l<level>.glb`（含 gale/pierce/split/twin 变异后缀）、`enemy_<suffix>.glb`（10 个全部在用）、
  `tile` / `tile-rock` / `tile-tree` / `detail-crystal-large` / 部件堆叠回退用的 round 塔部件与武器，
  以及被所有 Kenney GLB 引用的 `colormap.png`。
- 所有 `scripts/*.gd` 都被引用或注册为全局类；`TextureLib.SLOTS` 与脚本里现役的槽位、`textures/ui/*` 全部保留。
- `addons/godot_ai` 是启用的编辑器插件，`smoke_test.gd/.tscn`、`docs/*` 保留。

**同步文档**：`README.md` 文件结构树去掉已删场景 / 工具 / 目录行；`textures/README.md` 删 `enemy_frostling.png` 行；
`scripts/TextureLib.gd` 末尾注释改为「enemy_* 槽位保留给仍走程序化几何的敌人」；`.gitignore` 新增 `perf.log`。

**踩坑**：删除 `scenes/_*Preview.tscn` 时连带把 `scenes/Main.tscn` 一起删了，靠
`git checkout -- scenes/Main.tscn` 恢复。批量删文件前先 `git status` 核对清单，别按目录通配盲删。

**验证**（Godot 4.7.2 无头）：`--headless --import` 退出 0 无报错；`res://smoke_test.tscn` → `SMOKE RESULT = PASS`；
`--quit-after 300 -- --map=volcano` 启动无报错，TextureLib 正常加载现役贴图。

---

## 2026-12-16（三）全量音效降刺耳：压低基频、柔起音、噪声低通

**需求**：「游戏的音效都太刺耳了，改一下」。

**做法**（全部在 `scripts/Sound.gd`，程序化合成接口不变）：

- **压低音高**：射击 760Hz → 420→230Hz 下滑「笃」声；命中 320Hz → 175+88Hz 闷鼓点；建塔 210Hz →
  165→115Hz 落石声；出售 520→260Hz → 340→190Hz 下滑；开波由 180+270Hz 纯正弦 → 130.8/196/261.6Hz
  慢起音号和弦；漏怪 620→240Hz → 392→196Hz；点击 980Hz → 460+230Hz 木质短音；金币 1320/1760Hz →
  C5/E5（523/659Hz）柔起音「叮咚」；升级 520→780Hz 双音 → C4-E4-G4 三连上行钟音。
- **消除噪声嘶声与削波**：爆炸 / 死亡原先直接用满幅白噪（叠加正弦还会超过 1.0 削波），改为两级低通
  的棕噪（爆炸 520+180Hz、死亡 420Hz）+ 下滑低频正弦，峰值统一归一化到 0.5~0.62。
- **统一软化**：新增 `_lowpass()` 一阶低通、`_finish()` 首尾 3~30ms 淡入淡出 + 峰值归一化、
  `_swell_env()` 柔起音包络；每个音效都过一遍低通（850~1900Hz）；`play()` 增加全局 `MASTER_TRIM_DB=-2.0`，
  保留调用方原有相对音量（-4~-16dB）。

**验证**（Godot 4.7.2 无头）：波形自检 PASS —— 11 个音效全部生成成功，峰值 0.34~0.62（无削波）、
RMS 0.08~0.15，主过零频率最高为金币约 587Hz（原 1320/1760Hz）与点击 422Hz（原 980Hz）；
`--quit-after 180` 启动无脚本错误；临时自检脚本已删除。

---

## 2026-12-16（三）熔心之主摧毁炮台技能改版：抓岩浆团掷出（手会动）

**需求**：「boss 的摧毁炮台技能还是改成抓一滩岩浆扔出去吧，手要会动」——替代当天早些时候的
「召唤熔火翼龙扑击」表现，并保留二阶段周期毁 1~2 座塔、红圈预警不吃塔、首领倒下可取消的规则。

**做法**：

- **移除翼龙表现**：删除 `scripts/LavaDragon.gd`、`textures/fx_lava_dragon.png`（含 `.import`），
  从 `TextureLib.SLOTS` 与 `textures/README.md` 去掉 `fx_lava_dragon` 槽位；历史记录保留在下方旧条目。
- **新弹体 `LavaBlob`（`scripts/LavaBlob.gd`，`class_name LavaBlob`）**：程序化岩浆团——发光熔岩核
  + 4 团圆鼓鼓的岩浆瘤 + 7 块半埋黑褐结壳 + 6 个亮黄熔芯斑点，自发光脉动；`hold_on()` 挂到手掌节点
  （局部位置 `LavaBossModel.hold_point_local(s)`，半径 `blob_radius(s)=0.42*s`，弹出放大），
  `launch()` 脱手后沿抛物线飞向目标（弧高按水平距离 `clamp(dist*0.22, 2.4, 6.5)`），飞行中翻滚、
  放大、每 0.055s 撒火星拖尾；落地调用 `Main.destroy_tower_by_lava(t)`（额外补一层爆炸与闪光），
  `cancel()` 供首领倒下时散成火星取消、不结算毁塔。没有模型时走 `appear_at()` 在首领上方成形回退。
- **`LavaBossModel` 手臂改成可动骨架**：
  - 新 `_build_arm()`：上臂 / 前臂 / 腕部金箍是可用 `_pose_segment()` 重新摆向的圆柱段，袖子裂纹作为
    `followers` 跟着段刚性移动，肘部圆球、石拳 `HandR/HandL` 单独持有；静止时所有节点变换与旧静态手臂完全一致
    （双拳仍撑在湖南侧岸地、掌底 y=0，实测 `_body_h≈9.23` 不变）。
  - 新 `pose_arm(root, side, p, grab_t, release_t)`：按技能进度 p 用平滑关键帧摆动手节点姿态
    （撑地 → 探进湖里下沉抓取 → 举到头顶侧上方 → 蓄力甩臂前掷 → 顺势下压 → 收回撑地），
    再用两骨 IK 反算肘部并重新摆向上臂 / 前臂 / 金箍，手腕始终连在石拳上；`restore_arm()` / `clear_throws()`
    立即恢复静止撑地；`get_hand()` / `hold_point_local()` / `blob_radius()` 供 Enemy 挂岩浆团。
  - `animate()` 仍只负责头骨呼吸与发光脉动，手臂由 `pose_arm()` 单独驱动。
- **`Enemy`（`scripts/Enemy.gd`）**：`_lava_dragons` 换成 `_lava_throws` 记录表
  （`t / side / tower / target_pos / blob / grabbed / released`）。`_lava_boss_eruption()` 随机选 1~2 座塔、
  照旧铺红圈与「岩浆来袭!」提示，按目标在首领左 / 右半场分配左手 / 右手（第二座避让同侧）；
  `_tick_lava_throws(delta)` 推进每条时间线：`GRAB_TIME` 时生成 `LavaBlob` 挂到对应手掌、
  `THROW_TIME` 时 `launch()` 脱手，期间每帧调 `LavaBossModel.pose_arm()` 摆臂；
  全部完成后 `restore_arm()` 收手。`_cancel_lava_throws()` 在 `_die()` 时取消手里 / 半空的岩浆团并收回手臂。
  `_tick_lava_throws()` 放在眩晕提前返回之前，水晶爆发时已经出手的岩浆团照常飞行结算。
- **数值与文案**：`EnemyData` 新增 `LAVA_BOSS_GRAB_TIME=0.28`、`LAVA_BOSS_THROW_TIME=0.74`，
  `LAVA_BOSS_ERUPT_WARN` 由 1.2 改为 1.5（抓取+举起+挥臂+飞行总时长，红圈相应 1.5s）；冷却 14s、
  首次 2.5s、1~2 座不变。`Main.gd`、`MapDefs.gd`、`EnemyData.gd` 的提示与图鉴描述同步为
  「伸手抓岩浆团砸塔 / 1.5 秒后随机摧毁 1~2 座塔」。

**踩过的坑**：

1. `arms` 字典在 build 循环里用 float 的 `sx`（1.0 / -1.0）做键，`get_hand(root, 1)` 用 int 查不到返回 null；
   统一改成 `arms[int(sx)]`。
2. 手臂不能只整体旋转：腕箍、袖子裂纹会与手脱节。改为「手节点关键帧 + 两骨 IK + 分段摆向」，
   腕箍按当前肘→腕 68%~90% 重新插值，裂纹跟随段刚性坐标系，折臂时袖口仍贴着石拳。
3. 熔岩湖面只比地面高约 0.07 世界单位，而石拳本身有 0.95s 高；抓取姿势必须把手下沉到湖心侧
   （`scoop_p=(±1.94s, -0.52s, 2.08s)`）让半只石拳真正浸进熔岩，再举到 `(±2.48s, 1.42s, 1.52s)`
   避开骷髅头，岩浆团在掌上局部 `(0, 0.92s, 0.18s)` 才不会悬空。
4. `hold_on()` 要把岩浆团 `reparent` 到手掌，同时特效父节点仍是 `enemies_root`（`_fx_parent` 单独保存）；
   否则 `Fx` 挂在手节点下会继承手的旋转 / 位移。`launch()` 再 `reparent` 回 `enemies_root` 并从当前全球位置起飞。
5. 时间线进度用 Enemy 记录里的 `t`（跟 `GameState.running` 暂停），不要用始终自增的 `_volcano_t`，
   否则暂停时手臂会继续摆、和未推进的投掷记录错位。
6. 挥臂动作拉长了演出，预警从 1.2s 调到 1.5s；所有提示（火山图 hint、登场播报、图鉴描述）里的秒数要一起改。

**验证**（Godot 4.7.2，`--headless` 集成测试 + 带渲染临时探针，临时文件与截图均已删除）：

- `--headless --import` 注册 `LavaBlob` 无报错；
- 无头集成测试 PASS：首领模型建立、`_body_h≈9.23`、`get_hand` 左右手位置正确；`pose_arm` 在
  p=0.28 时手沉到 y≈-1.77（湖面下）、p=0.54 举到 y≈4.83、p=0.74 前掷，结束后精确回到静止位置；
  二阶段触发后 0.36s 岩浆团挂在对应手掌节点下、0.81s 已脱手挂在 `enemies_root` 且塔未毁、
  1.5s 后恰好毁掉对应数量塔并清空记录、双手回位；首领倒下时手里 / 半空的岩浆团全部取消、塔数不变且
  `lava_boss` 组清空；
- 带渲染探针逐帧截图目视：撑地 → 双臂探入熔岩湖 → 掌中抓起岩浆团 → 举到头部两侧 → 甩臂掷出 →
  岩浆团带拖尾飞向红圈 → 落地爆炸毁塔、双手收回岸上，手臂/金箍/裂纹连接自然，未被 UI 遮挡；
- `res://smoke_test.tscn` → `SMOKE RESULT = PASS`；无头启动 `--map=volcano` 900 帧无脚本错误。

---

## 2026-12-16（三）熔心之主模型改造：骷髅头长袍首领 + 撑在岸地上的双拳

**需求**：用户提供参考图（画面中间双手撑地的骷髅头生物），要求最终 boss 模型「类似图中间的骷髅头生物，
改造成 2.5D 与火山地形相符，并且手部也像图中一样放在陆地」，替代原先的程序化发光球体占位造型。

**做法**：

- **新模型 `LavaBossModel`（`scripts/LavaBossModel.gd`，`class_name LavaBossModel`）**：
  - `build(s, body_mat)` 组装 `Center`（向 +X 偏 `0.30*s`，抵消 boss 格 `(13,7)` 世界坐标 x=-1 的偏心，
    使主体对准湖心 x≈0）：暗红长袍/肩袖、胸/袖/拳上的低亮熔岩裂纹（独立 `fissure` 材质）、
    骨白颅骨与方块牙列、深眼窝+熔火瞳光、鼻腔、后仰 `Skull` 节点（`SKULL_TILT=-0.14`）、
    额带金边熔火宝石、铜色分节弯角、头后铜/黑曜石背刃与两侧黑曜石棱晶。头部比例放大保证俯视可读。
  - **双拳落在岸地**：`HandR/HandL` 位于 `Center` 下 `(±3.235*s, 0, 2.338*s)`，换算世界约 `(±11.0, y, +1.95)`，
    对应火山图第 7 行 `"R.R.....LLLLLLLLLLLL.....R.R"` 湖南侧左右岸地格（x=1..7 / 20..26 为岸），
    避开全表塔位（含 `(8,13)/(20,13)` 等前排）。石拳由掌块、手背亮面、四根竖指柱、圆指节/指尖、
    内侧拇指、手背铜箍/金钉与熔岩裂纹组成，掌底与指柱底面 y=0 贴地；手臂分三段肩→肘→腕向前外探，
    腕部金箍接拳头。玄武岩碎块 6 段 3 环低面数并旋转，半沉湖中。
  - 视觉状态：`apply_state(root, stunned, enraged)` 按状态整组改材质色（平时骨白+橙红裂纹；眩晕全员冰蓝；
    二阶段暗红袍/橙热）并设置 `glow_base`；`animate(root, t, stunned, enraged)` 仅让头骨轻微呼吸起伏/点头、
    `glow` 自发光脉动，双手与身体保持不动（不再整只上下漂或自转，否则拳头会离开岸地）。
  - 根节点写入 `body_mat/mats/base_colors/s/skull_pivot/skull_base_pos/skull_tilt/glow_base` 等元数据。
- **`Enemy`（`scripts/Enemy.gd`）**：新增 `_lava_model` 引用并在 `_init_enemy` 清空；
  `_build_lava_boss_body(s)` 改为 `LavaBossModel.build(s)` 后 `_attach_model_body(model, 2.60*s)`；
  `_animate_lava_boss(delta)` 与 `_apply_lava_boss_tint()` 优先委托 `LavaBossModel.animate/apply_state`，
  仅在无模型时回退旧球体表现逻辑；相关注释同步为正式造型说明。
- **图鉴预览（`scripts/GameUI.gd`）**：删除 `_codex_lava_sphere()`，`VOLCANO_BOSS` 改用 `LavaBossModel.build(1.0)`；
  预览归一化改为 `span = maxf(box.size.y, box.size.x)`（仅该 Boss），否则宽模型（约 26.4×11.8 世界单位）双拳会被裁掉。
- **文案（`data/EnemyData.gd`）**：`Kind.VOLCANO_BOSS` 注释与 `desc` 同步为骷髅头造型与翼龙机制。

**踩过的坑**：

1. 初版手臂水平伸到 x≈±4.4s、拳头落在 x≈±15.0，左侧被操作提示面板遮住，且 z≈-5.5 几乎与首领同排；
   改为向前外探、拳头放到湖南侧岸地后两侧均可见、不压塔位。
2. 初版熔岩裂纹用高亮 `glow` 材质（emission 2.05+），俯视角下被强光洗成亮黄条；改为独立 `fissure` 材质
   （albedo 0.95,0.28,0.04 / emission 1.10）后呈橙红细纹。
3. 初版玄武岩碎块是 12 段球像光滑黑圆饼；改 6 段 3 环并旋转才像棱角岩石；`_ball()` 返回 `MeshInstance3D`，
   需 `rock.mesh as SphereMesh` 后再设段数。
4. 模型底部 y<0 部分沉入熔岩面（`lava_surface_y()=0.87`）被遮盖正常；但身体/拳头不能随动画整体移动，
   所以 `animate` 只驱动头骨与发光。
5. 熔心之主眩晕结束即恢复无敌，测试击杀必须先 `_enter_lava_stun()` 再 `take_damage(999999.0, false, false, "phys")`；
   签名是 `(amount, crit, show_number, element)` 而非只有 3 个参数。
6. 二阶段截图时入场特效残白会盖住染色，等约 0.9s 后再截颜色才准确（非模型问题）。

**验证**（Godot 4.7.2，`--headless` 与带渲染临时探针截图，均已删除临时文件）：

- `--import` 注册 `LavaBossModel` 无报错；无头集成测试 PASS：`_lava_model` 非空、`_body_h≈9.23`、
  marker y≈10.04；正常/眩晕/恢复/二阶段材质色与 `glow_base`（1.75/2.00/1.75/2.30）切换正确；
  二阶段手动 `_lava_boss_eruption()` 生成 2 条翼龙并在 1.7s 后毁掉对应 2 座塔、`_lava_dragons` 清空；
  眩晕后击杀 `lava_boss` 组清空且节点释放；图鉴可正常打开显示新模型。
- 带渲染探针目视：骷髅脸/角冠/宝石/长袍清晰，双拳落在湖南侧左右岸地（bbox 约 `pos=(-12.19,-2.39,-5.54)`、
  `size=(26.42,11.82,16.45)`），不被 UI 遮挡、不与前排塔位重叠；眩晕整体冰蓝、二阶段整体暗红/橙；
  图鉴「熔心之主」行新模型完整居中。
- `res://smoke_test.tscn` → `SMOKE RESULT = PASS`；无头启动 volcano 地图 1200 帧无脚本错误。

---

## 2026-12-16（三）熔心之主二阶段改版：岩浆喷发 → 召唤「熔火翼龙」扑击炮塔

**需求**：用户提供了一张火焰翼龙精灵图，指定用作最终 boss 二阶段摧毁炮台时的「召唤攻击方式」，
替代原先只在红圈处直接到点喷发毁塔的表现。

**做法**：

- **新贴图槽位 `fx_lava_dragon`（`textures/fx_lava_dragon.png`）**：从用户给的截图里裁出主体精灵
  （原图 95×121 RGBA 但 alpha 全不透明，主体包围盒 `Rect2i(12, 14, 81, 88)`），
  从边界洪泛抠掉暗色棋盘格背景（亮度 ≤ 0.21 的连通区），边缘抗锯齿像素按亮度估软 alpha
  并反解背景底色；成品 85×92 带透明通道（四周留 2px 透明边）。已列入 `TextureLib.SLOTS` 与
  `textures/README.md`。重新生成时 `textures/fx_lava_dragon.png.import` 由 `--headless --import` 产生。
- **新节点 `LavaDragon`（`scripts/LavaDragon.gd`）**：billboard `QuadMesh` 贴 `fx_lava_dragon`，
  从首领身边（`_body_h * 0.85 + 0.4` 高、绕首领 ±1 单位偏移）沿弧线（中段抬升 2.3、侧向弯 0.5、
  末段加速俯冲）飞向目标塔顶，耗时 = `LAVA_BOSS_ERUPT_WARN`（1.2s）。飞行中扇翅（脉冲改
  `QuadMesh.size.x/y`）、上下起伏（子节点 y 偏移）、每 0.055s 撒火星拖尾；落地调
  `Main.destroy_tower_by_lava(t)`，爆炸后自身淡出释放。没放贴图时回退成一颗自发光熔火球，
  攻击流程照常走通（符合「缺图回退程序化外观」约定）。
- **`Enemy`（`scripts/Enemy.gd`）**：`_lava_warnings`（预警计时表）换成 `_lava_dragons`（在飞翼龙列表）。
  `_lava_boss_eruption()` 仍随机选 1~2 座塔、照旧铺红圈预警，但改为同时在首领身边生成 `LavaDragon`
  （每座塔一条），伤害结算交给翼龙落地；`_tick_lava_dragons()` 只清理已落地/失效的引用，
  不再由 Enemy 计时应伤害。首领 `_die()` 调 `_cancel_lava_dragons()` 让半空中的翼龙散成火星取消，
  避免首领已死塔还被毁。相关提示文字由「岩浆喷发」改为「炎龙来袭 / 熔火翼龙扑落」。
- **文案同步**：`Main.gd`（`destroy_tower_by_lava` 提示、首领登场播报）、`MapDefs.gd` 火山图 hint 与注释、
  `data/EnemyData.gd` 的 `LAVA_BOSS_ERUPT_*` 注释（数值未改：冷却 14s / 首次 2.5s / 1~2 座 / 飞行 1.2s）。

**踩过的坑**：

1. source 截图虽然存成 RGBA，但 alpha 全是 1.0，棋盘格是画上去的暗色像素（RGB≈20,20,20 与 28,29,42），
   必须自己抠图；按「从裁剪框边界洪泛 + 只认暗且低饱和像素」才不会误伤精灵内部的深色细节，
   抗锯齿边再做软 alpha，避免白底上一圈灰边。
2. `LavaDragon` 的 billboard 同样会丢掉节点 scale（和 `Fx.burst` 同一个坑），出场放大 / 扇翅只能改
   `QuadMesh.size`；退场的节点缩放只对无贴图球体回退生效。
3. 临时测试里手动调 `_lava_boss_eruption()` 前必须先把 `_volcano_erupt_timer` 设大：`_enraged = true`
   且计时器默认 0 时，下一帧 `_tick_lava_boss()` 会自动再触发一次，看起来像「一次毁了两座塔」。

**验证**（Godot 4.7.2 无头模式）：

- `--headless --import` 识别 `LavaDragon` 全局类并导入 `fx_lava_dragon.png`；
- 临时集成测试（已删除）PASS：volcano 地图建 3 塔 → 生成熔心之主 → 二阶段触发后出现 1~2 个 `LavaDragon`
  且贴图为 `res://textures/fx_lava_dragon.png`（quad 尺寸 2.27×2.42）；0.55s 时翼龙已飞行且塔尚未被毁；
  1.2s 落地后恰好销毁对应数量塔、翼龙节点全部释放、`_lava_dragons` 清空；触发后立刻 `_die()` 则塔数不变、
  翼龙全取消；`tex = null` 回退熔火球也能正常落地毁塔；
- `smoke_test` → `PASS`。

---

## 2026-12-16（三）合并 `F:/godot111/merge_maze-main` 快照：火山新怪 / 矿工塔 / 熔心喷发 + 保留熔心之主

**来源**：`F:/godot111/merge_maze-main/merge_maze-main`（无 git 历史的工程快照，基准与本仓库
当前 HEAD 基本一致，差异全在对面的未提交改动）。以 HEAD 为 base、当前工作区为 ours、快照为 theirs
做逐文件三方合并（`git merge-file`），两边功能全部保留。

**从快照合入的内容**：

- **第三张图新敌人**：`HELLDEMON`（熔岩恶魔）、`FIREIMP`（火苗小鬼）、`MAGMAGOLEM`（炎岩巨魔）、
  `FIREBAT`（火翼蝠魔），含程序化 3D 造型脚本 `HellDemonModel / FireImpModel / MagmaGolemModel / FireBatModel`；
  `Waves.plan` 按 `hellfire / fireimp / magmagolem / firebat` 开关混编；`MapDefs` 火山图开启这些开关。
- **火墙 / 岩浆喷发**：`FireWall.gd`（火翼蝠魔点墙封一侧塔位）、`LavaEruption.gd`（喷发火柱，
  火翼蝠魔从湖里破浆而出用）、`Enemy` 的 `_fw_timer / _emerge_*` 与 `is_hidden` 破浆逻辑、
  `Main._lava_emerge_spot / _spawn_lava_eruption / _spawn_lava_scar`、`GameGrid.seal_slot / is_sealed`、
  `MapDefs` 火山图 `erupt_waves:[3,6,9]`（开波吞掉 1/4 塔并永久封死塔位）。
- **矿工塔**：`TowerData.Kind.MINER`、`Tower._update_mine / on_kill_bounty`、`Bullet` 矿石弹体与击杀赏金、
  `Sound` 的 `coin` 音效、`GameUI` 新商店与左下角金币显示（`textures/ui`、`score_gold.png`）、
  `models/towers/tower_miner_l{1,2,3}.glb`、`tools/gen_tower_models.py` 的 `build_miner`。

**冲突与处理**：

1. `EnemyData.Kind` / `Enemy.Kind` 枚举：两边都在末尾加值，统一成
   `... PINELORD, HELLDEMON, FIREIMP, MAGMAGOLEM, FIREBAT, VOLCANO_BOSS`（两处顺序必须一致）。
2. `Enemy.spawn / _init_enemy` 两边都加了可选参数（ours `speed_mul`、theirs `emerge`），
   统一为 `(..., hold = 0.0, emerge = 0.0, speed_mul = 1.0)`；`Main.spawn_lava_minion` 改为显式传
   `0.0, 0.0, speed_mul`，避免与对面的 `emerge` 第 8 位参数撞车。踩坑：只按位置合并会让二阶段速度倍率
   被当成 `emerge`（或反过来让火翼蝠魔永远沉在湖里），所以两处调用都按新签名改好并实测。
3. `Enemy._build` 里 `sprite_ok = true` 是两边各自分支后的共同行，三方合并把共享行只留在最后一个分支，
   导致 `VOLCANO_BOSS` 没设 `sprite_ok` 又回退到通用几何（会多叠一层球、覆盖发光材质）——已补回。
   另外 `bar_y` 条件与 `_build` 分支按两边全部 Kind 合并。
4. `GameUI`：`_build()` 同时保留 `_build_boss_bar()` 与 `_build_gold_display()`；图鉴种类列表、3D 预览、
   `_codex_suffix` 同时加入 4 个火怪与 `VOLCANO_BOSS`；`_process` 同时保留 `_update_boss_bar()`。
5. `MapDefs` 火山图：`hellfire/fireimp/magmagolem/firebat/erupt_waves` 与 `lavaboss/boss_cell` 并存，
   `hint` 合并重写（原「没有特殊怪」的说法已随新怪加入失效）；龙头装饰保留。

**验证**（Godot 4.7.2 无头模式）：

- `--headless --import` 重新导入矿工塔 GLB 与 `textures/ui`、`score_gold.png` 成功；
- `smoke_test` → `PASS`；`rift / frost / volcano` 三图各启动 120 帧无 `SCRIPT ERROR`；
- 临时联合测试（已删除）全部 PASS：三张图配置与波次（wave3 有巨魔无蝠魔、wave10 首只熔心之主且混编 4 种火怪）；
  熔心之主免疫 / 自动召唤 / 12 杀眩晕 / 射程外全局集火 / 半血二阶段（召唤物速度 ×1.35、血量 ×1.6 走新签名生效）/
  喷发毁 1~2 塔 / 眩晕恢复 / 击杀后顶部血条隐藏；四种新怪均可正常生成（火翼蝠魔破浆而出先隐身再显形）；
  矿工塔开波采矿到账；第 3 波熔心喷发吞掉 1/4 塔、封死塔位并生成 `LavaScar`；熔心之主造型复检
  （仅 1 颗占位球、无场上血条、顶部血条显示「能量 0/12」）。

---

## 2026-12-16（三）第三关最终 boss「熔心之主」：无敌召唤 → 水晶能量爆发眩晕 → 二阶段岩浆喷发

**需求**：先把第三关（炎龙洞穴）的最终 boss 完成 —— 模型先用一个球代替；平时无法被攻击并一直召唤怪物；
怪物被击杀到一定数量时水晶能量充满并爆发，所有塔都可以攻击 boss、boss 被眩晕，循环往复直到击败；
掉到一半血进入二阶段，召唤物血量与速度加强，boss 使用技能让岩浆喷发随机销毁 1~2 座塔。

**做法**：

- **新敌人 `EnemyData.Kind.VOLCANO_BOSS`（熔心之主）**：`data/EnemyData.gd` 新增枚举与数据，
  以及一组 `LAVA_BOSS_*` 常量（全部集中在这里调参）。
  - 模型占位：`Enemy._build_lava_boss_body()` 用一颗发光 `SphereMesh`（半径 0.55×体型，熔火橙红自发光），
    平时缓慢起伏 / 自转；眩晕时变冰蓝、二阶段压成暗红（`_apply_lava_boss_tint`）。
  - 固定站位：`MapDefs` 火山图新增 `"lavaboss": true` + `"boss_cell": Vector2i(13, 7)`（熔岩湖中央）。
    `Main._spawn_next()` 遇到熔心之主不走出怪口，直接生成在 `boss_cell`；`Waves.plan()` 把它排在本波第一位。
    `Main._wave_opts()` 把 `big_boss` 换成它（不会铺烬冠祭司的迷雾）。
  - **平时无敌 / 不可锁定**：`Enemy.is_lava_boss_immune()` 由充能阶段返回 true，
    `is_hidden()` 与之联动（塔不选它，溅射 / 链式 / 持续伤害 / 状态全部在入口拦截：
    `take_damage / _take_raw / apply_slow / apply_extra_slow / apply_shock / apply_dot / apply_poison /
    apply_bleed / apply_armor_break / apply_vuln`）。注意它只是「不可选」，身体和血条照常可见。
  - **持续召唤**：`_tick_lava_boss()` 每 `LAVA_BOSS_SUMMON_INTERVAL`（2.6s）调用一次
    `Main.spawn_lava_minion()`，从两条古道入口交替生成 2 只小怪（小兵 / 疾行者 / 护盾怪，
    二阶段混入重甲），血量 = 当前波成长 × 0.55，避免额外塞满同屏。
  - **水晶能量 / 眩晕循环**：`Enemy._die()` 里非首领怪死亡时通知场上 `lava_boss` 组
    → `notify_minion_killed()` 累加击杀数；每 12 只（`LAVA_BOSS_KILLS_REQUIRED`）触发 `_enter_lava_stun()`：
    眩晕 8 秒、清除异常状态、`is_global_target()` 置真。
    眩晕期间所有塔无视射程都能锁定它（`Tower._find_target / _in_range / _target_score / _start_flame_spray`），
    且目标评分给 1e9 保证优先集火；眩晕结束恢复无敌并重新计数。
    击杀时水晶处有按进度变大的蓝色波纹（`GameGrid.crystal_energy_pulse`），爆发时多层冲击环
    （`GameGrid.crystal_burst_fx`），boss 头顶 Label3D 实时显示「能量 x/12 / 眩晕 x.x 秒」。
  - **二阶段（半血 50%）**：`_on_half_hp()` 的 VOLCANO_BOSS 分支置 `_enraged`，此后召唤物
    血量 ×1.6、速度 ×1.35（`_init_enemy / spawn` 新增 `speed_mul` 参数），并启动岩浆喷发计时：
    首次延迟 2.5s，之后每 14s 随机挑 1~2 座塔，先显示 1.2s 红圈预警（`_lava_boss_eruption`），
    到点调 `Main.destroy_tower_by_lava()` 销毁该塔（不退金币、释放塔位、清理选中 / 悬停与网格占用）。
  - 图鉴 / 上帝模式 / 地图提示同步：`GameUI` 加入熔心之主行（占位球体预览 + 描述），
    上帝模式星标包含它，炎龙洞穴 `hint` 补全 boss 机制说明。
  - **Boss 血条固定在屏幕最顶部**（`GameUI._build_boss_bar / _update_boss_bar`）：
    居中贴顶的面板（宽 620、top=10、`mouse_filter=IGNORE` 不挡点地图），显示「熔心之主」、状态读数
    （能量 x/12 / 眩晕 x.x 秒 / 二阶段 · 能量 x/12）、血量数值与血条，并在 50% 处画一条半血分界线；
    配色随状态切换（普通橙 / 二阶段红 / 眩晕冰蓝）。由 `lava_boss` 组绑定：有 boss 才显示，boss 死亡后隐藏，
    上帝模式面板打开时让位隐藏。`Enemy._build()` 对熔心之主不再建场上悬浮血条（`_bar_root` 为空，
    `_build_boss_marker` 改用 `_body_h + 0.20` 定位），状态读数抽成 `Enemy.lava_boss_status_text()`
    供头顶标记与顶部血条共用。

**踩坑 / 注意**：

1. 只在 `is_hidden()` 里挡还不够：炮塔溅射（`Bullet._hit`）、火电爆炸、毒池、死亡爆炸这些路径
   都会绕过选目标直接调用 `take_damage`，所以必须在 `take_damage / _take_raw / apply_*` 入口统一拦截；
   `apply_dot` 等状态也要拦，否则无敌阶段会被挂上状态、眩晕结束时突然一起结算。
2. 眩晕期间如果不把 boss 的 `_target_score` 顶到最高，默认「最前」优先级会继续打小怪（boss 的 `progress`
   是 0），玩家会看不到集火效果。
3. 喷火塔不是子弹塔：`_start_flame_spray()` 原本把火柱长度夹在 `range_v` 内，
   「所有塔无视射程」要在这里把长度放开到实际距离，否则火柱停在半空打不到 boss。
4. 眩晕结束必须 `_clear_lava_status()`：否则残留的减速 / 易伤 / 破甲会带进下一轮无敌期，
   观感和数值都会奇怪；同时 `_lava_warnings` 在 boss 死亡时要清空，避免已死的 boss 继续毁塔。

**涉及文件**：`data/EnemyData.gd`、`scripts/Enemy.gd`、`scripts/Tower.gd`、`scripts/Main.gd`、
`scripts/GameGrid.gd`、`scripts/MapDefs.gd`、`scripts/Waves.gd`、`scripts/GameUI.gd`。

**验证**（Godot 4.7.2 无头模式实跑）：

- `res://smoke_test.tscn` → `SMOKE RESULT = PASS`；
- `--headless -- --map=volcano` 启动主场景跑 180 帧，无脚本报错，`_wave_opts()` 正确把压轴换成熔心之主；
- 用临时无头集成测试（已删除）在炎龙洞穴上连续两次全部 PASS，覆盖：
  ① 第 10 波首只出场的就是熔心之主，固定落在 `boss_cell`，平时 `take_damage` / 减速 / 灼烧全部无效且不扣血；
  ② 计时器自动召唤小怪，击杀 11 只仍无敌、第 12 只触发 8 秒眩晕并显形；
  ③ 射程外（距离 14.3 格 / 射程 3.5 格）的箭塔在眩晕期间能锁定并以最高优先级选中 boss，且能造成伤害；
  ④ 血量跌破 50% 后进入二阶段：`_enraged` / `_summoned` 置位、喷发计时启动，召唤物速度与血量按 ×1.35 / ×1.6 生效
  （随机到精英词条时只会更高）；
  ⑤ 岩浆喷发随机预警 1~2 座塔，预警期间塔不消失，1.2 秒后只销毁预警过的塔，`towers` 组与网格同步、被毁塔位恢复可建造；
  ⑥ 眩晕结束恢复无敌与不可选中、重新开始召唤倒计时；
  ⑦ 二阶段 `_process` 计时器到点自动喷发；
  ⑧ 眩晕中击杀 boss 会清空未结算的喷发预警、移出 `lava_boss` 组并正常释放节点。
- 顶部 Boss 血条用另一份临时无头测试（已删除）实跑 PASS，覆盖：无 boss 时隐藏、居中贴顶（top=10）、
  boss 出场后显示且场上无悬浮血条（头顶标记仍悬在球体上方 y≈4.54）、名字 / 初始状态「能量 0/12」/ 满血数值、
  上帝面板开合时隐藏 / 恢复、眩晕时状态文字与蓝色配色、掉血后血条宽度与数值实时同步、
  二阶段读数与红色配色、boss 死亡后隐藏；`smoke_test` 仍 PASS，炎龙洞穴主场景无头启动无报错。
- 尚未做的是人工肉眼观感验收（球体起伏 / 配色、水晶波纹、红圈预警大小）；进游戏后按以下步骤过一遍即可：
  ① 炎龙洞穴跳到第 10 波确认它悬在熔岩湖中央；
  ② 击杀小怪观察头顶「能量 x/12」、水晶蓝色波纹，满 12 只确认眩晕变蓝、所有塔集火掉血；
  ③ 半血确认二阶段提示、召唤物明显更肉更快、红圈 1.2s 后 1~2 座塔被毁且塔位可重建；
  ④ 击败后确认第 10 波能正常结算。

---

## 2026-12-02（三）静电场改为「领域伤害」：不拉电弧，DPS 不变

**反馈**：「静电场应该不让闪电塔射线，而是在静电场里收到伤害，整体 dps 不变」。

**做法**（`scripts/Tower.gd` 的 `_update_static_field`）：

- 删掉塔顶 → 目标的 `Fx.bolt` 和每次结算的开火音效：电场塔本身不再「发射」任何东西，
  伤害只发生在敌人站在圈里的时候；
- 伤害结算完全没动：仍然每 `1/攻速` 秒对 `range_v` 内所有敌人结算一次
  `FIELD_COEF`（0.60）倍面板伤害，总 DPS 与拉电弧的版本完全相同；
- 只保留被电到的敌人身上一小簇 `Fx.bolt_burst` 电花（数量仍受 `FIELD_VFX_MAX` 封顶），
  让玩家能看出「站在圈里正在掉血」，又不会看到一条从塔上打出去的射线。

**验证**：探针实测 L3 静电场对单个坦克每跳 30.6 伤害（19 × 2.44 × 1.10 × 0.60），
5 跳共 153、稳态 DPS ≈ 34，与改动前一致；截图确认塔与敌人之间没有任何电弧、敌人身上有电花；
`smoke_test` → `PASS`；裂谷 `--soak=10` 无 `SCRIPT ERROR`（59.4 fps）。

---

## 2026-12-02（三）裂谷塔位微调：右上角并排两格只留一格，右下角贴边格删除

**反馈**：「把上面的红圈改成一个布防位，下面的删了」——右上弯道内侧的两块布防台并排挤在一起，
右下角贴近底边 / 基地的那一格也多余。

**做法**（`scripts/MapDefs.gd` 的 `"rift"` → `slot_ban`）：

- 右上角内侧原来采样出 `(25,5)` 和 `(24,6)` 两格（斜对角相邻，摆塔时互相挡视线、也占掉同一段射程），
  只留靠路口的 `(25,5)`，把 `(24,6)` 去掉；
- 右下角 `(23,19)` 离地图底边和基地都近，整格去掉，门口留出空地；
- 两格都走 `slot_ban`，不动 `SLOT_MOD`，整张图的采样密度不受影响。

裂谷布防台 **19 → 17**，`README.md` 的计数同步改成 17。

**验证**：无头探针打印 `build_slots` = 17 格，`(24,6)` / `(23,19)` 已消失、`(25,5)` 保留；
实机截图确认右上弯道内侧只剩一块台子、右下角贴近底边处没有台子；`smoke_test` → `PASS`。

---

## 2026-12-02（三）闪电塔三条变异重做：乌云落雷 / 粗雷射线 / 全射程电场

**反馈**：「闪电塔的雷暴变异改成召唤乌云劈闪电，过载改成更粗的雷电射线，
静电场改成攻击范围内覆盖着电场。」

**做法**（`scripts/Tower.gd` + `data/TowerData.gd`）：

三条变异都不再走「子弹飞过去」那套，但**伤害结算全部复用 `Bullet._deal()`**：
`Tower._damage_pack()` 造一发不进场景树、不飞行的子弹（`chain = 0`、`splash = 0`），
调用方自己决定打谁、吃多少系数。暴击、处决协议、感电、减速、毒 / 流血这些
「命中附带」只有一个实现，不会因为变异而漏挂。

- **雷暴**（`is_tesla_storm` / `_shoot_storm` / `_update_storm` / `_storm_strike`）：
  开火不再从塔口劈直线，而是在目标头顶召一朵乌云（8 团压扁暗紫球 + 云底一颗脉动电核）。
  云存活 1.05 秒，每 0.30 秒落一道雷：主目标吃 **0.34 倍面板伤害**，再顺路跳 2 个目标各 **0.24 倍**。
  **每道雷都重新挑最近的敌人**，主目标中途死掉也不会对着空气劈；云跟随新目标整体平移
  （一座塔只保留一朵云）。被首领压制时云不消失、只停雷，压制结束接着劈。
- **过载**（`is_tesla_overload` / `_shoot_overload`）：一道**粗雷射线**直插目标 ——
  主折线宽 0.26（普通电弧 0.09 的三倍），底下一道 0.30 宽的实心亮带，两侧各缠一道 0.09 细雷；
  落点 1.2 范围内其余敌人吃标准 55% 溅射。`TowerData` 把伤害提到 1.55 倍补偿失去的链式。
- **静电场**（`is_static_field` / `_update_static_field` / `_rebuild_field`）：
  彻底没有单发，按 1/攻速 电击**圈内所有敌人**（每次 0.60 倍面板伤害），
  再从塔顶朝最多 6 个目标拉电弧。地面罩子是新的 `FIELD_SHADER`（极坐标细电弧 + 外沿亮环 +
  涟漪），尺寸永远等于 `range_v`；`_rebuild_field()` 挂在 `_build_body()` 里，
  和射程圈、冰雾走同一套重建时机，升级 / 卡牌改射程后不会和圈脱节。
  电场用变异色往电蓝压一档，和品红闪电分开。

**坑**：

1. 静电场 shader 第一版用「fbm 过阈值」画电弧：三层 fbm 的值域是 0~0.88、均值只有 0.44，
   阈值卡在 0.70 时整片电场**只剩一个外圈**；把阈值降到 0.5 能看见，但低频噪声变成一大片粉雾。
   最终改成「被噪声扭过的正弦尖峰」`abs(sin(a * 9 + n * 9 + TIME * 1.4))`：
   只有靠近峰值的一小段留亮，才是细电弧。
2. 乌云第一版直径 2.5 世界单位、悬浮高度 3.1：俯视角下正好糊在小兵脸上，还把路面挡掉一半。
   整团压到 1.6 单位以内、抬到 5.6（塔高 4.8）以后才读成「天上的云」。
3. 过载只画 `Fx.bolt` 时，宽电弧的外圈是加色柔光，叠在亮草地 / 电场上会被洗成半透明粉，
   看不出「比普通闪电粗一倍」。补一道 `Fx.tracer` 实心亮带垫底，粗雷才立得住。
4. 落雷 / 粗雷只有 0.15~0.20 秒，探针按固定间隔连拍很容易全部拍空；
   必须在触发落雷的**同一帧** `await RenderingServer.frame_post_draw` 再截图。

**验证**：探针在裂谷摆 L3 三座电塔各选一条变异，确认「乌云 + 落雷」「粗雷射线 + 落点小爆」
「整片射程的蓝色电场」都能看清；再叠三座静电场 + 24 只小兵同屏 60 fps；
`smoke_test` → `PASS`；裂谷 `--soak=10` 无 `SCRIPT ERROR`（59.4 fps）。

---

## 2026-12-02（三）电塔塔顶加特斯拉线圈

**反馈**：给雷电塔顶部加上参考图里那种特斯拉线圈塔。

**做法**（`tools/gen_tower_models.py` 的 `build_tesla()`，重新生成
`models/towers/tower_tesla_l{1,2,3}.glb`）：

- 头顶先垫一块**带六颗铆钉的铁领圈**，线圈才有「装在塔上」的支点；
- 线圈是一摞**搪瓷白铁浅碟**（`coil_ring()`：两段 cyl 拼成下窄上宽的碟形），
  每圈碟沿压一道品红发光薄片 —— 俯视角下就是一圈圈亮边；
- 中间穿一根深铁**立柱**，圈与圈之间留 14% 空隙，能看见骨架才像线圈而不像叠碗；
- 圈数 **L1 三圈 → L2 四圈 → L3 五圈**，半径每圈收 11%，整摞高度固定 0.105；
- 最上面是顶帽 + **悬浮等离子球**（球底离帽顶留缝），满级再加两颗小等离子。

**坑**：

1. 线圈半径一开始给到 0.238（约塔身宽的 3/4），在塔顶像扣了一只灯罩，肩甲和胸甲全被盖住。
   压到 0.150（≈肩甲内缘 0.16）以后，线圈成了「冠」，两翼的品红电光也重新露出来。
2. 线圈高度**必须固定**：`Tower.gd` 会按总身高把模型缩放到 4.0/4.4/4.8 世界单位，
   如果线圈随等级越堆越高，低级的塔身就会被整体缩水。
   实测模型总高由两翼电弧决定（L1 0.97 / L3 1.42），线圈没有改变这个数值。
3. 造型配色沿用塔身的铁灰 + 品红（而不是参考图的青色），
   和 `Fx.bolt` 的品红闪电、塔身符文保持一致，避免塔顶和特效打架。

**验证**：探针在裂谷地图摆 L1/L2/L3 三座电塔，近景确认线圈圈数递进、碟沿清晰、
悬浮球与顶帽之间能看到缝隙；`smoke_test` → `PASS`；裂谷 `--soak=10` 无 `SCRIPT ERROR`（59.4 fps）。

---

## 2026-12-01（二）地面装饰：裂谷加树 / 花 / 草丛，霜渊加雪松 / 雪堆 / 冰棱

**反馈**：「可以给第一张图加点树或花啥的，第二张图加点关于雪原的装饰。」

**做法**：新增一套**通用散布装饰**（`scatter` 地图字段 + `GameGrid._make_scatter()` /
`_build_scatter()`），两图共用同一套摆放规则，只是配置不同：

- `"rift"`：`{"tree": 15, "flower": 24, "tuft": 34}` —— 阔叶树（树干 + 三球树冠）、
  六朵一丛的小花（白 / 粉 / 黄 / 紫）、四片张开的草丛。
- `"frost"`：`{"pine": 12, "mound": 12, "shard": 9}` —— 雪松（三层锥形树冠 + 顶尖积雪）、
  半埋进雪里的风堆、几根带冷光的冰棱。

**摆放规则**（`_make_scatter`）：候选格必须不是路 / 水 / 熔岩 / 家 / 出生点 / 破冰小径 /
已有装饰 / 布防台；**在布防台生成之后才铺**，所以塔位一格不少（裂谷 19、霜渊 26 不变）。
排序用「格坐标哈希」而不是随机数，每次进图摆位完全一样；同种装饰按切比雪夫距离隔开
（树 3 格、雪松 2 格、花 1 格、草可相邻），树 / 雪松还要求离塔位 2 格，避免树冠糊住塔。
小花和草丛额外要求离路面 ≥2 格 —— 路面是平滑过的带子、比格子宽，贴着放会从沥青里长出来。

**三个坑**：

1. 裂谷第一版直接铺 `tile-tree` 瓦片：那是**整块瓦片**，自带 Kenney 的旧草皮贴图，
   放到新的程序化草地上会多出一块颜色不一样的浅绿方块。改成「草地瓦片 + 程序化树」。
2. 雪松第一版整棵染白（雪压松针），俯视角下只剩白色的顶面，在雪地里彻底看不见；
   改成深绿青的三层锥 + 只在顶尖压一小撮雪。锥体也要**窄而高** —— 三圈肥锥叠起来
   近看是一块深色多边形，像石头。
3. 雪堆第一版是「一大一小两个球」，看着像正在堆的雪人；改成两坨压扁半球横向错开叠成一道风堆，
   并且用 6 段 3 环的低模球，棱面才和低多边形风格一致。

**性能**：每种部件合成一个 MultiMesh（裂谷 5 个 draw call、霜渊 4 个），
颜色走 instance color，一丛花里能同时有四种颜色而不用拆材质。

**验证**：两图拍近景 / 远景确认树不穿模、花草不上路、雪松在雪地上可辨；`smoke_test` → `PASS`；
三图 `--soak=10` 无 `SCRIPT ERROR`（裂谷 59.0 / 霜渊 59.4 / 火山 59.4 fps，与改动前一致）。

---

## 2026-12-01（二）陆地质感：草地 / 雪地 / 火山灰都加细节层 + 微凹凸

**反馈**：「把陆地的画质再调高一点。」

**问题**：三种地面放大后都是「一张平色板」—— 草地是 Kenney 草皮贴图里的一整块纯绿，
雪地 / 火山灰只有两层低频噪声，远看是云斑、近看是糊开的色块，没有任何踩得住的高频细节，
而且全都是纯平法线，俯视角下没有起伏感。

**改法**（`scripts/GameGrid.gd`）：

- 新增 `GRASS_SHADER` + `_collect_grass_tile()`：草地**保留 Kenney 瓦片的几何**（斜切边是地砖的
  立体感来源），只把材质换成程序化草皮 —— 大块深浅 → 干黄斑 → 双方向拉长的草叶纹 → 细颗粒；
  `palette.grass` 仍然作为 `tint` 乘在基础色上，换图调色不用改代码。
- `SNOW_SHADER` 重写：风蚀雪脊（把一个方向的频率压扁）→ 压实雪斑 → 细雪粒 → 稀疏冰晶反光。
- `ASH_SHADER` 重写：大块 + 中频灰烬堆 → 浮石亮点 / 黑曜石碎屑暗点 → 细砂颗粒 →
  噪声扭曲后的龟裂纹（原来的两组正弦直线像划痕，现在是会拐弯、会分叉的裂缝）。
- 三者都在 fragment 里用**高度场差分**算扰动法线（`NORMAL = (VIEW_MATRIX * vec4(nrm, 0)).xyz`，
  fragment 的 NORMAL 是视图空间），地面在有方向光时才不是一块死平的色片。

**坑**：草地的瓦片材质原本是 `BaseMaterial3D`，`_build_ground` 里那套 `albedo_color` 染色 +
`vertex_color_use_as_albedo` 只对 `BaseMaterial3D` 生效；换成 `ShaderMaterial` 后自动跳过，
所以 tint 必须走 uniform。另外程序化噪声频率不能太高（地面占满屏），细颗粒控在 ~10 就够，
再高在移动时会出现爬行的摩尔纹。

**验证**：三张图拍近景 / 远景对比（草地不再是绿板、雪地有雪粒和雪脊、火山灰有碎石和龟裂）；
`smoke_test` → `PASS`；三张图 `--soak=10` 无 `SCRIPT ERROR`（裂谷 59.4 fps，与改动前一致）。

---

## 2026-12-01（二）霜渊冰面重画：从「白色大弧」改成多边形冰板

**反馈**：「第二张图的冰太丑了改的好看一点。」

**问题**：冰面裂纹是低频脊线噪声取并集，`smoothstep` 的过渡区间又开得很宽（0.93→0.997），
于是每条缝都变成一根**发亮的粗白管**，成片连起来像珊瑚 / 雪糕包装纸；冰面本身还有一大片
低频噪声糊成的奶白色斑块，看上去像塑料膜。

**现在的画法**（`ICE_SHADER`，只改着色器、不动地形）：

- **主缝 → Voronoi 边**：3×3 采样取 F2−F1 的距离差，冰面被切成**直边的多边形平板**，
  这才是湖冰真实的板状开裂；网格先用 fbm 轻推 1.4 个单位，避免马赛克感。
- **细裂缝**：世界坐标先被 fbm 扭曲，再取脊线窄带 —— 会拐弯、分叉，不再是同心圆。
- **线宽**：固定在世界尺度（主缝 0.012 / 细缝 0.010、0.008），`fwidth` 只用于抗锯齿，
  并按 `覆盖率 × (目标宽 / 实际宽)` 衰减 —— 远看自动变淡，不会远距离糊成一片白。
- **霜粉**：权重从 0.34 降到 0.20，冰的底色不再被奶白吃掉；每块板再用格心 hash 给 ±3% 色差。
- **冰沿**（`_build_ice_field`）：冰面比融水高 0.02，俯视角下这条落差会在接缝处漏出一线雪地
  （视差缝，之前看到的那条亮边就是这个）。现在给每条「冰 → 融水」的边补一小片竖直面
  （新节点 `IceWall`，0.66/0.84/0.95 的亮青，`cull_disabled`），读作冰壳侧壁的厚度。

**坑**：一开始怀疑亮边是 `IceShore` 叠在内部格上，但把 `IceField`/`IceShore` 藏掉单独看融水是干净的、
亮边仍在 —— 说明是两层水面 0.02 高差造成的视差缝，跟 shore 无关。另外 `fwidth` 必须配覆盖率衰减，
只做 `smoothstep` 抗锯齿的话远处裂缝会变粗变亮。

**验证**：探针拍近景 / 整图（冰板接缝、细缝、冰沿都正常）；`smoke_test` → `PASS`；
`--map=frost --soak=10` 无 `SCRIPT ERROR`（59.4 fps）。

---

## 2026-12-01（二）炎龙洞穴布防台：34 → 23 个，木台换成火山岩石台

**反馈**：「把布防台减少一点，然后布防台的地面更符合火山一点。」

**数量**：这张图的默认采样在湖岸两侧本来很稀，之前为了凑出「沿湖排开的塔位」用 `slot_add`
补了 6 格，结果补成了**一堵台子墙**（x=5 一列连排 7 个）。现在只留 `(5,9)`、`(5,11)` 两格，
再用 `slot_ban` 去掉 7 格（贴太密的 `(5,10)`、最外圈 `(1,14)`、家门口两排的 `(12,15) (17,15)`
`(12,19) (16,19) (17,19)`），总数 **34 → 23**，和霜渊 26 / 裂谷 19 同一档。

**台面**：新增地图字段 `slot_style: "stone"` → `_build_stone_slots()`：

- 八棱浅灰火山岩台（CylinderMesh，8 段，上窄下宽），台面略低于塔底，塔建上去照常「陷」进去一点；
- 台面 2×2 四块深灰碎石（1 个 MultiMesh，逐块抖大小 / 位置 / 微转角）；
- 台脚换成**橙色余烬亮边**（原来草地版是青光）：熔岩主题下「能建塔」也读得懂，
  浅色石台在深灰火山灰上又是唯一的高明度块，满屏也能一眼找到塔位；
- 三个 MultiMesh = 3 个 draw call，和草地版 / 雪地版一致。

**坑：台面碎石第一版摆成了十字**（中心一块 + 四向各一块），远看像个「+」图标；
改成 2×2 四块后又像一扇窗，最后给每块加 ±5% 大小抖动、±0.007 位置抖动、±0.04 弧度转角才像碎石面。

**顺带**：外围岩壁的 tint 从中性灰改成压红 —— Kenney 岩石模型自带绿苔，中性灰乘出来是脏橄榄绿，
压成暗红才像玄武岩。

**验证**：探针打印台位（23 个）并拍近景 / 整图确认石台材质与密度；三张图 `--soak=10` 无
`SCRIPT ERROR`；`smoke_test` → `PASS`。

---

## 2026-12-01（二）第三关「炎龙洞穴」：中央火山熔岩地图（本轮只做地图，不加首领 / 专属小怪）

**反馈**：按参考图做第三关 —— 火山口正中一大片熔岩，道路绕着熔岩盘下来，最后在底部汇合；
**这一轮先把地图做出来，boss 和小怪都不用加**。

**落点**：`scripts/MapDefs.gd` 新增 `volcano`（`order = 2`），`GameGrid` 增加一种新地形和两种新表现。
因为地图切换器 / 下一关按钮都是读 `MapDefs.ids()` / `next_id()` 的，UI 一行没动，
三张图的顺序自动变成 裂谷 → 霜渊 → 炎龙。

**布局**（21 × 28 地形表）：

- 中央熔岩湖 `L`：最宽 12 格（x 8..19）、上下 11 行（y 2..12），顶部收窄成火瀑、底部拖一条小舌头（y=13）；
- 两条龙门古道：左上 `(1,0)` / 右上 `(26,0)` 进来，沿两侧崖壁下到 y=15，再往下拐到 y=17，
  从**东西两侧**贴到水晶（参考图里守誓台在底部正中）；
- 水晶 2×2 放在 `(13..14, 16..17)`。**没有放在最底两行**：底部的塔栏商店条会把水晶整个压住，
  上移两行后正好露在商店条上方，下面两行还能摆一排塔；
- 34 个布防台：默认采样在湖岸两侧只剩零星几格（`(x+y)%3` 抽稀），用 `slot_add`
  点名补了 6 格，湖岸才排得出一整列塔位（参考图就是这样）；
- 四角玄武岩方尖碑 + 湖岸两只熔岩香炉，撑起「火山祭坛」的画面。

**新地形 `L`（熔岩）—— 为什么不复用冻湖的 `I` / `W`**：
这两个字符进的是 `_water_set`，会连带触发 `has_water()`（波次里自动塞碎冰者 / 霜崽）、
lane 过水自动架桥、水面阴影等一整套水域逻辑。熔岩只是「会发光的障碍」，
所以单独存 `_lava_set`：挡布防台、挡石头、挡道具，铺发光熔岩面，其余一概不管。

**熔岩面**：逐格方片（和冻湖同一套路），一个 `LAVA_SHADER`：
世界坐标噪声（两层反向漂移）+ 亮黄等值线裂缝，自发光 0.85，颜色可由 `palette` 的
`lava` / `lava_hot` / `lava_crust` / `lava_glow` 覆盖。
外面再铺一层**外扩 0.22 的焦黑结壳**（比熔岩面低 0.025），把逐格台阶的边缘包进岩壳里。

**坑：熔岩别直接用草皮染色**。第一版把 `ground` 设成 `"grass"` + 深红色 tint，
结果 Kenney 草皮本身是绿的，乘完是一层脏橄榄绿，完全不像火山灰。
新增 `ground: "ash"` + `ASH_SHADER`（世界坐标噪声 + 两组正弦交线压出细裂纹），
`palette` 的 `ash_a` / `ash_b` 调明暗 —— 和雪面一样，换几何 + 换材质，不靠染色。

**坑：地形表少一行不会报错，只会「整张图往上挪一格」**。改装饰表时误删了一行，
Godot 只在日志里打一句 `WARNING: GameGrid: 地图 volcano 的地形表行数 20 != 21`，
画面看起来只是「y=15 那行石头长到路上了」，很难第一眼发现。以后改表先看这句 warning，
或者让探针打印 `decor.size()`。

**坑：熔岩湖第一版画太大了**。16 格宽 / 14 行高时，道路和塔位全被挤到屏幕边缘、被左右面板挡住，
整屏只剩一坨熔岩。缩到最宽 12 格后才回到参考图的比例（熔岩约占画面宽度 45%）。

**顺带**：结算面板「前往下一张图」的文案原来写死「东侧的裂口后面是……潮水还没退干净」，
从霜渊去炎龙时完全不搭；改成中性的「古道的尽头是『…』—— 新的战场」。

**验证**：三张图逐一无头加载 + `--soak=10` 压测，无 `SCRIPT ERROR`；
`smoke_test` → `PASS`；`MapDefs.ids()` = `[rift, frost, volcano]`、`next_id("frost")` = `volcano`；
全图截图确认熔岩 / 石道 / 塔位 / 水晶都在画面内且互不穿模（探针用完即删）。

---

## 2026-12-01（二）闪电塔整体重做：铁甲塔身 + 品红折线电弧 + 落点电刺

**反馈**：三张参考图 —— ①塔的外观要改成「铁灰铠甲核心 + 两翼品红电光 + 胸口符文宝石」；
②攻击特效要改成一道**横着劈过去的折线闪电**，末端爆开一簇短刺；③颜色统一成品红。

**旧造型为什么不行**：原来是「金托碗 + 发光蓝球 + 金翼片」，和参考图完全不是一回事，
而且蓝球在雪地图上和白底混在一起。这次连模型带数值色一起换掉。

**模型**（`tools/gen_tower_models.py` 的 `build_tesla()` 整段重写，重生成三张 glb）：

- 底座：深铁鼓座 + 顶面一圈品红电光环（整座塔唯一一条地平线亮线）；
- 躯干：下宽上窄的冷灰棱台 + 胸口中缝 + 亮色压边，「铁甲」的重量感靠这两圈外翻的裙甲；
- 胸口：紫晶宝石 + 三点符文，肩甲外张、顶上一颗紫晶；
- 两翼：品红电光珠链（白亮芯 + 串在芯上的等离子球），L1 一束 / L2 翼尖补一颗电晶 / L3 两束；
- 冠：L2 起头顶电晶，L3 再补两枚小尖。三角面 1408 / 1472 / 2536，高度 0.97 / 1.19 / 1.42，
  三档远看能分清。

**坑：生成器里不能用随机数**。电弧的折线抖动全部换成 `sin`；
否则每次跑生成脚本，三个 glb 都会「看起来一样但字节不同」，git 里每天多三条无意义改动。

**特效**（`scripts/Fx.gd` 新增 `bolt()` / `bolt_burst()`，一层通用件）：

- `bolt()` 沿路径做中点抖动（抖动方向 = 线段 × 镜头方向，俯视角下折角最明显），
  再用 `SurfaceTool` 把每一段拼成**正对镜头的带子**。一条电弧只建一个 mesh ——
  链式闪电一次跳 4 下，若「每段一个节点」开火瞬间会多出几十个节点和材质。
- 分三层：外圈加色柔光 / 本体实心色 / 白色亮芯。`bolt_burst()` 同理：中心一小团亮光 +
  7 根带折角的短刺。
- **坑：亮背景上加法混合会把颜色烧成白的**。第一版三层全用 `BLEND_MODE_ADD`，
  预览（深色背景）很好看，一进霜渊就只剩几个白点 —— 白雪 + 泛光直接饱和。
  现在只有外圈柔光保留加法（它的任务就是「亮」），**本体和亮芯改普通 alpha 混合**，
  实心品红压在白底上才读得出颜色。本体色还比主色再压深一档（多加一点蓝紫），
  否则纯亮品红在白底上像粉笔。

**瞬时命中**（`scripts/Bullet.gd`）：

- 闪电塔的子弹在 `_process` 第一帧就直接 `_hit(dest)` 并 `queue_free()`，弹体只活一帧。
  不改的话电弧要等光球飞到位（约 0.3 秒）才画得出来，
  玩家看到的是「先一颗球慢慢飞，到了才凭空亮起一道电」—— 完全不是闪电。
- 链式每一跳都从**上一跳的落点**劈一道 `Fx.bolt` 过去，落点补 `bolt_burst`；
  玩家能顺着电弧看清这次一共电到了哪几只。原来的 `_spawn_flash` 双重闪光删掉了。
- 新增 `_origin`（在 `configure()` 里取 `global_position`），链式第一段才有正确起点。

**颜色统一**（同一个品红贯穿「塔 → 弹 → 电弧 → 感电」）：

- `Fx.BOLT_COLOR = Color(0.96, 0.34, 1.0)`，模型里的 `TESLA_GLOW` 用同一个值；
- `data/TowerData.gd` 的 `KIND_TINT[TESLA]` 和 TESLA 的 `"color"` 从蓝紫 `(0.62,0.52,1.0)`
  改成品红 `(0.95, 0.38, 1.0)`；
- `Tower._shoot()` 给闪电塔补一记品红枪口闪光（其余塔不变）；
- `Enemy._update_tint()` 的感电色从淡紫改成品红，和电弧对上。

**验证**：临时探针在霜渊实拍（塔 `(22,15)` 打雪径上的坦克），确认电弧在白雪上清晰可辨、
末端有尖刺簇、塔身铁甲和品红宝石一眼能认出来；`smoke_test` → `PASS`；
霜渊 / 裂谷各 10 秒无头压测（`-- --soak=10`）无 `SCRIPT ERROR`。

---

## 2026-11-30（六）布防台微调：霜渊 (21,15) 删掉、裂谷 (3,12) 删掉、霜渊那格后改为挪到 (22,15)

**反馈**：截图里红圈标出的两个布置位不要（霜渊冰湖东南角那格、裂谷左下角那格）。
之后又有一轮：「把红圈再往左边移动一点」—— 圈的是 `(23,15)`，意思是这一排的台子整体往左挪一格，
所以最终霜渊那一排是 `(22,15)` 这一格，`(21,15)` / `(23,15)` 都不要。

**怎么定位到格子的**：截图是斜俯视投影，肉眼对格子容易错一行。写了个临时探针，
用和 `Main._build_camera()` 完全一致的相机参数（`fov=55`、`KEEP_WIDTH`、
`h = max(28,21)*2*0.75 = 42`、`back = h*18/21`）把 `grid.build_slots` 的格子中心
`unproject_position()` 成截图像素坐标，再和红圈中心对：霜渊 `(21,15)` / `(23,15)`
（投影 x 与截图吻合）、裂谷 `(3,12)`（左边 `(2,12)`、右边 `(6,12)` 保留）。

**改法**：布防台是 `_make_build_slots()` 全局采样出来的（离路 2 格 + `(x+y)%3`），
不能改采样规则去迁就两格。给地图数据加了两个可选字段：

- **`slot_ban`**：点名去掉的格子，循环时跳过；
- **`slot_add`**：点名补上的格子，只跳过 `(x+y)%SLOT_MOD` 这层稀疏采样，
  离路 2 格 / 不贴水 / 不压装饰这些硬条件照旧要过。

两个字段配合就实现了「这一格往旁边挪一格」而不动整张图的密度。

**顺带**：布防台的模型 / 可建造判定都来自 `build_slots`（`_build_slot_markers()`、
`is_build_slot()`），所以减掉 / 挪走的格子台子和点击判定一起跟着变，不会留个空壳。

**验证**：探针复查 —— 霜渊 27 → 26 格（`(22,15)` 在、`(21,15)`/`(23,15)` 不在），
裂谷 20 → 19 格（`(3,12)` 不在，邻居不变）；`smoke_test` → `PASS`；两张图各跑 10 秒无头压测无
`SCRIPT ERROR`。

---

## 2026-11-30（五）碎冰者上岸前先往下蹭一格 —— 横穿路线统一从画好的东岸口子上岸

**反馈**：「每次碎冰者上岸时，有可能会往下走一下再上岸，我就要它直接上岸。」

**复现**：用临时探针把霜渊两条雪径起点（`(8,0)` 洞顶 / `(0,10)` 西侧）的
`GameGrid.swim_route_home()` 全打了一遍，差别立刻出来：

```
起点 (8,0)  : … (9,10) (10,10) … (19,10)[水止] (20,10) (20,11) (20,12) (20,13) …
起点 (0,10) : … (7,10) (8,10) … (19,10) (19,11)[水止] (20,11) (20,12) (20,13) …
```

西侧入口那条线上，怪**都游到岸边了，还要在水里往下多蹭一格 `(19,10)→(19,11)` 才上岸**。
这正是玩家看到的「往下走一下再上岸」，而且只在西侧出生时出现，所以是「有时候」。

**根因**：`swim_route_home()` 只有「起点所在雪径经过 `swim_cross` 入口格 `(9,3)`」时
才走地图上画好的横穿路线（`_route_via_swim_cross`）；西侧入口是另一条 lane，
`lane.find(head) < 0` → 整段交给 A* 兜底。而 A* 里水面每格只算 `WATER_COST = 0.85`
（故意的：不然它宁愿绕湖也不下水），于是「在东岸往下一格再出去」比「直接在东岸出去」
总代价便宜 0.15 —— A* 每次都挑这条。出水口也就跟着掉到 `(20,11)`。

**改法**

- `GameGrid.gd`：把 `swim_route_home()` 里的内联 A* 抽成 `_swim_astar(begin, goals)`，
  逐格 → 返回格式的打包抽成 `_swim_route_pack(cells, lead)`（水面段下标整体后移那段逻辑照旧）。
- 新增 `_route_via_swim_exit(from)`：`swim_cross` 存在但起点不经过入口格时，
  **A* 只走到画好的出口格** `(20,10)`，再接出口所属雪径回家。路径上一滴水都没有、
  或起点本来就在出口附近时返回空，交回原来的 A* 兜底 —— 否则上帝模式在出口东边刷怪，
  会为了「套横穿路线」先往回走一大段。
- `Enemy.gd`：`_update_swim_state()` 的判定上界从 `_swim_to` 放宽到 `_swim_to + 1`
  （且 `path_world` 里确实还有下一格时才放宽）。原来它在**最后一格水面**就冒头，
  再走一步才算上岸；现在「水面最后一格 → 岸格」这一段仍算游泳，身体正好在岸格里浮起来。

**踩坑**

- `path_idx` 是「下一个路点」的下标，而 `path_world[0]` 是出生点，所以要 `+1`
  （`_swim_from/_swim_to` 已经这么算过）。判断「还在不在水里」时，
  `path_idx <= K` 游的是 `cells[K-2] → cells[K-1]` 这一步，出水点落在 `cells[K-1]` ——
  想让它落在岸格上，K 得是「最后一格水面下标 + 2」，这就是 `_swim_to + 1` 的来历。
- 不加 `+1` 的越界保护会出问题：假设水面段一直延续到路径最后一格（直接停在基地），
  `path_idx` 永远够不到上界，怪就再也不会浮起来（也就一直不可锁定）。

**验证**

- 探针（临时场景，跑完即删）真跑两只碎冰者：
  - 下水：`(5,10)`→`(6,10)` 水面 / `(9,6)`→`(9,7)` 水面（入水口没变）；
  - 上岸：两处入口**都在 `(20,10)`**（画好的东岸口子），中间泳段是笔直的第 10 行，无下蹭。
- `smoke_test` → `PASS`；霜渊 / 裂隙各跑一遍无头压测（`--soak`）无 `SCRIPT ERROR`，
  fps 59.6~59.7 与改动前一致。

---

## 2026-11-30（四）怀疑是引擎 / 驱动的问题 —— 加帧时间日志 + 两种渲染器的 A/B 启动脚本

**反馈**：感觉不是画质的问题，是引擎的问题。而且症状是**整台电脑像陷入慢动作**，
游戏内游戏外都没法操作。

**先量一遍「引擎到底累不累」（之前没测的场景）**

无尽第 30 波、20 座塔、2 倍速、自动连波跑 90 秒：

| 指标 | 数值 |
| --- | --- |
| fps | 稳定 60（帧上限 60） |
| 逻辑 `TIME_PROCESS` | 6.5~8.7ms（26 只怪时偶尔 19ms） |
| 物理 | 0.1~0.3ms |
| 同屏敌人 | 13 → 98（没到上限 140） |
| 绘制调用 | 554 → 1594 |
| 内存 | 113 → 122MB 后走平，节点 960 → 1601 |

也就是说**在这台机器上，游戏自己既不吃 CPU 也不吃满显卡**。可症状是整机慢动作，
那就说明卡的不是「游戏算不过来」，而是别的地方 —— 引擎/驱动/系统这一层。

**为什么「引擎」这个怀疑站得住**

- 官方文档明确写：Compatibility（OpenGL）**没有 ubershader**，新材质第一次出现时只能现场编译着色器，
  这就是「玩到途中突然卡一下」的来源；Forward+/Mobile（Vulkan）用 ubershader 绕开了这个。
- 社区里有同版本（4.7.2）+ Intel 核显 + Windows 10 的报告：整个 PC 冻住、Ctrl+Alt+Del 都按不出来；
  也有长期反馈「OpenGL 路径跑久了会把驱动搞崩，整机画面掉到爬」。
- Windows 窗口化游戏本身就会被桌面合成拖累（官方 jitter_stutter 文档专门讲这个）。

**这一轮做了什么（先把证据拿到手，不再猜）**

- **帧时间日志**：每秒一行摘要 + 每次 >100ms 的长帧单独一行，写到 `user://perf.log`，
  并在启动时打印完整路径。摘要含 `fps / 帧时间 / 最差帧 / 长帧数 / 绘制调用 / 节点 / 内存`，
  长帧行带**系统时间**，可以和 Windows 事件查看器、任务管理器的时间点对上。
  文件头记渲染器、驱动名、显卡、窗口尺寸、刷新率、CPU 核数、内存。
  正常玩一小时约几百 KB。
- **两个 A/B 启动脚本**（工程根目录，双击即可）：
  - `run_opengl.bat` —— `--rendering-method gl_compatibility`（现在的路径）
  - `run_vulkan.bat` —— `--rendering-method mobile`（Vulkan，走另一条引擎路径，且有 ubshader）
  两个都是**直接启动游戏、不经过编辑器**，顺便把「编辑器开销」这个变量也排除掉。
- 日志里的渲染器用 `RenderingServer.get_current_rendering_method()` 取，不是工程设置里的默认值 ——
  否则用命令行切了渲染器，日志还写着 gl_compatibility，白记。

**验证**

- `--rendering-method mobile` 能正常跑起来（Vulkan 1.4.325 / Forward Mobile），只有一条
  「SSAO 在 Mobile 渲染器不可用」的警告 —— SSAO 在 Compatibility 里本来也是被忽略的，等于没损失。
- 两种渲染器启动后，`perf.log` 头部正确写出 `gl_compatibility / opengl3` 与 `mobile / vulkan`。
- `smoke_test` → `PASS`。

**踩的坑**

- **`.bat` 里 `--path "%~dp0"` 起不来**：`%~dp0` 结尾自带反斜杠，`"...\merge_maze_td\"` 里那个
  `\"` 会被 C 运行时的命令行解析当成**转义引号**，Godot 收到的是 `...merge_maze_td"`（多一个引号），
  于是报 `Invalid project path specified ... aborting` 后立刻退出，双击时只看到窗口一闪。
  正确写法是 `--path "%~dp0."`（补一个点，别让反斜杠贴着引号）。
  另外脚本里加了 `if not exist` 检查和 `pause`：失败时窗口会停住把错误显示出来，而不是闪一下就没。

**无人值守压力自测（`-- --soak[=秒]`）**

「玩到途中才卡」这种问题手动打一局既复现不了也等不起，所以做成自动的：

- `Main._start_soak()`：满编 20 座塔、水晶无敌、2 倍速、**从第 20 波起无尽连波**，
  每 2 分钟把场上所有塔升满（不升级的话后期塔打不动怪，怪全堵在入口，反而不像后期负载），
  每 60 秒打一行简报（fps / 最差帧 / 长帧数 / 波次 / 敌数 / 绘制调用 / 内存 / 画质档）。
- `_tick_soak()`：跑够秒数自动退出并打印总计（帧数、平均 fps、最差帧、>100ms 长帧次数）。
- 自测模式**不自动降档**（`_emergency_quality` 里单独放行）：负载必须固定，
  否则「机器一卡就自己降画质」，测的就不是用户遇到的那个场景了。
- 两个双击脚本：`soak_opengl.bat` / `soak_vulkan.bat`，各跑 600 秒，
  命令行窗口就是结果面板。

实测（本机 60 / 30 秒短跑）：OpenGL 平均 59.8 fps、最差帧 150ms、长帧 1 次；
Vulkan 平均 59.6 fps、最差帧 133ms、长帧 1 次 —— 两种渲染器在这台机器上都只是
「第一次遇到新材质时编译一下」，没有持续性问题，所以只能靠用户机器上的长跑来抓。

**下一步（需要用户配合）**

用户要求**不要启动脚本**，只留日志，而且**日志要放在工程目录里、能提交进仓库**：

- 四个 `.bat`（`run_*.bat` / `soak_*.bat`）已删除；`-- --soak` 的代码保留在 `Main.gd`
  （命令行仍然可用，只是不再提供双击入口）。
- 日志路径从 `user://perf.log` 改成 **`res://perf.log`（即工程根目录 `f:\godot111\merge_maze_td\perf.log`）**，
  每次启动覆盖。导出成 exe 后 `res://` 只读，`open` 失败会自动退到 `user://perf.log`，不会报错。
- 摘要行改为**每 3 秒才落一次盘**（`PERF_LOG_FLUSH`）：游戏多数时候是从编辑器里跑的，
  工程目录每秒被改一次会让编辑器的文件系统监视器反复扫描，反而给编辑器添乱。
  长帧 / 画质变化 / 失焦这些关键行仍然立即 flush，最多只丢 3 秒。

日志现在的每行是：

```
[16:32:42] fps  60 帧  16.7ms 最差   16.9 长帧  0 draw 138 节点 525 mem 95MB 可用 5313MB 波次 0 敌 0 档 1
```

- `可用` = Windows 的可用物理内存（`OS.get_memory_info()["free"]`），
  内存被挤到换页时它会明显掉下去，而游戏自己的帧时间只是「偏高一点点」，两者一对就能看出来。
  （别用 `available` 那一项：Windows 上它含提交上限，会报出 40GB 这种没意义的数。）
- 长帧行额外带画质档、绘制调用、波次、敌数。
- 画质自动升降档、窗口失焦 / 回前台也会各写一行，方便和「卡的那一刻」对时间。
- 每次启动会**覆盖**旧日志，所以要在刚卡过的那次之后立刻把文件复制走（或直接 git commit）。

---

## 2026-11-30（三）「整台电脑像陷入慢动作」—— 帧率上限砍到 60，加长帧兜底

**反馈**（这一条把症状说清楚了）：卡的时候**什么操作都做不了**，游戏内游戏外都一样，
整台电脑像被放慢了一样。

**这不像掉帧，像显卡队列被喂爆**

- 掉帧只会让画面不顺，鼠标、开始菜单、别的窗口照常；「外面也慢动作」说明整个桌面合成（DWM）
  都抢不到 GPU —— 典型是**提交速度长期大于出图速度**，WDDM 的队列越积越深。
- 这类情况帧率数字会骗人：队列很深时 `glFlush` / swap 不一定阻塞，`fps` 照样报得很高，
  于是上一轮那套「fps 掉了才降档」的自适应**根本不会触发** —— 这也解释了为什么改完还是卡。
- 所以真正能掐住的是**帧率上限**：它是唯一跟 GPU 工作量直接挂钩的阀门，不依赖 fps 判断。

**改动**

- 帧率上限按档位给：**高 144 / 中 60 / 低 30**（`_fg_cap()`，默认「中」= 60）。
  144 → 60 就把 GPU 负载砍到约 40%，桌面立刻有余量；低档 30 帧是最后的保险。
- 低画质再多关一样东西：**关泛光**（`glow` 是一条全屏后处理链：降采样 → 模糊 → 合成）。
- **运行时显式请求 vsync**（`DisplayServer.window_set_vsync_mode(VSYNC_ENABLED)`）：
  窗口模式下不少驱动默认不开 vsync，队列就是这么积起来的。
  （工程设置里写不住 —— 值等于默认值会被 Godot 保存时删掉，只能代码里要。）
- **长帧兜底** `_watch_stall()`：12 秒内出现 3 次 ≥0.4 秒的真实长帧，就认为机器扛不住，
  直接把画质踩到最低、帧率封 30，并**写进存档**（下次进游戏直接是低档，不用再卡一遍）。
  判据用真实长帧而不是平均 fps，delta 要先除掉 `Engine.time_scale`（2 倍速会把 0.2 秒放大成 0.4）；
  进图前 12 秒不判，否则首次着色器编译的几百毫秒长帧会被误算成「机器不行」。

**验证**

- 默认启动：`Engine.max_fps=60`、目标 60、实测 60 帧、阴影关、泛光开。
- 人为连塞两次 0.5 秒长帧 → `基准=2 / 档=3 / max_fps=30 / 阴影关 / 泛光关 / 3D 分辨率 0.7 / 特效 0.35`；
  再切回「高」→ `max_fps=144`、阴影与泛光全部恢复。
- `smoke_test` → `PASS`；rift / frost 各 headless 400 帧无 `SCRIPT ERROR / Parse Error`。

**如果还卡，麻烦按 F4 拍一下快照**

- 快照里如果 **fps 高、绘制调用也高**：还是显卡侧，把「低」档试一下（30 帧 + 最低画质）。
- 如果 **fps 正常、绘制调用不高、逻辑帧时间很高**：那是 CPU 侧，方向变了，要另做一轮优化。
- 如果 **fps 个位数、逻辑帧时间也个位数**：机器在等外部资源（磁盘 / 内存被挤 / 驱动 DPC），
  那就不是游戏逻辑的问题，得看当时的总内存和磁盘占用。

---

## 2026-11-30（二）整台电脑还是卡 —— 画质改成可选：默认中档 + 低档 60 帧封顶

**反馈**：上一轮（帧率上限 144 + 失焦降 15 帧 + 掉帧自适应）之后，整台电脑还是会卡。

**上一轮漏掉的情况**

限帧只解决「后台 / 驱动不认 vsync 时满速空烧」；它管不了**前台显卡本来就贴着满载**的机器：
游戏自己还能跑满 60 帧，但显卡一点余量都没给桌面合成留，于是游戏看着还行、整台机器仍然发涩。
上一轮的自适应是挂在「fps 掉下去」上的 —— fps 没掉就不会降档，正好漏掉这种情况。

**改动**

- **默认档从「高」改成「中」**（`_guess_quality_base()`）：中档 = 关太阳阴影，实测 draw call −31%，
  首次进游戏什么都不用设置就已经轻了一截；影子是这个俯视角里最不重要的画面元素。
  显卡名里带 `microsoft basic` / `llvmpipe` / `swiftshader` / `software`（软件渲染）的直接默认「低」。
- **画质三档可选、可持久化**：暂停面板新增「画质：…」按钮，F3 也能循环切换。
  选择写进 `user://save.cfg` 的 `[graphics] quality`（`GameState.save_quality()`），下次进游戏沿用。
  `save_best()` 同时改成「先读 → 改 → 写」（`_patch_save`），否则存最高波次会把画质段整个冲掉。
- 三档内容（**帧率那一列当天后来又调整过，见上一节**）：
  | 档 | 阴影 | 3D 分辨率 | 特效密度 | 帧率 |
  | --- | --- | --- | --- | --- |
  | 高 | 开 | 1.0 | 1.0 | 144 |
  | 中 | **关** | 1.0 | 1.0 | 60 |
  | 低 | 关 | 0.85（自动再降到 0.7） | 0.6（自动再降到 0.35） | 30 |
- 「低」档的帧率封顶靠 `_fg_cap()`：只跟**玩家选的基准档**挂钩，不跟自动降档挂钩 ——
  否则自动降到 2 档后帧率被自己封住，永远升不回好看的那一档。
- 自动降档保留，但只在「基准档」和「再低一档」之间浮动（玩家选了低，就不会被自动升回高）；
  判据从写死 45/58 改成**相对显示器刷新率**：低于 80% 降档，高于 92% 且持续 12 秒才升档。
  144Hz 的机器掉到 100 帧其实已经吃力，60Hz 的机器 55 帧还算正常，写死一个数必然一边误判。
- **F4 性能快照**：按一下把 `fps / 目标 / 逻辑帧时间 / 绘制调用 / 图元 / 节点 / 内存 / 画质档 / 显卡型号`
  弹到信息栏停 8 秒。整机卡的时候拍一张，就能判断是掉在显卡（绘制调用高）还是逻辑上。

**验证**

- 暂停面板截图：标题 + 继续 + 重新开始 + 画质按钮全部落在面板内，没有裁切。
- 切档实测：中 → `sun.shadow_enabled=false`；低 → `max_fps=60`、`scaling_3d_scale=0.85`、`Fx.quality=0.6`；
  回高 → 全部还原，`max_fps=144`。`GameState.quality_preset` 正确落盘，`best_wave` 没被冲掉。
- `smoke_test` → `PASS`；rift / frost 各 headless 400 帧无 `SCRIPT ERROR / Parse Error`。

**还没有做的**

- 如果「低」档还卡，说明瓶颈不在渲染：按 F4 看快照 —— 若 fps 正常但绘制调用不高、
  逻辑帧时间却很高，那是 CPU 侧（每帧的敌人遍历 / 寻敌 / HUD 文本），要另做一轮优化。
- draw call 结构上仍然偏大：单只怪 5~30 个 `MeshInstance3D`（血条、冰甲、肢体各一个），
  真要再砍一半得合批，是一次大改。

---

## 2026-11-30 玩到途中「整台电脑都卡」—— 帧率上限 + 失焦降帧 + 画质自适应

**反馈**：运行游戏到途中会使整台电脑都发生卡顿（不只是游戏掉帧）。

**先排除「游戏逻辑算不过来」这条**

- 满编 20 座塔 + 2 倍速连波跑 170 秒：`_process` 5~9ms、物理 0.1~0.3ms，进程 CPU 14.4s / 16 核
  —— 只占 1 核，就算它满负荷也不至于让整台机器卡。
- 节点 862↔1246、对象 3626↔4540、内存 98.0↔101.3MB，**波间全部回落**；孤儿节点 0，
  资源数恒定 318 —— 没有泄漏（上一次 11-26 那轮已经修过一遍同类问题）。

**真正在涨的是显卡侧的提交量**

| 场景 | draw call | 图元 |
| --- | --- | --- |
| 空场（只有地形 / 塔位） | 689 | 222k |
| 满塔 + 中期波次峰值 | 1679~1879 | 457k |
| 关掉太阳阴影后 | 772（**−31%**） | — |

再加上工程里**从来没人管帧率**：`project.godot` 没有写 vsync 项，代码里也没有 `Engine.max_fps`。
实测把 vsync 关掉后同一场景跑到 **348~777 fps** —— 也就是说在驱动不认 vsync（窗口模式下很常见）
的机器上，这游戏会一直照着最高速空烧 GPU；玩家切出去看网页时游戏还在后台满速渲染，
Windows 桌面合成（DWM）被挤掉帧，表现就是「整台电脑都卡」。

**改动**

- `project.godot`：加 `application/run/max_fps=144`。
  （本来还想显式写 `display/window/vsync/vsync_mode=1`，但**Godot 保存工程设置时会把
  「值等于默认值」的项和所有注释一起删掉** —— vsync 默认就是开，写了也会被抹掉。
  所以真正起作用的保护是代码里的 `Engine.max_fps`，而不是工程设置里那一行。）
- `scripts/Main.gd` 新增「帧率 / 画质自适应」一节：
  - `Engine.max_fps` 前台 144、**失焦 / 最小化 15**（`NOTIFICATION_WM_WINDOW_FOCUS_OUT/IN`
    + `NOTIFICATION_APPLICATION_*`，回前台时清空采样窗口，免得后台低帧率被当成「卡了」）。
  - 每 2 秒看一次 `Engine.get_frames_per_second()`（**不用自己数 delta**：`Engine.time_scale`
    是 2 倍速，用缩放后的 delta 换算会把帧率算高一倍），平均 < 45 就降一档，共 3 档：
    `1` 关太阳阴影 → `2` 3D 分辨率 0.85 + 特效 0.6 → `3` 0.7 + 特效 0.35（连伤害飘字都关）。
    升档要连续快够 12 秒才升，且每次升降有 3 秒冷却 —— 降是救急、升是好看，不对称才不会
    「关阴影 → 60 帧 → 开阴影 → 又掉到 40」来回闪。开局 6 秒是观察期，不参与判断。
- `scripts/Fx.gd`：
  - 新增 `static var quality`（1.0 / 0.6 / 0.35）：只缩**数量**（火星个数、曳光外圈柔光、
    最弱档不飘字），不动时长和颜色。
  - 闪光球 / 火星 / 爆炸环的 `SphereMesh` / `TorusMesh` 改成按半径缓存复用（`_mesh_cache`）。
    以前每次命中都 `SphereMesh.new()`，密集交火时每秒往驱动里塞上百个顶点缓冲，
    在 WDDM 上这笔开销会拖慢整个桌面。缓存按 0.02 量化，实测稳定在 21 项。

**验证**

- 帧率上限：启动后 `Engine.max_fps=144`；模拟失焦 → `15`，回前台 → `144`。
- 画质档位：满塔第 10 波，档 0 → 档 1：draw call `1139 → 772`，`sun.shadow_enabled` 变 `false`；
  档 3：`scaling_3d_scale=0.7`、`Fx.quality=0.35`；回档 0 全部还原。
- 45 秒真实战斗（自动连波、2 倍速、满塔）：fps 全程 144、画质一直停在档 0（**好显卡上不会被误降**），
  `_mesh_cache` 稳定 21 项，无报错。
- `smoke_test` → `PASS`；rift / frost 各 headless 400 帧无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- **`Engine.max_fps` 才是后台掉帧的开关**：Godot 不会因为窗口失焦就自动降帧，
  不手动压的话后台照样满速渲染。
- **别用 delta 数帧率**：2 倍速时 delta 被 `time_scale` 放大，算出来的 fps 直接翻倍；
  `Engine.get_frames_per_second()` 是真实值。
- **降画质和升画质必须不对称**：两边都用同一个阈值时，会在阈值上下反复横跳（阴影一闪一闪）。

**还没做到的**

- 单只怪 / 单座塔仍然是 5~30 个 MeshInstance3D（血条、冰甲、各段肢体各一个），
  这是 draw call 的大头。真要再砍一半得把每只怪的子网格合批（或改 MultiMesh），
  是一次不小的重构，这轮没动。
- 如果还卡，麻烦记一下：显卡型号 / 显示器刷新率、是「一局里越打越卡」还是「一开就卡」、
  切到别的窗口时是否也卡、`F3` 调试器里 `Monitors → Raster` 的 draw call 峰值。
  有这些就能判断是掉在填充率、draw call 还是别的系统上。

---

## 2026-11-30 霜渊水晶前那段路是射击盲区 —— 挪路 + 家门前不抽稀

**反馈**：第二张图（霜渊）最后水晶前的道路不合理，会有射击盲区。

**先量了一遍（`GameGrid` 的布防台 vs 路格，世界距离）**

- `CELL = 2.0`，所以「离路 2 格」= 4.0 世界单位；箭塔射程 7.0、炮塔 6.2、冰/火 5.8/5.6。
- 改之前，霜渊家门前这几个路格到最近布防台的距离：
  `(24,17) 8.0`、`(23,17) 8.0`、`(22,17) 8.25`、`(21,17) 7.21`、`(25,16) 8.25`
  —— **比射程最远的箭塔还远 1 格**，等于最后四五格路谁都打不到。

**为什么会出现**

两条雪径最后在右下角汇合：A 沿 `y=15` 往东再沿 `x=25` 南下，B 沿 `y=17` 往东。
两条路只隔一行（`y=16`），而布防台规则要求「离路正好 2 格 + 8 邻域内不能有路」，
这一条带里根本凑不出位置；再叠上 `(x+y)%3` 的稀疏采样，连零星几个合法位也被筛掉了。

**改动**

- `scripts/MapDefs.gd`（frost 的 lane A）：东段从 `y=15` 上移到 **`y=13`**，
  即 `(20,3) → (20,13) → (25,13) → (25,16)`。总长度 18 格不变，只是把 `y=15` 整条让出来，
  形成一条完整的布防带。
- `scripts/GameGrid.gd`：新增 `HOME_SLOT_RADIUS = 4` —— 离任何 home 格 4 格（曼哈顿）以内的
  合法台位**不再受 `(x+y)%3` 采样限制**。门口那片本来就只剩一两个位置，抽稀就容易变成零。

**验证**

- 覆盖统计（每个路格 → 最近台子的世界距离）：
  霜渊 `blind(>7.0)=0`，最差 6.32（出现在 `(8,0)` 出生点，箭塔刚好够得着）；
  改之前是 4 个盲区、最差 8.25。
- 霜渊布防台 25 → 27（lane 让出的 `(23,15)` 等），裂谷 19 → 20（家门前补的一个）。
- 全图俯视截图：A 的东段贴在冻湖下沿、`x=25` 南下进水晶，`y=15` 那条带能看到新台位，
  雪径没有重叠、没有悬空。
- `smoke_test` → `PASS`；rift / frost 各 headless 跑 400 帧无 `SCRIPT ERROR / Parse Error`。

**已知未处理**

裂谷中段 `(16..18,7)` 和出生点 `(27,17)` 还有 7.2~8.5 的空档（最多绕过 3 格）。
那张图的路是中段空地太宽、不是家门口，这次没动；要补就得单独加台位或挪路。

**踩的坑**

- **一格不是一单位**：`CELL = 2.0`，布防台离路「2 格」= 4 世界单位，
  算覆盖时把格数当距离会以为全图都在射程内（第一次统计就是这么算错的）。
- **两条平行路中间只留一行等于没有塔位**：布防台要离路 2 格，两条路夹一行时
  （y=15 路 / y=16 空 / y=17 路）没有任何格子满足，必须把其中一条挪开两行才行。
- **稀疏采样会吃掉「唯一合法位」**：`(x+y)%3` 是按全局周期取点，碰上地形把候选削到只剩一两个时，
  很容易一个都不剩 —— 家门口这种「必须有一处」的位置要显式豁免。

---

## 2026-11-30 「淬毒工坊好像没效果」= 状态栏没反馈（补上塔专属遗物显示）

**反馈**：遗物里带「淬毒」的那张（「淬毒工坊」）好像没有效果。

**先查机制：数值是生效的**

在真实 Main 场景里走 `choose_card("venom_mastery")`（不是直接 `Cards.apply`）：

- `Tower.dot`（毒池每秒伤害）**11.00 → 14.85**，`Tower.damage` **9.00 → 12.15**；
- 拿卡后砸出去的毒池 `PoisonPool.dps = 14.85`；
- 两只站着不动、血量相同的重甲怪各泡 2 秒毒池：`11 dps 掉 38.5`、`14.85 dps 掉 52.0`
  —— 比值正好 1.35，毒伤确实加了 35%。

**真正的问题：玩家看不到任何变化**

`GameState.buffs["tower_dmg"]` 里的加成只在 `Tower._recalc()` 里用，**状态栏一个字节都没显示**，
拿完卡那行还是「暂无强化」；塔的浮窗又只显示名字 / 等级 / 升级价格，不显示伤害。
所以四张塔专属卡（箭术精通 / 重炮强化 / 雷电增幅 / 淬毒工坊）拿完都像是"白拿"，
只是毒瓶塔那张最容易被注意到。

**改动**

- `scripts/GameUI.gd`（状态栏 `_refresh`）：把 `buffs["tower_dmg"]` 按
  `TOWER.Kind` 顺序展开成「箭塔 +30% / 炮塔 +30% / 闪电塔 +30% / 毒瓶塔 +35%」。
- 同处把新加的三个毒标签改成带空格（「毒池 +0.8」「毒蚀 18%」），
  否则自动折行会把「毒池」拆成「毒 / 池+0.8」两行（`AUTOWRAP_WORD_SMART` 在纯中文里只能在字间断）。
- `data/CardData.gd`：「淬毒工坊」描述补一句「（砸出的毒池每秒伤害一起提升）」，
  说清它加的是 `dot` 而不是只加面板直伤。

**验证**

- `TOWER dot=14.85 dmg=12.15`；`HUD: 毒瓶塔 +35%`（截图里和「伤害×1.12 攻速×1.13」同一行折行整齐，
  面板没有压到下面的「操作提示」）。
- `smoke_test` → `PASS`；`scenes/Main.tscn` headless 跑 400 帧无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- **「没有效果」先量数值再动平衡**：这次数值完全正常（1.35 倍），问题在反馈。
  如果直接按"玩家觉得弱"去把 +35% 调成 +70%，会变成「加成了但玩家依然不知道为什么」。
- **塔专属加成都走 `tower_dmg`，是同一个坑**：以后再加"只加强某类塔"的遗物，
  记得同一处要能显示出来，否则状态栏永远「暂无强化」。

---

## 2026-11-30 前往下一张地图不再继承金币 / 焰心

**需求**：打完第一张图点「前往霜渊」时，金币和焰心（水晶生命）应该重置 —— 新图从满血、初始金币重来。

**改动**

- `scripts/Main.gd`
  - `go_to_map(id, carry := false)` → **`go_to_map(id)`**，删掉 `carry` 参数与写入
    `GameState.carry_*` 的三行；`go_to_next_map()` 直接调 `go_to_map(nid)`。
- `scripts/GameState.gd`
  - 删掉 `carry_gold / carry_lives` 两个字段，`reset()` 改成恒为
    `gold = START_GOLD`、`lives = START_LIVES`。
  - 跨图时真正"带走"的只有 `best_wave`（存档）和当前地图 id，都跟这一局资源无关。
- `scripts/GameUI.gd`
  - 胜利结算多一行提示：「新地图的焰心与金币会重置。」免得玩家以为辛苦攒的钱会跟过去。
- `README.md`：操作表与切图流程两处说明同步改成「新图从零开始」。

**为什么这么改**

- 新图难在「陌生路形 + 新怪」，不是「带着上一图的满级 buff 和 999 金币平推」。
  继承金币会让霜渊前十波几乎没有压力（第一图第 10 波结束时通常有 600+ 金币），
  继承残血焰心又会让新图开局就濒死 —— 两头都不像「新的一局」。
- 塔和卡牌本来就不继承（场景重载 + `GameState.reset()` 清 buffs），
  只留金币 / 生命继承属于「半继承」，规则不好解释；现在统一成：**换图 = 全新一局**。

**验证**

- `GameState` 直接验证：`gold=999 / lives=3` → `reset()` → `gold=300 / lives=20`
  （`START_GOLD=300`、`START_LIVES=20`）；`MapDefs.next_id("rift") = frost`。
- `grep carry_gold / carry_lives` 全仓已无引用；`smoke_test` → `PASS`；
  `scenes/Main.tscn` headless 跑 400 帧无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- **别把「继承」写进 `reset()` 的分支里**：`reset()` 同时被「开局 / 重开 / 换图」三条路径调用，
  用 `carry >= 0` 当开关时，任何一条路径忘了清空 `carry` 都会把旧金币漏到下一局。
  现在是「谁调 `reset()` 都是全新一局」，语义唯一，也不需要谁记得清标记。

---

## 2026-11-30 首领改名 / 白雾 / 毒瓶塔遗物

**需求**：①第一张图（裂谷）的两个首领换个名字；②大首领的迷雾做成**白色雾气**；
③再补几张跟**毒瓶塔**有关的遗物（强化卡）。

**改动**

- 首领改名（`data/EnemyData.gd` 的 `name` 字段，UI 全部读这里，改一处全同步）：
  - `Kind.BOSS`：**大首领 → 烬冠祭司**（骨面具 + 水晶冠 + 提杖，冠上留着余火核）
  - `Kind.MINI_BOSS`：**小首领 → 裂角斧手**（双角 + 单手斧 + 破披风的蛮兽）
  - 顺带把 `desc` 开头、`Enemy.gd` / `FogBank.gd` / `Main.gd` 的注释改成新名字，
    `smoke_test.gd` 的 `boss_name_5 / boss_name_10` 断言跟着改；
    README 里原来的设定名「潮主 / 终焉之影」也一起换掉（世界观段落、首领技能小节、卡牌表）。
  - 命名思路：霜渊的首领早就是专属名（霜松 / 雪人王），只有裂谷这两只还挂着通用的
    「大首领 / 小首领」，一个界面里两种叫法。新名字直接照造型取 ——
    「烬冠」对应大首领头顶那圈晶冠和冠心余火，「裂角」对应小首领那对粗角，
    这样玩家在图鉴里看到名字就能和 3D 模型对上。
- 白雾（`scripts/FogBank.gd`）
  - `FOG_COLOR` 暗紫 `(0.33,0.20,0.50)` → 冷白 `(0.93,0.95,0.98)`，
    `EDGE_COLOR` → 淡蓝 `(0.72,0.86,1.0)`；自发光从 0.16 压到 0.08（白色本来就亮，给多了过曝）。
  - 云层 UV 重复 2.0/3.2/4.6 → 1.4/2.3/3.1（云团放大，叠起来才是「一片雾」而不是「一堆白点」），
    底盘 alpha 0.42 → 0.56、云层 0.85/0.60/0.40 → 0.88/0.66/0.44。
  - 原因：原来的暗紫是「终焉」的配色，但和路面（浅灰石 + 棕土）几乎不冲突，改成白雾后
    在草地和路面上都读得出来；淡蓝边界环负责「从这里开始打不到」的提示。
- 毒瓶塔遗物（3 张，`data/CardData.gd` + `scripts/Cards.gd` + `scripts/GameState.gd`）
  - 「淬毒工坊」`venom_mastery`：毒瓶塔毒伤 +35%
    → `buffs["tower_dmg"][Tower.Kind.POISON]`，和箭 / 炮 / 电的专属卡同一乘区；
    并且 `Tower._recalc()` 的 POISON 分支把这份 `kind_bonus` 也乘进 `dot`（见下面踩的坑）。
  - 「漫流毒沼」`venom_pool`：毒池半径 +0.8、停留 +1.5 秒
    → 新 buff `poison_pool_r / poison_pool_time`，在 `Bullet._spawn_poison()` 里加到毒池上
    （只动毒池，不改子弹本身的溅射半径）。
  - 「腐骨之毒」`venom_rot`：毒池里的敌人护甲 -18%
    → 新 buff `poison_rot`，由 `PoisonPool._scan_enemies()` 每 `POISON_TICK` 给池内敌人
    续一次 `apply_armor_break(rot, ROT_TIME = 2.0s)`；`_scan_enemies()` 的提前返回条件
    也从「dps <= 0」放宽成「dps 和 rot 都为 0」。
  - 状态栏（`GameUI._refresh`）补了「毒池+X.X」「毒蚀X%」两个标签。
  - 设计意图：毒瓶塔这三张卡分别对应它三个可成长的维度（毒伤 / 毒池尺寸 / 腐蚀），
    其中「腐骨之毒」是**跨塔联动** —— 毒本身无视护甲，所以要让它去削甲、给直伤塔开路。

**验证**

- 首领名：`smoke_test` → `boss_name_5 = 裂角斧手`、`boss_name_10 = 烬冠祭司`、`boss_name_4 = 空`，`RESULT = PASS`。
- 4 个字的新名字在 UI 里也放得下：波次按钮 `200×60` 里
  「⚠ 首领波 · 烬冠祭司 / 开始第 10 波」两行都完整显示、没被裁切；情报面板的
  「下一波：… 烬冠祭司 x1、裂角斧手 x1」同样正常。
- 白雾：在 rift 真实地图上 `_spawn_fog()` 后截图 —— 两团白雾压在路面上、淡蓝边界环清晰，
  雾里的敌人完全看不见；`_tmp_fog_white` 的单团截图确认云层不糊成白点。
- 毒瓶塔遗物（headless）：
  `CARD tower_dmg[POISON]=0.35 pool_r=0.80 pool_t=1.50 rot=0.18`；
  真实路径 `POOL radius=2.80 life=5.70`（无卡对照 `2.00 / 4.20`）；
  池内重甲怪 `armor_break=0.18 timer=1.79`（会随 `POISON_TICK` 续期）；
  毒瓶塔 `dot` 从 **11.0 → 14.85**（比值 1.35，喷火塔的 dot 不受影响，对照 13.0）。
- `scenes/Main.tscn` headless 跑 400 帧无 `SCRIPT ERROR / Parse Error`；`--headless --import` 无报错。

**踩的坑**

- **白雾在浅色路面上会「隐身」**：底盘 alpha 还是 0.42 时，白色雾盖在浅灰石路上几乎看不出变化，
  只在绿草地那一半显形，整团雾像被路面切断。把底盘抬到 0.56、云层 0.88 之后两半才连成一片。
- **云层 UV 重复太高就是一堆白点**：`fx_frost_fog` 本身是一小团云，UV 铺到 4.6 时每团只有指甲盖大，
  俯视角下像撒了一地碎纸屑；降到 1.4~3.1 才是「雾」。
- **白雾不能再沿用暗紫那套自发光**：0.16 的白光叠在 0.93 白的底色上直接过曝，边界环反而被吃掉。
- **`PoisonPool._scan_enemies()` 原本在 `dps <= 0` 时直接 return**，只加腐蚀不中毒的毒池会被这行吞掉，
  所以判断要写成 `dps <= 0.0 and rot <= 0.0`。
- **毒瓶塔的 `dot` 不吃 `tower_dmg`**：`Tower._recalc()` 里 `dot` 只乘了 `buffs["damage"]`
  和等级成长，`kind_bonus` 只加在 `damage` 上。所以「淬毒工坊」第一版对毒池**一点效果都没有**
  （面板数字涨了，砸出来的毒池还是 11/s）—— 得在 `if kind == Kind.POISON:` 分支里补上 `(1.0 + kind_bonus)`。
- **验证脚本别在 `add_child` 之后再改 `FogBank.position.y`**：`_ready()` 里已经把自己抬到
  `SURFACE_Y + GROUND_Y`，测试脚本随后 `position = Vector3(0,0,0)` 会把雾按回地面以下 ——
  第一版截图里雾「消失」其实是测试脚本的锅，不是雾本身。

---

## 2026-11-29 首领技能重做：小首领战吼 / 大首领迷雾 + 虚空赐福

**需求**：小首领改成"战吼"给附近友军加速；大首领开局不出现，而是在道路中段铺迷雾，
**雾里的敌人不可选中、免疫伤害、看不见身影**；这一波打到一半大首领才出发，
之后时不时给附近敌军上增益（体型变大、血更多、更快）。

**改动**

- `data/EnemyData.gd`
  - 战吼：`WARCRY_INTERVAL 8.0` / `WARCRY_RADIUS 7.0` / `WARCRY_HASTE 0.35` / `WARCRY_TIME 3.5`。
  - 迷雾：删掉旧的 `BOSS_PULSE_*`，新增 `FOG_BANK_COUNT 2` / `FOG_RADIUS 3.4` /
    `FOG_RATIO_MIN 0.38` / `FOG_RATIO_MAX 0.72`。
  - 赐福：`BOSS_AURA_INTERVAL 7.0` / `BOSS_AURA_RADIUS 6.5` / `BOSS_AURA_STACKS 3` /
    `EMPOWER_SIZE 0.16` / `EMPOWER_HP 0.25` / `EMPOWER_SPEED 0.15`。
  - BOSS / MINI_BOSS 的 `desc` 按新技能重写（图鉴里能直接看到效果）。
- 新文件 `scripts/FogBank.gd`（`class_name FogBank`，进 `"fog"` 组）：三层柔和云盘 + 一圈紫色边界环，
  提供 `contains(p)` 做平面距离判定。`scripts/FrostFog.gd` 抽出公共的 `soft_disc_mesh()` 复用。
- `scripts/Enemy.gd`
  - 迷雾：`_in_fog` / `_fog_check`，`_tick_fog()` 每 `FOG_CHECK_INTERVAL 0.12` 秒查一次，
    状态翻转才调 `_refresh_visibility()`；`is_hidden()` 并入 `_in_fog`；
    所有伤害 / 状态入口（`take_damage`、`apply_armor_break`、`apply_vuln`、`apply_extra_slow` 等）
    的前提判断都加了 `_in_fog`，等于雾里既打不到也上不了 debuff。
  - 战吼：`_warcry()` 不再跳过首领自己，改为调 `pulse_warcry()` 给半径内所有友军加速。
  - 赐福：`_empower_aura()` + `apply_empower()`，叠层乘法加成（体型 / 生命上限并补血 / 移速），
    `_update_tint()` 多一个强化分支让它们在怪堆里更显眼。
- `scripts/Waves.gd`：大首领改为 `list.insert(int(list.size() * 0.5), boss_kind)` —— 波次中段才出发。
- `scripts/Main.gd`：新增 `fog_root`，`start_wave()` 时 `_spawn_fog()`（按路线比例取点），
  `_end_wave()` / `_debug_clear_units()` 时 `_clear_fog()`；首领出场的提示文案同步更新。
- `README.md` 与 `scripts/Tower.gd` 的注释同步新机制（`suppress()` 保留但已无人调用，作为预留接口）。

**为什么这么改**

- 迷雾不是"减伤雾"而是**一段无敌路**：怪走进雾里就彻底消失，玩家必须等它出雾再集火。
  所以雾不能贴在入口（等于白送一段）也不能贴在家门口（来不及反应），比例夹在 0.38~0.72。
- 大首领**中段出发**是为了让"铺雾"这个动作有时间感：前半波玩家看不到首领，
  只看到路上多了两团雾，打到一半首领才从雾里走出来。
- 赐福做成**乘法叠 3 层**而不是固定值：第 1 层只是"有点不对"，第 3 层的小兵能明显看出大一圈，
  玩家从视觉上就能判断这只该先处理。

**验证**

- `_tmp_fog_test`（headless，rift）：`PLAN size=92 boss_index=45 ratio=0.49`（首领确实在中段）、
  `FOG banks=2`；雾内 `hidden=true visible=false damage_ok=false` 且血量不变；
  出雾后 `hidden=false visible=true`、伤害正常结算。
- 赐福：`stacks=1 hp 62→78 scale 1.16`，封顶 `stacks=3 scale≈1.56`；战吼 `speed_mul=1.35`。
- 截图核对：雾在路面上是实心暗紫色云团 + 亮紫边界环，能明确读出"这段路有问题"。
- `smoke_test` → `RESULT = PASS`；`scenes/Main.tscn` headless 跑 400 帧无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- **雾的 y 坐标要在路面上，不是地面**：`FogBank` 建好后先设成 `GROUND_Y (0.24)`，
  被 `fog_root` 一继承就埋到 `GameGrid.SURFACE_Y = 0.8` 下面，第一版截图里什么都没有。
  改成 `position.y = GameGrid.SURFACE_Y + GROUND_Y` 才浮上来。
- **只靠多层半透明云片会糊成"几块紫斑"**：三层柔光云叠起来在绿草地上几乎看不见。
  最底下补一层**纯色不透明底片**（alpha 0.42，`"tex": false`）、把 `FOG_COLOR` 压深到
  `Color(0.33, 0.20, 0.50)` 之后才读成一团雾。
- **不能每帧遍历雾团**：上百只怪 × 每帧 `get_tree().get_nodes_in_group("fog")` 是纯浪费，
  改成 0.12 秒轮询，且只在状态翻转时改显隐。
- **`_warcry()` 原来会跳过 BOSS 自己**，现在战吼要覆盖首领本体，去掉那个守卫；
  否则小首领带着护卫冲上来时自己反而没加速。
- 强化要**同时补血**（`hp += max_hp * EMPOWER_HP`），只抬上限会让怪看起来"血条突然变长但没血"。

---

## 2026-11-29 大首领换成新造型：骨冠祭司（小首领保持原样）

**需求**：只把**大首领**换成参考立绘（火冠祭司）的风格 —— 真 3D 建模，
而且**不能跟原画长得一样**。当初给的是两张图，事后确认「只改第一张图的 boss」，
第二张图（驼背横持巨斧的蛮兽）对应的小首领造型**作废回退**。

**改动**（只动生成器，模型重新生成）

- `tools/gen_enemy_models.py`
  - 重写 `build_boss()`：**骨冠祭司** —— 旋转体长袍 + 九条长短不一的破布摆（正面两条带余火）、
    青色领巾、外翻肩甲、单手提杖（杖顶晶簇高出头顶）、肩后两枚悬浮碎晶、
    骨面具（一只点亮的紫眼 + 一只空眼眶）、高低不齐的水晶冠 + 骨角。
  - 新增本地色板：`BONE_L / BONE_D / TEAL / TEAL_D / AMETHYST_L / AMETHYST_D / EMBER_D`。
  - `build_miniboss()` **保持原版**（`orc()` 底盘 + 双角 + 披风 + 单手斧），见下面「回退」。
- 重新生成 `models/enemies/enemy_boss.glb`（1260 tris / 22 材质 / 高 1.51）。
  其余 9 只怪的输出与仓库里的文件逐字节一致（`enemy_miniboss.glb` 438 tris / 高 1.15）。

**回退**

小首领试做过一版「驼背斧手」（1039 tris / 高 1.33）：三块球体堆成肩拱、短粗罗圈腿、
低垂前探的骨面具、背脊骨刺、横握在身前的巨斧。因为用户只要大首领改，整段 `build_miniboss()`
覆盖回原版并重新生成 —— 生成出来的 `enemy_miniboss.glb` 与仓库原文件**逐字节一致**
（`git status` 里它回到「无改动」），是最干净的那种回退。

教训：那版为了压住骨白面具，把肤色压成锈红皮革色，俯视角下小首领的「橙色」识别色几乎没了 ——
工程约定是「首领=品红、小首领=橙」，改造型时不能把这张颜色标签拆掉。

**为什么这么改（和原画的差异是刻意的）**

- 火冠 → **水晶冠**：冠形从"羽毛/火苗"改成"高低不齐的晶簇"，火色只留一枚冠核和袍摆流苏。
  首领的主色仍是品红（`EnemyData` 里 `BOSS` 的颜色），青绿只做领巾点缀 ——
  俯视角下先靠颜色分类，凑近了才看造型。
- 单眼面具 → **不对称骨脸**：一只紫眼点亮、一只空眼眶，颊侧透一道火纹，不照抄原画的橙点位置。

**验证**

- `python tools/gen_enemy_models.py`：`enemy_boss` 1260 tris / 高 1.51、`y0 = 0.00`（贴地）；
  `enemy_miniboss` 438 tris / 高 1.15（原造型），其余各只 tris 与改动前一致。
- 直接生成对比：`Enemy._build_custom_body` 自动缩放到
  `body_h = 1.1600（小兵）/ 2.2325（小首领）/ 3.6895（霜松）/ 3.5075（大首领）`，
  小首领回到改造型之前的 2.2325。
- 三只并排截图：中间的小首领是原来的兽人底盘（双角 + 破披风 + 单手斧），右边是新的骨冠祭司。
- `smoke_test` → `PASS`；`scenes/Main.tscn` headless 跑 400 帧无 `SCRIPT ERROR / Parse Error`；
  `--headless --import` 无报错。

**踩的坑**

- **兜帽球要退到面具后面**：`sph` 半径 0.205、`z = -0.05` 时球面顶到了 `z = 0.155`，
  正好盖在面具（前面 0.105）之上 —— 第一版渲染出来是"深色球 + 一条白横杠"，完全没有脸。
  退到 `z = -0.10`、半径 0.19 之后面具才露出来。

---

## 2026-11-27 塔种收敛到 6 种：狙击塔 / 弹射塔下线

**需求**：塔太多，商店一排 8 个按钮，每座塔还各带 3 条变异支线，实际玩起来区分度不够。

**为什么删这两座**

- 狙击塔的定位是「超远单体高伤」，但炮塔（溅射）+ 闪电塔（链式）在中后期把单体远程的位置占满了，
  狙击塔除了射程数字好看，没有必须选它的场合。
- 弹射塔的「弹跳」和闪电塔的链式在表现与收益上高度重合，两条支线做出来也是二选一，
  等于凭空多维护一套数据。
- 塔类型没有任何持久化（存档只存波数），所以**可以直接删枚举值**，不会撞老存档。

**改动**

- `data/TowerData.gd`：`enum Kind` 由 8 项砍到 `{ ARROW, CANNON, FROST, TESLA, FLAME, POISON }`；
  `DATA` / `COLORS` / `MUTATIONS` 里对应的条目一并删除，现役 6 种塔仍各保留 3 个变异方向；
  文件头补了「为什么下线」的说明，方便以后回头看。
- `scripts/Tower.gd`：`enum Kind` 同步改为 6 项（必须与 `TowerData` 完全一致），注释改成「6 种类型 × 3 等级」。
- `scripts/GameUI.gd`：商店按钮、按钮高亮、塔列表三处的 `kinds` 数组都从 8 项改成 6 项。
- `models/towers/`：删掉 `tower_bounce_l1..l3.glb` 与其 `.import`（`.glb` 删了但 `.import` 留着，
  Godot 会一直报导入失败）。
- `tools/gen_tower_models.py`：`TOWERS` 表只保留现役 6 座塔，`build_sniper` / `build_bounce`
  **函数体保留**并加注释 —— 想恢复的话把函数加回表、再补枚举即可，不用重画模型。
- `tests/test_tmp_turret.gd`：临时炮塔测试的模型路径换成现役塔（`cannon_l3 / poison_l3 / flame_l2 / arrow_l1`）。
- `smoke_test.gd`：注释由「7 种塔必须各有 3 个方向」改成「现役的 6 种塔必须各有 3 个方向」。

**验证**（headless，`MapDefs.pending_id = "frost"` 实例化主场景后跑临时校验场景）

- `DATA kinds=6`、`mutations=6`、`shop_btns=6` —— 数据表、变异表、UI 三处数量对上。
- 塔名：箭塔、炮塔、冰塔、闪电塔、喷火塔、毒瓶塔；变异表键与之一一对应。
- 按钮文本：`箭塔/50金 | 炮塔/85金 | 未解锁/第 3 波 | 未解锁/第 5 波 | 未解锁/第 4 波 | 未解锁/第 6 波`
  （顺序 = 枚举顺序，解锁波次 3 / 5 / 4 / 6 未被删塔带乱）。
- `Tower.unlock_wave(POISON) = 6`、`unlocked_at(6) = [5]`（下标 5 正是毒瓶塔）。
- 遍历 6 种塔逐个 `main._place_tower()`：`placed=6 / 6`，模型加载无报错。
- `smoke_test.tscn` → `SMOKE RESULT = PASS`（`mutation_kinds = 6`、`mutation_ok = true`）。
- 全工程搜 `SNIPER|BOUNCE|sniper|bounce`：只剩 `tools/gen_tower_models.py` 里有意保留的两个生成函数。

**踩的坑**

- 删枚举值会**整体前移下标**，所有写死的数字（`build_kind`、按钮索引、`unlocked_at` 返回的下标）
  都得跟着核对；这次靠「数量 + 名称顺序 + 解锁波次」三样一起打印才确认没错位。
- `.glb` 和 `.glb.import` 必须成对删，只删模型不删 `.import`，编辑器每次启动都会刷导入错误。
- 临时验证脚本自己也会挖坑：第一次遍历建造时按 `(i * 5) % slots` 取格子，撞到已占用的槽就 `continue`，
  结果打印 `placed=5/6` 看着像有塔建不出来 —— 改成「每次找第一个空槽」才是真实结论。
- 生成器里的函数**不要跟着删**。模型是脚本生成的，函数删了以后想恢复就得重新调参画一遍；
  留一个注释说明「为什么不在 TOWERS 表里」成本几乎为零。

---

## 2026-11-26 合并两支开发分支（第二张地图分支 + 塔表现分支）

**背景**：两条分支从 11-18 分叉。一支继续做第二章地图 / 新怪 / 毒瓶塔（含 11-26 的性能修复），
另一支做塔的攻击方式与特效（箭塔开火、减速上限、霜环冰雾、喷火塔定向间歇喷火、火烧地）。
以**地图分支为基线**合并，表现分支的改动整体移植进来（结构改动量 2000+ 行都在地图分支，
反向搬相当于重写）。

**移植进来的（表现分支）**：

- 箭塔开火 / 命中特效（`Tower._spawn_arrow_shot_fx`）+ 箭矢外观与飞行拖尾（`Bullet._build_arrow` /
  `_arrow_trail`），对应 11-23 的两条记录
- 减速上限（`EnemyData.MAX_DIRECT_SLOW / MIN_SPEED_MUL`、`Enemy.speed_mul()`），对应 11-23
- 霜环冰雾重写 + 拖尾霜迹（`FrostFog.gd`、`Fx.frost_puff`），对应 11-23 两条记录
- 喷火塔「定向间歇喷火」（`FlameJet.gd` + `Tower` 的喷火子系统），对应 11-24 两条记录
- 火烧地与高度校正（`FlameField.gd`），对应 11-24 / 11-25 修复记录
- 火墙变异宽度统一（`FlameJet.set_width_mul`），对应 11-25
- 碎冰击杀冰爆（`Tower._spawn_ice_burst` + `fx_iceburst_*`）与箭矢 / 火焰 / 霜迹素材槽位

**合并时手工处理的冲突**：

1. `Enemy.take_damage` 统一成 `(amount, crit, show_number, element = "") -> bool`：
   地图分支的 `element`（冰甲怕火）和表现分支的「是否击杀」返回值都要保留，
   喷火 / 火电爆炸传 `"fire"`，冰塔射线传 `"ice"`。
2. `Enemy.speed_mul()` 只兜减速下限，**游泳系数乘在外面** —— 否则泡水的怪会免疫游泳惩罚。
3. `Tower._shoot` 的分支：箭塔 / 喷火塔各自的表现，毒瓶塔必须落进 `else`。
4. `Tower._process`：喷火分支插在射线分支之后；`chill()` 压攻速时喷火段数会变，但平均 DPS 不变。
5. 枚举：`Kind` 两边都是「旧 7 项 + 尾部追加」，`POISON` 追加在最后，零冲突；
   但 `GameUI` 里的塔列表已经是 8 项，移植时不能覆盖回 7 项。
6. 模型与生成器必须同源：`tower_flame_l1..3` 用火龙版，`tools/gen_tower_models.py` 取表现分支版
   并补上 `build_poison()`；实测重新生成 24 个模型与工程内文件逐字节一致。

**验证**：headless 加载两张地图退出码 0；四类塔（箭 / 火 / 冰 / 毒）均能建造并造成伤害；
喷火平均 DPS 15.0 = 面板 5.0 × 3.0；火墙半径 1.54、火柱 2.2 倍、火烧地宽 4.62；
减速极端叠加夹到 0.25。

---

## 2026-11-27 毒瓶塔整体下调：直伤 −25%、毒池 −27%，并修掉「毒瓶顺手挂灼烧」

**需求**：降低毒瓶塔及其后续毒的伤害。

**改动**

- `data/TowerData.gd`
  - 毒瓶塔 `dmg` **12.0 → 9.0**（−25%），`dot`（毒池每秒伤害）**15.0 → 11.0**（−27%）。
  - `POISON_REFRESH` **0.65 → 0.50**：走出毒池后中毒的「尾巴」也一起缩短，不再是离开还掉一秒多。
- `scripts/Bullet.gd`：`_apply_effects()` 的灼烧改为**只对喷火塔生效**
  （`dot > 0 and src_kind == FLAME`）。
- `scripts/Tower.gd`：信息面板把毒瓶塔的 `dot` 显示成「毒池 X/s」，不再叫「灼烧」。

**为什么**

- 毒是**无视护甲**的独立乘区：11 dps 铺在 4.2 秒的毒池里、每 0.25 秒续一次，
  对重甲 / 首领的实际收益远高于同价位直伤塔，塔位一铺满就变成「站着等毒跳完」。
- 那个「顺手挂灼烧」是真正的双吃：`Tower._recalc()` 里毒瓶塔的 `dot` 是**毒池 dps**，
  但 `Bullet._apply_effects()` 对所有 `dot > 0` 的子弹都调 `apply_dot()`，
  于是毒瓶每命中一次还会额外挂一层同值灼烧（而且按火属性结算，连冰甲都烧得快）。
  毒瓶塔的实际输出 = 直伤 + 毒池 + 一条隐形 DoT，比面板高一大截 —— 这也是这次「感觉毒太强」的主因。

**验证**（headless，Lv.1 毒瓶塔打一只重甲 280 血，12 秒游戏时间）

- 面板值：`damage=9.0`、`dot=11.0`（毒池）、`POISON_REFRESH=0.5`。
- 实战：`hp 280 → 192.5`，`poison_dps=11.0`（毒池正常生效），
  **`burn_dps=0.0` / `burn_timer=0.0`**（不再白送灼烧）。
- `read_lints` 0 诊断；`--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- 两个 `dot` 语义撞在一个字段上：喷火是「灼烧 tick 值」，毒瓶是「毒池 dps」。
  改一个必须确认另一个没被连带 —— 这次正是因为它们共用一个字段，
  才让毒瓶塔在毒池之外还多了一条同值灼烧。
- 只调数值不修双吃，面板看着降了 25%，实际战斗里只降了 10% 左右，手感对不上。

---

## 2026-11-27 碎冰者 / 霜崽潜到冰下时不可锁定、不可受伤

**需求**：怪物潜在水里是无法锁定的，只有上岸才能打到。

**为什么原来不是这样**：`_swimming` 之前只影响速度（×0.78）与「身体沉到冰面以下」的表现，
`is_hidden()` 只认隐身和滚雪球 —— 冰面明明不透明，塔却隔着冰把它打死，表现和规则完全对不上。

**改动**（`scripts/Enemy.gd`）

- `is_hidden()` 加上 `_swimming`。塔选目标、喷火扇区、冰雾光环、冰塔射线本来就都走这一个判定，
  改一处就全覆盖（`Tower._find_target / _flame_targets / _update_beam / _fog_tick`）。
- `take_damage()` 与 `_take_raw()` 对 `_swimming` 直接 return：溅射、链式、处决、中毒的无视护甲伤害
  全部免掉 —— 「打不到」必须是打不到，而不是「打得到但伤害是 0」。
- `apply_slow / apply_dot / apply_poison / apply_bleed / apply_shock` 同样跳过水下目标，
  否则冰下的暗影会莫名其妙变蓝、顶着火圈游过去。
- `_start_swim()` / `_end_swim()` 同步血条显隐：血条飘在冰面上等于把位置直接报给玩家，
  和「不可锁定」自相矛盾；水下只靠波纹圈 + 冰下暗影定位（看得见、打不到）。
- `_absorb_one()`（雪人王滚雪球）跳过 `is_hidden()` 的目标，不然会把水下的怪一把拽上岸。

**验证**（headless，霜渊从真实入口刷碎冰者）

- 下水：`swimming=true`、`hidden=true`、`take_damage(9999)` 返回 false、`hp 320 → 320`、
  血条隐藏、`body_y=-1.88`（沉到冰面下）。
- 上岸：`swimming=false`、`hidden=false`、血条恢复、`take_damage(37)` → `320 → 288.55`
  （15% 护甲后 31.45，正好对上）。
- `read_lints` 0 诊断；`--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`。

**踩的坑**

- 只在 `take_damage()` 里拦不够：`_take_raw()` 是中毒的独立入口（无视护甲），漏了它毒伤照样生效。
- 状态类接口也要拦：减速会把冰下的暗影染色，等于隔着一层冰告诉玩家「它被冻住了」。
- 血条别忘了一起藏 —— 第一次改完规则对了，但冰面上还飘着一根血条，玩家一眼就知道它在哪，
  隐藏位置的设计就白做了。

---

## 2026-11-26 长时间运行卡顿/卡死排查：同屏敌人上限 + 共享 Shader + 飘字计数

**现象**：长时间运行会卡死。

**排查过程**

- 连续 40 波自动跑（headless，切波 + 清场）：节点 492→494、对象 2780→2814、内存 76.7→97.8MB 后走平 —— **没有节点级泄漏**。
- 满编 24 座塔 + 无尽第 45 波、渲染模式跑 60 秒：FPS 145→109、内存 76→119MB，增长全部来自**同屏敌人**（HP 太高打不死，越积越多），不是资源泄漏。
- 逐项排除了：`Fx` 特效节点（tween 回调里 queue_free）、`Sound`（播放器上限 12）、`PoisonPool` / `Snowball` / `IceBeam`（自销毁）、`_routes` / `_flow_sets`（只在建图时构建）、信号重复 connect、TextureLib / ModelLib（都有缓存）。

**结论**：没有找到会「无限增长」的泄漏；但找到两处**随累计运行量增长**的隐患，正是越玩越卡/最终卡死的来源：

1. **同屏敌人数量无上限** —— 无尽模式一波就是 `9N` 只，塔杀不动时同屏数量持续累积，
   每只怪都要 `_process`、每座塔每帧都要遍历全场敌人。
2. **每只怪都 `Shader.new()`** —— 血条、冰甲外壳各自新建一个 Shader 资源；
   一局刷几千只怪就是几千份 Shader，渲染端每份都要建管线/参数对象。
3. 附带修掉：**伤害飘字的静态计数可能只增不减**（tween 被打断时回调不执行），
   一旦泄漏满 14 次，整局就再也不飘字了。

**改动**

- `scripts/Main.gd`：新增 `MAX_LIVE_ENEMIES := 140` 软上限。场上敌人 ≥ 140 时**暂停出怪**
  （`spawn_timer` 每次只等 0.25s 再试），队列原样保留、波次阵容不变 —— 只压节奏，不改数值。
- `scripts/Enemy.gd`：血条 / 冰甲 Shader 改成 `static var` + `_shared_bar_shader()` /
  `_shared_shield_shader()` 懒加载，全工程共用一份；`ShaderMaterial` 仍然每只怪一份（各自带 ratio）。
- `scripts/Fx.gd`：飘字计数从静态变量改为挂在 parent 的 meta（`dmg_num_live`），
  随场景一起消失，不会跨局残留；回调里取到的可能是已释放对象，`_num_add` 参数故意不标类型。

**验证**

- 飘字：同一 parent 连发 30 次 → 同时存在 14 个，1 秒后计数回到 0。
- 同屏上限：塞满 151 只后出怪队列 917 → 917 不动；清场后 917 → 913 立刻恢复。
- 40 波自动跑 + 60 秒满编压力：节点 / 对象 / 资源计数均走平，无报错。
- `--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`；`read_lints` 0 诊断。

**说明**

- 「卡死」没能 1:1 复现（没有出现过真正的进程挂起），以上是按「随运行量增长」这条线做的兜底。
  如果还能复现，请记录：模式（普通 / 无尽第几波）、大概运行多久、卡住时窗口是否还能拖动、
  是否有报错日志 —— 有这些就能定位到具体系统。

---

## 2026-11-26 雪人王改成「先登场、堵在入口滚雪球，过半才动身」

**需求**：雪人王先出现，一直堵在入口等着，时不时滚雪球，等到一半时间再出来往里走。

**改动**

- `data/EnemyData.gd`：雪人王加 `"entrance_wait": true`（标记式，别的图想这么玩打标记即可）；图鉴描述同步。
- `scripts/Waves.gd`：
  - `plan()` 里带 `entrance_wait` 的首领不再 `append` 到队尾，而是 `push_front` —— 它开波就是第一只；
    小首领 / 普通大首领仍然压轴。
  - 新增 `entrance_hold(wave, plan_size)`：驻守时长 = 本波出怪总时长的一半（`0.5 × 数量 × interval`）。
- `scripts/Main.gd`：出怪时按 `entrance_wait` 算 `hold` 传给 `Enemy.spawn()`；
  补一条登场提示「雪人王堵在入口滚雪球了…」。
- `scripts/Enemy.gd`：
  - 新增 `_hold_timer / _hold_t`，`spawn()` / `_init_enemy()` 多一个可选 `hold` 参数；
  - `_process()` 在**技能 tick 之后、位移之前**加驻守分支：时长没到就只做轻微起伏、直接 return，
    这样它蹲着也会继续跑「扔雪球 / 暴雪 / 滚雪球」；
  - `_begin_roll()` 改成从 `path_idx..path_idx+2` 里**离球最近**的路点起滚。
- `scripts/MapDefs.gd`：霜渊提示补「一开波它就堵在入口…入口附近放一座塔盯着」。

**为什么**

- 它卷的是「这波刚出门的杂兵」，所以必须站在入口、而且必须是先登场 —— 排在队尾的话，
  滚雪球只能卷到已经在半路上的漏网之鱼，等于白送。
- 蹲一半时间而不是全程：全程蹲会把这一波彻底卡成「等它走」；一半时间足够滚 1～2 次，
  又能保证它在上半场就到场参与压线，节奏不断档。
- 时长由 Main 按本波实时算，不写死在 EnemyData：`interval()` 随波数变短、数量随波数变多，
  第 10 波和无穷模式第 20 波的「一半时间」差一倍以上。

**验证**（headless + 窗口截图，霜渊直接跳第 10 波）

- 开波第一只就是雪人王：`spawn hold=20.63`（本波 106 只 × 0.395s 的一半），其余 105 只还在队列里。
- 蹲守 2 秒：位置没动、`path_idx` 仍是 0、`_hold_timer` 从 20.63 正常递减。
- 蹲守期间触发滚雪球：`state=2`、`guests=3`、`wp=6`，`_hold_timer` 仍在走、`path_idx` 仍为 0，
  球滚出去 4.96 单位后炸开，球里的杂兵落在前面 —— 它自己原地没动。
- 驻守到期后：`moved=true`、`path_idx=1`、`progress=1.38`，恢复正常沿路推进。
- 截图确认：雪人王站在入口（生成箭头旁），周围是这波刚出来的小兵，BOSS 标记和血条都在。
- `--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`；`read_lints` 0 诊断。

**踩的坑**

- 驻守分支的位置很关键：放在技能 tick 之前 → 它蹲着不聚球（技能全停）；放在位移之后 →
  `_process` 已经走完位移，等于没拦。必须卡在「技能跑完、位移之前」。
- `_begin_roll()` 原先固定从 `path_idx` 起滚：入口驻守时 `path_idx=0`、球却悬在身前 1.15 格，
  球会先往回滚一小段再掉头。改成在 `path_idx..path_idx+2` 里取离球最近的路点，
  既不会倒滚，也不会在弯道上把球吸到远处的另一段路上。
- 上帝模式刷出来的雪人王不带 `hold`，仍然立刻走 —— 否则每次测滚雪球都要先干等 20 秒。

---

## 2026-11-26 上帝模式加「水晶无敌」开关

**需求**：上帝模式里加一个水晶无敌 —— 测试后期波次时别因为漏几只就结束。

**改动**

- `scripts/GameState.gd`：新增 `crystal_invincible`；`lose_life()` 里为真时直接 return；
  `reset()` 里置 false（换图 / 重开自动关掉，避免上一局的作弊状态跟着走）。
- `scripts/GameUI.gd`：上帝模式面板标题行加一个 toggle 按钮「水晶无敌」，
  `_on_god_crystal_toggled()` 写 `GameState.crystal_invincible` 并刷新高亮；
  HUD 生命行在开启时显示「生命 20  ∞ 无敌」，面板关掉后也能一眼看出来。
- `scripts/GameUI.gd`：`_refresh_god_ui()` 同步该按钮的按下态（重开面板不会显示错状态）。

**为什么**

- 拦在 `lose_life()` 而不是 `Enemy._leak()`：漏怪本身要照常发生（怪消失、计入 `total_leaks`、
  波次结算的漏怪统计不变），只有「扣生命 → 可能 game_over」这一步要跳过。
- 不放进 `Enemy` / `Main` 的自定义标志：`lose_life()` 是所有扣血路径的唯一入口，
  卡在这里最不容易漏（卡牌回血、跨图继承都走别的路径，不受影响）。

**验证**（headless 实机）

- 开：`crystal_invincible=true`，HUD「生命 20  ∞ 无敌」；手动 `_leak()` 一只 → 生命 20 → 20，漏怪数 0 → 1。
- 关：HUD 恢复「生命 20」；再漏一只 → 生命 20 → 19，`game_over` 仍为 false（正常扣血）。
- 面板尺寸仍是 524×318，标题行放下「水晶无敌 + 关闭」不挤。
- `--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`；`read_lints` 0 诊断。

**踩的坑**

- 别在 `_leak()` 里 early return：那样怪会留在场上继续走，每帧重新触发漏怪。
- `button_pressed` 赋值会触发 `toggled`，所以 `_god_select()` 里重复赋同值时依赖
  BaseButton 的「值没变就不发信号」，否则开关会自己递归。

---

## 2026-11-26 上帝模式改列表：怪 / 数量 / 血量都能直接点

**需求**：上帝模式别再用「点一下换一种」的按钮，改成列表。

**改动**（全在 `scripts/GameUI.gd`）

- 怪列表：`GridContainer` 4 列，15 种怪全部平铺，点哪个选哪个，选中项按下态 + 金色文字双高亮；
  首领名前加 ★（`_god_is_boss()` 判定大首领 / 小首领 / 雪人王 / 霜松），tooltip 带 HP、速度、描述。
  列表仍由 `Enemy.DATA` 生成 —— 以后加新怪自动出现在列表里，不用回来改 UI。
- 数量 / 血量：同样改成档位按钮行（`_god_option_row()`，×1 / ×3 / ×5 / ×10 与 ×1 / ×3 / ×10），
  不再轮换。
- 面板宽度 464 → 524，高度不再写死：`_fit_god_panel()` 按 `vb.get_combined_minimum_size()` 撑开，
  打开面板时还会再算一次。
- 删掉 `god_type_btn / god_count_btn / god_hp_btn` 与三个轮换回调，换成 `_on_god_type_pick / _god_count_pick / _god_hp_pick`。

**为什么**

- 15 种怪循环轮换，想找雪人王要点十几次，还得盯着按钮文字；列表一眼全看见。
- 轮换按钮看不出「一共几档 / 现在第几档」，数量、血量同理。

**验证**（headless + 窗口截图）

- 面板尺寸 524×318，位置 (698, 12)，不压左 HUD（宽 324）也不压右侧按钮列。
- 逐个点完 15 个怪：`god_kind()` 与 `god_kinds[i]` 全部一致，高亮跟着走；
  数量点 ×10 → `god_count=10`、血量点 ×10 → `god_hp=10.0`，旧档位按钮正确取消高亮。
- `--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`；`read_lints` 0 诊断。

**踩的坑**

- `Label` 开 `AUTOWRAP_WORD_SMART` 时，宽度未确定前报的最小高度是「每个字一行」，
  直接把面板撑成 524×1332。提示文字改成手动 `\n` 分行、不开 autowrap 才稳。
- 只设 `button_pressed` 不够、只改 `font_color` 也不够：两者要一起做，
  不然「按下态」要么没跟着数据变（第一版数量 / 血量行就是这样），要么底色太淡看不出来。

---

## 2026-11-26 滚雪球调参：吸得更宽、滚得更远、过半程就封存

**需求**：吸附范围再大一点；雪球滚得再远一点；雪人王自己走过一半路程后就不许再用滚雪球。

**改动**

- `data/EnemyData.gd`：
  - `ROLL_RADIUS` 5.5 → **8.0**（约 4 格，原来只有 2.75 格，聚球时经常只吸到 1 只）；
  - `ROLL_POINTS` 3 → **5**（送出去的路从 3 格变 5 格，玩家清场的压力明显上来）；
  - 新增 `ROLL_MAX_PATH_RATIO := 0.5`：本局路程过半后技能封存；图鉴描述同步。
- `scripts/Enemy.gd`：
  - 新增 `_roll_locked`：判定「不能再滚」后**永久封存**，不会每帧重试；
  - `_can_roll_here()`：用 `path_idx / (path_world.size() - 1)` 算路程比；
  - `_tick_roll()` 空闲态先看 `_roll_locked`，冷却到点再判定一次路程，过半直接锁死；
    `_start_gather()` 里也再判一次（防止别处直接调用绕过）。
- `scripts/MapDefs.gd`：霜渊提示补一句「它走过一半路程后就不再滚雪球」。

**为什么**

- 半径 5.5 只有 2.75 格：雪人王本身块头大（size 2.9），周围的杂兵常常在它侧后方 3 格外，
  结果技能放出去经常只卷 1 只，玩家甚至没注意到它放过技能。放到 4 格才「看得出在聚怪」。
- 滚 5 格才有威胁：3 格的距离玩家补一座塔就抹平了，等于白给雪人王一个动作。
- 过半程封存是必须的：后半程滚 5 格会直接把怪落在基地两三格内，
  等于凭空漏怪，而且球滚得快、路上看不到，玩家没有任何反制窗口 —— 那是设计事故，不是难度。

**验证**（headless 跑临时场景，霜渊刷雪人王 + 远处杂兵）

- 3 只放在 6 单位外的重甲全部被吸走：`guests=3`、`ball_r=1.04`（旧半径 5.5 吸不到 6 单位）。
- 滚动路点 `wp=6`（起点 + 5 个路点），滚完 `state=0`、`guests=0`，场上无残留 `_rolled`。
- 把 `path_idx` 推到 18/31（≈58%）后触发冷却：`_roll_locked=true`、`state=0`，不再聚球。
- `--editor --quit` 扫描无 `SCRIPT ERROR / Parse Error`；`read_lints` 0 诊断。

**踩的坑**

- 只在 `_start_gather()` 里拦「过半程」不够：`_tick_roll()` 每到冷却点都会再喊一次，
  不设 `_roll_locked` 会变成每帧 / 每 16 秒重复判定，日志和浮点都白跑。
- 用下标比值算路程是安全的：`path_world` 每格一个路点、格距固定 2.0，
  横向偏移是整条路径统一加的，各段长度比例不变，所以下标比 = 路程比。
  用 `progress / 总路长` 等价，这里取下标是为了和 `_begin_roll()` 的夹取口径一致。
- 别把封存做成「跳过一次、下次再来」：雪人王只会越走越靠后，重试没有意义。

---

## 2026-11-26 雪人王新增「滚雪球」：把附近的杂兵滚成球往前送

**需求**：雪人王再加一个技能 —— 把它附近的怪卷进雪球，球滚到一定大小后松开向前滚，
被卷的怪在球里处于**无敌状态**被带着往前走。

**改动**

- `data/EnemyData.gd`：新增 `ROLL_*` 常量组（首次 7 秒 / 冷却 16 秒 / 吸附半径 5.5 /
  最多 3 只 / 聚球 1.2 秒 / 每 0.25 秒吸一只 / 滚 3 个路点 / 速度 7 / 球半径 0.5+0.18×只数 /
  半血冷却 ×0.6）；图鉴描述补技能③。
- `scripts/Enemy.gd`：
  - 状态机 `_tick_roll()`：0 空闲（走冷却）→ 1 聚球（球悬在胸前、边吸边变大）→ 2 滚动（沿剩余路点滚）。
  - `_absorb_one()` 挑半径内**最近**的杂兵，首领 / 飞行 / 碎冰者不卷；
    `_begin_roll()` 把球落到地面并取 `path_idx + 3` 个路点（终点夹在倒数第二个，避免白送漏怪）；
    `_release_roll()` 把球里的怪散在落点，球炸开；`_cancel_roll()` 处理「一只都没吸到」。
  - `Enemy.become_rolled()` / `release_rolled()`：被卷时 `visible = false`、`_process` 提前 return（不移动、不放技能）；
    释放时显形、赋值位置，并把 `path_idx` 对齐到剩余路点里最近的一个（不倒退、不直接到终点）。
  - `is_hidden()` 扩展为「隐身 or 被卷」—— 塔不会锁定球里的怪；
    `take_damage()` 对 `_rolled` 直接 return（溅射 / 链式 / DoT 全部打不动）。
  - `_die()` 里如果球还在滚动，先 `_release_roll()`，否则球里的怪会永远卡在无敌状态。
- `scripts/MapDefs.gd`：霜渊地图说明补一条「看到它开始聚怪先清场」。

**为什么**

- 雪人王已经有「砸塔降攻速」的压制，再加一条纯伤害技能只是数值；
  滚雪球改变的是**漏怪压力**：它把杂兵往前送 3 格，玩家必须在它聚球时清掉周围小怪，
  否则一群怪会突然出现在防线更前面。球里的怪无敌，所以「先杀球里的怪」不可行，只能提前清场。
- 不做「球撞到塔就拆塔」：那和已有的大首领脉冲重复，而且会把雪人王的定位搅乱。

**验证**（实机霜渊，脚本直接触发技能）

- 聚球后状态 `state=2`、`guests=3`、球半径 `1.04`（0.5 + 0.18×3）。
- 球里的 3 只重甲：`take_damage(9999)` 后 `hp 280 → 280`，`is_hidden() = true`、`visible = false`。
- 1.8 秒后 `state=0`、`guests=0`，场上没有残留 `_rolled` 的怪；截图确认球消失、3 只重甲在落点显形并继续走。
- `--editor --quit` 扫描、`--import`、`read_lints` 均无错误。

**踩的坑**

- 只把怪 `visible = false` 不够：塔照样会锁定它（`_find_target` 只看 `is_hidden()`），
  溅射 / 链式伤害也会打到它 —— 所以必须同时扩展 `is_hidden()` 和 `take_damage()`。
- 被卷的怪如果继续跑 `_process`，它会在球里自己往前走、甚至直接走到基地漏怪；
  `_process` 里要在 `_rolled` 时提前 return。
- 释放点不能取「最后一个路点」：怪会当场漏掉，等于雪人王免费送人头。
  `_begin_roll()` 的终点、`release_rolled()` 的 `path_idx` 都要夹在 `size - 2`。
- 雪人王在滚雪球途中被打死时必须释放球里的怪（`_die()` 里处理），否则它们会永远无敌 + 隐形。
- 碎冰者不卷：它的水陆状态由 path 下标决定，被卷走再放出来会打断游泳 / 上岸的表现。

---

## 2026-11-26 新小首领「霜松」：霜渊第 5 波，会走路的松树怪

**需求**：给了一张松树怪原画，要做成 3D 模型，放进第二张地图（霜渊）当第 5 波小 boss，
造型要和原画有区别（不能直接把原画立起来）。

**改动**

- `scripts/PineBossModel.gd`（新增）：霜松的程序化 3D 造型 —— 三层锥形树冠（底层最宽、中层略亮）+
  树干 + 四只树根脚 + 两根两段式树枝手臂（每只手三根长手指 + 手腕关节球）+
  红色发光眼与白色獠牙 + 树顶冰晶（原图是树尖，换成冰晶更贴霜渊）+
  树冠上的雪块与金色装饰球。主树冠材质通过 `meta("body_mat")` 交给 `Enemy` 染色。
- `data/EnemyData.gd`：`Kind.PINELORD`「霜松」，680 血 / 1.30 速 / 85 金 / 体型 2.35 /
  10% 护甲 / `slow_cap` 0.55；新增 `PINE_SUMMON := 2`（半血召唤的霜崽数量）。
- `scripts/Enemy.gd`：`Kind` 枚举补 `PINELORD`（与 EnemyData 同步）；`is_boss()` 把它算作首领；
  `_first_skill_delay()` / `_tick_boss_skill()` 沿用「战吼」；
  `_on_half_hp()` 新增「扎根」——抖落雪环、飘「扎根」、召唤 **2 只霜崽**（不是通用小兵）；
  外观走 `_build_pinelord_body()`，血条按 `_body_h` 抬高，松绿光环 + 「MINI BOSS」标记；`slot_suffix()` 补 pinelord。
- `scripts/Waves.gd`：新增 `mini_boss_kind(opts)`（默认 `MINI_BOSS`，地图可用 `opts["mini_boss"]` 覆盖）；
  第 5 波、无尽每 5 波、以及第 10 波的护卫小首领都用它；`boss_name()` 同步显示「霜松」。
- `scripts/Main.gd`：`_wave_opts()` 按地图 `pineboss` 字段写入 `opts["mini_boss"] = Enemy.Kind.PINELORD`。
- `scripts/MapDefs.gd`：字段说明补 `pineboss`，霜渊图开启；地图说明加第 5 波预告。
- `scripts/GameUI.gd`：图鉴加霜松（3D 造型预览 + `_codex_suffix` 返回 "pinelord"）。
- `README.md`：敌人数量 14 种、首领节奏、首领技能列表同步。

**为什么**

- 原图是扁平像素松树，直接立成 billboard 会和霜崽/雪人王一样「一转就穿帮」；
  3D 化后顺势做了改造：有体积的三层树冠、分开的四只树根脚、树顶冰晶、发光红眼 + 獠牙，
  比原图的「红点 + 树尖」更有压迫感。
- 小 boss 的定位沿用「战吼」（和裂角斧手一致），但半血从「召唤小兵」改成「召唤霜崽」，
  和第 5 波的霜崽群衔接，也让霜渊的小 boss 有自己的记忆点。

**验证**

- `Waves.plan(5, {"mini_boss": PINELORD})` 末尾 = `[TANK, TANK, PINELORD]`；默认 opts 仍是 `MINI_BOSS`；
  第 10 波末尾 = `[TANK, PINELORD, BOSS]`；`boss_name(5, opts)` = 「霜松」，默认 = 「小首领」。
- `PineBossModel.build(2.35)`：31 个 MeshInstance3D，实测高 3.69，`meta("body_mat")` 可用。
- 实机霜渊：`_wave_opts()` = `{..., "big_boss": 13, "mini_boss": 14}`；
  第 5 波预览末尾是「霜松 x1」；刷出后 `body_h = 3.69`、`hp = 680`、`is_boss() = true`，
  血条和 `MINI BOSS` 标记在头顶，脚下松绿光环。
- `--editor --quit` 扫描、`--import`、`read_lints` 均无错误。

**踩的坑**

- 手臂的肩点如果落在树冠外面，看起来就是两根扫把悬在树旁边 → 肩点收进底层树冠（0.24s），
  手端补一个关节球；手指也要够长（0.26s）才看得出分叉。
- 锥形树冠的半径是随高度线性收缩的：眼睛 / 獠牙 / 装饰球的 z（或水平距离）必须按所在高度的
  锥面半径算，写死一个值不是埋进去就是飘在外面。
- `EnemyData.Kind` 和 `Enemy.Kind` 再次必须同步：只加一份会直接编译失败
  （这次是先加数据表再补运行时枚举）。

---

## 2026-11-26 霜崽也改成 3D 造型（原画精灵正式退场）

**需求**：霜崽原来是一张 billboard 原画（`enemy_frostling.png`），和雪人王一样「镜头一转就露馅」，
改成真 3D，并且造型要改造，不能和原画太像。

**改动**

- `scripts/FrostlingModel.gd`（新增）：霜崽的程序化 3D 造型 —— 矮胖冰晶身体 +
  **后掠主冰角**（不是对称三叉）+ 左右**不对称**副角 + 深色发光眼 + 两只小冰拳 +
  背后两根冰刺 + 脚下一圈碎冰。敌人与图鉴共用，主材质通过 `meta("body_mat")` 交给 `Enemy` 染色。
  全部用**不透明**材质：霜崽会沉到冰面下游泳，ALPHA 材质不写深度，会从冰面里透出来。
- `scripts/Enemy.gd`：`_build_frostling_body()`；把「挂 3D 造型 + 取主材质 + 实测高度」
  抽成 `_attach_model_body()`，与雪人王共用（`_body_h` 同时是血条高度和游泳下沉量）。
  `_build_sprite_body()` 保留，但注明目前没有敌人使用 —— 留作「塞一张原画就能换皮」的备用入口。
- `scripts/GameUI.gd`：图鉴里霜崽也直接渲染 3D 造型（`FrostlingModel.build(1.0)`），不再是贴图预览。
- `scripts/TextureLib.gd`：移除 `enemy_frostling` 槽位（不再有精灵敌人）。
- `data/EnemyData.gd` / `textures/README.md` / `README.md`：注释与文档同步为「原画仅作设计参考」。

**为什么**

- 3D 场景里首领 / 怪物会被绕着看，方片立绘迟早穿帮；霜崽还是会下水的怪，纸片沉到冰下更违和。
- 造型做成「冰晶小兽」而不是原画复印：冰角、冰拳、背刺、碎冰底座都是原画没有的，
  同屏和雪人王（高大、王冠、冰甲）也不会混淆。

**验证**

- `FrostlingModel.build(1.05)`：18 个 MeshInstance3D，实测高 0.7875，`meta("body_mat")` 可用。
- 实机（霜渊）：岸上 3 只正常站在雪径上，血条贴着头顶；
  `GameState.ice_opened = true` 后从湖心刷，3.4 秒后 `_swimming = true`、`bodyY ≈ -1.0`、
  `_body_h = 0.7875`、`_swim_sink = 1.0375` —— 冰面下完全看不到身体，只剩波纹圈 + 血条。
- `--editor --quit` 扫描、`--import`、`read_lints` 均无错误。

**踩的坑**

- 眼睛半径 0.06s 会占掉半张脸（像表情包），0.043s 才是小怪比例；而且必须顶出球面，否则被吞。
- 细长锥做的「冰爪」从正面看像两根猫须 → 改成短粗的小球拳，正面轮廓才读得懂。
- 头顶三根对称尖会和王冠撞型 → 主冰角后掠、左右副角一高一低，剪影立刻区分开。
- 3D 造型的高度要用 `ModelLib.height_of()` 实测：`_body_h` 同时决定血条高度和游泳下沉量，
  估错会「只沉一半」或「血条飘在半空」。

---

## 2026-11-25 新首领「雪人王」：霜渊第 10 波压轴，往炮塔丢雪球压攻速

**需求**：给霜渊做一只专属压轴首领。它不砸塔、不脉冲熄火，而是**朝炮塔丢雪球**，
被砸中的塔攻速下降一段时间（塔不会被摧毁）。是否启用由地图字段控制，没配置的图继续用通用「大首领」。
**追加需求**：雪人王要改成真 3D 模型，并且造型要改造，不能和原画太像。

**改动**

- `scripts/SnowkingModel.gd`（新增）：雪人王的**程序化 3D 造型**，敌人与图鉴共用。
  三层压扁雪球（头球单独抬高一截）+ 冰晶腰带 + 发光冰蓝眼与斜眉 + 短粗胡萝卜鼻 +
  五棱冰晶王冠 + 横躺的六棱冰甲肩片 + 胸口双锥冰核 + 三道背部冰刺 +
  不对称树枝手（右手托着一颗蓄力雪球）。
  和原画的差异就是「改造」本身：原画是光膀子三球雪人，这里加了王冠 / 冰甲 / 冰核 / 背刺 / 装备感。
  雪体压到 `(0.85, 0.90, 1.0)`，不是纯白 —— 霜渊的雪地本来就接近纯白。
- `textures/enemy_snowking.png`：原画保留在工程里只作设计参考，**游戏内不再使用**
  （处理脚本 `tools/gen_snowking_sprite.py`、原图 `tools/art/snowking_src.png` 照旧保留）。
- `data/EnemyData.gd`：`Kind.SNOWKING`「雪人王」，1700 血 / 0.95 速 / 240 金 / 体型 2.90 / 护甲 0.15；
  新增 `SNOWBALL_*` 常量组（间隔 6s、射程 8.5、减速 35%、持续 5s、半血后间隔 ×0.6、飞行速度 9、抛物线高度 1.3、召唤 2 只霜崽）。
- `scripts/Enemy.gd`：`Kind` 枚举补 `SNOWKING`；`is_boss()` 把它算作首领；
  `_tick_boss_skill()` 走雪球分支（`_first_skill_delay()` / `snowball_interval()`）；
  `_throw_snowball()` 挑**射程内等级最高**的塔（同级取最近），射程内没塔就只抬手、1 秒后重试，不浪费 6 秒冷却；
  半血「暴雪」缩短雪球间隔并召唤 2 只霜崽；外观走 `_build_snowking_body()`（SnowkingModel，真 3D），
  血条按实测 `_body_h` 抬高、冰蓝光环 + 「BOSS」标记；半血染色改成冰蓝（不是大首领那种狂暴红）。
- `scripts/Snowball.gd`（新增）：抛物线飞行（水平 lerp + sin 拱），命中调 `tower.chill()`；
  目标塔在飞行途中被卖掉只放雪雾不结算；`GameState.running` 为 false 时停在空中（暂停 / 波间不砸塔）。
- `scripts/Tower.gd`：新增 `atk_slow` / `_atk_slow_timer`；`shot_interval()` 把 `(1 - atk_slow)` 乘在面板攻速上
  （不改 `fire_rate`，debuff 到点自动恢复，也不污染升级 / 变异数值）；`chill()` 取更强 + 刷新时间、不叠乘；
  脚下冰蓝提示圈、首次命中飘字、浮窗与面板显示「被雪球砸中 / 当前实际攻速（原 X）」。
- `scripts/Waves.gd`：`big_boss_kind(opts)` 读 `opts["big_boss"]`（默认 `Enemy.Kind.BOSS`），
  第 10 波与无尽每 10 波用它替换压轴首领；`boss_name()` 跟着变，预告按钮能显示「雪人王」。
- `scripts/Main.gd`：`_wave_opts()` 按地图 `snowking` 字段写入 `opts["big_boss"] = Enemy.Kind.SNOWKING`。
- `scripts/MapDefs.gd`：字段说明补 `snowking`，霜渊图开启。
- `scripts/TextureLib.gd`：`enemy_snowking` 从 billboard 原画精灵白名单移除（只剩霜崽）。
- `scripts/GameUI.gd`：图鉴加雪人王（`_codex_suffix` 返回 "snowking"）；
  没有 GLB 时**直接构建同一套 3D 造型**预览，而不是贴一张立绘。

**验证**（`--headless` 扫描 + 导入，另跑临时脚本查波次 / 数据 / 模型）

- 工程扫描与 `--import` 无 SCRIPT ERROR / Parse Error。
- `SnowkingModel.build(2.9)`：29 个 MeshInstance3D，实测高 4.05（`ModelLib.height_of`）、
  包围盒宽 4.27（含张开的手臂），`meta("body_mat")` 能取到主雪体材质（染色用）。
- 实机：临时场景把 `MapDefs.pending_id` 设为 "frost" 加载主场景，`debug_spawn_at(SNOWKING, ...)`
  刷出 1 只并把相机拉近截图 —— 模型站在雪径上约 2 格高，血条在头顶上方、`BOSS` 标记在血条上方，没有重叠；
  正面 / 背面都能看到王冠、肩甲、腰带、背刺与托着的雪球。
- `Waves.plan(10, {"big_boss": SNOWKING})` 末尾是 `[TANK, TANK, MINI_BOSS, SNOWKING]`，`has_snowking = true`；
  `boss_name(10, {})` = 「大首领」，带 opts = 「雪人王」—— 默认图不受影响。
- `Enemy.DATA[SNOWKING]` 取到 hp 1700 / snowball true。

**踩的坑**

- `EnemyData.Kind` 和 `Enemy.Kind` 是**两份独立枚举**，只加一份会报
  `Cannot find member "SNOWKING" in base "Enemy.Kind"`（EnemyData 是数据表的 key，Enemy 是运行时类型）。
  两份顺序必须完全一致。
- 首领用 billboard 立绘会穿帮：本作是能绕视角的 3D 场景，方片一转就露馅，所以雪人王必须真 3D；
  立绘方案只留给霜崽这种小杂兵。
- 程序化模型最容易犯的错是**五官被球面吞掉**：第一版眼睛中心放在 z=0.18s、头球半径 0.22s，
  整颗眼球埋进雪里，渲染出来就是「没有眼睛」。眼睛 / 嘴 / 冰核的 z 必须顶到该高度球面**外面**
  （头半径 0.25s → 眼睛中心 0.235s），必要时宁可让眼球一半露在球外。
- 肩甲不能做成「立着的高锥」：从正面会把中球两侧包住，看起来像两只蓝爪子捂脸；
  改成**横躺的薄圆盘**扣在肩头（`rotation.z ≈ ±1.0`、高度 0.075s）才像护肩。
- 雪体不要纯白：霜渊地面本身就是纯白，纯白雪人只剩一团过曝白斑；压到 `(0.85, 0.90, 1.0)` 才有体积感。
- 验证造型要看**真实玩家相机**：正交/平视近景看不出俯视时王冠会不会被头球挡住，
  临时场景里把 `cam_height` 调到 16 截一张，才看出王冠要加宽加高、背刺要斜向后上方。
- 首领模型比程序化方块高（雪人王 4.05 vs 大首领 3.34），`_build_bar()` 用 `_body_h` 抬高血条后，
  仍按 `1.05*s+0.25` 算位置的 `_build_boss_marker()` 会被血条压住 —— 标记高度改成读 `_bar_root.position.y + 0.60`。
- `_body_h` 必须用 `ModelLib.height_of()` 实测：雪球是用 `SphereMesh.height` 压扁的椭球，
  不是半径 ×2，手写常数会让血条和雪球出手点都偏。
- 新精灵光有 png 不够：`TextureLib` 里有一份 billboard 原画槽位白名单，不加进去 `_build_sprite_body()` 直接返回 false，
  会静默回退成方块（雪人王改 3D 后这条只对霜崽有效）。
- `for t in get_tree().get_nodes_in_group("towers")` 拿到的 `t` 是 Variant，
  `var d := t.global_position.distance_to(...)` 会触发 `Cannot infer the type of "d"` —— 显式写 `var d: float = ...`。
- `godot --headless -s script.gd` 跑独立脚本时**不会加载 autoload**，碰到 `Sound` 就报 `Identifier not found: Sound`，
  所以这类验证脚本只用 `Waves` / `EnemyData` / `TextureLib` 这些纯静态类，别实例化 `Enemy`。

---

## 2026-11-25 新怪「霜崽」+ 雪地图的布防台改成白雪台

**需求**：给了一张冰晶小怪的原画，要它当一只小杂兵；**冰面被凿开以后它也能从水下走**；
另外霜渊的布防台（原来的灰石台 + 木板）要改成更符合雪地的白色雪台。

**改动**

- `textures/enemy_frostling.png`（新增）：原画抠掉棋盘格背景后的透明精灵（128×128）。
  处理脚本 `tools/gen_frostling_sprite.py`，原图存 `tools/art/frostling_src.png`，重跑一次就能再生成。
- `scripts/Enemy.gd`：`_build_sprite_body()` 把精灵贴在**永远正对镜头的方片**上（1 个 draw call）。
  新增 `underwater` 标记：能走水下段，但**自己不砸冰** —— `_start_swim()` 里提前 return，
  只留一个小水花 + 波纹 / 暗影，冰洞和碎冰特效仍然只有碎冰者才有。
- `data/EnemyData.gd`：`Kind.FROSTLING`「霜崽」，52 血 / 2.9 速 / 11 金 / 体型 1.05 / `underwater: true`。
- `scripts/Waves.gd`：冰原图第 2 波起混入霜崽，每波 2~8 只（比碎冰者早一波，数量也多）。
- `scripts/Main.gd`：`_wave_opts()` 跟着 `icebreaker` 一起开霜崽；两个刷怪入口（正式波次 / 上帝模式）
  **都**按 `GameState.ice_opened` 决定走雪径还是水下段 —— 霜崽自己不碎冰，冰面没通时它就走大路，
  测试时看到的和玩家看到的完全一致。
- `scripts/GameState.gd`：新增 `ice_opened` —— 碎冰者第一次下水时置 true，`reset()` 里清掉
  （换图 / 重开都会走 reset，所以天然是「一局一张图」）。
- `scripts/GameGrid.gd`：`_build_snow_slots()` —— `ground = "snow"` 的图改用**白色雪圆台 + 接地淡影 + 青色台脚光边**；
  草地地图保持原来的石台 + 木板不变。
- `scripts/GameUI.gd` / `scripts/MapDefs.gd`：图鉴加霜崽（没有 GLB 时用贴图精灵预览）；
  提示文案从「蓝色布防台」改成「发光的布防台」，霜渊的地图说明补一条霜崽。

**为什么**

- 碎冰者凿穿冰面那一刻应该被玩家**看见并利用**：霜崽跟着冰洞游过去，等于告诉玩家
  「湖通了以后，冰面这一侧也不再安全」，同时让冰原的杂兵有自己的辨识度（而不是又一个小兵换皮）。
- 石台 + 木板在整张白蓝的霜渊里是唯一的灰 / 暖褐色块，像贴了别人的素材；
  雪台只靠明度差和青边区分，画面才是一整片雪原。

**验证**（实机跑 frost 图，日志 + 截图）

- 冰面没通：上帝模式刷一只、正式波次连刷 3 只，`swim_from` 全是 `-1`（走大路绕湖）。
- 碎冰者下水后：`ice_opened = true`；再刷的霜崽 `swim_from` 分别为 9 / 7 / 7，
  `_swimming = true`、`bodyY ≈ -1.23`（冰面在 0.85），整只沉到冰下，只有波纹圈露在冰面上。
- 布防台：雪地图是白色雪台，塔建上去台面顶 ≈ 0.866 和石台版齐平，塔底照样陷进去一点。

**踩的坑**

- 原画是一张「棋盘格烘焙进像素」的截图：要从四边泛洪、只吃暗色像素（max 通道 < 90）抠背景，
  并且**只保留面积最大的连通块** —— 原图顶上还露着另一个素材的半截，不筛掉会一起导出。
- 缩放必须**预乘 alpha**（`convert("RGBa")`）：直接 resize 会把透明区的白色混进边缘，
  游戏里小怪周围会多出一圈白雾。
- 精灵材质千万别用 `TRANSPARENCY_ALPHA`：半透明会被排进透明队列、不写深度，
  于是「沉到冰面下」的身体又会从冰面里透出来 —— 用 `ALPHA_SCISSOR`（阈值 0.45）。
- 雪台别用纯白：霜渊环境光亮，纯白会直接过曝成一个没有体积感的圆片，压到 `(0.80, 0.88, 0.98)` 刚好；
  另外要靠最外圈一道淡投影把它「抬」起来，否则像贴在雪面上的贴纸。

---

## 2026-11-25 碎冰者模型配色改成「冰蓝水晶巨魔」

**需求**：碎冰者的 GLB 要按「冰蓝水晶巨魔」出（原来皮肤是青绿色，偏孔雀石，不像冰）。

**改动**

- `tools/gen_enemy_models.py`：`FROST_SKIN` 从灰绿 `(0.30,0.53,0.47)` → 幽蓝 `(0.21,0.37,0.56)`；
  `data/EnemyData.gd` 里 ICEBREAKER 的 `color` 同步（它管程序化兜底身体和图鉴色块，
  两边不一致的话没放模型时会变回旧颜色）。
- 造型不动：驼背宽肩 + 冰晶前臂（octa 双锥）+ 头顶水晶冠 + 后掠双角 + 黄眼 + 背棘，
  540 三角面 / 12 材质，`y0=0.00 h=1.42 x=[-0.81,0.81]`。
- 重新生成 + 清 `.godot/imported/enemy_icebreaker*` + `--import`，四视图与霜渊实机各看了一遍。

**为什么是这个蓝**：霜渊图整张是白 / 浅蓝的雪地 + 冻岩，冻岩本身就是 `(0.30,0.42,0.60)`。
冰蓝要「比冻岩更暗更蓝」才既像冰又不会糊进背景里 —— 亮蓝会和雪地、灰蓝会和岩壁混成一片。

**踩的坑**：`gen_enemy_models.py` 是确定性的（同样的参数 → 同样的字节），所以只改配色时
**必须确认 GLB 真的变了**（mtime / md5），否则 `--import` 直接跳过，看到的还是旧模型。

---

## 2026-11-25 修：碎冰者不走路，横穿草坪直奔基地

**现象**：碎冰者（`Kind.ICEBREAKER`）完全无视雪径，从草地里斜着直线走向基地，也不下水。

**原因**

- `GameGrid._swim_passable()` 原来写的是「陆地只要没装饰就算可走」。A* 的代价是
  水面 0.85、破冰小径 0.5、普通格 1.0，于是**在草坪上抄直线永远比沿弯曲的雪径便宜** ——
  「会游泳」被实现成了「全地形可走」。
- 实测（frost 图）：从 `(20,3)` 出发，20 格路线里 17 格在草坪、**0 格水面**（连游泳都没触发）；
  从入口 `(8,0)` 出发也有 11 格离路。

**改动**

- `_swim_passable()`：陆地只允许 `路线格 / 破冰小径 / 基地格`，水面照旧一律可走。
  它该给人的印象是「沿雪径走，只在湖面那一段砸冰抄近道」。
- `swim_route_home(from)`：起点不在可走格上时（上帝模式会点在空地上）先用
  `_nearest_swim_cell()` 吸附 —— **优先吸附到路面**，附近实在没路才落水 ——
  再把原格补在路线最前面（lead），水面段下标整体后移。
- `Main.debug_spawn_at()`：只有 `grid.has_water()` 且这条线确实经过水时才用游泳路线，
  没水的图直接沿雪径走（否则会为一只「会游泳的怪」算出横穿草坪的直线）。

**结果**：入口 `(8,0)` 的 35 格 = **0 格离路 + 15 格水面**；`(0,10)` 同理；
空地 `(20,3)` 只有起点那 1 格需要先走上路面，其余全在路 / 水上。

**踩的坑**

- 「它能抄近路」应该是**水面特权**，不是全地形特权：A* 里放行空地等于给了一只穿墙怪。
- 吸附起点要优先路面，否则点在山坡上会看到它斜着走进湖里，像凭空入水。
- 补了 lead 格之后，`swim` 的 `(from,to)` 下标必须跟着 `+lead.size()` 偏移，
  否则它会在岸上就开始「游泳」（身体下沉 + 水花特效）。

---

## 2026-11-25 上帝模式：任意格子刷怪（测试用）

**需求**：不想每次都跳波 / 等出怪口，想随时随地（地图上任何位置，包括水面、岩石、路线外）
手动放怪来测某座塔的强度。

**改动**

- `Main.debug_spawn_at(kind, cell, count, hp_mult)`：在**任意格**生成敌人。不需要路线格 ——
  `grid.path_home_cells_from()` 对非路线格会挑「离它最近的那一格路线」，从那里顺着 lane 回家；
  碎冰者单独走 `swim_route_home()`，否则它会被当成普通怪沿雪径走。
  血量 = `Waves.hp_scale(当前波) × 面板倍率`；多只时在格子里摊成一小圈，不然会完全重叠。
- `GameUI`：右上角新增「上帝模式 F2」（槽位 6）+ **顶部正中**的一块小面板：
  怪物类型（遍历 `Enemy.DATA.keys()`，以后加新怪不用改这里）/ 一次 1·3·5·10 只 / 血量 ×1·×3·×10 / 关闭。
- `Main._on_left_press()`：面板开着时，左键**先于**建造 / 选中处理，直接在该格刷怪并 `return`
  —— 不进入平移拖动，平移继续交给中键。ESC 也能关面板。

**踩的坑**

- 「面板开着 = 左键放怪」比「开个开关再记着自己已开启」可靠：不需要额外的 armed 状态，
  **面板本身就是提示**，不会出现「忘了关，结果怎么点都在放怪」。
- 面板不能放右上角按钮列下方：那列到「地图切换」（槽位 5，底边 618）已经顶到底，
  再往下放不下面板。顶部正中（左右两侧的信息栏之间）是唯一空着的地方。
- 面板宽度是固定像素，里面的提示 Label 必须 `autowrap_mode = WORD_SMART`，
  否则整行中文直接溢出到地图上。
- 自测时注意：`_on_left_press()` 读的是 `get_viewport().get_mouse_position()`（不是事件里的位置），
  所以 `viewport.push_input()` 造出来的点击**不会**改变它 —— 要么先 `Input.warp_mouse()`，
  要么改成断言「有没有刷出怪 / 有没有进入平移」这类与坐标无关的量。

---

## 2026-11-25 变异「火墙」的喷射火焰本身也加宽（超大火焰）

**现象**：选了「火墙」之后，地面上的火烧地肉眼可见变宽了，但**喷出去的那股火柱还是原来那么细**，
两边的表现对不上。

**原因**：`FlameJet` 的方片高度是写死的 `length × 贴图比例 × THICK`（并封顶 `MAX_H`），
只受射程长度影响；「火墙」的加宽只作用在**命中半径**（`flame_radius`）和**火烧地宽度**上，
喷射本体没有吃到任何倍率。

**修复**

| 位置 | 内容 |
| --- | --- |
| `scripts/FlameJet.gd` | 新增 `width_mul`（默认 1.0）+ `set_width_mul()`；高度改成 `min(length × aspect × THICK, MAX_H) × width_mul` —— **上限一起乘**，所以是整条火舌按比例放大，而不是只粗一点点 |
| `scripts/Tower.gd` `_start_flame_spray()` | 每轮喷火前 `_fj.set_width_mul(flame_radius() / FLAME_RADIUS)`：普通 1.0、火墙 **2.2**（和命中半径完全一致，看到多宽就能烧多宽）；枪口点火光半径也按同一倍率放大 |

**效果**：火墙的火舌高度从 2.4 涨到 **5.28 世界单位**（比 4.8 高的塔还高），
宽度是普通火柱的 2.2 倍，和 6.6 单位宽的火烧地、3.08 单位宽的命中判定对得上。

想再夸张就改 `Tower.FLAME_WALL_WIDE`（当前 2.2）；
注意它会**同时**改命中半径、火烧地宽度和火舌粗细（这是故意的，避免「看着烧到了其实没打到」）。

---

## 2026-11-25 修复：火烧地在土路上整段消失

**现象**：火烧地只在草地 / 布防台上能看见，敌人走的那条土路上**完全没有火**。

**原因**：地面不是平的 —— 草地顶面 **0.8**、路肩 0.84、路面 **0.86**、桥拱顶 0.92。
`FlameField` 原来是抬 **0.05**（世界 y = 0.85），比路面低 0.01，于是整段火被路面的
不透明几何**挡在下面**（深度测试直接失败），只有草地那一截露出来。

**修复**：`FlameField.LIFT` 从 0.05 改成 **0.15**（世界 y = 0.95），高过路面 0.86、
桥拱 0.92 都留了余量；同时比冰雾（0.20）低一档，斜着看不会觉得火飘在空中。
只改了一个常量 + 注释，火焰贴图、平铺尺度、寿命、伤害逻辑全部不变。

---

## 2026-11-24 喷火方向地面留下「火烧地」（纯特效）

**需求**：喷火方向的地块上出现一片小火（参考效果图），**不造成任何伤害**，
持续 **2.5 秒** —— 正好是「持续攻击 1.5 秒 + 残留 1 秒」。

**改动**

| 位置 | 内容 |
| --- | --- |
| `tools/extract_flame_field.py` | 新增：把效果图切成 7 张序列帧，去掉烘焙进 RGB 的棋盘格（同喷火那一套亮度→alpha→反预乘），输出 `res://textures/fx_flame_field_0…6.png`（91×51，统一画布高度） |
| `scripts/FlameField.gd` | 新增：地面燃烧带。方片**平铺在地面**（basis 的 +Z 朝上、+X 沿火柱方向），按 `TILE = 2.0` 世界单位循环铺满整条带子，贴图起点每条随机偏移；16fps 循环 7 帧；0.12s 淡入、最后 0.55s 烧尽淡出，**2.5 秒后自动 `queue_free()`**。整层不做任何伤害判定 |
| `scripts/Tower.gd` | `_start_flame_spray()` 末尾调 `_spawn_flame_field()`：从塔脚外 0.9 开始、到火柱末端，宽度 = 火柱半径 × 3（火墙变异自动变宽）。`FlameField` 用 `preload` 取脚本，不依赖全局类登记 |
| `scripts/TextureLib.gd` / `textures/README.md` | 登记 `fx_flame_field_0…6` 槽位与素材规范 |

**要点**

- **两条时间线自动衔接**：火烧地寿命 2.5s = 喷射周期，残留的 1 秒正好被下一轮喷火的 1.5 秒接上，
  所以塔连续开火时地面看起来是一直在烧，停火后 1 秒内烧尽。
- 火烧地**只是视觉**：伤害仍然只在 `Tower._flame_tick()` 里按火柱结算，去掉这层丝毫不影响数值。
- 平铺而不是拉伸：单张方片拉长 4 倍会把火苗拉成条，按 2.0 世界单位循环铺才保持火苗比例。
- 没放 `fx_flame_field_*.png` 时 `setup()` 返回 false，生成出来的节点立刻丢弃 —— 地面不点火，喷火本体照常。

**怎么自测**

1. 喷火塔开火：火柱扫过的地面立刻亮起一片小火，跟着火舌方向连成一条燃烧带。
2. 停火后地面还会继续烧约 1 秒再淡掉；连续开火时两条燃烧带首尾相接，看不出断档。
3. 打空气（敌人已走出火柱）时地面照样会烧 —— 因为它只代表「火喷在了哪里」。

---

## 2026-11-24 喷火塔改成「定向间歇喷火」（数值不变）

**需求**：喷火塔每次喷火的间隔增大且**固定不受攻速影响**；每次改成**连续喷 1.5 秒**，
方向一旦定下就不再改变；1.5 秒内持续对火柱方向上的敌人造成伤害，**这段伤害受攻速影响**。
前提是**不影响数值平衡**。

**机制**

| 时钟 | 频率 | 受攻速影响 |
| --- | --- | --- |
| 喷射周期 | 固定 **2.5s**（喷 1.5s + 停 1.0s） | 否 |
| 伤害节拍 | 1.5s 均分给 n 段，第 1 段在点火瞬间 | 是（n 随攻速变） |

- **段数与段伤害**：`n = round(1.5 × 攻速)`，`段伤害 = 面板伤害 × 攻速 × 2.5 / n`。
  于是平均 DPS = n × 段伤害 / 2.5 = **面板伤害 × 攻速**，和改造前「每 1/攻速 秒打一发」
  完全相等；取整带来的差量被段伤害吸收，攻速取任何值都不会偷偷变强/变弱。
- **方向锁死**：点火瞬间按当前目标定方向与长度（水平距离，最短 1.5 格、最长不超过射程），
  整轮 1.5 秒不再改。敌人走出火柱就是空喷，火柱不会追着拐弯。
- **命中范围**：沿火柱方向、水平半径 `FLAME_RADIUS`（0.7）的圆柱；最靠前的敌人吃满额，
  同一根火柱里的其他敌人吃 `TowerData.SPLASH_DMG_COEF`（0.55，和炮塔溅射同一套系数）。
  判定只看水平面（俯视角下敌人都在同一层地面上，用三维距离会把远处的目标判出火柱）。
- **变异「火墙」**：原来的 +1.6 溅射改成「火柱半径 ×2.2」，射程 +10% 不变。
- **压制 / 暂停**：喷射中被首领脉冲压制 → 立即熄火、本轮作废，压制结束后重新走一整轮；
  游戏暂停 / 波间休整时火柱隐藏，恢复后接着喷。

**改动**

| 位置 | 内容 |
| --- | --- |
| `scripts/FlameJet.gd` | 新增：持续火柱节点（`top_level`，世界坐标直接画）。火舌左端钉在枪口、右端钉在锁死长度上，20fps 循环 `fx_flame_jet_0…10`；`setup()` 拿不到贴图返回 false |
| `scripts/Tower.gd` | 新增 `FLAME_SPRAY_TIME / FLAME_CYCLE / FLAME_RADIUS / FLAME_MIN_LEN / FLAME_WALL_WIDE`、`is_flame() / flame_radius() / flame_ticks() / flame_tick_interval() / flame_seg_damage()`、`_update_flame_spray() / _start_flame_spray() / _end_flame_spray() / _flame_tick() / _flame_targets() / _deal_flame() / _spawn_flame_hit_mark()`；`_process` 在冰塔射线之后加喷火分支；`_build_base()` 建火柱节点；`info_text()` 换成「定向喷火：每 2.5s 喷 1.5s · 每段 8 伤害 · 每轮 5 段」 |
| `scripts/Bullet.gd` | 删掉上一版给子弹用的火舌外观（`_build_flame / _update_flame / _spawn_flame_hit`），喷火塔不再产生子弹；`_shock_blast` 抽成静态 `shock_blast(parent, center, dmg, crit)`，火柱与子弹共用同一份爆炸规则 |
| `data/TowerData.gd` | 只改文案：喷火塔 / 变异「火墙」的描述改成新机制（数值一个没动） |
| `README.md` | 「关卡与数值」新增「喷火塔：定向间歇喷火」小节 |

**注意**

- 火柱**不再追踪目标**，敌人横穿火柱的时间有限 —— 这是固定方向设计必然的结果；
  火柱半径 0.7（约 1/3 格）已经比旧子弹宽，靠「擦边也烧到」补回一部分命中率。
- 弹幕联动全部沿用：每段都会结算暴击、处决协议、冰火加伤（×1.6）、灼烧刷新、
  减速 / 毒 / 流血等词条，火电引爆走 `Bullet.shock_blast()`。
- 没放 `fx_flame_jet_*.png` 时 `FlameJet` 建不起来，`is_flame()` 返回 false，
  自动回退成改造前的「火球子弹」路径（工程永远能跑）。

**怎么自测**

1. 造一座喷火塔开一波：点火瞬间朝最靠前的敌人喷出一条火柱，1.5 秒内一直烧同一方向，
   停 1 秒后再喷下一轮（攻速卡拿再多，节奏也不会变快）。
2. 敌人提前走过火柱 → 这一段就打空；同一根火柱上有两只敌人 → 近的吃满额、远的吃 55%。
3. 面板应显示「每 2.5s 喷 1.5s · 每段 X 伤害 · 每轮 N 段」；拿攻速卡时 N 变大、每段变小，
   总 DPS 不变。
4. 被首领脉冲压制时火柱立刻灭，恢复后重新喷满 1.5 秒。

---

## 2026-11-24 喷火塔改成「间接喷火」

**需求**：喷火塔不再打出一颗火球，而是**喷出一股看得见的火舌**（参考效果图：喷嘴在左、
火焰向右铺开、末端带四散火星的一股喷流）。

**做法**

| 位置 | 内容 |
| --- | --- |
| `tools/extract_flame_jet.py` | 新增：把效果图切成 11 张序列帧并去掉烘焙进 RGB 的棋盘格背景（按亮度算 alpha，再对平均背景色做反预乘），输出 `res://textures/fx_flame_jet_0…10.png`（160×85，统一画布高度，裁掉左右空边让喷嘴贴着左边缘） |
| `scripts/Bullet.gd` `_build_flame()` | 喷火塔的「子弹」不再建发光球：改成一张火舌方片，记录枪口位置 `_flame_origin`；没贴图时回退旧外观 |
| `scripts/Bullet.gd` `_update_flame()` | 每帧把火舌重新摆成「枪口 → 火头」的一整条：basis 的 +X 指向飞行方向（贴图喷嘴在左边缘）、+Z 朝镜头；长度 = 水平投影距离 +0.25，高度 = 长度 × 贴图比例 ×1.15（上限 2.4）；20fps 循环切帧 |
| `scripts/Bullet.gd` `_spawn_flame_hit()` | 命中改成「橙光 + 6~8 颗火星」：喷火塔没有溅射，不用爆炸贴图、不画冲击环 |
| `scripts/Tower.gd` `_shoot()` | 喷火塔开火时枪口加一记橙色亮光（颜色掺入变异色），火柱本体交给 Bullet |
| `scripts/TextureLib.gd` / `textures/README.md` | 登记 `fx_flame_jet_0…10` 槽位与素材规范 |

**要点**

- **为什么拉伸而不是让火球飞**：贴图本身是一股完整火舌，把左端钉在枪口、右端拉到火头，
  看到的就是「从塔口持续喷出去的火柱」；3 发/秒时前后两股火舌叠在一起，看起来是连续的。
- **手动摆 basis 而不是 billboard**：billboard 会把旋转整个换掉，火舌就永远朝屏幕右边。
  和箭矢用的是同一套「投影到相机平面」的算法。
- **命中判定没变**：依然只结算锁定目标（选了「火墙」才有溅射），数值、灼烧、冰火联动全部沿用
  原来的 `Bullet._deal()`。视觉上火焰是贯穿的，但不会穿过敌人去烧后面的目标。
- 帧画布统一 160×85：各帧高度不同，统一画布 + 垂直居中才不会逐帧跳动。

**怎么自测**

1. 造一座喷火塔开一波：每次开火从塔口喷出一股橙红色火舌，越飞越长，命中时炸开橙光 + 火星。
2. 连续 3 发/秒时火舌首尾相接，看起来是一条不断喷出的火柱。
3. 满级选「焚尽 / 烈焰 / 火墙」后火舌颜色跟着塔身色调走；「火墙」命中时仍会带溅射。
4. 删掉 `fx_flame_jet_*.png` 后应该回退成原来的发光球（工程不会崩）。

---

## 2026-11-23 箭塔攻击特效（可见性加强）

**问题**：上一版给箭塔加了「枪口白光 + 1.25 格短箭轨」，但实际开火**看不出来** ——
闪光是 0.07 秒的白球（4 帧就没了）、箭轨只有 4~5 像素宽，在明亮的草地/土路背景上
基本被吃掉，玩家感受到的是「箭塔没有任何攻击表现」。

**改动**

| 位置 | 内容 |
| --- | --- |
| `scripts/Fx.gd` `tracer()` | 拆出底层 `_ribbon()`；新增 `glow`（内芯外面套一层更宽的柔光）和 `alpha` 参数；材质改成**加法混合**，亮场景里才「自己发亮」而不是被背景混掉 |
| `scripts/Tower.gd` `_spawn_arrow_shot_fx()` | 叠四层：① 爆闪直径翻倍、时长 0.07 → 0.13；② 离弦火星（顺射击方向喷 3~5 颗）；③ 横在枪口的弩弦短线（弓弦弹回）；④ 箭轨拉到 1.55 格并加外圈柔光。暴击 ×1.5、每级再 +10%。起点沿射击方向挪 0.34 并抬高 0.14，避免被塔尖屋顶吃掉 |
| `scripts/Tower.gd` 新增 `_arrow_fx_color()` | 特效主色跟变异走：疾风偏青绿、裂空偏黄绿、穿云偏青蓝 |
| `scripts/Bullet.gd` `_arrow_trail()` | **新增飞行拖尾**：每 0.045 秒在箭身后补一小段曳光（淡、短命），箭飞过去的 0.3 秒里始终有一条亮线跟着 —— 这是「箭塔正在开火」最直观的提示 |
| `scripts/Bullet.gd` `_spawn_arrow_hit()` | 命中闪光更大（0.13 → 0.20）、火星 5 颗 → 7 颗且更快更远；颜色同样跟变异走 |
| `scripts/Bullet.gd` `_build_arrow()` | 箭矢自发光 0.18 → 0.35，压在明亮草地上不再糊成一团 |

**要点**

- 依旧**不画冲击环、不用烟**：箭塔没有溅射，画了会被读成范围伤害。
- 拖尾用「分段补丁」而不是一根长光柱：箭本身是 1.15 长的方片，光柱会盖住它。
- 开销量级：每支箭 0.3 秒寿命内补 6~7 段曳光，箭塔 1.45 发/秒，常驻个位数节点。

**怎么自测**

1. 造一座箭塔、开一波：每次开火塔顶亮一下 + 火星 + 一道箭轨，箭飞出去的一路都有拖尾。
2. 箭命中：敌人身上爆开 7 颗白色火星，无环无烟。
3. 满级选「疾风弩 / 裂空箭 / 穿云矢」后，拖尾与箭轨变成各自的青绿 / 黄绿 / 青蓝。

---

## 2026-11-23 箭塔的开火 / 命中特效

**问题**：所有「打子弹」的塔（箭 / 炮 / 狙击 / 闪电 / 喷火 / 弹射）开火时共用同一颗
黄色小球闪光（`_shoot()` 里的一行 `Fx.flash`），箭塔射箭和炮塔开炮在视觉上完全一样；
箭命中时也只有一颗通用小球 —— 换了模型之后这种违和感更明显。

**本次范围**：只做箭塔，其它塔的开火表现保持原样（仍是那一行黄闪）。

**改动**

| 位置 | 内容 |
| --- | --- |
| `scripts/Fx.gd` | 新增 `tracer()`：两点之间的发光 ribbon（手搓两个三角形、朝镜头方向张开），给箭轨用；新增 `sparks()`：朝 dir 喷一把飞散的小球，给命中火星用。都是程序化 + tween 自毁，不依赖新贴图 |
| `scripts/Tower.gd` `_shoot()` | 箭塔改走 `_spawn_arrow_shot_fx()`，其它塔仍走原来那一行 |
| `scripts/Tower.gd` 新增 `_spawn_arrow_shot_fx()` | 枪口一记白光 + 顺着箭飞出去的方向划一道 1.25 格的短箭轨（暴击 ×1.4） |
| `scripts/Tower.gd` `MUZZLE_RATIO[Kind.ARROW]` | `0.88` → `0.97`：弩臂藏在干草尖顶里，出弹点太低的话箭和特效都是从锥形屋顶**内部**冒出来的，一半被屋顶吃掉 |
| `scripts/Bullet.gd` `_spawn_flash()` | 箭塔改走新增的 `_spawn_arrow_hit()`：一颗小闪光 + 5 颗四散火星（暴击 ×1.5）；炮塔/其它塔沿用原来的贴图爆炸与通用闪光 |

**要点**

- **不画冲击环**：环是「范围提示」，箭塔恰恰没有范围伤害，画了会被读成溅射。
- **箭轨只拉 1.25 格**：箭本身是 1.15 长的方片、以 26 单位/秒飞出去，曳光再长就会盖住箭、
  变成两道光在飞。它只是「离弦」那一瞬的残影。
- **特效起点要沿射击方向挪 0.30**：出弹点即使抬到塔顶附近，模型也还有一小截塔尖；
  特效从塔内开始会被屋顶挡掉一半（实测只剩一道白线斜插在屋顶上，像穿模）。
- **火星四散**（`spread = π`）：命中点是对着敌人身体的，来箭方向在那一帧已经不可靠，
  整球随机反而更像「扎进去溅出来的碎屑」。
- 开销：箭塔 1.45 发/秒，单个特效节点寿命 0.09~0.11 秒，常驻量个位数。

**怎么自测**

1. 造一座箭塔、开一波：每次开火塔顶先亮一下，同时有一道白光顺着箭的方向划一小段；
   暴击那一发明显更大更亮。
2. 箭命中敌人：敌人身上炸开几颗白色火星，**没有环、没有烟**（没有范围伤害的暗示）。
3. 对照炮塔：炮口仍是原来那颗黄色小球 —— 说明这次改动确实只落在箭塔上。
4. 满级箭塔选「裂空箭 / 疾风弩 / 穿云矢」后同样的表现，箭轨方向要跟着新的出弹点走。

---

## 2026-11-23 减速上限：直接减速最高 50%，全局最低 25% 速度

**需求**：塔造成的直接减速最高 50%（多个来源也是取最强后再夹）；震地雷泥潭这类地形减速
是独立乘区，可以在这之上继续削，但绝对不能让敌人「贴地爬」。

**改动**

| 位置 | 内容 |
| --- | --- |
| `data/EnemyData.gd` | 新增 `MAX_DIRECT_SLOW := 0.5`（直接减速上限）与 `MIN_SPEED_MUL := 0.25`（最终速度下限） |
| `scripts/Enemy.gd` `apply_slow()` | 下限从 `0.25`（= 最多 75% 减速）改成 `1.0 - MAX_DIRECT_SLOW`（= 最多 50%）。多个来源之间仍然是 `minf` **取最强**，不是相加 |
| `scripts/Enemy.gd` | 新增 `speed_mul()`：`slow_factor × slow_extra × (1 + _haste)` 之后兜 `maxf(..., MIN_SPEED_MUL)`；地面行走与飞行两条移动分支都改用它（原来两处各写一遍连乘，容易漏改） |
| `scripts/Tower.gd` `info_text()` | 光环塔面板的减速百分比按上限钳制后再显示：减速卡把霜环顶到 55% 时，敌人实际只吃 50% |
| `README.md` | 减速章节补「两层上限 + 全局下限」的说明 |

**数值对照**

| 情况 | 直接层 | 地形层 | 速度倍率 | 总减速 |
| --- | --- | --- | --- | --- |
| 霜环 | 0.50 | 1.00 | 0.50 | 50% |
| 霜环 + 另一座塔 | 0.50（取最强，不相加） | 1.00 | 0.50 | 50% |
| 霜环 + 泥潭 | 0.50 | 0.84 | 0.42 | **58%** |
| 大首领（`slow_cap` 0.4）+ 泥潭 | 0.60 | 0.84 | 0.504 | 49.6% |
| 极端：50% 直接 + 90% 地形 | 0.50 | 0.10 | 0.05 → 被下限抬到 **0.25** | 75%（原本会是 95%） |

**注意**：`maxf(..., 0.25)` 只是把「太快被冻住」的极端值抬回来，不会削弱正常的减速 ——
泥潭 16% 时是 0.42，远高于下限，完全不受影响。加速（战吼 +30% / 狂暴 +35%）是在同一次连乘里
先乘进去的，所以「狂暴 + 满额减速」不会被下限吃掉加速。

**怎么自测**

1. 霜环（50%）罩住的怪再被别的塔减速：速度不变（取最强，不相加）。
2. 霜环 + 震地雷泥潭同时命中：应明显比只有霜环更慢（0.42 倍速）。
3. 首领被霜环罩住：只有 40% 减速（`slow_cap` 0.4 比全局上限更严），叠泥潭约 49.6%。

---

## 2026-11-23 霜环冰雾的「拖尾霜迹」

**需求**：进入霜环冰雾的敌人，脚下要留下拖尾（用给的霜迹素材），让「被冻住 + 变慢」这件事
在移动轨迹上看得出来 —— 光看冰雾本身，敌人走进去和走出来没什么区别。

**改动**

| 位置 | 内容 |
| --- | --- |
| `textures/fx_frost_trail_0/1.png`（新增） | 参考图抠成两帧（152×76，棋盘格背景按最近邻色反预乘去掉），**底边对齐** —— 拖尾是贴地的，帧之间必须贴同一条地平线，否则会「一摊高一摊低」 |
| `scripts/Fx.gd` | 新增 `frost_puff()`：一张**绕 X 轴 -90° 躺平**的 `QuadMesh`（刻意**不用** billboard —— 竖起来会像插了面旗子），0.55 秒里边摊开 1.18 倍边淡出，两张帧随机取 |
| `scripts/Tower.gd` `_update_aura()` | 每 `AURA_TICK`（0.2s）给射程内每只敌人落一摊霜迹。间距靠敌人自己往前走拉开，所以快怪脚印稀、慢怪脚印密，天然就是拖尾 |
| `scripts/TextureLib.gd` | 槽位表加入 `fx_frost_trail_0/1` |

**要点**

- **飞行怪跳过**：雾只作用于地面单位，飞行怪不该在地上拖出一道霜迹。
- **高度**：`敌人 y + 0.22`（世界 ≈ 1.02），高于路面顶 0.86、桥顶 0.94、冰雾 1.00，
  且 `depth_draw_mode = DISABLED`，不会和路 / 雾抢 Z —— 泥潭那次踩过的坑这次一开始就避开了。
- **只做视觉**：拖尾不参与减速判定，减速仍然由 `_update_aura()` 每 0.2 秒刷 `apply_slow()`；
  贴图缺失时拖尾直接不生成，逻辑不受影响。
- **开销**：每摊一个 `MeshInstance3D`（带 tween 自毁），0.55 秒生命周期 / 0.2 秒间隔
  → 每只被罩住的怪常驻约 2.7 摊；怪多时会有几十个节点，但都是极小的双三角面片。

**怎么自测**

1. 冰塔升 Lv.3 选「霜环」，让一波怪走进雾里：每只怪脚下会**连续**留下淡青色的霜迹，
   连起来就是一条拖尾；走出雾圈后不再生成，已有的霜迹继续淡出。
2. 疾行者（快）的霜迹间距明显比重甲（慢）大 —— 说明拖尾是「跟着移动」而不是定时铺点。
3. 飞行怪飞过雾区：只有减速，脚下**不应**出现霜迹。

---

## 2026-11-23 霜环冰雾「不再是一层蓝色滤镜」

**问题**：截图里霜环的效果就是圈内地面整体发蓝，看不出雾的形状。原因是第一版把贴图
**放大**铺满整圈——`uv1_scale = 0.52` 相当于只采样云团最中间那块最平的区域，
纹理细节全被拉平，剩下的只是一层带圆形遮罩的纯色。

**改动（`scripts/FrostFog.gd`）**

- 每层改成**平铺**（`texture_repeat = true`，重复次数 2.2 / 3.4 / 4.9），三层 UV 偏移各不相同，
  雾团轮廓散开成一块块可见的雾斑，而不是一片均匀的色块。
- 雾色由深蓝 `Color(0.34, 0.60, 0.98)` 调回淡冰蓝 `Color(0.66, 0.88, 1.0)`：
  加深换来的是「蓝色蒙版」，看清雾靠的是**纹理对比**而不是饱和度。
- 透明度 0.62/0.44/0.26 → **0.52/0.38/0.24**（平铺后单位面积的覆盖变少，整体观感更轻）。
- **新增雾里的碎冰**：`_add_debris()` 在圈内（半径 ≤ 0.72 射程）随机铺 8 块平躺的
  `fx_ice_0` 小冰片，尺寸按射程比例缩放 —— 冰雾有了实体细节，也回答了「看不到碎冰」。

**顺带说明**：霜环是光环塔、不攻击，所以**不会有射线命中的碎冰**（`fx_ice` 攻击特效只属于
会攻击的冰塔）。雾里这批碎冰是静态装饰。

---

## 2026-11-23 毒瓶塔模型重做：绿汤要看得见，炼金师要站得出来

**需求**：毒瓶塔（大铁锅 + 绿汤 + 猫耳炼金师 + 举瓶子的手臂）在实机俯视角下"只剩一个灰盖子"，
锅里的绿色几乎不可见，炼金师整个人被锅挡住，瓶子还扣在猫脸上。

**改动**（只动 `tools/gen_tower_models.py` 的 `build_poison()`，重跑生成 + `--import`）

- 锅沿 `lathe` 的 profile 末尾**收口并下压**（`0.262,0.312 → 0.238,0.312 → 0.236,0.288`），
  液面（半径 0.241）塞在收口里侧、比沿口低一丝。现在读到的是"锅沿一圈亮边 + 里面一锅汤"。
- 炼金师整体抬高：袍子中心 `y0+0.245 → +0.385`、头 `+0.520 → +0.665`、耳 `+0.625 → +0.778`，
  眼睛/鼻子/腰带同步。锅沿顶面在 `cy+0.312`，人必须整体高过它才有"上半身"。
- Turret 枢轴降到 `y0+0.455`（低于下巴），手臂用 `xf(..., ry=0.55)` 斜向右前方；
  瓶子因此落在脸颊右侧而不是正中间，转到 +Z 时不再糊住猫脸。手臂改 `FUR_CAT` 色，别和袍子糊成一块。
- 等级语言换了：基座 `plinth(min(level,2))` 最多两层，锅按 `k = 1 + 0.07*(level-1)` 整体放大
  （锅 + 人 + 炮塔枢轴一起缩放）。L2 起在锅身加一圈铁箍（`cyl(..., caps=False)` 空心圆管），
  L3 加第二道箍 + 4 缕绿汽。挂瓶从沿口挪到半径 `0.303`（沿口是 0.268），才是真的"挂在外沿"。
- 删掉 L3 那两根挂瓶木杆：它们和锅沿穿模，远看是两根杂木。

**踩的坑**

- **`lathe` 会自动给最后一点补一块整圆盖板**（`profile[-1][0] > 1e-5` 时）。锅沿 profile 收在
  `0.262` 就等于给锅扣了个锅盖；那块盖板朝上、正对顶光，渲染出来是一片惨白——整锅绿汤凭空消失。
  要么让液面高出盖板，要么像现在这样把 profile 往回收口。同类封闭体（`cyl` 的 `caps`、
  `sph` 的极点）也要留意。
- **改完 GLB 一定要确认 Godot 真的重新导入了**。`--headless --import` 有时只是扫一遍
  （日志里只有 `_update_scan_actions`），`.godot/imported/*.scn` 的 mtime 还是旧的，
  于是后面所有截图看的都是**上一版模型**——排查了半天几何，其实是缓存。
  可靠做法：删掉 `\.godot\imported\tower_<类型>_l*.glb-*.scn/.md5` 再跑 `--import`，
  然后对比 `.scn` 的 mtime 是否晚于 `.glb`。
- 模型在游戏里按**身高**归一化（`Tower._build_custom_tower` 用 `TOWER_HEIGHT[level-1] / 实际高`），
  所以"加高基座"不等于"塔变高"——只是把锅在整体里挤小。等级感应该做在**锅变大 / 加件数**上，
  否则满级会头重脚轻。
- 独立看模型时用 `tools/gen_preview_scene.py` 那套思路（固定 49.4° 俯角 ≈ `CAM_BACK_RATIO = 18/21`），
  只看 GLB、不经过游戏逻辑，能立刻区分"模型问题"和"游戏侧缩放/遮挡问题"。

---

## 2026-11-22 新怪「霜语者」+ 冰之护甲（第二张地图专属）

**需求**：第二张图加入一只萨满造型的怪，它能给附近的敌人套一层冰之护甲（护盾），
但**火属性**打这层甲会破得明显更快。

**改动**

- 模型：`tools/gen_enemy_models.py` 新增 `build_frostweaver()`（霜毛球身 + 一圈毛刺 +
  冰晶法杖 + 黄眼 + 獠牙），产出 `models/enemies/enemy_frostweaver.glb`（记得跑 `--import`）。
- 新类型 `Kind.FROSTWEAVER`：150 血 / 1.5 速 / 无护甲，纯辅助，自己不套甲（先点掉它才是解法）。
- 冰甲（`Enemy` 内实现）：
  - 霜语者每 `ICE_ARMOR_INTERVAL=6.5s` 给 `ICE_ARMOR_RADIUS=6.5` 内、**还没有甲**的非首领同伴
    套一层护盾，护盾量 = 目标 `max_hp × ICE_ARMOR_RATIO(0.30)`，持续 `ICE_ARMOR_TIME=9s`，
    到期自然融化（和被打碎同一套表现）。
  - `take_damage()` 多了一个 `element` 参数：护甲 / 易伤照旧先算，然后**冰甲全额吸收**；
    `element == "fire"` 时削甲量 ×`ICE_FIRE_MULT=2.6`。打穿后剩余伤害要**除以倍率还原**再扣血，
    否则火塔能顺手把血也打掉一大截（实测：5 点普通伤害掉 5 甲，5 点火伤害掉 13 甲）。
  - 表现：菲涅尔外壳（中间全透、只让轮廓发亮，甲越薄越小越暗）、吸收伤害时冰蓝闪光、
    破甲时碎冰序列帧 + 冲击环 + 脆响；吸伤飘字用青色，和普通伤害的红字区分。
- 属性来源：`Bullet` 把 `src_kind == FLAME` 标成 `"fire"` 传给敌人，
  火电联动的爆炸和**灼烧 tick** 也都按火算；冰塔的光束不带属性（1 倍）。
- 波次配置从「一个 bool」升级成 `opts: Dictionary`（`icebreaker` / `frostweaver`），
  `Waves.plan/preview` 和 `Main._wave_opts()` / `GameUI._preview()` 共用同一份地图开关。
  霜语者第 4 波起出现，每波最多 3 只；首只登场时信息面板提示一次。

**踩的坑**

- 冰甲外壳一开始用「半透明青色球」：雪原背景是白的，30% 青叠上去就是一块脏白，**几乎看不见**。
  换成菲涅尔（`ALPHA = pow(1-|dot(N, V)|, 1.6)`）之后俯视角下是一圈清晰的冰蓝光边——
  但也别用纯白/浅青，雪地上同样会糊掉，饱和一点的青（`0.28, 0.86, 1.0`）才读得出来。
- 霜语者自己不吃自己的甲：否则「先杀辅助」的解法就没了。
- 护盾量按**挨打那只怪**的最大生命算，不能用霜语者的：波次血量成长后，
  固定值早期过强、后期形同虚设。
- 测试时注意：`Waves.plan` 的倍率验证要用打不穿护盾的小伤害，否则一发放倒直接看结果会误判。

---

## 2026-11-22 新怪「碎冰者」+ 破冰小径（第二张地图专属）

**需求**：第二张图加一只参考图里那种冰晶巨魔，特点是能砸开湖上的冰、从水里游到岸上；
玩家还指出雪径到湖面之间那段是断的，要连上一条**只有碎冰者能走**的路。

**改动**

- 模型：`tools/gen_enemy_models.py` 新增 `build_icebreaker()`（灰绿皮肤 + 冰晶前臂 + 头顶水晶簇 +
  双角 + 黄眼），产出 `models/enemies/enemy_icebreaker.glb`。**新增 GLB 后必须跑一次
  `godot --headless --path . --import`**，否则运行时 `load()` 找不到资源，敌人会静默退回程序化球体。
- `data/EnemyData.gd` + `Enemy.gd`：新增 `Kind.ICEBREAKER`（枚举都追加在**最后**，两边顺序必须一致）。
  320 血 / 1.25 速 / 15% 护甲，数据里用 `"icebreak": true` 标记「会游泳」。
- `GameGrid.swim_route_home()`：碎冰者不走 lane，改在整张网格上跑一次带权 A*。
  返回 `{cells, from, to}`，`from..to` 是路径里的水面连续段，`Enemy` 靠它判断什么时候下水。
  **水面权重是 0.85（比陆地便宜）**：写成 1.0 时绕湖的距离和穿湖差不多，A* 会挑绕湖，碎冰者根本不湿身。
- `MapDefs` 新增 `breach` 字段（破冰小径拐点）+ `icebreaker: true` 开关。
  小径画成窄路（半宽 0.78，深蓝底 + 亮冰芯），**只能碎冰者走**；普通怪仍然只认 lane。
  `swim_route_home` 给小径格 0.5 的权重，保证它一定从画出来的口子下水，路线和画面不会各走各的。
- `Enemy`：进水面段时砸冰（`fx_ice` 序列帧 + 双冲击环 + 原地留一个深色冰洞）、
  身体下沉 `SWIM_SINK=0.46`、水面上挂一圈会呼吸的波纹；上岸时溅水、身体复位；水里速度 ×0.78。
- 波次：`Waves.plan(wave, icebreak)` 从第 3 波起按 `clampi(wave-3, 1, 4)` 加入碎冰者，
  只在 `icebreaker` 为真的地图里生效；`preview` 同步，战前预告会列出它。首只下水时信息面板提示一次。

**调参踩的坑**

- 破冰小径的终点**必须停在最后一个岸上格**：写进水面会在冰面上画出一条悬空窄路，
  看着像第二条主路。水面那一段交给「砸冰」表现。
- 小径比路面窄，但尾巴要朝水面多伸 0.45 格（`_breach_ribbon` 里手动补一个点），
  否则小径和冰面之间留一条雪缝，还是「走到岸边就断了」。
- 小径格要同时从布防台和装饰里排除：塔摆上去挡的是碎冰者唯一的下水口。
- A* 的启发式只用曼哈顿距离，不用 `_dist`（那个距离场按 tower 阻挡算，会低估穿湖的捷径）。
- `Enemy._process` 里水面段判断放在移动**之前和 path_idx 自增之后**各调一次：
  只在循环开头调的话，上岸那一帧的水花会晚一整帧（约 2 个单位）才出现在岸上。

---

## 2026-11-20（深夜）融水与冰面分家 + 路面拐角去直角

**需求**：冰原那张图里「化了的那半边」和冰面糊在一起看不出区别；雪径拐角是生硬的 90° 直角，
参考图里是绕着地形走的顺滑土路。

**改动**（只动 `scripts/GameGrid.gd`，寻路/刷怪逻辑零改动）

- 融水不再借用河流的涟漪 shader：新增 `MELT_SHADER` + `_melt_mat()`，
  青蓝活水 + 会动的反光条（`UV * 2.2`、两层不同速率的 `sin` + `smoothstep` 泡沫点），
  和 `ICE_SHADER` 的「白裂纹死板平面」拉开语义差。
- 新增 `ROAD_SMOOTH := 3`：路面 / 车辙毛边 / 流动箭头三处 `pts` 构建后统一过
  `_smooth_centerline(pts, ROAD_SMOOTH)`（Catmull-Rom，函数原本只给河道用）。

**踩的坑**

- Catmull-Rom 曲线**穿过**每个格心，所以拐角只是「切线被抹圆」，路径本身没有离开格子链条，
  最大内切偏移约 0.2 格 —— 路面半宽 1.6 能盖住，不会在拐角外侧露白。
- 箭头必须和路面吃**同一份** `pts`（含同一份 `_road_ys` 高度）：只平滑路面不平滑箭头，
  箭头会在拐角处和路面错开半个身子；过桥时还会因为高度不一致陷进桥面。
- `_water_runs()` 是按格判定水面的，平滑后的点四舍五入仍落在原来的格子里，
  桥面抬升范围基本不变；但桥头两侧的安全余量依赖 `BRIDGE_SPAN_CELLS`，别再靠平滑去蹭桥。
- `_routes`（箭头专用）用了平滑点，敌人移动读的是 `lanes`，两者别搞混 —— 一旦让敌人吃平滑点，
  塔的索敌距离和「走到格心」的判定都会跟着变。

---

## 2026-11-20（晚）第二张地图重做成冰原「霜渊 · 永冻湖」

**需求**：第二张图不要灰烬荒原了，做成参考图那种冰洞窟：四周深蓝岩壁、地面雪白、
中央一大片发光的青色冻湖、两道雪径沿着湖岸绕到西侧。模型后续再补，先用程序化几何 + 配色顶上。

**改动**

- `MapDefs.gd`：`ashfall`（灰烬荒原）整条替换成 `frost`（霜渊 · 永冻湖）。
  id 也改了，旧的 `ashfall` 已不存在；`order` 仍是 1，`next_id()` 的顺延逻辑不用动。
- 新增三块「地图级皮肤」能力（都只改数据，不碰脚本调用方）：
  - `ground: "snow"`：草地瓦片换成一块 1×1 平面（`_collect_snow_tile()`），着色器按**世界坐标**
    算两层噪声 —— 588 块独立平面各自用 UV 会露出一格一格的重复纹理，必须用世界坐标才无缝。
  - `corner_tree: false`：四角不种树改岩石。冰洞里没有树，但 `_tile_for()` 原来写死四角是 `tile-tree`。
  - `palette`：`rock` / `road` / `road_edge` / `road_rut` / `road_shoulder` / `road_glow`。
    自动发光按「底色 × glow」算，裂谷默认 glow=0.4 正好还原原来的四个自发光值，旧图视觉零变化。
  - `env.ambient_energy`：环境光强度也交给地图（冰洞 0.5，比裂谷 0.65 暗一档）。
- 冻湖新增「逐格铺」模式（`GameGrid._build_ice_field()`）：
  - `river.enabled = false` 时不再走 Catmull-Rom 那条**等宽带子**，改读地形表里的 `I` 格，
    逐格铺一块冰面。带子的宽度是恒定的，只能画等宽的河；要挖湖湾、湖心岛就只能逐格铺。
  - UV 直接由世界坐标算（`_add_quad_uv`，8 世界单位 = 1 个 UV），所以冰面裂纹是连续一整片，
    不会每格重复一遍。
  - `ICE_SHADER`：青蓝底 + 两层交错的白色裂纹（`abs(sin(...))` 取窄带），unshaded。
  - 河流模式仍然保留：`river.width`（格宽）/ `river.rows = [y0, y1]`（只在几行生成）/
    `river.bank_color` 三个新参数，裂谷用默认值 → 42 格水、2 座桥，和之前完全一致。
- `props` 新增两种：`crystal`（复用 Kenney 大水晶模型，染冰蓝 + 冷光 + 一根小伴生晶）、
  `spike`（4 根锥体冰刺，形状用格子世界坐标做稳定伪随机）。
- 冰原的地形表：`I` 占 7~13 行（中间宽、两端收窄），`R` 围出洞壁，上下各留 3 行雪地给布防台；
  雪径走 `y=3` / `y=17`，贴湖左岸的竖段在 `x=4`（冰面从 `x=5` 起，路面不会被冰吃掉），
  两道在 `(4,10)` 汇流后撞水晶。26 个布防台。

**调参踩的坑**

- 第一版雪地用 `snow_a = 0.95` + 环境光 0.65 + 阳光 1.15，整张图**全白过曝**：路面、雪地、
  甚至连路肩都糊成一片，完全看不出敌线。改法不是去压灯光，而是把雪面 albedo 降到
  `0.74 / 0.47`（暗部压蓝），路面留纯白，路肩反而压成**深蓝**（0.20, 0.36, 0.60）——
  靠「深蓝描边 + 纯白路面」的明度差把雪径勾出来，这才是参考图里雪径能读出来的原因。
- 冰面太亮会盖过整个战场：`base_col 0.34` / `deep_col 0.06` 把明暗拉开，裂纹才看得见。

**实测**（无头 + 截图）

```
地图 rift（裂谷 · 守誓台）：2 条路线 / 19 个布防台   （视觉与改动前一致）
地图 frost（霜渊 · 永冻湖）：2 条路线 / 26 个布防台
路线连通性：(27,3) / (27,17) 各 33 格，终点都是 (2,10)；开第 1 波能正常刷怪
```

---

## 2026-11-20 多地图系统：灰烬荒原 + 地图切换器

**需求**：打完第 10 波后能前往一张新地图；开发过程中能自由切图。新地图先摆点占位物，模型后补。

**改动**

- 新增 `scripts/MapDefs.gd`：地图表 `MAPS`。一张地图 = 名字 / 地形字符表 / 路线拐点 / 河道参数 /
  占位道具 / 天际色 / 信息面板提示语。`order` 决定顺序，`next_id()` 据此顺延。
  - `pending_id`（static）负责「下一张进哪张图」—— `change_scene_to_file()` 不能传参，只能这么传。
  - 所有地图共用 `scenes/Main.tscn`，也共用 28×21 的网格尺寸（相机自适应 / 坐标换算 / 距离场都写死了这三个常量）。
- `GameGrid.gd`：删掉写死的 `DECOR_MAP`、`_make_lanes()` 拐点、`RIVER_*` 常量，改读 `map_def`。
  `river.enabled = false` 的地图不生成水面、桥（连节点都不建，不是隐藏）。
  - 新增 `_build_props()`：`pad` = 「待建区域」半透明青方砖 + 悬浮 `Label3D`；`obelisk` = 三层方石 +
    发光六棱锥 + `OmniLight3D`。占位道具格在 `_make_decor()` 里记成 `"P"`，自动挡掉布防台，
    避免塔和占位方块叠在一起（`_tile_for()` 不认 `"P"`，所以地面仍是草地瓦片）。
  - `_load_map()` 在 `_ready()` 最前面调用 —— `map_id` 必须由 `Main` 在 `add_child()` **之前**写入，
    否则 `_ready()` 已经按默认图把几何建完了。
- `Main.gd`：`@export map_id` + `MapDefs.resolve_id()` 归一化；`go_to_map(id, carry)` / `go_to_next_map()`；
  胜利用 `ui.show_end(true, MapDefs.next_id(map_id))`；信息面板文案改由地图数据提供。
  - 切场景前后把 `Engine.time_scale` / `get_tree().paused` 复位：2 倍速下切图，新场景会带着 2 倍速跑；
    暂停中切图会直接卡在新场景里（UI 都没了还没人解除暂停）。`_on_restart()` 也同样复位。
  - 新增命令行直进某张图（开发用）：`godot --path . -- --map=ashfall`。
- `GameState.gd`：`carry_gold` / `carry_lives`（`-1` = 不继承），`reset()` 消费一次后清空。
  只带金币 / 生命，塔与卡牌 buff 不继承 —— 新地图从零布防，避免第 11 波起直接无敌。
- `GameUI.gd`：结算面板加「前往『灰烬荒原』」按钮（`show_end(win, next_map_id)`，和「重新开始」并排，
  失败时隐藏且重新开始铺满整行）；结算面板从 520×300 放大到 700×400 容纳第三个按钮。
  右上角加「地图切换 F1」（slot 5，跳波测试面板因此下移一行）：列出所有地图、当前图标「当前 · 点击重载」、
  打开时暂停战场；`_popup_blocked()` 里也算一块面板，避免滚轮同时缩放地图。
  - `_on_restart()` 现在会把当前地图写回 `MapDefs.pending_id` —— 场景文件里不存地图 id，
    不写回的话在第二张图点「重新开始」会掉回裂谷。
  - HUD 第一行显示地图短名（`裂谷 · 波次 3 / 10`）。
- 新地图 `ashfall`「灰烬荒原」：无河（路面整条平铺）、两条对称古道（`y=3` / `y=17` → 在 `(6,10)` 汇流）、
  25 个布防台、4 个占位道具、暖褐色天色；地形表 21 行 × 28 列已校验。

**实测**（无头，两张图各跑一遍）

```
地图 rift（裂谷 · 守誓台）：2 条路线 / 19 个布防台   path=59 water=42
地图 ashfall（灰烬荒原）：2 条路线 / 25 个布防台   path=61 water=0 props=4
```

**坑**

- 新增的 `class_name` 脚本在没被编辑器扫描过之前，headless 直接跑会报
  `Parse Error: Identifier "MapDefs" not declared in the current scope`。
  先用 `--headless --editor --quit` 扫一遍（在 Godot 里打开项目也会自动做），会生成 `MapDefs.gd.uid`
  并写进 `.godot/global_script_class_cache.cfg`，之后再跑就正常了。
- `MapDefs.MAPS` 用 `static var` 而不是 `const`：表里有 `Vector2i` / `Color` 构造与嵌套数组，
  `static var` 初始化发生在运行时，不用跟常量表达式较劲。

**怎么再加一张图**

1. `MapDefs.MAPS` 里加一条，`order` 往后排（顺延跳转自动生效，不用改别的代码）；
2. 地形表 21 行 × 28 列（`R` 岩壁 / `T` 树丛 / `.` 草地，其它字符忽略）；
3. `lanes` 拐点横平竖直，末尾汇到 `(2,10)` 撞水晶；
4. 想先看效果，F1 切过去，或者 `--map=<id>` 直接进。

---

## 2026-11-18（深夜2）冰塔特效配色加深

**问题**：碎冰（`fx_ice`）和冰雾（`fx_frost_fog`）的素材都接近纯白，在浅灰路面 / 白色敌人身上
白对白，几乎看不出特效开了没有。

**改动**

- `scripts/Fx.gd`：`burst_seq()` 新增 `albedo_tint`（默认 `Color.WHITE`，不影响炮塔爆炸），
  乘到贴图本身而不是只加自发光 —— 素材偏白的特效才有办法压出颜色。
- `scripts/Tower.gd`：碎冰改用 `albedo_tint = Color(0.55, 0.86, 1.0)`，从白色块变成明显的冰蓝块；
  尺寸 1.8 → **3.4**、时长 0.30 → **0.45**，并额外叠一颗近白闪光（`Fx.flash`）当亮芯。
  位置从「敌人位置 + 0.45」改成「**+0.85 并沿视线往镜头推 0.55**」（`_cam_dir()`）。

**为什么之前「看不到」**（和泥潭那次同一类坑，但不是同一个原因）

- 不是被地图盖住：碎冰是**竖直 billboard**（挂在敌人胸口），和泥潭那种贴地 decal 完全不同；
  地面层（草地 0.8 / 路面 0.86 / 桥顶 0.94）只影响贴地物体。
- 真正的原因是这个素材**内容全挤在画布下半部**：顶部第 2~6 行是一颗几像素的小冰晶，
  第 20~38 行才是冰渣堆。挂在 `敌人 y + 0.45` 时，画布下沿落在 **0.79**（比路面 0.86 还低），
  上半部的冰晶又只有几像素 —— 能看见的只剩「脚下一小撮白点 + 头顶一个点」。
- 现在整张素材（0.45 高的画布 → 3.4 尺寸约 1.3 高）整体抬到 1.0~2.3 之间，
  且被推到敌人身体前面，不再被自身模型遮挡。
- 顺带把冰雾的离地高度 0.15 → **0.20**（世界 1.0），保证在拱桥顶（0.94）之上，
  避免和泥潭一样被路面吃掉。
- `scripts/FrostFog.gd`：新增 `FOG_COLOR = Color(0.34, 0.60, 0.98)`（比塔身光环深一档的蓝）；
  三层透明度 0.46/0.30/0.18 → **0.62/0.44/0.26**；自发光 0.22 → **0.08**
  （unshaded 下 emission 就是往上加亮度，加多了雾会重新发白）；圆盘边缘 alpha 曲线
  `[1.0, 0.88, 0.42, 0]` → `[1.0, 0.94, 0.66, 0]`，雾不再只浓在中间一小圈。
- `scripts/Tower.gd`：冰雾底色用 `FrostFog.FOG_COLOR` 掺 30% 变异色，而不是直接用偏白的变异 `tint`。

**想再浓/再淡就调这几个数**：`FrostFog.LAYERS` 的透明度列、`RING_ALPHA` 曲线、`FOG_COLOR`。

---

## 2026-11-18（深夜）变异「霜环」改成不攻击的冰雾光环塔

**动机**：霜环原来的定位是「减速 +14%，溅射范围 +1.0」，本质还是「冰塔加强版」——
和另外两条路线（碎冰打伤害、寒潮打射程）在同一条赛道上比数值。
改成一个**纯辅助光环**：放弃全部输出，把射程圈铺满冰雾，圈内敌人恒定减速 50%。
这样玩家要做的是「把路卡进雾里」而不是「再多一座 DPS 塔」，选择才有取向差异。

**改动**

| 位置 | 内容 |
| --- | --- |
| `scripts/FrostFog.gd`（新增） | 冰雾表现层：三层同心圆盘（主雾体 / 细节 / 高光丝）平铺在地面上，反向缓慢自转 + 呼吸；形状用**网格顶点 alpha**（`vertex_color_use_as_albedo`）烘成「中心浓、边缘淡」，贴图 UV 缩放到铺满整圈 |
| `textures/fx_frost_fog.png`（新增） | 冰雾贴图：从参考图裁出、抠掉棋盘格背景（亮度取 alpha + 反预乘），按 alpha 重心裁成 256×256 正方形、雾团居中、四周透明 |
| `data/TowerData.gd` | 霜环：`mods` 改为 `{"dmg_mul": 0.0, "slow_set": 0.50}` + 顶层 `"aura": true`；`desc` 重写。`slow_set` 是新增的 mods 字段（把减速定死，不叠基础塔的 0.22） |
| `scripts/Tower.gd` | 新增 `is_aura()` / `_update_aura()` / `_rebuild_fog()`：`_process` 里光环塔走最前面那条分支（既不射线也不打子弹）；每次重建塔身按当前 `range_v` 重铺冰雾；被压制时雾熄灭；`info_text()` 对光环塔显示「射程内减速 50% · 不造成伤害」 |
| `scripts/TextureLib.gd` | 槽位表加入 `fx_frost_fog` |
| `README.md` | 变异章节补「霜环 = 光环塔」，`mods` 字段表补 `slow_set` / `aura` |

**设计要点**

- **真的没有伤害**：`dmg_mul: 0.0` 让 `damage` 归零，且 `_update_aura()` 只调 `apply_slow()`，
  不碰 `take_damage()`，也不走 `Bullet.apply_on_hit_status()`（毒 / 流血 / 破甲属于「弹药词条」，
  不打伤害的塔不该触发）。射线节点会被 `_beam.stop()` 彻底关掉，不会留一条残线。
- **为什么雾是圆盘 + 顶点 alpha**：一张方片贴图铺开会把四个角捅到射程圈外；要在
  `StandardMaterial3D` 里做径向遮罩只能上自定义 shader。这里把同心环的 alpha 直接烘进网格
  （1.0 → 0.88 → 0.42 → 0），配合 UV 缩放把贴图拉到满圈，就得到「整圈是雾、边缘自然淡出」，
  既不写出圈也不出现硬切边，还省了一个 shader。
- **半径跟着射程走**：雾节点整体 `scale = range_v`，并在 `_build_body()` 里重建，
  所以升级、寒潮（射程 +25%）、卡牌射程加成之后雾圈和射程圈仍然严丝合缝。
- **压制联动**：被大首领脉冲压制时冰雾 `visible = false`，玩家能直接看出这座塔暂时失效。
- **成本**：每座霜环塔常驻 3 个 MeshInstance3D + 1 份共享网格，减速每 0.2 秒刷一次，
  比让它每 0.95 秒生成一颗子弹更省。

**怎么自测**

1. 冰塔升到 Lv.3 → 选「霜环」：塔身停止射击，射程圈内立刻铺满淡蓝冰雾（雾会缓慢翻涌）。
2. 敌人走进雾圈：立刻进入减速状态（身上变蓝、移动明显变慢），并且**不掉血**、不出现伤害数字。
3. 给塔喂射程（寒潮 / 射程卡）后升级：雾圈和射程圈应同步变大，不会出现「雾比圈小」。
4. 卖塔 / 重开：雾节点随塔一起销毁，不留残影。

---

## 2026-11-18（晚）冰塔改为「持续冰冻射线」

**动机**：冰塔原来是「射一发冰弹 → 命中一次 → 结算一次伤害」，和箭塔 / 炮塔是同一套手感，
只在附带减速上有所区别。参考 Kingdom Rush 里工程师 / 冰系塔的攻击表现（那道扭动的青白能量束，
末端在敌人身上炸开），把冰塔改成**锁定敌人一直照射**的射线塔：冻住谁、冻了多久，一眼就看得到。

**改动**

| 位置 | 内容 |
| --- | --- |
| `scripts/IceBeam.gd`（新增） | 射线表现层：`ImmediateMesh` 画两条正对镜头的三角带（外圈青蓝光晕 + 内圈近白核心，ADD 叠加），路径上叠正弦扰动；命中点 / 塔口各挂一团程序化径向光斑（`GradientTexture2D` 径向渐变，无需外部贴图）。起手 0.15 秒渐亮，不闪 |
| `scripts/Tower.gd` | 新增 `is_beam()` / `shot_interval()` / `_update_beam()` / `_beam_apply()` / `_in_range()` / `_sync_beam_look()`；`_process` 里射线塔走独立分支（不生成 `Bullet`，`_beam_tick` 等价于原来的 `cooldown`），暂停 / 被首领压制时自动断线；`_build_base()` 挂 `IceBeam`，`_build_body()` 按等级 / 变异同步粗细与颜色 |
| `scripts/Bullet.gd` | 把「减速 + 毒 / 流血 / 破甲 / 易伤」抽成 `static apply_on_hit_status()`，子弹和射线共用一份实现 |
| `scripts/Fx.gd` | `burst_seq()` 增加可选 `tint` 参数：炮塔爆炸仍是暖橙，碎冰走冷蓝，不会被自发光染成橙色 |
| `textures/fx_ice_0.png` / `fx_ice_1.png`（新增） | 射线命中时的碎冰序列帧：从参考图 `go_towers_engineer_kr1-1.png` 裁出两组，抠掉棋盘格背景（按亮度取 alpha + 反预乘），58×40 带透明通道，共 2 帧 |
| `scripts/Tower.gd` `_beam_apply()` | 每次结算伤害时在主目标身上放一团碎冰（`Fx.burst_seq("fx_ice", …)`）；没放贴图就回退成冰蓝闪光 + 冲击环 |
| `scripts/TextureLib.gd` | 槽位表加入 `fx_ice_0` / `fx_ice_1`，开局「还缺哪些图」的报告里能看到 |
| `data/TowerData.gd` | 冰塔加 `"beam": true`，`desc` 改写（伤害与射速的数值一个都没动） |
| `README.md` | 塔数值基线、减速说明补上「冰塔是射线塔」的口径 |

**设计要点**

- **只换表现，不换数值**：伤害节奏还是原来的「每 `1/攻速` 打一发满额 `damage`」。
  最初试过摊成「每秒伤害 = `dmg × rate`」的连续掉血，但手感和面板都对不上（射速这一栏会失去意义），
  所以最终保留原攻速与原单发伤害，只是**省掉了子弹飞行的那 0.3 秒**：锁上就打，射线一直连着。
- **`_beam_tick` 就是 `cooldown`**：累加到 `shot_interval()` 就打出一发，然后用减法扣掉间隔
  （不是清零），掉帧时长期射速不会漂。
- **溅射 / 暴击 / 附带状态全走原规则**：主目标吃满、圈内其他敌人吃 `SPLASH_DMG_COEF` 衰减；
  暴击每次独立 roll；减速与毒 / 流血 / 破甲 / 易伤由 `Bullet.apply_on_hit_status()` 统一处理。
- **换目标**：目标死亡（含 `hp <= 0`）/ 走出射程 / 隐身时自动重挑（口径与 `_find_target` 相同，
  所以「目标优先级 Q」对射线塔同样有效），重挑节流仍是 `AIM_REFRESH`。
- **命中特效只在主目标身上**：溅射圈里的其他人不额外放碎冰，否则一次开火能同时炸出 5 团冰花，
  比伤害数字还乱。特效时长 0.3 秒、按 `1/攻速`（约 0.95 秒）的节奏重复，看起来就是「射线一直
  在敌人身上结霜」。
- **参考图是棋盘格预览图**：直接当贴图用会把深灰格子也带进来，所以先按亮度取 alpha，再用
  反预乘把背景色从半透明边缘里减掉（否则边缘会带一圈灰边）。
- **不新增节点**：射线是一个 `ImmediateMesh` + 两个 billboard 光斑，每帧重画顶点；
  每座冰塔常驻 3 个节点，比「每次开火生成一颗子弹」更省。

**怎么自测**

1. 第 3 波后建一座冰塔，敌人进入射程：塔顶冰晶到敌人之间会出现一条扭动的青白射线，
   命中点有一团脉动的冰爆光斑；伤害数字与掉血节奏应和改造前一致（Lv.1 约每 0.95 秒跳一次 9）。
2. 每次结算伤害时，主目标身上会炸开一小团碎冰（`fx_ice` 两帧，0.3 秒淡出），
   和射线一起看就是「冰束在敌人身上不断结霜」。
3. 敌人走出射程 / 被打死：射线立刻断开并自动挂到下一个目标。
4. 敌人身上应持续保持冰蓝色（每次命中都在刷新减速）；喷火塔打它时仍然吃「冰火两重天」加成。
5. 满级选变异：射线的光晕颜色会变成变异色（霜环淡蓝 / 碎冰亮白 / 寒潮深蓝），Lv.3 也更粗。

---

## 2026-11-18（下午）变异「双管齐射」的专属炮塔模型

**动机**：三条炮塔变异里，攻城巨炮有 9 帧爆炸、震地雷有泥潭，唯独「双管齐射」满级后还是单根粗炮管
——玩家只能靠脚下光环的颜色分辨自己选了哪条路，模型层面没有任何「变成弹幕塔」的信息。

**改动**

| 位置 | 内容 |
| --- | --- |
| `tools/gen_tower_models.py` | `build_cannon(level, twin=False)` 增加双管分支，配套 `twin_barrels()`；`main()` 额外产出 `tower_cannon_l3_twin.glb`（第 22 个塔模型） |
| `scripts/Tower.gd` | 新增 `_custom_model_path()` / `mutation_short()`：先找 `tower_<kind>_l<等级>_<变异短名>.glb`，找不到回退普通模型 |
| `tools/gen_preview_scene.py` | `_TowerPreview.tscn` 的模型列表加入 `tower_cannon_l3_twin`，方便和单管版并排比对 |

**设计要点**

- 双管是「一体」的：两根细管嵌在同一个木炮座上，中间一根铁轴套、后面一个共用后座，
  再挂一个弹药箱；换弹时两管同时后坐，不会出现两根管子各自摇摆的割裂感。
- 管径 `r × 0.58`、管长 `ln × 0.80`，保留原来那套「两道铁箍 + 铜制喇叭口 + 内壁黑洞」的细节，
  只是缩小并排成一对 —— 远看仍是同一族造型。
- 模型里依旧只有 `Body` + `Turret` 两个节点，`Turret` 包住整个双管组件，
  所以 `Tower` 的转向逻辑一行都不用改：转的是炮座，两管天然同向。

**命名约定（以后加别的变异模型照这个来）**

```
models/towers/tower_<kind>_l<1..3>.glb          普通塔
models/towers/tower_<kind>_l<3>_<变异短名>.glb   变异专属（短名 = 变异 id 的最后一段）
```

`cannon_twin` → `tower_cannon_l3_twin.glb`；同理 `cannon_heavy` 想要专属模型就是
`tower_cannon_l3_heavy.glb`，`cannon_quake` → `tower_cannon_l3_quake.glb`。删掉文件即回退。

**怎么自测**

1. 跑一次 `python tools/gen_tower_models.py`，日志最后应出现 `tower_cannon_l3_twin.glb ... 双管炮塔 3`。
2. 切回 Godot 编辑器让它导入新 GLB（或命令行 `--import`），`models/towers/` 下会多一个 `.import`。
3. 满级炮塔选「双管齐射」：塔顶应变成一对细炮管（带弹药箱），攻击时两管一起转向目标；
   未变异的满级炮塔仍是单根粗管。

---

## 2026-11-18 炮塔特效分级 · 攻城巨炮序列帧 · 震地雷泥潭

### 1. 炮塔命中特效按等级分级

**动机**：一级炮塔的爆炸太小、看不清落点，满级炮塔打出来的和一级一模一样，没有成长感。

**改动**

| 等级 | 贴图槽位 | 说明 |
| --- | --- | --- |
| Lv.1 | `fx_explosion` | 原来的「烟 + 火花」小爆炸 |
| Lv.2 / Lv.3 | `fx_explosion_l2` | 新素材，碎石 + 浓烟，更炸 |

- `Bullet` 新增 `src_level`，`configure()` 末尾多了 `lvl` 参数；`Tower._shoot()` 把 `level` 传进来。
- 判定只有一个：`src_level >= 2`，所以**三级炮塔天然沿用了二级的特效**，不需要再单独写分支。
- 尺寸公式（`Bullet._spawn_flash`）：

```gdscript
var sz: float = 2.0 + splash * 0.55 + (0.6 if is_crit else 0.0)
```

  基础 2.0 + 溅射半径系数 0.55，暴击再 +0.6，播放时长 0.40s。
  （原来是 `1.25 + splash * 0.35`、0.34s —— 太小看不清落点，本轮整体放大了一档。）

- 回退链：`fx_explosion_l2` 缺图 → `fx_explosion` → 纯色光球。所以素材没凑齐也能跑。

**素材来源**：`extracted/textures/_assets/kr6-desktop/images/ipad/go_towers_catapult-1.png`（1228×1228 精灵图集）。
`fx_explosion_l2.png` 从 `(488, 470) - (596, 550)` 裁出，108×80。

---

### 2. 变异「攻城巨炮」改成 9 帧序列特效

**动机**：攻城巨炮（`cannon_heavy`）是「一炮清空半条路」的重击，单张图放大淡出撑不住这个份量。

**改动**

- 新增通用 API `Fx.burst_seq(parent, pos, prefix, count, size, duration, fade)`：
  一张 billboard 方片，按时间逐帧换 `albedo_texture`，整体放大到 1.25 倍，末尾淡出。
  **帧图必须同尺寸同画布**，否则切帧时会抖。

```gdscript
	# 逐帧切贴图（并行分支 + 延迟），播完再淡出，避免"啪"地消失
	var step := duration / float(frames.size())
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.25, 1.25, 1.25), duration)
	for i in frames.size():
		tw.tween_callback(_set_tex.bind(mat, frames[i])).set_delay(step * float(i))
	tw.tween_property(mat, "albedo_color:a", 0.0, fade).set_delay(maxf(duration - fade, 0.0))
	tw.chain().tween_callback(mi.queue_free)
```

- `Bullet._spawn_flash()` 里判断 `src_mutation == "cannon_heavy"`，用序列帧代替单图：

```gdscript
		if src_mutation == "cannon_heavy":
			# 攻城巨炮是「一炮清场」的重击，爆炸再放大 1.9 倍才压得住
			if Fx.burst_seq(get_parent(), pos, "fx_siege", 9, sz * 1.9, 0.62):
				return
```

  `1.9` 是调了两轮的尺寸系数（1.1 → 1.5 → 1.9）。攻城巨炮 splash = 1.6 + 1.2 = 2.8，
  实际炸开宽度约 3.7 世界单位（接近 2 格），暴击约 4.3。想再大就继续抬这个系数，
  超过 2.5 会盖住路面、看不清怪物走位。
- `Bullet` 新增 `src_mutation`；`Tower._shoot()` 把 `mutation` 一起传进 `configure()`。

**素材**：同样是 `go_towers_catapult-1.png` 图集里 x≈270 那一列的连续 7 帧（石块 → 点燃 → 爆炸），
外加第二张预览图对应的 2 帧（落石阶段，位于 x≈148 / x≈540）。统一到 **128×112** 画布、按包围盒居中，
导出 `textures/fx_siege_0.png … fx_siege_8.png`。

| 帧 | 图集裁切 `(x, y, w, h)` | 内容 |
| --- | --- | --- |
| `fx_siege_0` | `(148, 1133, 121, 91)` | 暗色石块堆 + 烟 |
| `fx_siege_1` | `(540, 246, 120, 90)` | 石块堆（更多） |
| `fx_siege_2` | `(271, 244, 116, 101)` | 碎石飞起 |
| `fx_siege_3` | `(270, 353, 110, 95)` | 石堆成形、尖石立起 |
| `fx_siege_4` | `(271, 454, 107, 76)` | 石堆冒烟 |
| `fx_siege_5` | `(270, 534, 106, 98)` | 火球爆开 |
| `fx_siege_6` | `(270, 638, 106, 98)` | 火球 + 石块飞散 |
| `fx_siege_7` | `(271, 742, 103, 87)` | 大火球 + 弧光 |
| `fx_siege_8` | `(271, 835, 103, 84)` | 白光最大爆炸 |

---

### 3. 变异「震地雷」：从「命中减速」改成「炸出泥潭」

**旧行为**：`mods = { "splash_add": 1.8, "slow_add": 0.16 }` —— 命中谁就给谁挂 16% 减速，
和冰塔的减速走同一个字段，谁强听谁的，控制感和「地面变泥沼」的设定完全脱节。

**新行为**：

- `TowerData.MUTATIONS` 的 `cannon_quake` 只保留 `splash_add: 1.8`，描述改成
  「溅射范围 +1.8，命中处炸出泥潭 / 踏入泥潭的敌人减速 16%（持续 1.5 秒）」。
- 命中点生成一个 `MudPit`（新脚本 `scripts/MudPit.gd`），区域内的敌人才被减速。

**新常量（`data/TowerData.gd`）**

```gdscript
const MUD_RADIUS := 1.7              # 泥潭半径（世界单位，1 格 = 2.0）
const MUD_TIME := 1.5                # 泥潭存在时间（秒），到点自行干涸
const MUD_SLOW := 0.16               # 泥潭内的减速比例
```

**`MudPit.gd` 实现要点**

| 点 | 做法 |
| --- | --- |
| 形状 | `QuadMesh` 绕 X 轴转 -90° 平铺地面（不是 billboard），宽 = 2×半径，深按贴图宽高比压缩 |
| 序列帧 | `fx_mud_0…6` 共 7 帧，**在 `life` 秒内正好走完一遍，不循环**（`step = life / 帧数`），最后一帧停住淡出 |
| 生命期 | 1.5s，最后 0.3s 把 `albedo_color.a` 淡到 0 再 `queue_free` |
| 减速扫描 | 每 0.1s 遍历 `enemies` 组，**只算水平距离**（x/z），半径内调用 `apply_extra_slow(0.16, 0.3)`；落地当帧额外扫一次 |
| 离开泥潭 | 施加时只给 0.3s，走出后自然恢复，不会一出圈就瞬间复原 |
| 缺图回退 | 整组 `fx_mud_*` 缺失时退化成一个半透明泥色圆盘（`CylinderMesh`） |
| 数量 | 炮塔攻速不高（震地雷 0.48/s 左右），同一时刻场上通常只有 1~2 个，未做上限 |

**踩过的坑（重要）**

泥潭第一版高度是用「命中点 − 0.7 + 0.05」反推的，结果**大部分时候看不见**。
`GameGrid.gd` 里地面是分层的：

```gdscript
const SURFACE_Y := 0.8        # 草地顶面（塔 / 敌人 / 路面都从这层起）
const ROAD_Y := 0.06          # 路面相对 SURFACE_Y → 路面顶面 0.86
const BRIDGE_CROWN := 0.08    # 桥上路面再拱到 0.94
```

敌人恒在 `SURFACE_Y = 0.8` 上走，反推出来的泥潭落在 `0.85`，**比路面低 1cm，被埋进地下**；
偶尔命中点在路肩 / 草地上时才露出来 —— 表现就是「有时候没生成」。

现在统一写死地形高度，不再从命中点反推：

```gdscript
	mud.setup(Vector3(pos.x, GameGrid.SURFACE_Y + 0.16, pos.z))
```

比普通路面高 0.10、比桥拱顶高 0.02，和路面流动箭头（`GameGrid.FLOW_Y = 0.14`）同一量级。
**以后往地面贴任何东西，都用 `GameGrid.SURFACE_Y + 偏移`，不要用敌人坐标反推。**

**素材**：`go_towers_catapult-1.png` 图集 x≈137–156 那一列的前 7 帧（平静泥面 → 泥浆翻腾）。
统一到 **128×96** 画布、**底部对齐 + 水平居中**（泥坑贴地，飞溅向上长），导出 `textures/fx_mud_0.png … fx_mud_6.png`。

| 帧 | 图集裁切 `(x, y, w, h)` |
| --- | --- |
| `fx_mud_0` | `(139, 7, 124, 71)` |
| `fx_mud_1` | `(137, 88, 126, 71)` |
| `fx_mud_2` | `(137, 167, 126, 71)` |
| `fx_mud_3` | `(151, 244, 101, 79)` |
| `fx_mud_4` | `(145, 333, 111, 79)` |
| `fx_mud_5` | `(145, 431, 113, 65)` |
| `fx_mud_6` | `(156, 504, 89, 75)` |

---

### 4. 减速改成「两层乘区」（Enemy）

**动机**：泥潭的 16% 必须是**额外**减速。原来 `apply_slow()` 是「取更强」：

```gdscript
slow_factor = maxf(minf(slow_factor, 1.0 - factor), 0.25)
```

冰塔 -22% 在场时，泥潭的 -16% 直接被吞掉，等于白做。

**新结构**

| 字段 | 来源 | 叠加方式 |
| --- | --- | --- |
| `slow_factor` + `slow_timer` | 冰塔等塔类减速 | 同一层内**取最强**（不叠加），受首领 `slow_cap` 限制 |
| `slow_extra` + `_slow_extra_timer` | 泥潭这类**地形减速** | 与上面**乘算**，独立计时 |

速度计算两处（地面行走 + 飞行怪）都改成：

```gdscript
var step := base_speed * slow_factor * slow_extra * (1.0 + _haste) * delta
```

新增方法：

```gdscript
## 地形减速（震地雷的泥潭）：**乘算**叠在冰塔减速之上，互不覆盖。
## 例：冰塔 -22%（slow_factor 0.78）+ 泥潭 -16%（slow_extra 0.84）→ 实际 0.655 倍速。
## 走的是独立乘区，所以不会被 apply_slow 的「取更强」逻辑吞掉。
func apply_extra_slow(factor: float, time: float) -> void:
	if _dying:
		return
	var f := clampf(factor, 0.0, 0.9)
	slow_extra = minf(slow_extra, 1.0 - f)
	_slow_extra_timer = maxf(_slow_extra_timer, time)
```

数值对照：

| 场景 | 实际速度倍率 |
| --- | --- |
| 只有泥潭 -16% | 0.84 |
| 只有冰塔 -22% | 0.78 |
| 冰塔 -22% + 泥潭 -16% | 0.78 × 0.84 = 0.655 |

**要注意的联动**：`is_chilled()` 只看 `slow_timer`（冰塔那层），所以**踩泥潭的敌人不算「被冻住」**，
不会被喷火塔误判成冰冻目标去触发「融化」加成。以后再加别的控制效果，沿用这个原则：
新效果单独开乘区 / 单独判定，别塞进 `slow_factor`。

**多个泥潭重叠**：`minf` 取最强的一层，不会叠成 0.84 × 0.84。想让泥潭互相叠加就把这行改成乘法。

---

### 5. 火电「超载」爆炸特效升级

`Bullet._shock_blast()` 原来只有纯色光球 + 圆环，和放大后的炮塔爆炸明显不在一个量级。

- 复用爆炸贴图 `Fx.burst(..., "fx_explosion", radius * 1.6 + (0.5 if is_crit else 0.0), 0.42)`
  （`SHOCK_BLAST_RADIUS = 2.2` → 约 3.5 单位宽）。
- 光球 / 圆环时长从 0.18 / 0.28 提到 0.22 / 0.34，与炮塔命中的 0.40 同一节奏。
- 伤害结算方式没动：仍然直接 `take_damage`，**不生成子弹**，避免连锁引爆无限递归。

---

### 6. 本次涉及的贴图槽位（`TextureLib.SLOTS`）

| 槽位 | 文件 | 用在哪 | 画布 |
| --- | --- | --- | --- |
| `fx_explosion` | `textures/fx_explosion.png` | 炮塔 Lv.1 命中 | 128×64（建议） |
| `fx_explosion_l2` | `textures/fx_explosion_l2.png` | 炮塔 Lv.2 / Lv.3 命中 | 128×96（建议） |
| `fx_siege_0…8` | `textures/fx_siege_0…8.png` | 攻城巨炮命中（9 帧序列） | 128×112，9 张同尺寸 |
| `fx_mud_0…6` | `textures/fx_mud_0…6.png` | 震地雷泥潭（7 帧序列） | 128×96，7 张同尺寸 |

漏放的槽位会在启动时的 `[TextureLib] 还缺 N 个槽位` 日志里列出来。
新增/替换图片后要**切回 Godot 编辑器**（或命令行 `--import`）让它导入一次。

---

### 7. 改完怎么自测

1. 起一局，建一座炮塔升到 Lv.2：命中爆炸应该是新图（碎石 + 浓烟）；Lv.1 仍是旧图。
2. 满级后选「攻城巨炮」：命中要放 9 帧序列，炸开约 2 格宽，`0.62s` 播完。
3. 满级后选「震地雷」：命中点必须**稳定**出现泥潭（重点看路面正中，别再被埋），
   1.5 秒内 7 帧走完一遍再淡出。
4. 同一只怪先被冰塔减速、再踩泥潭：速度应为「两个减速相乘」，肉眼比只有冰塔时更慢。
5. 踩泥潭的敌人被喷火塔打：**不应**出现白蓝色的「融化」蒸汽特效（泥潭 ≠ 冻住）。

---

### 8. 后续可以接着做

- 泥潭给敌人加「减速中」的脚下小提示（现在只靠泥潭本身，混战时不够醒目）。
- 泥潭与「火墙（flame_wall）」之类的组合：湿泥 + 火 → 蒸发/减伤，做成第三条元素反应线。
- 攻城巨炮的爆炸序列可以补一个「镜头轻微抖动」（`Main` 层，注意别和暂停逻辑打架）。
- 所有序列帧目前是多个独立 PNG；如果帧数继续变多，可以换成单张横向图集 + `AtlasTexture`
  （`Fx.burst_seq` 内部按区域切），减少 draw call 与文件数。
- 素材裁剪脚本没有入库。复现方式：`PIL` 按上表的 `(x, y, w, h)` 从图集裁出，
  `fx_siege_*` 居中贴到 128×112 透明画布、`fx_mud_*` 底部对齐贴到 128×96，直接另存 PNG 即可。
