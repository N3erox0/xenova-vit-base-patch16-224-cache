# AlbionOnline-StatisticsAnalysis 协议解析与 UI 刷新说明

生成时间：2026-05-15  
分析仓库：`https://github.com/Triky313/AlbionOnline-StatisticsAnalysis`  
本地路径：`/data/workspace/AlbionOnline-StatisticsAnalysis`

---

## 1. 项目整体定位

`AlbionOnline-StatisticsAnalysis` 是一个 Windows 桌面统计工具，用于 Albion Online 的：

- Loot Logger / 掉落记录
- Damage Meter / DPS 统计
- Dungeon Tracker / 副本追踪
- Auction House / 市场与拍卖行数据
- Gathering / 采集统计
- Crafting Calculator / 制造计算
- Map History / 地图历史
- Player / Guild / Party 信息展示

它不是读内存，也不是修改游戏客户端，而是：

```txt
监听本机 UDP 网络包
  ↓
筛出 Photon 协议流量
  ↓
解析 Albion 的 Event / Request / Response
  ↓
转换成业务对象
  ↓
更新 Controller
  ↓
写入 ViewModel / Bindings
  ↓
WPF 自动刷新 UI
```

---

## 2. 协议解析主链路

核心链路：

```txt
SocketsPacketProvider / LibpcapPacketProvider
  ↓
IPhotonReceiver.ReceivePacket()
  ↓
PhotonParser
  ↓
AlbionParser
  ↓
HandlersCollection
  ↓
EventPacketHandler / RequestPacketHandler / ResponsePacketHandler
  ↓
具体 Handler
  ↓
TrackingController / 各业务 Controller
```

`AlbionParser` 从 Photon 参数中取 Albion 自己的 code：

```txt
parameters[252] = Albion EventCode
parameters[253] = Albion OperationCode
```

然后：

```txt
AlbionParser 从参数里取 Albion 自己的 code
  ↓
EventPacketHandler / RequestPacketHandler / ResponsePacketHandler 匹配 code
  ↓
构造具体事件对象 / 请求对象 / 响应对象
  ↓
Handler 调用业务 Controller
```

---

## 3. 当前插件实际启用的 Event 类

下面是当前代码中 `NetworkManager.Build()` 真正注册的 Event，而不是枚举中所有可能存在的事件。

### 3.1 物品 / 掉落类

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `NewEquipmentItem` | `30` | `NewEquipmentItemEvent` | `Item`：装备物品 | 发现装备掉落，加入物品发现、掉落、副本、钓鱼物品统计 |
| `NewSimpleItem` | `32` | `NewSimpleItemEvent` | `Item`：普通物品 | 发现普通掉落物 |
| `NewFurnitureItem` | `33` | `NewFurnitureItemEvent` | `Item`：家具物品 | 发现家具掉落物 |
| `NewKillTrophyItem` | `34` | `NewKillTrophyItemEvent` | `Item`：击杀战利品 | 发现击杀战利品 |
| `NewJournalItem` | `35` | `NewJournalItemEvent` | `Item`：日记物品 | 发现日记类物品 |
| `NewLaborerItem` | `36` | `NewLaborerItemEvent` | `Item`：劳工物品 | 发现劳工相关物品 |
| `OtherGrabbedLoot` | `277` | `GrabbedLootEvent` | `Loot`：被拾取掉落 | 记录别人/队友拾取了什么 |
| `InventoryDeleteItem` | `27` | `InventoryDeleteItemEvent` | `ObjectId`：被删除对象 ID | 物品从世界/容器中消失 |
| `NewLoot` | `98` | `NewLootEvent` | `ObjectId`：尸体/掉落对象 ID；`LootBody`：掉落体名称 | 识别怪物掉落体 |
| `AttachItemContainer` | `99` | `AttachItemContainerEvent` | `ItemContainerObject`：物品容器 | 绑定尸体/宝箱/容器内容 |
| `RewardGranted` | `265` | `RewardGrantedEvent` | `ItemIndex`：奖励物品；`Quantity`：数量 | 获得奖励物品 |

