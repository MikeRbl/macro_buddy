/**
 * Aviso de privacidad y Términos y condiciones de MacroBuddy.
 *
 * Única fuente del texto: lo usan las páginas públicas /privacidad y
 * /terminos (URL para Google Play) y la app móvil vía GET /api/legal/[doc].
 *
 * PLANTILLA: el texto debe revisarlo un abogado antes de producción.
 * Rellena los datos entre [CORCHETES] en RESPONSIBLE y, cuando el abogado
 * lo apruebe, pon DRAFT = false para quitar el aviso de "plantilla".
 *
 * Si cambias el contenido de forma relevante, sube LEGAL_VERSION: el
 * registro guarda qué versión aceptó cada usuario.
 */

export const LEGAL_VERSION = "2026-12-08";
export const DRAFT = true;

export const RESPONSIBLE = {
  name: "MacroBuddy App Inc.",
  address: "La Loma 6A, Santa Teresita de Don Diego, C.P. 37897, San Miguel de Allende, Guanajuato, México",
  email: "legal@macrobuddyapp.com",
  jurisdiction: "San Miguel de Allende, Guanajuato",
};

export type LegalBlock = string | { list: string[] };

export interface LegalSection {
  title: string;
  blocks: LegalBlock[];
}

export interface LegalDoc {
  slug: "privacidad" | "terminos";
  title: string;
  version: string;
  updated: string;
  draft: boolean;
  draftNotice: string | null;
  intro: string;
  sections: LegalSection[];
}

const R = RESPONSIBLE;

const DRAFT_NOTICE =
  "Documento en versión de plantilla, pendiente de revisión por un abogado. " +
  "MacroBuddy se encuentra en fase de prueba.";

const NOT_HEALTH_PRO =
  "MacroBuddy no es un profesional de la salud ni presta servicios médicos, " +
  "nutricionales, psicológicos o de entrenamiento personal. La información " +
  "que muestra la aplicación es orientativa y no sustituye la valoración de " +
  "un médico u otro profesional de la salud.";

const NO_VALIDATION =
  "MacroBuddy no valida, verifica ni certifica la identidad, cédula " +
  "profesional, títulos, certificaciones, experiencia ni documentos de los " +
  "usuarios que se registran como entrenadores, nutriólogos, médicos u otros " +
  "profesionales. Elegir y vincularse con un profesional queda bajo la " +
  "exclusiva discreción y responsabilidad de cada usuario.";

