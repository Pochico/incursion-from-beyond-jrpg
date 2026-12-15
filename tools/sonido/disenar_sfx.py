#!/usr/bin/env python3
"""Diseña los efectos de sonido del juego y los deja en assets/sfx/<id>.ogg.

Golpes, disparos, cortes, el móvil… se construyen por capas (transitorio, cuerpo,
golpe grave, sala) con numpy y scipy; algunos llevan además una capa de los packs
CC0 de Kenney (puertas, pasos, láser, interfaz…), que hay que descargar aparte
de www.kenney.nl (Impact Sounds, Interface Sounds, RPG Audio, Sci-Fi Sounds y
Digital Audio) y descomprimir en una carpeta, cada uno en `x_<pack>/`.

Uso:
    python3 tools/sonido/disenar_sfx.py --kenney /ruta/packs [--solo golpe,disparo]

Cada sonido es una función de este archivo; para cambiar uno, se toca su función
y se vuelve a ejecutar. Necesita numpy, scipy y ffmpeg (con libvorbis).
"""
import argparse
import os
import subprocess

import numpy as np
from scipy import signal

SR = 44100
SALIDA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sfx")
KENNEY = ""

# Volumen final (pico) de cada sonido; el resto, NIVEL.
NIVEL = 0.8
NIVELES = {
	"ui_mover": 0.3, "ui_aceptar": 0.38, "ui_atras": 0.35, "ui_error": 0.45,
	"movil_mover": 0.3, "movil_aceptar": 0.45, "movil_atras": 0.4, "movil_abrir": 0.55,
	"movil_mensaje": 0.6, "movil_enviar": 0.5, "paso": 0.22, "objeto": 0.5,
	"estado_bueno": 0.5, "estado_malo": 0.55, "fallo": 0.5, "escaner": 0.5,
	"ascensor": 0.6, "explosion": 0.95, "canonazo": 0.92,
}


# --- Piezas ----------------------------------------------------------------------

def tiempo(d):
	return np.arange(int(d * SR)) / SR


class Env:
	"""Envolvente que, al multiplicar, rellena con ceros la señal más corta."""
	__array_ufunc__ = None   # que numpy deje la multiplicación a esta clase

	def __init__(self, a):
		self.a = a

	def __mul__(self, x):
		x = np.asarray(x)
		n = max(len(x), len(self.a))
		return np.pad(x, (0, n - len(x))) * np.pad(self.a, (0, n - len(self.a)))

	__rmul__ = __mul__


def env(d, decay, attack=0.001):
	"""Envolvente: sube en `attack` y cae exponencialmente (constante `decay`)."""
	t = tiempo(d)
	e = np.exp(-np.maximum(t - attack, 0) / decay)
	if attack > 0:
		e = np.where(t < attack, t / attack, e)
	return Env(e)


def barrido(f0, f1, d):
	t = tiempo(d)
	return f0 * (f1 / f0) ** (t / d)


def onda(freq, forma="sin"):
	fase = np.cumsum(freq) / SR
	if forma == "sin":
		return np.sin(2 * np.pi * fase)
	if forma == "saw":
		return 2 * (fase % 1.0) - 1
	if forma == "sq":
		return np.sign(np.sin(2 * np.pi * fase))
	raise ValueError(forma)


def ruido(d, rng):
	return rng.uniform(-1, 1, int(d * SR))


def _sos(kind, f):
	return signal.butter(2, f, btype=kind, fs=SR, output="sos")


def pb(x, f):
	return signal.sosfilt(_sos("lowpass", f), x)


def pa(x, f):
	return signal.sosfilt(_sos("highpass", f), x)


def banda(x, lo, hi):
	return signal.sosfilt(_sos("bandpass", [lo, hi]), x)


def saturar(x, drive=2.0):
	return np.tanh(x * drive) / np.tanh(drive)


def mezcla(*capas):
	"""capas: (señal, segundo de inicio, ganancia)."""
	largo = max(int(a * SR) + len(x) for x, a, g in capas)
	out = np.zeros(largo)
	for x, a, g in capas:
		i = int(a * SR)
		out[i:i + len(x)] += x * g
	return out


