-- What the citizens are good at. Everyone has six skills from 1 to 10, one or two of them good from the start, and each trade
-- leans on two of them. The better they suit a trade the faster they do it, and they learn by working.
local colony = require("colony")
local K = {}
K.ALL = { "strength", "craft", "nature", "cooking", "legs", "mind" } -- saved as a list in this order
K.MOST = 10
local AT = {}
for i, s in ipairs(K.ALL) do AT[s] = i end
-- trade -> the skill that counts twice, and the one that counts once
K.TRADES = {
  builder = { "craft", "strength" }, carpenter = { "craft", "mind" }, smith = { "craft", "strength" },
  miner = { "strength", "craft" }, guard = { "strength", "legs" }, forester = { "strength", "nature" },
  farmer = { "nature", "legs" }, herder = { "nature", "cooking" }, fisher = { "nature", "mind" },
  cook = { "cooking", "mind" }, teacher = { "mind", "cooking" }, scholar = { "mind", "nature" }, courier = { "legs", "strength" },
}
local LEARN = 240 -- seconds of work for each step, times the level they have: from 3 to 4 in 12 minutes, from 9 to 10 in 36

-- The skills of a citizen, given the first time they are asked for: 1 to 4 in each, one at 6 to 8 and one more at 4 to 6.
function K.of(who)
  if not who.skills then
    local s = {}
    for i in ipairs(K.ALL) do s[i] = math.random(1, 4) end
    local best = math.random(#s)
    s[(best + math.random(#s - 1) - 1) % #s + 1] = math.random(4, 6)
    s[best] = math.random(6, 8)
    who.skills = s
  end
  return who.skills
end

-- How well they suit a trade, 1 to 10.
function K.suits(who, trade)
  local s, t = K.of(who), K.TRADES[trade]
  return t and (2 * s[AT[t[1]]] + s[AT[t[2]]]) / 3 or 1
end

-- How fast they do it: 0.75 for the worst, 1 for a 4 (what everyone did before there were skills), 1.5 for the best.
function K.pace(who, trade) return 0.67 + K.suits(who, trade) / 12 end

-- `dt` seconds of work. True when they got better at something.
function K.learn(who, dt)
  local s, t = K.of(who), K.TRADES[who.job]
  if not t then return end
  local i = AT[t[1]]
  if s[i] >= K.MOST then i = AT[t[2]] end
  if s[i] >= K.MOST then return end
  who.taught = (who.taught or 0) + dt
  if who.taught < LEARN * s[i] then return end
  who.taught, s[i] = nil, s[i] + 1
  return true
end

-- The one of `list` that suits the trade best (the first of those who are as good) and where
-- they stand in it.
function K.best(list, trade)
  local best, at, place
  for i, who in ipairs(list) do
    local n = K.suits(who, trade)
    if not best or n > at then best, at, place = who, n, i end
  end
  return best, place
end

return K
