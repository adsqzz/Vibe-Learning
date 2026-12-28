# Vibe Learning：Windows 安装，或者更新到最新（Mac 用 install.sh）。
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1
#
# 做的事：
#   1. 确认这台 Windows 上装了 Claude Code
#   2. 把程序放到 %USERPROFILE%\.claude\skills\vibe-learning\（它同时是一个 Claude Code skill，打 /vibe-learning 就能用）
#   3. 找一个 18 版以上的 Node；没有就下载官方的一份，只放在 %USERPROFILE%\.vibe-learning\_node\bin\，不动系统
#   4. 运行 setup.mjs：做启动器、桌面和开始菜单快捷方式、打开首页
# 学习记录在 %USERPROFILE%\.vibe-learning\，更新时不动。
#
# 测试用的环境变量（平时不用）：VIBE_LEARNING_SOURCE（从本地文件夹装，不下载）、VIBE_LEARNING_DIR（装到哪）、
# VIBE_LEARNING_HOME（数据目录）、VIBE_LEARNING_APP_DIR、VIBE_LEARNING_NO_OPEN、VIBE_LEARNING_NODE_DOWNLOAD

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# 换成你自己的 GitHub 仓库（比如 someone/vibe-learning），或在运行前设环境变量 VIBE_LEARNING_REPO
$Repo = if ($env:VIBE_LEARNING_REPO) { $env:VIBE_LEARNING_REPO } else { 'adsqzz/Vibe-Learning' }
$Branch = 'main'
$Dir = if ($env:VIBE_LEARNING_DIR) { $env:VIBE_LEARNING_DIR } else { Join-Path $HOME '.claude\skills\vibe-learning' }
$Data = if ($env:VIBE_LEARNING_HOME) { $env:VIBE_LEARNING_HOME } else { Join-Path $HOME '.vibe-learning' }
$NodeMajor = 22

function Step([string]$msg) { Write-Host "`n> $msg" }
function Fail([string]$msg) { Write-Host "`n没装好：$msg" -ForegroundColor Red; exit 1 }

if ($env:OS -ne 'Windows_NT') { Fail '这个脚本只给 Windows 用；Mac 请用 install.sh。' }