def sala(x, rt60=0.6, tam=1.0, humedo=0.25, oscuro=5000):
	"""Reverberación de Schroeder: 4 peines en paralelo y 2 pasatodo."""
	cola = int(rt60 * SR)
	seco = np.concatenate([x, np.zeros(cola)])
	acum = np.zeros_like(seco)
	for ms in (29.7, 37.1, 41.1, 43.7):
		D = int(ms * tam * SR / 1000)
		g = 10 ** (-3 * D / (rt60 * SR))
		b = np.zeros(D + 1)
		b[D] = 1
		a = np.zeros(D + 1)
		a[0] = 1
		a[D] = -g
		acum += signal.lfilter(b, a, seco)
	for ms, g in ((5.0, 0.7), (1.7, 0.7)):
		D = int(ms * SR / 1000)
		b = np.zeros(D + 1)
		b[0] = -g
		b[D] = 1
		a = np.zeros(D + 1)
		a[0] = 1
		a[D] = -g
		acum = signal.lfilter(b, a, acum)
	acum = pb(acum, oscuro)
	acum /= max(np.abs(acum).max(), 1e-9)
	return seco + humedo * acum * np.abs(x).max()


def eco(x, retardo=0.12, fb=0.35, veces=4):
	capas = [(x, 0, 1.0)]
	for i in range(1, veces + 1):
		capas.append((pb(x, 6000 - 900 * i), retardo * i, fb ** i))
	return mezcla(*capas)


def kenney(ruta, dur=None, fundido=0.05):
	"""Un sonido de los packs de Kenney, mono, sin el silencio del principio."""
	crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(KENNEY, ruta), "-ac", "1",
			"-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
	x = np.frombuffer(crudo, dtype=np.float32).astype(np.float64)
	on = np.nonzero(np.abs(x) > 0.01 * np.abs(x).max())[0]
	x = x[max(on[0] - 30, 0):]
	if dur and len(x) > dur * SR:
		x = x[:int(dur * SR)]
		n = int(fundido * SR)
		x[-n:] *= np.linspace(1, 0, n) ** 2
	return x


# --- Cristal (móvil, terminales) --------------------------------------------------

def cristal(f, d=1.0, caida=0.45, brillo=2.2):
	"""Campana de cristal por FM (portadora f, moduladora 3,5 f) con un parcial alto."""
	t = tiempo(d)
	indice = brillo * np.exp(-t / 0.12) + 0.25
	x = np.sin(2 * np.pi * f * t + indice * np.sin(2 * np.pi * f * 3.5 * t))
	x += 0.25 * np.sin(2 * np.pi * 2.01 * f * t) * np.exp(-t / (caida * 0.4))
	return x * env(d, caida, 0.002)


def destellos(d, n, fmin, fmax, rng, vol=1.0):
	capas = []
	for _ in range(n):
		f = rng.uniform(fmin, fmax)
		capas.append((cristal(f, 0.3, 0.06, 1.0), rng.uniform(0, d), vol * rng.uniform(0.4, 1.0)))
	return mezcla(*capas)


def deslizar(f0, f1, d, vol=1.0):
	x = onda(barrido(f0, f1, d)) * env(d, d * 0.5, d * 0.3)
	return x * vol


# --- Sonidos -----------------------------------------------------------------------

def golpe(v):
	"""Puñetazo, patada, tablazo: chasquido seco, cuerpo y golpe grave."""
	rng = np.random.default_rng(10 + v)
	p = (1.0, 0.88, 1.12)[v]
	grave = onda(barrido(150 * p, 48 * p, 0.14)) * env(0.16, 0.05, 0.0015)
	cuerpo = pb(ruido(0.12, rng), 1100) * env(0.12, 0.028)
	chasquido = banda(ruido(0.03, rng), 1800, 7000) * env(0.03, 0.005, 0.0003)
	x = mezcla((grave, 0, 1.0), (cuerpo, 0, 0.8), (chasquido, 0, 0.6))
	return sala(saturar(x, 2.5), 0.35, 0.6, 0.1)


def golpe_metal(v):
	"""Golpe contra metal o con algo de metal: golpe y chapa que resuena."""
	rng = np.random.default_rng(20 + v)
	f0 = (430, 380, 495)[v]
	anillo = sum(a * np.sin(2 * np.pi * f0 * r * tiempo(0.5)) * env(0.5, dec)
			for r, a, dec in ((1, 1.0, 0.3), (2.76, 0.6, 0.2), (5.4, 0.35, 0.12), (8.93, 0.2, 0.07)))
	clang = banda(ruido(0.05, rng), 3000, 9000) * env(0.05, 0.012)
	x = mezcla((golpe(v), 0, 0.9), (anillo, 0.002, 0.35), (clang, 0, 0.5))
	return sala(x, 0.6, 0.8, 0.16)


