/*
 * Orden de la lista de escenas del editor (window.Orden en el navegador,
 * module.exports en Node).
 *
 * Lee del guion del juego (src/data/capitulo1/*.gd y ChapterDB.GUIDED_DAYS) qué
 * escenas salen cada día y si son obligatorias:
 *   - Obligatorias: el despertar de los días con guion (GUIDED_DAYS), las escenas
 *     de sus pasos (STEPS, siguiendo `next`), las mañanas con Mamá (MORNINGS) y
 *     las escenas a las que saltan (`=> otra`).
 *   - Opcionales con día: las escenas de los planes con `day` (PLANS), en el orden
 *     de sus franjas, y las de los personajes cuyas reglas piden ese día
 *     (`flag dia_N`) o un plan de ese día (`flag plan_hecho:bowls`…).
 * Con eso arma las secciones: los días en orden (dentro, lo obligatorio en orden
 * cronológico y luego cada personaje), lo de la historia sin día fijo y cada
 * personaje con sus tipos de escena.
 */
(function (root) {
	"use strict";

	const SLOTS = ["manana", "dia", "tarde", "noche"];
	const SLOT_NAME = { manana: "mañana", dia: "mediodía", tarde: "tarde", noche: "noche" };
	/** Primer día del capítulo (GameState.START_DATE): lunes 7 de septiembre de 2026. */
	const START = { year: 2026, month: 9, day: 7 };
	const WEEKDAYS = ["lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo"];
	const MONTHS = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"];

	// --- Leer los diccionarios de GDScript ------------------------------------------------------

	/** `const NOMBRE := { … }` (o `[ … ]`) de un .gd, como valor de JS. null si no está o no se entiende. */
	function gdConst(src, name) {
		if (!src) return null;
		const m = new RegExp("const " + name + "\\b[^=]*=\\s*([\\[{])").exec(src);
		if (!m) return null;
		const start = m.index + m[0].length - 1;
		const open = src[start], close = open === "{" ? "}" : "]";
		let depth = 0, i = start, inStr = false;
		for (; i < src.length; i++) {
			const ch = src[i];
			if (inStr) {
				if (ch === "\\") i++;
				else if (ch === '"') inStr = false;
			} else if (ch === '"') inStr = true;
			else if (ch === "#") { while (i < src.length && src[i] !== "\n") i++; }
			else if (ch === open) depth++;
			else if (ch === close && --depth === 0) break;
		}
		return gdToJson(src.slice(start, i + 1));
	}

	/** Convierte un literal de GDScript (diccionarios, listas, textos, números, true/false) en valor de JS. */
	function gdToJson(text) {
		let out = "", inStr = false;
		for (let i = 0; i < text.length; i++) {
			const ch = text[i];
			if (inStr) {
				out += ch;
				if (ch === "\\") { out += text[++i]; continue; }
				if (ch === '"') inStr = false;
				continue;
			}
			if (ch === '"') { inStr = true; out += ch; continue; }
			if (ch === "#") { while (i < text.length && text[i] !== "\n") i++; out += "\n"; continue; }
			out += ch;
		}
		out = out
			.replace(/([{,]\s*)(-?\d+)\s*:/g, '$1"$2":')     // claves numéricas: 11: {...}
			.replace(/,(\s*[}\]])/g, "$1")                    // comas finales
			.replace(/\bnull\b/g, "null");
		try { return JSON.parse(out); } catch (e) { return null; }
	}

	/** Datos del capítulo a partir de los fuentes: {guided, steps, plans, mornings}. */
	function chapterFromSources(src) {
		return {
			guided: gdConst(src.chapterDb, "GUIDED_DAYS") || {},
			steps: gdConst(src.steps, "STEPS") || {},
			plans: gdConst(src.plans, "PLANS") || {},
			mornings: gdConst(src.messages, "MORNINGS") || {},
		};
	}

	// --- Cuándo sale cada escena ---------------------------------------------------------------

	const jumpsOf = (body) => [...(body || "").matchAll(/=>\s*([a-z0-9_]+)/gi)].map((m) => m[1]).filter((n) => n !== "END");

	/**
	 * Calendario de escenas: nombre de cue → {day, slot, seq, mandatory, plan, owner}.
	 * `cues` = todas las escenas (para seguir los saltos `=>`).
	 */
	function timeline(chapter, cues) {
		const out = {};
		const byName = {};
		for (const c of cues || []) byName[c.name] = c;
		let seq = 0;
		const put = (cue, info) => {
			if (!cue || out[cue]) return;
			out[cue] = Object.assign({ seq: seq++ }, info);
			// Lo que salta desde aquí va justo detrás, con los mismos datos.
			const c = byName[cue];
			if (c) for (const j of jumpsOf(c.body)) put(j, info);
		};
		const days = new Set([
			...Object.keys(chapter.guided || {}).map(Number),
			...Object.keys(chapter.mornings || {}).map(Number),
		]);
		for (const p of Object.values(chapter.plans || {})) if (p && p.day) days.add(Number(p.day));
		for (const day of [...days].sort((a, b) => a - b)) {
			// 1. Lo obligatorio: despertar con guion, mañana con Mamá y los pasos del guion.
			const g = (chapter.guided || {})[day];
			if (g && g.cue) put(g.cue, { day, slot: "manana", mandatory: true });
			const morning = (chapter.mornings || {})[day];
			if (morning && morning.cue) put(morning.cue, { day, slot: "manana", mandatory: true, owner: morning.npc || "" });
			let stepId = g ? g.step : "", slot = 0, guard = 0;
			while (stepId && guard++ < 50) {
				const st = (chapter.steps || {})[stepId];
				if (!st) break;
				for (const sc of st.scenes || []) put(sc.cue, { day, slot: SLOTS[Math.min(slot, 3)], mandatory: true, owner: sc.npc || "" });
				if (st.advance_time) slot++;
				stepId = st.next || "";
			}
			// 2. Los planes del día, por franjas (y en el orden del archivo dentro de cada una).
			const plans = Object.entries(chapter.plans || {}).filter(([, p]) => p && Number(p.day) === day);
			const slotOf = (p) => Math.min(...(p.slots && p.slots.length ? p.slots : ["manana"]).map((s) => SLOTS.indexOf(s)));
			plans.sort((a, b) => slotOf(a[1]) - slotOf(b[1]));
			for (const [id, p] of plans) {
				const owner = (p.invite && p.invite.from) || ((p.scenes || [])[0] || {}).npc || (p.cast || [])[0] || "";
				for (const sc of p.scenes || []) put(sc.cue, { day, slot: SLOTS[slotOf(p)], mandatory: false, plan: id, owner });
			}
		}
		return out;
	}

	/** Día y franja de un plan (si tiene día). */
	function planWhen(chapter, id) {
		const p = (chapter.plans || {})[id];
		if (!p || !p.day) return null;
		const slots = p.slots && p.slots.length ? p.slots : ["manana"];
		return { day: Number(p.day), slot: slots.slice().sort((a, b) => SLOTS.indexOf(a) - SLOTS.indexOf(b))[0] };
	}

	/**
	 * Día al que va atada una escena de personaje por sus reglas (`flag dia_N` o
	 * `flag <algo>:<plan con día>`), o null. Con varias reglas, el primero.
	 */
	function ruleDay(c, chapter) {
		let best = null;
		for (const r of c.rules || []) {
			for (const k of r.criteria || []) {
				if (k.kind !== "flag" || k.negate) continue;
				let w = null;
				const d = String(k.arg).match(/^dia_(\d+)$/);
				if (d) w = { day: +d[1], slot: "" };
				else {
					const p = String(k.arg).match(/^[a-z_]+:([a-z0-9_]+)$/);
					if (p) w = planWhen(chapter, p[1]);
				}
				if (w && (!best || w.day < best.day)) best = w;
			}
		}
		return best;
	}

	/** Fase más temprana en la que sale (por `fase = X` o `fase >= X`), como índice; -1 si no pide fase. */
	function rulePhase(c, phases) {
		let best = -1;
		for (const r of c.rules || []) {
			for (const k of r.criteria || []) {
				// Las etapas tras encontrar la grieta (Pressure: flag grieta_etapa_N) son de la fase «grieta».
				if (k.kind === "flag" && !k.negate && /^grieta_etapa_\d+$/.test(k.arg) && phases.includes("grieta")) {
					const i = phases.indexOf("grieta");
					if (best < 0 || i < best) best = i;
					continue;
				}
				if (k.kind !== "phase" || k.negate || !(k.op === "=" || k.op === ">=" || k.op === ">")) continue;
				let i = phases.indexOf(k.arg);
				if (i < 0) continue;
				if (k.op === ">") i += 1;
				if (best < 0 || i < best) best = i;
			}
		}
		return best;
	}

	/** Número de etapa (grieta_etapa_N, confianza_N, _1/_2…) para ordenar dentro de lo mismo. */
	function stageNumber(c) {
		for (const r of c.rules || []) for (const k of r.criteria || []) {
			const m = k.kind === "flag" && !k.negate && String(k.arg).match(/_etapa_(\d+)$/);
			if (m) return +m[1];
		}
		const m = c.name.match(/_(\d+)$/);
		return m ? +m[1] : 0;
	}

	// --- Tipos de escena de un personaje ---------------------------------------------------------

	/** Tipos en el orden en que se muestran. */
	const TYPES = ["Clases", "Conocerse", "Charlas", "Confianza", "Planes", "Móvil", "Incursiones y grieta",
		"Ligar y citas", "Pareja, celos y desamor", "Peleas y negativas", "Encuentros y anécdotas"];

	/** Tipo de una escena de personaje (se mira en este orden; gana el primero que encaja). */
	function characterType(c) {
		const n = c.name, m = ((c.rules || [])[0] || {}).moment || "";
		if (m === "clase" || /^clase_/.test(n)) return "Clases";
		if (/_confianza_\d/.test(n)) return "Confianza";
		if (/_presentacion|_amistad$|pide_numero/.test(n) || n === c.file + "_charla") return "Conocerse";
		if (/encuentro|anecdota/.test(n)) return "Encuentros y anécdotas";
		if (m === "movil" || /_movil/.test(n)) return /_movil_plan|_movil_plantado/.test(n) ? "Planes" : "Móvil";
		if (/^(cita|cita_pide|ligar|harto_ligar)$/.test(m) || /_cita|_ligar|tejos|ve_ligar|deja_a_ren/.test(n)) return "Ligar y citas";
		if (m === "deja_a_ren" || m === "despecho_movil" || /pareja|_ex$|_ex_|despecho|celos|rotos|pillado|sospecha|cuernos|_lio|volver|le_contaron|ruptura/.test(n)) return "Pareja, celos y desamor";
		if (/^(luchar|luchar_fin|harto_luchar|harto_hablar|no_quiere)$/.test(m) || /luchar|harto|no_quiere/.test(n)) return "Peleas y negativas";
		if (/^(alarma|tras_incursion)$/.test(m) || /incursion|grieta|reunion|rumores|_post$/.test(n)) return "Incursiones y grieta";
		if (/_plan|quedar|quedada|plantado|invita|trae_|_tras_/.test(n) || (c.rules || []).some((r) => (r.criteria || []).some((k) => k.kind === "flag" && /^(plan_|reproche:|por_proponer:)/.test(k.arg)))) return "Planes";
		return "Charlas";
	}

	/**
	 * Planes sin día fijo: nombre de cue → {phase, minDay, seq} para ordenarlos (por la
	 * fase desde la que salen, luego el día mínimo y el orden del archivo).
	 */
	function undatedPlans(chapter, phases) {
		const out = {};
		let seq = 0;
		for (const p of Object.values(chapter.plans || {})) {
			if (!p || p.day) continue;
			const phase = p.phase ? phases.indexOf(p.phase) : p.before_phase ? Math.max(phases.indexOf(p.before_phase) - 1, 0) : 0;
			const minDay = Number(p.min_day || 0) + Number(p.days_after_phase || 0);
			const note = [p.phase ? "Desde «" + p.phase + "»" : "", p.min_day ? "desde el día " + p.min_day : "",
				p.days_after_phase ? p.days_after_phase + (p.days_after_phase == 1 ? " día" : " días") + " después" : "",
				p.after_plan ? "tras otro plan" : ""].filter(Boolean).join(", ");
			for (const sc of p.scenes || []) if (!out[sc.cue]) out[sc.cue] = { phase, minDay, seq: seq++, note: note.charAt(0).toUpperCase() + note.slice(1) };
		}
		return out;
	}

	/** Sección de una escena de historia sin día fijo (en el orden de STORY_GROUPS). */
	const STORY_GROUPS = ["Planes sin día fijo", "Incursiones y grieta", "Entrenamiento", "Generales", "Mazmorra", "Anécdotas", "Otras"];
	function storyGroup(c, chapter) {
		const planCues = new Set();
		for (const p of Object.values(chapter.plans || {})) if (p && !p.day) for (const sc of p.scenes || []) planCues.add(sc.cue);
		if (planCues.has(c.name)) return "Planes sin día fijo";
		if (c.file === "mazmorra") return "Mazmorra";
		if (c.file === "anecdotas") return "Anécdotas";
		if (/incursion|reunion|temblor|aparece|derrota|grieta|cautivo|captura/.test(c.name) || /grieta|incursiones/.test(c.file)) return "Incursiones y grieta";
		if (/entreno/.test(c.name) || /entreno/.test(c.file)) return "Entrenamiento";
		if (c.file === "mazmorra") return "Mazmorra";
		if (c.file === "anecdotas") return "Anécdotas";
		if (c.file === "general") return "Generales";
		return "Otras";
	}

	// --- Nombres de los días ---------------------------------------------------------------------

	function dayLabel(day) {
		const d = new Date(Date.UTC(START.year, START.month - 1, START.day + day - 1));
		return "Día " + day + " · " + WEEKDAYS[(day - 1) % 7] + " " + d.getUTCDate() + " " + MONTHS[d.getUTCMonth()];
	}

	// --- La lista --------------------------------------------------------------------------------

	/**
	 * Secciones de la lista: [{key, label, items: [{cue, note}], children: [...], who}].
	 *   cues      escenas ya filtradas, en el orden de los archivos
	 *   opts      {chapter, phases, isChar(file), charName(id), view: "" | "story" | <id de personaje>}
	 */
	function buildSections(cues, opts) {
		const chapter = opts.chapter || { guided: {}, steps: {}, plans: {}, mornings: {} };
		const phases = opts.phases || [];
		const isChar = opts.isChar || (() => false);
		const name = opts.charName || ((id) => id);
		const view = opts.view || "";
		const order = new Map(cues.map((c, i) => [c.file + "\u0000" + c.name, i]));
		const pos = (c) => order.get(c.file + "\u0000" + c.name);
		const tl = timeline(chapter, opts.allCues || cues);
		const slotNote = (s) => (s ? SLOT_NAME[s] || s : "");

		// Clave de orden «lógico» dentro de un tipo: lo general primero; luego por fase,
		// día, franja y etapa; y si empatan, el orden del archivo.
		const undated = undatedPlans(chapter, phases);
		const when = (c) => {
			const u = undated[c.name];
			if (u) return { phase: u.phase, day: u.minDay, slot: -1, stage: u.seq };
			const t = tl[c.name];
			const rd = t ? { day: t.day, slot: t.slot } : ruleDay(c, chapter);
			const ph = Math.max(rulePhase(c, phases), 0);   // «fase = rutina» es lo de siempre
			return { phase: ph, day: rd ? rd.day : 0, slot: rd && rd.slot ? SLOTS.indexOf(rd.slot) : -1, stage: stageNumber(c) };
		};
		const byWhen = (a, b) => {
			const x = when(a), y = when(b);
			return x.phase - y.phase || x.day - y.day || x.slot - y.slot || x.stage - y.stage || pos(a) - pos(b);
		};
		const noteOf = (c) => {
			if (undated[c.name]) return undated[c.name].note;
			const w = when(c);
			const parts = [];
			if (w.day) parts.push("Día " + w.day + (w.slot >= 0 ? " · " + SLOT_NAME[SLOTS[w.slot]] : ""));
			else if (w.phase > 0 && phases[w.phase]) parts.push("Desde «" + phases[w.phase] + "»");
			return parts.join(" · ");
		};

		// Por personaje: un bloque por tipo, en el orden de TYPES.
		const characterSections = (list, keyBase) => {
			const byType = new Map();
			for (const c of list) {
				const t = characterType(c);
				if (!byType.has(t)) byType.set(t, []);
				byType.get(t).push(c);
			}
			return TYPES.filter((t) => byType.has(t)).map((t) => ({
				key: keyBase + "|" + t, label: t,
				items: byType.get(t).sort(byWhen).map((c) => ({ cue: c, note: noteOf(c) })),
				children: [],
			}));
		};

		// Escena con día (del calendario o por sus reglas) y si es obligatoria.
		const dated = new Map();   // día → [{c, t}]
		const datedSet = new Set();
		for (const c of cues) {
			const t = tl[c.name];
			let info = t ? Object.assign({}, t) : null;
			if (!info && isChar(c.file)) {
				const rd = ruleDay(c, chapter);
				if (rd) info = { day: rd.day, slot: rd.slot, mandatory: false, owner: c.file, seq: Infinity };
			}
			if (!info) continue;
			if (view === "story" && isChar(c.file)) continue;
			if (!info.owner) info.owner = isChar(c.file) ? c.file : "";
			if (!dated.has(info.day)) dated.set(info.day, []);
			dated.get(info.day).push({ c, t: info });
			datedSet.add(c);
		}

		const sections = [];
		if (view && view !== "story") {
			// Un personaje: sus tipos (las escenas con día van en su tipo, ordenadas por día).
			const list = cues.filter((c) => c.file === view);
			return characterSections(list, "c:" + view);
		}

		// Los días, en orden.
		for (const day of [...dated.keys()].sort((a, b) => a - b)) {
			const entries = dated.get(day);
			const slotIx = (e) => (e.t.slot ? SLOTS.indexOf(e.t.slot) : 9);
			const mand = entries.filter((e) => e.t.mandatory).sort((a, b) => a.t.seq - b.t.seq);
			const opt = entries.filter((e) => !e.t.mandatory);
			const children = [];
			if (mand.length) children.push({
				key: "d:" + day + "|obligatorio", label: "Obligatorio", mandatory: true,
				items: mand.map((e) => ({ cue: e.c, note: slotNote(e.t.slot) })), children: [],
			});
			// Lo opcional, por personaje (por orden de aparición en el día) y dentro, por tipo.
			const owners = new Map();
			for (const e of opt.slice().sort((a, b) => slotIx(a) - slotIx(b) || a.t.seq - b.t.seq || pos(a.c) - pos(b.c))) {
				const who = e.t.owner || "";
				if (!owners.has(who)) owners.set(who, []);
				owners.get(who).push(e);
			}
			for (const [who, list] of owners) {
				const typeOf = (e) => (e.t.plan ? "Planes" : characterType(e.c));
				const rank = (e) => (typeOf(e) === "Planes" ? -1 : TYPES.indexOf(typeOf(e)));   // en un día, el plan va primero
				const items = list.slice().sort((a, b) => rank(a) - rank(b)
						|| slotIx(a) - slotIx(b) || a.t.seq - b.t.seq || pos(a.c) - pos(b.c))
					.map((e) => ({ cue: e.c, note: [typeOf(e), slotNote(e.t.slot)].filter(Boolean).join(" · ") }));
				children.push({ key: "d:" + day + "|p:" + who, label: who ? name(who) : "Sin personaje", who, items, children: [] });
			}
			if (children.length) sections.push({ key: "d:" + day, label: dayLabel(day), items: [], children });
		}

		// La historia sin día fijo.
		const story = cues.filter((c) => !isChar(c.file) && !datedSet.has(c));
		const groups = new Map();
		for (const c of story) {
			const g = storyGroup(c, chapter);
			if (!groups.has(g)) groups.set(g, []);
			groups.get(g).push(c);
		}
		for (const g of STORY_GROUPS) {
			if (!groups.has(g)) continue;
			sections.push({ key: "h:" + g, label: g, items: groups.get(g).sort(byWhen).map((c) => ({ cue: c, note: noteOf(c) })), children: [] });
		}
		if (view === "story") return sections;

		// Cada personaje, con sus tipos (también las escenas que ya salen en un día).
		const chars = [...new Set(cues.filter((c) => isChar(c.file)).map((c) => c.file))]
			.sort((a, b) => name(a).localeCompare(name(b)));
		for (const id of chars) {
			sections.push({ key: "p:" + id, label: name(id), who: id, items: [],
				children: characterSections(cues.filter((c) => c.file === id), "p:" + id) });
		}
		return sections;
	}

	const api = { gdConst, gdToJson, chapterFromSources, timeline, ruleDay, rulePhase, characterType, storyGroup,
		buildSections, dayLabel, TYPES, SLOTS };
	if (typeof module !== "undefined" && module.exports) module.exports = api;
	else root.Orden = api;
})(typeof window !== "undefined" ? window : globalThis);
