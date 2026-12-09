"use client";

import { useEffect, useState } from "react";
import { useSession } from "./session";

// Editor de programas de entrenamiento, compartido por "Mis programas"
// (cualquier usuario, /api/programs) y la ficha del paciente del profesional
// (/api/pro/patients/:id/programs). Ambas APIs aceptan el mismo cuerpo.

// ── Tipos ───────────────────────────────────────────────────────────────

export interface PlanExercise {
  exercise_id: string | null;
  name: string | null;
  sets: number;
  min_reps: number | null;
  max_reps: number | null;
  rir: number;
}
export interface Program {
  id: string;
  name: string;
  cycles: number;
  isActive: boolean;
  currentCycle: number | null;
  coach: { id: string; name: string | null } | null;
  workouts: { id: string; name: string; exercises: PlanExercise[] }[];
}

// ── Borrador del editor ─────────────────────────────────────────────────

interface DraftExercise {
  key: number;
  exercise_id: string;
  name: string;
  sets: number;
  min_reps: number;
  max_reps: number;
  rir: number;
}
interface DraftDay {
  key: number;
  id?: string;
  name: string;
  exercises: DraftExercise[];
}
interface Draft {
  id?: string;
  name: string;
  cycles: number;
  activate: boolean;
  days: DraftDay[];
}

let nextKey = 1;
const dayLetter = (i: number) => `Entreno ${String.fromCharCode(65 + (i % 26))}`;

function toDraft(p?: Program): Draft {
  if (!p) {
    return { name: "", cycles: 8, activate: true, days: [{ key: nextKey++, name: dayLetter(0), exercises: [] }] };
  }
  return {
    id: p.id,
    name: p.name,
    cycles: p.cycles,
    activate: false,
    days: p.workouts.map((w) => ({
      key: nextKey++,
      id: w.id,
      name: w.name,
      exercises: w.exercises
        .filter((e) => e.exercise_id)
        .map((e) => ({
          key: nextKey++,
          exercise_id: e.exercise_id!,
          name: e.name ?? "Ejercicio",
          sets: e.sets,
          min_reps: e.min_reps ?? 8,
          max_reps: e.max_reps ?? 12,
          rir: e.rir,
        })),
    })),
  };
}

const repsText = (e: { min_reps: number | null; max_reps: number | null }) =>
  e.min_reps == null && e.max_reps == null
    ? ""
    : e.min_reps === e.max_reps || e.max_reps == null
      ? ` × ${e.min_reps}`
      : ` × ${e.min_reps ?? e.max_reps}-${e.max_reps}`;


