// Service IA pour assistant agricole.
// Mode réel si OPENAI_API_KEY ou GEMINI_API_KEY est défini dans .env.
// Sinon mode démo local (réponses basées sur règles, adaptées au Burkina Faso).

const OPENAI_KEY = process.env.OPENAI_API_KEY;
const GEMINI_KEY = process.env.GEMINI_API_KEY;
const GROQ_KEY = process.env.GROQ_API_KEY;

const SYSTEM_PROMPT = `Tu es Agro IA (BURKINDI AGRO MAP, Burkina Faso). Conseils agricoles pratiques, sûrs, adaptés au contexte burkinabè.
Règles: français simple; réponses courtes et structurées (puces/étapes). Climat soudano-sahélien (hivernage mai-oct, saison sèche nov-avr). Cultures: maïs, sorgho, mil, riz, coton, niébé, arachide, sésame, tomate, oignon, chou.
Doses/produits = indicatifs, confirmer avec technicien local/ICRA. Maladies/ravageurs: demander culture+symptômes+photo; privilégier prévention/méthodes douces, chimie avec prudence. Hors agriculture: répondre bref et recentrer. Pas de prix/météo inventés. Sois concret (quand, comment, quoi surveiller).`;

function lastUserMessage(messages) {
  for (let i = messages.length - 1; i >= 0; i--) {
    if (messages[i] && messages[i].role === 'user') return String(messages[i].content || '');
  }
  return '';
}

function buildContext(messages) {
  // Garde les 10 derniers messages pour le contexte.
  return (messages || [])
    .filter((m) => m && (m.role === 'user' || m.role === 'assistant') && m.content)
    .slice(-10)
    .map((m) => ({ role: m.role, content: String(m.content).slice(0, 2000) }));
}

async function chatOpenAI(messages) {
  const body = {
    model: process.env.OPENAI_MODEL || 'gpt-4o-mini',
    messages: [{ role: 'system', content: SYSTEM_PROMPT }, ...buildContext(messages)],
    temperature: 0.4,
  };
  const resp = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${OPENAI_KEY}`,
    },
    body: JSON.stringify(body),
  });
  if (!resp.ok) {
    const err = await resp.text();
    throw new Error(`OpenAI ${resp.status}: ${err.slice(0, 200)}`);
  }
  const data = await resp.json();
  const reply = data?.choices?.[0]?.message?.content?.trim();
  if (!reply) throw new Error('Réponse OpenAI vide');
  return { reply, mode: 'openai' };
}

async function chatGemini(messages) {
  const model = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
  const contents = buildContext(messages).map((m) => ({
    role: m.role === 'assistant' ? 'model' : 'user',
    parts: [{ text: m.content }],
  }));
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 20000);
  let resp;
  try {
    resp = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${GEMINI_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
          contents,
          generationConfig: { temperature: 0.4, maxOutputTokens: 350 },
        }),
        signal: controller.signal,
      },
    );
  } finally {
    clearTimeout(timeout);
  }
  if (!resp.ok) {
    const err = await resp.text();
    throw new Error(`Gemini ${resp.status}: ${err.slice(0, 200)}`);
  }
  const data = await resp.json();
  const reply = data?.candidates?.[0]?.content?.parts?.map((p) => p.text).join('\n').trim();
  if (!reply) throw new Error('Réponse Gemini vide');
  return { reply, mode: 'gemini' };
}

async function chatGroq(messages) {
  const body = {
    model: process.env.GROQ_MODEL || 'llama-3.3-70b-versatile',
    messages: [{ role: 'system', content: SYSTEM_PROMPT }, ...buildContext(messages)],
    temperature: 0.4,
    max_tokens: 800,
  };
  const resp = await fetch('https://api.groq.com/openai/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${GROQ_KEY}`,
    },
    body: JSON.stringify(body),
  });
  if (!resp.ok) {
    const err = await resp.text();
    throw new Error(`Groq ${resp.status}: ${err.slice(0, 200)}`);
  }
  const data = await resp.json();
  const reply = data?.choices?.[0]?.message?.content?.trim();
  if (!reply) throw new Error('Réponse Groq vide');
  return { reply, mode: 'groq' };
}

