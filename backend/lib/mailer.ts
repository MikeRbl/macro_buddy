import nodemailer, { type Transporter } from "nodemailer";

/**
 * Envío de correos por SMTP. Se configura en el .env del backend:
 *
 *   SMTP_HOST=smtp.gmail.com      SMTP_PORT=465
 *   SMTP_USER=tu@gmail.com        SMTP_PASS=<contraseña de aplicación>
 *   MAIL_FROM="MacroBuddy <tu@gmail.com>"
 *
 * Sin SMTP_HOST el correo no sale: se imprime en la consola del servidor
 * (útil en desarrollo para copiar el código de verificación).
 */
let transporter: Transporter | null | undefined;

function getTransporter(): Transporter | null {
  if (transporter !== undefined) return transporter;
  const host = process.env.SMTP_HOST;
  if (!host) return (transporter = null);
  const port = Number(process.env.SMTP_PORT ?? 465);
  transporter = nodemailer.createTransport({
    host,
    port,
    secure: port === 465,
    auth: process.env.SMTP_USER
      ? { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS ?? "" }
      : undefined,
  });
  return transporter;
}

export function mailerConfigured(): boolean {
  return Boolean(process.env.SMTP_HOST);
}

export async function sendMail(to: string, subject: string, text: string, html?: string) {
  const t = getTransporter();
  if (!t) {
    console.log(`[mail] (sin SMTP_HOST, no se envió) para=${to} asunto="${subject}"\n${text}`);
    return;
  }
  await t.sendMail({
    from: process.env.MAIL_FROM ?? process.env.SMTP_USER,
    to,
    subject,
    text,
    html,
  });
}
