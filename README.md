# Vibe Learning

想学什么，写一句话。AI 回答你的时候，会一边讲一边把背后的道理画成一张图：有哪几样东西、它们怎么连、背后是哪条规律。看懂了图，你就能自己往下推。

它在你自己的电脑上运行，用你自己的 Claude Code。

![首页：写一句想学的](docs/images/home.png)

![一步步翻的图：每页出一个变化，讲它的话就画在旁边](docs/images/step.png)

![翻到最后，整张图连起来](docs/images/answer.png)

![添加了一些改变1](docs/images/change1.png)

![添加了一些改变2](docs/images/change2.png)

![添加了一些改变3](docs/images/change3.png)

## 能做什么

- **每个回答一张 AI 自己画的图**。图上写真名字（术语），每个跟一句大白话。讲的是有先后的事，图会一页一页翻：每页出一个变化，讲它的那句话就画在旁边，像老师在白板上边讲边画。
- **哪段没看懂，选中它接着问**。问答挂在旁边的备注里，备注还能展开成一整页，里面再选中再问。
- **记着你一路是怎么问下来的**。左边的目录、顶上的地图，重点的页可以标颜色。
- **复述**：想看看自己是不是真懂了，用自己的话讲一遍。AI 把你讲的画出来，和正确的对比，改掉想错的地方。改好的图可以收进首页的「思维模型」。
- **都在你自己的电脑上**：学习记录存在本机，提问用的是你自己的 Claude Code 登录和额度。
- **哪个需要重点保存**：添加进笔记md文件
- **提问**：想不出问题?提出的问题似是而非？在电脑上同步操作有误？已经添加问题提示、苏格拉底提问法、添加图片提问的功能。
- 

## 安装