### 3.2 银币 / 名望 / 点数类

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `TakeSilver` | `62` | `TakeSilverEvent` | `ObjectId`：获得者；`TargetEntityId`：来源目标；`YieldAfterTax`：税后银币；`YieldPreTax`：税前银币；`ClusterTax`：地图税；`GuildTax`：公会税 | 记录银币获得、税费、副本收益 |
| `UpdateMoney` | `81` | `UpdateMoneyEvent` | `CurrentPlayerSilver`：当前银币 | 更新当前玩家银币 |
| `UpdateFame` | `82` | `UpdateFameEvent` | `TotalPlayerFame`：总名望；`TotalGainedFame`：本次获得；`ZoneFame`：区域名望；`PremiumFame`：会员名望；`SatchelFame`：洞察背包名望 | 记录 Fame，更新 Dashboard 和 Dungeon |
| `UpdateReSpecPoints` | `84` | `UpdateReSpecPointsEvent` | `CurrentTotalReSpecPoints`：当前重修点；`GainedReSpecPoints`：获得重修点；`PaidSilver`：消耗银币 | 统计重修点收益/成本 |
| `UpdateCurrency` | `85` | `UpdateCurrencyEvent` | `CityFaction`：城市阵营；`GainedFactionCoins`：阵营币；`FactionRankPoints`：阵营等级点 | 统计阵营币/阵营点 |
| `UpdateFactionStanding` | `86` | `UpdateFactionStandingEvent` | `CityFaction`：阵营；`GainedFactionFlagPoints`：阵营声望；`TotalPlayerFactionFlagPoints`：总声望 | 阵营声望统计 |
| `UpdateStanding` | `87` | `UpdateStandingEvent` | `CityFaction`：阵营；`PointsWithoutPremium`：基础点；`PremiumBonus`：会员加成；`TotalPoints`：总点数 | 阵营/声望点数统计 |
| `MightAndFavorReceivedEvent` | `494` | `MightAndFavorReceivedEvent` | `Might`：力量；`Favor`：恩惠；`PremiumOfMight/Favor`：会员加成；`BonusOfMight/Favor`：额外加成 | 统计 Might/Favor |

### 3.3 战斗 / DPS / 实体类

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `HealthUpdate` | `6` | `HealthUpdateEvent` | `AffectedObjectId`：被影响对象；`CauserId`：造成者；`HealthChange`：血量变化；`NewHealthValue`：新血量；`CausingSpellIndex`：技能索引 | 单个血量变化，用于 DPS/承伤统计 |
| `HealthUpdates` | `7` | `HealthUpdatesEvent` | `AffectedObjectId`：被影响对象；`HealthUpdates`：批量血量变化 | 批量血量变化 |
| `InCombatStateUpdate` | `276` | `InCombatStateUpdateEvent` | `ObjectId`：对象；`InActiveCombat`：主动战斗；`InPassiveCombat`：被动战斗 | 判断进入/离开战斗 |
| `NewCharacter` | `29` | `NewCharacterEvent` | `ObjectId`：角色对象；`Guid`：角色 GUID；`Name`：角色名；`GuildName`：公会名；`CharacterEquipment`：装备 | 识别玩家实体、队友/敌人、装备 |
| `CharacterEquipmentChanged` | `90` | `CharacterEquipmentChangedEvent` | `ObjectId`：角色对象；`CharacterEquipment`：装备 | 玩家装备变化 |
| `NewMob` | `123` | `NewMobEvent` | `ObjectId`：怪物对象；`MobIndex`：怪物索引；`HitPoints`：血量；`MoveSpeed`：移速 | 识别怪物实体 |
| `ActiveSpellEffectsUpdate` | `11` | `ActiveSpellEffectsUpdateEvent` | `CauserId`：施法者；`SpellIndex`：技能索引 | 技能效果更新 |
| `Died` | `165` | `DiedEvent` | `Died`：死亡玩家；`KilledBy`：击杀者；`DiedPlayerGuild`：死亡者公会；`KilledByGuild`：击杀者公会 | 死亡/击杀日志 |

