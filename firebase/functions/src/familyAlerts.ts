import { createHash } from "node:crypto";
import { getApps, initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onDocumentWritten } from "firebase-functions/v2/firestore";

type Data = Record<string, unknown> | undefined;
type Kind = "missed" | "stock" | "expired";

export function alertTransition(kind: Kind, before: Data, after: Data): boolean {
  if (!after) return false;
  if (kind === "missed") return after.status === "missed" && before?.status !== "missed";
  if (kind === "expired") return false;
  const low = (data: Data) => typeof data?.quantity === "number" &&
    data.quantity <= (typeof data.alertAt === "number" ? data.alertAt : 10);
  return low(after) && !low(before);
}

export async function notifyFamily(eventId: string, kind: Kind, profileId: string,
    familyId?: string): Promise<void> {
  if (!getApps().length) initializeApp();
  const db = getFirestore();
  if (!familyId) {
    const source = await db.collection("users").doc(profileId).get();
    familyId = source.get("familyId");
  }
  if (typeof familyId !== "string" || !familyId || familyId.includes("/")) return;
  const family = db.collection("families").doc(familyId);
  const members = await family.collection("members").get();
  if (!members.size) return;
  // A personal routine can only notify members of its own verified family.
  if (!(await family.collection("profiles").doc(profileId).get()).exists &&
      !members.docs.some((member) => member.id === profileId)) return;
  const eventKey = createHash("sha256").update(eventId).digest("hex");
  const eventRef = db.collection("familyAlertEvents").doc(eventKey);
  try {
    await eventRef.create({ createdAt: FieldValue.serverTimestamp() });
  } catch (error) {
    if ((error as {code?: number}).code === 6) return;
    throw error;
  }
  for (const member of members.docs) {
    if (member.id === profileId) continue;
    const user = await db.collection("users").doc(member.id).get();
    if (user.get("familyId") !== familyId) continue;
    const preferences = user.get("familyAlertPreferences") ?? {};
    if (preferences[profileId]?.[kind] === false) continue;
    const tokens = await user.ref.collection("pushTokens").get();
    const values = tokens.docs.map((doc) => doc.get("token"))
      .filter((token): token is string => typeof token === "string" && token.length > 0);
    for (let i = 0; i < values.length; i += 500) {
      const response = await getMessaging().sendEachForMulticast({
        tokens: values.slice(i, i + 500),
        notification: {
          title: "Okhati family alert",
          body: kind === "missed" ? "A family dose was marked missed." :
            kind === "stock" ? "A family medicine is running low." :
              "A family medicine has expired.",
        },
        data: { type: "family_alert" },
        android: { notification: { channelId: "family_alerts" } },
      });
      const cleanup = response.responses.flatMap((result, index) => {
        const code = result.error?.code;
        if (code !== "messaging/registration-token-not-registered" &&
            code !== "messaging/invalid-registration-token") return [];
        const token = values[i + index];
        return tokens.docs.filter((doc) => doc.get("token") === token).map((doc) => doc.ref.delete());
      });
      await Promise.all(cleanup);
    }
  }
}

export const personalMissedAlert = onDocumentWritten("users/{profileId}/doseLogs/{id}", async (event) => {
  const change = event.data;
  if (change && alertTransition("missed", change.before.data(), change.after.data())) {
    await notifyFamily(event.id, "missed", event.params.profileId);
  }
});
export const managedMissedAlert = onDocumentWritten("families/{familyId}/profiles/{profileId}/doseLogs/{id}", async (event) => {
  const change = event.data;
  if (change && alertTransition("missed", change.before.data(), change.after.data())) {
    await notifyFamily(event.id, "missed", event.params.profileId, event.params.familyId);
  }
});
export const personalStockAlert = onDocumentWritten("users/{profileId}/medicines/{id}", async (event) => {
  const change = event.data;
  if (change && alertTransition("stock", change.before.data(), change.after.data())) {
    await notifyFamily(event.id, "stock", event.params.profileId);
  }
});
export const managedStockAlert = onDocumentWritten("families/{familyId}/profiles/{profileId}/medicines/{id}", async (event) => {
  const change = event.data;
  if (change && alertTransition("stock", change.before.data(), change.after.data())) {
    await notifyFamily(event.id, "stock", event.params.profileId, event.params.familyId);
  }
});
