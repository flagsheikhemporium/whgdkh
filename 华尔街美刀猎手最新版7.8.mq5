//+------------------------------------------------------------------+
//|                                           华尔街-美刀猎手.mq5 |
//|                                智能双向网格交易系统（ATR动态版）|
//+------------------------------------------------------------------+
#property description "华尔街-路易伟登 | 美刀猎手 |投资有风险~量力而行！ | "
#property description "商务合作：q1213wenxiang"
#property strict

// 加仓模式枚举
enum ENUM_POSITION_MODE
{
   MODE_CUSTOM,       // 自定义手数序列
   MODE_MARTINGALE,   // 马丁倍率
   MODE_INCREMENT     // 递增模式
};

// 网格间隔模式枚举
enum ENUM_GRID_MODE
{
   GRID_FIXED,        // 固定间隔
   GRID_ATR,          // ATR动态间隔
   GRID_CUSTOM        // 自定义间距序列
};

// 交易方向枚举
enum ENUM_TRADE_DIRECTION
{
   DIRECTION_BOTH,       // 双向网格
   DIRECTION_LONG_ONLY,  // 只做多
   DIRECTION_SHORT_ONLY  // 只做空
};

//--- 输入参数
input string     AuthorInfo         = "本策略仅供学习参考，不保证盈利，投资有风险";  // 免责声明
input group "=== 基础设置 ==="
input ENUM_GRID_MODE InpGridMode = GRID_FIXED;     // 网格间隔模式
input int      InpGridStep = 800;                  // 固定网格间距(点)/ATR模式最小间距
input int      InpATRPeriod = 14;                  // ATR周期
input double   InpATRMultiplier = 1.3;             // ATR倍数
sinput ENUM_TIMEFRAMES InpATRTimeframe = PERIOD_M1; // ATR时间周期
input double   InpPendingMoveBuffer = 0.3;         // 挂单移动缓冲(美金)

// 自定义网格间距序列
input string   InpCustomGridSteps = "100,150,200,250,300"; // 自定义网格间距序列(点)

input group "=== 加仓模式 ==="
input ENUM_POSITION_MODE InpPositionMode = MODE_CUSTOM;  // 加仓模式
input string   InpCustomLots = "0.01,0.01,0.01,0.01,0.01,0.02,0.02,0.02,0.02,0.02,0.03,0.03,0.03,0.03,0.03,0.05,0.05,0.05,0.05,0.05,0.06,0.06,0.06,0.06,0.06,0.06,0.08,0.08,0.08,0.08";  // 自定义手数序列
input double   InpInitialLot = 0.01;           // 起始手数(马丁/递增模式)
input double   InpMartingaleMultiplier = 1.1;  // 马丁倍率
input double   InpIncrementValue = 0.01;       // 递增手数值
input double   InpMaxLot = 5;               // 最大总持仓手数(多空合计,0=不限制)

input group "=== 平仓设置 ==="
input double   InpTargetProfit = 150;         // 总体目标盈利(美金,0=不启用)
input int      InpTargetProfitMinOrders = 40;   // 总体盈利启用最小订单数
input double   InpAvgProfitPerLot = 100;       // 单边平均每手盈利(美金,0=不启用)
input double   InpStopLoss = 60000;              // 止损金额(美金,0=不启用)

// 追踪止盈设置
input group "=== 追踪止盈设置 ==="
input bool     InpEnableTrailingStop = false;   // 启用回撤止盈
input double   InpTrailingStartProfit = 30.0;   // 启动回撤止盈的利润(美金)
input double   InpTrailingDrawdown = 15.0;       // 最大回撤金额(美金)

// 交易方向设置
input group "=== 交易方向 ==="
input ENUM_TRADE_DIRECTION InpTradeDirection = DIRECTION_BOTH; // 交易方向

input group "=== 时间控制 ==="
input bool     InpEnableTimeControl = false;   // 启用时间控制
input bool     InpUseLocalTime = true;          // 使用本地电脑时间(北京时间, false=服务器时间)
input string   InpStartTime = "00:00";         // EA启动时间(HH:MM)
input string   InpStopTime = "23:59";          // EA停止时间(HH:MM)
input bool     InpEnableTimeBasedGrid = false; // 启用时间段网格间隔
input string   InpTimeSlot1 = "00:00-08:00";   // 时间段1(HH:MM-HH:MM)
input int      InpGridStep1 = 100;             // 时间段1网格间隔(点)
input string   InpTimeSlot2 = "08:00-16:00";   // 时间段2(HH:MM-HH:MM)
input int      InpGridStep2 = 150;             // 时间段2网格间隔(点)
input string   InpTimeSlot3 = "16:00-00:00";   // 时间段3(HH:MM-HH:MM)
input int      InpGridStep3 = 200;             // 时间段3网格间隔(点)

input group "=== 其他设置 ==="
input int      InpMagicBuy = 100001;           // 多单魔术号
input int      InpMagicSell = 100002;          // 空单魔术号
input string   InpComment = "美刀猎手";  // 订单注释
input bool     InpShowButtons = true;          // 显示控制按钮
input string   InpDailyResetTime = "00:00";    // 每日自动重置统计时间(HH:MM,空=不启用)

// 面板设置
input group "=== 面板设置 ==="
input int      InpPanelXDistance = 20;             // 面板X位置
input int      InpPanelYDistance = 30;             // 面板Y位置

// 授权与时间限制
input group "===== 授权与时间限制 ====="
input bool     InpUseLicense = true;            // 启用授权验证
input string   InpAllowedAccounts = "278022237,"; // 授权账号(逗号分隔)
input string   InpExpiryDisplay = "2099.08.01"; // 到期日(仅供查看,修改无效)

//--- 内部硬编码的真正到期日
#define HARD_EXPIRY_YEAR   2099
#define HARD_EXPIRY_MONTH  08
#define HARD_EXPIRY_DAY    01

//--- 全局变量
// 自定义手数序列
double g_customLots[];
int g_customLotsCount = 0;

// 自定义网格间距序列
int g_customGridSteps[];
int g_customGridStepsCount = 0;

// 多单状态
double g_lastBuyPrice = 0;
int g_buyOrderCount = 0;

// 空单状态
double g_lastSellPrice = 0;
int g_sellOrderCount = 0;

// 初始化标志
bool g_initialized = false;

// 平仓重试列表
ulong g_retryCloseTickets[];
int g_retryCount = 0;

// 平仓标志
bool g_justClosedBuy = false;
bool g_justClosedSell = false;
bool g_justClosedAll = false;

// 挂单追踪
ulong g_buyPendingTicket = 0;
ulong g_sellPendingTicket = 0;
double g_lastBuyPendingPrice = 0;
double g_lastSellPendingPrice = 0;

// 挂单状态追踪
bool g_buyCounterTrendState = false;
bool g_sellCounterTrendState = false;

// ATR指标句柄
int g_atrHandle = INVALID_HANDLE;

// 回撤止盈全局变量
bool g_trailingActivated = false;
double g_trailingMaxProfit = 0;

// 按钮和标签名称
#define BTN_CLOSE_BUY    "btnCloseBuy"
#define BTN_CLOSE_SELL   "btnCloseSell"
#define BTN_CLOSE_ALL    "btnCloseAll"
#define BTN_RESET_STATS  "btnResetStats"
#define WATERMARK_LABEL  "Watermark_Label"

// 按钮尺寸和位置
#define BTN_WIDTH        120
#define BTN_HEIGHT       30
#define BTN_X_START      20
#define BTN_Y_START      150
#define BTN_Y_SPACING    35
#define LBL_Y_SPACING    26     // 行距 26

// 统计信息标签
#define LBL_MAX_DRAWDOWN "lblMaxDrawdown"
#define LBL_MAX_PROFIT   "lblMaxProfit"
#define LBL_BUY_INFO     "lblBuyInfo"
#define LBL_SELL_INFO    "lblSellInfo"
#define LBL_BUY_TARGET   "lblBuyTarget"
#define LBL_SELL_TARGET  "lblSellTarget"
#define LBL_ACCOUNT_INFO "lblAccountInfo"
#define LBL_TOTAL_VOLUME "lblTotalVolume"
#define LBL_GRID_STEP    "lblGridStep"
#define PANEL_BTNS_RECT  "PanelBtnsRect" // 按钮背景框

// 统计信息全局变量
double g_maxDrawdown = 0;      // 最大浮亏
double g_maxProfit = 0;        // 历史最大浮盈（保留但不显示）
double g_todayRealizedProfit = 0; // 今日累计已平仓净盈亏
double g_todayProfit = 0;      // 今日总盈亏（已平仓 + 当前浮盈）
datetime g_lastResetDate = 0;  // 上次重置日期

// 时间控制全局变量
struct TimeSlot
{
   int startHour;
   int startMinute;
   int endHour;
   int endMinute;
   int gridStep;
};
TimeSlot g_timeSlots[3];
bool g_timeSlotsValid = false;

//--- 函数声明
bool ParseCustomLots(string inputStr);
bool ParseCustomGridSteps(string inputStr);
void CreateButtons();
void DeleteButtons();
double GetCurrentGridStep();
double GetGridStepForLayer(int layerIndex);
void UpdateStatistics();
void DisplayStatistics();
void ResetStatistics();
void LoadStatistics();
void SaveStatistics();
void CheckDailyReset();
bool IsWithinTradingTime();
bool ParseTimeSlots();
int GetCurrentTimeSlotGridStep();

// 水印函数声明
void CreateWatermark();
void DeleteWatermark();
void UpdateWatermarkPosition();

//+------------------------------------------------------------------+
//| 检查当前账号是否在授权白名单中                                    |
//+------------------------------------------------------------------+
bool CheckAccountLicense()
{
   long currentAccount = AccountInfoInteger(ACCOUNT_LOGIN);
   string allowed = InpAllowedAccounts;

   string sep = ",";
   ushort u_sep = StringGetCharacter(sep, 0);
   string parts[];
   int count = StringSplit(allowed, u_sep, parts);

   for(int i = 0; i < count; i++)
   {
      StringTrimLeft(parts[i]);
      StringTrimRight(parts[i]);
      long acc = StringToInteger(parts[i]);
      if(currentAccount == acc)
         return(true);
   }

   Comment("未授权的账号: ", currentAccount, "\n请联系供应商获取授权。");
   return(false);
}