### 3.4 队伍类

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `PartyJoined` | `231` | `PartyJoinedEvent` | `PartyUsers`：队伍成员 GUID → 名字 | 初始化队伍成员列表 |
| `PartyDisbanded` | `232` | `PartyDisbandedEvent` | 无公开字段 | 队伍解散 |
| `PartyPlayerJoined` | `233` | `PartyPlayerJoinedEvent` | `UserGuid`：成员 GUID；`Username`：成员名 | 队友加入 |
| `PartyPlayerLeft` | `235` | `PartyPlayerLeftEvent` | `UserGuid`：离开成员 GUID | 队友离开 |

### 3.5 仓库 / 银行 / 公会仓库

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `BankVaultInfo` | `412` | `BankVaultInfoEvent` | `ObjectId`：银行对象；`LocationGuidString`：位置 GUID；`VaultGuidList`：仓库 GUID 列表；`VaultNames`：仓库名；`IconTags`：图标；`VaultColors`：颜色 | 个人银行/仓库信息 |
| `GuildVaultInfo` | `411` | `GuildVaultInfoEvent` | `ObjectId`：公会仓库对象；`LocationGuidString`：位置；`VaultGuidList`：仓库列表；`VaultNames`：名称；`IconTags`：图标 | 公会仓库信息 |

### 3.6 副本 / 地图 / 宝箱 / 神龛

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `NewLootChest` | `391` | `NewLootChestEvent` | `ObjectId`：宝箱对象；`UniqueName`：宝箱唯一名；`UniqueNameWithLocation`：带位置名 | 发现宝箱 |
| `UpdateLootChest` | `392` | `UpdateLootChestEvent` | `ObjectId`：宝箱对象；`PlayerGuid` / `PlayerGuid2`：相关玩家 | 宝箱状态更新 |
| `NewShrine` | `395` | `NewShrineEvent` | `Id`：神龛对象 ID；`UniqueName`：唯一名；`ObjectName`：对象名 | 普通神龛 |
| `NewHellDungeonRoomShrineObject` | `639` | `NewHellDungeonRoomShrineObjectEvent` | `Id`：对象 ID；`ObjectName`：对象名 | 地狱门/副本房间神龛 |
| `TreasureChestUsingStart` | `278` | `TreasureChestUsingStartEvent` | `Username`：开启者 | 宝箱开始开启 |
| `NewExpeditionCheckPoint` | `314` | `NewExpeditionCheckPointEvent` | `ObjectId`：检查点对象；`Status`：状态 | 远征/副本检查点 |
| `NewRandomDungeonExit` | `323` | `NewRandomDungeonExitEvent` | `ObjectId`：出口对象；`SourceExitPosition`：出口坐标；`IsAlreadyEntered`：是否已进入；`Level`：等级 | 随机副本出口 |

### 3.7 采集 / 制造 / 建筑

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `HarvestFinished` | `61` | `HarvestFinishedEvent` | `HarvestFinishedObject`：采集完成对象 | 采集完成，记录资源、数量、工具等 |
| `ActionOnBuildingFinished` | `66` | `ActionOnBuildingFinishedEvent` | `UserObjectId`：用户对象；`BuildingObjectId`：建筑对象；`ActionType`：动作类型 | 建筑操作完成，例如修理/制造 |
| `CraftBuildingInfo` | `49` | `CraftBuildingInfoEvent` | `ObjectId`：对象；`BuildingObjectId`：建筑 ID；`BuildingName`：建筑名 | 制造建筑信息 |

### 3.8 玩家交易

| EventCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `InvitationPlayerTrade` | `176` | `InvitationPlayerTradeEvent` | `PartnerObjectId`：交易对象 ID；`PartnerName`：对方名字；`PartnerGuildName`：对方公会；`TradeId`：交易 ID | 玩家交易邀请 |
| `PlayerTradeUpdate` | `179` | `PlayerTradeUpdateEvent` | `TradeId`：交易 ID；`LocalSilverInternal`：本方银币；`PartnerSilverInternal`：对方银币；`LocalItems`：本方物品；`PartnerItems`：对方物品 | 交易内容更新 |
| `PlayerTradeFinished` | `180` | `PlayerTradeFinishedEvent` | `TradeId`：交易 ID | 交易完成 |
| `PlayerTradeCancel` | `178` | `PlayerTradeCancelEvent` | `TradeId`：交易 ID | 交易取消 |