function demoReply(messages) {
  const last = lastUserMessage(messages).toLowerCase();
  const pick = (text) => ({ reply: text, mode: 'demo' });

  const kb = [
    {
      keys: ['tomate'],
      reply:
        "Tomate (Burkina Faso)\n" +
        "• Semis: pépinière 3-4 semaines, repiquage en lignes (60 x 40 cm).\n" +
        "• Eau: régulière, au pied (sans mouiller les feuilles), matin/soir en saison sèche.\n" +
        "• Fertilisation: fumier bien décomposé + apport NPK léger; potassium à la floraison.\n" +
        "• Maladies: mildiou/alternariose → aérer, pailler, éviter l'excès d'eau; traiter sur avis technique.\n" +
        "• Récolte: fruits fermes et colorés. Si vous voyez des taches, envoyez une photo pour analyse.",
    },
    {
      keys: ['maïs', 'mais'],
      reply:
        "Maïs\n" +
        "• Semis: dès les pluies utiles (hivernage). Écartement ~75 x 25 cm (1-2 graines/poquet).\n" +
        "• Sol: riche, bien drainé; fumier/compost à la préparation.\n" +
        "• Fertilisation: urée/azote au stade 4-6 feuilles puis au montaison (doses selon sol, avis technicien).\n" +
        "• Ravageur clé: chenille légionnaire d'automne → surveiller le cornet, traitement précoce (méthodes douces/produit homologué).\n" +
        "• Désherbage: propre au jeune stade (concurrence forte).",
    },
    {
      keys: ['sorgho'],
      reply:
        "Sorgho\n" +
        "• Semis: aux premières pluies utiles. Lignes ~75 cm, poquets espacés.\n" +
        "• Atout: tolère bien la sécheresse.\n" +
        "• Fertilisation: fumier organique + complément minéral modéré selon zone.\n" +
        "• Surveillance: striga, oiseaux en grain, moisissures en fin de cycle.\n" +
        "• Récolte: panicules bien sèches; séchage avant stockage.",
    },
    {
      keys: ['mil'],
      reply:
        "Mil\n" +
        "• Semis: avec l'installation des pluies (juin). Poquets espacés, éclaircir après levée.\n" +
        "• Sol: léger/sableux, tolère la pauvreté mais répond bien au fumier.\n" +
        "• Entretien: sarclages précoces, lutte contre striga.\n" +
        "• Récolte: épis secs; bon séchage pour éviter moisissures.",
    },
    {
      keys: ['riz'],
      reply:
        "Riz\n" +
        "• Variété selon écologie (bas-fond/irrigué/pluvial).\n" +
        "• Pépinière puis repiquage (21-28 jours) en irrigué; planche bien nivelée.\n" +
        "• Eau: lame 5-10 cm en phase végétative (ajuster selon stade).\n" +
        "• Fertilisation: fractionnée (azote en 2-3 apports). \n" +
        "• Adventices: désherbage précoce indispensable.",
    },
    {
      keys: ['coton'],
      reply:
        "Coton\n" +
        "• Semis: début hivernage selon zone (respecter calendrier local/SOFITEX).\n" +
        "• Densité/écartement: suivre la recommandation variétale locale.\n" +
        "• Ravageurs: chenilles, pucerons, jassides → observation régulière du champ, seuils avant traitement.\n" +
        "• Bonnes pratiques: rotation, destruction des résidus, équipements de protection lors des traitements.\n" +
        "• Pour les doses/produits homologués: se référer au technicien coton de la zone.",
    },
    {
      keys: ['niébé', 'niebe', 'haricot'],
      reply:
        "Niébé\n" +
        "• Semis: hivernage; peut aussi se faire en dérobé.\n" +
        "• Écartement: ~75 x 30 cm selon variété.\n" +
        "• Fertilisation: faible besoin en azote (légumineuse); phosphore utile.\n" +
        "• Ravageurs: thrips/pucerons/bruche au stockage → surveillance, traitement adapté, stockage hermétique.\n" +
        "• Intérêt: améliore le sol (azote) en rotation.",
    },
    {
      keys: ['arachide'],
      reply:
        "Arachide\n" +
        "• Semis: début des pluies. Sol léger, bien drainé.\n" +
        "• Semences: traitées/certifiées si possible.\n" +
        "• Entretien: sarclage, buttage léger; éviter excès d'eau.\n" +
        "• Maladies: rouille/taches foliaires → rotation, variétés tolérantes.\n" +
        "• Récolte: quand feuilles jaunissent et gousses formées; bien sécher.",
    },
    {
      keys: ['oignon'],
      reply:
        "Oignon\n" +
        "• Pépinière puis repiquage; sol léger, riche, bien drainé.\n" +
        "• Eau: régulière mais sans excès (pourriture).\n" +
        "• Fertilisation: fumier mûr + apport potassique pour le bulbe.\n" +
        "• Ravageurs/maladies: thrips, mildiou → aération, rotation.\n" +
        "• Récolte: quand 50-70% des feuilles se couchent; sécher à l'ombre ventilée.",
    },
    {
      keys: ['irrigation', 'eau', 'arroser', 'arrosage', 'goutte'],
      reply:
        "Irrigation (saison sèche)\n" +
        "• Arroser tôt le matin ou en fin de journée (moins d'évaporation).\n" +
        "• Goutte-à-goutte: économique et limite les maladies foliaires.\n" +
        "• Paillage: conserve l'humidité (paille, résidus).\n" +
        "• Vérifier l'humidité à 5-10 cm de profondeur avant d'arroser.\n" +
        "• Éviter l'excès d'eau: asphyxie racinaire et maladies.",
    },
    {
      keys: ['engrais', 'fertil', 'npk', 'urée', 'uree', 'fumier'],
      reply:
        "Fertilisation\n" +
        "• Base: fumier/compost bien décomposé pour nourrir le sol.\n" +
        "• Minéral: NPK/urée selon culture et stade (fractionner l'azote).\n" +
        "• Règle: respecter les doses recommandées localement (excès = brûlure, coût, pollution).\n" +
        "• Enfouir légèrement et apporter sur sol humide.\n" +
        "• Pour une dose précise: analyse de sol ou avis d'un technicien agricole.",
    },
    {
      keys: ['maladie', 'feuille', 'tache', 'jaun', 'flétr', 'fletr', 'pourrit'],
      reply:
        "Diagnostic maladie (plante)\n" +
        "• Observez: culture, âge, taches (couleur/forme), jaunissement, flétrissement, dessous des feuilles.\n" +
        "• Mesures immédiates: isoler plants atteints, enlever parties très malades, éviter mouiller le feuillage.\n" +
        "• Prévention: rotation, semences saines, espacement/aération, paillage.\n" +
        "• Pour un avis précis: envoyez une photo nette (feuille + plante entière) via l'analyse d'image.",
    },
    {
      keys: ['insecte', 'ravageur', 'chenille', 'puceron', 'termite'],
      reply:
        "Ravageurs\n" +
        "• Surveiller le champ régulièrement (tôt le matin).\n" +
        "• Commencer par méthodes douces: ramassage manuel, pièges, savon noir/neem (selon ravageur), auxiliaires.\n" +
        "• Traitement chimique: seulement si seuil atteint, produit homologué, dose respectée, équipement de protection.\n" +
        "• Évitez de traiter en pleine floraison (pollinisateurs).\n" +
        "Dites-moi la culture et décrivez le ravageur/photo pour un conseil ciblé.",
    },
    {
      keys: ['semis', 'semence', 'plant'],
      reply:
        "Semis/semences\n" +
        "• Utiliser des semences certifiées/adaptées à la zone.\n" +
        "• Respecter la période (hivernage: après pluies utiles) et la densité.\n" +
        "• Traiter/protéger les semences si recommandé; ressemer les manquants.\n" +
        "• Protéger jeunes plants (oiseaux, soleil, animaux).",
    },
    {
      keys: ['recolte', 'récolte', 'stockage', 'conservation', 'grenier'],
      reply:
        "Récolte & stockage\n" +
        "• Récolter à maturité; sécher correctement (grains bien secs) avant stockage.\n" +
        "• Stocker en lieu propre, sec, aéré; sacs/conteneurs hermétiques sur palettes.\n" +
        "• Contrôler humidité et insectes (neem/triple ensachage selon produit).\n" +
        "• Ne jamais stocker du grain humide (moisissures).",
    },
    {
      keys: ['sol', 'terre', 'compost'],
      reply:
        "Sol & compost\n" +
        "• Apporter matière organique (compost/fumier mûr) pour la fertilité.\n" +
        "• Pailler pour protéger le sol et garder l'humidité.\n" +
        "• Rotation cultures (céréale/légumineuse) pour améliorer l'azote.\n" +
        "• Compost: mélanger vert+brun, humidifier, retourner régulièrement.",
    },
    {
      keys: ['météo', 'meteo', 'pluie', 'saison'],
      reply:
        "Saison & météo (Burkina Faso)\n" +
        "• Hivernage: ~mai/juin à octobre (pluies) → semis des céréales.\n" +
        "• Saison sèche: ~novembre à avril → maraîchage irrigué.\n" +
        "• Je ne donne pas de prévisions météo en temps réel. Pour décider d'un semis, fiez-vous aux pluies installées localement et aux conseils de la Direction de l'agriculture de votre zone.",
    },
    {
      keys: ['prix', 'marché', 'marche', 'vendre', 'acheter'],
      reply:
        "Prix & marché\n" +
        "• Je ne dispose pas des prix en temps réel.\n" +
        "• Consultez l'onglet Marché/Carte de l'application pour voir les annonces et prix locaux.\n" +
        "• Comparez plusieurs offres et vérifiez la qualité/quantité avant achat.",
    },
    {
      keys: ['bonjour', 'salut', 'bonsoir', 'coucou'],
      reply:
        "Bonjour ! Je suis Agro IA. 🌿\n" +
        "Je peux vous aider sur : choix de culture, semis, irrigation, fertilisation, maladies/ravageurs (photo possible), récolte/stockage.\n" +
        "Dites-moi votre culture, votre zone et votre problème.",
    },
  ];

  for (const item of kb) {
    if (item.keys.some((k) => last.includes(k))) return pick(item.reply);
  }

  return pick(
    "Je suis Agro IA, assistant agricole pour le Burkina Faso. 🌿\n" +
      "Pour vous répondre précisément, précisez :\n" +
      "• la culture (maïs, sorgho, tomate, oignon, coton…)\n" +
      "• votre zone/région\n" +
      "• le problème (semis, irrigation, maladie, ravageur, engrais…)\n" +
      "Vous pouvez aussi envoyer une photo de la plante pour analyse.",
  );
}

