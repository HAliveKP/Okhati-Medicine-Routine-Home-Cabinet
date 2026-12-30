import { getApps, initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore, Timestamp } from "firebase-admin/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";

type Parts = {year: number; month: number; day: number; hour: number; minute: number};

export function parts(date: Date, zone: string): Parts {
  const values: Record<string, number> = {};
  for (const part of new Intl.DateTimeFormat("en-GB", {
    timeZone: zone, year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", hourCycle: "h23",
  }).formatToParts(date)) {
    if (part.type !== "literal") values[part.type] = Number(part.value);
  }
  return values as Parts;
}

/** Converts a local wall time to an instant. Skips nonexistent DST times. */
export function zonedInstant(p: Parts, zone: string): Date | null {
  const target = Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute);
  let guess = target;
  for (let i = 0; i < 3; i++) {
    const observed = parts(new Date(guess), zone);
    const wall = Date.UTC(observed.year, observed.month - 1, observed.day,
      observed.hour, observed.minute);
    guess += target - wall;
  }
  const result = new Date(guess);
  const actual = parts(result, zone);
  return Object.keys(p).every((key) =>
    actual[key as keyof Parts] === p[key as keyof Parts]) ? result : null;
}

const dayKey = (p: Parts) => p.year * 10000 + p.month * 100 + p.day;
const pad = (n: number) => String(n).padStart(2, "0");

/** Marks shared routines missed after the same 60-minute grace as the app. */
export const missedDoseJob = onSchedule("every 15 minutes", async () => {
  if (!getApps().length) initializeApp();
  const db = getFirestore();
  const now = new Date();
  const families = await db.collection("families").get();
  for (const family of families.docs) {
    const [members, profiles] = await Promise.all([
      family.ref.collection("members").get(), family.ref.collection("profiles").get(),
    ]);
    const roots = [
      ...members.docs.map((member) => ({ref: db.collection("users").doc(member.id), id: member.id})),
      ...profiles.docs.map((profile) => ({ref: profile.ref, id: profile.id})),
    ];
    for (const root of roots) {
      const medicines = await root.ref.collection("medicines").get();
      for (const medicine of medicines.docs) {
        const m = medicine.data();
        // Older records without a zone are handled by the device's existing checker.
        const zone = m.timeZone;
        if (typeof zone !== "string" || m.alarmEnabled === false ||
            !Array.isArray(m.reminderDays) || !Array.isArray(m.reminderTimes)) continue;
        try {
          const candidate = new Date(now.getTime() - 75 * 60000);
          const local = parts(candidate, zone);
          const localDay = dayKey(local);
          const weekday = (new Date(Date.UTC(local.year, local.month - 1, local.day)).getUTCDay() + 6) % 7;
          if (!m.reminderDays.includes(weekday)) continue;
          if (m.courseStartDate instanceof Timestamp &&
              localDay < dayKey(parts(m.courseStartDate.toDate(), zone))) continue;
          if (m.courseEndDate instanceof Timestamp &&
              localDay > dayKey(parts(m.courseEndDate.toDate(), zone))) continue;
          for (const time of m.reminderTimes) {
            if (typeof time !== "string" || !/^([01]\d|2[0-3]):[0-5]\d$/.test(time)) continue;
            const [hour, minute] = time.split(":").map(Number);
            const scheduled = zonedInstant({...local, hour, minute}, zone);
            if (!scheduled) continue;
            if (m.scheduleUpdatedAt instanceof Timestamp && scheduled < m.scheduleUpdatedAt.toDate()) continue;
            const age = now.getTime() - scheduled.getTime();
            if (age < 60 * 60000 || age >= 90 * 60000) continue;
            if (m.remindersPaused === true &&
                (!(m.pausedAt instanceof Timestamp) || scheduled >= m.pausedAt.toDate()) &&
                (!(m.resumeAt instanceof Timestamp) ||
                  localDay < dayKey(parts(m.resumeAt.toDate(), zone)))) continue;
            const doseId = `${local.year}${pad(local.month)}${pad(local.day)}_${medicine.id}_${pad(hour)}${pad(minute)}`;
            const ref = root.ref.collection("doseLogs").doc(encodeURIComponent(doseId));
            await db.runTransaction(async (tx) => {
              const existing = await tx.get(ref);
              const log = existing.data();
              if (log && ["taken", "skipped", "missed"].includes(log.status)) return;
              if (log?.snoozedUntil instanceof Timestamp && log.snoozedUntil.toDate() > now) return;
              tx.set(ref, {
                profileId: root.id, medicineId: medicine.id, medicineName: m.name ?? "",
                medicineStrength: m.strength ?? "", doseId, doseAmount: m.doseAmount ?? 1,
                scheduledAt: Timestamp.fromDate(scheduled), status: "missed",
                loggedAt: FieldValue.serverTimestamp(),
              });
            });
          }
        } catch (error) {
          console.error("Could not process shared medicine schedule", medicine.ref.path, error);
        }
      }
    }
  }
});