---

## 4. 当前插件实际启用的 Request 类

Request 是客户端主动发给服务端的操作，插件监听后用于推断玩家行为。

| OperationCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `InventoryMoveItem` | `30` | `InventoryMoveItemRequest` | `ContainerSlot`：容器格子；`ContainerGuid`：容器 GUID；`InventorySlot`：背包格子；`UserInteractGuid`：交互对象 GUID | 移动物品，用于判断自己是否从容器/尸体/宝箱拾取物品 |
| `UseShrine` | `254` | `UseShrineRequest` | 暂未解析公开字段 | 使用神龛 |
| `ClaimPaymentTransaction` | `297` | `ClaimPaymentTransactionRequest` | `IsReSpecBoostActive`：是否开启重修加成 | 领取交易/支付结果，关联重修点开关 |
| `ActionOnBuildingStart` | `55` | `ActionOnBuildingStartRequest` | `Ticks`：时间；`BuildingObjectId`：建筑 ID；`ActionType`：动作类型；`Costs`：费用；`ItemIndex`：物品；`Quantity`：数量 | 开始建筑操作，例如修理/制造 |
| `RegisterToObject` | `45` | `RegisterToObjectRequest` | `BuildingObjectId`：建筑对象 | 注册/开始关注某对象，例如打开建筑/容器 |
| `UnRegisterFromObject` | `46` | `UnRegisterFromObjectRequest` | `BuildingObjectId`：建筑对象 | 取消关注对象 |
| `AuctionBuyOffer` | `83` | `AuctionBuyOfferRequest` | `Purchase`：购买信息 | 市场购买卖单 |
| `AuctionSellSpecificItemRequest` | `315` | `AuctionSellSpecificItemRequest` | `Sale`：出售请求 | 市场出售指定物品 |
| `FishingStart` | `316` | `FishingStartRequest` | `EventId`：钓鱼事件 ID；`ItemIndex`：鱼竿/物品索引 | 开始钓鱼 |
| `FishingFinish` | `322` | `FishingFinishRequest` | `Succeeded`：是否成功 | 钓鱼完成请求 |
| `FishingCancel` | `323` | `FishingCancelRequest` | 暂无公开字段 | 取消钓鱼 |
| `GetGuildAccountLogs` | `159` | `GetGuildAccountLogsRequest` | `TabId`：公会账户日志页签 | 请求公会账户日志 |
| `ChangeCluster` | `41` | `ChangeClusterRequest` | `TargetObjectId`：目标换图对象 | 请求切换地图/过图 |

---

## 5. 当前插件实际启用的 Response 类

Response 是服务端对客户端请求的响应。

