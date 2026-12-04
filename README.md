# 工时娘 · HourGirl

> 夏日海边主题的打工记账：上班下班一按，自动算平日 1.5 倍、周末 2 倍的加班费。
> 纯前端单页，数据只存在自己的浏览器里。

<p align="center">
  <img src="docs/home.png" width="240" alt="打卡页">
  <img src="docs/records.png" width="240" alt="记录页">
  <img src="docs/stats.png" width="240" alt="统计页">
</p>

## 它做什么

- **一键打卡**：上班 / 下班各按一次，跨夜班自动 +24h，休息时长自动扣掉。
- **法定节假日自动识别**：内置 2025–2027 年国务院法定节假日与调休补班日，节假日全天 ×3，调休补班按正常工作日计（联网时尝试更新，离线回退内置表）。
- **加班费实时算**：底薪 5000，加班基数 2350，平日超出 8 小时按 1.5 倍，周末全天 2 倍，法定节假日 3 倍。
- **月度统计**：应发工资、平日/周末/节假日拆分、每日工时柱状图。
- **手动补记**：忘了打卡就补一笔，支持改日期、改类型、写备注。
- **本地优先**：localStorage 保存，支持导出 / 导入 JSON 备份，可离线使用（PWA）。

## 计薪规则

时薪按「加班基数 ÷ 月计薪天数 ÷ 日标准工时」计算：

```
时薪 = 2350 ÷ 21.75 ÷ 8 ≈ 13.51 元/小时
```

| 时段 | 规则 | 以 10.5 小时的一天为例 |
| --- | --- | --- |
| 工作日 | 前 8 小时含在底薪内，超出部分 ×1.5 | 加班 2.5h → ¥50.65 |
| 周末 | 全天工时 ×2 | 7h → ¥189.08 |
| 法定节假日 | 全天工时 ×3 | 8h → ¥324.14 |

**应发估算 = 底薪 + 平日加班费 + 周末加班费 + 节假日加班费**

关于 2350：这是你指定的加班基数，不是广东官方的某一档标准。设置页内置了 2025 年 3 月起广东各档月最低工资（广州 2500 / 深圳 2520 / 二类 2080 / 三类 1850 / 四类 1750），可以一键切换，也可以直接手填。

## 用起来

不需要安装、不需要构建：

```bash
# 方式一：直接双击 index.html

# 方式二：起个本地服务（PWA / 离线缓存需要 http）
python -m http.server 8765
# 打开 http://127.0.0.1:8765
```

手机上用浏览器打开后「添加到主屏幕」，就和原生 App 差不多了。

## 目录结构

```
index.html               页面骨架
assets/style.css         样式（海边蓝色系 + 硬边框卡片）
assets/pay.js            薪资计算核心（纯函数，可单独测试）
assets/calendar.js       法定节假日与调休数据（内置 2025–2027，可联网更新）
assets/app.js            交互逻辑
art/sprites.js                 像素小图标（冰棒 / 太阳 / 浪花 / 贝壳）
art/illustration.js            原图角色组件（所有状态使用同一张图）
art/style-guide.md             美术规范：色板 / 原图素材 / 组件语汇
art/hero.html                  原图与应用图标预览
assets/steam-summer-original.jpg 用户提供的完整原图
assets/steam-girl.png          原图第二格角色裁切
assets/icon-192.png / icon-512.png 原图裁切应用图标
tests/pay.test.mjs             薪资算法单元测试
tests/seed.html                演示数据种子（开发/截图用）
tools/e2e.mjs                  端到端交互测试（CDP 驱动 Chrome）
tools/gen-icon.mjs             从完整原图重新裁切角色与图标
sw.js / manifest.webmanifest
```

## 开发与测试

```bash
npm test                  # 15 条薪资算法用例
node tools/gen-icon.mjs   # 改了角色素材后重新生成图标

# 端到端（需先启动 http 服务与带调试端口的 Chrome）
node tools/e2e.mjs
```

端到端覆盖：空状态 → 打卡 → 下班 → 改时间 → 记录列表 → 补记周末 → 统计金额 → 改加班基数 → 控制台零报错。

角色素材：直接使用用户提供的 Steam 夏日活动原图，第二格裁切为首页角色，头部区域裁切为应用图标；不重绘、不生成三态、不改变角色设定。打开 `art/hero.html` 可检查裁切与完整原图。

界面配色：深海藏青 `#1B3A57` 打底，海水蓝 `#2E90C8` 做主操作，浅海 `#A8DFF3` 做填充，珊瑚橙 `#FF8A6B` 标加班；角色图片保留原始配色。

## 部署到 GitHub Pages

仓库 Settings → Pages → Source 选 `Deploy from a branch` → 分支 `main`、目录 `/ (root)` → 保存。
一两分钟后访问 `https://<用户名>.github.io/<仓库名>/`。

## 打包安卓 APK

用 Capacitor 把网页打进 WebView，离线可用、不需要域名或服务器：

- 已打包好的安装包：`release/工时娘-v1.0-release.apk`（签名密钥 `release/hourcat.keystore`，密码 `hourcat123`）。
- 重新打包：修改代码后运行 `tools/build-apk.bat`，产物会自动复制到 `release/`。
- 依赖：Node、JDK 21、Android SDK（`C:\Users\Fujikon\AndroidSDK`，含 platform-35/36、build-tools 34/36）。

## 说明

- 底薪按整月计，不随缺勤/请假扣减，也不含社保、个税、餐补等，结果只是参考值。
- 月计薪天数 21.75 = (365 − 104) ÷ 12，是法定折算口径。
- 所有数据保存在本机浏览器，换设备请用「导出备份」迁移。