const privacy: LegalDoc = {
  slug: "privacidad",
  title: "Aviso de privacidad integral",
  version: LEGAL_VERSION,
  updated: "8 de diciembre de 2026",
  draft: DRAFT,
  draftNotice: DRAFT ? DRAFT_NOTICE : null,
  intro:
    "Este aviso de privacidad se emite conforme a la Ley Federal de " +
    "Protección de Datos Personales en Posesión de los Particulares " +
    "(LFPDPPP) y demás normativa aplicable en México. Explica qué datos " +
    "personales recaba MacroBuddy (la aplicación móvil y la versión web), " +
    "para qué los usa, con quién los comparte y cómo puedes ejercer tus " +
    "derechos.",
  sections: [
    {
      title: "1. Identidad y domicilio del responsable",
      blocks: [
        `${R.name} (en adelante, "MacroBuddy" o "el responsable"), con domicilio en ${R.address}, es responsable del tratamiento de tus datos personales.`,
        `Para cualquier asunto relacionado con este aviso o con tus datos personales puedes escribir a ${R.email}.`,
      ],
    },
    {
      title: "2. Datos personales que recabamos",
      blocks: [
        "Recabamos los datos que tú nos proporcionas directamente al crear tu cuenta y al usar la aplicación:",
        {
          list: [
            "Datos de identificación y contacto: nombre, nombre de usuario y correo electrónico.",
            "Datos de autenticación: tu contraseña, que se almacena cifrada (hash) y que nadie en MacroBuddy puede leer.",
            "Datos físicos y de salud: peso, estatura, porcentaje de grasa corporal, género, historial de peso, metas de calorías y macronutrientes, registro de alimentos que consumes, rutinas y programas de entrenamiento, series, repeticiones y cargas, y conteo de pasos del dispositivo.",
            "Contenido que aportas: alimentos que registras o propones al catálogo, incluidas las fotografías de etiquetas nutricionales que decidas subir, y notas o comentarios dentro de la aplicación.",
            "Si te registras como profesional: nombre profesional visible, especialidad, número de cédula o licencia y, en su caso, los documentos de credenciales que decidas subir.",
            "Datos técnicos: tipo de dispositivo, versión de la aplicación, dirección IP y registros técnicos del servidor necesarios para operar y proteger el servicio.",
          ],
        },
        "La cámara del dispositivo se usa para escanear códigos de barras y, si tú lo decides, para fotografiar etiquetas. No grabamos ni almacenamos imágenes de la cámara salvo las fotografías que envías de forma expresa.",
      ],
    },
    {
      title: "3. Datos personales sensibles",
      blocks: [
        "Los datos sobre tu salud y tu condición física (peso, estatura, grasa corporal, alimentación, actividad física y metas relacionadas) se consideran datos personales sensibles. Solo los tratamos con tu consentimiento expreso y por escrito, que otorgas al marcar la casilla correspondiente al crear tu cuenta.",
        "Proporcionar los datos corporales es opcional en el registro, pero sin ellos algunas funciones (cálculo de metas, estadísticas y progreso) no estarán disponibles.",
        "Puedes revocar este consentimiento en cualquier momento conforme a la sección 8; en ese caso dejaremos de tratar esos datos y es posible que no puedas seguir usando la aplicación.",
      ],
    },
    {
      title: "4. Finalidades del tratamiento",
      blocks: [
        "Finalidades primarias, necesarias para darte el servicio:",
        {
          list: [
            "Crear y administrar tu cuenta, e identificarte al iniciar sesión.",
            "Registrar tu alimentación, entrenamientos, peso y progreso, y calcular tus metas y estadísticas.",
            "Permitir que te vincules con un entrenador, nutriólogo u otro profesional que tú elijas y compartir con él la información descrita en la sección 5.",
            "Mostrar a otros usuarios el perfil profesional y las credenciales que un profesional decida publicar.",
            "Mantener la seguridad del servicio, prevenir fraudes y abusos, y atender solicitudes y aclaraciones.",
            "Cumplir obligaciones legales y requerimientos de autoridades competentes.",
          ],
        },
        "Finalidades secundarias, no necesarias para el servicio:",
        {
          list: [
            "Elaborar estadísticas agregadas y disociadas (que no te identifican) para mejorar la aplicación.",
            "Enviarte avisos sobre novedades y mejoras de MacroBuddy.",
          ],
        },
        `Si no deseas que tus datos se usen para las finalidades secundarias, puedes indicarlo en cualquier momento escribiendo a ${R.email}. Tu negativa no será motivo para negarte el servicio.`,
      ],
    },
    {
      title: "5. Con quién compartimos tus datos",
      blocks: [
        {
          list: [
            "Profesional vinculado: si tú decides vincularte con un profesional dentro de MacroBuddy, este podrá ver tus datos corporales, registros de alimentación y entrenamiento, y podrá ajustar tus metas y programas. Esta transferencia ocurre solo por tu decisión y la puedes terminar desvinculándote desde la aplicación. El profesional es responsable del uso que haga de tu información fuera de MacroBuddy.",
            "Proveedores de infraestructura (encargados): servicios de alojamiento, bases de datos y correo electrónico que tratan los datos por cuenta de MacroBuddy y bajo sus instrucciones, por lo que no requieren tu consentimiento.",
            "Autoridades: cuando una ley o una autoridad competente lo exija.",
          ],
        },
        "Al buscar un alimento por código de barras, la aplicación consulta la base de datos abierta Open Food Facts enviando únicamente el código de barras, sin datos que te identifiquen.",
        "No vendemos ni rentamos tus datos personales, ni los compartimos con terceros con fines publicitarios.",
      ],
    },
    {
      title: "6. Profesionales no verificados",
      blocks: [
        NO_VALIDATION,
        "Los documentos y credenciales que muestre un profesional son proporcionados por él mismo y se publican tal como los sube. Te recomendamos verificar la cédula profesional en el Registro Nacional de Profesionistas de la Secretaría de Educación Pública antes de compartir tu información con cualquier profesional.",
      ],
    },
    {
      title: "7. Conservación y seguridad",
      blocks: [
        "Conservamos tus datos mientras tu cuenta esté activa. Si cancelas tu cuenta, eliminaremos o anonimizaremos tus datos personales en un plazo razonable, salvo los que debamos conservar por obligación legal o para la defensa de derechos, y solo durante el plazo necesario.",
        "Aplicamos medidas de seguridad administrativas, técnicas y físicas para proteger tus datos, como el cifrado de contraseñas, conexiones cifradas y control de acceso. Ningún sistema es completamente infalible; si ocurriera una vulneración que afecte de forma significativa tus derechos, te lo informaremos.",
      ],
    },
    {
      title: "8. Derechos ARCO y revocación del consentimiento",
      blocks: [
        "Tienes derecho a Acceder a tus datos, Rectificarlos si son inexactos, Cancelarlos y Oponerte a su tratamiento para fines específicos (derechos ARCO), así como a revocar el consentimiento que nos hayas otorgado.",
        `Para ejercerlos, envía una solicitud a ${R.email} que contenga:`,
        {
          list: [
            "Tu nombre y el correo de tu cuenta, para responderte.",
            "Un documento que acredite tu identidad o, en su caso, la de tu representante legal.",
            "La descripción clara del derecho que deseas ejercer y de los datos involucrados.",
            "Cualquier otro elemento que facilite localizar tus datos.",
          ],
        },
        "Te responderemos en un plazo máximo de 20 días hábiles contados desde que recibamos tu solicitud completa; si resulta procedente, la haremos efectiva dentro de los 15 días hábiles siguientes. Estos plazos podrán ampliarse una sola vez por un periodo igual cuando lo justifiquen las circunstancias.",
        "Puedes corregir muchos de tus datos directamente desde tu perfil en la aplicación.",
      ],
    },
    {
      title: "9. Cómo limitar el uso o divulgación de tus datos",
      blocks: [
        `Puedes desvincularte de un profesional desde la aplicación en cualquier momento y solicitar la limitación del uso de tus datos escribiendo a ${R.email}.`,
      ],
    },
    {
      title: "10. Tecnologías de rastreo",
      blocks: [
        "La versión web guarda tu sesión en el almacenamiento local del navegador para mantenerte conectado. No usamos cookies publicitarias ni herramientas de rastreo de terceros. Puedes borrar esta información cerrando sesión o desde la configuración de tu navegador.",
      ],
    },
    {
      title: "11. Menores de edad",
      blocks: [
        "MacroBuddy está dirigido a personas mayores de 18 años. No recabamos intencionalmente datos de menores de edad. Si eres madre, padre o tutor y sabes que un menor nos proporcionó datos, escríbenos para eliminarlos.",
      ],
    },
    {
      title: "12. Cambios a este aviso",
      blocks: [
        "Podemos modificar este aviso por cambios legales, en nuestros servicios o en nuestras prácticas. Publicaremos la versión vigente en esta misma página, con su fecha de actualización, y te avisaremos dentro de la aplicación cuando el cambio sea relevante.",
      ],
    },
    {
      title: "13. Autoridad",
      blocks: [
        "Si consideras que tu derecho a la protección de datos personales ha sido vulnerado, puedes acudir a la autoridad competente en la materia, que conforme a la LFPDPPP vigente es la Secretaría Anticorrupción y Buen Gobierno.",
      ],
    },
  ],
};