| OperationCode | 数值 | DTO 类 | 中文字段 | 功能 |
|---|---:|---|---|---|
| `Join` | `2` | `JoinResponse` | `UserObjectId`：本地玩家对象；`UserGuid`：玩家 GUID；`Username`：角色名；`MapIndex`：地图索引；`MapGuid`：地图 GUID；`GuildName`：公会；`AllianceName`：联盟；`Silver`：银币；`Gold`：金币；`LearningPoints`：学习点；`ReSpecPoints`：重修点；`InteractGuid`：交互 GUID | 登录/进入世界后的核心身份信息 |
| `ChangeCluster` | `41` | `ChangeClusterResponse` | `Index`：地图索引；`Guid`：地图 GUID；`MapType`：地图类型；`WorldMapDataType`：世界地图类型；`IslandName`：岛屿名；`DungeonInformation`：副本信息；`MainClusterIndex`：主地图索引 | 过图响应，刷新当前地图 |
| `PartyMakeLeader` | `231` | `PartyMakeLeaderResponse` | `Username`：新队长名 | 队伍转移队长 |
| `GetMailInfos` | `174` | `GetMailInfosResponse` | `MailInfos`：邮件摘要列表 | 获取邮件列表 |
| `ReadMail` | `176` | `ReadMailResponse` | `MailId`：邮件 ID；`Content`：邮件内容 | 读取邮件 |
| `AuctionGetOffers` | `81` | `AuctionGetOffersResponse` | `AuctionEntries`：卖单列表 | 获取市场卖单 |
| `AuctionGetRequests` | `82` | `AuctionGetRequests` | `AuctionEntries`：买单列表 | 获取市场买单 |
| `GetCharacterEquipment` | `143` | `GetCharacterEquipmentResponse` | `Guid`：角色 GUID；`ItemPower`：装等；`CharacterEquipment`：装备 | 查看角色装备 |
| `FishingFinish` | `322` | `FishingFinishResponse` | 暂无公开字段 | 钓鱼完成响应，用于关闭钓鱼事件 |
| `AuctionGetLoadoutOffers` | `454` | `AuctionGetLoadoutOffersResponse` | `AuctionEntries`：装备方案卖单；`NumberToBuyList`：购买数量 | 市场批量装备方案报价 |
| `AuctionBuyLoadoutOffer` | `455` | `AuctionBuyLoadoutOfferResponse` | `PurchaseIds`：购买订单 ID | 装备方案批量购买完成 |
| `GetGuildAccountLogs` | `159` | `GetGuildAccountLogsResponse` | `Usernames`：用户名；`Quantities`：数量；`Timestamps`：时间戳 | 公会账户日志，主要用于虹吸能量等记录 |
| `InviteToPlayerTrade` | `161` | `InviteToPlayerTradeResponse` | `PartnerObjectId`：交易对象；`PartnerName`：对方名；`TradeId`：交易 ID | 邀请玩家交易响应 |

---

## 6. UI 刷新机制

它不是直接重绘控件，而是 WPF 数据绑定驱动：

```txt
网络事件
  ↓
Handler 解析成 DTO
  ↓
Controller 拼接业务数据
  ↓
修改 MainWindowViewModel / 各模块 Bindings
  ↓
INotifyPropertyChanged / ObservableCollection 通知 WPF
  ↓
XAML 自动刷新 UI
```

核心机制：

1. 属性更新靠 `INotifyPropertyChanged`
2. 列表更新靠 `ObservableCollection`
3. 后台线程修改 UI 前通过 `Application.Current.Dispatcher` 切回 UI 线程

`BaseViewModel` 的 `OnPropertyChanged()` 会自动判断是否在 UI 线程：

```txt
如果当前就是 UI 线程：直接触发 PropertyChanged
如果不是 UI 线程：Dispatcher.InvokeAsync 回 UI 线程再触发
```

所以 Controller 只要更新绑定对象，WPF 就会自动刷新。

---

## 7. 数据拼接逻辑

这套插件的核心不是单包显示，而是多包拼接。

主要拼接键：

| 拼接键 | 用途 |
|---|---|
| `ObjectId` | 当前场景里的临时对象 ID，例如玩家、怪物、掉落物、建筑、宝箱 |
| `Guid` / `UserGuid` | 玩家/地图/容器等全局 ID |
| `ItemIndex` | 物品索引，通过 `items.bin` 提取数据映射成物品名 |
| `SpellIndex` | 技能索引，通过 `spells.bin` 映射 |
| `MapIndex` / `MapGuid` | 地图索引/地图 GUID |
| `InteractGuid` | 当前玩家交互对象，用于判断是不是自己捡东西 |
| `ContainerGuid` | 容器 GUID，用于确认当前打开的是哪个尸体/箱子/容器 |
| `TradeId` | 玩家交易会话 ID |
| `AuctionId` | 市场订单 ID |
| `_currentGuid` | 当前副本/地图 GUID，用于把收益加到当前副本 |

---

## 8. 身份线：插件如何知道“我是谁”

`JoinResponse` 是关键。

```txt
JoinResponse
  ↓
LocalUserData
  ↓
UserTrackingBindings
  ↓
EntityController.AddEntity(LocalPlayer)
  ↓
DamageMeterBindings.SetLocalPlayer
```

它会设置：

- 当前玩家 `ObjectId`
- 当前玩家 `UserGuid`
- 当前玩家 `InteractGuid`
- 当前角色名
- 公会名
- 联盟名
- 当前地图
- 当前银币/金币/学习点/重修点

