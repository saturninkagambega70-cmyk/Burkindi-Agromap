// Service IA pour assistant agricole (mode démo si pas de clé API)
// Pour passer en mode réel : définir OPENAI_API_KEY ou GEMINI_API_KEY dans .env

const OPENAI_KEY = process.env.OPENAI_API_KEY;
const GEMINI_KEY = process.env.GEMINI_API_KEY;

async function chat(messages) {
  // messages: [{role:'user'|'assistant', content:'...'}]
  if (OPENAI_KEY) {
    // TODO: call OpenAI chat completions
  }
  if (GEMINI_KEY) {
    // TODO: call Gemini
  }
  // Mode démo : réponses simulées basées sur mots-clés
  const last = (messages[messages.length - 1]?.content || '').toLowerCase();
  let reply = "Je suis votre assistant agricole. Posez-moi une question sur vos cultures, l'irrigation, les maladies des plantes, les engrais, etc.";
  if (last.includes('tomate')) reply = "Pour les tomates : arrosez régulièrement sans mouiller les feuilles, apportez un engrais riche en potassium à la floraison, et surveillez le mildiou. Paillez le sol pour garder l'humidité.";
  else if (last.includes('maïs') || last.includes('mais')) reply = "Le maïs aime un sol riche et bien drainé. Semez à 25 cm entre plants, apportez de l'azote au stade 6 feuilles, et contrôlez les chenilles légionnaires.";
  else if (last.includes('sorgho')) reply = "Le sorgho tolère la sécheresse. Semez dès les premières pluies, espacez de 75 cm entre lignes, apportez du fumier à la préparation du sol.";
  else if (last.includes('riz')) reply = "Le riz demande beaucoup d'eau. Préparez des planches bien nivelées, repiquez après 21-28 jours, et maintenez une lame d'eau de 5-10 cm.";
  else if (last.includes('oignon')) reply = "L'oignon apprécie un sol léger et bien drainé. Arrosez régulièrement, évitez l'excès d'eau, et récoltez quand les feuilles jaunissent.";
  else if (last.includes('irrigation') || last.includes('eau')) reply = "Irriguez tôt le matin ou le soir pour limiter l'évaporation. Privilégiez l'irrigation goutte-à-goutte pour économiser l'eau. Vérifiez l'humidité du sol à 10 cm de profondeur.";
  else if (last.includes('engrais')) reply = "Utilisez du compost ou du fumier bien décomposé. Pour les cultures légumières, un NPK équilibré (10-10-10) convient. Évitez de sur-fertiliser, cela brûle les racines.";
  else if (last.includes('compost')) reply = "Le compost améliore la structure du sol et l'apport en matière organique. Mélangez déchets verts et bruns, maintenez humide et aérez régulièrement.";
  else if (last.includes('maladie') || last.includes('feuille')) reply = "Décrivez les symptômes (taches, jaunissement, flétrissement) et envoyez une photo via l'analyse d'images. En attendant, isolez les plants atteints et évitez l'excès d'eau.";
  else if (last.includes('insecte') || last.includes('ravageur') || last.includes('chenille')) reply = "Identifiez le ravageur, utilisez des pièges, des extraits de neem ou des auxiliaires. Évitez les pesticides chimiques en premier recours.";
  else if (last.includes('semis') || last.includes('semence')) reply = "Utilisez des semences certifiées, respectez les densités recommandées, et protégez les jeunes plants du soleil et des oiseaux.";
  else if (last.includes('recolte')) reply = "Récoltez à maturité optimale, le matin de préférence, et stockez dans un lieu sec et ventilé pour éviter les moisissures.";
  else if (last.includes('stockage')) reply = "Stockez dans des sacs hermétiques, surélevés, au sec. Traitez contre les insectes avec des plantes répulsives (neem) si possible.";
  else if (last.includes('sol') || last.includes('terre')) reply = "Faites une analyse de sol si possible. Amendez avec du compost, pratiquez la rotation des cultures et le paillage.";
  return { reply, mode: 'demo' };
}

async function analyzeImage(base64Image, mimeType = 'image/jpeg') {
  if (OPENAI_KEY || GEMINI_KEY) {
    // TODO: call vision API
  }
  // Mode démo
  return {
    diagnosis: "Analyse démo : la plante semble en bonne santé. Pour un diagnostic précis, configurez une clé API IA (OpenAI/Gemini) dans le backend.",
    recommendations: [
      "Vérifiez l'arrosage et l'exposition au soleil.",
      "Apportez un engrais adapté à la culture.",
      "Surveillez l'apparition de taches ou de décoloration.",
    ],
    mode: 'demo',
  };
}

module.exports = { chat, analyzeImage };
