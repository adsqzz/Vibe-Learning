# Windows 适配说明

上游仓库 `Tasihi89/vibe-learning` 只支持 Mac。这里列出 Windows 上改了什么，以后上游更新、要重新适配时照着改。

## 新增文件

| 文件 | 作用 |
|---|---|
| `install.ps1` | 安装 / 更新（对应 `install.sh`）：检查 claude、克隆或更新到 `%USERPROFILE%\.claude\skills\vibe-learning`、找或下载 Node（落到 `~/.vibe-learning/_node/bin/node.exe`）、运行 `setup.mjs`。文件是 UTF-8 带 BOM（PowerShell 5.1 读中文需要） |
| `windows/make-app.mjs` | 对应 `mac/make-app.mjs`：在 `%LOCALAPPDATA%\Vibe Learning\` 生成 `launcher.vbs`（UTF-16 带 BOM，wscript 启动不弹黑窗口）、`icon.ico`，并在桌面和开始菜单建 `Vibe Learning.lnk`（指向 `wscript.exe "launcher.vbs"`） |
| `windows/icon.ico` | 由 `mac/icon.svg` 用 Edge 无头模式截 16–256 六种尺寸 PNG，再打包成 ICO（各尺寸都是 PNG 压缩条目） |

## 改过的文件

- **`serve.mjs`**
  - `resolveClaude()`：Windows 上按 `VIBE_LEARNING_CLAUDE` → PATH 里的 `claude.exe`（原生安装 / winget）→ PATH 里 `claude.cmd` 旁边的 `node_modules\@anthropic-ai\claude-code\cli.js`（用当前 node 直接跑，绕开 cmd 对新行参数的破坏）的顺序找 claude。
  - `openBrowser()`：Windows 用 `cmd /c start "" <url>`，Mac 仍是 `open`，Linux 仍是 `xdg-open`。
  - 后台起服务 `spawn(..., { detached, windowsHide: true })`、claude 子进程也加 `windowsHide: true`，避免弹黑窗。
  - `toolStatus` 里取文件名同时认 `/` 和 `\`。
- **`setup.mjs`**：去掉 darwin-only 限制；Windows 分支调用 `windows/make-app.mjs`，用 `node serve.mjs` 拉起服务并轮询 `/__vl`，用法提示按平台分别写。`findClaudeWin()` 查 `~/.local/bin`、WinGet Links、PATH 里的 `claude.exe` / `claude.cmd`。
- **`SKILL.md`**：命令改成 Windows 版（`node "$VL/serve.mjs"`、`powershell -NoProfile -Command "Start-Process '<url>'"`、`powershell -NoProfile -ExecutionPolicy Bypass -File "$VL/install.ps1"`），卸载路径改成快捷方式 + `%LOCALAPPDATA%\Vibe Learning`。
- **`install.sh`**：检测到 MINGW/MSYS/CYGWIN 时 `exec powershell.exe -File install.ps1`。
- **`check.mjs` / `e2e.mjs`**：Chrome 候选路径加上 Windows 的 Chrome 和 Edge，`e2e.mjs` 支持 `CHROME` 环境变量。
- **`README.md`**：加 Windows 安装一节。
- **保存位置提示（非 Windows 专属，但一起加了）**：`render.mjs` 把项目目录嵌进页面（`__DIR_JSON__`）；`serve.mjs` 的 `homeData()` 带 `root`；`template.html` 顶部加「保存在哪」按钮和弹窗、每条新回答保存后 toast 显示完整 JSON 路径、「已存到资料」悬停显示完整路径；`home.html` 底部显示数据总目录。
- **每个新项目可选保存位置（非 Windows 专属）**：`home.html` 在输入框下加「保存到」一行（路径输入 + `选择文件夹…` 弹 Windows 原生文件夹选择框 + `默认` 清空）；`serve.mjs` 新增 `POST /api/check-dir`、`POST /api/pick-folder`，`POST /api/new` 接受 `saveDir` / `allowNonEmpty`，选了位置的项目记在 `projects.json`，`projectDir()` 统一解析 slug → 文件夹，`deleteTopic` 跨盘用 `cpSync + rmSync` 兜底；`render.mjs` 的 `listTopics/listModels` 接受 `extra`（外部项目表），`renderTopic(dir, root)` 多嵌一个 `__ROOT_JSON__`；`checkTopic` 的「slug=目录名」从错误降为提醒。旧项目（在数据目录里）照常列出和打开。
- **Modern Web Guidance + Chrome DevTools MCP 审计修复（2026-12-23，非 Windows 专属）**：① `#modal` 从手写 `div role=dialog aria-modal` 改为原生 `<dialog>` + `openModal()/closeModal()`（`showModal()` 自动 inert 背景/锁焦点/Esc/关闭焦点回到触发按钮；CSS 改 `.modal[open]{display:flex}`、`::backdrop` 透明，删掉 role/aria-modal）；② `--ink-3` 对比度：浅色 `#7A8491→#5F6B78`（4.94/5.44），深色 `#737E8A→#8A95A3`（5.64），template.html 与 home.html 同步；③ 学习页 `<section class="view">` 改 `<main>`，问题 `.q` 改 `<h2>`；④ 卡片追问 textarea 加 `id="card-in-<t>" name="note-<t>" aria-label`；⑤ `GET /favicon.svg` 返回 `mac/icon.svg`，两页加 `<link rel="icon">` + `<meta name="description">`；⑥ `copyText` 的 execCommand 兜底补 `previousFocus.focus()`。验证：Chrome DevTools MCP 两页 Lighthouse Accessibility/Best Practices/SEO 均 100、控制台 0 报错、网络全 200、弹窗 `activeInDialog=true` 关闭焦点回触发按钮、卡输入 id/name/label 齐全；`check.mjs` 四窗口通过。legacy-scan 的 8 条（field-sizing、toReversed/toSorted/Object.groupBy/structuredClone）未改，属可选现代化。

