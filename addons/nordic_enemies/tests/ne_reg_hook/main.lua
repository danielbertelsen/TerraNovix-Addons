-- Test hook: another addon that joins the registers of Nordic Enemies without requiring it.
tnx.extend("nordic_enemies:hordes", "ne_reg_hook:on", { every = 1 })
tnx.extend("nordic_enemies:horde", "ne_reg_hook:lynx", { mob = "nordic_enemies:lynx", weight = 1000 })
tnx.extend("nordic_enemies:wild", "ne_reg_hook:musk", { mob = "nordic_enemies:muskox", time = "day", min_distance = 0, weight = 1 })
tnx.extend("nordic_enemies:place", "ne_reg_hook:den", { marker = "den", enemies = { "nordic_enemies:wolverine" } })