如果这个包没有完整抓到，插件可能只能黄色：能看部分数据，但无法完整识别自己。

---

## 9. 实体线：玩家、怪物、装备如何拼

```txt
NewCharacter
  → EntityController.AddEntity(Player)

NewMob
  → EntityController 记录怪物

CharacterEquipmentChanged
  → EntityController.SetCharacterEquipmentAsync

PartyJoined
  → EntityController.SetPartyAsync
```

`EntityController.AddEntity()` 会合并新旧实体，不会简单覆盖。它会保留：

- 伤害
- 治疗
- 战斗时间
- 队伍状态
- 旧装备信息

同时用新包补充：

- `ObjectId`
- `Name`
- `Guild`
- `Alliance`
- `InteractGuid`
- `CharacterEquipment`

这是 Damage Meter 能持续统计的基础。

---

## 10. 队伍 UI 更新逻辑

```txt
PartyJoined 包拿到 GUID + 名字
  ↓
EntityController 创建或更新 PlayerGameObject
  ↓
标记 IsInParty = true
  ↓
刷新 PartyMemberCircles
  ↓
顶部队伍圆点和人数自动更新
```

`PartyMemberCircles` 是绑定集合，`Add/Clear` 后 WPF 自动刷新顶部队伍 UI。

---

## 11. Damage Meter 拼接逻辑

Damage Meter 不是直接显示 `HealthUpdate` 包，而是拼了很多数据：

```txt
HealthUpdate
  + EntityController 里的玩家实体
  + Party 状态
  + CharacterEquipment
  + SpellIndex
  + items/spells 本地资源
  + 累计 Damage / Heal / TakenDamage
  ↓
DamageMeterFragment
  ↓
DamageMeter UI
```

核心过程：

```txt
HealthUpdate
  ↓
CombatController.AddDamage()
  ↓
用 causerId 找到输出者实体
  ↓
确认输出者是 Player 且在 Party
  ↓
累计 Damage / Heal / TakenDamage
  ↓
AddOrUpdateSpell()
  ↓
OnDamageUpdate
  ↓
UpdateDamageMeterUiAsync()
  ↓
新增或更新 DamageMeterFragment
  ↓
DamageMeterBindings.DamageMeter 列表刷新
```

排序也不是控件层排序，而是对绑定集合排序：

```txt
DamageMeterSortSelection
  ↓
SetDamageMeterSort()
  ↓
按 Damage / DPS / Name / Heal / HPS / TakenDamage 重排集合
```

---

## 12. 掉落数据拼接逻辑

掉落是多包拼接。

### 12.1 先发现物品

`NewEquipmentItem` / `NewSimpleItem` / `NewFurnitureItem` 等只告诉插件：

```txt
某个 ObjectId 是某个 ItemIndex
数量是多少
估值是多少
品质是多少
```

这些数据先存到：

```txt
LootController._discoveredLoot
DungeonController._discoveredLoot
VaultController
EstimatedMarketValueController
```

### 12.2 再绑定容器

`AttachItemContainer` 会告诉插件当前打开的容器：

```txt
ContainerGuid
Container ObjectId
每个 slot 对应哪个 item ObjectId
```

保存到：

```txt
LootController._currentItemContainer
DungeonController._currentItemContainer
```

### 12.3 玩家移动物品时判断是不是自己捡的

`InventoryMoveItemRequest` 包含：

```txt
ContainerSlot
ContainerGuid
UserInteractGuid
```

判断条件：

```txt
UserInteractGuid == 当前玩家 LocalUserData.InteractGuid
ContainerGuid == 当前打开容器的 ContainerGuid
ContainerSlot → 找到 item ObjectId
item ObjectId → 回查 discoveredLoot 得到 ItemIndex
```

最终拼出：

```txt
谁 LootedByName
从哪里 LootedFromName
捡了什么 ItemIndex
数量 Quantity
```

然后更新：

- `LoggingBindings.LootingPlayers`
- `TrackingNotifications`
- `Dungeon 当前副本 Loot`

---

## 13. 副本数据拼接逻辑

副本用 `_currentGuid` 作为当前地图/副本的关联键。

