"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { ProgramsManager, type Program } from "../../../programs";
import { Avatar, useSession } from "../../../session";

// ── Tipos de /api/pro/patients/:id/training ─────────────────────────────
interface Note {
  id: string;
  programName: string | null;
  details: string[];
  at: string | null;
}
interface Point {
  date: string;
  weight: number | null;
  reps: number | null;
  score: number;
  volume: number;
  sets: number;
}
interface ExerciseStat {
  exerciseId: string;
  name: string;
  muscle: string | null;
  sessions: number;
  first: Point;
  last: Point;
  best: Point;
  changePct: number | null;
  points: Point[];
}
interface Stats {
  totalSessions: number;
  lastSessionAt: string | null;
  weekly: { weekStart: string; sessions: number; sets: number; volume: number }[];
  sessions: {
    id: string;
    date: string;
    workoutName: string | null;
    programName: string | null;
    cycle: number | null;
    durationMin: number | null;
    sets: number;
    volume: number;
  }[];
  exercises: ExerciseStat[];
}
interface Training {
  patient: { id: string; name: string };
  permissions: { manageRoutines: boolean };
  programs: Program[];
  notes: Note[];
  stats: Stats;
}


const day = (iso: string | null) =>
  iso ? new Date(iso).toLocaleDateString("es-MX", { day: "numeric", month: "short" }) : "—";
