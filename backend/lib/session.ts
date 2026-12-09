import { signToken } from "@/lib/auth";
import { publicUser } from "@/lib/publicUser";

type SessionUser = Parameters<typeof publicUser>[0];

/** `{ token, user }`: lo que devuelven login, registro y Google. */
export function sessionBody(user: SessionUser) {
  const token = signToken({
    userId: user._id.toString(),
    username: user.username,
    email: user.email,
  });
  return { token, user: publicUser(user) };
}
