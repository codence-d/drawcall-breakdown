import struct, sys, collections
f = open(sys.argv[1], "rb")
magic, version, major, minor, patch, flags, base = struct.unpack("<4s5IQ", f.read(32))
assert magic == b"GDPC" and not flags & 1, "not a plain .pck file"
f.seek(struct.unpack("<Q", f.read(8))[0] if version > 2 else 96)
sizes = collections.Counter()
for _ in range(struct.unpack("<I", f.read(4))[0]):
    name = f.read(struct.unpack("<I", f.read(4))[0]).rstrip(b"\0").decode()
    offset, size = struct.unpack("<QQ", f.read(16))
    f.read(20)
    parts = name.split(".")
    kind = ".".join(parts[-2:]) if parts[-2:][0] in ("s3tc", "bptc", "etc2", "astc") else parts[-1]
    sizes[kind] += size
for kind, size in sizes.most_common(10):
    print(f"{size / 1e6:8.2f} MB  {kind}")
