import { getApps, initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { defineSecret } from "firebase-functions/params";
import { onCall, HttpsError } from "firebase-functions/v2/https";

const geminiKey = defineSecret("GEMINI_API_KEY");

// Only app navigation and general product help are sent to the model.
// Medical decisions belong with a qualified clinician.
export function isMedicalQuestion(text: string): boolean {
  return /\b(diagnos\w*|dos(?:e|age|ing)|prescri\w*|interaction\w*|symptom\w*|side effect\w*|should i (?:take|stop)|how (?:much|many)|overdose|treatment|cure)\b|औषधि कति|कति (?:खाने|मात्रा)|रोग के/i.test(text);
}

export const aiProxy = onCall({ secrets: [geminiKey], timeoutSeconds: 30 }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required.");
  const message = request.data?.message;
  if (request.data?.task !== "chat" || typeof message !== "string" ||
      !message.trim() || message.length > 1000) {
    throw new HttpsError("invalid-argument", "A short chat message is required.");
  }
  if (isMedicalQuestion(message)) {
    return { reply: "For questions about symptoms, doses or medicine interactions, please speak to a doctor or pharmacist. I can help you navigate Okhati." };
  }
  if (!getApps().length) initializeApp();
  const db = getFirestore();
  const limit = db.collection("assistantRateLimits").doc(request.auth.uid);
  await db.runTransaction(async (tx) => {
    const snapshot = await tx.get(limit);
    const minute = Math.floor(Date.now() / 60000);
    const count = snapshot.data()?.minute === minute ? Number(snapshot.data()?.count ?? 0) : 0;
    if (count >= 20) throw new HttpsError("resource-exhausted", "Please try again in a minute.");
    tx.set(limit, { minute, count: count + 1 });
  });
  try {
    const response = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": geminiKey.value() },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: "You are MediGuide, an Okhati app navigation assistant. Help users with app features such as Today, Cabinet, Family, History and Settings. Never diagnose, recommend medicines or doses, interpret symptoms, or assess interactions. Refer medical questions to a doctor or pharmacist. For emergencies advise contacting local emergency services. Keep replies brief. Do not claim to have performed actions." }] },
          contents: [{ role: "user", parts: [{ text: message.trim() }] }],
          generationConfig: { maxOutputTokens: 300 },
        }),
        signal: AbortSignal.timeout(20000),
      },
    );
    if (!response.ok) throw new Error("upstream");
    const result = await response.json() as { candidates?: { content?: { parts?: { text?: string }[] } }[] };
    const reply = result.candidates?.[0]?.content?.parts?.map((part) => part.text ?? "").join("").trim();
    if (!reply) throw new Error("empty");
    return { reply };
  } catch {
    throw new HttpsError("unavailable", "MediGuide is temporarily unavailable.");
  }
});