- **备注卡片标题栏：改标题 + 折叠（非 Windows 专属）**：侧栏备注卡片顶部新增 `.card-head` 标题栏：折叠按钮（▾/▸）+ 标题 + ✎；点标题栏折叠成只剩标题栏、再点展开（折叠状态存 `localStorage` 的 `vl:<slug>:collapsed`，重画/刷新保持）；点 ✎ 或备注整页的「改标题」调 `prompt()` 改标题，存到带 `anchor` 的那条问答的 `title` 字段（草稿存 `S.draft.title`，`settle` 时落到第一条问答），留空恢复默认（`anchor.text`）。`pageLabel()` 优先用 `noteTitleOf(t)` → 目录/面包屑/备注整页标题同步；`openMap()` 块头也优先显示标题（无标题仍「引文」）；备注整页 `headHTML` 显示 `.note-title` + 改标题按钮；空标题时卡片标题用 anchor 文本或第一条问题。验证：无头测试折叠 225→36px、`card-quote`/`card-foot` 隐藏、刷新后仍折叠；改标题 `q2.title` 落盘、地图块头变「循环控制结构」、刷新后保持、整页标题同步；`check.mjs` 四窗口通过。

- **笔记本（非 Windows 专属）**：`serve.mjs` 的 `notebookBase()`（`VIBE_LEARNING_NOTEBOOK` / `settings.notebookDir`，默认 Windows `F:\AI study`，其它系统 `~/VibeLearning笔记本`）；**一个项目一个文档**：`projectNotebook(slug, topic)` 用 `topic.notebook` 记文件名（没有就按 `安全项目名-笔记.md` 生成，同名且 marker 不属于本项目则加 slug 后缀），首次保存写入 `<!-- vl-project:<slug> -->` 并 `nbRemember()` 回写 `topic.json`；图片统一存 `<base>/VibeLearning笔记图片/`，md 用相对路径引用。接口 `GET /api/notebook?slug=`（只返回该项目的条目，新的在前）、`POST /api/notebook/save`（整条含嵌套卡片 / 摘录 / 单卡；draw/steps SVG→PNG 用 Edge/Chrome 无头）、`POST /api/notebook/open`（要带 slug）、`GET /api/notebook/img/<file>`。`template.html` 弹窗请求带 `?slug=`，图片重写 `/api/notebook/img/`。验证：两个项目各生成一个 md（`Python 循环-笔记.md`、`Python 入门-笔记.md`），同一项目存 3 次只有一个文件、改标题后仍复用；默认路径返回 `F:\AI study\Python 入门-笔记.md`；弹窗只显示本项目 3 条且图片加载 840×360；`check.mjs` 四窗口通过。

- **代码类题目必须给完整代码式子（非 Windows 专属）**：`answer-spec.md` 在「画图」前新增「代码类内容（涉及代码、编程时）」：每次回答除图外必须给完整可照抄的代码（完整语句/函数/命令，不用省略号省关键步骤；>40 行给 20–40 行最小可运行核心版），短代码放 text 块 Markdown 围栏（带语言标记）、要标行或用 instance 块；图和代码变量名一致；代码块不算讲解文字。`template.html` `buildPrompt` 加 `looksCode(question)`（按 topic 标题/范围/底稿/起步问题/参照 + 本次问题匹配代码关键词正则），命中时追加「本项目/问题涉及代码、编程，每次回答必须给完整代码式子」提示。验证：CDP 拦截 `api/ask`：普通项目普通问题无提示、普通项目 Python 问题有提示、Python 入门项目有提示，三者 prompt 都含代码格式段；`check.mjs` 四窗口通过。