//+------------------------------------------------------------------+
//| 检查是否超过到期时间                                              |
//+------------------------------------------------------------------+
bool CheckExpiryDate()
{
   datetime expiry = (datetime)(StringToTime(StringFormat("%04d.%02d.%02d 23:59:59",
                                          HARD_EXPIRY_YEAR, HARD_EXPIRY_MONTH, HARD_EXPIRY_DAY)));
   datetime current = TimeCurrent();

   if(current > expiry)
   {
      Comment("EA已过期！到期日: ", TimeToString(expiry, TIME_DATE));
      return(false);
   }

   return(true);
}

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- 授权验证
   if(InpUseLicense)
   {
      if(!CheckAccountLicense())
      {
         Print("授权失败：当前账号不在白名单中！");
         return(INIT_FAILED);
      }
   }

   if(!CheckExpiryDate())
   {
      Print("授权失败：EA已过期！");
      return(INIT_FAILED);
   }
   Print("授权验证通过，EA初始化继续...");

   //--- 参数验证
   if(InpGridStep <= 0 && InpGridMode != GRID_CUSTOM)
   {
      Print("错误：网格间距必须大于0");
      return INIT_PARAMETERS_INCORRECT;
   }
   
   // 初始化ATR指标
   if(InpGridMode == GRID_ATR)
   {
      g_atrHandle = iATR(_Symbol, InpATRTimeframe, InpATRPeriod);
      if(g_atrHandle == INVALID_HANDLE)
      {
         Print("错误：无法创建ATR指标");
         return INIT_FAILED;
      }
      Print("ATR指标初始化成功：周期=", InpATRPeriod, "，时间框架=", EnumToString(InpATRTimeframe));
   }
   
   // 解析自定义手数序列
   if(InpPositionMode == MODE_CUSTOM)
   {
      if(!ParseCustomLots(InpCustomLots))
      {
         Print("错误：自定义手数序列解析失败");
         return INIT_PARAMETERS_INCORRECT;
      }
      Print("自定义手数序列解析成功，共", g_customLotsCount, "个手数");
   }
   else
   {
      if(InpInitialLot <= 0)
      {
         Print("错误：起始手数必须大于0");
         return INIT_PARAMETERS_INCORRECT;
      }
   }
   
   // 解析自定义网格间距序列
   if(InpGridMode == GRID_CUSTOM)
   {
      if(!ParseCustomGridSteps(InpCustomGridSteps))
      {
         Print("错误：自定义间距序列解析失败");
         return INIT_PARAMETERS_INCORRECT;
      }
   }
   
   // 解析时间段配置
   if(InpEnableTimeBasedGrid && (InpGridMode == GRID_FIXED || InpGridMode == GRID_CUSTOM))
   {
      if(!ParseTimeSlots())
      {
         Print("警告：时间段配置解析失败，将使用默认网格间隔");
         g_timeSlotsValid = false;
      }
      else
      {
         Print("时间段配置解析成功");
      }
   }
   
   Print("========================================");
   Print("智能网格MT5 初始化成功");
   Print("网格模式: ", EnumToString(InpGridMode));
   Print("加仓模式: ", EnumToString(InpPositionMode));
   Print("总体盈利目标: ", InpTargetProfit > 0 ? DoubleToString(InpTargetProfit, 2) + " USD" : "不启用");
   Print("单边平均盈利目标: ", InpAvgProfitPerLot > 0 ? DoubleToString(InpAvgProfitPerLot, 2) + " USD" : "不启用");
   Print("止损金额: ", InpStopLoss > 0 ? DoubleToString(InpStopLoss, 2) + " USD" : "不启用");
   Print("回撤止盈: ", InpEnableTrailingStop ? "启用 (启动利润=" + DoubleToString(InpTrailingStartProfit,2) + " 回撤金额=" + DoubleToString(InpTrailingDrawdown,2) + ")" : "不启用");
   Print("交易方向: ", EnumToString(InpTradeDirection));
   Print("最大总持仓手数: ", InpMaxLot > 0 ? DoubleToString(InpMaxLot, 2) : "不限制");
   Print("时间控制: ", InpEnableTimeControl ? "启用 (" + InpStartTime + " - " + InpStopTime + ")" : "不启用");
   Print("时间源: ", InpUseLocalTime ? "本地时间(北京时间)" : "服务器时间");
   if(InpGridMode == GRID_FIXED)
      Print("固定网格间距: ", InpGridStep, " 点");
   else if(InpGridMode == GRID_ATR)
      Print("ATR动态网格间距: ATR周期=", InpATRPeriod, "，倍数=", InpATRMultiplier, "，最小间距=", InpGridStep, " 点");
   else
      Print("自定义网格间距序列: ", InpCustomGridSteps);
   Print("========================================");
   
   g_initialized = false;
   g_buyPendingTicket = 0;
   g_sellPendingTicket = 0;
   g_lastBuyPendingPrice = 0;
   g_lastSellPendingPrice = 0;
   g_trailingActivated = false;
   g_trailingMaxProfit = 0;
   g_todayRealizedProfit = 0; // 初始化今日平仓盈亏为0
   
   // 扫描现有持仓
   Print("扫描现有持仓...");
   UpdatePositionStatistics();
   Print("多单持仓数：", g_buyOrderCount, "，空单持仓数：", g_sellOrderCount);
   
   // 扫描现有挂单
   Print("扫描现有挂单...");
   int buyPendingCount = 0;
   int sellPendingCount = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket <= 0) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      int magic = (int)OrderGetInteger(ORDER_MAGIC);
      if(magic == InpMagicBuy)
         buyPendingCount++;
      else if(magic == InpMagicSell)
         sellPendingCount++;
   }
   Print("多单挂单数：", buyPendingCount, "，空单挂单数：", sellPendingCount);
   
   // 加载统计信息
   LoadStatistics();
   
   // 创建控制按钮
   if(InpShowButtons)
      CreateButtons();
   
   // 显示统计信息（无背景框，只有文字）
   DisplayStatistics();
   
   // === 创建居中金色水印（硬编码，放大到50号） ===
   CreateWatermark();
   
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   SaveStatistics();
   if(g_atrHandle != INVALID_HANDLE)
   {
      IndicatorRelease(g_atrHandle);
      g_atrHandle = INVALID_HANDLE;
   }
   DeleteButtons();
   DeleteWatermark(); // === 卸载时删除水印 ===
   
   // 删除所有的文字标签
   ObjectDelete(0, LBL_MAX_DRAWDOWN);
   ObjectDelete(0, LBL_MAX_PROFIT);
   ObjectDelete(0, LBL_BUY_INFO);
   ObjectDelete(0, LBL_SELL_INFO);
   ObjectDelete(0, LBL_BUY_TARGET);
   ObjectDelete(0, LBL_SELL_TARGET);
   ObjectDelete(0, LBL_ACCOUNT_INFO);
   ObjectDelete(0, LBL_TOTAL_VOLUME);
   ObjectDelete(0, LBL_GRID_STEP);
   
   ChartRedraw();
   Print("智能网格MT5已停止，原因：", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // 1. 检查时间控制（使用本地时间或服务器时间）
   if(InpEnableTimeControl && !IsWithinTradingTime())
      return;
   
   // 2. 检查每日自动重置
   CheckDailyReset();
   
   // 3. 优先处理平仓重试
   if(g_retryCount > 0)
      RetryFailedCloses();
   
   // 4. 更新持仓统计
   UpdatePositionStatistics();
   
   // 5. 更新并显示统计信息
   UpdateStatistics();
   DisplayStatistics();
   
   // 6. 处理平仓后重新开单
   if(g_justClosedAll)
   {
      g_justClosedAll = false;
      g_initialized = false;
      Print("总体平仓完成，准备重新初始化网格");
   }
   if(g_justClosedBuy)
   {
      g_justClosedBuy = false;
      ReopenAfterClose(true);
   }
   if(g_justClosedSell)
   {
      g_justClosedSell = false;
      ReopenAfterClose(false);
   }
   
   // 7. 首次初始化
   if(!g_initialized)
   {
      InitializeGrid();
      return;
   }
   
   // 8. 检查并执行加仓
   if(InpTradeDirection != DIRECTION_SHORT_ONLY)
      CheckAndAddPosition(true);
   if(InpTradeDirection != DIRECTION_LONG_ONLY)
      CheckAndAddPosition(false);
   
   // 9. 检查平仓条件
   CheckAndClosePositions();
}

//+------------------------------------------------------------------+
//| 解析自定义手数序列                                                |
//+------------------------------------------------------------------+
bool ParseCustomLots(string inputStr)
{
   ArrayResize(g_customLots, 0);
   g_customLotsCount = 0;
   if(StringLen(inputStr) == 0) return false;
   
   string parts[];
   ushort separator = StringGetCharacter(",", 0);
   int count = StringSplit(inputStr, separator, parts);
   if(count <= 0) return false;
   
   ArrayResize(g_customLots, count);
   for(int i = 0; i < count; i++)
   {
      string lotStr = parts[i];
      StringTrimLeft(lotStr);
      StringTrimRight(lotStr);
      double lot = StringToDouble(lotStr);
      if(lot <= 0) return false;
      g_customLots[i] = lot;
   }
   g_customLotsCount = count;
   
   string result = "解析的手数序列: ";
   for(int i = 0; i < g_customLotsCount; i++)
   {
      result += DoubleToString(g_customLots[i], 2);
      if(i < g_customLotsCount - 1) result += ", ";
   }
   Print(result);
   return true;
}

//+------------------------------------------------------------------+
//| 解析自定义网格间距序列（点）                                      |
//+------------------------------------------------------------------+
bool ParseCustomGridSteps(string inputStr)
{
   ArrayResize(g_customGridSteps, 0);
   g_customGridStepsCount = 0;
   if(StringLen(inputStr) == 0) return false;
   
   string parts[];
   ushort separator = StringGetCharacter(",", 0);
   int count = StringSplit(inputStr, separator, parts);
   if(count <= 0) return false;
   
   ArrayResize(g_customGridSteps, count);
   for(int i = 0; i < count; i++)
   {
      string stepStr = parts[i];
      StringTrimLeft(stepStr);
      StringTrimRight(stepStr);
      int step = (int)StringToInteger(stepStr);
      if(step <= 0) return false;
      g_customGridSteps[i] = step;
   }
   g_customGridStepsCount = count;
   
   string result = "解析的自定义间距(点): ";
   for(int i = 0; i < g_customGridStepsCount; i++)
   {
      result += IntegerToString(g_customGridSteps[i]);
      if(i < g_customGridStepsCount - 1) result += ", ";
   }
   Print(result);
   return true;
}

//+------------------------------------------------------------------+
//| 根据层数获取网格间距（点）                                        |
//+------------------------------------------------------------------+
double GetGridStepForLayer(int layerIndex)
{
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   if(InpGridMode == GRID_FIXED)
   {
      if(InpEnableTimeBasedGrid && g_timeSlotsValid)
         return GetCurrentTimeSlotGridStep() * point;
      else
         return InpGridStep * point;
   }
   else if(InpGridMode == GRID_ATR)
   {
      return GetCurrentGridStep();   // 原ATR逻辑
   }
   else // GRID_CUSTOM
   {
      if(layerIndex < g_customGridStepsCount)
         return g_customGridSteps[layerIndex] * point;
      else
         return g_customGridSteps[g_customGridStepsCount - 1] * point;
   }
}