```txt
JoinResponse / ChangeClusterResponse
  ↓
MapIndex / MapGuid / MapType
  ↓
ClusterController.CurrentCluster
  ↓
DungeonController._currentGuid
  ↓
DungeonBindings.Dungeons
```

进入副本时：

```txt
判断当前 mapGuid 是否是副本
  ↓
创建 DungeonBaseFragment 子类
  ↓
插入 DungeonBindings.Dungeons
  ↓
UI 自动出现新副本行
```

副本收益来自多个事件：

```txt
UpdateFame
TakeSilver
UpdateCurrency
UpdateFactionStanding
UpdateStanding
MightAndFavorReceivedEvent
```

它们最终都会调用：

```txt
DungeonController.AddValueToDungeon(value, valueType)
```

再根据 `_currentGuid` 找到当前 Active Dungeon，将 Fame/Silver/ReSpec/Faction/Might/Favor 加进去。

宝箱、神龛、副本事件点通过：

```txt
SetDungeonEventInformationAsync(id, uniqueName)
```

加到当前副本的 `Events` 集合里。

---

## 14. 市场/交易数据拼接逻辑

市场交易是典型“先缓存响应，再等请求/成交响应”的拼接。

```txt
AuctionGetOffersResponse
  → 缓存 _tempOffers

AuctionBuyOfferRequest / AuctionBuyLoadoutOfferResponse
  → 得到 AuctionId / PurchaseId

用 AuctionId 回查 _tempOffers
  → 拿到单价、税费、距离费、物品、数量

组合成 Trade
  → 加入 TradeMonitoringBindings.Trades
```

交易 UI 更新：

```txt
TradeController.AddTradeToBindingCollectionAsync(trade)
  ↓
Dispatcher.InvokeAsync
  ↓
TradeMonitoringBindings.Trades.Add(trade)
  ↓
UpdateFilteredTradesAsync()
  ↓
ShowTradeAsync 通知
```

交易还有短时间去重逻辑：如果 500ms 内同一个 `Id + Guid + Type + ItemIndex` 重复，就忽略。

---

## 15. 本地游戏资源如何参与 UI 展示

协议包里很多字段只是索引，不是名字：

```txt
ItemIndex
SpellIndex
MapIndex
MobIndex
```

插件启动时会从 Albion 客户端本地资源提取：

```txt
items.bin
mobs.bin
spells.bin
world.bin
```

转成：

```txt
items.json / indexedItems.json
mobs-modified.json
spells.xml
world-modified.json
```

UI 展示时通过 Controller 做映射：

```txt
ItemIndex → ItemController.GetItemByIndex() → 物品名、UniqueName、图标、品质、估价
SpellIndex → SpellData → 技能名/图标
MapIndex → WorldData → 地图类型、地图名、地图 GUID
MobIndex → MobsData → 怪物信息
```

例如掉落：

```txt
Loot.ItemIndex
  ↓
ItemController.GetItemByIndex()
  ↓
拿到 UniqueName / 本地化名 / 图标 / 品质 / 估价
  ↓
拼成 UI 通知和掉落列表
```

Damage Meter 武器也是：

```txt
CharacterEquipment.MainHand
  ↓
ItemController.GetItemByIndex()
  ↓
显示主手武器图标/信息
```

---

## 16. 持久化与恢复

它主要用 JSON 文件持久化，不是数据库。

保存路径大致在：

```txt
%LOCALAPPDATA%\StatisticsAnalysisTool\Instances\<实例ID>\
```

下面包括：

```txt
Settings.json
UserData/
GameFiles/
logs/
Backups/
temp/
ImageResources/
SpellImageResources/
```

保存采用 tmp-swap：

```txt
写 xxx.json.tmp
  ↓
写完整后 File.Move(tmp, xxx.json, overwrite: true)
```

读取时：

```txt
如果发现 xxx.json.tmp
  ↓
尝试读取 tmp
  ↓
如果 tmp 合法，则提升为正式文件
  ↓
如果 tmp 坏了，则删除 tmp
```

这样避免程序崩溃时把正式 JSON 写坏。

---

## 17. 为什么插件会黄/黑/绿