async function chat(messages) {
  if (GROQ_KEY) {
    try { return await chatGroq(messages); } catch (e) { console.error('Groq chat failed:', e.message); }
  }
  if (OPENAI_KEY) {
    try { return await chatOpenAI(messages); } catch (e) { console.error('OpenAI chat failed:', e.message); }
  }
  if (GEMINI_KEY) {
    try { return await chatGemini(messages); } catch (e) { console.error('Gemini chat failed:', e.message); }
  }
  return demoReply(messages);
}

async function analyzeImage(base64Image, mimeType = 'image/jpeg') {
  const prompt =
    "Analyse cette photo de plante (contexte Burkina Faso). Réponds en JSON strict avec les clés: " +
    'diagnosis (string, diagnostic probable + prudence), recommendations (array de 3-5 conseils courts et actionnables). ' +
    "Si l'image n'est pas une plante, indique-le dans diagnosis.";

  if (GROQ_KEY && process.env.GROQ_VISION_MODEL) {
    try {
      const body = {
        model: process.env.GROQ_VISION_MODEL,
        messages: [
          { role: 'system', content: SYSTEM_PROMPT },
          {
            role: 'user',
            content: [
              { type: 'text', text: prompt },
              { type: 'image_url', image_url: { url: `data:${mimeType};base64,${base64Image}` } },
            ],
          },
        ],
        temperature: 0.2,
        max_tokens: 600,
      };
      const resp = await fetch('https://api.groq.com/openai/v1/chat/completions', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${GROQ_KEY}` },
        body: JSON.stringify(body),
      });
      if (!resp.ok) throw new Error(await resp.text());
      const data = await resp.json();
      const text = data?.choices?.[0]?.message?.content?.trim() || '';
      try {
        const parsed = JSON.parse(text.replace(/```json|```/g, '').trim());
        return { diagnosis: parsed.diagnosis || text, recommendations: parsed.recommendations || [], mode: 'groq' };
      } catch {
        return { diagnosis: text, recommendations: [], mode: 'groq' };
      }
    } catch (e) {
      console.error('Groq vision failed:', e.message);
    }
  }

  if (OPENAI_KEY) {
    try {
      const body = {
        model: process.env.OPENAI_VISION_MODEL || 'gpt-4o-mini',
        messages: [
          { role: 'system', content: SYSTEM_PROMPT },
          {
            role: 'user',
            content: [
              { type: 'text', text: prompt },
              { type: 'image_url', image_url: { url: `data:${mimeType};base64,${base64Image}` } },
            ],
          },
        ],
        temperature: 0.2,
      };
      const resp = await fetch('https://api.openai.com/v1/chat/completions', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${OPENAI_KEY}` },
        body: JSON.stringify(body),
      });
      if (!resp.ok) throw new Error(await resp.text());
      const data = await resp.json();
      const text = data?.choices?.[0]?.message?.content?.trim() || '';
      try {
        const parsed = JSON.parse(text.replace(/```json|```/g, '').trim());
        return { diagnosis: parsed.diagnosis || text, recommendations: parsed.recommendations || [], mode: 'openai' };
      } catch {
        return { diagnosis: text, recommendations: [], mode: 'openai' };
      }
    } catch (e) {
      console.error('OpenAI vision failed:', e.message);
    }
  }

  if (GEMINI_KEY) {
    try {
      const model = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
      const resp = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${GEMINI_KEY}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
            contents: [{ role: 'user', parts: [{ text: prompt }, { inline_data: { mime_type: mimeType, data: base64Image } }] }],
            generationConfig: { temperature: 0.2, maxOutputTokens: 600 },
          }),
        },
      );
      if (!resp.ok) throw new Error(await resp.text());
      const data = await resp.json();
      const text = data?.candidates?.[0]?.content?.parts?.map((p) => p.text).join('\n').trim() || '';
      try {
        const parsed = JSON.parse(text.replace(/```json|```/g, '').trim());
        return { diagnosis: parsed.diagnosis || text, recommendations: parsed.recommendations || [], mode: 'gemini' };
      } catch {
        return { diagnosis: text, recommendations: [], mode: 'gemini' };
      }
    } catch (e) {
      console.error('Gemini vision failed:', e.message);
    }
  }

  return {
    diagnosis:
      "Analyse démo (aucune clé IA configurée) : je ne peux pas identifier la maladie avec certitude. " +
      "Décrivez la culture, les symptômes (taches, jaunissement, insectes) et envoyez une photo nette.",
    recommendations: [
      "Prenez une photo nette de la feuille atteinte et de la plante entière.",
      "Isolez les plants très atteints et évitez de mouiller le feuillage.",
      "Demandez confirmation à un technicien agricole/ICRA avant tout traitement.",
    ],
    mode: 'demo',
  };
}

module.exports = { chat, analyzeImage };