- **苏格拉底提问模式（非 Windows 专属）**：学习页输入框上方工具行加「苏格拉底提问：开/关」开关（默认开，状态存 `localStorage['vl:socratic']`；复述页/离线自动隐藏）。开着时 `buildPrompt` 在回答格式后追加 `socraticBrief()`：① 问题含糊/似是而非时先别硬答——点出含糊、列 2–3 种理解及各自答案、只反问他 1 个问题让他确认理解和想要的答案；② 问题清楚时先答核心+模型图但不过度灌完；③ 末尾用 1 个指向推理/假设/预测的问题检验理解；④ 他回答/推理时具体点评对错、卡住只给最小提示、连续两三次才直接讲透；⑤ 说「直接说/给答案/跳过」立即关反问。引用 `qaGist` 的历史（含上轮反问）所以下一轮能接上。验证：CDP 拦截 `api/ask` 确认开时 prompt 含该段、关时不含且格式段仍在、刷新后开关状态保持；`check.mjs` 四窗口通过。

- **提问附截图 / 图片（非 Windows 专属）**：学习页输入框上方工具行加「＋ 加截图 / 图片」；点开面板可「选择图片文件…」（浏览器 file input，多选）或粘贴截图地址（网页图片链接 — 服务下载；本机图片完整路径 — 复制进项目）；在输入框里 Ctrl+V 直接粘贴截图也会上传。`serve.mjs` 新增 `POST /<slug>/api/upload`（原始 image/* 字节，放宽 handle 的 content-type 检查；≤10MB、校验图片文件头）、`POST /<slug>/api/attach`（图片 URL 下载 / 本机路径复制，错误码 `fetch_failed/not_image/missing_file/bad_path/too_large`）、`GET /<slug>/api/attach/<file>`（页面预览/大图）；文件存 `<项目>/data/attach/`。`template.html` 的 `ATTACH` 状态渲染缩略图 chips 可 × 删除，提问时把图片绝对路径和「先用 Read 看清图片，再顺着问题讲、需要时 WebSearch/WebFetch 查」写进 `buildPrompt`；`qa.attach` 落盘，问题下方显示缩略图可点开大图；提问失败时恢复附件。验证：上传/取回字节一致、假 PNG/非图片/缺文件/错误链接各分支；CDP 拦截 `api/ask` 验证 prompt 含附件段与 Read 指示（不花额度）、文件选择/粘贴/路径添加、qa.attach 落盘；`check.mjs` 四窗口通过。

- **学习目标 + 阶段小目标（非 Windows 专属）**：`topic.json` 新增 `goal` 和 `plan [{id,title,check,done,doneAt}]`。首页新增「学习目标」输入（可选）→ `POST /api/new` 带 `goal`；新项目后台 `spawnGoalPlan()` 用 haiku 自动拆 4–6 个阶段小目标写回（`prepareTopic` 的 prompt 也带上目标写 scope/brief/starters）。学习页 `<header>` 下方新增每条页面置顶的 `.goalbar`（`.app` 改为三行 grid：header / goalbar / view；不随内容滚动）：显示目标 + 进度 + 下一步；没有目标时提示点击设定。点它弹窗（`openGoal`/`paintGoalModal`）可写/改目标（`POST /<slug>/api/goal`，保存后同步生成 plan，返回 `{goal, plan, warning?}`，清空则清 goal+plan）并对每条阶段小目标打勾（`POST /<slug>/api/plan` `{toggle:{id,done}}`）。`planGoal()` prompt 要求 title≤30字动词开头、check≤45字「怎么算做到」。验证：接口真实 haiku 约 4.4s 出 6 步；无头 UI 目标条不随滚动移动（top 53→53）、弹窗保存→出 6 步→打勾进度 0/6→1/6；首页新建带 goal 落盘；`check.mjs` 四窗口通过。

- **提问建议（非 Windows 专属）**：学习页输入框上方加「不知道问什么？给几个提问建议」按钮；点击调 `POST /<slug>/api/suggest`（`serve.mjs` 的 `suggest()`），服务读 `topic.json` + `data/qa` 里当前页/最近问答，拼 prompt 调 `claude -p`（`model: 'haiku'`, `effort: 'low'`, `tools: 'none'`；`startAgent()` 签名加了 model/effort 覆盖）生成 4 个口语化追问（确认理解/追问机制/举一反三/联系参照），解析 `{"questions":[...]}` 返回。页面 `SUGGEST` 状态渲染可点 chips：点一条填进输入框并聚焦（可改完再问）；再点按钮是「换一批」；提问、换页、复述页自动清掉/隐藏。实测接口约 6 秒返回 4 条；Edge 无头 UI 测试通过；`check.mjs` 四窗口回归通过。

- **备注栏窄窗口布局**：原版 `@media (max-width: 899px)` 直接单栏（备注卡片掉到主干下面）。本机 Firefox 窗口 1292 物理 px ÷ 150% 缩放 = 861 CSS px，正好落进单栏，选中「问 Claude」后输入框在正文下方要滚到底找。改法：新增 `@media (max-width: 1099px)` 两栏（主干 `minmax(0,1fr)` + 右栏 `clamp(220px, 34vw, 300px)`，`padding 16px`、`gap 18px`，无备注时单栏居中），单栏阈值降到 599px（≥600px 都保持右栏）。实测 861/700/600px：卡片在主干右侧且对齐选中段、输入框聚焦，600px 截图可读；599px 单栏；1143px 原三栏不变；`check.mjs` 四窗口回归通过。
- **学习参照（非 Windows 专属）**：首页「学习参照（可选）」区：`添加 PDF 书籍…`（`POST /api/pick-files` → Windows 原生 OpenFileDialog 多选）和网页/视频链接输入（自动补 https://、识别视频站显示「视频链接」）；也能把 `.pdf` 本地完整路径直接粘进链接框兜底。`POST /api/new` 接受 `sources`，`serve.mjs` 的 `cleanSources()` 校验（绝对路径且存在；http/https 链接；去重，最多 20 条），写进 `topic.json` 的 `sources`；`prepareTopic()` 把用户参照塞进开题 prompt 并**合并保留在 AI 找的 sources 前面**（不被 AI 覆盖）。回答时沿用原有的 `sources` → prompt 资料清单 + `--add-dir` 授权，PDF 用 Claude Code 的 Read 读。
  - **踩坑**：服务由 wscript 后台启动，没有前台窗口，`OpenFileDialog.ShowDialog()` 会把对话框放到浏览器 / VS Code 后面（看起来像没弹出来）；`FolderBrowserDialog` 自己会抢前台所以没事。修法：先 `Show()` 一个 `TopMost = $true`、1×1、坐标 (-32000,-32000) 的屏外 Form 当宿主，再 `$d.ShowDialog($owner)`。PowerShell 出错返回 500 + message，页面会显示提示，不再静默当取消。
  - **两个对话框都强制置顶 + 默认目录**：`serve.mjs` 的 `PICK_PRELUDE` 共用（宿主窗口 + WinForms Timer 每 120ms 调 C# `VLWin.Tick()`：找本进程 class `#32770` 的可见对话框 → `SetWindowPos(HWND_TOPMOST, SWP_SHOWWINDOW)` + `AttachThreadInput(当前线程, 前台窗口线程)` + `BringWindowToTop` + `SetForegroundWindow` + `SetFocus`，直到对话框连续两次既是 topmost 又是前台才停表；`GetCurrentThreadId` 在 kernel32.dll 不在 user32）。`PICK_START_DIR` 默认 `F:\AI study`（可用 `VIBE_LEARNING_PICK_DIR` 改；不存在自动退到最近的上级）。文件夹选择用现代 `IFileOpenDialog`（FOS_PICKFOLDERS，`VLPickFolder.Pick`，能正确跳到 `SetFolder`），不再用旧版 `FolderBrowserDialog`（它忽略 `SelectedPath`）；PDF 用 `OpenFileDialog.InitialDirectory`。实测在 Firefox 前台时两个对话框都排到 Z=0（topmost+fg），截图确认面包屑在 `工作及娱乐 (F:) > AI study`。
- **已有项目加 / 去参照**：学习页顶部加「参照」按钮（`template.html` 的 `openRefs()` 弹窗，复用 `#modal`）：列出现有 sources（PDF / 文件 / 视频链接 / 网页链接标签 + note + 去掉），可加 PDF（`/api/pick-files`）或链接。后端新增 `POST /<slug>/api/sources`（`serve.mjs` 的 `updateSources()`），body `{ add: [...], remove: [...] }`，校验复用 `cleanSources()`，按 path/url 归一化去重（路径 `resolve` 后反斜杠转 `/` 小写比较，URL 小写比较），写回 `topic.json` 并返回新列表；上限 40。页面收到响应直接更新 `TOPIC.sources`，下一次提问的 buildPrompt 和 `sourceDirs()` 立刻生效。

## 已知限制

- 上游 `git pull` 如果改了 `serve.mjs` / `setup.mjs` / `SKILL.md` 等，会和工作区的 Windows 适配冲突，`install.ps1` 会报错退出。处理办法：`git stash` 或 `git diff > windows\changes.patch` 备份改动 → `git pull` → 把上面的改动重新打上（改的地方不多，让 Claude 照本文件重做即可）。
- 代理：Mac 版从登录 shell 读代理；Windows 版启动器把 PATH 记死在 `launcher.vbs` 里，代理变量每次启动从当前用户环境继承。改了 PATH 里的工具位置（比如重装 Node / Claude）要重新跑 `node setup.mjs`。