//+------------------------------------------------------------------+
//| 根据订单索引获取手数                                              |
//+------------------------------------------------------------------+
double GetLotSize(int orderIndex)
{
   double lot = 0;
   
   switch(InpPositionMode)
   {
      case MODE_CUSTOM:
         if(orderIndex < g_customLotsCount)
            lot = g_customLots[orderIndex];
         else
            lot = g_customLots[g_customLotsCount - 1];
         break;
      case MODE_MARTINGALE:
         lot = InpInitialLot * MathPow(InpMartingaleMultiplier, orderIndex);
         break;
      case MODE_INCREMENT:
         lot = InpInitialLot + (InpIncrementValue * orderIndex);
         break;
   }
   
   return NormalizeLot(lot);
}

//+------------------------------------------------------------------+
//| 标准化手数                                                        |
//+------------------------------------------------------------------+
double NormalizeLot(double lot)
{
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   
   lot = MathMax(minLot, MathMin(maxLot, lot));
   lot = MathRound(lot / lotStep) * lotStep;
   return lot;
}

//+------------------------------------------------------------------+
//| 更新持仓统计                                                      |
//+------------------------------------------------------------------+
void UpdatePositionStatistics()
{
   g_buyOrderCount = 0;
   g_sellOrderCount = 0;
   
   double highestBuyPrice = 0;
   double lowestSellPrice = DBL_MAX;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      int magic = (int)PositionGetInteger(POSITION_MAGIC);
      ENUM_POSITION_TYPE posType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      
      if(magic == InpMagicBuy && posType == POSITION_TYPE_BUY)
      {
         g_buyOrderCount++;
         if(openPrice > highestBuyPrice) highestBuyPrice = openPrice;
      }
      else if(magic == InpMagicSell && posType == POSITION_TYPE_SELL)
      {
         g_sellOrderCount++;
         if(openPrice < lowestSellPrice) lowestSellPrice = openPrice;
      }
   }
   
   g_lastBuyPrice = (highestBuyPrice > 0) ? highestBuyPrice : 0;
   g_lastSellPrice = (lowestSellPrice < DBL_MAX) ? lowestSellPrice : 0;
}

//+------------------------------------------------------------------+
//| 统计挂单数量                                                      |
//+------------------------------------------------------------------+
int CountPendingOrders(int magic)
{
   int count = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket <= 0) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      if(OrderGetInteger(ORDER_MAGIC) == magic) count++;
   }
   return count;
}

//+------------------------------------------------------------------+
//| 初始化网格                                                        |
//+------------------------------------------------------------------+
void InitializeGrid()
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double gridStepPrice = GetGridStepForLayer(0);   // 首层间距
   
   Print("========================================");
   Print("开始初始化网格");
   Print("当前多单持仓数：", g_buyOrderCount);
   Print("当前空单持仓数：", g_sellOrderCount);
   
   // 扫描现有挂单，恢复挂单状态
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket <= 0) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      int magic = (int)OrderGetInteger(ORDER_MAGIC);
      double orderPrice = OrderGetDouble(ORDER_PRICE_OPEN);
      
      if(magic == InpMagicBuy)
      {
         g_buyPendingTicket = ticket;
         g_lastBuyPendingPrice = orderPrice;
         Print("发现现有多单挂单：ticket=", ticket, "，价格=", orderPrice);
      }
      else if(magic == InpMagicSell)
      {
         g_sellPendingTicket = ticket;
         g_lastSellPendingPrice = orderPrice;
         Print("发现现有空单挂单：ticket=", ticket, "，价格=", orderPrice);
      }
   }
   
   double firstLot = GetLotSize(0);
   
   // 多单方向
   if(InpTradeDirection != DIRECTION_SHORT_ONLY)
   {
      if(g_buyOrderCount == 0 && g_buyPendingTicket == 0)
      {
         double buyPrice = ask + gridStepPrice;
         ulong ticket = PlacePendingOrderWithTicket(ORDER_TYPE_BUY_STOP, firstLot, buyPrice, InpMagicBuy);
         if(ticket > 0)
         {
            g_buyPendingTicket = ticket;
            g_lastBuyPendingPrice = buyPrice;
            Print("初始化：挂多单（BUY STOP），手数=", firstLot, "，价格=", buyPrice, "（现价上方）");
         }
      }
      else if(g_buyPendingTicket > 0)
         Print("多单方向已有挂单，跳过");
      else
         Print("多单方向已有持仓，跳过初始挂单");
   }
   
   // 空单方向
   if(InpTradeDirection != DIRECTION_LONG_ONLY)
   {
      if(g_sellOrderCount == 0 && g_sellPendingTicket == 0)
      {
         double sellPrice = bid - gridStepPrice;
         ulong ticket = PlacePendingOrderWithTicket(ORDER_TYPE_SELL_STOP, firstLot, sellPrice, InpMagicSell);
         if(ticket > 0)
         {
            g_sellPendingTicket = ticket;
            g_lastSellPendingPrice = sellPrice;
            Print("初始化：挂空单（SELL STOP），手数=", firstLot, "，价格=", sellPrice, "（现价下方）");
         }
      }
      else if(g_sellPendingTicket > 0)
         Print("空单方向已有挂单，跳过");
      else
         Print("空单方向已有持仓，跳过初始挂单");
   }
   
   bool buyReady = (InpTradeDirection == DIRECTION_SHORT_ONLY) || (g_buyOrderCount > 0 || g_buyPendingTicket > 0);
   bool sellReady = (InpTradeDirection == DIRECTION_LONG_ONLY) || (g_sellOrderCount > 0 || g_sellPendingTicket > 0);
   
   if(buyReady && sellReady)
   {
      g_initialized = true;
      Print("网格初始化完成");
   }
   else
      Print("网格初始化未完成，等待下一个tick");
   Print("========================================");
}

