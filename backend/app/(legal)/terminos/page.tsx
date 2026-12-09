import type { Metadata } from "next";
import { LEGAL_DOCS } from "@/lib/legal";
import { LegalPage } from "../LegalPage";

export const metadata: Metadata = {
  title: "Términos y condiciones · MacroBuddy",
  description: LEGAL_DOCS.terminos.intro,
};

export default function Page() {
  return <LegalPage doc={LEGAL_DOCS.terminos} />;
}
