#!/usr/bin/env python3
"""Builds the generated BetterDiscord plugins.

config/betterdiscord/src/KotobaFurigana.src.js + kuromoji (vendored for the spicetify letras app) +
letras/romaji.js → config/betterdiscord/plugins/KotobaFurigana.plugin.js

kuromoji's browser loader fetches the dictionary with XHR; it is patched to read it from disk
through __kfLoad() (~/.local/share/kotoba/kuromoji, fetched once by the plugin if missing).
"""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
BD = ROOT / "config" / "betterdiscord"
LETRAS = ROOT / "config" / "spicetify" / "CustomApps" / "letras"


def kuromoji():
    src = (LETRAS / "vendor-kuromoji.js").read_text()
    old = '''BrowserDictionaryLoader.prototype.loadArrayBuffer = function (url, callback) {
    var xhr = new XMLHttpRequest();'''
    new = '''BrowserDictionaryLoader.prototype.loadArrayBuffer = function (url, callback) {
    if (typeof __kfLoad === "function") {
        try {
            var kfgz = new zlib.Zlib.Gunzip(__kfLoad(url));
            var kfta = kfgz.decompress();
            setTimeout(function () { callback(null, kfta.buffer); }, 0);
        } catch (kfe) {
            setTimeout(function () { callback(kfe, null); }, 0);
        }
        return;
    }
    var xhr = new XMLHttpRequest();'''
    assert src.count(old) == 1, "kuromoji loader changed"
    return src.replace(old, new)


def romaji():
    src = (LETRAS / "romaji.js").read_text()
    old = '})(typeof window !== "undefined" ? window : globalThis);'
    assert src.count(old) == 1, "romaji.js wrapper changed"
    return src.replace(old, "})(__kf_root);")


def main():
    src = (BD / "src" / "KotobaFurigana.src.js").read_text()
    for mark, body in (("/*@@KUROMOJI@@*/", kuromoji()), ("/*@@ROMAJI@@*/", romaji())):
        assert src.count(mark) == 1
        src = src.replace(mark, body)
    out = BD / "plugins" / "KotobaFurigana.plugin.js"
    out.write_text(src)
    print(out, f"{len(src) // 1024} KB")


if __name__ == "__main__":
    main()