//+------------------------------------------------------------------+
//| 检查并加仓                                                        |
//+------------------------------------------------------------------+
void CheckAndAddPosition(bool isBuy)
{
   double gridStepPrice = GetGridStepForLayer(isBuy ? g_buyOrderCount : g_sellOrderCount);
   double currentPrice = isBuy ? SymbolInfoDouble(_Symbol, SYMBOL_ASK) : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   double filledPrices[];
   int filledCount = 0;
   double totalAllVolume = 0;
   int targetMagic = isBuy ? InpMagicBuy : InpMagicSell;
   ENUM_POSITION_TYPE targetType = isBuy ? POSITION_TYPE_BUY : POSITION_TYPE_SELL;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      
      int magic = (int)PositionGetInteger(POSITION_MAGIC);
      ENUM_POSITION_TYPE posType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      double volume = PositionGetDouble(POSITION_VOLUME);
      
      // 统计多空所有持仓的总手数
      if(magic == InpMagicBuy || magic == InpMagicSell)
         totalAllVolume += volume;
         
      if(magic == targetMagic && posType == targetType)
      {
         ArrayResize(filledPrices, filledCount + 1);
         filledPrices[filledCount] = openPrice;
         filledCount++;
      }
   }
   
   // 没有持仓，初始挂单
   if(filledCount == 0)
   {
      ulong pendingTicket = isBuy ? g_buyPendingTicket : g_sellPendingTicket;
      double targetPrice = isBuy ? (currentPrice + gridStepPrice) : (currentPrice - gridStepPrice);
      
      if(pendingTicket > 0 && OrderSelect(pendingTicket))
      {
         double currentPendingPrice = OrderGetDouble(ORDER_PRICE_OPEN);
         double currentDistance = MathAbs(currentPendingPrice - currentPrice);
         double newDistance = MathAbs(targetPrice - currentPrice);
         if(newDistance < currentDistance)
         {
            if(ModifyPendingOrder(pendingTicket, targetPrice))
            {
               if(isBuy) g_lastBuyPendingPrice = targetPrice;
               else g_lastSellPendingPrice = targetPrice;
               Print((isBuy ? "多单" : "空单"), "初始挂单ATR调整：",
                     "旧价格=", currentPendingPrice, "，新价格=", targetPrice,
                     "，现价=", currentPrice, "，距离从", currentDistance, "缩小到", newDistance);
            }
         }
         return;
      }
      
      double newLot = GetLotSize(0);
      ENUM_ORDER_TYPE orderType = isBuy ? ORDER_TYPE_BUY_STOP : ORDER_TYPE_SELL_STOP;
      ulong newTicket = PlacePendingOrderWithTicket(orderType, newLot, targetPrice, targetMagic);
      if(newTicket > 0)
      {
         if(isBuy) { g_buyPendingTicket = newTicket; g_lastBuyPendingPrice = targetPrice; }
         else      { g_sellPendingTicket = newTicket; g_lastSellPendingPrice = targetPrice; }
      }
      return;
   }
   
   // 有持仓，计算最高/最低
   ArraySort(filledPrices);
   double highestFilled = filledPrices[filledCount - 1];
   double lowestFilled = filledPrices[0];
   
   double trendPrice, counterPrice;
   if(isBuy)
   {
      trendPrice = highestFilled + gridStepPrice;
      counterPrice = lowestFilled - gridStepPrice;
   }
   else
   {
      trendPrice = lowestFilled - gridStepPrice;
      counterPrice = highestFilled + gridStepPrice;
   }
   
   bool currentState = isBuy ? g_buyCounterTrendState : g_sellCounterTrendState;
   bool newState = currentState;
   double targetPrice = 0;
   bool shouldPlaceOrder = false;
   
   if(!currentState)
   {
      targetPrice = trendPrice;
      shouldPlaceOrder = true;
      bool shouldSwitchToCounter = false;
      if(isBuy)
      {
         if(currentPrice < lowestFilled - gridStepPrice - InpPendingMoveBuffer)
            shouldSwitchToCounter = true;
      }
      else
      {
         if(currentPrice > highestFilled + gridStepPrice + InpPendingMoveBuffer)
            shouldSwitchToCounter = true;
      }
      if(shouldSwitchToCounter)
      {
         newState = true;
         targetPrice = counterPrice;
         Print((isBuy ? "多单" : "空单"), "状态切换：顺势 → 逆势，现价=", currentPrice,
               "，最高价=", highestFilled, "，最低价=", lowestFilled);
      }
   }
   else
   {
      targetPrice = counterPrice;
      shouldPlaceOrder = true;
      bool shouldSwitchToTrend = false;
      if(isBuy)
      {
         if(currentPrice >= highestFilled) shouldSwitchToTrend = true;
      }
      else
      {
         if(currentPrice <= lowestFilled) shouldSwitchToTrend = true;
      }
      if(shouldSwitchToTrend)
      {
         newState = false;
         targetPrice = trendPrice;
         Print((isBuy ? "多单" : "空单"), "状态切换：逆势 → 顺势，现价=", currentPrice,
               "，最高价=", highestFilled, "，最低价=", lowestFilled);
      }
   }
   
   if(isBuy) g_buyCounterTrendState = newState;
   else      g_sellCounterTrendState = newState;
   
   bool priceValid = false;
   if(isBuy) priceValid = (targetPrice > currentPrice);
   else      priceValid = (targetPrice < currentPrice);
   
   if(!priceValid)
   {
      ulong pendingTicket = isBuy ? g_buyPendingTicket : g_sellPendingTicket;
      if(pendingTicket > 0)
      {
         DeletePendingOrderByTicket(pendingTicket);
         if(isBuy) { g_buyPendingTicket = 0; g_lastBuyPendingPrice = 0; }
         else      { g_sellPendingTicket = 0; g_lastSellPendingPrice = 0; }
      }
      return;
   }
   
   for(int i = 0; i < filledCount; i++)
   {
      if(MathAbs(targetPrice - filledPrices[i]) < gridStepPrice * 0.9)
         return;
   }
   
   ulong pendingTicket = isBuy ? g_buyPendingTicket : g_sellPendingTicket;
   
   if(pendingTicket > 0)
   {
      if(OrderSelect(pendingTicket))
      {
         double currentPendingPrice = OrderGetDouble(ORDER_PRICE_OPEN);
         double priceDiff = MathAbs(currentPendingPrice - currentPrice);
         
         if(priceDiff >= gridStepPrice + InpPendingMoveBuffer)
         {
            int gridCount = (int)((priceDiff - InpPendingMoveBuffer) / gridStepPrice);
            if(gridCount < 1) gridCount = 1;
            double newPrice;
            if(isBuy)
            {
               if(currentPendingPrice > currentPrice)
                  newPrice = currentPendingPrice - gridStepPrice * gridCount;
               else
                  newPrice = currentPendingPrice + gridStepPrice * gridCount;
            }
            else
            {
               if(currentPendingPrice < currentPrice)
                  newPrice = currentPendingPrice + gridStepPrice * gridCount;
               else
                  newPrice = currentPendingPrice - gridStepPrice * gridCount;
            }
            
            bool valid = false;
            if(isBuy) valid = (newPrice > currentPrice);
            else      valid = (newPrice < currentPrice);
            
            if(valid)
            {
               double currentDistance = MathAbs(currentPendingPrice - currentPrice);
               double newDistance = MathAbs(newPrice - currentPrice);
               if(newDistance > currentDistance) valid = false;
            }
            
            if(valid && filledCount > 0)
            {
               double minDistance = DBL_MAX;
               for(int i = 0; i < filledCount; i++)
               {
                  double distance = MathAbs(newPrice - filledPrices[i]);
                  if(distance < minDistance) minDistance = distance;
               }
               if(minDistance < gridStepPrice * 0.9) valid = false;
            }
            
            if(valid)
            {
               Print((isBuy ? "多单" : "空单"), "挂单移动：",
                     newState ? "逆势单" : "顺势单",
                     "，当前挂单=", currentPendingPrice, 
                     "，新位置=", newPrice,
                     "，现价=", currentPrice,
                     "，距离=", priceDiff,
                     "，移动网格数=", gridCount);
               if(ModifyPendingOrder(pendingTicket, newPrice))
               {
                  if(isBuy) g_lastBuyPendingPrice = newPrice;
                  else      g_lastSellPendingPrice = newPrice;
               }
            }
         }
      }
      else
      {
         if(isBuy) { g_buyPendingTicket = 0; g_lastBuyPendingPrice = 0; }
         else      { g_sellPendingTicket = 0; g_lastSellPendingPrice = 0; }
      }
   }
   
   if(pendingTicket == 0 && shouldPlaceOrder)
   {
      bool priceValid = true;
      if(filledCount > 0)
      {
         double minDistance = DBL_MAX;
         for(int i = 0; i < filledCount; i++)
         {
            double distance = MathAbs(targetPrice - filledPrices[i]);
            if(distance < minDistance) minDistance = distance;
         }
         if(minDistance < gridStepPrice * 0.9)
         {
            priceValid = false;
            Print((isBuy ? "多单" : "空单"), "挂单价格太接近已成交订单，跳过：",
                  "目标价格=", targetPrice, "，最小距离=", minDistance, "，网格=", gridStepPrice);
         }
      }
      
      if(priceValid)
      {
         int orderCount = isBuy ? g_buyOrderCount : g_sellOrderCount;
         double newLot = GetLotSize(orderCount);
         
         // 最大总持仓手数限制
         if(InpMaxLot > 0)
         {
            if(totalAllVolume + newLot > InpMaxLot)
            {
               Print((isBuy ? "多单" : "空单"), "加仓被拒绝：总持仓 ", DoubleToString(totalAllVolume, 2),
                     " + 新加仓 ", DoubleToString(newLot, 2), " > 最大总持仓手数 ", DoubleToString(InpMaxLot, 2));
               return;
            }
         }
         
         ENUM_ORDER_TYPE orderType = isBuy ? ORDER_TYPE_BUY_STOP : ORDER_TYPE_SELL_STOP;
         
         ulong newTicket = PlacePendingOrderWithTicket(orderType, newLot, targetPrice, targetMagic);
         if(newTicket > 0)
         {
            if(isBuy) { g_buyPendingTicket = newTicket; g_lastBuyPendingPrice = targetPrice; }
            else      { g_sellPendingTicket = newTicket; g_lastSellPendingPrice = targetPrice; }
            Print((isBuy ? "多单" : "空单"), "创建挂单：",
                  newState ? "逆势单" : "顺势单",
                  "，价格=", targetPrice);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| 开仓函数                                                          |
//+------------------------------------------------------------------+
bool OpenPosition(ENUM_ORDER_TYPE orderType, double lot, int magic)
{
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   
   request.action = TRADE_ACTION_DEAL;
   request.symbol = _Symbol;
   request.volume = lot;
   request.type = orderType;
   request.magic = magic;
   request.comment = InpComment;
   request.deviation = 10;
   
   int filling = (int)SymbolInfoInteger(_Symbol, SYMBOL_FILLING_MODE);
   if((filling & SYMBOL_FILLING_IOC) == SYMBOL_FILLING_IOC)
      request.type_filling = ORDER_FILLING_IOC;
   else if((filling & SYMBOL_FILLING_FOK) == SYMBOL_FILLING_FOK)
      request.type_filling = ORDER_FILLING_FOK;
   else
      request.type_filling = ORDER_FILLING_RETURN;
   
   if(orderType == ORDER_TYPE_BUY)
      request.price = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   else
      request.price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   request.sl = 0;
   request.tp = 0;
   
   if(!OrderSend(request, result))
   {
      Print("开仓失败：错误", GetLastError(), "，返回码=", result.retcode);
      return false;
   }
   
   if(result.retcode == TRADE_RETCODE_DONE || result.retcode == TRADE_RETCODE_PLACED)
      return true;
   else
   {
      Print("开仓未成功：返回码=", result.retcode, "，", result.comment);
      return false;
   }
}

//+------------------------------------------------------------------+
//| 挂单函数（返回ticket）                                            |
//+------------------------------------------------------------------+
ulong PlacePendingOrderWithTicket(ENUM_ORDER_TYPE orderType, double lot, double price, int magic)
{
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   
   request.action = TRADE_ACTION_PENDING;
   request.symbol = _Symbol;
   request.volume = lot;
   request.type = orderType;
   request.price = NormalizeDouble(price, _Digits);
   request.magic = magic;
   request.comment = InpComment;
   request.type_filling = ORDER_FILLING_RETURN;
   request.sl = 0;
   request.tp = 0;
   
   double currentAsk = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double currentBid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   if(!OrderSend(request, result))
   {
      Print("挂单失败：类型=", EnumToString(orderType), "，目标价格=", price, 
            "，现价Ask=", currentAsk, "，Bid=", currentBid, 
            "，错误=", GetLastError(), "，返回码=", result.retcode, "，", result.comment);
      return 0;
   }
   
   if(result.retcode == TRADE_RETCODE_DONE || result.retcode == TRADE_RETCODE_PLACED)
      return result.order;
   else
   {
      Print("挂单未成功：类型=", EnumToString(orderType), "，目标价格=", price, 
            "，现价Ask=", currentAsk, "，Bid=", currentBid, 
            "，返回码=", result.retcode, "，", result.comment);
      return 0;
   }
}

//+------------------------------------------------------------------+
//| 删除指定ticket的挂单                                              |
//+------------------------------------------------------------------+
bool DeletePendingOrderByTicket(ulong ticket)
{
   if(!OrderSelect(ticket)) return true;
   
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   request.action = TRADE_ACTION_REMOVE;
   request.order = ticket;
   
   if(OrderSend(request, result)) return true;
   else
   {
      Print("删除挂单失败：", ticket, "，错误=", GetLastError());
      return false;
   }
}

//+------------------------------------------------------------------+
//| 修改挂单价格                                                      |
//+------------------------------------------------------------------+
bool ModifyPendingOrder(ulong ticket, double newPrice)
{
   if(!OrderSelect(ticket))
   {
      Print("无法选择挂单：", ticket);
      return false;
   }
   
   ENUM_ORDER_TYPE orderType = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
   double currentPrice = OrderGetDouble(ORDER_PRICE_OPEN);
   double volume = OrderGetDouble(ORDER_VOLUME_CURRENT);
   
   if(MathAbs(currentPrice - newPrice) < 0.00001) return true;
   
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   request.action = TRADE_ACTION_MODIFY;
   request.order = ticket;
   request.price = NormalizeDouble(newPrice, _Digits);
   request.type = orderType;
   request.volume = volume;
   request.sl = 0;
   request.tp = 0;
   request.type_time = ORDER_TIME_GTC;
   
   if(!OrderSend(request, result))
   {
      Print("修改挂单失败：ticket=", ticket, "，错误=", GetLastError(), "，返回码=", result.retcode, "，", result.comment);
      return false;
   }
   
   if(result.retcode == TRADE_RETCODE_DONE || result.retcode == TRADE_RETCODE_PLACED)
   {
      Print("修改挂单成功：ticket=", ticket, "，", EnumToString(orderType), 
            "，旧价格=", currentPrice, "，新价格=", newPrice);
      return true;
   }
   else
   {
      Print("修改挂单未成功：返回码=", result.retcode, "，", result.comment);
      return false;
   }
}

//+------------------------------------------------------------------+
//| 检查平仓条件                                                      |
//+------------------------------------------------------------------+
void CheckAndClosePositions()
{
   double totalProfit = CalculateTotalProfit();
   
   // 回撤止盈
   if(InpEnableTrailingStop)
   {
      if(!g_trailingActivated)
      {
         if(totalProfit >= InpTrailingStartProfit)
         {
            g_trailingActivated = true;
            g_trailingMaxProfit = totalProfit;
            Print("回撤止盈已激活，当前利润=", DoubleToString(totalProfit, 2), " USD");
         }
      }
      else
      {
         if(totalProfit > g_trailingMaxProfit) g_trailingMaxProfit = totalProfit;
         if(g_trailingMaxProfit - totalProfit >= InpTrailingDrawdown)
         {
            Print("========================================");
            Print("回撤止盈触发：最高利润=", DoubleToString(g_trailingMaxProfit, 2), 
                  " 当前利润=", DoubleToString(totalProfit, 2), 
                  " 回撤=", DoubleToString(g_trailingMaxProfit - totalProfit, 2), " USD");
            Print("开始平仓所有持仓");
            Print("========================================");
            CloseAllPositions();
            g_justClosedAll = true;
            g_trailingActivated = false;
            g_trailingMaxProfit = 0;
            return;
         }
      }
   }
   
   // 止损
   if(InpStopLoss > 0)
   {
      if(totalProfit <= -InpStopLoss)
      {
         Print("========================================");
         Print("触发止损：当前亏损=", DoubleToString(totalProfit, 2), " USD");
         Print("止损线=", DoubleToString(-InpStopLoss, 2), " USD");
         Print("开始平仓所有持仓");
         Print("========================================");
         CloseAllPositions();
         g_justClosedAll = true;
         g_trailingActivated = false;
         g_trailingMaxProfit = 0;
         return;
      }
   }
   
   // 总体盈利
   if(InpTargetProfit > 0)
   {
      int totalOrders = g_buyOrderCount + g_sellOrderCount;
      if(totalOrders >= InpTargetProfitMinOrders)
      {
         if(totalProfit >= InpTargetProfit)
         {
            Print("========================================");
            Print("总体盈利达到目标：", DoubleToString(totalProfit, 2), " USD");
            Print("总订单数：", totalOrders, "（>= ", InpTargetProfitMinOrders, "）");
            Print("开始平仓所有持仓");
            Print("========================================");
            CloseAllPositions();
            g_justClosedAll = true;
            g_trailingActivated = false;
            g_trailingMaxProfit = 0;
            return;
         }
      }
   }
   
   // 单边平均盈利
   if(InpAvgProfitPerLot > 0)
   {
      CheckAndCloseSide(InpMagicBuy, POSITION_TYPE_BUY, "多单");
      CheckAndCloseSide(InpMagicSell, POSITION_TYPE_SELL, "空单");
   }
}

//+------------------------------------------------------------------+
//| 检查并平仓单边                                                    |
//+------------------------------------------------------------------+
void CheckAndCloseSide(int magic, ENUM_POSITION_TYPE posType, string sideName)
{
   double totalProfit = 0;
   double totalVolume = 0;
   int count = 0;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) == magic && 
         PositionGetInteger(POSITION_TYPE) == posType)
      {
         totalProfit += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
         totalVolume += PositionGetDouble(POSITION_VOLUME);
         count++;
      }
   }
   
   if(count > 0 && totalVolume > 0)
   {
      double avgProfitPerLot = totalProfit / totalVolume;
      if(avgProfitPerLot >= InpAvgProfitPerLot)
      {
         Print("========================================");
         Print(sideName, "平均每手盈利达到目标：", DoubleToString(avgProfitPerLot, 2), " USD/手");
         Print("总盈利：", DoubleToString(totalProfit, 2), " USD，总手数：", DoubleToString(totalVolume, 2), "，订单数：", count);
         Print("开始平仓", sideName);
         Print("========================================");
         ClosePositionsByMagic(magic);
         if(magic == InpMagicBuy) g_justClosedBuy = true;
         else if(magic == InpMagicSell) g_justClosedSell = true;
      }
   }
}