const terms: LegalDoc = {
  slug: "terminos",
  title: "Términos y condiciones de uso",
  version: LEGAL_VERSION,
  updated: "8 de diciembre de 2026",
  draft: DRAFT,
  draftNotice: DRAFT ? DRAFT_NOTICE : null,
  intro:
    "Estos términos regulan el uso de MacroBuddy, la aplicación móvil y la " +
    `versión web operadas por ${R.name}. Al crear una cuenta o usar el ` +
    "servicio aceptas estos términos y el Aviso de privacidad. Si no estás " +
    "de acuerdo, no uses MacroBuddy.",
  sections: [
    {
      title: "1. Qué es MacroBuddy",
      blocks: [
        "MacroBuddy es una herramienta para registrar alimentación, macronutrientes, entrenamientos y progreso físico, y para que los usuarios que lo deseen se vinculen con entrenadores o profesionales que ellos mismos eligen.",
        "El servicio se encuentra en fase de prueba: puede cambiar, presentar fallas o interrumpirse sin previo aviso.",
      ],
    },
    {
      title: "2. MacroBuddy no es un profesional de la salud",
      blocks: [
        NOT_HEALTH_PRO,
        {
          list: [
            "Las metas de calorías y macronutrientes, cálculos, estadísticas, rutinas, guías de ejercicio e indicaciones de voz son estimaciones generales y no constituyen diagnóstico, tratamiento, prescripción ni plan médico o nutricional.",
            "Consulta a un médico antes de iniciar o modificar una dieta o un programa de ejercicio, en especial si estás embarazada o en lactancia, tienes una enfermedad, lesión, trastorno de la conducta alimentaria, tomas medicamentos o eres menor de edad.",
            "Deja de ejercitarte y busca atención médica si sientes dolor, mareo, falta de aire u otro síntoma inusual. En caso de emergencia llama al 911.",
            "Los valores nutricionales del catálogo de alimentos provienen en parte de terceros (como Open Food Facts) y de otros usuarios; son aproximados y pueden contener errores.",
          ],
        },
      ],
    },
    {
      title: "3. Entrenadores y profesionales: sin validación",
      blocks: [
        NO_VALIDATION,
        {
          list: [
            "Cualquier usuario puede registrarse como profesional. La especialidad, la cédula y los documentos que muestre son declarados y subidos por el propio profesional, y MacroBuddy no comprueba su autenticidad ni su vigencia.",
            "Antes de vincularte, revisa las credenciales que el profesional comparta y verifica su cédula en el Registro Nacional de Profesionistas de la SEP.",
            "La relación entre un usuario y un profesional es directa entre ellos. MacroBuddy no es parte de esa relación, no supervisa las recomendaciones que el profesional dé y no responde por ellas, por sus resultados ni por los acuerdos o pagos que celebren fuera de la aplicación.",
            "Al vincularte, el profesional podrá ver tus datos y ajustar tus metas y programas. Puedes desvincularte en cualquier momento.",
          ],
        },
        "Si te registras como profesional, declaras que la información y los documentos que proporcionas son verídicos, que cuentas con las autorizaciones necesarias para ejercer tu actividad, y que eres el único responsable de los servicios que prestes y del tratamiento que hagas de los datos de tus pacientes o clientes, conforme a la legislación aplicable.",
      ],
    },
    {
      title: "4. Tu cuenta",
      blocks: [
        {
          list: [
            "Debes ser mayor de 18 años y proporcionar información veraz.",
            "Eres responsable de mantener la confidencialidad de tu contraseña y de la actividad realizada con tu cuenta.",
            "Avísanos de inmediato si sospechas de un uso no autorizado.",
          ],
        },
      ],
    },
    {
      title: "5. Uso aceptable",
      blocks: [
        "Te comprometes a no:",
        {
          list: [
            "Suplantar a otra persona ni ostentarte con títulos o cédulas que no tienes.",
            "Subir contenido falso, ofensivo, ilícito o que infrinja derechos de terceros.",
            "Intentar acceder sin autorización a cuentas, datos o sistemas de MacroBuddy, o interferir con su funcionamiento.",
            "Usar el servicio para fines distintos a los previstos o contrarios a la ley.",
          ],
        },
      ],
    },
    {
      title: "6. Contenido que aportas",
      blocks: [
        "Conservas los derechos sobre el contenido que subes. Nos otorgas una licencia gratuita y no exclusiva para almacenarlo, mostrarlo y procesarlo en la medida necesaria para operar el servicio. Los alimentos que propones al catálogo y que se aprueben podrán publicarse para todos los usuarios bajo la licencia del catálogo (ODbL).",
      ],
    },
    {
      title: "7. Riesgos y responsabilidad",
      blocks: [
        "Reconoces que la actividad física y los cambios en la alimentación conllevan riesgos inherentes y que los asumes bajo tu propia responsabilidad.",
        "En la medida máxima permitida por la ley, MacroBuddy se ofrece \"tal cual\" y no será responsable por daños derivados de: el uso o la imposibilidad de uso del servicio; decisiones de salud, alimentación o ejercicio que tomes con base en la información de la aplicación; las recomendaciones, actos u omisiones de profesionales con los que te vincules; o errores en los datos nutricionales.",
        "Nada en estos términos limita los derechos que te otorga la Ley Federal de Protección al Consumidor ni la responsabilidad que por ley no pueda excluirse.",
      ],
    },
    {
      title: "8. Propiedad intelectual",
      blocks: [
        "El software, diseño, marca y contenidos de MacroBuddy, salvo el contenido de usuarios y los datos de terceros con licencia propia, pertenecen a su titular. No puedes copiarlos, modificarlos ni distribuirlos sin autorización.",
      ],
    },
    {
      title: "9. Suspensión y cancelación",
      blocks: [
        `Puedes dejar de usar el servicio y solicitar la cancelación de tu cuenta en cualquier momento escribiendo a ${R.email}. Podemos suspender o cancelar cuentas que incumplan estos términos, en particular las que suplanten a profesionales.`,
      ],
    },
    {
      title: "10. Cambios a los términos",
      blocks: [
        "Podemos actualizar estos términos. Publicaremos la versión vigente en esta página y, si el cambio es relevante, te pediremos aceptarlo de nuevo en la aplicación.",
      ],
    },
    {
      title: "11. Ley aplicable y jurisdicción",
      blocks: [
        `Estos términos se rigen por las leyes federales de los Estados Unidos Mexicanos. Para su interpretación y cumplimiento, las partes se someten a los tribunales competentes de ${R.jurisdiction}, sin perjuicio de los derechos del consumidor ante la Procuraduría Federal del Consumidor.`,
      ],
    },
    {
      title: "12. Contacto",
      blocks: [`Para dudas sobre estos términos escribe a ${R.email}.`],
    },
  ],
};

export const LEGAL_DOCS = { privacidad: privacy, terminos: terms } as const;

export function getLegalDoc(slug: string): LegalDoc | null {
  return slug === "privacidad" || slug === "terminos" ? LEGAL_DOCS[slug] : null;
}
