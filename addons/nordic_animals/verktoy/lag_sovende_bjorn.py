"""Lager src/models/sleeping_bear.glb (bjørnen i hi) av basens bear.glb: kroppen ned, beina framover, hodet ned, og bare
et rolig pust som «Idle». Bruk: python3 verktoy/lag_sovende_bjorn.py <TerraNovix>/game/mods/base/models/bear.glb"""
import json, math, pathlib, struct, sys

data = pathlib.Path(sys.argv[1]).read_bytes()
n = struct.unpack("<I", data[12:16])[0]
gltf = json.loads(data[20:20 + n])
binary = bytearray(data[28 + n:])
nodes = {node["name"]: (i, node) for i, node in enumerate(gltf["nodes"])}


def turn_x(name, degrees):
    half = math.radians(degrees) / 2
    nodes[name][1]["rotation"] = [math.sin(half), 0, 0, math.cos(half)]


nodes["Body"][1]["translation"] = [0, 0.34, 0]
for leg in ("Front_Left", "Front_Right", "Hind_Left", "Hind_Right"):
    nodes[leg][1]["translation"][1] = -0.2  # beina ligger flatt langs bakken
    turn_x(leg, 90)
nodes["head"][1]["translation"] = [0, 0.1, -0.62]
turn_x("head", -8)


def accessor(values, kind, **extra):
    flat = [x for v in values for x in (v if isinstance(v, list) else [v])]
    raw = struct.pack("<%df" % len(flat), *flat)
    gltf["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(raw)})
    binary.extend(raw)
    gltf["accessors"].append({"bufferView": len(gltf["bufferViews"]) - 1, "componentType": 5126, "count": len(values), "type": kind, **extra})
    return len(gltf["accessors"]) - 1


times = accessor([0.0, 2.0, 4.0], "SCALAR", min=[0.0], max=[4.0])
breath = accessor([[1, 1, 1], [1.015, 1.04, 1], [1, 1, 1]], "VEC3")
gltf["animations"] = [{"name": "Idle", "samplers": [{"input": times, "output": breath, "interpolation": "LINEAR"}],
                       "channels": [{"sampler": 0, "target": {"node": nodes["Body"][0], "path": "scale"}}]}]
gltf["buffers"] = [{"byteLength": len(binary)}]
head = json.dumps(gltf, separators=(",", ":")).encode()
head += b" " * (-len(head) % 4)
binary += b"\0" * (-len(binary) % 4)
out = struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(binary)) + struct.pack("<II", len(head), 0x4E4F534A) + head
out += struct.pack("<II", len(binary), 0x004E4942) + binary
(pathlib.Path(__file__).resolve().parent.parent / "src/models/sleeping_bear.glb").write_bytes(out)
