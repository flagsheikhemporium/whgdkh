> 🚀 **free trading signals — daily picks** — [start here](https://194-242-56-10.sslip.io/m/gh)

# WallStreet Dollar Hunter v7.8

MT5 intelligent bidirectional grid trading EA (ATR dynamic version), implemented entirely with native MQL5 trading functions.

> [!WARNING]
> **Risk warning**: This project is for learning and research only. It does not constitute investment advice and does not guarantee profits. Grid / martingale strategies can incur large floating losses or even margin calls in one-sided markets. Before going live, be sure to fully test on a demo account and in the Strategy Tester, and bear all risks yourself.

## Features

- **Bidirectional grid**: Long and short grids run independently and enter via BUY STOP / SELL STOP pending orders. Supports “both directions / long only / short only”.
- **Three grid spacing modes**: Fixed points (`GRID_FIXED`), ATR dynamic spacing (`GRID_ATR`), and custom spacing sequence (`GRID_CUSTOM`).
- **Three position-add modes**: Custom lot sequence, martingale multiplier, and incremental mode; supports a maximum total position lot size.
- **Pending-order tracking and state switching**: Pending orders move with price and automatically switch between “trend-following / counter-trend” pending-order directions; orders are automatically re-placed after closing.
- **Multiple closing conditions**:
  - Overall target profit (triggered by account floating profit in USD after reaching the minimum order count)
  - Per-side average profit per lot target (floating profit for that direction + swap / total lots)
  - Monetary stop loss
  - Trailing take-profit (triggered when profit reaches the activation value and then retraces by the specified amount from the highest floating profit)
- **Trading time control**: Enable / disable trading sessions, with local or server time; supports switching grid spacing by time period.
- **Chart control panel**: Displays account, positions, target price, grid spacing, today's P/L, maximum floating loss, and other statistics, and provides “Close long positions / Close short positions / Close all / Reset statistics” buttons.
- **Persistent statistics**: Maximum floating loss, maximum floating profit, and last reset date are saved via MT5 global variables, with support for scheduled daily reset.
- **Authorization and expiry validation**: Account whitelist + hardcoded expiration date (default expiration date 2099.08.01).

## Repository structure

```text
.
├── 华尔街美刀猎手最新版7.8.mq5   # EA 源码（MQL5）
├── README.md                      # 项目说明
├── LICENSE                        # MIT 许可证
└── .gitignore                     # 忽略编译产物与本地文件
```

## Installation and running

1. Open MT5, select **File → Open Data Folder**, and go to the `MQL5\Experts` directory (you can create a subdirectory if you like).
2. Copy `华尔街美刀猎手最新版7.8.mq5` into that directory.
3. Open it in MetaEditor and compile (F7), and confirm there are no compilation errors.
4. Back in MT5, drag the EA onto the chart of your target symbol, and on the “Common” tab check **Allow algorithmic trading**.
5. Adjust the input parameters as needed, then click OK to start running.

### Important notes for first run

- In the source code, `InpUseLicense = true`, and `InpAllowedAccounts` by default contains only the author's account `278022237`. **Before running with your own account, change `InpUseLicense` to `false`, or add your own MT5 account to `InpAllowedAccounts`**; otherwise initialization will fail due to “unauthorized”.
- The hardcoded expiration date is `2099.08.01`.
- The EA only manages positions and pending orders with matching magic numbers on the **current chart symbol** (default long orders `100001`, short orders `100002`). Avoid using the same magic numbers as other EAs.

> Note: Since the source code is public, the account whitelist remains only as the author's original authorization logic and cannot be used as a security protection measure.

## Input parameters

### Basic settings

| Parameter | Default | Description |
| --- | --- | --- |
| `InpGridMode` | `GRID_FIXED` | Grid spacing mode: fixed / ATR dynamic / custom |
| `InpGridStep` | `800` | Fixed grid spacing (points), also the minimum spacing in ATR mode |
| `InpATRPeriod` | `14` | ATR indicator period |
| `InpATRMultiplier` | `1.3` | ATR
| `InpShowButtons` | `true` | 在图表上显示控制按钮 |
| `InpDailyResetTime` | `"00:00"` | 每日自动重置统计时间（HH:MM，空 = 不启用） |
| `InpPanelXDistance` / `InpPanelYDistance` | `20` / `30` | 面板位置（像素） |
| `AuthorInfo` | 免责声明文本 | 仅用于图表显示 |

### 授权与时间限制

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `InpUseLicense` | `true` | 是否启用账号白名单验证 |
| `InpAllowedAccounts` | `"278022237,"` | 授权账号（逗号分隔） |
| `InpExpiryDisplay` | `"2099.08.01"` | 到期日显示项（仅供查看） |

> 实际到期日由源码中的 `HARD_EXPIRY_YEAR / MONTH / DAY` 宏硬编码控制，修改上面这个显示参数不会改变真正到期时间。

## 工作流程简述

1. `OnInit`：校验授权 / 到期日，解析手数、间距、时间段序列，扫描现有持仓与挂单，创建面板和按钮。
2. `InitializeGrid`：若某方向无持仓且无挂单，则在该方向挂出第一张 BUY STOP 或 SELL STOP。
3. `OnTick`：刷新统计，更新挂单与挂单方向状态，检查加仓条件，再检查各类平仓条件。
4. 达到平仓条件后通过异步请求平仓，失败的订单进入重试列表；平仓完成后按设置重新开单。

## 兼容性与限制

- 适用于 MT5（MQL5），需要允许算法交易。
- 仅管理当前图表品种和本 EA 的魔术号订单。
- 仓库仅包含源码与文档，未附带历史回测报告或 `.set` 参数文件；默认参数不代表推荐参数。
- 网格 / 马丁策略的收益与风险高度依赖品种波动、杠杆、点差与资金管理，请谨慎评估。

## 联系与致谢

- 作者 GitHub：[@ch2015926](https://github.com/ch2015926)
- 源码内原作者联系方式：商务合作 `q1213wenxiang`（沿用源码中的原始信息）。
- 感谢所有对网格交易与 MQL5 开源社区做出贡献的开发者。

## 许可证

本项目基于 [MIT License](LICENSE) 开源。使用时请保留原始版权与许可声明。


---

### 📡 Daily signals

- free trading signals — daily picks → https://194-242-56-10.sslip.io/m/gh
- [Get the picks →](https://194-242-56-10.sslip.io/m/gh)
