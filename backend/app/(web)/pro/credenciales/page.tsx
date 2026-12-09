"use client";

import { useCallback, useEffect, useState, type FormEvent } from "react";
import { CredentialList, type Credential } from "../../credentials";
import { useSession } from "../../session";

const MAX = 6;

/** El profesional sube (opcionalmente) documentos que respaldan su perfil. */
export default function CredentialsPage() {
  const { session, api } = useSession();
  const [items, setItems] = useState<Credential[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState("");

  const load = useCallback(
    () =>
      api<Credential[]>("/api/pro/credentials")
        .then(setItems)
        .catch((e: Error) => setError(e.message)),
    [api]
  );
  useEffect(() => {
    void load();
  }, [load]);

  async function upload(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = e.currentTarget;
    const data = new FormData(form);
    const file = data.get("file");
    if (file instanceof File && file.size > 4 * 1024 * 1024) {
      setError("El archivo pesa más de 4 MB.");
      return;
    }
    setBusy(true);
    setError(null);
    setNotice("");
    try {
      // Multipart: `api()` solo manda JSON, así que aquí va fetch directo.
      const res = await fetch("/api/pro/credentials", {
        method: "POST",
        headers: { Authorization: `Bearer ${session.token}` },
        body: data,
      });
      const body = await res.json().catch(() => ({}));
      if (!res.ok) throw new Error(body.error ?? `Error ${res.status}`);
      form.reset();
      setNotice("Documento subido. Tus pacientes ya pueden verlo en tu perfil.");
      await load();
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  }

  async function remove(c: Credential) {
    if (!window.confirm(`¿Eliminar «${c.title}»? Tus pacientes dejarán de verlo.`)) return;
    setError(null);
    setNotice("");
    try {
      await api(`/api/pro/credentials/${c.id}`, { method: "DELETE" });
      setNotice("Documento eliminado.");
      await load();
    } catch (err) {
      setError((err as Error).message);
    }
  }

  const full = (items?.length ?? 0) >= MAX;

  return (
    <>
      <header className="stack" style={{ gap: 6 }}>
        <span className="mono eyebrow" style={{ color: "var(--purple)" }}>Perfil profesional</span>
        <h1>Mis credenciales</h1>
      </header>

      <section className="card purple stack" style={{ padding: "22px 24px", gap: 10, maxWidth: 760 }}>
        <p style={{ lineHeight: 1.5 }}>
          Opcional. Sube tu cédula profesional, certificados o diplomas para que tus pacientes los vean en tu
          perfil y elijan con más información.
        </p>
        <p className="muted" style={{ fontSize: 14, lineHeight: 1.5 }}>
          Macrobuddy no revisa ni valida estos documentos, y así se lo indicamos a tus pacientes. Solo los ven tú
          y quienes tengan un vínculo contigo (pendiente o activo). Tapa los datos que no quieras compartir, como
          tu CURP o tu domicilio.
        </p>
      </section>

      <form onSubmit={upload} className="card stack" style={{ padding: "22px 24px", gap: 14, maxWidth: 760 }}>
        <h2>Subir documento</h2>
        <label className="field">
          Nombre del documento
          <input type="text" name="title" maxLength={80} placeholder="Ej. Cédula profesional, Certificado NSCA" required />
        </label>
        <label className="field">
          Archivo (PDF, JPG, PNG o WebP · hasta 4 MB)
          <input type="file" name="file" accept="application/pdf,image/jpeg,image/png,image/webp" required />
        </label>
        <button type="submit" className="btn primary" style={{ alignSelf: "flex-start" }} disabled={busy || full}>
          {busy ? "Subiendo…" : "Subir"}
        </button>
        {full && <p className="muted" style={{ fontSize: 14 }}>Llegaste al máximo de {MAX} documentos. Elimina uno para subir otro.</p>}
      </form>

      <p role="status" style={{ fontSize: 14, color: "var(--green)", minHeight: 18 }}>{notice}</p>
      {error && <p role="alert" className="error">{error}</p>}

      <section className="card stack" style={{ padding: "22px 24px", gap: 14, maxWidth: 760 }} aria-label="Documentos subidos">
        <h2>Documentos subidos</h2>
        {!items && !error && <p className="muted">Cargando…</p>}
        {items?.length === 0 && <p className="muted">Aún no subes documentos.</p>}
        {items && items.length > 0 && <CredentialList items={items} onDelete={remove} />}
      </section>
    </>
  );
}