//+------------------------------------------------------------------+
//| 计算总盈利                                                        |
//+------------------------------------------------------------------+
double CalculateTotalProfit()
{
   double totalProfit = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      int magic = (int)PositionGetInteger(POSITION_MAGIC);
      if(magic == InpMagicBuy || magic == InpMagicSell)
         totalProfit += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
   }
   return totalProfit;
}

//+------------------------------------------------------------------+
//| 平仓所有持仓                                                      |
//+------------------------------------------------------------------+
void CloseAllPositions()
{
   int closedCount = 0;
   int failedCount = 0;
   
   DeletePendingOrders(InpMagicBuy);
   DeletePendingOrders(InpMagicSell);
   
   g_buyPendingTicket = 0;
   g_sellPendingTicket = 0;
   g_lastBuyPendingPrice = 0;
   g_lastSellPendingPrice = 0;
   g_buyOrderCount = 0;
   g_sellOrderCount = 0;
   g_lastBuyPrice = 0;
   g_lastSellPrice = 0;
   g_trailingActivated = false;
   g_trailingMaxProfit = 0;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      int magic = (int)PositionGetInteger(POSITION_MAGIC);
      if(magic == InpMagicBuy || magic == InpMagicSell)
      {
         if(ClosePositionAsync(ticket)) closedCount++;
         else { failedCount++; AddToRetryList(ticket); }
      }
   }
   
   Print("已发送", closedCount, "个平仓请求，所有状态已重置");
   if(failedCount > 0) Print("有", failedCount, "个平仓请求失败，已加入重试列表");
}

//+------------------------------------------------------------------+
//| 根据魔术号平仓                                                    |
//+------------------------------------------------------------------+
void ClosePositionsByMagic(int magic)
{
   int closedCount = 0;
   int failedCount = 0;
   
   DeletePendingOrders(magic);
   
   if(magic == InpMagicBuy)
   {
      g_buyPendingTicket = 0;
      g_lastBuyPendingPrice = 0;
      g_buyOrderCount = 0;
      g_lastBuyPrice = 0;
   }
   else if(magic == InpMagicSell)
   {
      g_sellPendingTicket = 0;
      g_lastSellPendingPrice = 0;
      g_sellOrderCount = 0;
      g_lastSellPrice = 0;
   }
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) == magic)
      {
         if(ClosePositionAsync(ticket)) closedCount++;
         else { failedCount++; AddToRetryList(ticket); }
      }
   }
   
   Print("已发送", closedCount, "个平仓请求（魔术号=", magic, "），状态已重置");
   if(failedCount > 0) Print("有", failedCount, "个平仓请求失败，已加入重试列表");
}

//+------------------------------------------------------------------+
//| 删除挂单                                                          |
//+------------------------------------------------------------------+
void DeletePendingOrders(int magic)
{
   int deletedCount = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket <= 0) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      if(OrderGetInteger(ORDER_MAGIC) == magic)
      {
         MqlTradeRequest request = {};
         MqlTradeResult result = {};
         request.action = TRADE_ACTION_REMOVE;
         request.order = ticket;
         if(OrderSend(request, result)) deletedCount++;
         else Print("删除挂单失败：", ticket, "，错误=", GetLastError());
      }
   }
   if(deletedCount > 0) Print("已删除", deletedCount, "个挂单（魔术号=", magic, "）");
}

//+------------------------------------------------------------------+
//| 异步平仓单个持仓                                                  |
//+------------------------------------------------------------------+
bool ClosePositionAsync(ulong ticket)
{
   if(!PositionSelectByTicket(ticket))
   {
      Print("无法选择持仓：", ticket);
      return false;
   }
   
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   request.action = TRADE_ACTION_DEAL;
   request.position = ticket;
   request.symbol = PositionGetString(POSITION_SYMBOL);
   request.volume = PositionGetDouble(POSITION_VOLUME);
   request.deviation = 10;
   request.magic = (int)PositionGetInteger(POSITION_MAGIC);
   
   int filling = (int)SymbolInfoInteger(request.symbol, SYMBOL_FILLING_MODE);
   if((filling & SYMBOL_FILLING_IOC) == SYMBOL_FILLING_IOC)
      request.type_filling = ORDER_FILLING_IOC;
   else if((filling & SYMBOL_FILLING_FOK) == SYMBOL_FILLING_FOK)
      request.type_filling = ORDER_FILLING_FOK;
   else
      request.type_filling = ORDER_FILLING_RETURN;
   
   ENUM_POSITION_TYPE posType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
   if(posType == POSITION_TYPE_BUY)
   {
      request.type = ORDER_TYPE_SELL;
      request.price = SymbolInfoDouble(request.symbol, SYMBOL_BID);
   }
   else
   {
      request.type = ORDER_TYPE_BUY;
      request.price = SymbolInfoDouble(request.symbol, SYMBOL_ASK);
   }
   
   if(!OrderSendAsync(request, result))
   {
      Print("异步平仓失败：错误", GetLastError(), "，持仓=", ticket);
      return false;
   }
   return true;
}

//+------------------------------------------------------------------+
//| 添加到重试列表                                                    |
//+------------------------------------------------------------------+
void AddToRetryList(ulong ticket)
{
   for(int i = 0; i < g_retryCount; i++)
      if(g_retryCloseTickets[i] == ticket) return;
   
   ArrayResize(g_retryCloseTickets, g_retryCount + 1);
   g_retryCloseTickets[g_retryCount] = ticket;
   g_retryCount++;
}

//+------------------------------------------------------------------+
//| 重试失败的平仓                                                    |
//+------------------------------------------------------------------+
void RetryFailedCloses()
{
   if(g_retryCount <= 0) return;
   Print("正在重试", g_retryCount, "个失败的平仓请求...");
   
   ulong tempTickets[];
   int tempCount = g_retryCount;
   ArrayResize(tempTickets, tempCount);
   for(int i = 0; i < tempCount; i++) tempTickets[i] = g_retryCloseTickets[i];
   
   ArrayResize(g_retryCloseTickets, 0);
   g_retryCount = 0;
   
   int successCount = 0;
   for(int i = 0; i < tempCount; i++)
   {
      ulong ticket = tempTickets[i];
      if(!PositionSelectByTicket(ticket))
      {
         Print("持仓", ticket, "已不存在，跳过");
         successCount++;
         continue;
      }
      if(ClosePositionAsync(ticket)) successCount++;
      else AddToRetryList(ticket);
   }
   Print("重试完成：成功", successCount, "个，失败", g_retryCount, "个");
}