const dateTime = (iso: string | null) =>
  iso
    ? new Date(iso).toLocaleString("es-MX", { day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" })
    : "";
const setText = (p: Point) => (p.weight ? `${p.weight} kg × ${p.reps ?? 0}` : `${p.reps ?? 0} reps`);
/** Línea del mejor set por sesión (1RM estimado) para ver la tendencia. */
function Spark({ points }: { points: Point[] }) {
  if (points.length < 2) return <span className="muted">—</span>;
  const values = points.map((p) => p.score);
  const min = Math.min(...values);
  const span = Math.max(...values) - min || 1;
  const d = values
    .map((v, i) => `${i ? "L" : "M"}${(i / (values.length - 1)) * 96 + 2} ${26 - ((v - min) / span) * 22}`)
    .join(" ");
  return (
    <svg width="100" height="28" viewBox="0 0 100 28" role="img" aria-label="Tendencia">
      <path d={d} fill="none" stroke="var(--cyan)" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}


const TABS = ["Programas", "Notas", "Estadísticas"] as const;

export default function PatientPage() {
  const { id } = useParams<{ id: string }>();
  const { api } = useSession();
  const [data, setData] = useState<Training | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [tab, setTab] = useState<(typeof TABS)[number]>("Programas");
  const [open, setOpen] = useState<string | null>(null);

  const load = useCallback(
    () =>
      api<Training>(`/api/pro/patients/${id}/training`)
        .then((d) => {
          setData(d);
          setError(null);
        })
        .catch((e: Error) => setError(e.message)),
    [api, id]
  );
  useEffect(() => {
    void load();
  }, [load]);

  const name = data?.patient.name ?? "Paciente";
  const canEdit = data?.permissions.manageRoutines ?? false;
  const last4 = data ? data.stats.weekly.slice(-4).reduce((n, w) => n + w.sessions, 0) : 0;
  const maxWeek = data ? Math.max(1, ...data.stats.weekly.map((w) => w.sessions)) : 1;

  return (
    <>
      <header className="stack" style={{ gap: 14 }}>
        <Link href="/pro" style={{ fontSize: 14 }}>← Pacientes</Link>
        <div className="wrap" style={{ alignItems: "center", gap: 16 }}>
          <Avatar name={name} size={52} />
          <div className="stack" style={{ gap: 4, flex: "1 1 240px" }}>
            <span className="mono eyebrow" style={{ color: "var(--purple)" }}>Entrenamiento</span>
            <h1>{name}</h1>
          </div>
          <div className="segmented purple" role="group" aria-label="Sección">
            {TABS.map((t) => (
              <button key={t} type="button" aria-pressed={tab === t} onClick={() => setTab(t)}>
                {t}
                {t === "Notas" && data && data.notes.length > 0 ? ` (${data.notes.length})` : ""}
              </button>
            ))}
          </div>
        </div>
      </header>

      {error && <p role="alert" className="error">{error}</p>}
      {!data && !error && <p className="muted">Cargando…</p>}

      {data && tab === "Programas" && (
        <ProgramsManager
          programs={data.programs}
          base={`/api/pro/patients/${id}/programs`}
          canEdit={canEdit}
          reload={load}
          text={{
            intro: `Crea o cambia los programas de ${name}. Cada vez que guardes, recibe un aviso en la app.`,
            readOnly: `Puedes ver los programas de ${name}, pero el vínculo no incluye el permiso "Administrar rutinas" para cambiarlos.`,
            empty: `${name} todavía no tiene programas.`,
            activeHint: `Es el que ${name} verá al abrir Workout. Empieza en el ciclo 1.`,
            saveLabel: "Guardar y avisar al paciente",
            saved: `Programa guardado. ${name} recibió un aviso en la app.`,
            confirmDelete: (program) => `¿Eliminar el programa «${program}» de ${name}?`,
          }}
        />
      )}

      {data && tab === "Notas" && (
        <section className="card stack" style={{ padding: "22px 24px" }} aria-label="Notas de cambios">
          <h2 style={{ marginBottom: 6 }}>Cambios que hizo {name}</h2>
          <p className="muted" style={{ fontSize: 14, marginBottom: 14, lineHeight: 1.5 }}>
            Aquí aparece cada cambio que {name} hace a un programa creado o editado por ti.
          </p>
          {data.notes.length === 0 && <p className="muted" style={{ padding: "14px 0", borderTop: "1px solid #222226" }}>Sin cambios por ahora.</p>}
          {data.notes.map((n) => (
            <div className="note" key={n.id}>
              <div className="wrap" style={{ gap: 10, alignItems: "baseline" }}>
                <span style={{ fontWeight: 600, flex: "1 1 260px" }}>
                  {name} realizó un cambio al programa{n.programName ? ` «${n.programName}»` : ""}
                </span>
                <span className="muted mono" style={{ fontSize: 12 }}>{dateTime(n.at)}</span>
              </div>
              <ul>
                {n.details.map((d, i) => <li key={i}>{d}</li>)}
              </ul>
            </div>
          ))}
        </section>
      )}

      {data && tab === "Estadísticas" && (
        <div className="stack" style={{ gap: 20 }}>
          <section style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))", gap: 16 }} aria-label="Resumen">
            {[
              ["Sesiones en total", String(data.stats.totalSessions)],
              ["Últimas 4 semanas", String(last4)],
              ["Última sesión", day(data.stats.lastSessionAt)],
            ].map(([label, value]) => (
              <div className="card stack" key={label} style={{ padding: "20px 24px", gap: 8 }}>
                <span className="mono eyebrow">{label}</span>
                <span className="mono" style={{ fontSize: 30, fontWeight: 600 }}>{value}</span>
              </div>
            ))}
          </section>

          <section className="card stack" style={{ padding: "22px 24px", gap: 14 }}>
            <h2>Sesiones por semana</h2>
            <div className="weeks">
              {data.stats.weekly.map((w) => (
                <div key={w.weekStart} title={`Semana del ${day(w.weekStart)}: ${w.sessions} sesiones, ${w.sets} series`}>
                  <span className="mono muted" style={{ fontSize: 11 }}>{w.sessions || ""}</span>
                  <i style={{ height: `${(w.sessions / maxWeek) * 70}%`, opacity: w.sessions ? 1 : 0.25 }} />
                </div>
              ))}
            </div>
            <span className="muted" style={{ fontSize: 13 }}>Últimas {data.stats.weekly.length} semanas, la más reciente a la derecha.</span>
          </section>

          <section className="card" style={{ overflow: "hidden" }} aria-label="Progreso por ejercicio">
            <div className="stack" style={{ padding: "22px 24px", gap: 6 }}>
              <h2>Progreso por ejercicio</h2>
              <p className="muted" style={{ fontSize: 14, lineHeight: 1.5 }}>
                Compara el mejor set de la primera sesión con el de la más reciente. El cambio usa el 1RM estimado (peso y repeticiones juntos). Toca un ejercicio para ver sesión por sesión.
              </p>
            </div>
            <div className="table">
              <div className="stat-row head mono">
                <span>EJERCICIO</span><span>SESIONES</span><span>PRIMERA</span><span>ÚLTIMA</span><span>MEJOR</span><span>CAMBIO</span><span>TENDENCIA</span>
              </div>
              {data.stats.exercises.map((e) => (
                <div key={e.exerciseId}>
                  <div
                    className="stat-row"
                    role="button"
                    tabIndex={0}
                    aria-expanded={open === e.exerciseId}
                    style={{ cursor: "pointer" }}
                    onClick={() => setOpen(open === e.exerciseId ? null : e.exerciseId)}
                    onKeyDown={(ev) => ev.key === "Enter" && setOpen(open === e.exerciseId ? null : e.exerciseId)}
                  >
                    <div className="stack" style={{ gap: 2, minWidth: 0 }}>
                      <span style={{ fontWeight: 600 }}>{e.name}</span>
                      {e.muscle && <span className="muted" style={{ fontSize: 12 }}>{e.muscle}</span>}
                    </div>
                    <span className="mono">{e.sessions}</span>
                    <span className="mono">{setText(e.first)}<br /><span className="muted" style={{ fontSize: 12 }}>{day(e.first.date)}</span></span>
                    <span className="mono">{setText(e.last)}<br /><span className="muted" style={{ fontSize: 12 }}>{day(e.last.date)}</span></span>
                    <span className="mono">{setText(e.best)}</span>
                    <span className="mono" style={{ color: e.changePct == null ? "var(--muted)" : e.changePct >= 0 ? "var(--green)" : "var(--coral)" }}>
                      {e.changePct == null ? "—" : `${e.changePct > 0 ? "+" : ""}${e.changePct}%`}
                    </span>
                    <Spark points={e.points} />
                  </div>
                  {open === e.exerciseId && (
                    <div style={{ padding: "4px 24px 16px", minWidth: 860 }}>
                      {e.points.map((p) => (
                        <div key={p.date} className="mono" style={{ display: "flex", gap: 24, fontSize: 13, padding: "6px 0", color: "var(--soft)" }}>
                          <span style={{ width: 70 }}>{day(p.date)}</span>
                          <span style={{ width: 130 }}>{setText(p)}</span>
                          <span style={{ width: 90 }}>{p.sets} {p.sets === 1 ? "serie" : "series"}</span>
                          <span>{Math.round(p.volume).toLocaleString("es-MX")} kg de volumen</span>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              ))}
              {data.stats.exercises.length === 0 && (
                <p className="muted" style={{ padding: "20px 24px", borderTop: "1px solid #222226" }}>{name} aún no registra entrenamientos.</p>
              )}
            </div>
          </section>

          <section className="card stack" style={{ padding: "22px 24px", gap: 4 }}>
            <h2 style={{ marginBottom: 10 }}>Sesiones recientes</h2>
            {data.stats.sessions.length === 0 && <p className="muted">Sin sesiones.</p>}
            {data.stats.sessions.map((s) => (
              <div key={s.id} className="wrap" style={{ gap: 14, padding: "12px 0", borderTop: "1px solid #222226", alignItems: "baseline", fontSize: 14 }}>
                <span className="mono muted" style={{ width: 70 }}>{day(s.date)}</span>
                <span style={{ fontWeight: 600, flex: "1 1 200px" }}>
                  {s.workoutName ?? "Entrenamiento libre"}
                  {s.programName && <span className="muted" style={{ fontWeight: 400 }}> · {s.programName}{s.cycle ? `, ciclo ${s.cycle}` : ""}</span>}
                </span>
                <span className="mono muted">{s.sets} series</span>
                <span className="mono muted">{s.volume.toLocaleString("es-MX")} kg</span>
                {s.durationMin != null && <span className="mono muted">{s.durationMin} min</span>}
              </div>
            ))}
          </section>
        </div>
      )}
    </>
  );
}
