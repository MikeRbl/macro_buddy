import Link from "next/link";
import type { LegalDoc } from "@/lib/legal";

export function LegalPage({ doc }: { doc: LegalDoc }) {
  return (
    <article>
      <nav aria-label="Documentos legales">
        <span className="brand">MACROBUDDY</span>
        <Link href="/privacidad">Aviso de privacidad</Link>
        <Link href="/terminos">Términos y condiciones</Link>
      </nav>
      {doc.draftNotice && (
        <p className="draft" role="note">
          {doc.draftNotice}
        </p>
      )}
      <h1>{doc.title}</h1>
      <p className="meta">
        Última actualización: {doc.updated} · Versión {doc.version}
      </p>
      <p>{doc.intro}</p>
      {doc.sections.map((s) => (
        <section key={s.title}>
          <h2>{s.title}</h2>
          {s.blocks.map((b, i) =>
            typeof b === "string" ? (
              <p key={i}>{b}</p>
            ) : (
              <ul key={i}>
                {b.list.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            )
          )}
        </section>
      ))}
    </article>
  );
}
