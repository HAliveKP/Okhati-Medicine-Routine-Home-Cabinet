import { randomInt } from "node:crypto";
import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

const app = initializeApp();
const db = getFirestore(app);
const inviteLifetimeMs = 24 * 60 * 60 * 1000;
const attemptWindowMs = 15 * 60 * 1000;
const maxInvalidAttempts = 5;

type InviteRole = "editor" | "viewer";
type RedeemResult =
  | { error: "profile" | "already-joined" | "rate-limited" | "not-found" | "expired" | "used" | "invalid" }
  | { familyId: string; role: InviteRole };

function inviteRole(value: unknown): InviteRole {
  if (value === "editor" || value === "viewer") return value;
  throw new HttpsError("invalid-argument", "Role must be Editor or Viewer.");
}

function requestedFamilyId(value: unknown): string | undefined {
  if (value === undefined || value === null || value === "") return undefined;
  if (typeof value !== "string" || value.length > 128) {
    throw new HttpsError("invalid-argument", "Invalid family ID.");
  }
  return value;
}

async function ownerFamily(uid: string, requestedId?: string): Promise<string> {
  const userRef = db.collection("users").doc(uid);
  const generatedFamilyRef = db.collection("families").doc();

  return db.runTransaction(async (transaction) => {
    const userSnapshot = await transaction.get(userRef);
    if (!userSnapshot.exists) {
      throw new HttpsError("failed-precondition", "User profile is missing.");
    }
    const currentId = userSnapshot.get("familyId");
    if (typeof currentId !== "string" || currentId.length === 0) {
      if (requestedId) {
        throw new HttpsError("permission-denied", "You do not own this family.");
      }
      transaction.set(generatedFamilyRef, {
        ownerUid: uid,
        memberUids: [uid],
        createdAt: FieldValue.serverTimestamp(),
      });
      transaction.set(generatedFamilyRef.collection("members").doc(uid), {
        uid,
        role: "owner",
        displayName: userSnapshot.get("displayName") ?? "",
        joinedAt: FieldValue.serverTimestamp(),
      });
      transaction.update(userRef, { familyId: generatedFamilyRef.id });
      return generatedFamilyRef.id;
    }
    if (requestedId && requestedId !== currentId) {
      throw new HttpsError("permission-denied", "You do not own this family.");
    }

    const familyRef = db.collection("families").doc(currentId);
    const memberRef = familyRef.collection("members").doc(uid);
    const [familySnapshot, memberSnapshot] = await Promise.all([
      transaction.get(familyRef),
      transaction.get(memberRef),
    ]);
    if (!familySnapshot.exists ||
        familySnapshot.get("ownerUid") !== uid ||
        !memberSnapshot.exists || memberSnapshot.get("role") !== "owner") {
      throw new HttpsError("permission-denied", "Only the family owner can invite members.");
    }
    return currentId;
  });
}

export const createInvite = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  const role = inviteRole(request.data?.role);
  const familyId = await ownerFamily(uid, requestedFamilyId(request.data?.familyId));
  const expiresAt = Timestamp.fromMillis(Date.now() + inviteLifetimeMs);

  // Codes are never reused, including expired or redeemed codes. The
  // transaction prevents concurrent callers from claiming the same code.
  for (let attempt = 0; attempt < 30; attempt += 1) {
    const code = randomInt(0, 1_000_000).toString().padStart(6, "0");
    const inviteRef = db.collection("familyInvites").doc(code);
    const created = await db.runTransaction(async (transaction) => {
      const existing = await transaction.get(inviteRef);
      if (existing.exists) return false;
      transaction.create(inviteRef, {
        code,
        familyId,
        role,
        createdBy: uid,
        createdAt: FieldValue.serverTimestamp(),
        expiresAt,
        usedBy: null,
        usedAt: null,
      });
      return true;
    });
    if (created) return { code, familyId, role, expiresAt: expiresAt.toMillis() };
  }
  throw new HttpsError("resource-exhausted", "Could not create a unique invite code.");
});

export const createFamily = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  return { familyId: await ownerFamily(uid) };
});

