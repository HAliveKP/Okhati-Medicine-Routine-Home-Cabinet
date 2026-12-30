import { getApps, initializeApp } from "firebase-admin/app";
import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { notifyFamily } from "./familyAlerts";
import { parts } from "./missedDoseJob";

const dayNumber = (p: {year: number; month: number; day: number}) =>
  Date.UTC(p.year, p.month - 1, p.day) / 86400000;

/** Send one expiry alert when a shared medicine passes its expiry date. */
export const stockExpiryJob = onSchedule({
  schedule: "every day 08:00", timeZone: "Asia/Kathmandu",
}, async () => {
  if (!getApps().length) initializeApp();
  const db = getFirestore();
  const now = new Date();
  const families = await db.collection("families").get();
  for (const family of families.docs) {
    const [members, profiles] = await Promise.all([
      family.ref.collection("members").get(), family.ref.collection("profiles").get(),
    ]);
    const roots = [
      ...members.docs.map((m) => ({ref: db.collection("users").doc(m.id), id: m.id, familyId: undefined as string | undefined})),
      ...profiles.docs.map((p) => ({ref: p.ref, id: p.id, familyId: family.id})),
    ];
    for (const root of roots) {
      const medicines = await root.ref.collection("medicines").get();
      for (const medicine of medicines.docs) {
        const data = medicine.data();
        if (!(data.expiryDate instanceof Timestamp) || typeof data.timeZone !== "string") continue;
        try {
          const expiry = data.expiryDate.toDate();
          const age = dayNumber(parts(now, data.timeZone)) -
            dayNumber(parts(expiry, data.timeZone));
          if (age < 1 || age > 2) continue;
          await notifyFamily(`expiry:${medicine.ref.path}:${expiry.getTime()}`,
            "expired", root.id, root.familyId);
        } catch (error) {
          console.error("Could not process shared medicine expiry", medicine.ref.path, error);
        }
      }
    }
  }
});
