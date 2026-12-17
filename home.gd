extends RefCounted

const HTML := """<!doctype html><meta charset='utf-8'>
<meta name='viewport' content='width=device-width,initial-scale=1'>
<style>
body{margin:0;height:100vh;background:#111;color:#fff;font:bold 24px sans-serif}
div{display:flex;height:100%;align-items:center;justify-content:center;gap:20px}
a{width:150px;height:110px;border-radius:18px;display:flex;align-items:center;justify-content:center;color:#fff;text-decoration:none}
#b{display:none}
</style>
<div id='a'>
<a style='background:#b3261e' href='https://m.youtube.com'>YouTube</a>
<a style='background:#2457a6' href='https://www.google.com'>Google</a>
<a style='background:#2e7d32' href='#' onclick="a.style.display='none';b.style.display='flex';return false">Chrome</a>
</div>
<div id='b'>
<a style='background:#444' href='https://id.m.wikipedia.org'>Wikipedia</a>
<a style='background:#444' href='https://github.com'>GitHub</a>
<a style='background:#444' href='https://docs.godotengine.org'>Godot Docs</a>
<a style='background:#222' href='#' onclick="b.style.display='none';a.style.display='flex';return false">Kembali</a>
</div>"""