def corte(v):
	"""Zarpazo o cuchillada: silbido que sube y chasquido al dar."""
	rng = np.random.default_rng(30 + v)
	d = 0.15
	n = ruido(d, rng)
	cruz = np.linspace(0, 1, len(n))
	silbido = (banda(n, 700, 1600) * (1 - cruz) + banda(n, 2500, 8000) * cruz) * env(d, 0.05, 0.09)
	chasquido = banda(ruido(0.03, rng), 2500, 9000) * env(0.03, 0.006, 0.0003)
	grave = onda(barrido(220, 90, 0.07)) * env(0.08, 0.025)
	x = mezcla((silbido, 0, 0.9), (chasquido, d - 0.02, 0.8), (grave, d - 0.02, 0.5))
	return sala(x, 0.3, 0.6, 0.1)


def mordisco(v):
	"""Dentellada: dos crujidos con un golpe corto cada uno."""
	rng = np.random.default_rng(40 + v)

	def crujido():
		granos = [(banda(ruido(0.004, rng), 1500, 6000) * env(0.004, 0.0012), rng.uniform(0, 0.035), rng.uniform(0.5, 1))
				for _ in range(8)]
		grave = onda(barrido(240, 80, 0.06)) * env(0.07, 0.022)
		return mezcla((grave, 0, 0.8), *granos)
	x = mezcla((crujido(), 0, 1.0), (crujido(), 0.075 + 0.01 * v, 0.85))
	return sala(saturar(x, 2), 0.25, 0.5, 0.08)


def disparo(v):
	"""Tiro: clic, estallido brillante, cuerpo oscuro, golpe grave y la sala."""
	rng = np.random.default_rng(50 + v)
	p = (1.0, 0.92, 1.08)[v]
	clic = pa(ruido(0.004, rng), 3000) * env(0.004, 0.0007, 0.0001)
	brillo = pb(ruido(0.25, rng), 9000) * env(0.25, 0.016, 0.0004)
	oscuro = pb(ruido(0.4, rng), 1600 * p) * env(0.4, 0.06, 0.001)
	grave = onda(barrido(115 * p, 42 * p, 0.15)) * env(0.2, 0.05, 0.001)
	x = mezcla((clic, 0, 0.6), (brillo, 0, 0.9), (oscuro, 0, 0.8), (grave, 0, 1.0))
	return sala(saturar(x, 3.0), 0.9, 1.1, 0.22, 4000)


def canonazo(v):
	"""Cañonazo u obús: un disparo enorme con retumbe."""
	rng = np.random.default_rng(60 + v)
	grave = onda(barrido(75, 28, 0.45)) * env(0.5, 0.15, 0.002)
	brillo = pb(ruido(0.3, rng), 7000) * env(0.3, 0.03, 0.0005)
	oscuro = pb(ruido(0.8, rng), 900) * env(0.8, 0.18, 0.002)
	retumbe = pb(ruido(1.2, rng), 180) * env(1.2, 0.35, 0.05)
	x = mezcla((grave, 0, 1.0), (brillo, 0, 0.7), (oscuro, 0, 0.9), (retumbe, 0, 0.8))
	return sala(saturar(x, 3.0), 1.6, 1.3, 0.28, 3000)


def explosion(v):
	rng = np.random.default_rng(70 + v)
	x = canonazo(v + 5)
	estallido = pb(ruido(1.0, rng), 3500) * env(1.0, 0.25, 0.004)
	escombros = mezcla(*[(banda(ruido(0.01, rng), 2000, 7000) * env(0.01, 0.003), rng.uniform(0.08, 0.7), rng.uniform(0.1, 0.35))
			for _ in range(25)])
	return mezcla((x, 0, 1.0), (estallido, 0, 0.7), (escombros, 0, 1.0))


def laser(v):
	"""Rayo o láser: el láser grande de Kenney con un chasquido de arranque."""
	rng = np.random.default_rng(80 + v)
	k = kenney("x_sci-fi-sounds/Audio/laserLarge_00%d.ogg" % v, 0.5, 0.15)
	zumbido = onda(barrido(1800, 380, 0.18), "saw") * env(0.2, 0.08, 0.003)
	chasquido = pa(ruido(0.01, rng), 4000) * env(0.01, 0.002)
	return sala(mezcla((k, 0, 1.0), (pb(zumbido, 5000), 0, 0.25), (chasquido, 0, 0.5)), 0.6, 0.9, 0.15)


