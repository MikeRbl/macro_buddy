"use client";

import { useState } from "react";
import { useSession } from "./session";

/** Documento de un profesional, como lo devuelve la API (sin el archivo). */
export interface Credential {
  id: string;
  title: string;
  filename: string;
  mime: string;
  size: number;
  uploadedAt: string | null;
}

export const CREDENTIALS_DISCLAIMER =
  "Macrobuddy no revisa ni valida estos documentos: los sube el propio profesional. Revísalos y decide con tu propio criterio.";

const kind = (mime: string) => (mime === "application/pdf" ? "PDF" : "Imagen");
const kb = (n: number) => (n >= 1024 * 1024 ? `${(n / 1024 / 1024).toFixed(1)} MB` : `${Math.max(1, Math.round(n / 1024))} KB`);

/** Lista de credenciales con botón "Ver": baja el archivo con el JWT y lo abre en otra pestaña. */
export function CredentialList({ items, onDelete }: { items: Credential[]; onDelete?: (c: Credential) => void }) {
  const { session } = useSession();
  const [error, setError] = useState<string | null>(null);

  async function open(c: Credential) {
    setError(null);
    // La pestaña se abre antes del fetch para que el navegador no la bloquee.
    const tab = window.open("", "_blank");
    try {
      const res = await fetch(`/api/credentials/${c.id}/file`, {
        headers: { Authorization: `Bearer ${session.token}` },
      });
      if (!res.ok) throw new Error("No se pudo abrir el documento.");
      const url = URL.createObjectURL(await res.blob());
      if (tab) tab.location.href = url;
      else window.location.assign(url);
      setTimeout(() => URL.revokeObjectURL(url), 60_000);
    } catch (e) {
      tab?.close();
      setError((e as Error).message);
    }
  }

  return (
    <div className="stack" style={{ gap: 8 }}>
      {items.map((c) => (
        <div key={c.id} className="wrap" style={{ alignItems: "center", gap: 10 }}>
          <span className="chip">{kind(c.mime)}</span>
          <div className="stack" style={{ gap: 2, flex: "1 1 160px", minWidth: 0 }}>
            <span style={{ fontWeight: 600, fontSize: 14 }}>{c.title}</span>
            <span className="muted" style={{ fontSize: 12, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
              {c.filename} · {kb(c.size)}
            </span>
          </div>
          <button type="button" className="btn small" onClick={() => open(c)}>Ver</button>
          {onDelete && (
            <button type="button" className="btn small danger" onClick={() => onDelete(c)}>Eliminar</button>
          )}
        </div>
      ))}
      {error && <p role="alert" className="error">{error}</p>}
    </div>
  );
}