需要一台电脑，装好并登录了 [Claude Code](https://claude.com/claude-code)。

**方法一（推荐）**：打开 Claude Code，把这句话发给它：

```
帮我安装 Vibe Learning：[https://github.com/adsqzz/Vibe-Learning.git]
```

一两分钟就装好。装好后浏览器会自己打开首页，桌面上多一个「Vibe Learning」图标，Claude 会告诉你怎么用。


```

### Windows

这个仓库的 Mac 版加了 Windows 适配：`install.ps1`（安装/更新）、`windows/make-app.mjs`（无黑窗启动器 + 桌面/开始菜单快捷方式 + 图标）、`serve.mjs` 里 Windows 的 claude 解析和浏览器打开。装好后用法一样：点桌面或开始菜单里的「Vibe Learning」，或者把 `~/.claude/skills/vibe-learning` 放到技能目录里后在 Claude Code 里打 `/vibe-learning`。

```
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.claude\skills\vibe-learning\install.ps1"
```

> 本机的 Windows 版已装好；上游仓库只有 Mac 版，直接拉上游会覆盖这些改动（补丁见 `windows/README.md`）。

### 给 Claude 看：帮用户安装时照这个做

1. 在终端运行 `curl -fsSL https://raw.githubusercontent.com/Tasihi89/vibe-learning/main/install.sh | bash`。它会确认装了 Claude Code，把程序放到 `~/.claude/skills/vibe-learning/`（同时是一个 skill，以后用户打 `/vibe-learning` 就能用），没有 18 版以上的 Node 就下载一份只给它用的（放在 `~/.vibe-learning/_node/`），再在「应用程序」里做图标、桌面放快捷方式、打开首页。不需要管理员密码。
2. 中途出错，照报错的话处理。多半是网络：上 GitHub 或 nodejs.org 要开代理的，请用户打开代理再运行一次。
3. 跑完，把最后「装好了」那一段原样转告用户。

## 怎么用

- **打开**：点桌面上的「Vibe Learning」（「应用程序」里也有，可以拖到程序坞），或者在 Claude Code 里打 `/vibe-learning`。
- **学**：在首页写一句想学的东西，按回车。有先后的事，图会分几页，点「下一步」往下翻。
- **追问**：哪一段没看懂，用鼠标选中它，点「问 Claude」。
- **复述**：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍。

## 要知道的

- **花的是你 Claude Code 的额度**。每个回答都用 Opus 认真想，一个回答一般要一两分钟，比平时聊天花得多。
- **学习记录**存在 `~/.vibe-learning/`，只在你的电脑上。
- **AI 能碰什么**：能上网查资料；只读得到每个学习项目自己的文件夹；只能往项目的 `files/` 里存东西；不能运行命令。想让它讲你电脑上的代码、软件，在 Claude Code 里说「让 Vibe Learning 能读我电脑上的文件」（会先跟你说清楚风险）。
- 目前只支持 Mac，页面和回答都是中文。

## 更新和卸载

- **更新**：在 Claude Code 里说「更新 Vibe Learning」，或者再运行一次上面那行安装命令。学习记录不动。
- **卸载**：在 Claude Code 里说「卸载 Vibe Learning」。

## 想用 Codex 或别的 AI

现在只支持 Claude Code。整个程序只有一处在调用 Claude：`serve.mjs` 里的 `startAgent()`。想换成 Codex 或别的命令行 AI，把这个仓库交给你的 AI，让它先读 `AGENTS.md` 的「换成别的 AI」，照着改这一个函数就行。

## 技术栈

**没有用 Next.js / React / Vue 等任何前端框架，也没有构建步骤**：静态 HTML + 原生 JavaScript + CSS，由 Node 内置模块写的一个本机小服务直接发出来。

| 层 | 实际用的 |
|---|---|
| 页面 | `home.html`（首页）、`template.html`（学习页）手写 HTML/CSS/原生 JS；每个页面一个 `<script>` IIFE，没有 JSX、组件编译或打包 |
| 模板渲染 | `render.mjs` 在服务端做字符串替换：把 `topic.json`、`answer-spec.md`、项目目录路径等塞进 `__TOPIC_JSON__`、`__SPEC_JSON__`、`__DIR_JSON__` 等占位符，每次请求现拼 HTML |
| 服务端 | `serve.mjs` 只用 Node 自带的 `node:http`、`node:fs`、`node:child_process` 等；`package.json` 没有 `dependencies`，不用 Express/Next |
| 第三方库 | 只有 `vendor/` 下本地放的三个：`marked`（Markdown）、`DOMPurify`（清理 HTML/SVG）、`KaTeX`（公式），从 `/_vendor/` 提供，不走 CDN |
| 样式 | 手写 CSS（CSS 变量、Grid/Flex、`:has()`、container query 等），没有 Tailwind/Sass |
| 交互/路由 | 无前端路由库：`/` 首页、`/<项目id>/` 学习页；页内翻页靠 URL hash + `history.pushState/popstate`；提问用 `fetch('api/ask')` 边读流边渲染（NDJSON 流式） |
| 构建 | 无需 `npm install` / `npm run build`；改完 HTML/JS 刷新页面即生效 |

要改页面样式或交互，直接改 `template.html` / `home.html` 里的 CSS 和原生 JS 即可。

## 它是怎么运转的

```
浏览器里的页面  ⇄  serve.mjs（本机的小服务，127.0.0.1:4178）  ⇄  claude -p（你自己的 Claude Code）
                         │
                  ~/.vibe-learning/<项目>/：问答、资料
```

页面把问题和这一页的来龙去脉发给本机的小服务，小服务调用你电脑上的 Claude Code，回答边写边传回页面，页面边收边画。回答的格式和画图的规矩在 `answer-spec.md`，设计为什么是现在这样在 `docs/design.md`，改它之前先读 `AGENTS.md`。

## 协议

[MIT](LICENSE)。页面用到的开源库（marked、DOMPurify、KaTeX）和它们的协议见 [`vendor/`](vendor/README.md)。

```

## 特别注意
本库改编自Tasihi89/vibe-learning，对此做了进一步个人化的修改和适配（我其实也不知道它怎么改的，反正是能跑的运行了），暂时作为自用