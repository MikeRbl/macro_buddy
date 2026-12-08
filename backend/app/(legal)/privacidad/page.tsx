import type { Metadata } from "next";
import { LEGAL_DOCS } from "@/lib/legal";
import { LegalPage } from "../LegalPage";

export const metadata: Metadata = {
  title: "Aviso de privacidad · MacroBuddy",
  description: LEGAL_DOCS.privacidad.intro,
};

export default function Page() {
  return <LegalPage doc={LEGAL_DOCS.privacidad} />;
}
