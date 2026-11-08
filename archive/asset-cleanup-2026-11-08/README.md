# 素材清理备份（2026-11-08 17:13:32）

- `backup-external-2026-11-08.zip`：本次移出的全部文件（保持了 assets/ 内相对路径）+ `MOVE-MANIFEST.json`（移动清单与受保护文件清单）。
- `external-discarded/`：按原相对路径存放被移出的外部素材（2186 个文件）。
- 恢复：把 `external-discarded/assets/...` 拷回项目根即可。

清理依据：`review/marks-export.json`（素材审查标记导出）中外部素材包标为「弃用」的文件；
代码/工具仍引用的 146 个文件已保留在 `assets/external/`（清单见 MOVE-MANIFEST.json 的 protected）。
