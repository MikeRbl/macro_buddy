// Política de contraseña del registro y del cambio de contraseña.
import assert from "node:assert/strict";
import { test } from "node:test";
import { hasObviousSequence, passwordPolicyError } from "../lib/passwordPolicy";

test("rechaza contraseñas débiles", () => {
  for (const p of ["123456789", "Ab1", "abcdefgh1", "ABCDEFGH1", "Abcdefgh", "Password123", "Tortuga1234", "Zzzz9yxw"]) {
    assert.notEqual(passwordPolicyError(p), null, p);
  }
});

test("acepta contraseñas seguras", () => {
  for (const p of ["Tortuga27x", "MiPerro2019", "Verde8Lago"]) {
    assert.equal(passwordPolicyError(p), null, p);
  }
});

test("no permite el usuario ni el correo dentro de la contraseña", () => {
  assert.notEqual(passwordPolicyError("BigMike2025x", { username: "BigMike" }), null);
  assert.notEqual(passwordPolicyError("Maico77xyQ", { email: "maico@example.com" }), null);
});

test("detecta secuencias de 4+", () => {
  assert.equal(hasObviousSequence("a1234b"), true);
  assert.equal(hasObviousSequence("xDCBAx"), true);
  assert.equal(hasObviousSequence("1357Ace"), false);
});
