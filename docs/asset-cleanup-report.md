# 素材清理报告（2026-11-08）

依据：`review/marks-export.json`（素材审查小程序同步的 4,595 条标记，其中「弃用」3,202 条）。
先备份，再删除；删除的文件都在备份 zip 里，可按原相对路径恢复。

## 1. 已经从 assets/ 移除（合计 2,511 张）

| 类别 | 数量 | 去向 |
| --- | --- | --- |
| 外部素材包（弃用且未被代码/工具引用） | 2,186 | `archive/asset-cleanup-2026-11-08/external-discarded/` |
| 重绘版弃用图（`assets/redrawn/**`，含被 redrawn 映射引用的） | 319 | 已删除，映射表同步剪枝（243→71 条） |
| 游戏内弃用且完全没被引用的图 | 6 | 已删除 |
| **合计从 `assets/` 移出** | **2,511** | |

备份：
- `archive/asset-cleanup-2026-11-08/backup-external-2026-11-08.zip`（16.1MB，含 MOVE-MANIFEST）
- `archive/asset-cleanup-2026-11-08/backup-discarded-2026-11-08.zip`（41.7MB，含 DELETED-MANIFEST + 剪枝前的 redrawn_texture_catalog.gd）
- 恢复：把 `external-discarded/assets/...` 拷回项目根；或解压 backup zip / 用 DELETED-MANIFEST 还原。

重绘版说明：删掉后 `redrawn_texture_catalog.gd` 只剩 71 条仍有文件的映射；没有映射的帧自动回落到项目内原始图（`DensityTextures` 有 fallback）。
`tests/redrawn_character_test.gd` 已从"必须每帧有 4× 重绘"改为"使用 canonical 本地原始图"。

## 2. 暂时不能删的弃用图（553 张，删了游戏会坏）

| 分组 | 数量 | 为什么现在不能删 | 计划 |
| --- | --- | --- | --- |
| 4 套旧玩家角色（fantasy/ember/gothic/cemetery） | 221 | `player_ember_knight` 是当前默认角色；另外三套还被皮肤/存档测试引用 | 本地角色 v0.2 通过 → 切到 `player_ember_local` → 一起删除 |
| gear_shield_executioner | 70 | 齿盾卫 / 刽子手 Boss 在用 | 本地重画该敌人后删 |
| scrapper_hell_hound | 28 | 碎铁犬在用 | 同上 |
| spitter_hell_beast | 18 | 喷吐者在用 | 同上 |
| flying_demon / flying_demon_px | 34 | 飞行敌人 / 变体在用 | 本地重画后删 |
| env/props（47）+ env/normalized（17）+ env/backdrop（7）+ env/kit（7） | 78 | 被关卡 catalog / 场景代码引用 | 本地结构/道具模块替换后删 |
| kenney_clean（14）+ env 单图（约 8） | 22 | 测试/场景引用 | 本地替换后删 |

外部素材包还剩 **667 个文件**（146 个是代码/工具仍在引用的，其余是 rework/fx/reference 标记或非图片文件）；等上表本地替换完成后可把 `assets/external/` 整个清空。

## 3. 验证

- `redrawn_character_test` 4/4、`redrawn_art_test` 1/1、`asset_integrity_test` 2/2、
  `player_skin_test` 7/7、`original_executioner_art_test` 3/3、`density_textures_test` 6/6 全绿；
- 素材审查小程序已按新 tree 重新生成（2,246 张 / 970 系列）。

## 4. 下一步

1. 本地角色 v0.2（比例/动作/披风/靴子）→ 替换默认角色 → 删 221 张旧玩家图；
2. `tools/gen_local_enemies.py`：本地画齿盾卫/碎铁犬/喷吐者/飞行敌人 → 删 150 张；
3. 环境模块第二批/第三批（机械/废墟/植被）→ 删 78+22 张、清空外部引用；
4. 全部完成后 `assets/external/` 归零，不再有任何网络素材依赖。
