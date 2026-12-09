"use client";

import { useCallback, useEffect, useState } from "react";
import { ProgramsManager, type Program } from "../programs";
import { useSession } from "../session";

/** Mis programas: el editor de planes de entrenamiento para cualquier usuario. */
export default function ProgramsPage() {
  const { api } = useSession();
  const [programs, setPrograms] = useState<Program[] | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(
    () =>
      api<Program[]>("/api/programs")
        .then((list) => {
          setPrograms(list);
          setError(null);
        })
        .catch((e: Error) => setError(e.message)),
    [api]
  );
  useEffect(() => {
    void load();
  }, [load]);

  return (
    <>
      <header className="stack" style={{ gap: 6 }}>
        <span className="mono eyebrow">Entrenamiento</span>
        <h1>Mis programas</h1>
      </header>
      {error && <p role="alert" className="error">{error}</p>}
      {!programs && !error && <p className="muted">Cargando…</p>}
      {programs && (
        <ProgramsManager
          programs={programs}
          base="/api/programs"
          canEdit
          reload={load}
          text={{
            intro:
              "Arma tus planes de entrenamiento aquí con teclado y pantalla grande. Lo que guardes aparece al momento en la app, en Workout.",
            empty: "Todavía no tienes programas. Crea el primero con “+ Nuevo programa”.",
            activeHint: "Es el que verás al abrir Workout en la app. Empieza en el ciclo 1.",
            saveLabel: "Guardar programa",
            saved: "Programa guardado. Ya lo ves en la app.",
            confirmDelete: (name) => `¿Eliminar el programa «${name}»? Se borran sus entrenamientos.`,
            coachNote: (coach) => `Si lo cambias, ${coach} verá una nota con lo que cambiaste.`,
          }}
        />
      )}
    </>
  );
}