//+------------------------------------------------------------------+
//| 平仓后重新开单                                                    |
//+------------------------------------------------------------------+
void ReopenAfterClose(bool isBuy)
{
   DeletePendingOrders(isBuy ? InpMagicBuy : InpMagicSell);
   if(isBuy)
   {
      g_buyPendingTicket = 0;
      g_lastBuyPendingPrice = 0;
      g_buyOrderCount = 0;
      g_lastBuyPrice = 0;
   }
   else
   {
      g_sellPendingTicket = 0;
      g_lastSellPendingPrice = 0;
      g_sellOrderCount = 0;
      g_lastSellPrice = 0;
   }
   Print(isBuy ? "多单" : "空单", "平仓完成，状态已重置，等待重新挂单");
}

//+------------------------------------------------------------------+
//| 交易事件处理（精准捕捉平仓成交，用于计算今日盈收）                |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction& trans,
                        const MqlTradeRequest& request,
                        const MqlTradeResult& result)
{
   // 1. 精准捕捉平仓成交事件
   if(trans.type == TRADE_TRANSACTION_DEAL_ADD)
   {
      ulong dealTicket = trans.deal;
      if(HistoryDealSelect(dealTicket))
      {
         long dealEntry = HistoryDealGetInteger(dealTicket, DEAL_ENTRY);
         // DEAL_ENTRY_OUT 代表平仓离场
         if(dealEntry == DEAL_ENTRY_OUT)
         {
            double dealProfit = HistoryDealGetDouble(dealTicket, DEAL_PROFIT);
            double dealSwap   = HistoryDealGetDouble(dealTicket, DEAL_SWAP);
            double dealCommission = HistoryDealGetDouble(dealTicket, DEAL_COMMISSION);
            
            int magic = (int)HistoryDealGetInteger(dealTicket, DEAL_MAGIC);
            // 只记录本EA管理的多单或空单平仓
            if(magic == InpMagicBuy || magic == InpMagicSell)
            {
               double netProfit = dealProfit + dealSwap - dealCommission;
               g_todayRealizedProfit += netProfit;
               
               Print("平仓记录：", DoubleToString(netProfit, 2), " USD，今日累计平仓：", DoubleToString(g_todayRealizedProfit, 2), " USD");
            }
         }
      }
   }
   
   // 2. 原有的失败重试逻辑保持不变
   if(trans.type == TRADE_TRANSACTION_REQUEST)
   {
      if(result.retcode == TRADE_RETCODE_DONE)
      {
         // 执行成功
      }
      else if(result.retcode != 0 && result.retcode != TRADE_RETCODE_DONE)
      {
         if(request.action == TRADE_ACTION_DEAL && request.position > 0)
         {
            Print("异步平仓失败，返回码：", result.retcode, "，描述：", result.comment);
            AddToRetryList(request.position);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| 创建控制按钮（固定在底部上方，绝对可靠）                          |
//+------------------------------------------------------------------+
void CreateButtons()
{
   long chartID = ChartID();
   
   // === 1. 创建按钮背景底板 ===
   if(ObjectFind(chartID, PANEL_BTNS_RECT) < 0)
   {
      ObjectCreate(chartID, PANEL_BTNS_RECT, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_CORNER, CORNER_LEFT_LOWER);
      ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_BACK, false); // 保证在图表K线之上
      ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_HIDDEN, true);
   }
   // 永远固定在距离底部 70 像素的位置（刚好在MT5订单列表的上方，绝不会被遮挡）
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_XDISTANCE, 10);
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_YDISTANCE, 70);
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_XSIZE, 530);
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_YSIZE, 40);
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_BGCOLOR, C'15,15,25');
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_BORDER_COLOR, C'0,200,255');
   ObjectSetInteger(chartID, PANEL_BTNS_RECT, OBJPROP_WIDTH, 1);
   
   // === 2. 固定排布4个按钮 ===
   string btnNames[] = {BTN_CLOSE_BUY, BTN_CLOSE_SELL, BTN_CLOSE_ALL, BTN_RESET_STATS};
   string btnTexts[] = {"平多单", "平空单", "全部平仓", "重置统计"};
   color btnColors[] = {C'40,100,200', clrTomato, C'40,160,80', C'220,140,0'};
   
   int btnW = 120;
   int gap = 8;
   
   for(int i = 0; i < 4; i++)
   {
      if(!ObjectCreate(chartID, btnNames[i], OBJ_BUTTON, 0, 0, 0))
         Print("创建按钮失败：", btnNames[i]);
         
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_CORNER, CORNER_LEFT_LOWER);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_XDISTANCE, 15 + i * (btnW + gap));
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_YDISTANCE, 75);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_XSIZE, btnW);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_YSIZE, 30);
      ObjectSetString(chartID, btnNames[i], OBJPROP_TEXT, btnTexts[i]);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_COLOR, clrWhite);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_BGCOLOR, btnColors[i]);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_BORDER_COLOR, clrBlack);
      ObjectSetInteger(chartID, btnNames[i], OBJPROP_FONTSIZE, 10);
   }
   
   ChartRedraw();
   Print("控制按钮已固定重建");
}

//+------------------------------------------------------------------+
//| 删除控制按钮                                                      |
//+------------------------------------------------------------------+
void DeleteButtons()
{
   long chartID = ChartID();
   ObjectDelete(chartID, BTN_CLOSE_BUY);
   ObjectDelete(chartID, BTN_CLOSE_SELL);
   ObjectDelete(chartID, BTN_CLOSE_ALL);
   ObjectDelete(chartID, BTN_RESET_STATS);
   ObjectDelete(chartID, PANEL_BTNS_RECT);
   ChartRedraw();
}

//+------------------------------------------------------------------+
//| 更新统计信息                                                      |
//+------------------------------------------------------------------+
void UpdateStatistics()
{
   double currentProfit = CalculateTotalProfit();
   // 真正的今日总盈亏 = 今日累计已平仓盈亏 + 当前持仓浮盈
   g_todayProfit = g_todayRealizedProfit + currentProfit;
   
   if(currentProfit < g_maxDrawdown) g_maxDrawdown = currentProfit;
   if(currentProfit > g_maxProfit) g_maxProfit = currentProfit;   // 历史最大浮盈保留
}

