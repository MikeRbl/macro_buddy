/** Usuario tal como lo reciben la app y la web (sin hash ni códigos). */
export function publicUser(user: {
  _id: { toString(): string };
  username: string;
  email: string;
  full_name?: string | null;
  password_hash?: string | null;
  email_verified?: boolean | null;
  google_id?: string | null;
  weight?: number | null;
  height?: number | null;
  body_fat?: number | null;
  weight_logs?: unknown;
  gender?: string | null;
  target_calories?: number | null;
  target_protein?: number | null;
  target_carbs?: number | null;
  target_fats?: number | null;
  is_guided_mode?: boolean | null;
  role?: string | null;
  professional_profile?: { display_name: string; specialty: string } | null;
}) {
  return {
    id: user._id.toString(),
    username: user.username,
    email: user.email,
    // Cuentas anteriores a la verificación no tienen el campo: cuentan como verificadas.
    emailVerified: user.email_verified !== false,
    hasPassword: Boolean(user.password_hash),
    googleLinked: Boolean(user.google_id),
    fullName: user.full_name ?? null,
    weight: user.weight ?? null,
    height: user.height ?? null,
    bodyFat: user.body_fat ?? null,
    weightHistory: (
      Array.isArray(user.weight_logs)
        ? (user.weight_logs as Array<{ date: string; weight: number }>)
        : []
    )
      .slice(-365)
      .map((l) => ({ date: l.date, weight: l.weight })),
    gender: user.gender ?? null,
    targetCalories: user.target_calories ?? null,
    targetProtein: user.target_protein ?? null,
    targetCarbs: user.target_carbs ?? null,
    targetFats: user.target_fats ?? null,
    isGuidedMode: user.is_guided_mode ?? false,
    role: user.role ?? "user",
    professional: user.professional_profile
      ? {
          displayName: user.professional_profile.display_name,
          specialty: user.professional_profile.specialty,
        }
      : null,
  };
}
