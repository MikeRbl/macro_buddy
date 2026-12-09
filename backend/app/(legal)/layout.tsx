import { Inter } from "next/font/google";
import type { ReactNode } from "react";
import "./legal.css";

const inter = Inter({ subsets: ["latin"], variable: "--font-inter" });

/** Páginas legales públicas: sin login, para enlazarlas desde Google Play. */
export default function LegalLayout({ children }: { children: ReactNode }) {
  return <div className={`legal ${inter.variable}`}>{children}</div>;
}
