# FRV 上下车诊断 0.1.0

配合 MDL3 dev70、HD2 Data Hub 0.7.5 和集成 HUD 使用。将此目录下的 mod.lua 放在 `%LOCALAPPDATA%\MDL\Helldivers2\Mods\frv_seat_probe\`，在 MDL 本地模组中启用「FRV 上下车诊断」。该脚本独立于 HUD 发布包，停用时关闭面板、日志和订阅。

左上角显示「记录中」后，先在单人任务靠近一辆 FRV。车外等 3 秒，进驾驶位等 5 秒，退出并走开等 3 秒，再重复一次。若副驾也有问题，可再单独测试副驾。测试后停用脚本。

日志追加到 `%APPDATA%\Arrowhead\Helldivers2\IntegratedHUD-FRV-SeatProbe.log`。按 START 时间与进程号对照 driver_hud_lua51.log。记录变化并每两秒输出 TICK。PLAYER、AVATAR 对照本地玩家引用与对象类型，SEAT、BATCH 对照字段读数，HUB 与 BODY 分别记录车体实体和网络对象。候选角色和本地所有的车体仅供排查，单独出现不能证明玩家已上车。多人场景请同时核对实体、引用、座位和距离。
