# 更新记录

## 2026-12-29：外部复检修复

修复了复检发现的问题（不改代码结构与安全边界）：

- **SKILL.md 不再让模型手拼 JSON/URL**：新增 `node serve.mjs new "<原话>"` 与 `node serve.mjs <项目> --ask "<原话>"` 子命令，引号、反斜杠、换行和 URL 编码都由 Node 处理。
- **没有 claude 时不再留下永远转圈的项目**：`/api/new` 先检查 claude 是否存在，找不到返回 `503 no_cli` 和中文提示；首页收到 `no_cli` 时直接显示这句提示。
- **修 `node serve.mjs <项目>` 崩溃**：命令分发移到文件末尾，避免在 `REGISTRY` 初始化前调用 `projectDir()` 触发 `ReferenceError`。
- **README 整理**：修复损坏的代码围栏；把原先 1300 字的书籍预处理条目精简为短条目，细节移到 [`docs/books.md`](docs/books.md)；重写提问辅助说明、删掉空条目和自我否定的来源说明；Mac 安装命令改为本仓库地址。
- **install.sh**：仓库地址改为 `adsqzz/Vibe-Learning`（可用 `VIBE_LEARNING_REPO` 覆盖），避免在 Mac 上装成上游版本。
- **AGENTS.md**：补齐 `install.ps1`、`pdfprep.mjs`、`windows/*` 和 Windows 下的命令说明。

验证：全部 `.mjs` 通过 `node --check`，`bash -n install.sh` 通过；无 claude 时 API 返回 503 且首页显示提示；安全边界抽测（错误 Content-Type 415、无 Origin 403、vendor 路径穿越 404）正常；CLI `new`（原话含引号/`&`/`#`/`+`）、`--ask`、不存在项目、缺参数、`stop` 均符合预期；`check.mjs` 四窗口回归通过。

## 2026-12-28：书籍预处理与按计划分配

- 新增 `pdfprep.mjs`：PDF / EPUB 分章抽取、扫描版 OCR（`ocrmypdf` 或 `pdftoppm` + Tesseract 或换 OCR 版 PDF）、逐章摘要与 `ground_check`、预处理阶段「可略」标签、全局书籍库（`<学习资料目录>/books/<bookId>/`）与跨电脑内容指纹匹配。
- 首页「书籍预处理」入口：不建项目也能预处理、导出（默认到学习资料目录的 `书籍导出/`，可指定任意文件夹，含原书副本）。
- 学习目标与按计划分配：每本书一张卡、可加到多个阶段、章节弹窗勾选（跨阶段已选灰显）、全选/选择重点、按阶段按需摘要、阶段进度显示、已完成阶段加章节自动重开、清理已学完的书（取消引用或移到 `_已删除书籍/` 可恢复）。
- Windows 安装：`install.ps1` 检查 Claude Code / Node / Poppler / Tesseract，启动器每次启动重读注册表 PATH；打开文件夹置前。
