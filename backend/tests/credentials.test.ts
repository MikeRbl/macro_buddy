// Pruebas de las credenciales de profesionales: tipo de archivo y quién puede verlas.
// Las de acceso corren contra el Mongo del .env, en una base aparte que se borra al final.
import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import mongoose from "mongoose";
import { activateLink, createLinkCode, endLink, parsePermissions, redeemCode } from "../lib/coach";
import { addCredential, CredentialError, readableCredential, sniffMime } from "../lib/credentials";
import { loadEnv } from "../lib/loadEnv";
import User from "../models/User";

const TEST_DB = "macrobuddy_test_credentials";
const bytes = (...parts: (string | number[])[]) =>
  new Uint8Array(parts.flatMap((p) => (typeof p === "string" ? [...p].map((c) => c.charCodeAt(0)) : p)));
const PDF = bytes("%PDF-1.7\n", [0, 1, 2]);

test("solo acepta PDF, JPG, PNG o WebP por sus bytes, no por el nombre", () => {
  assert.equal(sniffMime(PDF), "application/pdf");
  assert.equal(sniffMime(bytes([0xff, 0xd8, 0xff, 0xe0])), "image/jpeg");
  assert.equal(sniffMime(bytes([0x89], "PNG", [0x0d, 0x0a, 0x1a, 0x0a])), "image/png");
  assert.equal(sniffMime(bytes("RIFF", [0, 0, 0, 0], "WEBP")), "image/webp");
  assert.equal(sniffMime(bytes("<html><script>")), null);
  assert.equal(sniffMime(bytes("%PD")), null);
});

let n = 0;
const makeUser = (professional = false) => {
  n++;
  return User.create({
    username: `cred_${n}`,
    email: `cred_${n}@example.com`,
    password_hash: "x",
    ...(professional
      ? { role: "professional", professional_profile: { display_name: "Pro", specialty: "trainer" } }
      : {}),
  });
};

before(async () => {
  loadEnv();
  if (!process.env.MONGODB_URI) return;
  global.__mongooseConnection = mongoose.connect(process.env.MONGODB_URI, {
    dbName: TEST_DB,
    serverSelectionTimeoutMS: 10000,
  });
  await global.__mongooseConnection;
  assert.equal(mongoose.connection.name, TEST_DB);
  await mongoose.connection.dropDatabase();
  await mongoose.connection.syncIndexes();
});

after(async () => {
  if (mongoose.connection.name === TEST_DB) await mongoose.connection.dropDatabase();
  await mongoose.disconnect();
});

test("lo ven el profesional y sus pacientes vinculados, nadie más", { skip: !process.env.MONGODB_URI && "sin MONGODB_URI" }, async () => {
  const [pro, patient, stranger] = await Promise.all([makeUser(true), makeUser(), makeUser()]);
  const doc = await addCredential(pro._id, { title: "Cédula", filename: "cedula.pdf", bytes: PDF });
  const id = doc._id.toString();

  assert.ok(await readableCredential(pro._id, id));
  assert.equal(await readableCredential(patient._id, id), null);
  assert.equal(await readableCredential(stranger._id, id), null);

  const code = await createLinkCode(pro._id, "trainer", parsePermissions({}), 1);
  const link = await redeemCode(patient._id, code.code);
  if (link.status === "pending") await activateLink(link);
  const file = await readableCredential(patient._id, id);
  assert.ok(file);
  assert.deepEqual(new Uint8Array(file.data), PDF);
  assert.equal(await readableCredential(stranger._id, id), null);

  await endLink(link);
  assert.equal(await readableCredential(patient._id, id), null);
  assert.equal(await readableCredential(patient._id, "no-es-un-id"), null);
});

test("rechaza archivos que no son documento, vacíos o sin nombre", { skip: !process.env.MONGODB_URI && "sin MONGODB_URI" }, async () => {
  const pro = await makeUser(true);
  const reject = (input: Parameters<typeof addCredential>[1], status: number) =>
    assert.rejects(addCredential(pro._id, input), (e) => e instanceof CredentialError && e.status === status);
  await reject({ title: "X", filename: "x.html", bytes: bytes("<html>") }, 415);
  await reject({ title: "X", filename: "x.pdf", bytes: new Uint8Array() }, 400);
  await reject({ title: "  ", filename: "x.pdf", bytes: PDF }, 400);
});