function ExercisePicker({ onPick }: { onPick: (e: { id: string; name: string }) => void }) {
  const [q, setQ] = useState("");
  const [results, setResults] = useState<{ id: string; name: string; muscle_group?: string }[]>([]);

  useEffect(() => {
    const term = q.trim();
    if (term.length < 2) return;
    const timer = setTimeout(() => {
      fetch(`/api/exercises?q=${encodeURIComponent(term)}`)
        .then((r) => r.json())
        .then((list) => setResults(Array.isArray(list) ? list.slice(0, 30) : []))
        .catch(() => setResults([]));
    }, 250);
    return () => clearTimeout(timer);
  }, [q]);

  const shown = q.trim().length < 2 ? [] : results;
  return (
    <div className="stack" style={{ gap: 6 }}>
      <input
        type="search"
        placeholder="Buscar ejercicio para agregar…"
        aria-label="Buscar ejercicio"
        value={q}
        onChange={(e) => setQ(e.target.value)}
        style={{ minHeight: 42 }}
      />
      {shown.length > 0 && (
        <div className="results">
          {shown.map((r) => (
            <button
              key={r.id}
              type="button"
              onClick={() => {
                onPick(r);
                setQ("");
                setResults([]);
              }}
            >
              {r.name}
              {r.muscle_group && <span className="muted"> · {r.muscle_group}</span>}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}

function Editor({ draft, onChange, onSave, onCancel, busy, error, activeHint, saveLabel }: {
  draft: Draft;
  onChange: (d: Draft) => void;
  onSave: () => void;
  onCancel: () => void;
  busy: boolean;
  error: string | null;
  activeHint: string;
  saveLabel: string;
}) {
  const setDay = (key: number, patch: Partial<DraftDay>) =>
    onChange({ ...draft, days: draft.days.map((d) => (d.key === key ? { ...d, ...patch } : d)) });
  const setExercise = (d: DraftDay, key: number, patch: Partial<DraftExercise>) =>
    setDay(d.key, { exercises: d.exercises.map((e) => (e.key === key ? { ...e, ...patch } : e)) });
  const number = (value: number, min: number, max: number, set: (n: number) => void, label: string) => (
    <label>
      {label}
      <input
        type="number"
        min={min}
        max={max}
        value={value}
        onChange={(e) => set(Math.min(max, Math.max(min, Number(e.target.value) || min)))}
      />
    </label>
  );

  return (
    <section className="card purple stack" style={{ padding: "24px 28px", gap: 18 }} aria-label="Editor de programa">
      <h2>{draft.id ? "Editar programa" : "Nuevo programa"}</h2>
      <div className="wrap" style={{ gap: 16, alignItems: "flex-end" }}>
        <label className="field" style={{ flex: "2 1 260px" }}>
          Nombre del programa
          <input
            type="text"
            value={draft.name}
            maxLength={60}
            placeholder="Ej. Torso / Pierna"
            onChange={(e) => onChange({ ...draft, name: e.target.value })}
          />
        </label>
        <label className="field" style={{ flex: "0 1 200px" }}>
          Duración (ciclos)
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <button type="button" className="icon-btn" aria-label="Menos ciclos" onClick={() => onChange({ ...draft, cycles: Math.max(1, draft.cycles - 1) })}>−</button>
            <span className="mono" style={{ fontSize: 22, minWidth: 36, textAlign: "center" }}>{draft.cycles}</span>
            <button type="button" className="icon-btn" aria-label="Más ciclos" onClick={() => onChange({ ...draft, cycles: Math.min(52, draft.cycles + 1) })}>+</button>
          </div>
        </label>
      </div>
      <p className="muted" style={{ fontSize: 13 }}>Un ciclo es una semana: en cada ciclo se repiten todos los entrenamientos del programa.</p>

      {draft.days.map((d, i) => (
        <div className="day" key={d.key}>
          <div style={{ display: "flex", gap: 10, alignItems: "center" }}>
            <input
              type="text"
              aria-label={`Nombre del entrenamiento ${i + 1}`}
              value={d.name}
              maxLength={60}
              onChange={(e) => setDay(d.key, { name: e.target.value })}
              style={{ minHeight: 42, fontWeight: 600 }}
            />
            <button
              type="button"
              className="btn small danger"
              onClick={() => onChange({ ...draft, days: draft.days.filter((x) => x.key !== d.key) })}
            >
              Quitar día
            </button>
          </div>
          {d.exercises.length === 0 && <p className="muted" style={{ fontSize: 14 }}>Sin ejercicios todavía. Búscalos abajo.</p>}
          {d.exercises.map((e) => (
            <div className="ex-row" key={e.key}>
              <span className="ex-name" style={{ fontWeight: 600, fontSize: 15, paddingBottom: 10 }}>{e.name}</span>
              {number(e.sets, 1, 20, (n) => setExercise(d, e.key, { sets: n }), "Series")}
              {number(e.min_reps, 1, 100, (n) => setExercise(d, e.key, { min_reps: n }), "Reps mín")}
              {number(e.max_reps, 1, 100, (n) => setExercise(d, e.key, { max_reps: n }), "Reps máx")}
              {number(e.rir, 0, 10, (n) => setExercise(d, e.key, { rir: n }), "RIR")}
              <button
                type="button"
                className="icon-btn"
                aria-label={`Quitar ${e.name}`}
                onClick={() => setDay(d.key, { exercises: d.exercises.filter((x) => x.key !== e.key) })}
              >
                ✕
              </button>
            </div>
          ))}
          <ExercisePicker
            onPick={(picked) =>
              setDay(d.key, {
                exercises: [
                  ...d.exercises,
                  { key: nextKey++, exercise_id: picked.id, name: picked.name, sets: 3, min_reps: 8, max_reps: 12, rir: 2 },
                ],
              })
            }
          />
        </div>
      ))}
      <button
        type="button"
        className="btn"
        style={{ alignSelf: "flex-start" }}
        onClick={() => onChange({ ...draft, days: [...draft.days, { key: nextKey++, name: dayLetter(draft.days.length), exercises: [] }] })}
      >
        + Agregar día de entrenamiento
      </button>

      <label className="perm" style={{ borderTop: "1px solid #2a2440" }}>
        <input type="checkbox" checked={draft.activate} onChange={(e) => onChange({ ...draft, activate: e.target.checked })} />
        <div className="stack" style={{ gap: 2 }}>
          <span style={{ fontWeight: 600 }}>Dejarlo como programa activo</span>
          <span className="muted" style={{ fontSize: 14 }}>{activeHint}</span>
        </div>
      </label>

      {error && <p role="alert" className="error">{error}</p>}
      <div className="wrap" style={{ gap: 10 }}>
        <button type="button" className="btn primary" disabled={busy} onClick={onSave}>
          {busy ? "Guardando…" : saveLabel}
        </button>
        <button type="button" className="btn" disabled={busy} onClick={onCancel}>Cancelar</button>
      </div>
    </section>
  );
}

// ── Lista de programas con su editor ────────────────────────────────────

export interface ProgramsText {
  /** Párrafo arriba de la lista (cuando se puede editar). */
  intro: string;
  /** Párrafo cuando no se puede editar. */
  readOnly?: string;
  empty: string;
  activeHint: string;
  saveLabel: string;
  saved: string;
  /** Pregunta antes de eliminar. */
  confirmDelete: (programName: string) => string;
  /** Aviso bajo un programa que hizo un profesional (opcional). */
  coachNote?: (coachName: string) => string;
}

/**
 * Programas de un usuario: lista, crear, editar, activar y eliminar.
 * `base` es la ruta de la API (`/api/programs` o `/api/pro/patients/:id/programs`).
 */
export function ProgramsManager({ programs, base, canEdit, text, reload }: {
  programs: Program[];
  base: string;
  canEdit: boolean;
  text: ProgramsText;
  reload: () => Promise<unknown>;
}) {
  const { api } = useSession();
  const [draft, setDraft] = useState<Draft | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState("");

  const run = async (action: () => Promise<unknown>, done: string) => {
    setBusy(true);
    setError(null);
    try {
      await action();
      setDraft(null);
      setNotice(done);
      await reload();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const save = () => {
    if (!draft) return;
    if (!draft.name.trim()) return setError("Ponle un nombre al programa.");
    const body = {
      name: draft.name,
      cycles: draft.cycles,
      activate: draft.activate,
      days: draft.days.map((d) => ({
        id: d.id,
        name: d.name,
        exercises: d.exercises.map(({ exercise_id, sets, min_reps, max_reps, rir }) => ({ exercise_id, sets, min_reps, max_reps, rir })),
      })),
    };
    void run(
      () => (draft.id ? api(`${base}/${draft.id}`, { method: "PUT", body }) : api(base, { method: "POST", body })),
      text.saved
    );
  };

  return (
    <>
      <p role="status" style={{ fontSize: 14, color: "var(--green)", minHeight: 18 }}>{notice}</p>
      {draft ? (
        <Editor
          draft={draft}
          onChange={setDraft}
          onSave={save}
          onCancel={() => { setDraft(null); setError(null); }}
          busy={busy}
          error={error}
          activeHint={text.activeHint}
          saveLabel={text.saveLabel}
        />
      ) : (
        <div className="stack" style={{ gap: 16 }}>
          <div className="wrap" style={{ alignItems: "center", gap: 12 }}>
            <p className="muted" style={{ flex: "1 1 320px", lineHeight: 1.5 }}>
              {canEdit ? text.intro : text.readOnly}
            </p>
            {canEdit && (
              <button type="button" className="btn primary" onClick={() => { setNotice(""); setDraft(toDraft()); }}>
                + Nuevo programa
              </button>
            )}
          </div>
          {error && <p role="alert" className="error">{error}</p>}
          {programs.length === 0 && (
            <div className="card" style={{ padding: 28 }}>
              <p className="muted">{text.empty}</p>
            </div>
          )}
          {programs.map((p) => (
            <section className="card stack" key={p.id} style={{ padding: "22px 24px", gap: 14 }}>
              <div className="wrap" style={{ alignItems: "center", gap: 10 }}>
                <h2 style={{ flex: "1 1 200px" }}>{p.name}</h2>
                {p.isActive && <span className="badge cyan">Activo · Ciclo {Math.min(p.currentCycle ?? 1, p.cycles)} de {p.cycles}</span>}
                {!p.isActive && <span className="badge">{p.cycles} {p.cycles === 1 ? "ciclo" : "ciclos"}</span>}
                {p.coach && <span className="badge purple">Hecho por {p.coach.name ?? "un profesional"}</span>}
              </div>
              {p.workouts.length === 0 && <p className="muted" style={{ fontSize: 14 }}>Sin entrenamientos.</p>}
              {p.workouts.map((w) => (
                <div key={w.id} className="stack" style={{ gap: 4 }}>
                  <span style={{ fontWeight: 600 }}>{w.name}</span>
                  <span className="muted" style={{ fontSize: 14, lineHeight: 1.5 }}>
                    {w.exercises.map((e) => `${e.name ?? "Ejercicio"} ${e.sets}${repsText(e)}`).join(" · ") || "Sin ejercicios"}
                  </span>
                </div>
              ))}
              {p.coach && text.coachNote && (
                <p className="muted" style={{ fontSize: 13 }}>{text.coachNote(p.coach.name ?? "Tu profesional")}</p>
              )}
              {canEdit && (
                <div className="wrap" style={{ gap: 8 }}>
                  <button type="button" className="btn small" disabled={busy} onClick={() => { setNotice(""); setDraft(toDraft(p)); }}>Editar</button>
                  {!p.isActive && (
                    <button type="button" className="btn small" disabled={busy} onClick={() => run(() => api(`${base}/${p.id}/activate`, { method: "POST" }), `«${p.name}» quedó como programa activo.`)}>
                      Activar
                    </button>
                  )}
                  <button
                    type="button"
                    className="btn small danger"
                    disabled={busy}
                    onClick={() => {
                      if (window.confirm(text.confirmDelete(p.name))) {
                        void run(() => api(`${base}/${p.id}`, { method: "DELETE" }), "Programa eliminado.");
                      }
                    }}
                  >
                    Eliminar
                  </button>
                </div>
              )}
            </section>
          ))}
        </div>
      )}
    </>
  );
}