//+------------------------------------------------------------------+
//| 显示统计信息（【无背景框，纯文字】版）                            |
//+------------------------------------------------------------------+
void DisplayStatistics()
{
   long chartID = ChartID();
   int fontSize = 12; // 字体 12 号
   
   int labelX = InpPanelXDistance;
   int labelY = InpPanelYDistance;
   int lineSpacing = LBL_Y_SPACING; // 间距 26
   int lineNum = 0;

   // --- 获取数据 ---
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   
   double totalVolumeAll = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      int magic = (int)PositionGetInteger(POSITION_MAGIC);
      if(magic == InpMagicBuy || magic == InpMagicSell)
         totalVolumeAll += PositionGetDouble(POSITION_VOLUME);
   }
   
   double currentGridPoint = GetCurrentGridStep() / SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   // 1. 显示账户余额/净值 (去除了 USD)
   if(ObjectFind(chartID, LBL_ACCOUNT_INFO) < 0)
   {
      ObjectCreate(chartID, LBL_ACCOUNT_INFO, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_ACCOUNT_INFO, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_ACCOUNT_INFO, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_ACCOUNT_INFO, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_ACCOUNT_INFO, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_ACCOUNT_INFO, OBJPROP_COLOR, clrWhite);
   ObjectSetInteger(chartID, LBL_ACCOUNT_INFO, OBJPROP_FONTSIZE, fontSize);
   ObjectSetString(chartID, LBL_ACCOUNT_INFO, OBJPROP_TEXT, "余额: " + DoubleToString(balance, 2) + "  |  净值: " + DoubleToString(equity, 2));
   lineNum++;
   
   // 2. 显示总持仓 / 最大手数
   if(ObjectFind(chartID, LBL_TOTAL_VOLUME) < 0)
   {
      ObjectCreate(chartID, LBL_TOTAL_VOLUME, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_TOTAL_VOLUME, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_TOTAL_VOLUME, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_TOTAL_VOLUME, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_TOTAL_VOLUME, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_TOTAL_VOLUME, OBJPROP_COLOR, clrDodgerBlue);
   ObjectSetInteger(chartID, LBL_TOTAL_VOLUME, OBJPROP_FONTSIZE, fontSize);
   string totalVolText = "总持仓: " + DoubleToString(totalVolumeAll, 2) + " 手";
   if(InpMaxLot > 0) totalVolText += "  |  上限: " + DoubleToString(InpMaxLot, 2) + " 手";
   ObjectSetString(chartID, LBL_TOTAL_VOLUME, OBJPROP_TEXT, totalVolText);
   lineNum++;
   
   // 3. 显示当前网格间距(点)
   if(ObjectFind(chartID, LBL_GRID_STEP) < 0)
   {
      ObjectCreate(chartID, LBL_GRID_STEP, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_GRID_STEP, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_GRID_STEP, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_GRID_STEP, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_GRID_STEP, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_GRID_STEP, OBJPROP_COLOR, clrGoldenrod);
   ObjectSetInteger(chartID, LBL_GRID_STEP, OBJPROP_FONTSIZE, fontSize);
   ObjectSetString(chartID, LBL_GRID_STEP, OBJPROP_TEXT, "当前动态间距: " + DoubleToString(currentGridPoint, 1) + " 点");
   lineNum++;
   
   // 4. 显示最大浮亏 (去除了 USD)
   if(ObjectFind(chartID, LBL_MAX_DRAWDOWN) < 0)
   {
      ObjectCreate(chartID, LBL_MAX_DRAWDOWN, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_MAX_DRAWDOWN, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_MAX_DRAWDOWN, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_MAX_DRAWDOWN, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_MAX_DRAWDOWN, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_MAX_DRAWDOWN, OBJPROP_COLOR, clrRed);
   ObjectSetInteger(chartID, LBL_MAX_DRAWDOWN, OBJPROP_FONTSIZE, fontSize);
   ObjectSetString(chartID, LBL_MAX_DRAWDOWN, OBJPROP_TEXT, "最大浮亏: " + DoubleToString(g_maxDrawdown, 2));
   lineNum++;
   
   // 5. 显示今日浮盈 (去除了 USD)
   if(ObjectFind(chartID, LBL_MAX_PROFIT) < 0)
   {
      ObjectCreate(chartID, LBL_MAX_PROFIT, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_MAX_PROFIT, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_MAX_PROFIT, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_MAX_PROFIT, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_MAX_PROFIT, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_MAX_PROFIT, OBJPROP_COLOR, g_todayProfit >= 0 ? clrLime : clrRed);
   ObjectSetInteger(chartID, LBL_MAX_PROFIT, OBJPROP_FONTSIZE, fontSize);
   ObjectSetString(chartID, LBL_MAX_PROFIT, OBJPROP_TEXT, "今日浮盈: " + DoubleToString(g_todayProfit, 2));
   lineNum++;
   
   // 计算多单统计
   double buyProfit = 0;
   double buyVolume = 0;
   double buyTotalPrice = 0;
   int buyCount = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) == InpMagicBuy && PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY)
      {
         double vol = PositionGetDouble(POSITION_VOLUME);
         buyProfit += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
         buyVolume += vol;
         buyTotalPrice += PositionGetDouble(POSITION_PRICE_OPEN) * vol;
         buyCount++;
      }
   }
   
   // 6. 显示多单信息 (去除了 USD)
   if(ObjectFind(chartID, LBL_BUY_INFO) < 0)
   {
      ObjectCreate(chartID, LBL_BUY_INFO, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_BUY_INFO, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_BUY_INFO, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_BUY_INFO, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_BUY_INFO, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   color buyColor = (buyProfit >= 0) ? clrDodgerBlue : clrRed;
   ObjectSetInteger(chartID, LBL_BUY_INFO, OBJPROP_COLOR, buyColor);
   ObjectSetInteger(chartID, LBL_BUY_INFO, OBJPROP_FONTSIZE, fontSize);
   ObjectSetString(chartID, LBL_BUY_INFO, OBJPROP_TEXT, "多单: " + IntegerToString(buyCount) + "单 " + DoubleToString(buyVolume, 2) + "手 " + DoubleToString(buyProfit, 2));
   lineNum++;
   
   // 7. 显示多单目标
   if(ObjectFind(chartID, LBL_BUY_TARGET) < 0)
   {
      ObjectCreate(chartID, LBL_BUY_TARGET, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_BUY_TARGET, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_BUY_TARGET, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_BUY_TARGET, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_BUY_TARGET, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_BUY_TARGET, OBJPROP_COLOR, clrDodgerBlue);
   ObjectSetInteger(chartID, LBL_BUY_TARGET, OBJPROP_FONTSIZE, fontSize);
   string buyTargetText;
   if(buyVolume > 0 && InpAvgProfitPerLot > 0)
   {
      double avgBuyPrice = buyTotalPrice / buyVolume;
      double targetProfit = InpAvgProfitPerLot * buyVolume;
      double currentProfit = buyProfit;
      double neededProfit = targetProfit - currentProfit;
      double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      double pointValuePerLot = tickValue / tickSize;
      double neededPoints = neededProfit / (buyVolume * pointValuePerLot);
      double targetPrice = avgBuyPrice + neededPoints * point;
      buyTargetText = "多单目标: " + DoubleToString(targetPrice, _Digits) + " (+" + DoubleToString(neededPoints, 1) + "点)";
   }
   else if(buyVolume > 0) buyTargetText = "多单目标: 未设置";
   else buyTargetText = "多单目标: 无持仓";
   ObjectSetString(chartID, LBL_BUY_TARGET, OBJPROP_TEXT, buyTargetText);
   lineNum++;
   
   // 计算空单统计
   double sellProfit = 0;
   double sellVolume = 0;
   double sellTotalPrice = 0;
   int sellCount = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) == InpMagicSell && PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_SELL)
      {
         double vol = PositionGetDouble(POSITION_VOLUME);
         sellProfit += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
         sellVolume += vol;
         sellTotalPrice += PositionGetDouble(POSITION_PRICE_OPEN) * vol;
         sellCount++;
      }
   }
   
   // 8. 显示空单信息 (去除了 USD)
   if(ObjectFind(chartID, LBL_SELL_INFO) < 0)
   {
      ObjectCreate(chartID, LBL_SELL_INFO, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_SELL_INFO, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_SELL_INFO, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_SELL_INFO, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_SELL_INFO, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   color sellColor = (sellProfit >= 0) ? clrOrangeRed : clrRed;
   ObjectSetInteger(chartID, LBL_SELL_INFO, OBJPROP_COLOR, sellColor);
   ObjectSetInteger(chartID, LBL_SELL_INFO, OBJPROP_FONTSIZE, fontSize);
   ObjectSetString(chartID, LBL_SELL_INFO, OBJPROP_TEXT, "空单: " + IntegerToString(sellCount) + "单 " + DoubleToString(sellVolume, 2) + "手 " + DoubleToString(sellProfit, 2));
   lineNum++;
   
   // 9. 显示空单目标
   if(ObjectFind(chartID, LBL_SELL_TARGET) < 0)
   {
      ObjectCreate(chartID, LBL_SELL_TARGET, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(chartID, LBL_SELL_TARGET, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetString(chartID, LBL_SELL_TARGET, OBJPROP_FONT, "SimHei");
   }
   ObjectSetInteger(chartID, LBL_SELL_TARGET, OBJPROP_XDISTANCE, labelX);
   ObjectSetInteger(chartID, LBL_SELL_TARGET, OBJPROP_YDISTANCE, labelY + lineSpacing * lineNum);
   ObjectSetInteger(chartID, LBL_SELL_TARGET, OBJPROP_COLOR, clrOrangeRed);
   ObjectSetInteger(chartID, LBL_SELL_TARGET, OBJPROP_FONTSIZE, fontSize);
   string sellTargetText;
   if(sellVolume > 0 && InpAvgProfitPerLot > 0)
   {
      double avgSellPrice = sellTotalPrice / sellVolume;
      double targetProfit = InpAvgProfitPerLot * sellVolume;
      double currentProfit = sellProfit;
      double neededProfit = targetProfit - currentProfit;
      double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      double pointValuePerLot = tickValue / tickSize;
      double neededPoints = neededProfit / (sellVolume * pointValuePerLot);
      double targetPrice = avgSellPrice - neededPoints * point;
      sellTargetText = "空单目标: " + DoubleToString(targetPrice, _Digits) + " (-" + DoubleToString(neededPoints, 1) + "点)";
   }
   else if(sellVolume > 0) sellTargetText = "空单目标: 未设置";
   else sellTargetText = "空单目标: 无持仓";
   ObjectSetString(chartID, LBL_SELL_TARGET, OBJPROP_TEXT, sellTargetText);
   
   ChartRedraw();
}

//+------------------------------------------------------------------+
//| 重置统计信息                                                      |
//+------------------------------------------------------------------+
void ResetStatistics()
{
   g_maxDrawdown = 0;
   g_maxProfit = 0;
   g_lastResetDate = TimeCurrent();
   g_todayRealizedProfit = 0; // 重置今日已平仓利润
   SaveStatistics();
   DisplayStatistics();
   Print("统计信息已重置");
}

//+------------------------------------------------------------------+
//| 加载统计信息                                                      |
//+------------------------------------------------------------------+
void LoadStatistics()
{
   string prefix = "GridEA_ATR_" + _Symbol + "_" + IntegerToString(InpMagicBuy) + "_";
   
   if(GlobalVariableCheck(prefix + "MaxDrawdown"))
      g_maxDrawdown = GlobalVariableGet(prefix + "MaxDrawdown");
   else
      g_maxDrawdown = 0;
   
   if(GlobalVariableCheck(prefix + "MaxProfit"))
      g_maxProfit = GlobalVariableGet(prefix + "MaxProfit");
   else
      g_maxProfit = 0;
   
   if(GlobalVariableCheck(prefix + "LastResetDate"))
      g_lastResetDate = (datetime)GlobalVariableGet(prefix + "LastResetDate");
   else
      g_lastResetDate = TimeCurrent();
   
   Print("统计信息已加载：最大浮亏=", g_maxDrawdown, "，历史最大浮盈=", g_maxProfit);
}

//+------------------------------------------------------------------+
//| 保存统计信息                                                      |
//+------------------------------------------------------------------+
void SaveStatistics()
{
   string prefix = "GridEA_ATR_" + _Symbol + "_" + IntegerToString(InpMagicBuy) + "_";
   GlobalVariableSet(prefix + "MaxDrawdown", g_maxDrawdown);
   GlobalVariableSet(prefix + "MaxProfit", g_maxProfit);
   GlobalVariableSet(prefix + "LastResetDate", (double)g_lastResetDate);
}

//+------------------------------------------------------------------+
//| 检查每日自动重置                                                  |
//+------------------------------------------------------------------+
void CheckDailyReset()
{
   if(StringLen(InpDailyResetTime) == 0 || InpDailyResetTime == "")
      return;
   
   string parts[];
   ushort separator = StringGetCharacter(":", 0);
   int count = StringSplit(InpDailyResetTime, separator, parts);
   if(count != 2) return;
   
   int resetHour = (int)StringToInteger(parts[0]);
   int resetMinute = (int)StringToInteger(parts[1]);
   if(resetHour < 0 || resetHour > 23 || resetMinute < 0 || resetMinute > 59) return;
   
   datetime currentTime;
   if(InpUseLocalTime)
      currentTime = TimeLocal();   // 获取本地时间（北京时间）
   else
      currentTime = TimeCurrent(); // 获取服务器时间
   
   MqlDateTime currentDT;
   TimeToStruct(currentTime, currentDT);
   MqlDateTime lastResetDT;
   TimeToStruct(g_lastResetDate, lastResetDT);
   
   bool isNewDay = (currentDT.year != lastResetDT.year || 
                    currentDT.mon != lastResetDT.mon || 
                    currentDT.day != lastResetDT.day);
   bool isResetTime = (currentDT.hour == resetHour && currentDT.min == resetMinute);
   
   if(isNewDay && isResetTime)
   {
      Print("========================================");
      Print("触发每日自动重置统计信息");
      Print("重置时间：", TimeToString(currentTime, TIME_DATE|TIME_MINUTES));
      Print("========================================");
      ResetStatistics();
   }
}

//+------------------------------------------------------------------+
//| 获取当前网格间隔（原有，用于ATR及其他）                           |
//+------------------------------------------------------------------+
double GetCurrentGridStep()
{
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   if(InpGridMode == GRID_FIXED)
   {
      if(InpEnableTimeBasedGrid && g_timeSlotsValid)
         return GetCurrentTimeSlotGridStep() * point;
      else
         return InpGridStep * point;
   }
   
   if(InpGridMode == GRID_CUSTOM)
   {
      if(g_customGridStepsCount > 0)
         return g_customGridSteps[0] * point;
      else
         return InpGridStep * point;
   }
   
   double minGridStep = InpGridStep * point;
   if(g_atrHandle == INVALID_HANDLE)
   {
      Print("警告：ATR指标句柄无效，使用最小间隔");
      return minGridStep;
   }
   
   double atrBuffer[];
   ArraySetAsSeries(atrBuffer, true);
   if(CopyBuffer(g_atrHandle, 0, 0, 1, atrBuffer) <= 0)
   {
      Print("警告：无法获取ATR值，使用最小间隔");
      return minGridStep;
   }
   
   double atrValue = atrBuffer[0];
   double atrGridStep = atrValue * InpATRMultiplier;
   double finalGridStep = MathMax(atrGridStep, minGridStep);
   
   static datetime lastPrintTime = 0;
   datetime currentTime = TimeCurrent();
   if(currentTime - lastPrintTime >= 60)
   {
      Print("ATR动态网格：ATR值=", DoubleToString(atrValue, 5), 
            "，计算间隔=", DoubleToString(atrGridStep, 5),
            "，最小间隔=", DoubleToString(minGridStep, 5),
            "，实际间隔=", DoubleToString(finalGridStep, 5),
            " (", DoubleToString(finalGridStep / point, 1), "点)");
      lastPrintTime = currentTime;
   }
   return finalGridStep;
}

//+------------------------------------------------------------------+
//| 检查是否在交易时间内                                              |
//+------------------------------------------------------------------+
bool IsWithinTradingTime()
{
   datetime currentTime;
   if(InpUseLocalTime)
      currentTime = TimeLocal();   // 获取本地时间（北京时间）
   else
      currentTime = TimeCurrent(); // 获取服务器时间
   
   MqlDateTime dt;
   TimeToStruct(currentTime, dt);
   
   string startParts[];
   ushort separator = StringGetCharacter(":", 0);
   int count = StringSplit(InpStartTime, separator, startParts);
   if(count != 2)
   {
      Print("错误：启动时间格式不正确：", InpStartTime);
      return true;
   }
   int startHour = (int)StringToInteger(startParts[0]);
   int startMinute = (int)StringToInteger(startParts[1]);
   
   string stopParts[];
   count = StringSplit(InpStopTime, separator, stopParts);
   if(count != 2)
   {
      Print("错误：停止时间格式不正确：", InpStopTime);
      return true;
   }
   int stopHour = (int)StringToInteger(stopParts[0]);
   int stopMinute = (int)StringToInteger(stopParts[1]);
   
   int currentMinutes = dt.hour * 60 + dt.min;
   int startMinutes = startHour * 60 + startMinute;
   int stopMinutes = stopHour * 60 + stopMinute;
   
   if(startMinutes <= stopMinutes)
      return (currentMinutes >= startMinutes && currentMinutes <= stopMinutes);
   else
      return (currentMinutes >= startMinutes || currentMinutes <= stopMinutes);
}

//+------------------------------------------------------------------+
//| 解析时间段配置                                                    |
//+------------------------------------------------------------------+
bool ParseTimeSlots()
{
   string timeSlots[3];
   timeSlots[0] = InpTimeSlot1;
   timeSlots[1] = InpTimeSlot2;
   timeSlots[2] = InpTimeSlot3;
   
   int gridSteps[3];
   gridSteps[0] = InpGridStep1;
   gridSteps[1] = InpGridStep2;
   gridSteps[2] = InpGridStep3;
   
   for(int i = 0; i < 3; i++)
   {
      string parts[];
      ushort separator = StringGetCharacter("-", 0);
      int count = StringSplit(timeSlots[i], separator, parts);
      if(count != 2)
      {
         Print("错误：时间段", i+1, "格式不正确：", timeSlots[i]);
         g_timeSlotsValid = false;
         return false;
      }
      string startParts[];
      ushort colonSep = StringGetCharacter(":", 0);
      int startCount = StringSplit(parts[0], colonSep, startParts);
      if(startCount != 2)
      {
         Print("错误：时间段", i+1, "开始时间格式不正确：", parts[0]);
         g_timeSlotsValid = false;
         return false;
      }
      g_timeSlots[i].startHour = (int)StringToInteger(startParts[0]);
      g_timeSlots[i].startMinute = (int)StringToInteger(startParts[1]);
      
      string endParts[];
      int endCount = StringSplit(parts[1], colonSep, endParts);
      if(endCount != 2)
      {
         Print("错误：时间段", i+1, "结束时间格式不正确：", parts[1]);
         g_timeSlotsValid = false;
         return false;
      }
      g_timeSlots[i].endHour = (int)StringToInteger(endParts[0]);
      g_timeSlots[i].endMinute = (int)StringToInteger(endParts[1]);
      g_timeSlots[i].gridStep = gridSteps[i];
      
      if(g_timeSlots[i].startHour < 0 || g_timeSlots[i].startHour > 23 ||
         g_timeSlots[i].endHour < 0 || g_timeSlots[i].endHour > 24 ||
         g_timeSlots[i].startMinute < 0 || g_timeSlots[i].startMinute > 59 ||
         g_timeSlots[i].endMinute < 0 || g_timeSlots[i].endMinute > 59)
      {
         Print("错误：时间段", i+1, "时间值超出范围");
         g_timeSlotsValid = false;
         return false;
      }
      if(gridSteps[i] <= 0)
      {
         Print("错误：时间段", i+1, "网格间隔必须大于0");
         g_timeSlotsValid = false;
         return false;
      }
      Print("时间段", i+1, "解析成功：", 
            StringFormat("%02d:%02d-%02d:%02d", 
                        g_timeSlots[i].startHour, g_timeSlots[i].startMinute,
                        g_timeSlots[i].endHour, g_timeSlots[i].endMinute),
            " = ", g_timeSlots[i].gridStep, " 点");
   }
   g_timeSlotsValid = true;
   return true;
}

//+------------------------------------------------------------------+
//| 获取当前时间段的网格间隔                                          |
//+------------------------------------------------------------------+
int GetCurrentTimeSlotGridStep()
{
   if(!g_timeSlotsValid) return InpGridStep;
   
   datetime currentTime;
   if(InpUseLocalTime)
      currentTime = TimeLocal();   // 获取本地时间（北京时间）
   else
      currentTime = TimeCurrent(); // 获取服务器时间
   
   MqlDateTime dt;
   TimeToStruct(currentTime, dt);
   int currentMinutes = dt.hour * 60 + dt.min;
   
   for(int i = 0; i < 3; i++)
   {
      int startMinutes = g_timeSlots[i].startHour * 60 + g_timeSlots[i].startMinute;
      int endMinutes = g_timeSlots[i].endHour * 60 + g_timeSlots[i].endMinute;
      if(startMinutes <= endMinutes)
      {
         if(currentMinutes >= startMinutes && currentMinutes < endMinutes)
            return g_timeSlots[i].gridStep;
      }
      else
      {
         if(currentMinutes >= startMinutes || currentMinutes < endMinutes)
            return g_timeSlots[i].gridStep;
      }
   }
   return InpGridStep;
}

//+------------------------------------------------------------------+
//| 【硬编码水印】创建居中金色水印（放大到50号）                      |
//+------------------------------------------------------------------+
void CreateWatermark()
{
   long chartID = ChartID();
   
   // 如果已经存在，先删掉重新画
   ObjectDelete(chartID, WATERMARK_LABEL);
   
   if(ObjectCreate(chartID, WATERMARK_LABEL, OBJ_LABEL, 0, 0, 0))
   {
      // 1. 设置对齐方式为【左上角】（以便我们自己算中心点）
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      
      // 2. 【关键】文字锚点设置为【正中心】
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_ANCHOR, ANCHOR_CENTER);
      
      // 3. 设置金色字体
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_COLOR, C'255,215,0'); 
      
      // 4. 已从 40 放大到 50
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_FONTSIZE, 50);
      
      // 5. 设置自定义水印文字（硬编码）
      ObjectSetString(chartID, WATERMARK_LABEL, OBJPROP_TEXT, "华尔街~美刀猎手");
      
      // 6. 设置鼠标穿透（不阻挡点击按钮和K线）
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_HIDDEN, false);
      
      // 7. 更新当前正确的位置（取窗口正中心）
      UpdateWatermarkPosition();
      
      Print("图表水印创建成功！");
   }
   else
   {
      Print("创建水印失败，错误码: ", GetLastError());
   }
}

//+------------------------------------------------------------------+
//| 更新水印位置（完全保持原样，自适应）                              |
//+------------------------------------------------------------------+
void UpdateWatermarkPosition()
{
   long chartID = ChartID();
   // 获取当前窗口像素宽高
   long width = ChartGetInteger(chartID, CHART_WIDTH_IN_PIXELS);
   long height = ChartGetInteger(chartID, CHART_HEIGHT_IN_PIXELS);
   
   // 拦截未就绪时的空值，强制设定默认宽高
   if(width <= 0) width = 1200;
   if(height <= 0) height = 800;
   
   // 只要存在对象，就更新位置（避免索引为0时的判定失效）
   if(ObjectFind(chartID, WATERMARK_LABEL) != -1)
   {
      // 把 X, Y 坐标强制设为窗口宽高的一半（即正中心）
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_XDISTANCE, (int)(width / 2));
      ObjectSetInteger(chartID, WATERMARK_LABEL, OBJPROP_YDISTANCE, (int)(height / 2));
   }
}