export const redeemInvite = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  const code = typeof request.data?.code === "string"
    ? request.data.code.trim()
    : "";
  if (!/^\d{6}$/.test(code)) {
    throw new HttpsError("invalid-argument", "Enter a six-digit invite code.");
  }

  const userRef = db.collection("users").doc(uid);
  const inviteRef = db.collection("familyInvites").doc(code);
  const attemptRef = db.collection("inviteRedemptionAttempts").doc(uid);
  const now = Date.now();

  const result: RedeemResult = await db.runTransaction<RedeemResult>(async (transaction) => {
    const [userSnapshot, inviteSnapshot, attemptSnapshot] = await Promise.all([
      transaction.get(userRef),
      transaction.get(inviteRef),
      transaction.get(attemptRef),
    ]);
    if (!userSnapshot.exists) return { error: "profile" as const };
    const currentFamilyId = userSnapshot.get("familyId");
    if (typeof currentFamilyId === "string" && currentFamilyId.length > 0) {
      return { error: "already-joined" as const };
    }

    const lockedUntil = attemptSnapshot.get("lockedUntil") as Timestamp | undefined;
    if (lockedUntil && lockedUntil.toMillis() > now) {
      return { error: "rate-limited" as const };
    }
    if (!inviteSnapshot.exists) {
      const previousWindow = attemptSnapshot.get("windowStartedAt") as Timestamp | undefined;
      const inWindow = previousWindow && now - previousWindow.toMillis() < attemptWindowMs;
      const count = inWindow ? Number(attemptSnapshot.get("count") ?? 0) + 1 : 1;
      transaction.set(attemptRef, {
        count,
        windowStartedAt: Timestamp.fromMillis(inWindow ? previousWindow!.toMillis() : now),
        lockedUntil: count >= maxInvalidAttempts
          ? Timestamp.fromMillis(now + attemptWindowMs)
          : null,
      });
      return { error: count >= maxInvalidAttempts ? "rate-limited" as const : "not-found" as const };
    }

    const invite = inviteSnapshot.data()!;
    const expiresAt = invite.expiresAt as Timestamp | undefined;
    if (!expiresAt || expiresAt.toMillis() <= now) return { error: "expired" as const };
    if (invite.usedBy) return { error: "used" as const };
    if (typeof invite.familyId !== "string" ||
        (invite.role !== "editor" && invite.role !== "viewer")) {
      return { error: "invalid" as const };
    }

    const familyRef = db.collection("families").doc(invite.familyId);
    const memberRef = familyRef.collection("members").doc(uid);
    const [familySnapshot, memberSnapshot] = await Promise.all([
      transaction.get(familyRef),
      transaction.get(memberRef),
    ]);
    if (!familySnapshot.exists || familySnapshot.get("ownerUid") !== invite.createdBy) {
      return { error: "invalid" as const };
    }
    if (memberSnapshot.exists) return { error: "already-joined" as const };

    transaction.create(memberRef, {
      uid,
      role: invite.role,
      displayName: userSnapshot.get("displayName") ?? "",
      joinedBy: invite.createdBy,
      joinedAt: FieldValue.serverTimestamp(),
    });
    transaction.update(familyRef, { memberUids: FieldValue.arrayUnion(uid) });
    transaction.update(userRef, { familyId: invite.familyId });
    transaction.update(inviteRef, {
      usedBy: uid,
      usedAt: FieldValue.serverTimestamp(),
    });
    transaction.delete(attemptRef);
    return { familyId: invite.familyId as string, role: invite.role as InviteRole };
  });

  if ("error" in result) {
    const errors = {
      profile: ["failed-precondition", "User profile is missing."],
      "already-joined": ["failed-precondition", "You already belong to a family."],
      "rate-limited": ["resource-exhausted", "Too many incorrect codes. Try again in 15 minutes."],
      "not-found": ["not-found", "That invite code is not valid."],
      expired: ["deadline-exceeded", "That invite code has expired."],
      used: ["already-exists", "That invite code has already been used."],
      invalid: ["failed-precondition", "That invite is no longer available."],
    } as const;
    const [errorCode, message] = errors[result.error];
    throw new HttpsError(errorCode, message);
  }
  return result;
});
