#!/usr/bin/env node
// Windows 版 mac/make-app.mjs：做一个「Vibe Learning」的启动器和快捷方式。
// 用法：node windows/make-app.mjs [放在哪个文件夹]（默认 %LOCALAPPDATA%\Vibe Learning）
// 做的事：
//   1. 写 launcher.vbs（UTF-16，wscript 双击不弹黑窗口）：记着 node、这个项目的位置、做的时候的 PATH 和 claude 的位置，
//      运行 node serve.mjs，服务没开就在后台开起来，再在浏览器里打开首页
//   2. 把 icon.ico 放进去（由 mac/icon.svg 生成）
//   3. 在桌面和开始菜单建「Vibe Learning.lnk」指向 wscript.exe + launcher.vbs
// 项目搬了家、命令行工具装到了别处，重新运行一次。
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.dirname(HERE);
const NAME = 'Vibe Learning';
const ENV = ['VIBE_LEARNING_HOME', 'VIBE_LEARNING_PORT', 'VISUAL_LEARNING_HOME', 'VISUAL_LEARNING_PORT'];

if (process.platform !== 'win32') {
  console.error('这个脚本只给 Windows 用。');
  process.exit(1);
}

const dest = process.argv[2] ? path.resolve(process.argv[2]) : path.join(process.env.LOCALAPPDATA || path.join(os.homedir(), 'AppData', 'Local'), NAME);
fs.mkdirSync(dest, { recursive: true });

// 1. 启动器：只在 Windows 上用得到的 PATH（盘符开头的目录）；node 和 claude 的目录放最前面
const nodeDir = path.dirname(process.execPath);
const claude = findClaude();
const claudeDir = claude ? path.dirname(claude) : '';
const dirs = (process.env.PATH || '').split(';').filter((d) => /^[A-Za-z]:[\\/]/.test(d) && fs.existsSync(d));
for (const d of [claudeDir, nodeDir, ...dirs].reverse()) if (d) { const i = dirs.indexOf(d); if (i >= 0) dirs.splice(i, 1); dirs.unshift(d); }
// 2. 写 launcher.vbs
const vbs = `' 由 ${path.join(HERE, 'make-app.mjs')} 生成。服务没开就在后台开起来，再在浏览器里打开首页（不弹黑窗口）。
Set sh = CreateObject("WScript.Shell")
Set env = sh.Environment("PROCESS")
' 每次启动把注册表里当前系统/用户 PATH 也拼进来：之后新装了 Poppler / Tesseract 等命令行工具，不用重新运行 setup 也能找到
extra = ""
On Error Resume Next
sysPath = sh.RegRead("HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment\\Path")
If Err.Number = 0 Then extra = extra & ";" & sh.ExpandEnvironmentStrings(sysPath)
Err.Clear
userPath = sh.RegRead("HKCU\\Environment\\Path")
If Err.Number = 0 Then extra = extra & ";" & sh.ExpandEnvironmentStrings(userPath)
Err.Clear
On Error GoTo 0
env("PATH") = ${vbsStr(dirs.join(';'))} & extra${claude ? `\nenv("VIBE_LEARNING_CLAUDE") = ${vbsStr(claude)}` : ''}${ENV.filter((k) => process.env[k]).map((k) => `\nenv("${k}") = ${vbsStr(process.env[k])}`).join('')}
sh.Run ${vbsStr(`"${process.execPath}" "${path.join(REPO, 'serve.mjs')}"`)}, 0, False
`;
const vbsPath = path.join(dest, 'launcher.vbs');
// WSH 按系统 ANSI 代码页读 .vbs；路径里有中文，写成 UTF-16 LE + BOM 才不乱码
fs.writeFileSync(vbsPath, Buffer.concat([Buffer.from([0xff, 0xfe]), Buffer.from(vbs, 'utf16le')]));

// 3. 图标
const ico = path.join(dest, 'icon.ico');
fs.copyFileSync(path.join(HERE, 'icon.ico'), ico);

// 4. 快捷方式：桌面 + 开始菜单。那里已经有指向别处的同名快捷方式就不动
const wscript = path.join(process.env.WINDIR || 'C:\\Windows', 'System32', 'wscript.exe');
const ps = `
$ws = New-Object -ComObject WScript.Shell
foreach ($kind in @('Desktop', 'Programs')) {
  $dir = [Environment]::GetFolderPath($kind)
  if (-not $dir -or -not (Test-Path $dir)) { continue }
  $lnk = Join-Path $dir ($env:VL_NAME + '.lnk')
  if (Test-Path $lnk) {
    $old = $ws.CreateShortcut($lnk)
    if ($old.TargetPath -ne $env:VL_WSCRIPT -or $old.Arguments -ne ('"' + $env:VL_VBS + '"')) {
      Write-Output ('SKIP ' + $lnk)
      continue
    }
  }
  $sc = $ws.CreateShortcut($lnk)
  $sc.TargetPath = $env:VL_WSCRIPT
  $sc.Arguments = '"' + $env:VL_VBS + '"'
  $sc.WorkingDirectory = $env:VL_REPO
  $sc.IconLocation = $env:VL_ICO + ',0'
  $sc.Description = $env:VL_NAME
  $sc.Save()
  Write-Output ('OK ' + $lnk)
}
`;
const out = execFileSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', ps], {
  encoding: 'utf8',
  env: { ...process.env, VL_NAME: NAME, VL_WSCRIPT: wscript, VL_VBS: vbsPath, VL_REPO: REPO, VL_ICO: ico },
});
const made = [];
for (const line of out.split(/\r?\n/)) {
  if (line.startsWith('OK ')) made.push(line.slice(3));
  else if (line.startsWith('SKIP ')) console.log(`已经有一个指向别处的「${NAME}」快捷方式，没有动它：${line.slice(5)}`);
}
console.log(`做好了：${dest}`);
for (const m of made) console.log(`快捷方式：${m}`);

function findClaude() {
  const given = process.env.VIBE_LEARNING_CLAUDE || '';
  if (/\.exe$/i.test(given) && fs.existsSync(given)) return given;
  const dirs = (process.env.PATH || '').split(';').filter(Boolean);
  for (const d of dirs) {
    const f = path.join(d, 'claude.exe');
    if (fs.existsSync(f)) return f;
  }
  return '';
}

// VBScript 字符串：双引号写两遍，换行写成 " & vbCrLf & "
function vbsStr(s) {
  const parts = String(s).split(/\r?\n/).map((p) => '"' + p.replace(/"/g, '""') + '"');
  return parts.join(' & vbCrLf & ');
}