//+------------------------------------------------------------------+
//| 删除水印                                                           |
//+------------------------------------------------------------------+
void DeleteWatermark()
{
   ObjectDelete(ChartID(), WATERMARK_LABEL);
}

//+------------------------------------------------------------------+
//| 图表事件处理（处理窗口缩放 & 按钮点击）                          |
//+------------------------------------------------------------------+
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   // === 窗口大小改变时，自动自适应居中移动水印 ===
   if(id == CHARTEVENT_CHART_CHANGE)
   {
      UpdateWatermarkPosition();
      ChartRedraw();
   }
   
   // 原有的按钮点击逻辑
   if(id == CHARTEVENT_OBJECT_CLICK)
   {
      if(sparam == BTN_CLOSE_BUY)
      {
         Print("手动触发：平多单");
         ClosePositionsByMagic(InpMagicBuy);
         g_justClosedBuy = true;
         ObjectSetInteger(0, BTN_CLOSE_BUY, OBJPROP_STATE, false);
      }
      else if(sparam == BTN_CLOSE_SELL)
      {
         Print("手动触发：平空单");
         ClosePositionsByMagic(InpMagicSell);
         g_justClosedSell = true;
         ObjectSetInteger(0, BTN_CLOSE_SELL, OBJPROP_STATE, false);
      }
      else if(sparam == BTN_CLOSE_ALL)
      {
         Print("手动触发：全部平仓");
         CloseAllPositions();
         g_justClosedAll = true;
         ObjectSetInteger(0, BTN_CLOSE_ALL, OBJPROP_STATE, false);
      }
      else if(sparam == BTN_RESET_STATS)
      {
         Print("手动触发：重置统计信息");
         ResetStatistics();
         ObjectSetInteger(0, BTN_RESET_STATS, OBJPROP_STATE, false);
      }
      ChartRedraw();
   }
}
//+------------------------------------------------------------------+