### 黑色

说明没有完整抓到有效游戏流量，可能原因：

- 没管理员运行
- Npcap 异常
- 加速器模式不支持路由
- 抓错网卡
- 游戏还没产生可识别 Photon 数据

### 黄色

说明抓到部分包，但关键拼接链不完整。常见情况：

```txt
HealthUpdate 抓到了
但 JoinResponse / NewCharacter / PartyJoined / CharacterEquipmentChanged 没抓完整
```

结果：

```txt
能看到部分队友输出
但自己的身份或装备/实体映射不完整
自己的输出显示不出来
```

### 绿色

说明关键链路完整：

```txt
JoinResponse
ChangeClusterResponse
NewCharacter
PartyJoined
HealthUpdate
CharacterEquipmentChanged
```

都能正常关联，Damage Meter / Loot / Dungeon 等功能才能完整工作。

---

## 18. 最重要的五条数据主线

### 18.1 身份线

```txt
JoinResponse
  → LocalUserData
  → UserTrackingBindings
  → EntityController.AddEntity(LocalPlayer)
  → DamageMeterBindings.SetLocalPlayer
```

### 18.2 实体线

```txt
NewCharacter
  → EntityController.AddEntity(Player)

NewMob
  → EntityController 记录怪物

CharacterEquipmentChanged
  → EntityController.SetCharacterEquipmentAsync

PartyJoined
  → EntityController.SetPartyAsync
```

### 18.3 战斗线

```txt
HealthUpdate
  → affectedId / causerId
  → EntityController.GetEntity(causerId)
  → 判断是否队友
  → 累计 Damage / Heal / TakenDamage
  → 生成或更新 DamageMeterFragment
  → DamageMeter UI 刷新
```

### 18.4 掉落线

```txt
NewEquipmentItem / NewSimpleItem
  → ObjectId → ItemIndex

AttachItemContainer
  → ContainerGuid + slot → ObjectId

InventoryMoveItem
  → ContainerSlot + ContainerGuid + UserInteractGuid

LocalUserData.InteractGuid
  → 判断是不是自己捡的

ItemController.GetItemByIndex
  → 翻译物品信息

LootController / DungeonController
  → 更新掉落日志和副本收益
```

### 18.5 地图/副本线

```txt
JoinResponse / ChangeClusterResponse
  → MapIndex / MapGuid / MapType
  → ClusterController.CurrentCluster
  → DungeonController._currentGuid
  → DungeonBindings.Dungeons
```

然后：

```txt
UpdateFame / TakeSilver / UpdateCurrency / MightAndFavor
  → DungeonController.AddValueToDungeon
  → 当前 Active Dungeon 累加收益
```

---

## 19. 如果想参考它做本地工具

最值得参考的设计：

1. 抓包层和业务层分离
2. Photon 协议解析独立成 Parser
3. Albion Event / Request / Response 独立 DTO
4. 每种协议对象一个 Handler
5. Controller 只负责业务拼接
6. ViewModel / Bindings 只负责 UI 状态
7. UI 通过 `INotifyPropertyChanged` + `ObservableCollection` 自动刷新
8. 本地资源先提取成 JSON/XML 缓存，再做索引映射
9. JSON 保存采用 tmp-swap，避免写坏文件

新增一个事件时一般流程：

```txt
1. 确认 EventCode / OperationCode
2. 新建 DTO 类
3. DTO 构造函数从 Dictionary<byte, object> 解析字段
4. 新建 Handler
5. 在 NetworkManager.Build() 注册
6. Handler 调 Controller
7. Controller 更新 Bindings / ViewModel
8. UI 自动刷新
```

---

## 20. 一句话总结

这套插件本质上是：

```txt
Photon 网络包解析器
  + Albion 协议事件分发器
  + 多包业务数据拼接器
  + WPF 数据绑定 UI
  + 本地 JSON 持久化缓存
```

它真正厉害的地方不是单个包解析，而是能把：

```txt
玩家身份
地图信息
实体 ObjectId
队伍关系
物品索引
容器槽位
血量变化
市场订单
本地游戏资源
```

全部拼成可读、可统计、可持久化的 UI 数据。
