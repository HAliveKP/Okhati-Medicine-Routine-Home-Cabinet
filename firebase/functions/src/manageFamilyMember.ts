import { getApps, initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

export const manageFamilyMember = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  const action = request.data?.action;
  const target = action === "leave" ? uid : request.data?.memberId;
  if (!["leave", "remove", "transfer", "role"].includes(action) ||
      typeof target !== "string" || !target || target.length > 128 || target.includes("/")) {
    throw new HttpsError("invalid-argument", "Invalid member action.");
  }
  const role = request.data?.role;
  if (action === "role" && role !== "editor" && role !== "viewer") {
    throw new HttpsError("invalid-argument", "Choose Editor or Viewer.");
  }
  if (!getApps().length) initializeApp();
  const db = getFirestore();
  await db.runTransaction(async (tx) => {
    const userRef = db.collection("users").doc(uid);
    const user = await tx.get(userRef);
    const familyId = user.get("familyId");
    if (typeof familyId !== "string" || !familyId || familyId.includes("/")) {
      throw new HttpsError("failed-precondition", "You do not belong to a family.");
    }
    const familyRef = db.collection("families").doc(familyId);
    const callerRef = familyRef.collection("members").doc(uid);
    const targetRef = familyRef.collection("members").doc(target);
    const targetUserRef = db.collection("users").doc(target);
    const [family, caller, member, targetUser] = await Promise.all([
      tx.get(familyRef), tx.get(callerRef), tx.get(targetRef), tx.get(targetUserRef),
    ]);
    if (!family.exists || !caller.exists || !member.exists ||
        !targetUser.exists || targetUser.get("familyId") !== familyId) {
      throw new HttpsError("permission-denied", "Member is unavailable.");
    }
    const owner = family.get("ownerUid") === uid && caller.get("role") === "owner";
    if (action === "leave") {
      if (owner || caller.get("role") === "owner") {
        throw new HttpsError("failed-precondition", "Transfer ownership before leaving.");
      }
    } else {
      if (!owner || target === uid || member.get("role") === "owner") {
        throw new HttpsError("permission-denied", "Only the owner can manage other members.");
      }
    }
    if (action === "role") {
      tx.update(targetRef, { role });
    } else if (action === "transfer") {
      tx.update(familyRef, { ownerUid: target });
      tx.update(callerRef, { role: "editor" });
      tx.update(targetRef, { role: "owner" });
    } else {
      tx.delete(targetRef);
      tx.update(familyRef, { memberUids: FieldValue.arrayRemove(target) });
      tx.update(targetUserRef, { familyId: FieldValue.delete() });
    }
  });
  return { ok: true };
});
