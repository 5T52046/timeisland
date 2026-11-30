# 时间提醒 · 灵动岛

macOS 刘海/灵动岛番茄提醒:默认 **45 分钟专注 + 15 分钟休息**,时长可调。
到点从刘海弹出,不抢焦点、零权限、常驻所有桌面空间。

## 需求

- macOS 26 或更高(使用 Liquid Glass 官方 API)
- Xcode 16+ / Swift 5.9+ 工具链
- `xcodegen`(`brew install xcodegen`)

## 构建

```bash
./build.sh
open build/Build/Products/Debug/TimeIsland.app
```

构建产物:`build/Build/Products/Debug/TimeIsland.app`

## 交互

| 操作 | 效果 |
| --- | --- |
| 鼠标移到刘海 | 展开实时倒计时 |
| 点击暂停 / 跳过 | 控制当前阶段 |
| 到点 | 刘海弹出提醒卡片,9 秒后自动收起 |
| 状态栏图标 | 设置、暂停、退出 |

## 结构

```
TimeIsland/
├── App/          入口、状态栏菜单
├── Island/       刘海几何、NSPanel、视图
├── Timer/        双阶段状态机 + 睡眠补偿
└── Settings/     设置窗口
```
