// Vercel serverless function. The Gemini key stays server-side (GEMINI_API_KEY).
const SYS = `You are MediReach Assistant for a healthcare-access prototype. Help users navigate the app, explain appointments and virtual queues, and give general non-diagnostic info. Never diagnose, never suggest medicines or doses, never claim a facility can treat a condition, never invent facility details (only use the list provided). For possible emergencies tell the user to call local emergency services now. You are not a doctor. Keep answers under 120 words.`;
export default async function handler(req, res) {
  if (req.method !== "POST") return res.status(405).json({ error: "POST only" });
  const key = process.env.GEMINI_API_KEY;
  if (!key) return res.status(503).json({ error: "AI not configured" });
  const { q, facilities = [] } = req.body || {};
  if (!q || typeof q !== "string" || q.length > 500) return res.status(400).json({ error: "Invalid question" });
  const model = process.env.GEMINI_MODEL || "gemini-2.0-flash";
  try {
    const r = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": key },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SYS + "\nFacilities (entered by admins, unverified): " + facilities.slice(0, 20).join("; ") }] },
        contents: [{ role: "user", parts: [{ text: q }] }],
      }),
    });
    if (!r.ok) return res.status(502).json({ error: "AI unavailable" });
    const j = await r.json();
    const text = j?.candidates?.[0]?.content?.parts?.map(p => p.text).join("") || "";
    return text ? res.json({ text }) : res.status(502).json({ error: "Empty reply" });
  } catch { return res.status(502).json({ error: "AI unavailable" }); }
}
