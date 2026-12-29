# Windows 适配说明

上游仓库 `Tasihi89/vibe-learning` 只支持 Mac。这个仓库在它之上做了 Windows 适配和一批功能改动：逐次改了什么、为什么、怎么验证，记在 [`../CHANGELOG.md`](../CHANGELOG.md)；这里只说明现在 Windows 上怎么装、和 Mac 差在哪、已知限制，以及上游更新后怎么重新适配。改功能前也读一下根目录 `AGENTS.md`。

## 新电脑安装检查清单

- **先提交并推送**：新电脑是从 `adsqzz/Vibe-Learning` 的 `main` 克隆的，没提交的文件不会出现在新电脑上；改动后先 `git add -A && git commit && git push`。
- 克隆到 `%USERPROFILE%\.claude\skills\vibe-learning` 后运行 `install.ps1`（PowerShell：`-NoProfile -ExecutionPolicy Bypass -File ...`）。脚本自动找/下载 Node 18+、做启动器和快捷方式、打开首页；中文 `.ps1` 必须保持 UTF-8 BOM（PowerShell 5.1 读中文需要）。
- 可选系统工具（脚本只检查提示，不自动装）：文本 PDF 预处理要 Poppler（`winget install --id oschwartz10612.Poppler -e`，提供 `pdftotext`/`pdftoppm`）；扫描版 OCR 要 `ocrmypdf` 或 `UB-Mannheim.TesseractOCR`（中文扫描件还要把 `chi_sim.traineddata` 放进 tessdata）。装完重开终端；启动器每次启动会重读注册表的系统/用户 PATH，新装工具一般不用重跑 setup，识别不到再运行一次 `install.ps1`。
- 默认目录：数据在 `%USERPROFILE%\.vibe-learning\`；笔记本 / 书籍库 / 默认导出在学习资料目录（`F:\AI study\`，没有 F 盘自动退到 `%USERPROFILE%\VibeLearning笔记本\`，可用 `settings.json` 的 `notebookDir` 或环境变量 `VIBE_LEARNING_NOTEBOOK` 改）。首页缺 `pdftotext` / OCR 工具时会直接显示提示。
- 首页和项目页的预处理视图是原生 `<dialog>`（`showModal()`），Esc 可关、背景 inert；打开文件夹用 PowerShell + Shell COM + `VLActivate` 把资源管理器提到最前（系统自带 PowerShell 5.1 即可）。
- 装完冒烟：打开首页 →「书籍预处理」→ 添加 PDF/EPUB 抽章；项目页参照弹窗「预处理 / 查看」；打开书籍/导出文件夹是否在最前；`node check.mjs <测试项目>`。

## Windows 和 Mac 差在哪

### 新增的 Windows 专用文件

| 文件 | 作用 |
|---|---|
| `install.ps1` | 安装 / 更新（对应 `install.sh`）：检查 claude、克隆或更新到 `%USERPROFILE%\.claude\skills\vibe-learning`、找或下载 Node（放到 `~/.vibe-learning/_node/bin/node.exe`）、运行 `setup.mjs`。仓库地址可用 `VIBE_LEARNING_REPO` 覆盖 |
| `windows/make-app.mjs` | 对应 `mac/make-app.mjs`：在 `%LOCALAPPDATA%\Vibe Learning\` 生成 `launcher.vbs`（UTF-16 带 BOM，wscript 启动不弹黑窗；每次启动把注册表当前系统/用户 PATH 与安装时快照合并，后装的 Poppler/Tesseract 也能找到）、`icon.ico`，并在桌面和开始菜单建 `Vibe Learning.lnk`（指向 `wscript.exe "launcher.vbs"`） |
| `windows/icon.ico` | 由 `mac/icon.svg` 用 Edge 无头模式截 16–256 六种尺寸 PNG，再打包成 ICO |
| `windows/README.md` | 本文件：Windows 安装、平台差异、限制、上游更新后的重新适配说明 |

### 改过的核心文件（平台相关部分）

- **`serve.mjs`**：
  - `resolveClaude()`：Windows 上按 `VIBE_LEARNING_CLAUDE` → PATH 里 `claude.exe`（原生安装 / winget）→ PATH 里 `claude.cmd` 旁边的 `node_modules\@anthropic-ai\claude-code\cli.js`（用当前 node 直接跑，绕开 cmd 多行参数问题）找 claude。
  - `openBrowser()`：Windows 用 `cmd /c start "" <url>`，Mac 用 `open`，Linux 用 `xdg-open`；后台起服务和 claude 子进程加 `windowsHide: true`，避免弹黑窗。
  - 系统工具探测用 `where.exe`；打开文件夹 `openFolderWin()` 用 PowerShell + `Shell.Application` + C# 置前；`pickFolder`/`pickFiles` 用原生 WinForms/COM 对话框并置顶（宿主 Form + Timer 调用 `VLWin.Tick()`）。
  - `toolStatus` 取文件名同时认 `/` 和 `\`。
- **`setup.mjs`**：去掉 darwin-only 限制；Windows 分支调 `windows/make-app.mjs`，用 `node serve.mjs` 拉起服务并轮询 `/__vl`；`findClaudeWin()` 查 `~/.local/bin`、WinGet Links、PATH 里的 `claude.exe` / `claude.cmd`。
- **`SKILL.md`**：打开、学习、关闭用跨平台命令（`node "$VL/serve.mjs"` 等）；只有安装 / 更新 / 卸载按平台分（Windows 用 `install.ps1` 和快捷方式 + `%LOCALAPPDATA%\Vibe Learning`）。
- **`install.sh`**：检测到 MINGW/MSYS/CYGWIN 时 `exec powershell.exe -File install.ps1`；仓库地址默认 `adsqzz/Vibe-Learning`（可用 `VIBE_LEARNING_REPO` 覆盖）。
- **`check.mjs` / `e2e.mjs`**：Chrome 候选路径加上 Windows 的 Chrome 和 Edge，`e2e.mjs` 支持 `CHROME` 环境变量。
- **`README.md`**：Windows 安装说明、默认目录和可选工具说明。

跨平台功能（学习目标/阶段、笔记、书籍预处理、按计划分配等）的实现细节见 [`../CHANGELOG.md`](../CHANGELOG.md) 和 [`../docs/books.md`](../docs/books.md)。

## 已知限制

- 上游 `git pull` 如果改了 `serve.mjs` / `setup.mjs` / `SKILL.md` 等，会和工作区的 Windows 适配冲突，`install.ps1` 的 `git pull --ff-only` 会报错退出。处理办法：先 `git stash` 或 `git diff > windows\changes.patch` 备份 → `git pull` → 把上面的平台改动重新打上（改的地方不多，让 Claude 照本文件重做即可）。
- 代理：Mac 版从登录 shell 读代理；Windows 版启动器把 PATH 记在 `launcher.vbs` 里（每次启动重读注册表 PATH 追加），代理变量每次启动从当前用户环境继承。重装 Node / Claude 后重新运行 `node setup.mjs` 可刷新启动器。

## 上游更新后怎么重新适配

1. 先读本文件和 [`../CHANGELOG.md`](../CHANGELOG.md) 里最近改动，确认上游改到的文件。
2. 对上的文件按上面「改过的核心文件」重新加平台分支（改之前先 `git stash` 备份）。
3. 重跑 `install.ps1`（重新生成启动器/快捷方式）并做一次冒烟：`node serve.mjs`、`node serve.mjs <项目>`、`node check.mjs <测试项目>`；有新交互时在 `check.mjs` 里补检查。
