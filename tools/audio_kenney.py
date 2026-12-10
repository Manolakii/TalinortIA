"""Efectos de sonido reales (Kenney, CC0) en lugar de algunos de los sintetizados (2026-12-09).

Toma los .ogg originales de art_src/audio/kenney/ (copiados de los paquetes de Kenney: Impact Sounds,
RPG Audio, Interface Sounds y Sci-fi Sounds) y escribe assets/audio/sfx/<nombre>.wav con el mismo
nombre que usa el juego, así no hay que tocar el código. Cada sonido puede mezclar varias capas
(con retraso y volumen propios). Después se lo deja al volumen promedio que tenía el sintetizado,
para que la mezcla del juego no cambie.

Uso (desde la raíz del proyecto, con ffmpeg instalado):
    python tools/audio_kenney.py
    python tools/audio_kenney.py --copiar <carpeta con los paquetes descomprimidos>

gen_audio.py no pisa los sonidos de esta lista.
"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_src", "audio", "kenney")
OUT = os.path.join(ROOT, "assets", "audio", "sfx")

# nombre en el juego: (capas [(archivo de Kenney, retraso en s, dB)], volumen promedio buscado en dB,
#                      duración máxima en s o None)
# El volumen buscado es el que tenía el sonido sintetizado (medido con ffmpeg volumedetect).
MAP = {
    # Golpes de los jugadores: puñetazos con cuerpo, tres variantes para que no suene igual.
    "hit": ([("impactPunch_medium_000.ogg", 0.0, 0.0)], -13.6, 0.25),
    "hit_2": ([("impactPunch_medium_001.ogg", 0.0, 0.0)], -14.4, 0.25),
    "hit_3": ([("impactPunch_medium_002.ogg", 0.0, 0.0)], -14.8, 0.25),
    "hit_heavy": ([("impactPunch_heavy_000.ogg", 0.0, 0.0)], -13.4, 0.4),
    "hit_heavy_2": ([("impactPunch_heavy_001.ogg", 0.0, 0.0)], -14.0, 0.4),
    # Crítico: golpe pesado con un "clang" metálico arriba, para que se distinga.
    "crit": ([("impactPunch_heavy_002.ogg", 0.0, 0.0), ("impactMetal_light_001.ogg", 0.0, -5.0)], -16.0, 0.45),
    "player_hurt": ([("impactSoft_heavy_000.ogg", 0.0, 0.0), ("impactPunch_medium_003.ogg", 0.0, -4.0)], -16.5, 0.4),
    "enemy_death": ([("impactSoft_heavy_002.ogg", 0.0, 0.0)], -19.0, 0.5),
    "elite_death": ([("lowFrequency_explosion_000.ogg", 0.0, 0.0), ("impactPunch_heavy_004.ogg", 0.0, -2.0)], -15.6, 1.2),
    "explosion": ([("explosionCrunch_000.ogg", 0.0, 0.0), ("lowFrequency_explosion_001.ogg", 0.0, -4.0)], -16.2, 1.0),
    # Objetos del mundo.
    "coin": ([("handleCoins2.ogg", 0.0, 0.0)], -16.4, 0.4),
    "chest": ([("metalLatch.ogg", 0.0, 0.0), ("creak1.ogg", 0.08, -3.0)], -19.0, 0.9),
    "vase": ([("impactPlate_heavy_000.ogg", 0.0, 0.0), ("impactGlass_light_001.ogg", 0.02, -8.0)], -18.7, 0.6),
    "door": ([("doorOpen_1.ogg", 0.0, 0.0)], -15.0, 1.0),
    "dodge": ([("cloth1.ogg", 0.0, 0.0)], -22.0, 0.35),
    # Pipo: bláster y torreta que se arma.
    "blaster": ([("laserSmall_000.ogg", 0.0, 0.0)], -16.7, 0.4),
    "deploy": ([("metalLatch.ogg", 0.0, 0.0), ("metalClick.ogg", 0.12, 0.0)], -19.0, 0.6),
    # Menús.
    "ui_move": ([("click_002.ogg", 0.0, 0.0)], -20.1, 0.15),
    "ui_confirm": ([("confirmation_001.ogg", 0.0, 0.0)], -17.6, 0.6),
    "ui_error": ([("error_004.ogg", 0.0, 0.0)], -16.0, 0.5),
}

PACKS = ["impact-sounds", "rpg-audio", "interface-sounds", "sci-fi-sounds"]


def copy_sources(packs_dir):
    """Copia a art_src/audio/kenney/ solo los .ogg que usa MAP, más la licencia."""
    os.makedirs(SRC, exist_ok=True)
    wanted = {layer[0] for layers, _, _ in MAP.values() for layer in layers}
    found = set()
    for pack in PACKS:
        for folder, _, files in os.walk(os.path.join(packs_dir, pack)):
            for name in files:
                if name in wanted and name not in found:
                    shutil.copy(os.path.join(folder, name), os.path.join(SRC, name))
                    found.add(name)
                elif name == "License.txt":
                    shutil.copy(os.path.join(folder, name), os.path.join(SRC, "License_%s.txt" % pack))
    missing = wanted - found
    if missing:
        sys.exit("faltan: %s" % ", ".join(sorted(missing)))


def mean_volume(path):
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "volumedetect", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    return float(re.search(r"mean_volume: (-?[0-9.]+)", out).group(1))


def build(name, layers, target_db, max_len):
    out = os.path.join(OUT, name + ".wav")
    tmp = os.path.join(OUT, name + ".tmp.wav")
    args = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error"]
    chains = []
    for i, (file, delay, gain) in enumerate(layers):
        args += ["-i", os.path.join(SRC, file)]
        # Sin silencio al principio (respuesta inmediata), mono y con su volumen y retraso.
        chains.append("[%d:a]silenceremove=start_periods=1:start_threshold=-45dB,aformat=channel_layouts=mono,"
                      "volume=%sdB,adelay=%d[l%d]" % (i, gain, int(delay * 1000), i))
    mix = "".join("[l%d]" % i for i in range(len(layers)))
    graph = ";".join(chains) + ";%samix=inputs=%d:normalize=0" % (mix, len(layers))
    if max_len:
        graph += ",atrim=0:%s,afade=t=out:st=%s:d=0.04" % (max_len, max(0.0, max_len - 0.04))
    args += ["-filter_complex", graph, "-ar", "44100", "-c:a", "pcm_s16le", tmp]
    subprocess.run(args, check=True)
    # Mismo volumen promedio que el sintetizado, sin pasarse de -1 dB de pico.
    gain = target_db - mean_volume(tmp)
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", tmp, "-af",
                    "volume=%.2fdB,alimiter=limit=0.89:level=false" % gain, "-c:a", "pcm_s16le", out], check=True)
    os.remove(tmp)
    print("%-12s %5.1f dB" % (name, mean_volume(out)))


def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--copiar":
        copy_sources(sys.argv[2])
    for name, (layers, target, max_len) in MAP.items():
        build(name, layers, target, max_len)
    print("listo:", len(MAP), "efectos de Kenney")


if __name__ == "__main__":
    main()
