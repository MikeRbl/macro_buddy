import User from "@/models/User";

const escapeRegex = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

export const USERNAME_TAKEN = "Ese nombre de usuario ya está en uso. Elige otro.";
export const EMAIL_TAKEN = "Ya existe una cuenta con ese correo. Inicia sesión o usa otro correo.";

/**
 * Revisa si el usuario o el correo ya existen. El nombre de usuario se compara
 * sin distinguir mayúsculas ("bigmike" choca con "BigMike"). Requiere connectDB().
 */
export async function findTaken(
  username: string,
  email: string,
  excludeId?: unknown
): Promise<{ username: boolean; email: boolean }> {
  const or: Record<string, unknown>[] = [];
  if (username) or.push({ username: new RegExp(`^${escapeRegex(username)}$`, "i") });
  if (email) or.push({ email: email.toLowerCase() });
  if (!or.length) return { username: false, email: false };
  const filter: Record<string, unknown> = { $or: or };
  if (excludeId) filter._id = { $ne: excludeId };
  const docs = await User.find(filter).select("username email").lean();
  return {
    username: !!username && docs.some((d) => d.username?.toLowerCase() === username.toLowerCase()),
    email: !!email && docs.some((d) => d.email === email.toLowerCase()),
  };
}
