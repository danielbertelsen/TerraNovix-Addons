-- For chimney_spill_test.gd: foul air on command, and a pile of soot in a filter.
tnx.register_command({ name = "probe", usage = "", description = "test" })
tnx.on("command", function(e)
  if e.name ~= "probe" then return end
  local x, y, z, n = tonumber(e.args[2]), tonumber(e.args[3]), tonumber(e.args[4]), tonumber(e.args[5])
  if e.args[1] == "emit" then tnx.pollution.emit("tnx:smoke", x, y, z, n)
  elseif e.args[1] == "sour" then tnx.pollution.emit("tnx:sour_gas", x, y, z, n)
  elseif e.args[1] == "soot" then tnx.machines.insert(x, y, z, "nordic_machines:soot_pile", n) end
end)
