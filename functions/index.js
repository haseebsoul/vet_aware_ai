// VetAware AI secure backend proxy (Firebase Cloud Functions v2).
// Secrets live ONLY in Secret Manager: firebase functions:secrets:set GEMINI_API_KEY
// Client sends Firebase ID token; no provider key ever reaches Flutter.
const {onRequest} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const admin = require("firebase-admin");
admin.initializeApp();
const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");
const OPENROUTER_API_KEY = defineSecret("OPENROUTER_API_KEY");
exports.aiChat = onRequest({secrets:[GEMINI_API_KEY,OPENROUTER_API_KEY],cors:true}, async (req,res)=>{
  const auth = req.get("authorization")||"";
  if(!auth.startsWith("Bearer ")) return res.status(401).json({error:"unauthenticated"});
  try{ await admin.auth().verifyIdToken(auth.slice(7)); }catch(e){ return res.status(401).json({error:"invalid token"}); }
  const {messages=[], consent=false} = req.body||{};
  if(!consent) return res.status(400).json({error:"consent required before external AI processing"});
  // Provider fallback: Gemini free tier first, then OpenRouter free models. Never paid silently.
  const providers=[];
  if(GEMINI_API_KEY.value()) providers.push({name:"gemini",key:GEMINI_API_KEY.value()});
  if(OPENROUTER_API_KEY.value()) providers.push({name:"openrouter",key:OPENROUTER_API_KEY.value()});
  if(!providers.length) return res.status(503).json({error:"AI provider not configured",code:"unconfigured"});
  // TODO(owner): enable after `firebase deploy --only functions` + secrets set.
  return res.status(501).json({error:"proxy deployed skeleton; provider call wiring pending secret setup",providers:providers.map(p=>p.name)});
});
