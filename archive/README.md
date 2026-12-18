# 完整工作区还原 · 2026-12-18

[魔法布阵归档 Release](https://github.com/dubu-hub/magic-formation/releases/tag/archive-20261218) 中的 18 个原始 ZIP / MP4 可按需单独下载。若要完整恢复 34,677 个原始文件，请下载全部数据附件。**不要只下载 GitHub 自动生成的 Source code。**

## 下载全部附件

已使用 GitHub CLI 登录并对私有仓库有访问权限时，执行：

```powershell
gh release download archive-20261218 --repo dubu-hub/magic-formation --dir magic-archive --skip-existing
```

中断后可以重复执行。也可以从网页把所有附件保存到同一目录，保留原文件名。下载约 3.1 GiB，还原后约 10.14 GiB；请预留至少 15 GiB 可用空间。建议使用较短的路径，例如 `D:\magic-archive`。

## 离线还原

使用 Python 3.10 或更高版本，仅依赖标准库。在 Windows 上可双击下载目录内的 `restore-windows.cmd`。也可以运行：

```powershell
cd magic-archive
python -X utf8 restore.py --output ../magic-workspace
```

- `--output` 必须指向**尚不存在**的新目录。省略时会在下载目录旁新建 `魔法布阵-还原-20261218`，不会覆盖已有工程。
- 只检查下载是否完整：`python -X utf8 restore.py --verify-only`。若某个文件损坏，只需重新下载列出的文件。
- 也可使用主分支的工具：`python -X utf8 archive/restore.py --source 下载目录 --output 新目录`。
- 还原不会联网或启动游戏。程序先检查所有数据附件的 SHA-256，再还原文件并逐个重新计算 SHA-256。最后重建 917 个工程内部 pnpm 目录链接，Windows 使用目录联接，其他系统使用相对软链接。建议在 Windows NTFS 磁盘上还原。

## 附件构成

- **18 个独立原件**：原始工程包、Windows、B 站 Toy、Canvas2D、美术包、宣传片、实机录屏与封面包。下载文件使用英文短名，还原时恢复原中文名和目录。
- **74 个补充数据附件**：`01`–`05` 是工程、原画、校样、截图和 QA，`06`–`11` 是剪辑、录制、配乐、原片和逐帧图像，`12`–`13` 是制作依赖。相同内容只存一份，工具按清单复制到每个原始位置。`.tar.xz.001` 等是连续分卷，不要逐卷解压。
- **还原工具**：`snapshot.json.xz` 是压缩的逐文件清单，包含文件名、大小、修改时间、SHA-256、空目录和相对链接关系；`restore.py` 执行校验与还原。`SHA256SUMS.txt` 另列附件校验值，不包含自身。

所有路径对应归档前的工作区；新建的仓库元数据和还原工具不嵌套进原工作区。与项目目录无关的外部软件、模型和服务不在归档内。