def descarga(v):
	"""Descarga eléctrica (EMP): chispazos y zumbido de 110 Hz."""
	rng = np.random.default_rng(90 + v)
	d = 0.5
	impulsos = (rng.random(int(d * SR)) < 0.006) * rng.uniform(-1, 1, int(d * SR))
	chispas = banda(impulsos, 1500, 9000) * 6
	f = 110 * (1 + 0.03 * rng.standard_normal(int(d * SR)).cumsum() / 300)
	zumbido = banda(onda(f, "saw"), 200, 3500) * (rng.random(int(d * SR) // 400 + 1).repeat(400)[:int(d * SR)] > 0.35)
	zap = onda(barrido(3200, 500, 0.09)) * env(0.1, 0.04)
	x = mezcla((chispas * env(d, 0.18), 0, 0.9), (zumbido * env(d, 0.2, 0.01), 0, 0.5), (zap, 0, 0.5))
	return sala(saturar(x, 2.0), 0.4, 0.6, 0.12)


def glitch(v):
	"""Ataque digital: trozos de tono cortados y triturados, y un chasquido."""
	rng = np.random.default_rng(100 + v)
	trozos = []
	t = 0.0
	while t < 0.32:
		dur = rng.uniform(0.012, 0.03)
		tono = onda(np.full(int(dur * SR), rng.uniform(220, 2600)), "sq")
		tono = np.repeat(tono[::5], 5)[:len(tono)]
		tono = np.round(tono * 3) / 3
		trozos.append((tono * np.hanning(len(tono)) ** 0.3, t, rng.uniform(0.3, 0.7)))
		t += dur + (rng.uniform(0.0, 0.02) if rng.random() < 0.4 else 0)
	x = mezcla(*trozos)
	x = x * np.exp(-np.arange(len(x)) / SR / 0.14)
	chasquido = banda(ruido(0.03, rng), 2000, 8000) * env(0.03, 0.005)
	grave = onda(barrido(180, 60, 0.08)) * env(0.1, 0.03)
	return sala(mezcla((pb(x, 7000), 0.01, 0.6), (chasquido, 0, 0.7), (grave, 0, 0.7)), 0.3, 0.5, 0.1)


def mental(v):
	"""Ataque psíquico: una presión grave que crece y se suelta en una onda."""
	rng = np.random.default_rng(110 + v)
	d = 0.75
	t = tiempo(d)
	crece = np.minimum(t / 0.28, 1) ** 2 * np.exp(-np.maximum(t - 0.28, 0) / 0.14)
	trem = 1 + 0.35 * np.sin(2 * np.pi * 9 * t)
	presion = (np.sin(2 * np.pi * 62 * t) + 0.6 * np.sin(2 * np.pi * 93.5 * t)) * crece * trem
	f = (220, 196, 247)[v]
	onda_ = sum(np.sin(2 * np.pi * f * r * t + 3 * np.exp(-t / 0.1) * np.sin(2 * np.pi * f * 1.4 * t)) for r in (1, 1.5))
	onda_ = np.concatenate([np.zeros(int(0.27 * SR)), onda_[:len(t) - int(0.27 * SR)]])
	onda_ *= np.concatenate([np.zeros(int(0.27 * SR)), env(d - 0.27, 0.16, 0.004).a])[:len(t)] * trem
	golpe_ = onda(barrido(120, 45, 0.12)) * env(0.15, 0.05)
	x = mezcla((presion, 0, 0.8), (onda_, 0, 0.5), (golpe_, 0.27, 0.7), (pb(ruido(d, rng), 400) * crece, 0, 0.3))
	return sala(x, 1.3, 1.2, 0.35, 3500)


def arcano(v):
	"""Ataque místico: acorde de campanas, destellos y un golpe suave."""
	rng = np.random.default_rng(120 + v)
	base = (523.3, 493.9, 587.3)[v]
	campanas = [(cristal(base * r, 1.2, 0.5, 1.6), 0.03 * i, a) for i, (r, a) in enumerate(((1, 1.0), (1.26, 0.8), (1.5, 0.7), (2, 0.5)))]
	golpe_ = onda(barrido(140, 55, 0.12)) * env(0.15, 0.04)
	x = mezcla(*campanas, (destellos(0.5, 12, 2500, 6000, rng), 0.05, 0.25), (golpe_, 0, 0.8))
	return sala(x, 1.8, 1.3, 0.4, 6000)


def acido(v):
	"""Escupitajo o nube tóxica: chapoteo, siseo y un golpe blando."""
	rng = np.random.default_rng(130 + v)
	k = kenney("x_sci-fi-sounds/Audio/slime_00%d.ogg" % v, 0.4, 0.15)
	siseo = pa(ruido(0.5, rng), 3500) * env(0.5, 0.18, 0.03)
	golpe_ = onda(barrido(160, 60, 0.1)) * env(0.12, 0.035)
	return sala(mezcla((k, 0, 0.9), (siseo, 0.04, 0.35), (golpe_, 0, 0.6)), 0.4, 0.6, 0.12)


# Móvil (cristalino, tecnológico) -----------------------------------------------------

def movil_abrir(v):
	rng = np.random.default_rng(200)
	notas = [(cristal(f, 1.0, 0.5), 0.05 * i, a) for i, (f, a) in enumerate(((659.3, 0.8), (987.8, 0.7), (1318.5, 0.65), (1661.2, 0.55)))]
	x = mezcla(*notas, (deslizar(420, 1300, 0.22, 0.25), 0, 1.0), (destellos(0.35, 8, 2600, 6500, rng), 0.08, 0.15))
	return sala(eco(x, 0.13, 0.3, 3), 1.5, 1.2, 0.35, 7000)


def movil_mensaje(v):
	rng = np.random.default_rng(210)
	x = mezcla((cristal(987.8, 1.2, 0.55), 0, 0.85), (cristal(1318.5, 1.4, 0.6), 0.13, 0.8),
			(destellos(0.3, 6, 3000, 7000, rng), 0.12, 0.15))
	return sala(eco(x, 0.15, 0.3, 3), 1.6, 1.2, 0.35, 7000)


def movil_enviar(v):
	rng = np.random.default_rng(220)
	aire = banda(ruido(0.14, rng), 2500, 9000) * env(0.14, 0.05, 0.08)
	x = mezcla((deslizar(700, 2100, 0.13, 0.5), 0, 1.0), (aire, 0, 0.25), (cristal(1760, 0.6, 0.25), 0.11, 0.7))
	return sala(eco(x, 0.11, 0.25, 2), 1.0, 1.0, 0.3, 7000)


def movil_mover(v):
	return sala(cristal(2637, 0.3, 0.06, 1.2), 0.5, 0.8, 0.2, 7000)


def movil_aceptar(v):
	x = mezcla((cristal(1760, 0.5, 0.18), 0, 0.8), (cristal(2637, 0.6, 0.22), 0.055, 0.7))
	return sala(x, 0.8, 1.0, 0.28, 7000)


def movil_atras(v):
	x = mezcla((cristal(1975.5, 0.5, 0.15), 0, 0.8), (cristal(1318.5, 0.6, 0.2), 0.055, 0.7))
	return sala(x, 0.8, 1.0, 0.28, 7000)


def guardar(v):
	"""Terminal de guardado: acorde cristalino que se abre y destellos que caen."""
	rng = np.random.default_rng(230)
	acorde = [(cristal(f, 1.6, 0.8, 1.4), 0.07 * i, 0.6) for i, f in enumerate((659.3, 987.8, 1318.5, 1975.5))]
	x = mezcla(*acorde, (deslizar(300, 900, 0.5, 0.2), 0, 1.0), (destellos(0.8, 16, 1800, 6000, rng), 0.15, 0.18))
	return sala(x, 2.0, 1.3, 0.4, 7000)


# Lo que viene directamente de Kenney (puertas, pasos, interfaz…) ----------------------

def de_kenney(*capas):
	"""capas: (ruta, ganancia, inicio, duración máxima, fundido)."""
	def hacer(v):
		return mezcla(*[(kenney(r, d, f), a, g) for r, g, a, d, f in capas])
	return hacer


def k(r, g=1.0, a=0.0, d=1.2, f=0.15):
	return (r, g, a, d, f)


IMP, UI, RPG, SF, DG = ("x_impact-sounds/Audio/", "x_interface-sounds/Audio/", "x_rpg-audio/Audio/",
		"x_sci-fi-sounds/Audio/", "x_digital-audio/Audio/")

SONIDOS = {
	# id: (función, variantes)
	"golpe": (golpe, 3), "golpe_metal": (golpe_metal, 3), "corte": (corte, 3), "mordisco": (mordisco, 2),
	"disparo": (disparo, 3), "canonazo": (canonazo, 2), "explosion": (explosion, 2), "laser": (laser, 3),
	"descarga": (descarga, 2), "glitch": (glitch, 3), "mental": (mental, 3), "arcano": (arcano, 3),
	"acido": (acido, 2),
	"movil_abrir": (movil_abrir, 1), "movil_mensaje": (movil_mensaje, 1), "movil_enviar": (movil_enviar, 1),
	"movil_mover": (movil_mover, 1), "movil_aceptar": (movil_aceptar, 1), "movil_atras": (movil_atras, 1),
	"guardar": (guardar, 1),
	"ui_mover": (de_kenney(k(UI + "select_001.ogg")), 1),
	"ui_aceptar": (de_kenney(k(UI + "confirmation_001.ogg")), 1),
	"ui_atras": (de_kenney(k(UI + "back_001.ogg")), 1),
	"ui_error": (de_kenney(k(UI + "error_001.ogg")), 1),
	"curacion": (de_kenney(k(DG + "powerUp1.ogg", 1.0, 0, 0.9, 0.3)), 1),
	"estado_bueno": (de_kenney(k(DG + "phaserUp1.ogg")), 1),
	"estado_malo": (de_kenney(k(DG + "phaserDown1.ogg")), 1),
	"fallo": (lambda v: de_kenney(k(RPG + "cloth%d.ogg" % (v + 1)))(v), 3),
	"defensa": (de_kenney(k(IMP + "impactPlate_heavy_000.ogg")), 1),
	"escaner": (de_kenney(k(SF + "computerNoise_000.ogg", 1.0, 0, 0.5, 0.15)), 1),
	"captura": (de_kenney(k(SF + "forceField_000.ogg", 1.0, 0, 0.9, 0.2)), 1),
	"paso": (lambda v: de_kenney(k(IMP + "footstep_concrete_00%d.ogg" % v))(v), 4),
	"puerta_abrir": (lambda v: de_kenney(k(SF + "doorOpen_00%d.ogg" % v))(v), 2),
	"puerta_cerrada": (de_kenney(k(RPG + "metalLatch.ogg")), 1),
	"palanca": (de_kenney(k(RPG + "metalClick.ogg"), k(IMP + "impactMetal_light_000.ogg", 0.6, 0.05)), 1),
	"ascensor": (de_kenney(k(SF + "spaceEngineLow_000.ogg", 1.0, 0, 1.0, 0.35)), 1),
	"objeto": (lambda v: de_kenney(k(RPG + ("handleSmallLeather.ogg", "handleSmallLeather2.ogg")[v]))(v), 2),
	"pared_secreta": (de_kenney(k(IMP + "impactMining_000.ogg"), k(RPG + "creak1.ogg", 0.8, 0.05, 0.7, 0.2)), 1),
}


def acabar(x, nivel):
	x = pa(x, 28)
	on = np.nonzero(np.abs(x) > 0.002 * np.abs(x).max())[0]
	x = x[:on[-1] + 1]
	n = min(int(0.015 * SR), len(x))
	x[-n:] *= np.linspace(1, 0, n)
	return x * (nivel / np.abs(x).max())


def guardar_ogg(nombre, x):
	subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
			"-c:a", "libvorbis", "-q:a", "5", os.path.join(SALIDA, nombre)],
			input=x.astype(np.float32).tobytes(), check=True)


def main():
	global KENNEY
	ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
	ap.add_argument("--kenney", required=True, help="carpeta con los packs de Kenney descomprimidos (x_<pack>/)")
	ap.add_argument("--solo", default="", help="ids separados por comas (por defecto, todos)")
	args = ap.parse_args()
	KENNEY = args.kenney
	solo = [s for s in args.solo.split(",") if s]
	os.makedirs(SALIDA, exist_ok=True)
	for sid, (fn, variantes) in SONIDOS.items():
		if solo and sid not in solo:
			continue
		for viejo in os.listdir(SALIDA):   # sin variantes de más de una versión anterior
			if viejo.startswith(sid + "_") and viejo[len(sid) + 1:].split(".")[0].isdigit():
				os.remove(os.path.join(SALIDA, viejo))
		for v in range(variantes):
			x = acabar(fn(v), NIVELES.get(sid, NIVEL))
			nombre = sid + ("" if v == 0 else "_%d" % (v + 1)) + ".ogg"
			guardar_ogg(nombre, x)
			print("%-22s %.2f s" % (nombre, len(x) / SR))


if __name__ == "__main__":
	main()