# ---------- 1. Claude Code ----------
Step '检查 Claude Code'
$cmd = Get-Command claude -ErrorAction SilentlyContinue
$Claude = ''
if ($cmd) { $Claude = if ($cmd.Path) { $cmd.Path } else { $cmd.Source } }
if (-not $Claude) {
  foreach ($c in @(
      (Join-Path $HOME '.local\bin\claude.exe'),
      (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\claude.exe'),
      (Join-Path $HOME '.local\bin\claude.cmd')
    )) { if (-not $Claude -and (Test-Path $c)) { $Claude = $c } }
}
if (-not $Claude) { Fail '这台电脑上找不到 Claude Code。先装好它并登录（https://claude.com/claude-code），再运行一次。' }
# 启动器会记下现在的 PATH，确保里面有 claude
$env:PATH = (Split-Path $Claude -Parent) + ';' + $env:PATH
Write-Host "  找到了：$Claude"

# ---------- 2. 程序 ----------
Step '下载 Vibe Learning'
$parent = Split-Path $Dir -Parent
if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
if ((Test-Path $Dir) -and -not (Test-Path (Join-Path $Dir 'serve.mjs'))) {
  Fail "$Dir 已经有别的东西了（不是 Vibe Learning）。挪走它再运行一次。"
}
$git = Get-Command git -ErrorAction SilentlyContinue
function Copy-Repo([string]$src, [string]$dst) {
  if (-not (Test-Path $dst)) { New-Item -ItemType Directory -Force -Path $dst | Out-Null }
  Get-ChildItem -Force $src | Where-Object { $_.Name -notin @('.git', 'local') } | ForEach-Object {
    Copy-Item -Recurse -Force -Path $_.FullName -Destination (Join-Path $dst $_.Name)
  }
}
if ($env:VIBE_LEARNING_SOURCE) {
  Copy-Repo $env:VIBE_LEARNING_SOURCE $Dir
  Write-Host "  从 $($env:VIBE_LEARNING_SOURCE) 复制好了"
}
elseif ((Test-Path (Join-Path $Dir '.git')) -and $git) {
  & git -C $Dir pull --ff-only --quiet 2>$null
  if ($LASTEXITCODE -ne 0) {
    Fail "$Dir 里的文件改过（比如 Windows 适配），没法自动更新。用 git 自己合并，或者让 Claude 重新适配。"
  }
  Write-Host '  更新好了'
}
elseif (-not (Test-Path $Dir) -and $git) {
  & git clone --quiet --depth 1 -b $Branch "https://github.com/$Repo.git" $Dir
  if ($LASTEXITCODE -ne 0) { Fail '下载失败，看看网络（上 GitHub 要开代理的话，先打开代理）。' }
  Write-Host '  下载好了'
}
else {
  # 没有 git（或者只装了个空文件夹）：下载压缩包
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ('vibe-learning-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Force -Path $tmp | Out-Null
  try {
    $zip = Join-Path $tmp 'src.zip'
    Invoke-WebRequest -UseBasicParsing -Uri "https://codeload.github.com/$Repo/zip/refs/heads/$Branch" -OutFile $zip
    Expand-Archive -Path $zip -DestinationPath $tmp -Force
    $src = Get-ChildItem $tmp -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'serve.mjs') } | Select-Object -First 1
    if (-not $src) { Fail '下载下来的东西不对。' }
    Copy-Repo $src.FullName $Dir
    Write-Host '  下载好了'
  }
  catch { Fail '下载失败，看看网络（上 GitHub 要开代理的话，先打开代理）。' }
  finally { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
}

# ---------- 3. Node ----------
Step '检查 Node'
function Node-Ok([string]$exe) {
  if (-not $exe -or -not (Test-Path $exe)) { return $false }
  try {
    $v = & $exe -p "process.versions.node.split('.')[0]" 2>$null
    return ([int]$v -ge 18)
  }
  catch { return $false }
}
$Node = ''
if (-not $env:VIBE_LEARNING_NODE_DOWNLOAD) {
  $cands = @((Join-Path $Data '_node\bin\node.exe'))
  $n = Get-Command node -ErrorAction SilentlyContinue
  if ($n) { $cands += $(if ($n.Path) { $n.Path } else { $n.Source }) }
  $cands += 'C:\Program Files\nodejs\node.exe'
  foreach ($c in $cands) { if (-not $Node -and (Node-Ok $c)) { $Node = $c } }
}
if (-not $Node) {
  $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
  $tmpn = Join-Path ([IO.Path]::GetTempPath()) ('vibe-node-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Force -Path $tmpn | Out-Null
  $got = ''
  # 官方源连不上时，换国内的镜像（内容一样，下面会对校验码）
  foreach ($base in @("https://nodejs.org/dist/latest-v$NodeMajor.x", "https://npmmirror.com/mirrors/node/latest-v$NodeMajor.x")) {
    Write-Host "  没有合适的 Node，从 $(([uri]$base).Host) 下载一份（只给 Vibe Learning 用）"
    try {
      $sums = (Invoke-WebRequest -UseBasicParsing -Uri "$base/SHASUMS256.txt" -TimeoutSec 60).Content
      if ($sums -is [byte[]]) { $sums = [Text.Encoding]::UTF8.GetString($sums) }
      $lines = $sums -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ }
      $file = ''
      $want = ''
      foreach ($line in $lines) {
        $parts = $line -split '\s+'
        if ($parts.Count -ge 2 -and $parts[1] -match "^node-v[\d.]+-win-$arch\.zip$") { $want = $parts[0]; $file = $parts[1]; break }
      }
      if (-not $file -or -not $want) { continue }
      $zipf = Join-Path $tmpn $file
      Invoke-WebRequest -UseBasicParsing -Uri "$base/$file" -OutFile $zipf -TimeoutSec 900
      $hash = (Get-FileHash -Algorithm SHA256 -Path $zipf).Hash.ToLower()
      if ($hash -ne $want.ToLower()) { Write-Host '  校验码对不上，换一个源'; continue }
      $got = $zipf; break
    }
    catch { Write-Host "  这个源没成：$($_.Exception.Message)" }
  }
  if (-not $got) {
    Remove-Item -Recurse -Force $tmpn -ErrorAction SilentlyContinue
    Fail 'Node 下载失败，看看网络。也可以自己从 https://nodejs.org 装好 Node，再运行一次。'
  }
  $ext = Join-Path $tmpn 'ex'
  Expand-Archive -Path $got -DestinationPath $ext -Force
  $sub = Get-ChildItem $ext -Directory | Select-Object -First 1
  $bin = Join-Path $Data '_node\bin'
  if (Test-Path $bin) { Remove-Item -Recurse -Force $bin }
  New-Item -ItemType Directory -Force -Path $bin | Out-Null
  Copy-Item -Recurse -Force -Path (Join-Path $sub.FullName '*') -Destination $bin
  Remove-Item -Recurse -Force $tmpn -ErrorAction SilentlyContinue
  $Node = Join-Path $bin 'node.exe'
  if (-not (Node-Ok $Node)) { Fail "Node 装上了却运行不了：$Node" }
}
Write-Host "  用这个：$Node（$(& $Node -v)）"

# ---------- 3.5 PDF 预处理工具（可选，不自动安装） ----------
Step '检查 PDF / EPUB 预处理工具（可选）'
$hasPdf = Get-Command pdftotext -ErrorAction SilentlyContinue
$hasTess = Get-Command tesseract -ErrorAction SilentlyContinue
$hasOcr = Get-Command ocrmypdf -ErrorAction SilentlyContinue
if ($hasPdf) {
  Write-Host '  pdftotext（文本 PDF 分章抽取）已有'
} else {
  Write-Host '  没找到 pdftotext：PDF 预处理要用它（EPUB 和普通学习不需要）。装法：' -ForegroundColor Yellow
  Write-Host '    winget install --id oschwartz10612.Poppler -e --accept-package-agreements --accept-source-agreements'
  Write-Host '  装完重开终端，再运行一次 install.ps1（让启动器带上新的 PATH）。'
}
if ($hasOcr -or ($hasTess -and (Get-Command pdftoppm -ErrorAction SilentlyContinue))) {
  Write-Host '  扫描版 PDF 的 OCR 工具已有'
} else {
  Write-Host '  没找到 ocrmypdf / tesseract（或 pdftoppm）：扫描版 PDF 的 OCR 不可用（不影响文本 PDF / EPUB）。需要的话：' -ForegroundColor Yellow
  Write-Host '    winget install --id UB-Mannheim.TesseractOCR -e --accept-package-agreements --accept-source-agreements'
  Write-Host '  若 tesseract 仍找不到，把 C:\Program Files\Tesseract-OCR 加到用户 PATH；'
  Write-Host '  中文扫描件还需要把 chi_sim.traineddata 放进 Tesseract 的 tessdata 目录（只自带 eng 时中文识别差）。'
}
if ($hasTess) {
  $tessSrc = if ($hasTess.Path) { $hasTess.Path } else { $hasTess.Source }
  $langs = & $tessSrc --list-langs 2>$null
  if ($langs -and -not ($langs -match 'chi_sim')) {
    Write-Host '  提示：Tesseract 没有中文语言包 chi_sim，中文扫描件识别效果会差。' -ForegroundColor Yellow
  }
}

# ---------- 4. 图标、快捷方式、打开 ----------
Step '做图标，打开首页'
& $Node (Join-Path $Dir 'setup.mjs')
if ($LASTEXITCODE -ne 0) { Fail "setup.mjs 没跑完（退出码 $LASTEXITCODE）。" }
