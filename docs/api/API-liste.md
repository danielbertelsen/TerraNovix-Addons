# API-liste: alle funksjoner, hendelser og tillatelser

**Generert** av `python tools/api_docs.py` fra C++-kilden. Ikke rediger for hånd. Hva hvert kall gjør, står i temadokumentet; se [[docs/API-oversikt|API-oversikt]].

**API 1.299**: 669 funksjoner, 235 hendelser, 428 egenskaper, 13 tillatelser. Alle funksjonene kalles som `tnx.<navn>` i Lua.

«Når» sier hvor kallet kan brukes: **R** = mens addonen registrerer seg, **K** = mens spillet kjører.

## Funksjonene

Områder: [`areas`](#areas), [`atmosphere`](#atmosphere), [`blocks`](#blocks), [`build`](#build), [`bus`](#bus), [`calendar`](#calendar), [`chunks`](#chunks), [`climate`](#climate), [`components`](#components), [`containers`](#containers), [`contracts`](#contracts), [`curves`](#curves), [`damage`](#damage), [`data`](#data), [`deposits`](#deposits), [`dimensions`](#dimensions), [`drops`](#drops), [`economy`](#economy), [`effects`](#effects), [`entities`](#entities), [`ents`](#ents), [`extensions`](#extensions), [`fluids`](#fluids), [`fx`](#fx), [`goals`](#goals), [`grid`](#grid), [`hitzones`](#hitzones), [`hud`](#hud), [`inventory`](#inventory), [`io`](#io), [`items`](#items), [`jobs`](#jobs), [`life`](#life), [`loot`](#loot), [`machines`](#machines), [`map`](#map), [`materials`](#materials), [`memory`](#memory), [`mobs`](#mobs), [`mods`](#mods), [`multiblock`](#multiblock), [`nav`](#nav), [`needs`](#needs), [`npcs`](#npcs), [`paths`](#paths), [`permissions`](#permissions), [`physics`](#physics), [`players`](#players), [`plc`](#plc), [`pollution`](#pollution), [`production`](#production), [`projectiles`](#projectiles), [`recipes`](#recipes), [`rooms`](#rooms), [`routes`](#routes), [`rules`](#rules), [`screens`](#screens), [`seats`](#seats), [`settings`](#settings), [`signal`](#signal), [`skills`](#skills), [`sound`](#sound), [`structures`](#structures), [`subgrids`](#subgrids), [`tech`](#tech), [`timers`](#timers), [`tnx`](#tnx), [`trade`](#trade), [`transport`](#transport), [`ui`](#ui), [`updates`](#updates), [`weather`](#weather), [`wind`](#wind), [`wireless`](#wireless), [`world`](#world)

### areas

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.areas.at(pos)` | K |  |
| `tnx.areas.can(entity, right, pos)` | K |  |
| `tnx.areas.create(owner, area)` | K | entities.edit |
| `tnx.areas.get(id)` | K |  |
| `tnx.areas.list([filter])` | K |  |
| `tnx.areas.remove(id)` | K | entities.edit |
| `tnx.areas.rights(entity, pos)` | K |  |
| `tnx.areas.set_owner(id, owner)` | K | entities.edit |
| `tnx.areas.set_role(id, entity, role)` | K | entities.edit |
| `tnx.areas.update(id, changes)` | K | entities.edit |

### atmosphere

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.atmosphere.add(room, gas, amount)` | K | world.edit |
| `tnx.atmosphere.add_outside(world, gases [, options])` | RK |  |
| `tnx.atmosphere.at(x, y, z)` | K |  |
| `tnx.atmosphere.block(x, y, z)` | K |  |
| `tnx.atmosphere.clear_flow(key)` | K | world.edit |
| `tnx.atmosphere.enable([options])` | RK |  |
| `tnx.atmosphere.flows()` | K |  |
| `tnx.atmosphere.get(room)` | K |  |
| `tnx.atmosphere.heat(room, kj)` | K | world.edit |
| `tnx.atmosphere.limits()` | K |  |
| `tnx.atmosphere.of(ref)` | K |  |
| `tnx.atmosphere.outside([world])` | K |  |
| `tnx.atmosphere.set(room, { gases, temperature })` | K | world.edit |
| `tnx.atmosphere.set_block(x, y, z, { heat, emits } or nil)` | K | world.edit |
| `tnx.atmosphere.set_flow(key, x, y, z, { gas, rate, power })` | K | world.edit |
| `tnx.atmosphere.set_outside(world, gases [, options])` | RK |  |
| `tnx.atmosphere.take(room, gas, amount)` | K | world.edit |
| `tnx.atmosphere.transfer(from, to, gas, amount)` | K | world.edit |
| `tnx.atmosphere.unwatch(key)` | K |  |
| `tnx.atmosphere.watch(key, room, cond)` | K |  |
| `tnx.atmosphere.watches()` | K |  |

### blocks

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.blocks.list([filter])` | RK |  |

### build

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.build.clear_preview(player [, id])` | K |  |
| `tnx.build.place(cells, options)` | K | world.edit |
| `tnx.build.preview(player, id, cells [, options])` | K |  |
| `tnx.build.previews(player)` | K |  |

### bus

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.bus.devices(x, y, z)` | K |  |
| `tnx.bus.set_name(x, y, z, name)` | K | world.edit |

### calendar

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.calendar.get([frame])` | K |  |
| `tnx.calendar.set_speed(factor)` | K | weather.control |
| `tnx.calendar.set_time(hour)` | K | weather.control |

### chunks

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.chunks.budget()` | K |  |
| `tnx.chunks.hold(name, x1, y1, z1, x2, y2, z2)` | K | chunks.hold |
| `tnx.chunks.is_loaded(x, y, z)` | K |  |
| `tnx.chunks.list()` | K |  |
| `tnx.chunks.release(name)` | K |  |
| `tnx.chunks.release_all()` | K |  |

### climate

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.climate.add_source(id, x, y, z, definition)` | K |  |
| `tnx.climate.at(x, y, z)` | K |  |
| `tnx.climate.at_many(list)` | K |  |
| `tnx.climate.clear_sources()` | K |  |
| `tnx.climate.felt(who [, { wearing }])` | K |  |
| `tnx.climate.radiation(x, y, z)` | K |  |
| `tnx.climate.remove_source(id)` | K |  |
| `tnx.climate.set_wetness(who, wetness)` | K |  |
| `tnx.climate.sources()` | K |  |
| `tnx.climate.temperature(x, y, z)` | K |  |

### components

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.components.get(target)` | K |  |
| `tnx.components.get_block(x, y, z [, type])` | K |  |
| `tnx.components.set_block(x, y, z, type, values)` | K | world.edit |
| `tnx.components.type(id)` | K |  |

### containers

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.containers.clear(x, y, z [, options])` | K | world.edit |
| `tnx.containers.count(x, y, z, item)` | K |  |
| `tnx.containers.extract(x, y, z, item, count [, options])` | K | world.edit |
| `tnx.containers.insert(x, y, z, item, count [, options])` | K | world.edit |
| `tnx.containers.list(x, y, z)` | K |  |
| `tnx.containers.move(from, to, item, count [, options])` | K | world.edit |

### contracts

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.contracts.accept(id, ref)` | K | entities.edit |
| `tnx.contracts.cancel(id [, reason])` | K | entities.edit |
| `tnx.contracts.get(id)` | K |  |
| `tnx.contracts.list([filter])` | K |  |
| `tnx.contracts.offer(from, to, definition)` | K | entities.edit |
| `tnx.contracts.progress(id, counter, amount)` | K | entities.edit |

### curves

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.curves.at(id, distance)` | K |  |
| `tnx.curves.at_point(x, y, z)` | K |  |
| `tnx.curves.attach_points(x, y, z)` | K |  |
| `tnx.curves.create(id, { profile, points \| from, to, sag, smooth, loop, path, attach })` | K |  |
| `tnx.curves.get(id)` | K |  |
| `tnx.curves.list([mod])` | K |  |
| `tnx.curves.nearest(id, x, y, z)` | K |  |
| `tnx.curves.profiles()` | K |  |
| `tnx.curves.remove(id)` | K |  |

### damage

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.damage.deal(target, amount, type)` | K |  |
| `tnx.damage.types()` | K |  |

### data

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.data.clear()` | K |  |
| `tnx.data.get(key)` | K |  |
| `tnx.data.keys()` | K |  |
| `tnx.data.remove(key)` | K |  |
| `tnx.data.set(key, value)` | K | data.store |
| `tnx.data.usage()` | K |  |
| `tnx.data.version()` | K |  |

### deposits

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.deposits.at(x, y, z)` | K |  |
| `tnx.deposits.extract(id, amount)` | K |  |
| `tnx.deposits.get(id)` | K |  |
| `tnx.deposits.near(x, y, z, radius [, filter])` | K |  |
| `tnx.deposits.restore(id, amount)` | K |  |
| `tnx.deposits.types()` | K |  |

### dimensions

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.dimensions.allow_weather(dimension, weather)` | R |  |
| `tnx.dimensions.create(definition)` | K | dimensions.manage |
| `tnx.dimensions.frame(id)` | K |  |
| `tnx.dimensions.info(id or frame)` | K |  |
| `tnx.dimensions.inside_border(x, y, z)` | K |  |
| `tnx.dimensions.list()` | K |  |
| `tnx.dimensions.remove(id)` | K | dimensions.manage |
| `tnx.dimensions.set_border(id or frame, border)` | K | dimensions.manage |
| `tnx.dimensions.set_fluids(world, fluids)` | K | dimensions.manage |

### drops

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.drops.get(uid)` | K |  |
| `tnx.drops.list([options])` | K |  |
| `tnx.drops.remove(uid [, count])` | K | players.items |
| `tnx.drops.spawn(item, count, x, y, z [, options])` | K | players.items |

### economy

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.economy.balance(ref, currency)` | K |  |
| `tnx.economy.balances(ref)` | K |  |
| `tnx.economy.currencies()` | K |  |
| `tnx.economy.exchange(a, b, deal [, reason])` | K | economy.edit |
| `tnx.economy.give(ref, currency, amount [, reason])` | K | economy.edit |
| `tnx.economy.take(ref, currency, amount [, reason])` | K | economy.edit |
| `tnx.economy.transfer(from, to, currency, amount [, reason])` | K | economy.edit |

### effects

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.effects.apply(target, effect [, options])` | K |  |
| `tnx.effects.clear(target)` | K |  |
| `tnx.effects.has(target, effect)` | K |  |
| `tnx.effects.list(target)` | K |  |
| `tnx.effects.modifier(target, name)` | K |  |
| `tnx.effects.remove(target, effect)` | K |  |
| `tnx.effects.types()` | K |  |

### entities

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.entities.get(ref)` | K |  |
| `tnx.entities.group_types()` | K |  |
| `tnx.entities.groups(ref)` | K |  |
| `tnx.entities.join(ref, group [, rank])` | K | entities.edit |
| `tnx.entities.knockback(ref, from, strength [, up])` | K | mobs.control |
| `tnx.entities.leave(ref, group)` | K | entities.edit |
| `tnx.entities.list([filter])` | K |  |
| `tnx.entities.members(group)` | K |  |
| `tnx.entities.owned(owner)` | K |  |
| `tnx.entities.owner(ref)` | K |  |
| `tnx.entities.push(ref, { x, y, z })` | K | mobs.control |
| `tnx.entities.ref(target)` | K |  |
| `tnx.entities.relate(from, relation, to [, value])` | K | entities.edit |
| `tnx.entities.relation(from, relation, to)` | K |  |
| `tnx.entities.relation_types()` | K |  |
| `tnx.entities.relations(ref [, relation [, direction]])` | K |  |
| `tnx.entities.set_owner(ref, owner)` | K | entities.edit |
| `tnx.entities.set_state(ref, type, values)` | K | entities.edit |
| `tnx.entities.state(ref [, type])` | K |  |
| `tnx.entities.teleport(ref, x, y, z)` | K | mobs.control |
| `tnx.entities.unrelate(from, relation, to)` | K | entities.edit |

### ents

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.ents.build(id, structure, x, y, z [, rotation [, options]])` | K | world.edit |
| `tnx.ents.cancel(id)` | K | mobs.control |
| `tnx.ents.equip(id, slot, item)` | K | mobs.control |
| `tnx.ents.equipment(id)` | K |  |
| `tnx.ents.follow(id, path [, options])` | K | mobs.control |
| `tnx.ents.get(id)` | K |  |
| `tnx.ents.give(id, item, count)` | K | mobs.control |
| `tnx.ents.kinds()` | K |  |
| `tnx.ents.list([kind])` | K |  |
| `tnx.ents.move_to(id, x, y, z [, reach [, via]])` | K | mobs.control |
| `tnx.ents.order(id, player, structure, x, y, z [, rotation [, options]])` | K | mobs.control |
| `tnx.ents.place(id, x, y, z, block [, facing])` | K | world.edit |
| `tnx.ents.remove(id)` | K | mobs.control |
| `tnx.ents.respawn(id [, x, y, z])` | K | mobs.control |
| `tnx.ents.set_yaw(id, yaw)` | K | mobs.control |
| `tnx.ents.spawn(id, kind, x, y, z [, name [, owner [, yaw]]])` | K | mobs.control |
| `tnx.ents.take(id, item, count)` | K | mobs.control |
| `tnx.ents.tame(id, owner [, options])` | K | mobs.control |
| `tnx.ents.unequip(id, slot)` | K | mobs.control |
| `tnx.ents.untame(id)` | K | mobs.control |

### extensions

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.extensions.get(point, id)` | RK |  |
| `tnx.extensions.has(point)` | RK |  |
| `tnx.extensions.list(point)` | RK |  |
| `tnx.extensions.points()` | RK |  |

### fluids

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.fluids.at(x, y, z)` | K |  |
| `tnx.fluids.exists(id)` | RK |  |
| `tnx.fluids.get(id)` | RK |  |
| `tnx.fluids.heat(x, y, z, joules)` | K | world.edit |
| `tnx.fluids.list()` | RK |  |
| `tnx.fluids.place(x, y, z, id, amount)` | K |  |
| `tnx.fluids.set_temperature(x, y, z, degrees)` | K | world.edit |
| `tnx.fluids.take(x, y, z [, max])` | K |  |
| `tnx.fluids.temperature(x, y, z)` | K |  |

### fx

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.fx.clear()` | K |  |
| `tnx.fx.list()` | K |  |
| `tnx.fx.play(x, y, z, definition)` | K |  |
| `tnx.fx.remove(id)` | K |  |
| `tnx.fx.set(id, x, y, z, definition)` | K |  |

### goals

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.goals.assign(ref, set)` | K | entities.edit |
| `tnx.goals.evaluate(ref, set)` | K |  |
| `tnx.goals.get(ref)` | K |  |
| `tnx.goals.types()` | K |  |
| `tnx.goals.unassign(ref)` | K | entities.edit |

### grid

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.grid.converter(x, y, z)` | K |  |
| `tnx.grid.converters([filter])` | K |  |
| `tnx.grid.info(x, y, z)` | K |  |
| `tnx.grid.link(id, spec)` | K | world.edit |
| `tnx.grid.links([filter])` | K |  |
| `tnx.grid.members(x, y, z [, options])` | K |  |
| `tnx.grid.node_types([mod])` | RK |  |
| `tnx.grid.repair(x, y, z)` | K | world.edit |
| `tnx.grid.resources()` | RK |  |
| `tnx.grid.set(x, y, z, values)` | K | world.edit |
| `tnx.grid.set_ports(x, y, z, ports)` | K | world.edit |
| `tnx.grid.set_variant(x, y, z, block [, player])` | K | world.edit |
| `tnx.grid.unlink(id)` | K | world.edit |

### hitzones

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.hitzones.at(entity, x, y, z)` | K |  |
| `tnx.hitzones.get(id)` | K |  |

### hud

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.hud.clear(player)` | K |  |
| `tnx.hud.list(player)` | K |  |
| `tnx.hud.remove(player, id)` | K |  |
| `tnx.hud.set(player, id, definition)` | K |  |

### inventory

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.inventory.count(player, item)` | K |  |
| `tnx.inventory.empty_held(player [, fluid])` | K | players.items |
| `tnx.inventory.fill_held(player, fluid [, available])` | K | players.items |
| `tnx.inventory.get(player, slot)` | K |  |
| `tnx.inventory.get_held_state(player [, type])` | K |  |
| `tnx.inventory.get_state(player, slot [, type])` | K |  |
| `tnx.inventory.give(player, item, count [, data])` | K | players.items |
| `tnx.inventory.held(player)` | K |  |
| `tnx.inventory.list(player)` | K |  |
| `tnx.inventory.move(player, from, to [, count])` | K | players.items |
| `tnx.inventory.select(player, slot)` | K | players.items |
| `tnx.inventory.set_held_data(player, data)` | K | players.items |
| `tnx.inventory.set_held_state(player, type, values)` | K | players.items |
| `tnx.inventory.set_slot(player, slot, item, count [, data])` | K | players.items |
| `tnx.inventory.set_slot_data(player, slot, data)` | K | players.items |
| `tnx.inventory.set_slot_state(player, slot, type, values)` | K | players.items |
| `tnx.inventory.take(player, item, count)` | K | players.items |
| `tnx.inventory.take_slot(player, slot [, count])` | K | players.items |
| `tnx.inventory.weight(player)` | K |  |

### io

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.io.functions(x, y, z)` | K |  |
| `tnx.io.read(x, y, z, name)` | K |  |

### items

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.items.drop(item, count, x, y, z)` | K | players.items |
| `tnx.items.exists(id)` | K |  |
| `tnx.items.filled(container, fluid)` | K |  |
| `tnx.items.fluid(item)` | K |  |
| `tnx.items.key(item [, data])` | RK |  |
| `tnx.items.key_state(key [, type])` | K |  |
| `tnx.items.key_with_state(key, type, values)` | K |  |
| `tnx.items.list([filter])` | RK |  |
| `tnx.items.ordered(id)` | K |  |
| `tnx.items.orders(id)` | K |  |
| `tnx.items.split_key(key)` | RK |  |
| `tnx.items.state_data(item, state)` | K |  |

### jobs

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.jobs.add_store(board, x, y, z)` | K | entities.edit |
| `tnx.jobs.cancel(id)` | K | entities.edit |
| `tnx.jobs.claim(worker [, board])` | K | entities.edit |
| `tnx.jobs.done(id, worker)` | K | entities.edit |
| `tnx.jobs.get(id)` | K |  |
| `tnx.jobs.join(worker, board [, shift])` | K | entities.edit |
| `tnx.jobs.leave(worker [, board])` | K | entities.edit |
| `tnx.jobs.list([board [, kind]])` | K |  |
| `tnx.jobs.of(worker)` | K |  |
| `tnx.jobs.post(job)` | K | entities.edit |
| `tnx.jobs.release(id, worker [, reason])` | K | entities.edit |
| `tnx.jobs.remove_store(board, x, y, z)` | K | entities.edit |
| `tnx.jobs.renew(id, worker)` | K | entities.edit |
| `tnx.jobs.set_data(id, data)` | K | entities.edit |
| `tnx.jobs.set_priority(id, priority)` | K | entities.edit |
| `tnx.jobs.stores(board)` | K |  |
| `tnx.jobs.take(id, worker)` | K | entities.edit |
| `tnx.jobs.worker(worker)` | K |  |

### life

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.life.breed(a, b)` | K | entities.edit |
| `tnx.life.get(ref)` | K |  |
| `tnx.life.set_age(ref, age)` | K | entities.edit |
| `tnx.life.start(ref, cycle [, age])` | K | entities.edit |
| `tnx.life.stop(ref)` | K | entities.edit |
| `tnx.life.types()` | K |  |

### loot

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.loot.get(id)` | K |  |
| `tnx.loot.roll(table [, options])` | K |  |
| `tnx.loot.spot(x, y, z)` | K |  |
| `tnx.loot.tables()` | K |  |

### machines

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.machines.configure(x, y, z, options)` | K | world.edit |
| `tnx.machines.drain(x, y, z)` | K | world.edit |
| `tnx.machines.extract(x, y, z, id, amount)` | K | world.edit |
| `tnx.machines.info(x, y, z)` | K |  |
| `tnx.machines.insert(x, y, z, id, amount)` | K | world.edit |
| `tnx.machines.list([machine])` | K |  |
| `tnx.machines.set_slot(x, y, z, slot, key [, count])` | K | world.edit |
| `tnx.machines.set_state(x, y, z, state [, reason])` | K | world.edit |
| `tnx.machines.slot(x, y, z, slot)` | K |  |
| `tnx.machines.summary()` | K |  |
| `tnx.machines.types()` | K |  |

### map

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.map.add_marker(owner, marker)` | K | entities.edit |
| `tnx.map.exploration(entity [, area])` | K |  |
| `tnx.map.explored(entity, x, z [, frame])` | K |  |
| `tnx.map.get(id)` | K |  |
| `tnx.map.hide(entity [, area])` | K | entities.edit |
| `tnx.map.layer_shown(player, layer)` | K |  |
| `tnx.map.layers()` | K |  |
| `tnx.map.markers([filter])` | K |  |
| `tnx.map.remove_marker(id)` | K | entities.edit |
| `tnx.map.reveal(entity, area)` | K | entities.edit |
| `tnx.map.set_layer(player, layer, shown)` | K | entities.edit |
| `tnx.map.update_marker(id, changes)` | K | entities.edit |
| `tnx.map.visible(player [, filter])` | K |  |

### materials

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.materials.get(id)` | K |  |
| `tnx.materials.list()` | K |  |

### memory

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.memory.forget(ref, key)` | K | entities.edit |
| `tnx.memory.list(ref)` | K |  |
| `tnx.memory.recall(ref, key)` | K |  |
| `tnx.memory.remember(ref, key, value [, seconds])` | K | entities.edit |

### mobs

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.mobs.attack(uid, target [, options])` | K | mobs.control |
| `tnx.mobs.damage(uid, amount)` | K | mobs.control |
| `tnx.mobs.equip(uid, slot, item)` | K | mobs.control |
| `tnx.mobs.equipment(uid)` | K |  |
| `tnx.mobs.find_cover(target, threat [, options])` | K | mobs.control |
| `tnx.mobs.flank(members, target [, options])` | K | mobs.control |
| `tnx.mobs.follow(uid, target [, options])` | K | mobs.control |
| `tnx.mobs.get_life(uid)` | K |  |
| `tnx.mobs.kill(uid)` | K | mobs.control |
| `tnx.mobs.list()` | K |  |
| `tnx.mobs.noise(x, y, z, radius [, kind])` | K | mobs.control |
| `tnx.mobs.play_clip(target, clip [, options])` | K | mobs.control |
| `tnx.mobs.push(target, { x, y, z })` | K | mobs.control |
| `tnx.mobs.remove(uid)` | K | mobs.control |
| `tnx.mobs.say(target, text, args)` | K | mobs.control |
| `tnx.mobs.senses(uid)` | K |  |
| `tnx.mobs.set_behavior(uid, behavior, on)` | K | mobs.control |
| `tnx.mobs.set_data(uid, key, value)` | K | mobs.control |
| `tnx.mobs.set_label(target, label)` | K | mobs.control |
| `tnx.mobs.set_life(uid, fields)` | K | mobs.control |
| `tnx.mobs.set_look(target, look)` | K | mobs.control |
| `tnx.mobs.set_scale(uid, scale)` | K | mobs.control |
| `tnx.mobs.set_type(uid, id)` | K | mobs.control |
| `tnx.mobs.spawn(id, x, y, z [, options])` | K | mobs.control |
| `tnx.mobs.stand(uid [, seconds])` | K | mobs.control |
| `tnx.mobs.steer(uid, x, z [, run [, seconds]])` | K | mobs.control |
| `tnx.mobs.stop_clip(target)` | K | mobs.control |
| `tnx.mobs.teleport(uid, x, y, z)` | K | mobs.control |
| `tnx.mobs.types([filter])` | RK |  |
| `tnx.mobs.unequip(uid, slot)` | K | mobs.control |

### mods

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.mods.is_loaded(id)` | RK |  |
| `tnx.mods.time([addon])` | K |  |
| `tnx.mods.times()` | K |  |
| `tnx.mods.version(id)` | RK |  |

### multiblock

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.multiblock.check(id, x, y, z)` | K |  |
| `tnx.multiblock.info(x, y, z)` | K |  |
| `tnx.multiblock.list([id])` | K |  |
| `tnx.multiblock.plan(id, x, y, z [, options])` | K |  |
| `tnx.multiblock.set_fill(x, y, z, fill)` | K | world.edit |

### nav

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.nav.cancel(id)` | K |  |
| `tnx.nav.distance(from, to [, options])` | K |  |
| `tnx.nav.path(from, to [, options])` | K |  |
| `tnx.nav.reachable(from, to [, options])` | K |  |
| `tnx.nav.request(from, to [, options])` | K |  |
| `tnx.nav.result(id)` | K |  |

### needs

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.needs.add(ref, need, amount)` | K | entities.edit |
| `tnx.needs.get(ref, need)` | K |  |
| `tnx.needs.list(ref)` | K |  |
| `tnx.needs.remove(ref, need)` | K | entities.edit |
| `tnx.needs.set(ref, need, value)` | K | entities.edit |
| `tnx.needs.types()` | K |  |

### npcs

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.npcs.build(id, structure, x, y, z [, rotation [, options]])` | K | world.edit |
| `tnx.npcs.cancel(id)` | K | mobs.control |
| `tnx.npcs.create(id, type, x, y, z [, name [, owner [, yaw]]])` | K | mobs.control |
| `tnx.npcs.get(id)` | K |  |
| `tnx.npcs.give(id, item, count)` | K | mobs.control |
| `tnx.npcs.list()` | K |  |
| `tnx.npcs.move_to(id, x, y, z [, reach [, via]])` | K | mobs.control |
| `tnx.npcs.order(id, player, structure, x, y, z [, rotation [, options]])` | K | mobs.control |
| `tnx.npcs.place(id, x, y, z, block [, facing])` | K | world.edit |
| `tnx.npcs.protect_area(area, x1, y1, z1, x2, y2, z2 [, owner])` | K | mobs.control |
| `tnx.npcs.remove(id)` | K | mobs.control |
| `tnx.npcs.respawn(id [, x, y, z])` | K | mobs.control |
| `tnx.npcs.set_pace(id, factor)` | K | mobs.control |
| `tnx.npcs.set_yaw(id, yaw)` | K | mobs.control |
| `tnx.npcs.take(id, item, count)` | K | mobs.control |
| `tnx.npcs.unprotect_area(area)` | K | mobs.control |

### paths

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.paths.at(id, distance)` | K |  |
| `tnx.paths.create(id, points [, { loop, smooth }])` | K |  |
| `tnx.paths.get(id)` | K |  |
| `tnx.paths.list()` | K |  |
| `tnx.paths.nearest(id, x, y, z)` | K |  |
| `tnx.paths.remove(id)` | K |  |

### permissions

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.permissions.all()` | K |  |
| `tnx.permissions.has(name)` | K |  |
| `tnx.permissions.list()` | K |  |

### physics

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.physics.block(block)` | K |  |
| `tnx.physics.sample(x, y, z)` | K |  |
| `tnx.physics.submerged(id)` | K |  |

### players

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.players.animation(player)` | K |  |
| `tnx.players.damage(player, amount [, cause])` | K | players.affect |
| `tnx.players.exempt(player, kinds, seconds)` | K | players.move |
| `tnx.players.feed(player, amount)` | K | players.affect |
| `tnx.players.heal(player, amount)` | K | players.affect |
| `tnx.players.list()` | K |  |
| `tnx.players.message(id, key [, args])` | K |  |
| `tnx.players.play_animation(player, animation [, options])` | K |  |
| `tnx.players.push(player, { x, y, z })` | K | players.move |
| `tnx.players.set_spawn(player, { x, y, z [, frame] } \| nil)` | K | players.move |
| `tnx.players.stop_animation(player)` | K |  |
| `tnx.players.teleport(id, x, y, z)` | K | players.move |

### plc

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.plc.list()` | K |  |
| `tnx.plc.program(x, y, z)` | K |  |
| `tnx.plc.set_program(x, y, z, source)` | K | world.edit |
| `tnx.plc.set_vars(x, y, z, vars)` | K | world.edit |
| `tnx.plc.start(x, y, z)` | K | world.edit |
| `tnx.plc.status(x, y, z)` | K |  |
| `tnx.plc.stop(x, y, z)` | K | world.edit |

### pollution

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.pollution.at(x, y, z)` | K |  |
| `tnx.pollution.at_many(list)` | K |  |
| `tnx.pollution.block(x, y, z)` | K |  |
| `tnx.pollution.clear([id])` | K | world.edit |
| `tnx.pollution.configure(id, changes)` | K |  |
| `tnx.pollution.emit(id, x, y, z, amount [, height])` | K | world.edit |
| `tnx.pollution.set_block(x, y, z, { rates, factor, height } or nil)` | K | world.edit |
| `tnx.pollution.stats()` | K |  |

### production

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.production.plan(request)` | K |  |
| `tnx.production.recipes([filter])` | K |  |

### projectiles

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.projectiles.get(id)` | K |  |
| `tnx.projectiles.list()` | K |  |
| `tnx.projectiles.remove(id)` | K |  |
| `tnx.projectiles.spawn(x, y, z, vx, vy, vz [, options])` | K |  |

### recipes

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.recipes.for_item(item)` | K |  |
| `tnx.recipes.get(id)` | K |  |
| `tnx.recipes.list([filter])` | K |  |
| `tnx.recipes.locked(player, id)` | K |  |
| `tnx.recipes.plan(request)` | K |  |
| `tnx.recipes.uses(item)` | K |  |

### rooms

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.rooms.at(x, y, z)` | K |  |
| `tnx.rooms.blocks(id [, options])` | K |  |
| `tnx.rooms.contains(id, x, y, z)` | K |  |
| `tnx.rooms.enable([options])` | RK |  |
| `tnx.rooms.get(id)` | K |  |
| `tnx.rooms.limits()` | K |  |
| `tnx.rooms.list([filter])` | K |  |
| `tnx.rooms.neighbors(id)` | K |  |
| `tnx.rooms.of(ref)` | K |  |
| `tnx.rooms.probe(x, y, z)` | K |  |
| `tnx.rooms.rescan(x, y, z)` | K |  |
| `tnx.rooms.sweep(min, max)` | K |  |
| `tnx.rooms.trace(x, y, z [, options])` | K |  |
| `tnx.rooms.unwatch(name)` | K |  |
| `tnx.rooms.watch(x, y, z, name)` | K |  |

### routes

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.routes.create(id, { carrier, path, stops, loop, reverse, capacity, speed, reach, data, drive })` | K | world.edit |
| `tnx.routes.depart(id)` | K | world.edit |
| `tnx.routes.get(id)` | K |  |
| `tnx.routes.go_to(id, index)` | K | world.edit |
| `tnx.routes.list([mod])` | K |  |
| `tnx.routes.pause(id [, on])` | K | world.edit |
| `tnx.routes.remove(id)` | K | world.edit |
| `tnx.routes.set_cargo(id, item, count)` | K | world.edit |

### rules

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.rules.all([world])` | K |  |
| `tnx.rules.get(name [, world])` | K |  |
| `tnx.rules.set(name, value [, world])` | K | dimensions.manage |

### screens

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.screens.close(player, id)` | K |  |
| `tnx.screens.list()` | RK |  |
| `tnx.screens.open(player, id)` | K |  |
| `tnx.screens.set(player, name, value)` | K |  |

### seats

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.seats.get(rider)` | K |  |
| `tnx.seats.input(rider)` | K |  |
| `tnx.seats.leave(rider)` | K |  |
| `tnx.seats.list()` | K |  |
| `tnx.seats.riders(target)` | K |  |
| `tnx.seats.sit(rider, target [, options])` | K |  |

### settings

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.settings.all([player])` | RK |  |
| `tnx.settings.get(id [, player])` | RK |  |
| `tnx.settings.of_player(player)` | K |  |

### signal

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.signal.info(x, y, z)` | K |  |
| `tnx.signal.send(x, y, z, data)` | K |  |
| `tnx.signal.set(x, y, z, level)` | K | world.edit |
| `tnx.signal.set_delay(x, y, z, steps)` | K | world.edit |

### skills

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.skills.add_xp(ref, skill, amount)` | K | entities.edit |
| `tnx.skills.can_unlock(ref, unlock)` | K |  |
| `tnx.skills.forget(ref, unlock)` | K | entities.edit |
| `tnx.skills.get(ref, skill)` | K |  |
| `tnx.skills.has(ref, unlock)` | K |  |
| `tnx.skills.list(ref)` | K |  |
| `tnx.skills.set_level(ref, skill, level)` | K | entities.edit |
| `tnx.skills.types()` | K |  |
| `tnx.skills.unlock(ref, unlock [, force])` | K | entities.edit |
| `tnx.skills.unlock_types()` | K |  |
| `tnx.skills.unlocks(ref)` | K |  |

### sound

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.sound.ambient(player, id [, options])` | K |  |
| `tnx.sound.muffle(x1, y1, z1, x2, y2, z2)` | K |  |
| `tnx.sound.music(player, id [, options])` | K |  |
| `tnx.sound.playing(player)` | K |  |

### structures

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.structures.find(x, z, radius [, filter])` | K |  |
| `tnx.structures.nearest(x, z [, filter])` | K |  |

### subgrids

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.subgrids.add_coupler(id, name, { x, y, z, kind })` | K |  |
| `tnx.subgrids.assemble(x1, y1, z1, x2, y2, z2 [, tag])` | K | world.edit |
| `tnx.subgrids.assemble_connected(x, y, z [, { stop, tag, check }])` | K | world.edit |
| `tnx.subgrids.board(id, carrier [, { x, y, z, yaw }])` | K |  |
| `tnx.subgrids.body(id, { mass, drag, angular_drag, friction, buoyancy, gravity, follow_ground, current } \| false)` | K |  |
| `tnx.subgrids.carried(id)` | K |  |
| `tnx.subgrids.couple(a, coupler_a, b, coupler_b [, { joint, range, length, axis, min, max, spring, damping, rest, break_force, speed, rpm, accel, to, free }])` | K |  |
| `tnx.subgrids.couplers(id)` | K |  |
| `tnx.subgrids.couplers_near(id, coupler [, range])` | K |  |
| `tnx.subgrids.decouple(id, coupler)` | K |  |
| `tnx.subgrids.disassemble(id)` | K | world.edit |
| `tnx.subgrids.drive(id, to [, { speed, accel, decel, reach, roads, offroad, climb, step, drop, width, length, height, axles, max_nodes }])` | K |  |
| `tnx.subgrids.follow(id, path, { speed, accel, decel, axles = { front, rear }, reverse, keep_facing, at, stop_at })` | K |  |
| `tnx.subgrids.get(id)` | K |  |
| `tnx.subgrids.joint(id, coupler)` | K |  |
| `tnx.subgrids.leave(id)` | K |  |
| `tnx.subgrids.list([frame])` | K |  |
| `tnx.subgrids.move_by(id, { forward, left, up, turn, pitch, roll, speed, turn_speed, accel, decel })` | K | world.edit |
| `tnx.subgrids.move_to(id, { x, y, z, yaw, pitch, roll, speed, turn_speed, accel, decel })` | K | world.edit |
| `tnx.subgrids.plan_drive(id, to [, options])` | K |  |
| `tnx.subgrids.pump(id, m3 [, x, y, z])` | K |  |
| `tnx.subgrids.push(id, { fx, fy, fz, forward, up, right, yaw, pitch, roll })` | K |  |
| `tnx.subgrids.remove_coupler(id, name)` | K |  |
| `tnx.subgrids.set_collide(id, on [, clearance])` | K | world.edit |
| `tnx.subgrids.set_ease(id, accel [, decel])` | K | world.edit |
| `tnx.subgrids.set_hit_entities(id, on [, { min_speed, cooldown }])` | K | world.edit |
| `tnx.subgrids.set_hit_vehicles(id, on)` | K | world.edit |
| `tnx.subgrids.set_joint(id, coupler, { min, max, limits, spring, damping, rest, break_force, speed, rpm, accel, to, free, push, max_torque, drive })` | K |  |
| `tnx.subgrids.set_velocity(id, { x, y, z, yaw, pitch, roll })` | K |  |
| `tnx.subgrids.spawn(structure, x, y, z [, yaw [, tag [, overlap]]])` | K | world.edit |
| `tnx.subgrids.spin(id, { axis, at, speed, rpm, accel, to, free, spring, damping, rest, min, max, limits, push, max_torque, drive } \| false)` | K |  |
| `tnx.subgrids.stop(id)` | K | world.edit |
| `tnx.subgrids.stops(x, y, z)` | K |  |
| `tnx.subgrids.teleport(id, { x, y, z, frame, yaw, pitch, roll })` | K |  |
| `tnx.subgrids.to_local(id, x, y, z)` | K |  |
| `tnx.subgrids.to_world(id, x, y, z)` | K |  |
| `tnx.subgrids.train(id)` | K |  |
| `tnx.subgrids.turn(id, angle [, radius [, speed [, { accel, decel }]]])` | K | world.edit |

### tech

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.tech.ages([player])` | K |  |
| `tnx.tech.missing(player, item)` | K |  |

### timers

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.timers.after(seconds [, name] [, data] [, options])` | K |  |
| `tnx.timers.cancel(id_or_name)` | K |  |
| `tnx.timers.every(seconds [, name] [, data] [, options])` | K |  |
| `tnx.timers.list()` | K |  |

### tnx

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.add_to_tag(tag, members)` | R |  |
| `tnx.bind_grid_node(binding)` | R |  |
| `tnx.biome_options(list)` | R |  |
| `tnx.biome_roles(table)` | R |  |
| `tnx.disable(spec)` | R |  |
| `tnx.disable_biomes(list)` | R |  |
| `tnx.disable_item(id)` | R |  |
| `tnx.extend(point, id, data)` | R |  |
| `tnx.info()` | RK |  |
| `tnx.lock_recipe(id, unlock)` | R |  |
| `tnx.log(level, text)` | RK |  |
| `tnx.modify_block(id, changes)` | R |  |
| `tnx.modify_item(id, changes)` | R |  |
| `tnx.modify_mob(id, changes)` | R |  |
| `tnx.notify(player, definition)` | K |  |
| `tnx.on_generate(options, function)` | R |  |
| `tnx.order(id_or_list)` | R |  |
| `tnx.play_sound(id [, x, y, z [, volume [, pitch]]])` | K |  |
| `tnx.register_age(definition)` | R |  |
| `tnx.register_animation(def)` | R |  |
| `tnx.register_assembly(definition)` | R |  |
| `tnx.register_attach_points(definition)` | R |  |
| `tnx.register_behavior(definition)` | R |  |
| `tnx.register_biome(definition)` | R |  |
| `tnx.register_biome_color(definition)` | R |  |
| `tnx.register_block(definition)` | R |  |
| `tnx.register_bridge(definition)` | R |  |
| `tnx.register_bus_node(definition)` | R |  |
| `tnx.register_category(definition)` | R |  |
| `tnx.register_cave(definition)` | R |  |
| `tnx.register_climate(definition)` | R |  |
| `tnx.register_command(definition)` | R |  |
| `tnx.register_component_type(definition)` | R |  |
| `tnx.register_crop(definition)` | R |  |
| `tnx.register_currency(definition)` | R |  |
| `tnx.register_curve_profile(definition)` | R |  |
| `tnx.register_damage_type(definition)` | R |  |
| `tnx.register_deposit(definition)` | R |  |
| `tnx.register_dimension(definition)` | R |  |
| `tnx.register_entity_kind(definition)` | R |  |
| `tnx.register_equipment_slot(definition)` | R |  |
| `tnx.register_extension_point(definition)` | R |  |
| `tnx.register_fluid(definition)` | R |  |
| `tnx.register_goal_set(definition)` | R |  |
| `tnx.register_grid_node(definition)` | R |  |
| `tnx.register_grid_node_type(definition)` | R |  |
| `tnx.register_group(definition)` | R |  |
| `tnx.register_hitzones(id, zones)` | R |  |
| `tnx.register_io(definition)` | R |  |
| `tnx.register_item(definition)` | R |  |
| `tnx.register_key(definition)` | R |  |
| `tnx.register_landform(definition)` | R |  |
| `tnx.register_lang(locale, strings [, name])` | R |  |
| `tnx.register_life_cycle(definition)` | R |  |
| `tnx.register_loot_table(definition)` | R |  |
| `tnx.register_machine(definition)` | R |  |
| `tnx.register_machine_recipe(definition)` | R |  |
| `tnx.register_map_layer(definition)` | R |  |
| `tnx.register_material(definition)` | R |  |
| `tnx.register_mob(definition)` | R |  |
| `tnx.register_multiblock(definition)` | R |  |
| `tnx.register_need(definition)` | R |  |
| `tnx.register_ore(definition)` | R |  |
| `tnx.register_particle(definition)` | R |  |
| `tnx.register_plc(definition)` | R |  |
| `tnx.register_pollutant(definition)` | R |  |
| `tnx.register_pool(definition)` | R |  |
| `tnx.register_recipe(definition)` | R |  |
| `tnx.register_relation(definition)` | R |  |
| `tnx.register_resource(definition)` | R |  |
| `tnx.register_road(definition)` | R |  |
| `tnx.register_rock(definition)` | R |  |
| `tnx.register_room_anchor(definition)` | R |  |
| `tnx.register_seabed(definition)` | R |  |
| `tnx.register_season_profile(definition)` | R |  |
| `tnx.register_signal_node(definition)` | R |  |
| `tnx.register_skill(definition)` | R |  |
| `tnx.register_stamp(definition)` | R |  |
| `tnx.register_station(definition)` | R |  |
| `tnx.register_station_module(definition)` | R |  |
| `tnx.register_status_effect(definition)` | R |  |
| `tnx.register_structure(definition)` | R |  |
| `tnx.register_tech(item, definition)` | R |  |
| `tnx.register_tool_material(definition)` | R |  |
| `tnx.register_tool_type(definition)` | R |  |
| `tnx.register_tunnel(definition)` | R |  |
| `tnx.register_unlock(definition)` | R |  |
| `tnx.register_update(definition)` | R |  |
| `tnx.register_weather(definition)` | R |  |
| `tnx.register_wind_effect(definition)` | R |  |
| `tnx.register_wireless_node(definition)` | R |  |
| `tnx.remove_recipe(id)` | R |  |
| `tnx.remove_recipes_for(item_id)` | R |  |
| `tnx.replace_biomes(table)` | R |  |
| `tnx.replace_recipe(definition)` | R |  |
| `tnx.set_components(target, spec)` | R |  |
| `tnx.terrain_profile(table)` | R |  |

### trade

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.trade.pending()` | K |  |
| `tnx.trade.request(a, b, offer [, reason])` | K |  |

### transport

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.transport.cancel(id)` | K |  |
| `tnx.transport.cancel_order(id)` | K |  |
| `tnx.transport.contents(x, y, z)` | K |  |
| `tnx.transport.extract(x, y, z, id, amount [, token])` | K | world.edit |
| `tnx.transport.filter(x, y, z)` | K |  |
| `tnx.transport.insert(x, y, z, id, amount)` | K | world.edit |
| `tnx.transport.order(request)` | K | world.edit |
| `tnx.transport.order_info(id)` | K |  |
| `tnx.transport.orders()` | K |  |
| `tnx.transport.pause_order(id, paused)` | K |  |
| `tnx.transport.release(token)` | K |  |
| `tnx.transport.reservations()` | K |  |
| `tnx.transport.reserve(x, y, z, id, amount)` | K |  |
| `tnx.transport.send(request)` | K | world.edit |
| `tnx.transport.set_filter(x, y, z, filter)` | K | world.edit |
| `tnx.transport.transfers()` | K |  |

### ui

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.ui.close(player, id)` | K |  |
| `tnx.ui.fill_recipe(player, recipe)` | K |  |
| `tnx.ui.list(player)` | K |  |
| `tnx.ui.live(player, id, field, live)` | K |  |
| `tnx.ui.open(player, id, definition)` | K |  |
| `tnx.ui.values(player, id)` | K |  |

### updates

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.updates.info(x, y, z)` | K |  |
| `tnx.updates.limits()` | K |  |
| `tnx.updates.now()` | K |  |
| `tnx.updates.request(x, y, z)` | K |  |
| `tnx.updates.set(x, y, z, intervals)` | K |  |
| `tnx.updates.stats()` | K |  |

### weather

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.weather.get([frame])` | K |  |
| `tnx.weather.set(id [, seconds [, frame]])` | K | weather.control |

### wind

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.wind.at(x, y, z)` | K |  |
| `tnx.wind.clear()` | K | weather.control |
| `tnx.wind.get([frame])` | K |  |
| `tnx.wind.set(definition)` | K | weather.control |

### wireless

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.wireless.info(x, y, z)` | K |  |
| `tnx.wireless.send(x, y, z, data)` | K |  |
| `tnx.wireless.set(x, y, z, level)` | K | world.edit |
| `tnx.wireless.set_channel(x, y, z, channel)` | K | world.edit |

### world

| Kall | Når | Tillatelse |
|---|---|---|
| `tnx.world.block_exists(id)` | RK |  |
| `tnx.world.can_dig(x, y, z, options)` | K |  |
| `tnx.world.can_move_region(x1, y1, z1, x2, y2, z2, dx, dy, dz)` | K |  |
| `tnx.world.dig(x, y, z, options)` | K | world.edit |
| `tnx.world.explode(x, y, z, radius [, options])` | K | world.explode |
| `tnx.world.get_block(x, y, z)` | K |  |
| `tnx.world.has_tag(id, tag)` | RK |  |
| `tnx.world.light(x, y, z)` | K |  |
| `tnx.world.move_region(x1, y1, z1, x2, y2, z2, dx, dy, dz [, tag])` | K | world.edit |
| `tnx.world.raycast(x, y, z, dx, dy, dz [, options])` | K |  |
| `tnx.world.scan(x1, y1, z1, x2, y2, z2 [, options])` | K |  |
| `tnx.world.set_block(x, y, z, id)` | K | world.edit |

## Hendelsene

Feltene i hver hendelse står i tabellen «Hendelser» i [[docs/Moddutvikling|Moddutvikling]]. «Før»-hendelsene (`before_...`) kan stoppe eller endre det som skjer og trenger `events.cancel`.

`world_started`, `world_stopping`, `block_changed`, `region_moved`, `dig_done`, `dig_failed`, `subgrid_assembled`, `subgrid_disassembled`, `subgrid_arrived`, `subgrid_stopped`, `subgrid_path_node`, `subgrid_path_end`, `subgrid_path_stop`, `subgrid_drive_arrived`, `subgrid_drive_replanned`, `subgrid_drive_stuck`, `route_arrived`, `route_unloaded`, `route_loaded`, `route_departed`, `route_stuck`, `route_done`, `subgrid_path_blocked`, `subgrid_coupled`, `subgrid_decoupled`, `subgrid_coupling_stretched`, `subgrid_rotor_arrived`, `subgrid_rotor_blocked`, `subgrid_joint_limit`, `subgrid_collided`, `vehicle_hit`, `block_entered`, `block_left`, `ent_path_node`, `ent_path_end`, `ent_path_blocked`, `subgrid_boarded`, `subgrid_left`, `grid_shore_connected`, `grid_shore_disconnected`, `player_joined`, `player_left`, `ui_action`, `ui_move`, `ui_changed`, `ui_closed`, `settings_changed`, `dimension_created`, `dimension_removed`, `subgrid_flooding`, `subgrid_teleported`, `player_changed_world`, `before_world_change`, `weather_changed`, `weather_warning`, `day_changed`, `season_changed`, `screen_action`, `fx_pressed`, `key_pressed`, `command`, `timer`, `area_entered`, `area_left`, `projectile_hit`, `projectile_expired`, `seat_entered`, `seat_left`, `seat_input`, `tick`, `block_update`, `updates_stretched`, `chunk_holds_cut`, `data_migrate`, `mob_spawned`, `mob_away`, `mob_hurt`, `mob_killed`, `mob_removed`, `mob_arrived`, `mob_stuck`, `mob_attack_ended`, `mob_saw`, `mob_lost_sight`, `mob_heard`, `mob_equipped`, `mob_unequipped`, `mob_used`, `mob_fed`, `mob_harvested`, `mob_bred`, `mob_hatched`, `mob_grown`, `mob_tamed`, `mob_think`, `item_used`, `item_use_start`, `item_use_end`, `block_hit`, `block_used`, `item_eaten`, `item_picked_up`, `item_crafted`, `item_broke`, `equipment_changed`, `npc_arrived`, `npc_stuck`, `npc_waiting`, `npc_needs_material`, `npc_step_failed`, `npc_build_started`, `npc_build_done`, `npc_placed`, `npc_died`, `npc_used`, `player_died`, `player_respawned`, `sleep_started`, `night_skipped`, `before_block_change`, `before_mob_damage`, `before_item_use`, `before_container_open`, `before_door_toggle`, `before_harvest`, `before_station_open`, `before_block_state_change`, `before_machine_remove`, `multiblock_formed`, `multiblock_broken`, `multiblock_resized`, `signal_changed`, `signal_message`, `wireless_changed`, `wireless_message`, `ent_spawned`, `ent_removed`, `ent_arrived`, `ent_stuck`, `ent_waiting`, `ent_equipped`, `ent_unequipped`, `ent_tamed`, `ent_untamed`, `ent_placed`, `ent_build_started`, `ent_respawned`, `npc_respawned`, `ent_died`, `ent_used`, `room_formed`, `room_opened`, `room_sealed`, `room_changed`, `room_broken`, `rooms_scanned`, `atmosphere_breach`, `atmosphere_lost`, `atmosphere_crossed`, `machine_started`, `pollution_sources`, `machine_done`, `machine_state_changed`, `machine_drive_changed`, `before_multiblock_form`, `before_player_damage`, `before_player_eat`, `before_player_death`, `effect_applied`, `effect_expired`, `grid_delivered`, `transfer_done`, `transfer_failed`, `grid_overpressure`, `grid_split`, `grid_merged`, `grid_overloaded`, `grid_overload_ended`, `grid_link_removed`, `grid_edge_overloaded`, `grid_edge_overload_ended`, `grid_voltage_conflict`, `grid_voltage_conflict_ended`, `grid_voltage_mismatch`, `grid_voltage_mismatch_ended`, `grid_overvoltage`, `grid_overvoltage_ended`, `grid_leak_started`, `fluid_phase_changed`, `order_done`, `order_failed`, `plc_error`, `grid_player_moved`, `relation_changed`, `entity_gone`, `entity_appeared`, `entity_left`, `skill_level_changed`, `unlocked`, `age_reached`, `unlock_removed`, `balance_changed`, `contract_offered`, `contract_accepted`, `container_changed`, `loot_chest_opened`, `before_curve_place`, `curve_placed`, `curve_broken`, `deposit_depleted`, `contract_done`, `contract_failed`, `before_trade`, `trade_done`, `cheat_suspected`, `before_anticheat_kick`, `trade_failed`, `need_low`, `life_stage_changed`, `life_ended`, `life_bred`, `goal_changed`, `job_posted`, `job_claimed`, `job_released`, `job_done`, `job_cancelled`, `job_arrived`, `need_ok`, `map_marker_changed`, `area_changed`, `area_denied`, `before_explosion`, `explosion`, `component_changed`

## Egenskapene

Det en addon kan kreve i `mod.json` (`capabilities`) for å vite at spillet har det.

`components`, `component_state`, `npcs`, `worldgen`, `disable`, `cancelable_events`, `chunk_holds`, `resource_grid`, `addon_data`, `action_events`, `client_block_state`, `permissions`, `server_mob_events`, `held_mobs`, `grid_storage`, `grid_ports`, `multiblocks`, `signals`, `machines`, `production_planning`, `optional_depends`, `extensions`, `grid_transport`, `grid_priority`, `grid_chunks`, `damage_effects`, `item_state`, `block_fields`, `effect_persistence`, `server_player_damage`, `navigation_modes`, `transfer_routes`, `transport_persistence`, `grid_containers`, `grid_player_access`, `plc`, `transport_orders`, `entities`, `relations`, `entity_effect_targets`, `skills`, `economy`, `contracts`, `map_markers`, `entity_lifecycle`, `player_vitals`, `needs`, `entity_memory`, `frames`, `moving_structures`, `dimensions`, `subgrids`, `addon_settings`, `hud`, `ui_windows`, `areas`, `fx`, `fluids`, `digging`, `safe_dismantle`, `ui_map`, `addon_keys`, `universal_machines`, `worldgen_caves`, `environment`, `worldgen_vaults`, `drive_train`, `entity_life`, `entity_goals`, `worldgen_road_decor`, `world_rules`, `filter_tags`, `stack_state`, `ui_lists`, `fx_models`, `machine_manual`, `build_aid`, `block_use`, `crafting_grid`, `update_profiles`, `entity_worlds`, `trade`, `contract_world`, `recipe_unlocks`, `update_intervals`, `server_inventory`, `update_machines`, `persistent_holds`, `recipe_book`, `timers`, `world_scan`, `raycast`, `area_presence`, `projectiles`, `hitzones`, `seats`, `update_grid`, `update_budget`, `update_signals`, `screens`, `loot_tables`, `deposits`, `wireless`, `ui_slots`, `fluid_heat`, `entity_kinds`, `rooms`, `entity_gear`, `ui_slot_state`, `containers`, `ground_items`, `navigation_service`, `map_fog`, `map_layers`, `map_follow`, `room_persistence`, `room_neighbors`, `job_queue`, `goal_actions`, `dimension_life`, `dimension_sky`, `job_dependencies`, `job_stores`, `room_tools`, `room_wall_events`, `room_frame_links`, `trade_stack_data`, `subgrid_ease`, `mob_models`, `atmosphere`, `atmosphere_flows`, `ui_machine_slots`, `formed_models`, `subgrid_tilt`, `physics_env`, `subgrid_body`, `mob_scale`, `mob_data`, `mob_use`, `mob_follow`, `item_orders`, `empty_tags`, `subgrid_paths`, `cave_lakes`, `cave_decor`, `cave_structures`, `biome_priority`, `npc_use`, `ent_use`, `inventory_slots`, `carry_weight`, `subgrid_couple`, `player_life`, `player_movement`, `machine_facing`, `machine_states`, `public_commands`, `structure_find`, `hud_rich`, `ui_graph`, `ui_quick_move`, `ui_side_windows`, `fx_screens`, `dimension_clock`, `world_border`, `dimension_sky_look`, `created_dimensions`, `dimension_travel`, `dimension_containers`, `dimension_retrogen`, `mob_attack`, `mob_act`, `mob_senses`, `mob_gear`, `moon_phases`, `world_light`, `radiation`, `music`, `depends_versions`, `player_settings`, `addon_time`, `kept_timers`, `routes`, `route_timetables`, `subgrid_stop_at`, `shared_fluids`, `standard_resources`, `multiblock_frames`, `fuel_drive`, `shield_items`, `recipe_yield`, `subgrid_drive`, `route_drive`, `entity_push`, `raycast_entities`, `melee_zones`, `mob_look`, `ent_build`, `ent_respawn`, `mob_cover`, `mob_flank`, `sound_muffle`, `sound_pitch`, `grid_events`, `wireless_worlds`, `fluid_viscosity`, `pipe_leaks`, `modify_block`, `modify_mob`, `content_lists`, `mod_priority`, `mob_tags`, `fluid_tags`, `area_mobs`, `ui_text_lines`, `ui_canvas`, `recipe_quality`, `recipe_chance`, `world_rules_per_world`, `rules_set`, `world_fluids`, `world_areas`, `player_animations`, `item_models`, `worn_models`, `mob_clips`, `vehicle_collision`, `ground_tilt`, `subgrid_aboard`, `hanging_load`, `shore_power`, `modify_block_variants`, `screen_values`, `vehicle_hit_entities`, `contact_torque`, `nav_aboard`, `nav_float`, `wireless_walls`, `container_events`, `player_hitzones`, `world_mob_rules`, `subgrid_rotors`, `joint_limits`, `tank_fill_view`, `screen_nav`, `screen_vars`, `rotor_drive`, `rotor_reaction`, `rotor_load`, `curves`, `curve_collision`, `curve_attach`, `curve_tool`, `curve_sway`, `curve_ride`, `player_clips`, `structure_extras`, `machine_screen`, `ui_inventory_all`, `structure_requires`, `mob_life`, `mob_empty_look`, `machine_capacity`, `frame_open_top`, `ui_canvas_tip`, `ui_close_key`, `mob_life_api`, `multiblock_hatches`, `fluid_items`, `mob_flee`, `mob_alarm`, `mob_pack_hunt`, `mob_tame`, `machine_fluid_tanks`, `bucket_pickup`, `grid_conveyors`, `shared_resources`, `block_conveyor`, `grid_node_ports`, `grid_node_power`, `grid_links`, `grid_edge_limits`, `curve_event_blocks`, `attach_points`, `grid_node_types`, `grid_variant_swap`, `curve_groups`, `fluid_levels_15`, `infinite_fluids`, `fluid_currents`, `grid_item_state`, `belt_cargo_item`, `pipe_view`, `grid_values`, `grid_converters`, `grid_voltage_events`, `grid_shaft`, `item_hold`, `screen_images`, `block_contact`, `ent_follow`, `face_wires`, `worldgen_stamps`, `worldgen_sites`, `worldgen_site_hooks`, `worldgen_map_roads`, `worldgen_bridges`, `signal_gates`, `signal_bundles`, `block_turn_up_down`, `turned_boxes`, `wire_lit`, `worldgen_tunnels`, `cave_looks`, `worldgen_places`, `worldgen_rocks`, `worldgen_landscape`, `path_keep_facing`, `vehicle_blocks`, `vehicle_fx`, `dry_rooms`, `vehicle_shapes`, `hull_flooding`, `atmosphere_heat_capacity`, `before_eat`, `block_bare_texture`, `block_gloss`, `block_hit`, `block_light_color`, `block_light_range`, `block_radiation`, `bus`, `bus_hatch`, `catalog_drops`, `climate_at_many`, `climate_felt`, `climate_precipitation`, `climate_wind`, `clothing`, `coast_stamps`, `connected_hull`, `crops`, `curve_tool_sneak_use`, `effective_temperature`, `explosions`, `extend_waits`, `fence_gates`, `formed_clip_states`, `frame_plan`, `fx_screen_shapes`, `grid_capacity`, `grid_drawers`, `grid_members`, `grid_members_machines`, `grid_network_fill`, `held_light`, `hud_panel`, `io_catalog`, `io_chests`, `io_converters`, `io_fill`, `item_weight`, `job_build_fetch`, `job_carry`, `job_dig`, `job_machine_stores`, `key_item_context`, `machine_buffers_256`, `machine_generates`, `machine_tag_fuel`, `map_terrain`, `menu_keys`, `mob_labels`, `mob_say`, `mob_sneak_food`, `modify_block_heat`, `multiblock_fill`, `multiblock_tags`, `multiblock_variants`, `nav_prefer`, `nav_request`, `night_vision`, `node_sound`, `notify`, `npc_build_options`, `npc_doors`, `npc_pace`, `npc_yaw`, `offhand`, `offhand_items`, `player_effect_modifiers`, `pollution`, `pollution_kinds`, `pollution_look`, `recipe_locks`, `recipe_plan`, `road_tag`, `screen_items`, `signal_faces`, `spawn_light`, `spawn_safe_zones`, `spawn_underground`, `stamp_biome_map`, `stamp_biomes`, `steady_push`, `storage_chests`, `structure_water_depth`, `tech_tree`, `translated_args`, `transport_travel`, `ui_catalog`, `ui_dock`, `ui_dock_fit`, `ui_fill_recipe`, `ui_list_grid`, `ui_nodes`, `ui_recipe`, `ui_recipe_free`, `update_turned`, `vehicle_clearance`, `water_current`, `weather_types`, `weather_warning`, `wind_effects`, `wireless_bus`, `world_markers`, `worldgen_landforms`, `worldgen_seabed`

## Tillatelsene

Se [[docs/Tillatelser|Tillatelser]].

`world.edit`, `world.explode`, `players.move`, `players.affect`, `players.items`, `mobs.control`, `weather.control`, `chunks.hold`, `entities.edit`, `economy.edit`, `data.store`, `dimensions.manage`, `events.cancel`
