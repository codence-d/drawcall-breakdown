"""Builds out/drawcall-breakdown-VERSION.zip: only addons/drawcall_breakdown, same bytes every time."""
import pathlib, re, zipfile, hashlib
root = pathlib.Path(__file__).parents[1]; src = root / "addons/drawcall_breakdown"
version = re.search(r'version="(.+?)"', (src / "plugin.cfg").read_text("utf-8"))[1]
assert (src / "LICENSE").read_bytes() == (root / "LICENSE").read_bytes() and (src / "README.md").read_text("utf-8") == re.sub(r"!\[.*?\n\n", "", (root / "README.md").read_text("utf-8")) # only the picture is left out
out = root / f"out/drawcall-breakdown-{version}.zip"; out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(p for p in src.rglob("*") if p.is_file()):
        i = zipfile.ZipInfo(f.relative_to(root).as_posix(), (2026, 12, 31, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.external_attr = 0o644 << 16
        z.writestr(i, f.read_bytes())
print(out.name, out.stat().st_size, hashlib.sha256(out.read_bytes()).hexdigest()); print("\n".join(zipfile.ZipFile(out).namelist()))
